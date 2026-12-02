# Nghiên cứu nền tảng và POC
Tra cứu tài liệu chính thức ngày 02/12/2026. Điểm tư vấn (không benchmark): BookStack 91/100; Wiki.js 81/100; XWiki 84/100. Trọng số dễ dùng 25, editor 20, security 20, integration 15, Git 5, ops 15; điểm từng nhóm BookStack 5/5/4/4/3/5; Wiki.js 4/4/4/4/5/4; XWiki 4/5/5/5/3/2. Tính theo tổng trọng số * điểm/5. BookStack phù hợp quy mô và đối tượng phi kỹ thuật; XWiki là phương án dự phòng nếu workflow/structure không phù hợp; Wiki.js phù hợp kỹ thuật hơn. Kiểm tra license và phiên bản stable còn hỗ trợ tại Sprint 0.

Nguồn:
- https://www.bookstackapp.com/docs/ — tổng quan tài liệu.
- https://www.bookstackapp.com/docs/admin/oidc-auth/ — OIDC, group mapping.
- https://www.bookstackapp.com/docs/user/ — role, search, editor và tổ chức nội dung.
- https://www.bookstackapp.com/docs/user/attachments/ — attachment ACL, không index nội dung file native.
- https://www.bookstackapp.com/docs/admin/upload-config/ — private image config cần chọn đúng.
- https://www.bookstackapp.com/docs/admin/security/ — lưu ý security.
- https://www.bookstackapp.com/docs/admin/backup-restore/ — backup/restore thủ công.
- https://github.com/BookStackApp/BookStack/releases — release history, kiểm tra security fix trước pin.
- https://github.com/BookStackApp/BookStack/blob/development/routes/api.php — tham khảo API, không coi development là contract stable.
- https://js.wiki/ ; https://docs.js.wiki/admin/permissions ; https://docs.requarks.io/en/storage/git — Wiki.js, lưu ý docs v2 và v3 khác nhau.
- https://www.xwiki.org/xwiki/bin/view/Main/License ; https://www.xwiki.org/xwiki/bin/view/Documentation/UserGuide/Features/XWikiRESTfulAPI ; https://extensions.xwiki.org/xwiki/bin/view/Extension/OpenID%20Connect/OpenID%20Connect%20Authenticator/WebHome — XWiki.

POC bắt buộc: 2 phòng ban + 1 nhóm confidential, login/group mapping, quyền direct page/file/image, search, export, session revoke, API role/content operations, backup restore, upload scan, audit actor association, Git mirror, strict publication feasibility. Capture evidence và ADR go/no-go. Nếu BookStack không đạt security bắt buộc, không mở production; đánh giá XWiki/alternative hoặc giảm scope không nhạy cảm với BOD phê duyệt. Không bypass ACL để đạt deadline.
