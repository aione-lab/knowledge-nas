# Đăng nhập SSO bằng mail công ty (Google Workspace)

Áp dụng cho: Arabica Knowledge Hub Phase 1 — BookStack v26.09.3 (`deploy/docker-compose.yml`).
Người thực hiện: IT (quản trị server) + Google Workspace admin.
Đã đối chiếu với mã nguồn BookStack v26.09.3 trong image đang pin và **đã chạy thật** với Google Workspace công ty (02/12/2026, bản chạy sau nginx — xem `deploy-behind-nginx.md`).

## 1. Cơ chế

- BookStack dùng **OpenID Connect** với Google (`AUTH_METHOD=oidc`, issuer `https://accounts.google.com`, tự discover endpoint).
- Lần đầu nhân viên bấm "Đăng nhập với Google", BookStack tự tạo tài khoản và gán **role mặc định khi đăng ký**. Không có form mật khẩu.
- Định danh người dùng là claim `sub` của Google (ID cố định, không đổi khi đổi tên/email). Không dùng email làm định danh vì email có thể được cấp lại cho người khác.
- Chặn người ngoài bằng OAuth app chế độ **Internal**: Google chỉ cho tài khoản thuộc Workspace công ty đăng nhập.
- **Không** bật "Email domain restriction" của BookStack khi chưa có SMTP. Trong v26.09.3, có domain restriction là BookStack **bắt buộc xác nhận email** (`EmailConfirmationService::confirmationRequired()` trả `true` khi `registration-restrict` có giá trị, bất kể tùy chọn xác nhận email). User Google mới bị tạo ở trạng thái chưa xác nhận, BookStack gửi mail xác nhận và báo lỗi nếu không có SMTP. Muốn có thêm lớp chặn domain này thì phải cấu hình SMTP trước và chấp nhận mỗi người bấm link xác nhận một lần.
- Không đồng bộ group từ Google (Google OIDC không trả claim group). Phase 1 không cần vì mọi người cùng một role.

## 2. Chuẩn bị

| Cần có | Ví dụ | Ai cung cấp |
|---|---|---|
| Subdomain nội bộ, HTTPS hợp lệ | `https://wiki.<domain-công-ty>` | IT |
| Stack đã chạy với `APP_URL` đúng subdomain | `deploy/.env` | IT |
| Quyền Google Workspace super admin (hoặc quyền tạo project trên Google Cloud của tổ chức) | — | Google admin |
| Email của 2 admin BookStack | — | PO |

Google chỉ chấp nhận redirect URI dạng `https://` trên domain thật (không dùng IP hoặc `.local`). DNS có thể chỉ phân giải trong mạng nội bộ — Google không gọi vào server, chỉ trình duyệt của nhân viên.

## 3. Google Workspace admin: tạo OAuth client

1. Vào https://console.cloud.google.com bằng tài khoản admin công ty. Tạo project mới, ví dụ `arabica-knowledge-hub`, **thuộc organization của công ty** (không phải "No organization" — nếu không sẽ không chọn được Internal).
2. Menu **Google Auth Platform** → **Branding**:
   - App name: `Arabica Knowledge Hub`
   - User support email, developer contact: mail IT.
   - Authorized domains: domain công ty.
3. **Audience** → User type: **Internal**. Đây là bước quan trọng nhất.
4. **Data Access** → không cần thêm scope. BookStack chỉ xin `openid profile email` (scope cơ bản, không phải duyệt).
5. **Clients** → **Create client**:
   - Application type: **Web application**
   - Name: `bookstack`
   - Authorized JavaScript origins: để trống.
   - Authorized redirect URIs: `https://wiki.<domain-công-ty>/oidc/callback` — phải khớp chính xác `APP_URL` + `/oidc/callback`, kể cả port nếu có.
6. Lưu lại **Client ID** và **Client secret**. Gửi cho IT qua kênh bảo mật (password manager/vault), **không** gửi qua chat, email thường hay ghi vào wiki/Git.

## 4. IT: bật SSO và tạo admin đầu tiên

Chạy trên server, trong thư mục bản triển khai. Gọi tắt `dc` là lệnh `docker compose` với đủ các file `-f` của bản đó (xem `deploy-behind-nginx.md`). Lệnh `artisan tinker` phải chạy bằng user `abc` với `HOME=/tmp`, nếu không sẽ lỗi ghi `/root/.config/psysh`:

```
art() { docker exec -u abc -e HOME=/tmp -e XDG_CONFIG_HOME=/tmp <container-bookstack> php /app/www/artisan "$@"; }
```

**Bước 4.1 — Khi còn đăng nhập bằng mật khẩu** (ngay sau khi stack lên, trước khi bật OIDC):
1. `art bookstack:create-admin --initial --email=<email-break-glass> --name="Break-glass Admin" --password=<mật khẩu mạnh>`. Lệnh này thay tài khoản mặc định `admin@admin.com/password`. Lưu mật khẩu vào password manager.
2. Đăng nhập bằng tài khoản break-glass, vào **Edit profile → API Tokens** tạo một token có hạn ngắn (ví dụ 14 ngày), lưu vào file quyền 600. Token này dùng để gán quyền admin sau khi bật SSO, vì lúc đó không đăng nhập bằng mật khẩu được nữa.
3. Tạo role **Nhân viên** (xem mục 4.4) và đặt làm role mặc định.

**Bước 4.2 — Bật OIDC.** Sửa `deploy/.env`: `AUTH_METHOD=oidc`, `OIDC_CLIENT_ID`, `OIDC_CLIENT_SECRET`, rồi `dc up -d bookstack`. Kiểm tra trang `/login` chỉ còn nút Google.

**Bước 4.3 — Gán admin.** Người làm admin đăng nhập Google một lần (được tạo với role mặc định), rồi dùng API token ở 4.1:

```
curl -H "Authorization: Token <id>:<secret>" https://<domain>/api/users            # tìm id
curl -H "Authorization: Token <id>:<secret>" -H 'Content-Type: application/json' \
     -X PUT https://<domain>/api/users/<id> -d '{"roles":[1]}'                    # 1 = Admin
```

Xong thì xóa API token (Edit profile của tài khoản break-glass không còn đăng nhập được — xóa từ trang **Users** bằng tài khoản admin mới).

**Bước 4.4 — Role Nhân viên và role mặc định.** Nếu chưa có role mặc định, user Google mới đăng nhập được nhưng **không có quyền gì** (setting `registration-role` trống → không gán role). Phase 1 tạo role `Nhân viên`: xem/tạo/sửa/xóa toàn bộ shelf, book, chapter, page; tạo/sửa/xóa ảnh, file đính kèm, bình luận; xem revision, export, dùng page template. Không có quyền quản trị, không có `restrictions-manage-*` (Phase 1 không phân quyền theo item), không có `access-api`. Rồi đặt làm role mặc định: **Settings → Registration → Default user role after registration**, hoặc `art tinker --execute="setting()->put('registration-role', '<id role>');"`.

**Bước 4.5 (tùy chọn)** — Bỏ trang đăng nhập trung gian, đi thẳng sang Google: `AUTH_AUTO_INITIATE=true`, rồi `dc up -d bookstack`.

## 5. Kiểm tra nghiệm thu

| # | Thao tác | Kỳ vọng |
|---|---|---|
| 1 | Nhân viên đăng nhập bằng mail công ty | Vào được, có role `Nhân viên` |
| 2 | Đăng nhập bằng Gmail cá nhân | Google chặn ("app restricted to users within its organization") |
| 3 | Mở trang, file, ảnh khi chưa đăng nhập | Bị chuyển về trang đăng nhập |
| 4 | Admin xem **Settings → Audit Log** | Thấy sự kiện đăng nhập và tạo user |
| 5 | Trang login không còn ô mật khẩu | Chỉ có nút Google |

## 6. Vận hành

- **Nhân viên nghỉ việc:** suspend/xóa tài khoản Google → không đăng nhập lại được. Phiên BookStack đang mở vẫn còn sống tối đa `SESSION_LIFETIME` phút không hoạt động (mặc định 120). Muốn cắt ngay: bỏ hết role của user đó (mất quyền ở request tiếp theo), sau đó xóa user và chuyển nội dung cho người khác. Các bước đầy đủ: `docs/runbook-phase1.md` mục 2. Logout của BookStack không đăng xuất khỏi Google (Google không hỗ trợ RP-initiated logout).
- **Đổi Client secret:** tạo secret mới trên Google → cập nhật `deploy/.env` → `dc up -d bookstack` → xóa secret cũ trên Google.
- **Lỗi thường gặp** (giao diện tiếng Việt sẽ hiển thị bản dịch tương ứng):
  - `redirect_uri_mismatch`: redirect URI trên Google không khớp `APP_URL` + `/oidc/callback`.
  - "A user with the email … already exists but with different credentials": đã có user cùng email nhưng khác `sub` (thường là user tạo tay). Xóa user cũ hoặc tạo lại bằng `create-admin` với đúng `--external-auth-id`.
  - "That email domain does not have access…": email không thuộc domain trong Email domain restriction.
- **Break-glass:** nếu Google gặp sự cố, IT có thể tạm đặt `AUTH_METHOD=standard`, tạo admin bằng `bookstack:create-admin --generate-password` để vào khắc phục, rồi trả về `oidc` và xóa tài khoản tạm. Mọi lần làm việc này phải ghi ticket.
