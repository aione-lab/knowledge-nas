# Migration & Governance
## 1. Phân vùng tri thức
Company Wiki: quy trình, biểu mẫu, đào tạo; Departments: Kỹ thuật, Sản phẩm, Kinh doanh, Vận hành, HC/NS, Kế toán (tên chính thức cần xác nhận); Products: Airtime, SmartSMS, MMS, Voice Message...; Systems: SMSGW, USSDGW, OTA...; Deployments: từng đối tác/thị trường. Shelf để điều hướng; Book riêng cho vùng quyền. Tránh sao chép tài liệu chung, dùng link hệ thống gốc.

## 2. Quy trình chuyển đổi
Inventory theo owner: source location, title, type, version, classification, access group, size, checksum, source URL/path, retention, duplicate flag, destination, migration result. Không tự động quét máy cá nhân hoặc chat riêng; owner tự cung cấp nguồn được phép. Chọn bản authoritative, xác định bản lỗi thời, loại secret/PII, scan malware, chuyển file hoặc chuyển thành page nếu hữu ích, giữ original nếu cần. Mapping ACL trước import. Import vào staging Book hạn chế, đối soát count/hash/sample, owner ký nghiệm thu, publish hoặc move có kiểm tra ACL, giữ nguồn cũ read-only trong cửa sổ 30 ngày đề xuất; không xóa nguồn khi chưa có phê duyệt. Rollback: revoke target visibility, giữ source, revert mapping, audit case.

## 3. Pilot
Airtime Credit (dịch vụ), SMS Gateway (hệ thống), một Book quy trình kinh doanh/vận hành (phi kỹ thuật). Mỗi pilot chọn owner/deputy, 5–10 user đại diện; kiểm tra nhiệm vụ đọc, sửa, upload, tìm kiếm, bàn giao, quyền chéo. Kế hoạch rollout theo phòng ban sau gate. Số lượng pilot là đề xuất.

## 4. Quy chế
Tài liệu thuộc công ty; owner/deputy bắt buộc; tài liệu dự án chính thức chỉ ở wiki hoặc nguồn đã đăng ký; release gate kiểm tra hồ sơ bắt buộc; review định kỳ 90/180/365 ngày theo mức độ thay đổi; mỗi deployment có runbook, integration spec và contact role; không lưu credential. Quyền cấp theo nhóm và nhiệm vụ, Head duyệt, IT thực thi; review nhóm hàng quý; offboarding ngay khi hiệu lực. BOD xem health theo scope, không đánh giá chỉ bằng số trang. Template và checklist có version; không tự thay đổi yêu cầu của hồ sơ hiện hữu mà không review. Báo cáo hàng tháng gồm coverage, overdue, owner missing, sync errors, audit incidents; thiết lập baseline thời gian tìm tài liệu và onboarding trước rollout.

## 5. Kế hoạch 8 tuần đề xuất
W1 POC BookStack/IdP/ACL/API; W2 cấu trúc, template, quy chế, môi trường; W3–4 Portal catalog/checklist + quyền; W5 review/handover/Git sync; W6 security/backup/load test; W7 pilot migration + đào tạo; W8 rollout theo gate. Giả định 1 full-stack dev + 1 dev/integration, BA/Product bán thời gian, QA và IT/Security hỗ trợ. Chưa xác nhận nguồn lực; strict publication hoặc upload scanner có thể làm tăng tiến độ. Nếu chỉ dùng native wiki + template + quản trị thủ công, có thể pilot sớm sau W2 khi security gate đạt.
