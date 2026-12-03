# Hướng dẫn triển khai — Arabica Knowledge Hub (Phase 1)

Cài đặt từ một server trống tới khi go-live. Làm theo thứ tự; mỗi bước có cách kiểm. Điều kiện cần có trước: `01-dieu-kien-trien-khai.md` mục 8.

Quy ước: `<subdomain>` là địa chỉ người dùng mở (ví dụ `wiki.<domain-công-ty>`), `<clone>` là thư mục cài đặt (ví dụ `/opt/knowledge-hub`). Mọi lệnh chạy bằng user deploy (có quyền `docker`), trong `<clone>`, trừ khi ghi rõ.

## Bước 1 — Chuẩn bị server

```bash
# Ubuntu: cài Docker Engine + Compose plugin theo docs.docker.com (repo chính thức của Docker)
sudo usermod -aG docker <user-deploy>          # đăng xuất/đăng nhập lại để có hiệu lực
docker version && docker compose version       # Engine ≥ 24, Compose v2
sudo apt-get install -y git openssl gnupg rsync python3
timedatectl                                    # "System clock synchronized: yes"
```

Firewall: chỉ mở 443 và 80 (và SSH từ VPN/bastion).

## Bước 2 — Lấy mã cấu hình

```bash
sudo install -d -o <user-deploy> -m 750 /opt/knowledge-hub
git clone https://github.com/aione-lab/knowledge-nas.git /opt/knowledge-hub
cd /opt/knowledge-hub
git checkout main            # hoặc một tag/commit đã qua CI
chmod -R o+rX deploy/theme && chmod o+x deploy   # container (uid 1000) phải đọc được theme
```

Dùng một bản clone riêng cho production, không dùng thư mục làm việc của dev.

**Cài từ gói phát hành** (khuyến nghị cho production, không cần internet tới GitHub/registry): thay bước này bằng `03-goi-phat-hanh.md` mục "Phía vận hành", rồi tiếp tục từ bước 3 với `-f deploy/compose.offline.yml`.

## Bước 3 — Tạo file cấu hình `deploy/.env`

```bash
scripts/init-env.sh          # sinh APP_KEY, mật khẩu DB ngẫu nhiên; file mode 600, không commit
```

Sửa các biến sau (giải thích đầy đủ trong `deploy/.env.example`):

| Biến | Giá trị |
|---|---|
| `COMPOSE_PROJECT_NAME` | thêm dòng này: `knowledge-hub` (hoặc tên riêng nếu máy có stack khác) |
| `APP_URL` | `https://<subdomain>` — đúng URL người dùng mở, không dấu `/` cuối |
| `SITE_ADDRESS` | `<subdomain>` |
| `HTTPS_PORT` / `HTTP_PORT` | `443` / `80` (kiểu A bên dưới) |
| `CADDY_TLS` | kiểu A: email nhận thông báo Let's Encrypt, hoặc đường dẫn chứng chỉ công ty |
| `PROXY_HTTP_PORT` | kiểu B: port loopback nginx trỏ tới, ví dụ `13000` |
| `AUTH_METHOD` | `standard` lúc đầu; đổi `oidc` ở bước 6 |
| `BACKUP_DIR`, `BACKUP_PASSPHRASE_FILE`, `BACKUP_OFFHOST` | bước 8 |
| `AV_ALERT_WEBHOOK` | URL webhook Google Chat (bí mật, chỉ để trong `.env`) |

## Bước 4 — Chọn kiểu chạy và khởi động

**Kiểu A — Caddy giữ TLS (server không có nginx).** Caddy nhận 443/80 trực tiếp.

```bash
dc() { docker compose -f deploy/docker-compose.yml --env-file deploy/.env "$@"; }
```

- Let's Encrypt: `CADDY_TLS=<email-it>`; server phải nhận được port 80/443 từ internet để xác thực.
- Chứng chỉ công ty: đặt file vào `deploy/certs/` (không commit), tạo file override ngoài repo mount `./certs:/certs:ro` vào service `proxy`, đặt `CADDY_TLS=/certs/fullchain.pem /certs/privkey.pem`, và thêm `-f <override>` vào `dc`.

**Kiểu B — Sau nginx có sẵn.** nginx giữ TLS, chuyển vào `127.0.0.1:<PROXY_HTTP_PORT>`.

```bash
dc() { docker compose -f deploy/docker-compose.yml -f deploy/compose.behind-proxy.yml --env-file deploy/.env "$@"; }
```

Cấu hình nginx (header `Host`, `X-Forwarded-Proto`, `client_max_body_size`): `docs/guides/deploy-behind-nginx.md` mục 2.

Khởi động và kiểm:

```bash
dc pull && dc up -d
dc ps                                   # proxy, bookstack, mariadb, clamav đang chạy; mariadb và clamav "healthy" sau 1–2 phút
scripts/smoke-test.sh https://<subdomain>   # 6/6 PASS
```

Nếu Docker báo `all predefined address pools have been fully subnetted`: tạo file override ngoài repo khai báo subnet cho các network `edge`, `data`, `av`, `scan`, thêm `-f <file>` vào `dc`.

Các script vận hành (`backup.sh`, `restore.sh`, `av-scan.sh`, `apply-branding.sh`, `seed-content.sh`) cần biết các file override đã dùng:

```bash
export KH_COMPOSE_OVERRIDE="<clone>/deploy/compose.behind-proxy.yml:<file-override-khác>"   # kiểu A không override: bỏ trống
```

## Bước 5 — Khóa tài khoản mặc định, tạo admin break-glass

Ngay khi stack lên, BookStack có `admin@admin.com` / `password`. Thay ngay:

```bash
art() { dc exec -T -u abc -e HOME=/tmp -e XDG_CONFIG_HOME=/tmp bookstack php /app/www/artisan "$@"; }
art bookstack:create-admin --initial --email=<email-break-glass> --name="Break-glass Admin" --password='<mật-khẩu-mạnh>'
```

Cất mật khẩu vào password manager. Tài khoản này chỉ dùng khi Google gặp sự cố.

Đăng nhập bằng break-glass → **Hồ sơ → API Tokens** → tạo token hạn 14 ngày (dùng ở bước 6, 7), lưu vào file mode 600 ngoài repo.

## Bước 6 — Đăng nhập Google, role Nhân viên, admin

Làm theo `docs/guides/sso-google-workspace.md` mục 4:

1. Tạo role **Nhân viên** (quyền theo mục 4.4) và đặt làm role mặc định khi đăng ký. Bỏ qua bước này thì người mới vào không có quyền gì.
2. Điền `OIDC_CLIENT_ID`, `OIDC_CLIENT_SECRET`, đổi `AUTH_METHOD=oidc`, `dc up -d bookstack`. Trang `/login` chỉ còn nút Google.
3. **Không** điền "giới hạn domain email" trong Settings → Registration: nó bắt xác nhận email và làm hỏng đăng nhập Google. OAuth client loại Internal đã chặn người ngoài.
4. Hai admin đăng nhập Google một lần, rồi gán role Admin bằng API token (mục 4.3 của hướng dẫn SSO).

Kiểm: nhân viên thường đăng nhập được và tạo được tài liệu; Gmail cá nhân bị Google chặn; cửa sổ ẩn danh mở link tài liệu bị chuyển về `/login`.

## Bước 7 — Giao diện và nội dung ban đầu

```bash
scripts/apply-branding.sh                       # tên, logo, màu Arabica
export KH_API_TOKEN_ID=<id> KH_API_TOKEN_SECRET=<secret>
scripts/seed-content.sh                         # 5 danh mục, hướng dẫn, 4 mẫu tài liệu, kiến thức viễn thông, trang chủ
```

Chi tiết: `docs/guides/branding.md`, `docs/guides/noi-dung-khoi-tao.md`. Xong thì xóa API token (Settings → Users → tài khoản break-glass → API Tokens).

## Bước 8 — Backup

```bash
sudo install -d -m 700 -o <user-deploy> /etc/knowledge-hub /var/backups/knowledge-hub /var/log/knowledge-hub
( umask 077; openssl rand -base64 32 > /etc/knowledge-hub/backup-passphrase )
```

1. **Cất ngay khóa** `/etc/knowledge-hub/backup-passphrase` vào password manager, 2 người giữ. Mất khóa = mất mọi bản backup.
2. Đặt `BACKUP_OFFHOST` trong `deploy/.env`: thư mục NAS đã mount (`/mnt/nas/knowledge-hub`) hoặc `user@backup-host:/đường/dẫn/` (rsync qua SSH, key không passphrase cho user deploy). Bật snapshot/versioning chỉ đọc ở phía đích.
3. Chạy tay và kiểm:

```bash
scripts/backup.sh; echo "exit $?"      # 0 = có cả bản local và ngoài server; 3 = chưa có BACKUP_OFFHOST
f=$(ls -t /var/backups/knowledge-hub/*.tar.gpg | head -1)
gpg --batch -d --pinentry-mode loopback --passphrase-file /etc/knowledge-hub/backup-passphrase "$f" | tar -tvf -
# phải thấy MANIFEST, db.sql.gz, config.tar.gz
```

Chi tiết: `docs/guides/backup-restore.md`.

## Bước 9 — Quét virus và lịch chạy

```bash
scripts/av-scan.sh; echo "exit $?"               # 0 = sạch
scripts/av-scan.sh --self-test; echo "exit $?"   # 0 = bắt được file thử và webhook nhận cảnh báo
```

Cài cron cho user deploy (`crontab -e`):

```cron
MAILTO=<email-admin>
KH_COMPOSE_OVERRIDE=<giống bước 4, bỏ trống nếu kiểu A không override>
15 2 * * * cd /opt/knowledge-hub && scripts/backup.sh >> /var/log/knowledge-hub/backup.log 2>&1 || echo "knowledge-hub backup exit $?" | logger -t knowledge-hub
5 * * * *  cd /opt/knowledge-hub && scripts/av-scan.sh >> /var/log/knowledge-hub/av-scan.log 2>&1 || echo "knowledge-hub av-scan exit $?" | logger -t knowledge-hub-av
30 8 * * 1 cd /opt/knowledge-hub && scripts/av-scan.sh --self-test >> /var/log/knowledge-hub/av-scan.log 2>&1 || echo "knowledge-hub av-scan SELF-TEST exit $?" | logger -t knowledge-hub-av
```

Chi tiết: `docs/guides/malware-scan.md`. Không có sudo: xem `docs/guides/deploy-behind-nginx.md` mục 6 (đặt backup và log trong thư mục home).

## Bước 10 — Diễn tập khôi phục (trước go-live)

Trên **một máy khác** (máy thử, không phải production): cài bước 1–4 với `.env` riêng, chép một bản backup từ đích ngoài server và khóa sang, rồi:

```bash
scripts/restore.sh <bản.tar.gpg> --yes      # thay toàn bộ dữ liệu của stack thử
scripts/apply-branding.sh
scripts/smoke-test.sh https://<địa-chỉ-máy-thử>
```

Mở vài tài liệu, tải vài file đính kèm, so với production. Ghi biên bản: thời điểm bản backup, thời gian khôi phục thực tế (đây là RTO), người làm. Lặp lại hằng quý.

## Bước 11 — Nghiệm thu và go-live

Đi hết checklist `01-dieu-kien-trien-khai.md` mục 9. Sau đó:

1. Pilot 2–3 dự án, 5–10 người, 1–2 tuần (`docs/runbook-phase1.md` mục 9).
2. Sửa theo phản hồi, công bố cho toàn công ty kèm link trang chủ và quy chế nội dung.
3. Bàn giao cho IT vận hành: `docs/runbook-phase1.md` (tài khoản, offboarding, khôi phục, nâng cấp, sự cố, việc định kỳ).

## Gỡ rối nhanh

| Triệu chứng | Xử lý |
|---|---|
| Link trong trang là `http://` hoặc sai domain | `APP_URL` sai, hoặc nginx thiếu `X-Forwarded-Proto`. Sửa rồi `dc up -d`; dữ liệu đã có link cũ: `art bookstack:update-url <cũ> <mới>` |
| `redirect_uri_mismatch` khi đăng nhập Google | Redirect URI trên Google phải đúng `APP_URL` + `/oidc/callback` |
| Đăng nhập Google xong báo lỗi gửi email xác nhận | Đã điền "giới hạn domain email" — xóa đi (bước 6.3) |
| Logo/thuật ngữ tiếng Việt không hiện | Thiếu quyền đọc theme — `chmod -R o+rX deploy/theme && chmod o+x deploy` |
| clamav không lên "healthy" | Thiếu RAM (cần ~1,5 GB trống) hoặc không ra được `database.clamav.net` |
| `tinker` báo không ghi được `/root/.config/psysh` | Thiếu `-u abc -e HOME=/tmp` (dùng hàm `art` ở bước 5) |

Thêm: `docs/runbook-phase1.md` mục 7.
