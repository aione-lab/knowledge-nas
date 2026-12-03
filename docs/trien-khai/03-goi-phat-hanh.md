# Gói phát hành cho production

Phòng vận hành nhận **một file gói** thay vì tự kéo mã và image từ internet. Gói chứa đúng cấu hình và đúng image đã qua CI, cài được trên server không ra internet.

## Nội dung gói

`knowledge-hub-<phiên-bản>.tar` (kèm `knowledge-hub-<phiên-bản>.tar.sha256`):

| Thành phần | Nội dung |
|---|---|
| `BAN-GIAO.md` | Phiên bản, commit, danh sách image, các bước cài |
| `load-images.sh` | Kiểm checksum, nạp image vào Docker, xác nhận đủ |
| `images/images.tar.gz` | 4 image đã pin: Caddy, BookStack, MariaDB, ClamAV (một nền tảng, mặc định `linux/amd64`) |
| `images/images.lock` | Tham chiếu `tag@sha256` gốc của từng image |
| `config/` | Mã cấu hình tại phiên bản đó: `deploy/`, `scripts/`, `docs/`, `content/`, theme |
| `config/deploy/compose.offline.yml` | Override sinh tự động: dùng image đã nạp, `pull_policy: never` |
| `SHA256SUMS` | Checksum từng file |

Gói **không** có `deploy/.env`, mật khẩu, khóa, token hay dữ liệu. Phòng vận hành tự sinh secret trên server.

## Phía dev: đóng gói

```bash
git checkout main && git pull
git tag -a v1.0.0 -m "Knowledge Hub Phase 1" && git push origin v1.0.0
scripts/package-release.sh v1.0.0            # ra dist/knowledge-hub-v1.0.0.tar (+ .sha256)
```

Chỉ đóng gói từ tag trên `main` đã qua CI. Script kéo từng image theo đúng digest trong `deploy/docker-compose.yml` nên image trong gói chính là image CI đã test. Server khác kiến trúc (ARM): `KH_PLATFORM=linux/arm64 scripts/package-release.sh v1.0.0`.

Gửi file `.tar` và `.tar.sha256` qua kênh nội bộ (ổ chia sẻ, SFTP). Mã checksum nên gửi riêng qua một kênh khác (chat/email) để bên nhận đối chiếu.

## Phía vận hành: cài từ gói

```bash
sha256sum -c knowledge-hub-v1.0.0.tar.sha256          # phải "OK"
tar -xf knowledge-hub-v1.0.0.tar && cd knowledge-hub-v1.0.0
./load-images.sh                                     # kiểm checksum từng file, docker load, xác nhận 4 image
sudo install -d -o <user-deploy> -m 750 /opt/knowledge-hub
cp -a config/. /opt/knowledge-hub/
```

Sau đó làm theo `02-huong-dan-trien-khai.md` từ **bước 3**, với hai thay đổi:

```bash
# Bước 4: thêm compose.offline.yml vào mọi lệnh docker compose
dc() { docker compose -f deploy/docker-compose.yml -f deploy/compose.offline.yml --env-file deploy/.env "$@"; }
#   (kiểu B sau nginx: -f deploy/docker-compose.yml -f deploy/compose.behind-proxy.yml -f deploy/compose.offline.yml)
# Không chạy "dc pull".

# Script vận hành và cron: thêm compose.offline.yml vào KH_COMPOSE_OVERRIDE
export KH_COMPOSE_OVERRIDE="/opt/knowledge-hub/deploy/compose.offline.yml"
#   (kiểu B: "/opt/knowledge-hub/deploy/compose.behind-proxy.yml:/opt/knowledge-hub/deploy/compose.offline.yml")
```

Server không ra internet còn cần: `AV_NO_FRESHCLAM=true` và cập nhật chữ ký virus thủ công (`docs/guides/malware-scan.md` mục 5); đăng nhập Google vẫn cần trình duyệt người dùng tới được Google, server cần tới `oauth2.googleapis.com` và `www.googleapis.com`.

## Nâng cấp bằng gói mới

1. `scripts/backup.sh` (bản backup ngay trước nâng cấp).
2. Kiểm và nạp gói mới (`sha256sum -c`, `./load-images.sh`).
3. Chép `config/` mới đè lên `/opt/knowledge-hub/` — **giữ nguyên** `deploy/.env`. So `deploy/.env.example` mới với `.env` để thêm biến mới nếu có (ghi trong `BAN-GIAO.md`/release notes).
4. `dc up -d`, rồi `scripts/smoke-test.sh https://<subdomain>`.
5. Lỗi: chép lại `config/` của gói cũ, `dc up -d`; nếu database đã migrate thì `scripts/restore.sh` bản backup ở bước 1.

Image cũ vẫn nằm trong Docker sau khi nâng cấp; dọn bằng `docker image prune` khi đã chạy ổn.

## Đã kiểm

Gói được kiểm trên một Docker daemon sạch, **không có mạng**: checksum khớp, `load-images.sh` nạp đủ 4 image, danh sách layer của từng image trùng khớp với image đang chạy trên site, `docker compose up` dùng image đã nạp mà không kéo từ registry; MariaDB, ClamAV, Caddy lên "healthy". (BookStack không chạy được trong môi trường thử đó vì Docker lồng nhau trên Ubuntu bị AppArmor của host áp profile `php-fpm` vào tiến trình — không xảy ra với container thường, xem gỡ rối bên dưới.)

## Gỡ rối

| Triệu chứng | Xử lý |
|---|---|
| `sha256sum -c` báo FAILED | Gói bị hỏng khi chép hoặc bị sửa. Không cài; lấy lại gói. |
| `dc up` báo `pull access denied` / `No such image` | Chưa chạy `./load-images.sh`, hoặc thiếu `-f deploy/compose.offline.yml`. |
| BookStack trả 502, log `failed to open configuration file '/etc/php85/php-fpm.conf': Permission denied` | AppArmor của host (profile `php-fpm`, có sẵn trên Ubuntu 24.04) áp vào tiến trình trong container. Xảy ra khi container chạy `privileged`/không có profile `docker-default` (ví dụ Docker lồng trong Docker). Chạy Docker bình thường, không `privileged`; kiểm bằng `sudo dmesg | grep DENIED`. |
| `exec format error` | Server khác kiến trúc với gói — đóng gói lại với `KH_PLATFORM` đúng. |
