# Templates chuẩn
Mỗi page có title, mã tài liệu, owner/deputy, classification, status, revision, updated date, review due, nguồn tham chiếu; metadata Portal hoặc page header theo khả năng. Không đưa thông tin mật vào title/notification.

## PRODUCT template
Bắt buộc: Overview (mục tiêu, đối tượng, owner, thị trường, KPI); BRD/PRD (scope, actors, rules, acceptance); Architecture links (systems, dependencies, Git); Operations overview (SLA, monitor, escalation); Release/UAT links; Onboarding guide. Tùy áp dụng: pricing/contract link vùng confidential, roadmap, FAQ, incident summaries.
## SYSTEM template
Bắt buộc: Overview (purpose, owner, interfaces); HLD (context, component diagram, dependencies, NFR); LLD/API/DB links; Repository & release; deployment guide; monitoring/runbook; backup/DR; security and access request; troubleshooting; test evidence. Không ghi credential. Tùy áp dụng: capacity model, performance results.
## DEPLOYMENT template
Bắt buộc: customer/market, product/system links, environment inventory (restricted), integration spec, configuration references (no secrets), deployment checklist, UAT/acceptance, monitoring/SLA/escalation, incident history, changes. Tùy áp dụng: commercial contract link restricted.
## DEPARTMENT template
Bắt buộc: scope/responsibilities, roles, SOP index, onboarding, contact roles, forms, review calendar. Tùy áp dụng: KPI and reports, training material, strategy restricted.
## COMPANY WIKI template
Policy, process, approved forms, common FAQ, IT help, onboarding, document governance; owner/reviewer mandatory per policy.

## Runbook mẫu
1. Mục đích và phạm vi; 2. Điều kiện truy cập; 3. Kiểm tra sức khỏe; 4. Triệu chứng/alert; 5. Chẩn đoán an toàn; 6. Biện pháp phục hồi/rollback; 7. Xác minh; 8. Escalation; 9. Evidence và RCA; 10. Lịch review.
## Biên bản bàn giao mẫu
Case ID, phạm vi, người giao/nhận, ngày hiệu lực, list tài liệu + revision, nhiệm vụ đang mở, nhóm quyền cần cấp/thu hồi, owner/deputy mới, xác nhận từng item, Head approve, IT ticket offboarding độc lập. Không chứa password.
## Review mẫu
Document ID, revision/hash, classification, reviewer, checklist completeness/correctness/security, decision/reason, due date, official publication reference, timestamp.
