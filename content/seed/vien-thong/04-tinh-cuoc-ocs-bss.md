# Tính cước, OCS và BSS

## 1. Trả trước và trả sau

| | Trả trước (prepaid) | Trả sau (postpaid) |
|---|---|---|
| Tiền | Nạp trước vào tài khoản | Dùng trước, trả theo hóa đơn tháng |
| Tính cước | **Thời gian thực** (online): kiểm tra và trừ tiền ngay khi dùng | **Offline**: ghi CDR, cuối kỳ tính hóa đơn |
| Hệ thống | IN / OCS | Mediation → Rating → Billing |
| Hết tiền | Bị chặn dịch vụ ngay | Hạn mức tín dụng, nhắc nợ, khóa máy |

Ở các nước đang phát triển (Peru, Đông Nam Á, châu Phi…) phần lớn thuê bao là **trả trước** — nên hầu hết dịch vụ VAS phải tích hợp với tính cước thời gian thực.

## 2. IN và OCS

- **IN** (Intelligent Network): nền tảng thế hệ cũ cho trả trước. MSC hỏi IN qua **CAP/CAMEL** trước và trong cuộc gọi: "thuê bao còn tiền không, được gọi bao lâu?". Còn gọi là **IN/SCP** (Service Control Point).
- **OCS** (Online Charging System): thế hệ mới theo chuẩn 3GPP, tính cước thời gian thực cho thoại, SMS, data, VAS. Giao tiếp qua **Diameter** (giao diện **Gy** với PGW, **Ro** với IMS/ứng dụng) hoặc API riêng của hãng.
- **CCS / CHF** (5G): chức năng tính cước hội tụ, kế thừa vai trò OCS.
- **Convergent charging**: một hệ thống tính cước cho cả trả trước và trả sau.

Thành phần bên trong OCS (tên khác nhau tùy hãng):

| Thành phần | Chức năng |
|---|---|
| **Rating** | Tra bảng giá, tính số tiền cho một lần dùng |
| **Balance / Account management** | Quản lý tài khoản chính, tài khoản khuyến mãi, gói (bucket) phút/SMS/data |
| **Voucher / Recharge** | Nạp tiền bằng thẻ cào, kênh điện tử |
| **Session control** | Giữ (reserve) tiền khi bắt đầu, trừ thật khi kết thúc phiên |

### Các kiểu gọi OCS từ dịch vụ VAS

| Kiểu | Ý nghĩa |
|---|---|
| **Direct debit / IEC** (Immediate Event Charging) | Trừ ngay một khoản cố định (đăng ký gói, mua nội dung) |
| **Reserve → Commit (ECUR)** | Giữ tiền trước, thực hiện dịch vụ, rồi xác nhận trừ (hoặc hoàn) |
| **Refund** | Hoàn tiền khi dịch vụ lỗi |
| **Balance query** | Hỏi số dư (để quyết định có cho đăng ký không) |
| **Top-up / Credit** | Cộng tiền (nạp, ứng tiền) |

Bản tin Diameter tính cước: **CCR / CCA** (Credit-Control Request / Answer), loại *Initial*, *Update*, *Terminate*, *Event*. Mã kết quả hay gặp: `2001` thành công, `4012` không đủ tiền (credit limit reached).

## 3. CDR và luồng tính cước offline

**CDR** (Call Detail Record, còn gọi xDR / EDR / UDR): bản ghi mỗi lần sử dụng — ai, lúc nào, bao lâu/bao nhiêu, dịch vụ gì, bao nhiêu tiền.

```
Phần tử mạng / ứng dụng VAS ──CDR──► Mediation ──► Rating ──► Billing ──► Hóa đơn
                                     (gom, lọc,     (tính       (tổng hợp
                                      chuẩn hóa)     tiền)       kỳ cước)
```

CDR cũng là căn cứ cho **đối soát doanh thu** với đối tác và **kiểm soát doanh thu** (revenue assurance).

## 4. BSS và OSS

**BSS** (Business Support Systems) — hệ thống kinh doanh:

| Hệ thống | Chức năng |
|---|---|
| **CRM** | Thông tin khách hàng, tương tác, khiếu nại |
| **Product catalog** | Danh mục gói cước, dịch vụ, giá |
| **Order management / Provisioning** | Đấu nối, đổi gói, kích hoạt dịch vụ xuống mạng (HLR/HSS, OCS…) |
| **Billing** | Tính hóa đơn trả sau |
| **Sales / Distribution** | Bán hàng, đại lý, kho SIM, thẻ cào |
| **Payment** | Thu tiền, cổng thanh toán |

**OSS** (Operations Support Systems) — hệ thống vận hành mạng: giám sát cảnh báo (**NMS / FM**), hiệu năng (**PM**), cấu hình (**CM**), quản lý sự cố/ticket.

### BCCS

**BCCS** (Business and Customer Care System): bộ hệ thống BSS do Viettel tự phát triển và dùng tại Viettel và nhiều nhà mạng Viettel đầu tư ở nước ngoài (như Bitel – Peru, Metfone – Campuchia, Unitel – Lào, Natcom – Haiti, Movitel – Mozambique…). BCCS gồm nhiều phân hệ: quản lý khách hàng, bán hàng, đấu nối thuê bao, quản lý kho, tính cước/thanh toán, chăm sóc khách hàng… Khi làm dự án với các nhà mạng này, "lấy thông tin thuê bao", "kiểm tra gói cước", "đấu nối dịch vụ" thường là gọi API/WebService của các phân hệ BCCS.

> Tên phân hệ và API BCCS khác nhau theo từng thị trường và phiên bản — luôn lấy theo tài liệu tích hợp của nhà mạng trong dự án cụ thể.

### CC

"CC" có nhiều nghĩa, phải xem ngữ cảnh:

| Nghĩa | Ngữ cảnh |
|---|---|
| **Customer Care** — chăm sóc khách hàng | Hệ thống/phân hệ CSKH (tra cứu thuê bao, xử lý khiếu nại, hủy dịch vụ hộ khách), bộ phận CSKH |
| **Call Center / Contact Center** — tổng đài | Tổng đài CSKH (ví dụ đầu số hỗ trợ của nhà mạng) |
| **Country Code** — mã quốc gia | Trong số điện thoại: `51` là Peru, `84` là Việt Nam |
| **Credit-Control** | Trong Diameter (CCR/CCA), tính cước thời gian thực |

> Nếu trong tài liệu nội bộ của Arabica/nhà mạng, "CC" chỉ một hệ thống cụ thể, owner dự án cập nhật nghĩa chính xác vào bảng thuật ngữ.

## 5. Khi tích hợp với tính cước, cần làm rõ

- Gọi OCS trực tiếp hay qua lớp trung gian (VAS gateway, BCCS)?
- Giao thức (Diameter Ro, SOAP, REST), TPS cho phép, timeout.
- Trừ tài khoản nào (chính, khuyến mãi), thứ tự ưu tiên.
- Hành vi khi timeout: đã trừ hay chưa? Cách tra lại và hoàn tiền.
- Mã lỗi và cách xử lý từng mã.
- File CDR/đối soát: định dạng, tần suất, nơi nhận.
