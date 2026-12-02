# Đăng nhập SSO bằng mail công ty (Google Workspace)

Áp dụng cho: Arabica Knowledge Hub Phase 1 — BookStack v26.09.3 (`deploy/docker-compose.yml`).
Người thực hiện: IT (quản trị server) + Google Workspace admin.
Đã đối chiếu với mã nguồn BookStack v26.09.3 trong image đang pin (`app/Config/oidc.php`, `app/Access/RegistrationService.php`). Chưa chạy thử với Google thật — cần OAuth client của công ty.

## 1. Cơ chế

- BookStack dùng **OpenID Connect** với Google (`AUTH_METHOD=oidc`, issuer `https://accounts.google.com`, tự discover endpoint).
- Lần đầu nhân viên bấm "Đăng nhập với Google", BookStack tự tạo tài khoản và gán **role mặc định khi đăng ký**. Không có form mật khẩu.
- Định danh người dùng là claim `sub` của Google (ID cố định, không đổi khi đổi tên/email). Không dùng email làm định danh vì email có thể được cấp lại cho người khác.
- Chặn người ngoài bằng **2 lớp**:
  1. OAuth app ở chế độ **Internal** → Google chỉ cho tài khoản thuộc Workspace công ty đăng nhập.
  2. BookStack **Email domain restriction** = domain công ty → BookStack từ chối tạo tài khoản với email domain khác (code kiểm tra ở `RegistrationService::ensureEmailDomainAllowed`, áp dụng cả cho OIDC).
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

Chạy trên server, thư mục repo. Gọi tắt: `dc() { docker compose -f deploy/docker-compose.yml --env-file deploy/.env "$@"; }`

**Bước 4.1 — Bật OIDC ở chế độ đọc thông tin**, để lấy `sub` của người sẽ làm admin. Sửa `deploy/.env`:

```
AUTH_METHOD=oidc
OIDC_CLIENT_ID=<client id>
OIDC_CLIENT_SECRET=<client secret>
OIDC_DUMP_USER_DETAILS=true
```

```
dc up -d bookstack
```

Khi `OIDC_DUMP_USER_DETAILS=true`, BookStack chỉ hiển thị thông tin claim và **không đăng nhập ai**, nên chưa có rủi ro.

**Bước 4.2** — Người được chọn làm admin mở `https://wiki.<domain>/login`, bấm "Đăng nhập với Google". Trang trả về JSON, ghi lại giá trị `sub` (chuỗi số dài) và `email`. Lặp lại cho admin thứ hai.

**Bước 4.3 — Tắt chế độ đọc**, rồi tạo admin gắn với Google ID. Sửa `deploy/.env` thành `OIDC_DUMP_USER_DETAILS=false`, sau đó:

```
dc up -d bookstack
dc exec bookstack php /app/www/artisan bookstack:create-admin \
  --email="<email admin>" --name="<Họ tên>" --external-auth-id="<sub>"
```

Lặp lại cho admin thứ hai.

**Bước 4.4** — Admin đăng nhập bằng Google, vào **Settings**:

1. **Roles** → tạo role `Nhân viên` (quyền theo FEAT-001).
2. **Registration**:
   - Default user role after registration: `Nhân viên`.
   - Email domain restriction: `<domain-công-ty>`.
3. **Users** → xóa tài khoản mặc định `admin@admin.com`. Sau khi bật OIDC, tài khoản này không đăng nhập được nữa, nhưng vẫn nên xóa để không ai dùng lại.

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

- **Nhân viên nghỉ việc:** suspend/xóa tài khoản Google → không đăng nhập lại được. Phiên BookStack đang mở vẫn còn sống tối đa `SESSION_LIFETIME` phút không hoạt động (mặc định 120). Nếu cần cắt ngay, admin xóa user đó trong BookStack và chuyển nội dung cho người khác. Logout của BookStack không đăng xuất khỏi Google (Google không hỗ trợ RP-initiated logout).
- **Đổi Client secret:** tạo secret mới trên Google → cập nhật `deploy/.env` → `dc up -d bookstack` → xóa secret cũ trên Google.
- **Lỗi thường gặp** (giao diện tiếng Việt sẽ hiển thị bản dịch tương ứng):
  - `redirect_uri_mismatch`: redirect URI trên Google không khớp `APP_URL` + `/oidc/callback`.
  - "A user with the email … already exists but with different credentials": đã có user cùng email nhưng khác `sub` (thường là user tạo tay). Xóa user cũ hoặc tạo lại bằng `create-admin` với đúng `--external-auth-id`.
  - "That email domain does not have access…": email không thuộc domain trong Email domain restriction.
- **Break-glass:** nếu Google gặp sự cố, IT có thể tạm đặt `AUTH_METHOD=standard`, tạo admin bằng `bookstack:create-admin --generate-password` để vào khắc phục, rồi trả về `oidc` và xóa tài khoản tạm. Mọi lần làm việc này phải ghi ticket.
