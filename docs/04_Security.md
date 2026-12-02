# Security — phân quyền và kiểm soát rủi ro
## 1. Chính sách
INTERNAL (nhân sự active); RESTRICTED (nhóm dự án); CONFIDENTIAL (nhóm được phê duyệt riêng); HIGHLY_CONFIDENTIAL (chỉ khi security chấp thuận môi trường; nếu yêu cầu DRM hoặc ngăn tải tuyệt đối, lưu vault/DMS chuyên dụng và chỉ link). Không lưu password, SSH key, token, dữ liệu khách hàng production, bản dump hoặc PII không cần thiết. Không guest/public link; TLS; VPN/private network; MFA IdP. Admin tài liệu không mặc nhiên là admin hạ tầng; root có khả năng kỹ thuật đọc dữ liệu nên phải kiểm soát bằng quy trình break-glass, audit và phân tách trách nhiệm.

| Hành động | Nhân viên | Editor | Owner | Reviewer | Head | IT admin |
|---|---|---|---|---|---|---|
| Đọc | scope | scope | scope | scope | scope | không mặc định |
| Sửa wiki draft | không | scope | scope | nếu editor | nếu editor | không mặc định |
| Quản lý metadata | không | nếu cấp | scope | không | scope | cấu hình |
| Duyệt | không | không | nếu reviewer | scope | nếu reviewer | không |
| Công bố strict | không | không | nếu publisher | nếu publisher | nếu publisher | không |
| Yêu cầu quyền | có | có | có | có | có | có |
| Cấp quyền | không | không | đề xuất | không | duyệt scope | thực thi |
| Audit | cá nhân nếu có | không | scope nếu cấp | không | scope nếu cấp | security role |

## 2. Identity
IdP groups ánh xạ exact external ID, không dựa email domain đơn thuần. Không tự động cấp role editor cho tài khoản mới. Mapping kiểm tra group removal, login lại, refresh và session hiện hành; IdP logout đơn thuần không đảm bảo thu hồi BookStack session. Thiết kế offboarding IT: disable IdP, remove groups, revoke IdP sessions, disable/revoke Portal và wiki local sessions bằng cơ chế đã POC; nếu chưa có API phù hợp dùng quy trình admin xác minh thực tế. SLA 15 phút từ ticket có hiệu lực. Fallback deny toàn bộ truy cập người bị thu hồi qua gateway nếu cần; kiểm tra identity binding gateway trước khi áp dụng. Break-glass account lưu offline/vault, MFA nếu hỗ trợ, giám sát và diễn tập; không cho local login thường.

## 3. File & browser
File/image riêng tư được phục vụ qua lớp authorization native; xác minh direct URL, thumbnails, export, search, recycle bin và cache. Không chọn public image mode. Upload allowlist PDF/DOCX/XLSX/PPTX/PNG/JPEG/TXT/MD; max 50 MB đề xuất; từ chối executable, HTML, macro hoặc archive chưa kiểm soát. MIME magic bytes, tên file chuẩn hóa, quét malware fail closed trước release. Native upload chỉ bật nếu POC có cơ chế scan trước hiển thị, hoặc dùng vùng staging hạn chế và publication thủ công; không tuyên bố có scanning native. CSP, secure cookie, CSRF, no-store cho nội dung nhạy cảm, hạn chế embed và external fetch. Download/export quyền riêng nếu native hỗ trợ; nếu không, không hứa ngăn tải đối với người có quyền đọc. Watermark chỉ optional, không ngăn chụp màn hình.

## 4. Audit & retention
Ghi login/logout nếu quan sát được, permission grant/revoke, create/edit/delete, review, sync, export/download/read quan trọng, 403, admin config. Native audit không giả định ghi mọi lượt đọc/download. Gateway logs cần identity và resource correlation, không ghi URL token/query chứa secret; nếu không thể gắn identity đáng tin cậy, không đạt gate audit đọc nhạy cảm. Collector riêng quyền append, mã hóa, retention 365 ngày đề xuất; backup 30 ngày daily + 12 monthly tùy chính sách; không log nội dung file. Theo dõi alert truy cập hàng loạt, grant quyền bất thường, failed login; ngưỡng pilot điều chỉnh. Retention tài liệu do Head/Legal duyệt; legal hold chặn purge.

## 5. Threat model
| Rủi ro | Kiểm soát | Kiểm thử |
|---|---|---|
| IDOR/BOLA | kiểm tra scope mọi object, native ACL | đổi ID, link trực tiếp |
| Search leak | native ACL + filtered catalog | keyword chỉ có trong tài liệu cấm |
| Session cũ | revoke thực tế và deny at gateway | thử cookie cũ sau offboarding |
| API token bypass | token theo scope, vault, no client | thử repo/page ngoài phạm vi |
| Upload malware/XSS | scan, sanitize, CSP, staging | EICAR, MIME giả, script test |
| SSRF từ Git/embeds | allowlist host, egress policy | URL private/metadata service test |
| Backup leak | mã hóa, key độc lập, access audit | restore với quyền hạn chế |
| Privilege escalation | separate roles, review group mapping | nhóm kết hợp, quyền kế thừa |
| Ransomware | off-host immutable backup, restore drill | mô phỏng mất host |
| Exfiltration nội bộ | least privilege, audit, policy | tải hàng loạt, export |

Go-live gate: không còn lỗi Critical/High chưa xử lý; test cross-scope và session revoke đạt; security owner ký xác nhận. Không coi pentest checklist là chứng nhận bảo mật.
