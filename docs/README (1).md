# Arabica Knowledge Hub — V1.0
Bộ thiết kế đề xuất | 02/12/2026 | Nội bộ

## Quyết định BA
50 nhân sự; web responsive; nội bộ; tận dụng mã nguồn mở; on-premise/private cloud; SSO công ty; soạn trực tuyến và upload; Git chỉ liên kết và đồng bộ tài liệu; không AI; toàn bộ phòng ban.

## Quyết định kiến trúc
BookStack là lõi wiki, MariaDB là DB lõi; Portal Spring Boot + React + PostgreSQL quản trị danh mục, checklist, phê duyệt, bàn giao; không ghi trực tiếp DB BookStack. SSO dùng IdP công ty qua OIDC hoặc SAML bridge sau POC. Hai ứng dụng dùng chung IdP nhưng phiên riêng. Không dùng tài khoản API toàn quyền cho truy vấn người dùng.

## Thứ tự đọc
1. docs/01_PRD.md — nghiệp vụ và phạm vi.
2. docs/02_HLD.md — kiến trúc và quyết định kỹ thuật.
3. docs/03_LLD_Data_API.md — mô hình dữ liệu, API, đồng bộ.
4. docs/04_Security.md — phân quyền và threat model.
5. docs/05_UI_UX.md — màn hình và luồng.
6. docs/06_Deployment_Runbook.md — triển khai, vận hành, DR.
7. docs/07_Migration_Governance.md — nhập liệu, quy chế.
8. docs/08_Test_Acceptance.md — kiểm thử và nghiệm thu.
9. docs/09_Backlog.csv — backlog có tiêu chí nghiệm thu.
10. docs/10_Templates.md — mẫu tài liệu chuẩn.
11. docs/11_Research.md — nguồn và POC gate.
12. AGENTS.md — hướng dẫn coding agent.

Đây là hồ sơ thiết kế chưa được triển khai/kiểm thử. Cần chốt IdP, Git provider, hạ tầng, dung lượng, phân loại dữ liệu và nhân sự triển khai trong sprint 0. Không có source code ứng dụng chạy được trong gói này.
