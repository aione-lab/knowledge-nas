# Runbook vận hành — Knowledge Hub Phase 1

Dành cho admin vận hành. Chi tiết từng phần nằm trong `docs/guides/`; file này là chỗ bắt đầu khi cần làm gì đó.

Quy ước trong tài liệu:
- `<clone>`: thư mục bản triển khai trên server (bản clone repo, branch `main`).
- `DC`: lệnh docker compose của bản đó. Với bản chạy sau nginx:
  ```bash
  cd <clone>
  DC="docker compose -f deploy/docker-compose.yml -f deploy/compose.behind-proxy.yml -f <file-subnet-nếu-có> --env-file deploy/.env"
  export KH_COMPOSE_OVERRIDE=deploy/compose.behind-proxy.yml:<file-subnet-nếu-có>   # cho các script
  ```
- `tinker`: `$DC exec -T -u abc -e HOME=/tmp -e XDG_CONFIG_HOME=/tmp bookstack php /app/www/artisan tinker --execute='...'`. Phải có `HOME=/tmp`, nếu không psysh báo lỗi ghi `/root/.config`.

Không sửa thẳng database. Mọi thay đổi đi qua giao diện, REST API, artisan hoặc service của BookStack trong tinker.

## 1. Triển khai mới

1. Chuẩn bị server, `deploy/.env`: `scripts/init-env.sh`, rồi theo `docs/guides/deploy-behind-nginx.md` (nếu có nginx sẵn) hoặc Caddy tự cấp TLS (`README.md`).
2. Đăng nhập Google: `docs/guides/sso-google-workspace.md`. Không bật "giới hạn domain email" trong Settings: nó bắt xác nhận email và làm hỏng đăng nhập SSO; giới hạn domain đã do OAuth client loại *Internal* đảm nhận.
3. Role mặc định cho người mới: tạo role "Nhân viên" theo `docs/guides/sso-google-workspace.md` mục 4.4 (quyền theo spec §3) và đặt làm *Default role* trong Settings → Registration. Để trống thì người mới vào không có quyền gì.
4. Giao diện: `scripts/apply-branding.sh`. Nội dung ban đầu: `scripts/seed-content.sh` (`docs/guides/noi-dung-khoi-tao.md`).
5. Backup, quét virus, cron: mục 5 và 6 dưới đây.
6. Kiểm tra: `scripts/smoke-test.sh https://<domain>` phải 6/6 PASS.

## 2. Tài khoản

**Người mới.** Không cần làm gì: nhân viên đăng nhập bằng Google công ty lần đầu sẽ tự có tài khoản với role mặc định.

**Thêm admin.** Người đó đăng nhập một lần, sau đó admin hiện tại vào Settings → Users → chọn người → thêm role *Admin*. Luôn giữ ít nhất 2 admin dùng SSO và 1 tài khoản break-glass (mật khẩu cất trong password manager) để vào được khi Google lỗi.

**Nghỉ việc / thu hồi quyền.** Làm theo thứ tự:

1. Google Workspace admin *suspend* tài khoản. Từ lúc này người đó không đăng nhập lại được.
2. Trong Knowledge Hub: Settings → Users → người đó → **bỏ hết role** → Save. Phiên đang mở mất quyền ngay ở request tiếp theo (đã kiểm: trang trả 404, không sửa được). Không cần xóa file session.
3. Cũng ở trang đó: xóa các API token của người đó (nếu có).
4. Khi không cần nữa: **Delete user**, chọn chuyển quyền sở hữu nội dung cho owner mới của dự án. Xóa user thì phiên còn lại bị đăng xuất.

Không xóa user ngay ở bước 2 nếu chưa biết chuyển nội dung cho ai.

## 3. Khôi phục nội dung bị xóa hoặc sửa nhầm

| Tình huống | Cách làm |
|---|---|
| Sửa sai một tài liệu | Mở tài liệu → *Revisions* → chọn bản trước → *Restore*. Ai có quyền sửa đều làm được. |
| Xóa nhầm tài liệu, phần, dự án, danh mục | Admin: Settings → Maintenance → *Recycle Bin* → *Restore*. Giữ `RECYCLE_BIN_LIFETIME` ngày (mặc định 90). Khôi phục dự án sẽ khôi phục cả tài liệu bên trong. |
| Quá 90 ngày, hoặc cần cả hệ thống về một thời điểm | Restore từ backup (mục 5). Restore thay **toàn bộ** dữ liệu hiện tại; muốn lấy lại một tài liệu thì restore vào stack thử, copy nội dung sang. |
| Ai đã xóa/sửa gì | Settings → *Audit Log*, lọc theo người, loại hành động, thời gian. |

## 4. Nâng cấp phiên bản

Mỗi lần nâng là một task riêng (AGENTS.md):

1. Đọc release notes và CVE của BookStack / MariaDB / Caddy / ClamAV bản mới.
2. Sửa tag + digest trong `deploy/docker-compose.yml`; nếu có biến env mới, thêm vào cả `deploy/.env.example`.
3. Kiểm tra theme: các file trong `deploy/theme/arabica/lang/vi/` ghi đè theo key; bản mới thêm key thì chỉ hiện tiếng Việt gốc, không lỗi. Đọc lại giao diện sau khi nâng.
4. PR → CI (smoke, upload, seed, quét virus, drill backup/restore) phải xanh.
5. Trên server: chạy `scripts/backup.sh` trước, rồi `git pull`, `$DC pull`, `$DC up -d`. BookStack tự chạy migration khi khởi động. Chạy `scripts/smoke-test.sh`.
6. Lỗi thì quay lại: `git checkout <commit-cũ>`, `$DC up -d`, và nếu migration đã chạy thì restore bản backup vừa tạo.

Không tự nâng production ngoài cửa sổ đã báo trước.

## 5. Backup và restore

Chi tiết: `docs/guides/backup-restore.md`.

- `scripts/backup.sh` chạy 02:15 hằng ngày (cron), mã hóa bằng passphrase trong `BACKUP_PASSPHRASE_FILE`, giữ `BACKUP_KEEP` bản. RPO 24 giờ.
- Exit `3` = đã backup local nhưng chưa có `BACKUP_OFFHOST`. **Chưa có bản ngoài host thì mất server là mất hết.**
- Passphrase phải có một bản ngoài server. Mất passphrase là mất toàn bộ backup.
- Restore: `scripts/restore.sh <file.tar.gpg> --yes` (phá dữ liệu hiện tại). Diễn tập: `scripts/backup-restore-drill.sh` trên stack thử, không chạy trên production.
- Kiểm tra hằng tuần: có file của đêm qua ở cả local và off-host, dung lượng không giảm bất thường; thỉnh thoảng giải mã thử một bản (`docs/guides/deploy-behind-nginx.md` mục 6).

## 6. Quét virus

Chi tiết: `docs/guides/malware-scan.md`. `scripts/av-scan.sh` chạy mỗi giờ, self-test sáng thứ Hai. Cảnh báo đi syslog và webhook (`AV_ALERT_WEBHOOK`, Google Chat). Có file nhiễm: script **không tự xóa**. Admin xem cảnh báo để biết attachment/ảnh nào, xóa nó qua giao diện BookStack, báo người upload, rồi quét lại.

## 7. Sự cố thường gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
|---|---|
| Đăng nhập Google xong báo lỗi gửi email xác nhận | Settings → Registration có "giới hạn domain email". Xóa giá trị đó (`setting()->remove('registration-restrict')` qua tinker). |
| Người mới vào được nhưng không viết được | Chưa đặt *Default role* = Nhân viên, hoặc role thiếu quyền. Gán role cho người đó và sửa Settings → Registration. |
| Gmail cá nhân đăng nhập được | OAuth client không phải loại *Internal*. Sửa trong Google Cloud Console. |
| Logo/giao diện tiếng Việt không hiện (404, chữ gốc) | Container (uid 1000) không đọc được `deploy/theme`. `chmod -R o+rX deploy/theme` và `chmod o+x deploy`. |
| Link trong trang là `http://` hoặc sai domain | `APP_URL` sai. Sửa `.env`, `$DC up -d`, rồi `artisan bookstack:update-url <cũ> <mới>`. |
| Upload báo lỗi với file lớn | Giới hạn: nginx `client_max_body_size` ≥ `PROXY_MAX_BODY` > `FILE_UPLOAD_SIZE_LIMIT`. Xem `docs/guides/upload-file.md`. |
| Tìm kiếm thiếu kết quả sau restore | `artisan bookstack:regenerate-search`. |
| Cảnh báo `[SELF-TEST]` không đến sáng thứ Hai | Kênh cảnh báo hỏng: kiểm tra webhook, cron, log `av-scan.log`. |

Log: `$DC logs --tail=200 bookstack` (lỗi ứng dụng cũng nằm trong `/config/log/` của container), log cron trong thư mục log của user deploy.

## 8. Việc định kỳ

| Tần suất | Việc |
|---|---|
| Hằng tuần | Có backup đêm qua (local + off-host); thấy tin self-test quét virus; lướt Audit Log xem có xóa hàng loạt bất thường. |
| Hằng tháng | Rà soát tài liệu có dấu hiệu nhạy cảm (mật khẩu, hợp đồng, dữ liệu khách hàng) theo quy chế trang chủ; xem danh sách user, thu hồi người đã nghỉ; xem bản BookStack mới/CVE. |
| Hằng quý | Diễn tập restore từ một bản backup thật vào stack thử. |

## 9. Pilot (W3)

1. Chọn 2–3 dự án đang chạy và 5–10 người (mỗi dự án có một owner).
2. Owner tạo dự án trong đúng danh mục, dùng "Mẫu: Tổng quan dự án", gắn tag `git`, `owner`; mỗi người viết ít nhất 2 tài liệu và upload một file liên quan.
3. Sau 1 tuần, hỏi nhanh từng người: tìm được tài liệu cần không, vướng ở đâu (đăng nhập, soạn thảo, upload, tìm kiếm), thuật ngữ trên giao diện có dễ hiểu không.
4. Sửa theo phản hồi (mẫu, hướng dẫn, thuật ngữ trong theme), rồi mở cho toàn công ty.

Tiêu chí go-live: không còn lỗi chặn đăng nhập/viết/upload; backup có bản ngoài host; cảnh báo virus về đúng kênh; 2 admin SSO hoạt động.
