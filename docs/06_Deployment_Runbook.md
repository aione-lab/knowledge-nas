# Deployment & Operations Runbook
## 1. Sizing giả định
50 users, 20 concurrent, 100 GB files. Pilot VM 4 vCPU/8 GB RAM/150 GB SSD nếu dữ liệu nhỏ; production khởi điểm 8 vCPU/16 GB RAM/300 GB SSD (mở rộng theo inventory, ít nhất 30% dung lượng trống); backup off-host dung lượng theo retention. Không cam kết hiệu năng trước benchmark. Ubuntu LTS, Docker Engine/Compose, TLS reverse proxy, private DNS, corporate IdP. On-premise hoặc private VM cloud dùng cùng stack; cloud security group/private subnet, no public DB.

## 2. Topology và cấu hình
Services: proxy, bookstack, mariadb, portal-api, portal-web, postgres, worker, malware scanner (nếu tích hợp được), audit collector/agent, metrics/backup jobs. Pin versions/digests; chọn image nguồn tin cậy, scan CVE và license; không mặc định image cộng đồng là official. Volume DB/file/config persistent; separate DB users; secret manager hoặc mounted secret với quyền tối thiểu; không commit .env thật. BookStack config app URL, OIDC issuer/client/secret, private image storage, attachment policy; tra docs đúng release. Portal config issuer, audience/client, catalog group mapping, wiki API base URL/token ref, Git allowlist, TZ. SSO redirect exact, secure cookies, proxy trusted headers. Firewall chỉ 443 từ mạng/VPN; quản trị qua bastion; outbound allowlist IdP/Git/update.

## 3. Quy trình deploy
1. Provision VM, DNS, TLS, backup target, monitoring; ghi asset owner.
2. Tạo staging IdP clients/groups; kiểm tra login + deny + deprovision.
3. Deploy BookStack + MariaDB private; kiểm tra private image/file, audit, API.
4. Deploy Portal migrations (Flyway), frontend, worker; seed templates/groups; provision sandbox catalog.
5. Chạy smoke, ACL, upload, restore và load tests; ký gate.
6. Production deploy bằng artifact đã test; backup trước migration; kiểm tra health endpoints, SSO, wiki page, permission, sync.
7. Import pilot; mở quyền theo từng phòng; hỗ trợ onboarding; theo dõi 2 tuần.

## 4. CI/CD
PR review → unit/integration → dependency/SAST/secret scan → build image digest + SBOM → staging migrations → e2e → manual approval production. Không auto-update BookStack production. Mỗi release chạy regression SSO, native ACL, upload, API compatibility. Rollback app image khi schema compatible; nếu migration destructive, dùng tested restore và tính mất dữ liệu, không downgrade DB tùy tiện.

## 5. Backup/restore
RPO 1h mục tiêu: hourly coordinated backup/DB log strategy + file snapshot đồng bộ metadata/file; Portal DB riêng nhưng backup manifest cùng thời điểm logical. Daily full encrypted backup + immutable off-host copy, giữ key riêng. Kiểm tra checksum, job success; restore staging hàng tháng. Nếu file snapshot và DB không nhất quán, restore thất bại gate. Restore: isolate old host → provision clean stack/version → restore MariaDB/PG, files, config, encryption keys → migrate nếu phù hợp → kiểm tra ACL/SSO, sample attachments, document links, job states → switch DNS → verify RTO/RPO. Không replay job publish/sync trước reconcile.

## 6. Monitoring & incident
Metrics: uptime, 5xx, latency P95, DB connections/disk, queue age, sync failures, backup age, IdP failure, audit collector lag. Alert: service down >2min, backup age >75min, disk >75% warn/>90% critical, repeated ACL mismatch or failed publish; tune pilot. IT on-call: triage → containment (disable access, token rotate, block egress) → preserve audit → recover → RCA. Security incident notify BOD/owner theo quy chế nội bộ. Runbook offboarding: IdP disable, native/Portal revoke, Git token/key revoke theo trách nhiệm, transfer owner, test old cookie and direct links, evidence ticket. Runbook upstream upgrade: check release notes/CVE, backup, staging migration, regression, approved window, rollback plan.

## 7. RACI
IT Ops chịu hạ tầng/backup; Security chịu quyền và incident; Product/BA chịu template/catalog; Head chịu chất lượng và bàn giao; Dev chịu Portal integration; QA chịu nghiệm thu; BOD phê duyệt policy/go-live. Chi phí cloud/hardware và nhân công chưa có báo giá; estimate sau inventory.
