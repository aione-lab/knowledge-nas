# Arabica Knowledge Hub

Nơi lưu tài liệu chính thức của các dự án, sản phẩm và hệ thống Arabica. Mục tiêu: mỗi dự án có một chỗ duy nhất để tìm tài liệu, người mới vào hoặc nhận bàn giao không phải hỏi lại từ đầu.

## Tìm nhanh

| Bạn cần | Vào đâu |
|---|---|
| Tài liệu của một sản phẩm/dịch vụ | Danh mục **Sản phẩm** |
| Tài liệu một hệ thống kỹ thuật (gateway, core, nền tảng) | Danh mục **Hệ thống** |
| Thông tin triển khai cho một đối tác/thị trường | Danh mục **Triển khai** |
| Quy trình, biểu mẫu của phòng ban | Danh mục **Phòng ban** |
| Kiến thức chung, hướng dẫn, quy chế | Danh mục **Công ty** |
| Từ viết tắt viễn thông (MO, MT, OCS, BCCS…) | Dự án **Kiến thức nền viễn thông** → *Thuật ngữ & từ viết tắt* |
| Tất cả dự án có Git repo | Gõ `[git]` vào ô tìm kiếm |

## Cách tổ chức

| Tên trên hệ thống | Là gì | Ví dụ |
|---|---|---|
| **Danh mục** | Nhóm lớn | Sản phẩm, Hệ thống |
| **Dự án** | Một sản phẩm / hệ thống / lần triển khai | SMS Gateway, Airtime Credit |
| **Phần** | Nhóm tài liệu trong dự án | Kiến trúc, Vận hành |
| **Tài liệu** | Một tài liệu cụ thể | HLD, Runbook, API spec |

Bắt đầu một dự án mới: xem tài liệu **Cách tạo dự án và tài liệu**.

## Quy chế Phase 1 — đọc trước khi đưa tài liệu lên

Giai đoạn này **mọi nhân viên đăng nhập đều xem và sửa được mọi tài liệu**. Vì vậy:

- **KHÔNG** đưa lên: mật khẩu, khóa SSH, API key, token, chuỗi kết nối DB; dữ liệu khách hàng/thuê bao thật; hợp đồng, giá, tài chính, lương, hồ sơ nhân sự; thông tin đối tác có điều khoản bảo mật.
- Cấu hình hệ thống: ghi **tên biến và nơi lấy giá trị**, không ghi giá trị bí mật.
- Mỗi dự án cần có **owner** (người chịu trách nhiệm nội dung) ghi trong tài liệu Tổng quan.
- Xóa nhầm vẫn khôi phục được: lịch sử phiên bản của từng tài liệu, hoặc nhờ admin lấy lại từ thùng rác (giữ 90 ngày).

Thấy thông tin nhạy cảm trên hệ thống: báo ngay admin để gỡ.
