# HLD — Kiến trúc hệ thống
## 1. Sơ đồ logic
```mermaid
flowchart TD
 U[Browser] --> P[Reverse proxy TLS]
 U --> I[Corporate IdP]
 P --> W[BookStack PHP/Laravel]
 P --> A[React Portal / Spring Boot API]
 W --> M[(MariaDB)]
 W --> F[(Private files)]
 A --> D[(PostgreSQL)]
 A --> J[Background jobs]
 J --> W
 J --> G[Git API allowlist]
 W --> L[Audit collector]
 A --> L
 P --> L
 M --> B[Encrypted backup]
 D --> B
 F --> B
```
Hai hostname nội bộ cùng IdP; BookStack giữ editor, revision, content ACL, search trang và file; Portal giữ catalog, lifecycle, checklist, review, handover, sync mappings. Không nhúng iframe để tránh rủi ro phiên/CSP; điều hướng deep link. Không đồng bộ toàn bộ nội dung sang Portal; không có global content search riêng V1.

## 2. Phân ranh giới và quyền
IdP là nguồn identity/group; group mapping vào BookStack role và Portal scope. BookStack là enforcement point của nội dung; Portal enforcement cho metadata. Catalog visibility chỉ mở nếu group scope được cấp; mỗi link phải kiểm tra quyền ở BookStack khi truy cập. Portal không proxy nội dung bằng service token. Tách nhóm tài liệu tài chính/HR/hợp đồng thành Book riêng; quyền admin đặc biệt có giám sát. Không tạo role có quyền toàn bộ nội dung cho user thường. Quyền Portal không mở rộng ACL wiki tự động ngoài workflow provision được duyệt.

## 3. Nguồn dữ liệu
| Data | Source of truth |
|---|---|
| Identity, group | Corporate IdP |
| Wiki content, file, revision | BookStack |
| Catalog, owner, checklist, approval record | Portal PostgreSQL |
| Git-managed doc | Git, bản mirror chỉ đọc ở wiki |
| Audit | collector riêng, bản nguồn ứng dụng |

## 4. Tích hợp
Dùng REST API chính thức phiên bản đã pin; PoC xác minh endpoints, ACL, revision, role, page/attachment, webhooks. Tài khoản service theo phạm vi riêng cho provisioning/Git; secret vault; token không gửi client. Không dùng DB trực tiếp, không scrape giao diện. Webhook nếu hỗ trợ dùng để báo thay đổi, polling đối soát là cơ chế dự phòng. Nếu API thiếu khả năng, thao tác thủ công qua UI trước; plugin/theme tối thiểu chỉ sau ADR và regression test.

## 5. NFR đề xuất
50 user, 20 concurrent giả định, 10.000 trang và 100 GB file cho sizing ban đầu (cần inventory). P95 trang thường <=2s, tìm kiếm <=3s, Portal API read <=500ms trong môi trường pilot; không tính upload lớn hoặc IdP login. Availability 99.5%/tháng đề xuất, RPO 1h, RTO 4h; phải chứng minh restore. Responsive desktop/tablet/mobile browser. Tiếng Việt Unicode, timezone lưu UTC hiển thị Asia/Ho_Chi_Minh. Không có truy cập internet công khai trừ khi có phê duyệt bảo mật.

## 6. Kiến trúc triển khai
MVP Docker Compose single host (không HA), backup độc lập host. Production có thể tách DB/backup/collector. Reverse proxy chỉ expose HTTPS, DB không public; VPN hoặc private network. Staging tách secrets, DB, IdP clients, không copy dữ liệu thật chưa ẩn danh. Không Kubernetes, Kafka, Elasticsearch ở MVP. BookStack native DB MariaDB; Portal PostgreSQL riêng. Dùng phiên bản stable còn hỗ trợ tại sprint 0, pin digest, không dùng latest.

## 7. ADR
ADR01 chọn BookStack vì phù hợp người phi kỹ thuật và wiki structured; cần POC. ADR02 sidecar Portal thay vì fork; tránh tăng nợ nâng cấp. ADR03 Git one-way; không đẩy tài liệu mật ra Git tự động. ADR04 ACL native là nguồn quyền nội dung; metadata Portal deny by default; không cấp admin toàn cục cho BOD. ADR05 không AI. ADR06 file search chỉ tên metadata/trang trong MVP; index nội dung PDF/Office là phase sau với ACL test. ADR07 strict publishing cần staging boundary; không giả định BookStack có workflow duyệt chính thức.
