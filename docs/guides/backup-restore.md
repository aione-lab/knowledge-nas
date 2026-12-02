# Backup và restore — Knowledge Hub Phase 1

Áp dụng cho stack trong `deploy/` (spec `docs/specs/PHASE1.md` §4: backup hằng ngày, mã hóa, copy ra ngoài host, giữ 30 bản, RPO 24h, diễn tập restore trước go-live).

## 1. Một bản backup gồm gì

`scripts/backup.sh` tạo **một file** `knowledge-hub-<YYYYmmddTHHMMSS>.tar.gpg`, mã hóa đối xứng AES-256 bằng gpg, bên trong có:

| Phần | Nội dung |
|---|---|
| `db.sql.gz` | `mariadb-dump` database BookStack (`--single-transaction`, không khóa bảng khi đang chạy) |
| `config.tar.gz` | Toàn bộ volume `/config` của BookStack: `www/uploads`, `www/files` (file đính kèm), `www/images`, `www/themes`, `keys`, cấu hình nginx/php. Bỏ `log`, session đăng nhập (`www/framework/sessions`) và cache/view tạo lại được. |
| `app.env` | Bản sao `deploy/.env`. Cần vì có `APP_KEY` — mất key này thì dữ liệu mã hóa trong DB (MFA, token…) không đọc được. |
| `MANIFEST` | Thời điểm, host, image đang chạy, sha256 từng phần |

Sau khi ghi, script giải mã thử ngay file vừa tạo rồi mới coi là thành công. File chỉ chủ sở hữu đọc được (mode 600).

## 2. Cài đặt trên server

Chạy bằng user có quyền `docker` (thường là user deploy), từ thư mục repo.

1. Tạo passphrase và lưu **thêm một bản ngoài server** (password manager của công ty). Mất passphrase = mất toàn bộ backup.
   ```bash
   sudo install -d -m 700 -o "$USER" /etc/knowledge-hub
   ( umask 077; openssl rand -base64 32 > /etc/knowledge-hub/backup-passphrase )
   ```
2. Thư mục backup local:
   ```bash
   sudo install -d -m 700 -o "$USER" /var/backups/knowledge-hub
   ```
3. Nơi lưu ngoài host (PO/IT cung cấp — spec §7 mục 4). Hai cách, khai báo `BACKUP_OFFHOST` trong `deploy/.env`:
   - Thư mục share NAS đã mount, ví dụ `BACKUP_OFFHOST=/mnt/nas/knowledge-hub`. Script tự giữ 30 bản mới nhất ở đó.
   - Đích rsync qua SSH, ví dụ `BACKUP_OFFHOST=backup@<backup-host>:/srv/knowledge-hub/`. Cần `rsync` trên host và SSH key không passphrase cho user chạy cron (script chạy ssh ở `BatchMode`, timeout 300 s nếu kết nối treo). Script **không** xóa bản cũ ở phía remote — cấu hình giữ 30 ngày trên máy đích.
4. Các biến còn lại (`BACKUP_DIR`, `BACKUP_PASSPHRASE_FILE`, `BACKUP_KEEP`) đã có giá trị mặc định trong `deploy/.env.example`.
5. Chạy tay một lần để kiểm tra:
   ```bash
   scripts/backup.sh
   ```
   Mã thoát: `0` thành công · `1` lỗi · `3` đã backup local nhưng chưa cấu hình `BACKUP_OFFHOST`.

## 3. Lịch chạy (cron)

`crontab -e` của user deploy, chạy 02:15 hằng ngày:

```cron
15 2 * * * cd /opt/knowledge-hub && scripts/backup.sh >> /var/log/knowledge-hub/backup.log 2>&1 || echo "knowledge-hub backup FAILED (exit $?)" | logger -t knowledge-hub
```

(`/var/log/knowledge-hub` phải tồn tại và user deploy ghi được.) Script có khóa `flock`, hai lần chạy chồng nhau thì lần sau dừng ngay; `restore.sh` dùng chung khóa này nên không chạy chồng với backup. Lần chạy sau tự dọn thư mục tạm `.work-*` và file `.partial` do lần chạy bị ngắt giữa chừng (mất điện, bị kill) để lại.

Kiểm tra hằng tuần: file mới nhất ở cả `BACKUP_DIR` và nơi off-host có ngày hôm qua, dung lượng không giảm bất thường.

## 4. Restore

**Phá hủy dữ liệu hiện tại** của stack: thay toàn bộ database và volume `/config`.

Trên host đang chạy:

```bash
scripts/restore.sh /var/backups/knowledge-hub/knowledge-hub-<timestamp>.tar.gpg --yes
```

Trên host mới (máy cũ hỏng):

1. Clone repo, `scripts/init-env.sh`, sửa `SITE_ADDRESS`/`APP_URL`/port giống máy cũ.
2. Đặt passphrase vào `/etc/knowledge-hub/backup-passphrase` (lấy từ password manager).
3. `docker compose -f deploy/docker-compose.yml --env-file deploy/.env up -d` — chờ stack lên lần đầu.
4. Copy file backup từ nơi off-host về, chạy `scripts/restore.sh <file> --yes`.

Script sẽ: giải mã và kiểm sha256 (sai passphrase hoặc file hỏng thì dừng trước khi đụng vào stack và `deploy/.env`) → nếu `APP_KEY` khác bản backup thì ghi `APP_KEY` cũ vào `deploy/.env` (file trước đó giữ lại thành `deploy/.env.pre-restore-<timestamp>`, xóa sau khi kiểm xong) → dừng BookStack → tạo lại database và import dump → thay nội dung `/config` → khởi động lại, chờ `/status` báo healthy.

Nếu lỗi xảy ra sau bước dừng BookStack (ví dụ hết dung lượng khi import), script in thông báo "restore failed part-way": database hoặc `/config` đang dở dang. Sửa nguyên nhân rồi chạy lại đúng lệnh restore — script làm lại từ đầu, an toàn khi chạy lại.

Sau restore:
- Đăng nhập, mở vài trang, tải thử một file đính kèm và một ảnh.
- Mọi người phải đăng nhập lại (backup không chứa session).
- Nếu domain mới khác domain cũ: `docker compose … exec bookstack php /app/www/artisan bookstack:update-url <url-cũ> <url-mới>`.
- Dữ liệu sau thời điểm backup bị mất (RPO 24h).

## 5. Diễn tập restore

`scripts/backup-restore-drill.sh --destroy-stack-data` chạy toàn bộ vòng: tạo book/page/file đính kèm/ảnh qua API → backup → các ca lỗi (thiếu off-host, thiếu passphrase, thiếu `--yes`, sai passphrase, file bị cắt cụt — stack phải còn nguyên) → `docker compose down -v` + đổi `APP_KEY` để giả lập host mới → restore → kiểm nội dung page, file đính kèm, ảnh (đăng nhập xem được, anonymous bị chặn), `APP_KEY`, đăng nhập admin. In ra `RESTORE_SECONDS`.

Script **xóa sạch volume** của stack và cần tài khoản admin mặc định của bản cài mới (`AUTH_METHOD=standard`), nên chỉ chạy trên CI hoặc stack thử. CI chạy nó ở mỗi PR.

Diễn tập trước go-live trên staging (khi đã có dữ liệu pilot): làm theo mục 4 "host mới" trên một VM khác với bản backup thật mới nhất, ghi lại vào bảng dưới.

| Ngày | Môi trường | Kích thước backup | Thời gian restore | Kết quả | Người làm |
|---|---|---|---|---|---|
| 02/12/2026 | Local dev (dữ liệu mẫu từ drill) | 32–52 KB | 26–41 s | Đạt: page, file, ảnh, đăng nhập, APP_KEY | agent (TASK-003) |
| | Staging trước go-live | | | | |
