# PRD — Yêu cầu sản phẩm
## 1. Vấn đề và mục tiêu
Tài liệu phân tán, lệ thuộc cá nhân, thiếu nguồn chính thức và nguy cơ lộ lọt. Mục tiêu: mỗi tài liệu có chủ sở hữu nghiệp vụ, nguồn chính thức, quyền truy cập và lịch sử; nhân sự mới tiếp nhận dự án mà không cần hỏi lại mọi thông tin.

## 2. Phạm vi
P0: SSO, danh mục, wiki, upload, quyền, tìm kiếm nội dung trang, audit thao tác, version, backup, template, onboarding cơ bản. P1: checklist chất lượng, bàn giao, review, Git sync một chiều, dashboard, nhắc việc. P2: chỉ mục file đính kèm có ACL, kiểm soát xuất tài liệu nâng cao nếu có nhu cầu. Không AI, mobile native, thương mại hóa, quản lý source, quản lý mật khẩu, thay thế Jira/Git, đồng biên tập thời gian thực bắt buộc.

## 3. Đối tượng và tổ chức
- Nhân viên: đọc/sửa trong phạm vi cấp quyền; tìm kiếm; đề xuất cập nhật.
- Owner: chịu trách nhiệm hồ sơ, phân loại, đề xuất quyền, rà soát định kỳ.
- Reviewer: phê duyệt tài liệu theo phạm vi; không tự duyệt tài liệu nhạy cảm do mình soạn.
- Head: quản trị phạm vi phòng ban; xác nhận bàn giao; xem chỉ số được phép.
- IT/Security: cấu hình, SSO, audit, sự cố; quyền kỹ thuật đặc biệt có kiểm soát.
- BOD: dashboard tổng hợp; không mặc nhiên đọc mọi tài liệu.

Đối tượng Catalog: DEPARTMENT, PRODUCT, SYSTEM, DEPLOYMENT, COMPANY_WIKI. Mỗi đối tượng có mã bất biến, tên, mô tả, owner, deputy, trạng thái ACTIVE/ARCHIVED, phân loại, nhóm truy cập. Quan hệ N:M PRODUCT–SYSTEM; PRODUCT–DEPLOYMENT; DEPLOYMENT–SYSTEM. Mỗi đối tượng ánh xạ một Book hoặc nhiều Book tách theo vùng quyền. Shelf dùng phân loại hiển thị, không được xem là ranh giới bảo mật.

## 4. Yêu cầu chức năng
| ID | Yêu cầu | Nghiệm thu |
|---|---|---|
| FR01 | Đăng nhập SSO, MFA tại IdP | Tài khoản bị vô hiệu hóa không đăng nhập lại; phiên cũ bị thu hồi theo SLA |
| FR02 | Catalog và quan hệ | Tạo sản phẩm, gán owner, liên kết system/deployment, lọc theo quyền |
| FR03 | Tạo hồ sơ mẫu | Sinh checklist và link Book/Chapter/Page; không trùng khi retry |
| FR04 | Wiki | Soạn trực quan/Markdown, ảnh, bảng, link, lịch sử, phục hồi |
| FR05 | File | Upload theo loại và dung lượng; kiểm tra malware trước khi công bố; tải theo ACL |
| FR06 | Search | Chỉ kết quả được phép đọc, không lộ tên/snippet/tổng số tài liệu cấm |
| FR07 | Permission | Nhóm IdP và ACL nội dung; mặc định deny, kiểm tra ở API và đường dẫn trực tiếp |
| FR08 | Review | Phê duyệt revision cụ thể, ghi người duyệt và thời điểm; sửa lại làm mất hiệu lực phê duyệt |
| FR09 | Git | Liên kết repo; import danh sách đường dẫn Markdown allowlist một chiều; truy vết commit |
| FR10 | Health | Điểm và danh sách thiếu/quá hạn dựa trên hồ sơ bắt buộc |
| FR11 | Handover | Danh sách tài liệu/trách nhiệm, xác nhận tiếp nhận, chuyển owner, lưu lịch sử |
| FR12 | Onboarding | Tạo lộ trình đọc theo vai trò, ghi nhận hoàn thành |
| FR13 | Audit | Ghi thao tác quan trọng, từ chối truy cập, thay đổi quyền và export; tra cứu theo quyền |
| FR14 | Dashboard | Số hồ sơ, quá hạn, thiếu owner, đồng bộ lỗi; không lộ metadata bị hạn chế |
| FR15 | Notifications | Nhắc tài liệu đến hạn, review, bàn giao, sync lỗi; nội dung thông báo không lộ bí mật |
| FR16 | Archive | Lưu trữ, phục hồi có kiểm soát, xóa vĩnh viễn theo chính sách retention |

## 5. Luồng nghiệp vụ
### Tạo sản phẩm
Head/được ủy quyền tạo Catalog → chọn template → gán owner/deputy và nhóm → provision Book/Chapter/Page bằng tài khoản dịch vụ hạn chế → kiểm tra ACL → mở quyền cho nhóm → active. Nếu provision lỗi, giữ PROVISIONING_FAILED, retry idempotent; không mở quyền mặc định.
### Review
Tài liệu thông thường được sửa trực tiếp; Portal chỉ xác nhận chất lượng theo revision. Với tài liệu chính thức cần kiểm duyệt trước công bố: bản nháp trong Book hạn chế riêng, Reviewer kiểm tra snapshot/revision + attachment manifest; Publisher công bố sang Book chỉ đọc với người dùng thông thường; bản công bố cũ giữ nguyên tới khi bản mới thành công. Không dùng trạng thái Portal để giả định BookStack đã chặn đọc. Nếu POC không đảm bảo công bố an toàn, MVP chỉ hỗ trợ review sau xuất bản cho tài liệu không nhạy cảm; tài liệu kiểm duyệt nghiêm dùng thư mục staging thủ công có kiểm soát.
### Bàn giao
Head tạo case → kê khai tài liệu và nhiệm vụ → người nhận xác nhận từng mục → Head duyệt → đổi owner, nhóm và deputy → đối soát → đóng case. IT thu hồi tài khoản khi có hiệu lực nghỉ việc độc lập trạng thái case. Không chuyển mật khẩu qua wiki.
### Onboarding
Head chọn role + đối tượng → tạo checklist link tài liệu đã công bố → cấp quyền đúng phạm vi → nhân sự đọc/xác nhận → owner kiểm tra.

## 6. Quy tắc đo lường
Health = 40% đầy đủ + 25% còn hiệu lực + 15% review hợp lệ + 10% owner/deputy + 10% liên kết bắt buộc. Mỗi thành phần = số đạt / số áp dụng; nếu không áp dụng thì tái chuẩn hóa trọng số và hiển thị lý do. Tài liệu đạt khi tồn tại, truy cập được với vai trò mục tiêu và chưa archived; review theo revision. Điểm không thay thế đánh giá nội dung. KPI đề xuất sau baseline: 100% danh mục có owner; 90% hồ sơ bắt buộc; giảm 50% thời gian tìm/tiếp nhận; thu hồi quyền <=15 phút kể từ tín hiệu IT hợp lệ. Không mặc định đây là kết quả thực tế.
