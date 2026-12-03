# Điều kiện triển khai — Arabica Knowledge Hub (Phase 1)

Tài liệu này liệt kê những gì phải có **trước khi** cài đặt và trước khi go-live, ai chịu trách nhiệm, và mức an toàn dữ liệu đạt được. Cách cài từng bước: `02-huong-dan-trien-khai.md`.

## 1. Hệ thống gồm những gì

```
Trình duyệt ──HTTPS──> [nginx của server, nếu có] ──> Caddy (proxy) ──> BookStack ──> MariaDB
                                                                        │
                                                         ClamAV (quét file upload định kỳ)
```

| Thành phần | Phiên bản (pin digest) | Vai trò |
|---|---|---|
| BookStack | v26.09.3 (image linuxserver `v26.09.3-ls302`) | Ứng dụng kho tài liệu |
| MariaDB | 11.4.14 LTS | Cơ sở dữ liệu |
| Caddy | 2.11.9 | Reverse proxy, TLS, header bảo mật, giới hạn upload |
| ClamAV | 1.5.5 | Quét virus thư mục upload mỗi giờ |

Toàn bộ chạy bằng Docker Compose, cấu hình nằm trong repo. Chỉ proxy mở port; database không ra ngoài.

## 2. Hạ tầng máy chủ

Số liệu đo trên bản đang chạy (4 container, ít dữ liệu): BookStack ~60 MB RAM, MariaDB ~50 MB, Caddy ~12 MB, **ClamAV ~1–1,5 GB** (nặng nhất). Image tổng ~1,5 GB, chữ ký virus ~180 MB.

| Hạng mục | Tối thiểu (pilot) | Khuyến nghị (~50 người) |
|---|---|---|
| CPU | 2 vCPU | 4 vCPU |
| RAM | 4 GB | 8 GB |
| Ổ hệ thống + Docker | 40 GB SSD | 60 GB SSD |
| Ổ dữ liệu (DB + file upload) | 50 GB | theo dung lượng tài liệu dự kiến × 2, luôn trống ≥ 30% |
| Hệ điều hành | Ubuntu Server 22.04/24.04 LTS (hoặc Linux tương đương) | như bên trái |
| Docker | Docker Engine ≥ 24, Docker Compose plugin v2 | bản mới nhất ổn định |

Yêu cầu thêm:
- **Máy riêng cho Knowledge Hub**, không chạy chung với ứng dụng khác. Chạy chung thì một ứng dụng làm đầy ổ hoặc hết RAM sẽ kéo sập cả kho tài liệu.
- Đồng hồ hệ thống đồng bộ NTP (đăng nhập Google và log phụ thuộc giờ chuẩn).
- Một user deploy có quyền `docker` (không cần root để vận hành hằng ngày).
- Ước lượng dung lượng: nếu công ty có sẵn kho tài liệu cũ, đo tổng dung lượng trước để chọn ổ dữ liệu.

## 3. Mạng, tên miền, chứng chỉ

| Hạng mục | Yêu cầu |
|---|---|
| Tên miền | Một subdomain riêng, ví dụ `wiki.<domain-công-ty>`. Không dùng IP: Google không chấp nhận IP làm địa chỉ đăng nhập. |
| DNS | Bản ghi trỏ về server. Có thể chỉ phân giải trong mạng nội bộ/VPN. |
| Chứng chỉ TLS | Một trong ba: (a) Caddy tự xin Let's Encrypt (server phải nhận được port 80/443 từ internet), (b) chứng chỉ công ty, (c) nginx sẵn có trên server giữ TLS. |
| Port vào | Chỉ 443 (và 80 để chuyển sang HTTPS). Đóng mọi port khác, kể cả port database. |
| Phạm vi truy cập | Khuyến nghị chỉ mạng công ty + VPN. Nếu mở internet: bắt buộc bật đăng nhập Google trước khi mở. |
| Kết nối ra ngoài | `accounts.google.com`, `oauth2.googleapis.com`, `www.googleapis.com` (đăng nhập); `database.clamav.net` (cập nhật chữ ký virus); registry Docker (`lscr.io`, `ghcr.io`, `docker.io`) khi cài/nâng cấp; đích backup ngoài server. |
| Quản trị từ xa | SSH qua VPN/bastion, đăng nhập bằng key. |

## 4. Google Workspace (đăng nhập)

| Cần có | Ai làm |
|---|---|
| OAuth client loại **Internal** trong Google Cloud project thuộc organization công ty | Google Workspace admin |
| Redirect URI chính xác `https://<subdomain>/oidc/callback` | Google admin, theo giá trị IT cung cấp |
| Client ID + Client secret gửi qua kênh bảo mật (password manager), không qua chat/email | Google admin → IT |
| Danh sách **2 admin** của Knowledge Hub (email công ty) | Ban giám đốc / PO |

Loại **Internal** là thứ chặn Gmail cá nhân và người ngoài công ty. Không có nó thì không đạt yêu cầu bảo mật. Chi tiết: `docs/guides/sso-google-workspace.md`.

## 5. Lưu trữ an toàn dữ liệu (bắt buộc trước khi đưa tài liệu thật lên)

Yêu cầu: tài liệu không bị mất khi server hỏng, bị xóa nhầm, bị phá hoại hay mã độc tống tiền. Không hệ thống nào "không bao giờ mất", nên cam kết bằng hai con số:

| Chỉ số | Ý nghĩa | Mục tiêu Phase 1 |
|---|---|---|
| **RPO** | Dữ liệu tối đa có thể mất khi có sự cố | ≤ 24 giờ (hiện tại); khuyến nghị nâng lên ≤ 1 giờ trước khi đưa toàn bộ quy trình công ty lên |
| **RTO** | Thời gian khôi phục xong dịch vụ | ≤ 4 giờ, kể cả khi mất hẳn server |

Những lớp bảo vệ có sẵn và cần bổ sung:

| Lớp | Bảo vệ khỏi | Trạng thái |
|---|---|---|
| Lịch sử sửa từng tài liệu | Sửa sai | Có sẵn |
| Thùng rác 90 ngày | Xóa nhầm | Có sẵn |
| Nhật ký hoạt động (audit log) | Không biết ai xóa/sửa | Có sẵn |
| Backup mã hóa hằng đêm (DB + file + cấu hình) | Hỏng dữ liệu | Có sẵn (`scripts/backup.sh`) |
| **Bản backup ngoài server** | Hỏng ổ, mất server, cháy phòng máy | **Cần IT cấp đích** (`BACKUP_OFFHOST`) |
| **Bản backup không xóa được** (versioning / Object Lock / NAS snapshot chỉ đọc) | Mã độc tống tiền, kẻ xâm nhập xóa cả backup | **Cần IT chọn giải pháp** |
| **Khóa giải mã backup cất ngoài server**, ≥ 2 người giữ | Mất khóa = mất toàn bộ backup | **Cần ban giám đốc chỉ định người giữ** |
| Cảnh báo khi backup lỗi, ổ đầy > 85%, site sập | Hỏng âm thầm, phát hiện quá muộn | Cần bổ sung (agent làm được khi có webhook Google Chat) |
| Backup DB mỗi giờ | Mất tới 24 giờ dữ liệu | Cần bổ sung nếu chọn RPO 1 giờ |
| Diễn tập khôi phục hằng quý lên máy khác | Backup có mà không khôi phục được | Quy trình có (`backup-restore-drill.sh`), cần lịch và người làm |

Nguyên tắc **3-2-1**: 3 bản dữ liệu (bản chạy + 2 backup), trên 2 loại lưu trữ khác nhau, 1 bản ở nơi khác server (NAS khác phòng hoặc cloud).

Đích backup ngoài server, chọn một:

| Phương án | Ưu | Nhược |
|---|---|---|
| NAS công ty (thư mục mount hoặc rsync qua SSH) | Rẻ, nằm trong mạng nội bộ | Cùng tòa nhà; phải bật snapshot chỉ đọc để chống ransomware |
| Object storage có Object Lock (S3 hoặc tương thích) | Không xóa được trong thời hạn khóa, khác địa điểm | Chi phí hằng tháng, cần thêm bước đẩy lên (chưa có sẵn trong script) |
| Server backup riêng qua rsync/SSH | Kiểm soát hoàn toàn | Tự vận hành, tự giữ phiên bản |

Dung lượng đích backup ≈ dung lượng dữ liệu × số bản giữ (mặc định 30 bản ngày, file đã nén + mã hóa).

## 6. Chính sách và phân quyền

- Phase 1: **mọi nhân viên xem, sửa, xóa mọi tài liệu**. Vì vậy **cấm** đưa lên: mật khẩu, khóa API, dữ liệu cá nhân khách hàng, hợp đồng, bảng lương, tài liệu nhân sự, tài chính.
- Muốn lưu "tất cả tài liệu và quy trình công ty", kể cả loại nhạy cảm, phải làm phân quyền theo phòng ban trước (BookStack có sẵn, chỉ cấu hình). Cần ban giám đốc chốt: danh sách phòng ban, ai xem/sửa được danh mục nào.
- Quy chế lưu trữ hiển thị trên trang chủ; mỗi dự án có owner chịu trách nhiệm nội dung.

## 7. Nhân sự và trách nhiệm

| Vai trò | Trách nhiệm | Người phụ trách |
|---|---|---|
| Ban giám đốc / PO | Duyệt go-live, chốt chính sách nội dung và phân quyền, chỉ định người giữ khóa backup | _(điền)_ |
| Google Workspace admin | Tạo OAuth client Internal, khóa tài khoản người nghỉ việc | _(điền)_ |
| IT vận hành | Cấp server, DNS, TLS, firewall, đích backup ngoài server; theo dõi cảnh báo; diễn tập khôi phục | _(điền)_ |
| Admin Knowledge Hub (2 người) | Gán quyền, thu hồi quyền, khôi phục nội dung, rà soát tài liệu nhạy cảm hằng tháng | _(điền)_ |
| Owner từng dự án | Nội dung, cập nhật tài liệu dự án | theo dự án |

## 8. Checklist trước khi cài đặt

| # | Hạng mục | Ai | Xong |
|---|---|---|---|
| 1 | Server riêng đạt cấu hình mục 2, đã cài Docker, có user deploy | IT | ☐ |
| 2 | Subdomain + DNS trỏ về server | IT | ☐ |
| 3 | Phương án TLS (Let's Encrypt / chứng chỉ công ty / nginx sẵn có) | IT | ☐ |
| 4 | Firewall chỉ mở 443/80, server ra được các địa chỉ mục 3 | IT | ☐ |
| 5 | OAuth client Google loại Internal, Client ID/secret đã chuyển qua kênh bảo mật | Google admin | ☐ |
| 6 | Email 2 admin | PO | ☐ |
| 7 | Đích backup ngoài server (+ cơ chế không xóa được) | IT | ☐ |
| 8 | Password manager để cất: mật khẩu break-glass, khóa backup, Client secret | IT | ☐ |
| 9 | Webhook Google Chat cho cảnh báo (một space cho admin) | IT | ☐ |

## 9. Checklist trước go-live

| # | Hạng mục | Cách kiểm | Xong |
|---|---|---|---|
| 1 | Smoke test | `scripts/smoke-test.sh https://<subdomain>` 6/6 PASS | ☐ |
| 2 | Nhân viên đăng nhập bằng mail công ty, viết và upload được | Thử với 1 tài khoản thường | ☐ |
| 3 | Gmail cá nhân bị chặn | Thử đăng nhập | ☐ |
| 4 | Chưa đăng nhập không xem được trang/file/ảnh | Mở link trực tiếp ở cửa sổ ẩn danh | ☐ |
| 5 | 2 admin dùng SSO hoạt động; tài khoản mặc định đã bị thay | Settings → Users | ☐ |
| 6 | Backup đêm qua có ở **cả** server và đích ngoài | Xem thư mục backup và đích | ☐ |
| 7 | Khóa backup đã cất ngoài server, 2 người giữ | Xác nhận của người giữ | ☐ |
| 8 | Đã khôi phục thử một bản backup lên máy khác thành công | Biên bản diễn tập, ghi thời gian thực tế (RTO) | ☐ |
| 9 | Cảnh báo virus về Google Chat (self-test) | `scripts/av-scan.sh --self-test` | ☐ |
| 10 | Lịch backup/quét virus đã cài (cron) | `crontab -l` | ☐ |
| 11 | Pilot 2–3 dự án, 5–10 người, đã sửa theo phản hồi | Ghi nhận pilot | ☐ |
| 12 | Quy chế nội dung đã công bố trên trang chủ | Mở trang chủ | ☐ |

Mục 6–8 chưa đạt thì **không** đưa tài liệu quan trọng lên, dù hệ thống đã chạy.
