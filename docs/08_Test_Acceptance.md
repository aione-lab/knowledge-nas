# Test Plan & Acceptance
Môi trường staging; dữ liệu giả lập; tài khoản employee A/B, editor, owner, reviewer, publisher, head, admin, disabled, anonymous. Kiểm tra web UI lẫn API, direct URLs, export, attachments, search. Evidence gồm case ID, version, test account/group, expected/actual, timestamp, log redacted; QA ký kết quả. Không có case nào được tuyên bố đã chạy.

| ID | Kịch bản | Kỳ vọng |
|---|---|---|
| T01 | SSO valid/MFA, anonymous, wrong group | đúng role, deny không có nhóm |
| T02 | remove group, disable user, thử session cũ | deny wiki/portal/file trong SLA <=15 phút |
| T03 | A thử URL page/file/image của B, API ID khác | 403/404; không leak metadata |
| T04 | search keyword bí mật, dashboard counts | không snippet/title/count cấm |
| T05 | kết hợp role, inheritance, move/copy page | không mở rộng quyền ngoài dự kiến |
| T06 | catalog provision timeout và retry | một catalog, một binding; không public |
| T07 | create/edit revision, rollback | lịch sử đúng; audit; quyền giữ nguyên |
| T08 | upload PDF hợp lệ, file quá lớn, MIME giả, EICAR | allow hợp lệ, reject/quarantine trước truy cập |
| T09 | review self-approval, edit after approve | deny self theo policy; stale revision |
| T10 | strict publish, file manifest change, retry fail | bản cũ giữ nguyên, không lộ draft; approve đúng revision |
| T11 | Git sync allowed path, duplicate webhook, timeout | một version hợp lệ, commit trace |
| T12 | Git delete/drift/secret/path traversal | stop/alert, giữ bản cuối, không overwrite |
| T13 | health thiếu item/NA/expired | đúng công thức, không chia 0 |
| T14 | handover chưa đủ items/đủ items | không complete khi thiếu, transfer auditable |
| T15 | onboarding link bị thu hồi quyền | deny link, không lộ thông tin |
| T16 | audit read/download/permission/export | identity/resource/outcome đúng theo policy |
| T17 | SSRF/XSS/CSRF/rate limit | blocked, no secret leak |
| T18 | backup restore mất host | RPO<=1h, RTO<=4h, file/ACL đúng |
| T19 | load 20 concurrent, 10k pages synthetic | P95 theo HLD; không lỗi quyền |
| T20 | staging upgrade BookStack | SSO/ACL/API/editor/sync regression pass |
| T21 | migrate duplicate, mismatched hash, confidential | quarantine, reconcile, owner acceptance |
| T22 | accessibility mobile/keyboard/Vietnamese | navigation, text, labels usable |
| T23 | service token and job ACL drift | least privilege, failure alert, no global token exposure |
| T24 | IdP/Git/wiki outage | fail closed for restricted access, bounded retry, safe errors |

## Nghiệm thu theo gate
G0 POC: SSO/group mapping/revoke, private images/files, ACL/search, API required operations, attachment scanning approach, audit coverage. G1 MVP: T01–T08, T16–T20, T22–T24 applicable, zero unresolved critical/high. G2 workflow: T09–T15 and regression. G3 migration: T21, owner signoff, restore drill and operational handover. Nếu strict publish chưa đạt T10, không đưa tài liệu cần pre-approval lên workflow chưa an toàn; nếu scan fail closed chưa đạt T08, tắt upload tự do. Không go-live khi ACL/revoke/restore gate fail. UAT: đại diện kỹ thuật, kinh doanh, vận hành và IT/Security cùng ký.
