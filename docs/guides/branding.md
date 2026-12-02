# Giao diện Arabica: logo và thuật ngữ

BookStack mặc định gọi nội dung là Giá sách / Sách / Chương / Trang. Knowledge Hub dùng để lưu tài liệu dự án nên đổi thành:

| BookStack | Knowledge Hub | Dùng cho |
|---|---|---|
| Giá sách (Shelf) | **Danh mục** | Sản phẩm, Hệ thống, Triển khai, Phòng ban, Công ty |
| Sách (Book) | **Dự án** | Một dự án/sản phẩm/hệ thống |
| Chương (Chapter) | **Phần** | Nhóm tài liệu trong dự án (Kiến trúc, Vận hành…) |
| Trang (Page) | **Tài liệu** | Một tài liệu |

"Trang" theo nghĩa trang web (trang chủ, chân trang, đầu trang, trang cài đặt) giữ nguyên.

## Cách làm

Dùng **theme** chính thức của BookStack, không sửa mã nguồn:

- `deploy/theme/arabica/lang/vi/*.php` — chỉ chứa các chuỗi tiếng Việt bị ghi đè (~310 chuỗi), các chuỗi khác lấy từ bản gốc. Sinh tự động từ `lang/vi` của BookStack v26.09.3 rồi sửa tay các câu mà "trang" mang nghĩa trang web.
- `deploy/theme/arabica/public/logo.jpg` — logo, phục vụ tại `/theme/arabica/logo.jpg`.
- Compose mount thư mục theme vào container (read-only) và đặt `APP_THEME=arabica`.
- Các thiết lập nằm trong DB (tên ứng dụng, đường dẫn logo, màu, CSS cho logo) áp bằng `scripts/apply-branding.sh` — chạy lại được nhiều lần, cần chạy lại sau khi restore lên stack mới.

Chỉ đổi giao diện tiếng Việt. Người dùng tự chọn tiếng Anh trong hồ sơ sẽ vẫn thấy Shelf/Book/Chapter/Page.

## Triển khai

```bash
chmod -R o+rX deploy/theme   # container chạy bằng uid khác chủ thư mục, cần quyền đọc
dc up -d bookstack
scripts/apply-branding.sh    # KH_ENV_FILE / KH_COMPOSE_OVERRIDE như backup.sh
```

Kiểm tra: `curl -sI https://<domain>/theme/arabica/logo.jpg` trả 200; menu trên cùng hiện "Danh mục", "Tất cả dự án".

## Khi nâng version BookStack

Bản mới có thể thêm hoặc đổi chuỗi. Sau khi nâng: so `lang/vi` mới với bản cũ, thêm các key mới có chữ sách/chương/trang vào theme, kiểm tra theme còn hợp lệ (`php -l`).
