# Nội dung khởi tạo (FEAT-002)

Cấu trúc ban đầu của Knowledge Hub được quản lý trong repo, ở `content/seed/`:

| Thành phần | Nội dung |
|---|---|
| 5 danh mục | Sản phẩm, Hệ thống, Triển khai, Phòng ban, Công ty |
| Dự án *Hướng dẫn sử dụng Knowledge Hub* | Trang chủ (quy chế lưu trữ, tìm nhanh), Cách tạo dự án và tài liệu |
| Dự án *Mẫu tài liệu* | 4 mẫu: Tổng quan dự án, Kiến trúc hệ thống, Runbook vận hành, Repository & Git |
| Dự án *Kiến thức nền viễn thông* | Tổng quan mạng di động, thành phần mạng lõi, VAS (MO/MT…), tính cước OCS/BSS/BCCS, bảng từ viết tắt |

`content/seed/manifest.json` khai báo cấu trúc; mỗi tài liệu là một file Markdown. Script chuyển Markdown sang HTML nên tài liệu mở bằng trình soạn thảo trực quan như tài liệu bình thường.

## Chạy

Cần API token của một tài khoản Admin (Hồ sơ → API Tokens; token chỉ dùng cho lần chạy, xong thì xóa).

```bash
export KH_API_TOKEN_ID=<token-id> KH_API_TOKEN_SECRET=<token-secret>
scripts/seed-content.sh            # tạo những gì còn thiếu, không đụng cái đã có
scripts/seed-content.sh --update   # ghi đè tài liệu seed bằng nội dung trong repo (lưu thành revision mới)
```

Biến tùy chọn: `KH_BASE_URL` (mặc định `APP_URL`), `KH_INSECURE=1` cho stack local tự ký, `KH_ENV_FILE` / `KH_COMPOSE_OVERRIDE` như các script khác (bản chạy sau nginx: thêm `deploy/compose.behind-proxy.yml`).

Script làm hai bước:

1. Qua REST API: tạo danh mục, dự án, tài liệu theo tên — đã có thì bỏ qua.
2. Qua `artisan tinker` (dịch vụ của BookStack, không sửa SQL): đánh dấu 4 trang "Mẫu:" là mẫu tài liệu và đặt trang chủ là tài liệu *Trang chủ*. API không làm được hai việc này.

## Lưu ý

- Sau khi đưa lên, nội dung thuộc về người dùng: ai cũng sửa được trên web. **Không chạy `--update`** trên bản thật nếu mọi người đã chỉnh các tài liệu seed — sẽ ghi đè (bản cũ vẫn còn trong lịch sử sửa đổi).
- Đổi tên tài liệu trên web thì lần chạy sau script sẽ tạo bản mới theo tên cũ. Khi đó sửa tên trong `manifest.json` cho khớp.
- Nội dung viễn thông là kiến thức chung, không có số liệu thật của nhà mạng. Các mục có nhiều nghĩa (CC) hoặc phụ thuộc thị trường (BCCS) cần owner dự án xác nhận lại.

## Kiểm tra

`scripts/seed-test.sh` (chạy trong CI trên stack mới): đủ 5 danh mục, đủ tài liệu và cờ mẫu, trang chủ đúng, chạy lần hai không tạo thêm, dự án gắn tag `git=<URL>` hiện khi tìm `[git]`.

Kiểm tay (cần 2 tài khoản): người A tạo tài liệu, lưu nháp không xuất bản → người B không thấy trong dự án và trong tìm kiếm; A xuất bản → B thấy.
