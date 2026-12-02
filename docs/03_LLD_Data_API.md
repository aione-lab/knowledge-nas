# LLD — Data model, API và xử lý nền
## 1. Mô hình Portal (PostgreSQL)
UUID PK mặc định; timestamps timestamptz; external subject dùng issuer + sub; optimistic lock version; FK restrict nếu đang dùng; soft archive thay vì delete. Không lưu body tài liệu, mật khẩu, API token trong các bảng nghiệp vụ.
| Bảng | Cột chính / ràng buộc |
|---|---|
| principal | id, issuer, subject, display_name, active; unique(issuer,subject) |
| access_group | id, external_id unique, name, active |
| group_member | group_id, principal_id, synced_at; PK composite |
| catalog | id, code unique, type, name, owner_id, deputy_id, classification, status, version |
| catalog_acl | catalog_id, group_id, permission; unique tuple |
| catalog_relation | source_id, target_id, kind; unique tuple; no self link |
| wiki_binding | id, catalog_id, book_id, zone, state; book_id unique |
| template | id, code, version, active; unique(code,version) |
| template_item | id, template_id, item_key, title, required, review_days, zone; unique(template_id,item_key) |
| document_ref | id, catalog_id, binding_id, page_id unique, source_kind, revision_marker, owner_id, last_verified_at, review_due_at, status |
| checklist_item | id, catalog_id, template_item_id, document_ref_id nullable, applicability, reason; unique(catalog_id,template_item_id) |
| review | id, document_ref_id, revision_marker, content_hash, attachment_manifest_hash, requested_by, reviewer_id, state, decided_at, reason |
| handover | id, catalog_id, from_id, to_id, state, due_at, approved_by, version |
| handover_item | id, handover_id, document_ref_id nullable, task_text, state, accepted_by, accepted_at |
| onboarding | id, principal_id, catalog_id, assigned_by, state |
| onboarding_item | id, onboarding_id, document_ref_id, completed_at |
| git_repo | id, catalog_id, provider, external_repo_id, branch, credential_ref, enabled |
| git_mapping | id, repo_id, path, target_page_id, last_commit, last_hash, state; unique(repo_id,path), target_page_id unique |
| sync_run | id, mapping_id, commit_sha, state, attempt, error_code, started_at, finished_at |
| job | id, type, resource_id, idempotency_key unique, state, attempt, next_run_at, lease_until |
| audit_event | id, actor_subject, action, resource_type, resource_id, outcome, correlation_id, occurred_at, details_json_redacted |

Catalog ACL scope permissions VIEW, EDIT_METADATA, MANAGE, REVIEW, HANDOVER. Effective permission = union of authorized grants except explicit blocked/disabled user; native wiki role semantics tested separately. Deny if group cache stale beyond policy. Tenant is single company; no tenant features. Index catalog(type,status), checklist(catalog_id), document_ref(review_due_at), job(state,next_run_at), audit(occurred_at,resource_id).

## 2. REST API (Portal /api/v1)
JSON UTF-8; OIDC session via BFF HttpOnly Secure SameSite cookie, CSRF for mutations; server-side authorization on every object. Pagination cursor + limit <=100; errors {code,message,correlationId}; no raw upstream errors. 401 unauthenticated, 403 no action privilege, 404 hidden object, 409 stale version/conflict, 422 validation, 429 rate limit, 503 dependency unavailable. If-Match version for updates; Idempotency-Key for provisioning and publish.
| Method/path | Permission | Input/result |
|---|---|---|
| GET /me | authenticated | user, groups, capabilities |
| GET /catalogs | VIEW | type, query, cursor → filtered records |
| POST /catalogs | CREATE scope | code,type,name,ownerId,deputyId,classification,templateId,groups → 202 + jobId |
| GET /catalogs/{id} | VIEW | metadata and authorized links |
| PATCH /catalogs/{id} | MANAGE | fields + If-Match |
| POST /catalogs/{id}/relations | MANAGE on source, VIEW target | targetId,kind |
| GET /catalogs/{id}/checklist | VIEW | checklist/status/health |
| PATCH /checklist/{id} | MANAGE | documentRefId, applicability, reason |
| POST /documents/{id}/reviews | EDIT_METADATA | revisionMarker → reviewId |
| POST /reviews/{id}/decision | REVIEW | approve/reject, reason; revision recheck |
| POST /reviews/{id}/publish | authorized publisher | snapshot hash, idempotency key → 202 |
| POST /handovers | HANDOVER | catalogId,fromId,toId,dueAt |
| POST /handovers/{id}/items/{itemId}/accept | assigned recipient | note |
| POST /handovers/{id}/complete | HANDOVER | If-Match; all required items accepted |
| GET /onboarding/me | authenticated | assigned checklist |
| POST /onboarding/items/{id}/complete | assigned recipient | completion acknowledgement |
| POST /git-repos | MANAGE | provider,externalRepoId,branch,credentialRef |
| POST /git-repos/{id}/mappings | MANAGE | allowlisted path,target page |
| POST /git-mappings/{id}/sync | MANAGE | jobId |
| GET /jobs/{id} | job owner or MANAGE scope | status, safe error code |
| GET /reports/health | VIEW/report scoped | aggregates excluding hidden rows |
| GET /audit | AUDIT scoped | filters, cursor, redacted events |

Example create catalog: {"code":"AIRTIME","type":"PRODUCT","name":"Airtime Credit","ownerId":"<uuid>","deputyId":"<uuid>","classification":"RESTRICTED","templateId":"<uuid>","groups":["<uuid>"]}. Response 202 {"id":"<uuid>","status":"PROVISIONING","jobId":"<uuid>"}.

## 3. Git synchronization
Read-only token limited to selected repo; provider host allowlist, fixed branch, file path allowlist (e.g. docs/README.md), no arbitrary URL/SSRF, no symlinks/submodule traversal. Poll 30 min initial or validated webhook; dedupe by mapping + commit/hash. Fetch only designated text file, size max 1 MiB proposed, strip unsafe HTML, external embeds and secrets (scanner or manual review before first publish). Convert Markdown through supported safe API; target Book dedicated Git mirror, user edit disabled. Record commit SHA, path, sync time and source link. If Git deletes file mark SOURCE_MISSING; keep last version and notify owner. If target drift, stop and flag conflict; never overwrite user changes silently. No reverse sync. A sync failure leaves last verified version visible; access revocation from Git does not automatically grant/deny wiki, owner must approve equivalent target audience and revalidate ACL on group change.

## 4. Job consistency
DB transaction writes metadata and job; worker uses row lock SKIP LOCKED + lease, retries transient errors with exponential backoff max 5, dead-letter state FAILED, manual retry. Upstream provisioning uses stable mapping and reconciles ambiguous timeout by lookup before create; do not retry irreversible publish blindly. Review approval captures revision and attachment manifest; recheck before publishing; strict staging publication requires validation of target visibility, attachments, revision integrity. If atomicity unavailable, use controlled maintenance/manual publication and show previous official version until verified. Git mirror write checks expected revision; if API lacks compare-and-set, only service owns write and serialize per page. Poll reconciles archived/deleted pages and ACL mismatch; mismatch blocks portal links and alerts IT; IT revokes incorrect native grants directly.

## 5. State models
Catalog: PROVISIONING → ACTIVE / PROVISIONING_FAILED → ACTIVE → ARCHIVED. Review: REQUESTED → APPROVED / REJECTED / STALE; APPROVED → PUBLISHING → PUBLISHED / PUBLISH_FAILED; change revision invalidates approval. Handover: OPEN → IN_REVIEW → COMPLETED / CANCELLED; completion does not control account deactivation. Sync: PENDING → RUNNING → SUCCESS / FAILED / CONFLICT / SOURCE_MISSING. Audit append-only; user cannot update/delete via app.
