# Tổng quan mạng di động

Tài liệu nhập môn cho người mới: mạng di động gồm những khối nào, dịch vụ của Arabica nằm ở đâu. Chi tiết từng thành phần ở các tài liệu sau trong dự án này; tra nhanh từ viết tắt ở *Thuật ngữ & từ viết tắt*.

## 1. Bức tranh chung

Một nhà mạng (operator, telco, MNO) có thể chia thành 6 khối:

```
 Thuê bao (điện thoại, SIM)
        │  sóng vô tuyến
 ┌──────▼──────────────────────┐
 │ 1. Mạng truy nhập vô tuyến  │  BTS / NodeB / eNodeB / gNodeB
 │    (RAN)                    │
 └──────┬──────────────────────┘
        │
 ┌──────▼──────────────────────┐      ┌──────────────────────────┐
 │ 2. Mạng lõi (Core)          │◄────►│ 3. Tính cước              │
 │  - CS: thoại, SMS           │      │  IN / OCS (trả trước)     │
 │  - PS: dữ liệu (data)       │      │  Billing (trả sau)        │
 │  - IMS: VoLTE, VoWiFi       │      └──────────────────────────┘
 └──────┬──────────────────────┘
        │  SMPP, USSD, MAP, Diameter, HTTP…
 ┌──────▼──────────────────────┐      ┌──────────────────────────┐
 │ 4. Dịch vụ giá trị gia tăng │◄────►│ 5. BSS / OSS              │
 │  (VAS): SMS, USSD, MMS,     │      │  CRM, bán hàng, khách hàng│
 │  nhạc chờ, nạp tiền…        │      │  (vd BCCS), giám sát mạng │
 └──────┬──────────────────────┘      └──────────────────────────┘
        │
 ┌──────▼──────────────────────┐
 │ 6. Đối tác: CP, SP, ngân    │
 │  hàng, ví, aggregator       │
 └─────────────────────────────┘
```

- **RAN** (Radio Access Network): trạm phát sóng, nơi điện thoại kết nối vào.
- **Core** (mạng lõi): định tuyến cuộc gọi, tin nhắn, phiên data; quản lý thuê bao và di động (thuê bao đang ở đâu).
- **Tính cước**: trừ tiền theo thời gian thực cho thuê bao trả trước (IN/OCS), ghi cước cho trả sau (CDR → billing).
- **VAS** (Value Added Services): dịch vụ ngoài thoại/data cơ bản — phần lớn sản phẩm Arabica nằm ở đây.
- **BSS/OSS**: hệ thống kinh doanh (khách hàng, gói cước, bán hàng, hóa đơn) và vận hành (giám sát, cấu hình mạng).
- **Đối tác**: nhà cung cấp nội dung (CP), nhà cung cấp dịch vụ (SP), ngân hàng/ví điện tử, aggregator.

## 2. Các thế hệ mạng

| Thế hệ | Trạm | Lõi thoại/SMS | Lõi data | Ghi chú |
|---|---|---|---|---|
| 2G (GSM) | BTS + BSC | MSC/VLR, HLR | SGSN/GGSN (GPRS/EDGE) | Thoại, SMS, USSD qua kênh báo hiệu |
| 3G (UMTS/WCDMA) | NodeB + RNC | MSC/VLR, HLR | SGSN/GGSN | Data nhanh hơn |
| 4G (LTE) | eNodeB | Thoại qua VoLTE (IMS) hoặc CSFB về 2G/3G | EPC: MME, SGW, PGW, HSS, PCRF | Toàn IP |
| 5G | gNodeB | VoNR (IMS) | 5GC: AMF, SMF, UPF, UDM, PCF, CHF | Kiến trúc dịch vụ (SBA) |

Thực tế một nhà mạng chạy song song nhiều thế hệ. SMS và USSD vẫn chủ yếu đi qua lõi 2G/3G (hoặc SMS over IMS/SGs với 4G).

## 3. Một tin nhắn đi qua mạng thế nào (ví dụ dịch vụ VAS)

Thuê bao nhắn `DK GAME` tới đầu số `1234` để đăng ký dịch vụ:

1. Điện thoại gửi SMS → RAN → **MSC** (hoặc MME/IMS với 4G).
2. MSC chuyển tới **SMSC** (trung tâm tin nhắn).
3. SMSC thấy đích là đầu số dịch vụ (shortcode) → chuyển cho **SMS Gateway** của dịch vụ qua giao thức **SMPP**. Đây là tin **MO**.
4. Hệ thống dịch vụ (của nhà mạng hoặc CP) xử lý cú pháp `DK GAME`, gọi **IN/OCS** để trừ tiền (hoặc ghi CDR để tính cước sau).
5. Dịch vụ gửi tin trả lời qua SMS Gateway → SMSC → thuê bao. Đây là tin **MT**.
6. Các ngày sau, hệ thống tự gia hạn: trừ tiền định kỳ và gửi MT thông báo.

Chi tiết các bước, thuật ngữ và các kiểu tính cước ở tài liệu *Dịch vụ giá trị gia tăng (VAS)* và *Tính cước, OCS và BSS*.

## 4. Những giao thức hay gặp

| Giao thức | Dùng giữa | Ghi chú |
|---|---|---|
| **SS7 / SIGTRAN** | Các phần tử lõi 2G/3G | Họ giao thức báo hiệu; SIGTRAN là SS7 chạy trên IP (M3UA, SCTP) |
| **MAP** | MSC, HLR, SMSC, USSD GW | Lấy thông tin thuê bao, định tuyến SMS, USSD |
| **CAP (CAMEL)** | MSC ↔ IN | Điều khiển cuộc gọi/tính cước thời gian thực cho trả trước |
| **Diameter** | Phần tử 4G/IMS, OCS, PCRF | Thay thế RADIUS/MAP trong 4G; Gy/Ro cho tính cước |
| **SMPP** | SMSC ↔ SMS Gateway / ESME | Gửi nhận SMS cho ứng dụng |
| **SIP** | IMS, VoIP, tổng đài | Thiết lập cuộc gọi trên IP |
| **HTTP/REST, SOAP** | Hệ thống VAS, BSS, đối tác | Tích hợp ứng dụng |

## 5. Arabica đứng ở đâu

Phần lớn sản phẩm của Arabica là **VAS** và **nền tảng tích hợp** với nhà mạng: gateway SMS/USSD/MMS, dịch vụ nạp tiền/ứng tiền (airtime), tin nhắn thoại, các nền tảng CP. Vì vậy hầu hết dự án sẽ tích hợp với: SMSC (SMPP), USSD GW, IN/OCS (trừ tiền), BSS/CRM của nhà mạng (thông tin thuê bao, gói cước), và đối tác thanh toán.

> Tài liệu này mang tính nhập môn, viết chung cho nhiều nhà mạng. Mỗi nhà mạng đặt tên và tách hệ thống khác nhau — với từng dự án, kiểm tra tài liệu tích hợp riêng của nhà mạng đó.
