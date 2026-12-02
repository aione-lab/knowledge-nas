# Cách tạo dự án và tài liệu

## 1. Tạo dự án

1. Vào danh mục phù hợp (**Sản phẩm**, **Hệ thống**, **Triển khai**, **Phòng ban** hoặc **Công ty**).
2. Bấm **Tạo dự án mới** (hoặc tạo từ menu **Tất cả dự án**, rồi gắn vào danh mục: mở danh mục → **Sửa** → kéo dự án vào).
3. Đặt tên rõ ràng: tên sản phẩm/hệ thống, kèm thị trường nếu là triển khai. Ví dụ: `SMS Gateway`, `Airtime Credit – Bitel Peru`.
4. Ở mục **Mẫu tài liệu mặc định**, chọn **Mẫu: Tổng quan dự án**. Từ đó mọi tài liệu mới trong dự án sẽ có sẵn khung.
5. Thêm **thẻ (tag)**:
   - `git` = đường dẫn repo, ví dụ `git` : `https://github.com/<org>/<repo>`. Nhiều repo thì thêm nhiều thẻ `git`.
   - `owner` = email người chịu trách nhiệm.
   - `loai` = `san-pham` / `he-thong` / `trien-khai` (tùy chọn).

## 2. Tạo tài liệu trong dự án

Mở dự án → **Tạo một tài liệu mới**. Khung mặc định là mẫu đã chọn ở bước 1.4. Muốn dùng mẫu khác: trong trình soạn thảo, mở thanh bên phải → biểu tượng **Mẫu** → chọn mẫu → **Thay thế nội dung tài liệu**.

Các mẫu có sẵn (dự án **Mẫu tài liệu**):

| Mẫu | Dùng khi |
|---|---|
| Mẫu: Tổng quan dự án | Tài liệu đầu tiên của mọi dự án |
| Mẫu: Kiến trúc hệ thống | Mô tả kiến trúc, thành phần, luồng, NFR |
| Mẫu: Runbook vận hành | Hướng dẫn vận hành, xử lý sự cố |
| Mẫu: Repository & Git | Danh sách repo, branch, cách build/deploy |

Gợi ý chia **Phần** cho dự án kỹ thuật: *Tổng quan*, *Kiến trúc*, *Tích hợp & API*, *Vận hành*, *Phát hành & UAT*.

## 3. Bản nháp và công bố

- Khi đang soạn, nội dung được lưu nháp tự động — **chỉ bạn thấy** bản nháp.
- Bấm **Lưu tài liệu** là công bố: mọi người thấy ngay.
- Mỗi lần lưu tạo một phiên bản. Xem lại hoặc khôi phục ở menu **Phiên bản** của tài liệu.

## 4. File đính kèm

Trong trình soạn thảo, thanh bên phải → **Tập tin đính kèm** → tải lên. Tối đa 50 MB mỗi file. Ưu tiên viết nội dung chính thành tài liệu (tìm kiếm được), file đính kèm cho bản gốc PDF/Word/Excel/sơ đồ. Nội dung bên trong file đính kèm **không** tìm kiếm được.

## 5. Tìm kiếm

- Từ khóa: tìm trong tên và nội dung tài liệu.
- `[git]`: các dự án có thẻ git. `[owner=ten@...]`: theo owner.
- `{type:page}`: chỉ tìm tài liệu; `{in_name:runbook}`: tên có chữ runbook.
