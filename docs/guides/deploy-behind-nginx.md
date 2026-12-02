# Chạy sau nginx có sẵn trên server

Dùng khi server đã có nginx giữ TLS cho domain (ví dụ chứng chỉ Let's Encrypt do certbot quản lý) và chỉ cần nginx chuyển request vào một port loopback.

```
Trình duyệt ──HTTPS──> nginx (host, TLS) ──HTTP──> 127.0.0.1:<PROXY_HTTP_PORT> ──> Caddy ──> BookStack ──> MariaDB
```

Caddy vẫn đứng giữa để giữ header bảo mật và giới hạn dung lượng upload giống bản local. Port chỉ mở trên `127.0.0.1`, không ra internet.

## 1. Chuẩn bị bản triển khai

Chạy từ một bản clone riêng của repo (không dùng thư mục làm việc của dev/agent), checkout `main` hoặc một tag đã kiểm:

```bash
git clone https://github.com/aione-lab/knowledge-nas.git /opt/knowledge-site   # đường dẫn tùy server
cd /opt/knowledge-site
scripts/init-env.sh
```

Sửa `deploy/.env`:

| Biến | Giá trị |
|---|---|
| `COMPOSE_PROJECT_NAME` | tên riêng, ví dụ `knowledge-site` — để không đụng stack dev cùng máy |
| `APP_URL` | `https://<domain>` — đúng URL người dùng mở, không có port |
| `SITE_ADDRESS` | `<domain>` (chỉ để compose không báo thiếu biến) |
| `PROXY_HTTP_PORT` | port loopback nginx đang trỏ tới, ví dụ `13000` |

## 2. nginx

Block `server` cho domain cần tối thiểu:

```nginx
client_max_body_size 100M;          # >= PROXY_MAX_BODY (55MB)

location / {
    proxy_pass http://127.0.0.1:13000;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 300s;
}
```

`Host` và `X-Forwarded-Proto` là bắt buộc: thiếu thì BookStack sinh link `http://` và cookie Secure không hoạt động.

## 3. Khởi động

```bash
dc() { docker compose -f deploy/docker-compose.yml -f deploy/compose.behind-proxy.yml --env-file deploy/.env "$@"; }
dc up -d
scripts/smoke-test.sh https://<domain>
```

Nếu Docker host hết dải subnet mặc định, thêm một file override khai báo `ipam.config.subnet` cho các network (`edge`, `data`, `av`, `scan`) bằng subnet chưa dùng, đặt ngoài repo, và thêm `-f <file>` vào `dc`. Các script `backup.sh`, `restore.sh`, `av-scan.sh` đọc thêm file qua `KH_COMPOSE_OVERRIDE` (nhiều file ngăn bởi `:`), ví dụ:

```bash
KH_COMPOSE_OVERRIDE="$PWD/deploy/compose.behind-proxy.yml:/path/to/subnets.yml" scripts/backup.sh
```

## 4. Tài khoản quản trị ban đầu

Ngay sau khi lên, BookStack có tài khoản mặc định `admin@admin.com` / `password` và **trang đã mở ra internet nếu domain public**. Làm ngay một trong hai:
- Bật SSO Google theo `sso-google-workspace.md` (sau đó tài khoản mặc định không đăng nhập được nữa và được xóa), hoặc
- Đổi email + mật khẩu mạnh cho tài khoản mặc định trước khi làm gì khác.

## 5. Kiểm tra

| # | Kiểm tra | Kỳ vọng |
|---|---|---|
| 1 | `scripts/smoke-test.sh https://<domain>` | 6/6 PASS |
| 2 | `curl -sI http://127.0.0.1:<PROXY_HTTP_PORT>/login` từ máy khác | không kết nối được (chỉ loopback) |
| 3 | Mở `https://<domain>`, xem link trong trang | đều là `https://<domain>/...` |

## 6. Lịch backup và quét virus

Bản chạy sau nginx dùng thêm overlay, nên cron phải truyền `KH_COMPOSE_OVERRIDE` (các file cách nhau bằng `:`), nếu không script sẽ gọi nhầm stack. Ví dụ crontab của user deploy, trường hợp không có sudo nên để backup và log trong thư mục home:

```cron
KH_SITE_OVR=/home/<user>/<thư-mục-clone>/deploy/compose.behind-proxy.yml:/home/<user>/.config/<...>/compose.site-net.yml
15 2 * * * cd $HOME/<thư-mục-clone> && KH_COMPOSE_OVERRIDE=$KH_SITE_OVR scripts/backup.sh >> $HOME/.local/state/knowledge-site/log/backup.log 2>&1 || echo "backup exit $?" | logger -t knowledge-hub
5 * * * * cd $HOME/<thư-mục-clone> && KH_COMPOSE_OVERRIDE=$KH_SITE_OVR scripts/av-scan.sh >> $HOME/.local/state/knowledge-site/log/av-scan.log 2>&1 || echo "av-scan exit $?" | logger -t knowledge-hub-av
30 8 * * 1 cd $HOME/<thư-mục-clone> && KH_COMPOSE_OVERRIDE=$KH_SITE_OVR scripts/av-scan.sh --self-test >> $HOME/.local/state/knowledge-site/log/av-scan.log 2>&1 || echo "av-scan SELF-TEST exit $?" | logger -t knowledge-hub-av
```

Trong `deploy/.env` của bản clone, đặt `BACKUP_DIR` và `BACKUP_PASSPHRASE_FILE` về thư mục user ghi được (mode 700/600, bỏ ACL kế thừa nếu thư mục home có ACL). Lưu thêm một bản passphrase ngoài server.

Chạy tay một lần trước khi tin vào cron: `backup.sh` trả `3` nghĩa là đã backup local nhưng chưa có `BACKUP_OFFHOST` (cron sẽ ghi dòng này vào syslog mỗi đêm cho tới khi cấu hình). Giải mã thử bản backup: `gpg --batch -d --pinentry-mode loopback --passphrase-file <file> <bản.tar.gpg> | tar -tvf -` phải thấy `db.sql.gz`, `config.tar.gz`, `MANIFEST`.
