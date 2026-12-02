# Phase 1 — Arabica Knowledge Hub (bản thu gọn)

Trạng thái: **ĐỀ XUẤT — chờ PO duyệt** | Ngày: 02/12/2026

Phase 1 thay thế phạm vi P0 trong `01_PRD.md` cho giai đoạn đầu. Bộ thiết kế đầy đủ (Portal, ACL theo nhóm, review, bàn giao, Git sync...) giữ nguyên làm đích cho Phase 2+.

## 1. Quyết định của PO (02/12/2026)

| # | Quyết định |
|---|---|
| D1 | Phase 1 dùng **BookStack cấu hình sẵn**, không viết Portal. Portal để Phase 2. |
| D2 | Đăng nhập bằng **Google Workspace** của công ty. |
| D3 | Mọi nhân sự đăng nhập được đều **toàn quyền thêm/sửa/xóa** dự án, tài liệu, file. |
| D4 | **Cấm đưa tài liệu nhạy cảm** (tài chính, HR, hợp đồng, thông tin đối tác hạn chế, credential, dữ liệu khách hàng) lên hệ thống trong Phase 1. |

## 2. Phạm vi chức năng

| ID | Chức năng | Cách đáp ứng trên BookStack | Nghiệm thu |
|---|---|---|---|
| P1-01 | Đăng nhập | OIDC với Google (`AUTH_METHOD=oidc`), OAuth consent screen loại **Internal** để chỉ tài khoản Workspace công ty vào được; không có form mật khẩu | Tài khoản công ty vào được; Gmail cá nhân bị từ chối; người chưa đăng nhập không xem được trang/file/ảnh nào |
| P1-02 | Tạo dự án | Dự án = **Book**; Shelf để nhóm (Sản phẩm / Hệ thống / Triển khai / Phòng ban / Công ty) | Nhân viên thường tạo, sửa, xóa được Book |
| P1-03 | Viết tài liệu | Page/Chapter, editor WYSIWYG hoặc Markdown, ảnh, bảng, revision, khôi phục revision; page template chuẩn cho dự án | Tạo/sửa/xóa page, xem lịch sử, khôi phục bản cũ |
| P1-04 | Upload file | Attachment trên page; giới hạn dung lượng; lưu trữ private (`STORAGE_TYPE=local_secure_restricted`) | Upload/tải về được khi đăng nhập; link trực tiếp file/ảnh bị chặn khi chưa đăng nhập; file quá giới hạn bị từ chối |
| P1-05 | Lưu Git link | Quy ước: tag `git` = URL repo trên Book, và page "Repository" trong template dự án (repo, branch, mô tả) | Tìm `[git]` ra danh sách dự án có repo; link mở đúng repo |
| P1-06 | Đọc nội dung đã publish | Bản nháp chỉ tác giả thấy; bấm lưu là publish cho mọi người | Người khác không thấy nháp; thấy ngay sau khi lưu |
| P1-07 | Tìm kiếm | Search nội dung page native (không index nội dung file) | Tìm được theo từ khóa trong page và theo tag |
| P1-08 | Phục hồi khi xóa nhầm | Recycle bin, tăng thời gian giữ (`RECYCLE_BIN_LIFETIME=90`), chỉ admin khôi phục | Xóa Book/Page rồi admin khôi phục đủ nội dung và file |
| P1-09 | Nhật ký | Audit log native (tạo/sửa/xóa, đăng nhập) | Admin xem được ai xóa gì, lúc nào |

Ngoài phạm vi Phase 1: Portal, phân quyền theo nhóm/dự án, review/duyệt, bàn giao, onboarding, Git sync, health score, full-text file đính kèm.

## 3. Vai trò

- **Nhân viên** (role mặc định khi tự đăng ký lần đầu qua Google): xem/tạo/sửa/xóa toàn bộ Shelf, Book, Chapter, Page, Attachment; dùng page template. Không quản trị user, role, cài đặt, recycle bin.
- **Admin** (2 người do PO chỉ định): cài đặt hệ thống, user/role, recycle bin, audit log. Gán sau khi người đó đăng nhập lần đầu; tài khoản admin mặc định của BookStack bị vô hiệu.

## 4. Hạ tầng

Docker Compose một host: reverse proxy TLS → BookStack (image pin theo version + digest) → MariaDB. Volume riêng cho DB và uploads. Chỉ mở 443 trong mạng nội bộ/VPN. Domain là subdomain của domain công ty (Google yêu cầu redirect URI HTTPS trên domain hợp lệ; DNS có thể chỉ phân giải nội bộ).

Backup: hằng ngày dump MariaDB + nén thư mục uploads/config, mã hóa, copy sang nơi lưu trữ khác host, giữ 30 bản ngày. RPO Phase 1 = 24h (thấp hơn mức 1h trong HLD, chấp nhận cho giai đoạn đầu). Diễn tập restore trước go-live.

## 5. Rủi ro đã biết

| Rủi ro | Xử lý Phase 1 |
|---|---|
| Ai cũng xóa được | Revision + recycle bin 90 ngày + audit log + backup |
| BookStack không quét malware khi upload | Quét định kỳ thư mục uploads bằng ClamAV và cảnh báo (phát hiện sau, không chặn trước) — cần PO chấp nhận |
| Tài liệu nhạy cảm bị đưa lên | Quy chế D4 hiển thị ở trang chủ + admin rà soát; Phase 2 mới có ACL |
| Nhân sự nghỉ việc | Disable tài khoản Google → không đăng nhập lại được; phiên BookStack đang mở cần admin xóa session/khóa user (runbook) |

## 6. Kế hoạch

| Tuần | Việc |
|---|---|
| W1 | Repo + Docker Compose local; Google OAuth client; cấu hình login, role, storage |
| W2 | Template dự án, quy ước Git link, backup/restore, staging trên server nội bộ |
| W3 | Pilot 2–3 dự án với 5–10 người, sửa theo phản hồi, go-live |

## 7. Cần PO/IT cung cấp

1. Server (VM) nội bộ và quyền truy cập.
2. Subdomain + chứng chỉ TLS (hoặc cho phép dùng ACME DNS).
3. Google Workspace admin tạo OAuth client (Internal) — redirect URI do dev cung cấp.
4. Nơi lưu backup ngoài host.
5. Danh sách 2 admin.
6. Git remote cho repo này (lah cần remote + CI để chạy tự động).
