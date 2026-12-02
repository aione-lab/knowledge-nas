# UI/UX Specification
Web responsive; ưu tiên dùng editor và navigation BookStack nguyên bản, Portal giao diện sáng, tiếng Việt có thuật ngữ Anh. WCAG 2.1 AA là mục tiêu thiết kế, chưa chứng nhận. Desktop sidebar, mobile drawer; keyboard navigation, focus, label, error accessible.

| Screen | Thành phần | Hành vi |
|---|---|---|
| Login | logo, SSO button, support | redirect IdP; không có form mật khẩu thường |
| Dashboard | catalog được phép, hồ sơ thiếu, việc của tôi, link wiki search | filter phòng ban; card drill-down; không hiển thị số liệu cấm |
| Catalog | tab Sản phẩm/Hệ thống/Triển khai/Phòng ban | search, filter, sort, cursor, create theo quyền |
| Catalog detail | overview, owner/deputy, relations, hồ sơ, Git, lịch sử | link wiki; trạng thái provisioning; checklist và review |
| Create catalog | type, code, name, owner, deputy, classification, template, groups | preview cấu trúc; validate; confirm scope |
| Wiki | shelf/book/chapter/page tree, editor, attachments, revisions | BookStack native; breadcrumb và link về Portal khi hỗ trợ |
| Review queue | tài liệu, revision, due date, reviewer | open draft, approve/reject reason; stale warning |
| Handover | case list, stepper, item checklist | xác nhận từng item; hoàn tất có đối soát; offboard độc lập |
| Onboarding | assigned reading checklist | mở tài liệu, xác nhận đã đọc; không coi click là đọc hiểu |
| Git | repo, branch, path, target, last commit, status | manual sync, conflict, source missing; không hiện token |
| Reports | health by scope, overdue, missing owner | drill-down và export metadata theo quyền |
| Admin | group mapping, templates, jobs, audit | privileged; thay đổi quyền phải xác nhận và audit |

## Wireframe desktop
```
┌──────────────────────────────────────────────────────────┐
│ Arabica Knowledge Hub   [Tìm kiếm tài liệu ↗]    [User] │
├─────────────────┬────────────────────────────────────────┤
│ Tổng quan       │ Airtime Credit   [Restricted]         │
│ Sản phẩm        │ Owner / Deputy / Thị trường          │
│ Hệ thống        │ [Tổng quan] [Hồ sơ] [Git] [Lịch sử]    │
│ Triển khai      │ Health  78%   (minh họa)              │
│ Kho tri thức ↗  │ BRD          Đã duyệt     [Mở wiki]  │
│ Việc của tôi    │ Runbook      Cần cập nhật [Mở wiki]  │
│ Bàn giao        │ API spec     Thiếu        [Gán link] │
│ Báo cáo         │                                        │
└─────────────────┴────────────────────────────────────────┘
```
Search header dẫn vào native wiki search; Catalog search chỉ metadata. Không hứa single combined search ở V1. Mọi màn có loading, empty, 403/404, retry lỗi, stale/version conflict; hide button không thay thế backend authorization. Không hiển thị tên tài liệu restricted trong notification cho người chưa có quyền. Demo data chỉ giả lập; không dùng tài liệu thật trong staging.
