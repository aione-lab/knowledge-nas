# Upload file đính kèm — Knowledge Hub Phase 1

Spec `docs/specs/PHASE1.md` P1-04: nhân viên đính kèm file vào page, tải về khi đã đăng nhập; file quá giới hạn bị từ chối; link trực tiếp tới file/ảnh không mở được nếu chưa đăng nhập. Quét malware cho file đã upload: `docs/guides/malware-scan.md`.

## 1. Cấu hình

| Lớp | Cấu hình | Mặc định | Tác dụng |
|---|---|---|---|
| BookStack | `STORAGE_TYPE=local_secure_restricted` (cố định trong compose) | — | File đính kèm và ảnh lưu ngoài web root (`www/files`, `www/images` trong volume `bookstack_config`). Mọi lượt tải đi qua BookStack và kiểm quyền xem page chứa file. |
| BookStack | `FILE_UPLOAD_SIZE_LIMIT` | `50` | Giới hạn mỗi file đính kèm/ảnh, tính bằng MB. BookStack đếm 1 MB = 1000 KiB, nên `50` nhận file tới 51.200.000 byte. File lớn hơn bị báo lỗi ngay trên giao diện (API trả 422). |
| Caddy | `PROXY_MAX_BODY` | `55MB` | Trần cứng cho mọi request body (MB = 10^6 byte). Request lớn hơn bị trả 413 trước khi tới PHP, tránh chiếm băng thông/đĩa tạm. Để cao hơn `FILE_UPLOAD_SIZE_LIMIT` vài MB cho phần multipart. |
| PHP (trong image) | `upload_max_filesize`, `post_max_size` | `100M` | Image linuxserver đặt sẵn trong `/config/php/php-local.ini`. Cao hơn trần Caddy (khi `PROXY_MAX_BODY` dưới 100 MB) nên không phải lớp chặn; không cần sửa. |

Muốn đổi giới hạn: sửa cả `FILE_UPLOAD_SIZE_LIMIT` và `PROXY_MAX_BODY` trong `deploy/.env`, rồi `docker compose ... up -d` (tạo lại container `bookstack` và `proxy`). Nếu nâng quá ~95 MB thì phải nâng thêm hai dòng PHP trong `/config/php/php-local.ini` của volume `bookstack_config` (file này nằm trong volume, được backup cùng dữ liệu) và khởi động lại `bookstack`.

## 2. Kiểm tra tự động

`scripts/upload-test.sh` chạy trên stack đang chạy (CI chạy sau smoke test). Script cần tài khoản admin mặc định của cài đặt mới (`admin@admin.com` / `password`) và `AUTH_METHOD=standard`, nên chỉ dùng cho CI và stack thử, **không chạy trên production**. Nó tạo một book tạm, kiểm:

- upload file đính kèm qua API, tải lại qua `/attachments/<id>` bằng phiên đăng nhập, so đúng từng byte;
- file sát giới hạn được nhận; file vượt `FILE_UPLOAD_SIZE_LIMIT` bị BookStack từ chối (422); body vượt `PROXY_MAX_BODY` bị Caddy từ chối (413);
- upload ảnh vào gallery, xem được khi đăng nhập;
- chưa đăng nhập: `/attachments/<id>` và URL ảnh chuyển về `/login`, API trả 401, đoán đường dẫn lưu trên đĩa không ra file;
- thư mục public `www/uploads` (nginx phục vụ không cần đăng nhập) trống.

Cuối cùng xóa book tạm (book vào recycle bin). Chạy local với override subnet:

```bash
KH_COMPOSE_OVERRIDE=~/.config/arabica-knowledge/compose.local.yml scripts/upload-test.sh
```

## 3. Kiểm tay trên staging (sau khi bật SSO Google)

1. Đăng nhập bằng tài khoản công ty, mở một page → *Attachments* → upload file PDF vài MB → tải về, mở được.
2. Upload file khoảng 60 MB → giao diện báo lỗi, file không xuất hiện trong danh sách.
3. Copy link file đính kèm (`/attachments/<id>`) và link ảnh trong page (chuột phải → copy image address), mở trong cửa sổ ẩn danh → bị chuyển về trang đăng nhập, không thấy nội dung.

## 4. Lưu ý vận hành

- Không đổi `STORAGE_TYPE`: với `local`, ảnh nằm trong `www/uploads` và ai có link cũng xem được, không cần đăng nhập; với `local_secure`, ảnh cần đăng nhập nhưng bỏ qua quyền xem của page chứa ảnh (sẽ thành vấn đề khi Phase 2 phân quyền theo dự án). Nếu từng chạy với kiểu khác, `scripts/upload-test.sh` sẽ báo file trong thư mục public.
- Link trực tiếp tới file chỉ chặn người **chưa đăng nhập**. Phase 1 mọi nhân viên xem được mọi nội dung (spec §3), nên ai đăng nhập cũng tải được mọi file — đúng thiết kế, không phải lỗi.
- File đính kèm không được index nội dung khi tìm kiếm (spec P1-07); đặt tên file rõ ràng.
