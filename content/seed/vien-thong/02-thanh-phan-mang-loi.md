# Thành phần mạng vô tuyến và mạng lõi

Mô tả ngắn từng phần tử: làm gì, nói chuyện với ai. Đủ để đọc hiểu tài liệu tích hợp của nhà mạng, không đi sâu vào cấu hình.

## 1. Mạng truy nhập vô tuyến (RAN)

| Phần tử | Thế hệ | Chức năng |
|---|---|---|
| **BTS** (Base Transceiver Station) | 2G | Trạm phát sóng GSM |
| **BSC** (Base Station Controller) | 2G | Điều khiển nhiều BTS: cấp kênh, chuyển giao (handover) |
| **NodeB** | 3G | Trạm phát sóng UMTS |
| **RNC** (Radio Network Controller) | 3G | Điều khiển nhiều NodeB |
| **eNodeB / eNB** | 4G | Trạm LTE, tự điều khiển (không còn bộ điều khiển riêng) |
| **gNodeB / gNB** | 5G | Trạm 5G NR |

Một "site" thường đặt chung thiết bị 2G/3G/4G/5G. Cell ID / LAC / TAC cho biết thuê bao đang ở vùng nào — một số dịch vụ VAS dùng thông tin này (dịch vụ theo vị trí).

## 2. Lõi chuyển mạch kênh (CS) — thoại và SMS

| Phần tử | Chức năng |
|---|---|
| **MSC** (Mobile Switching Center) | Tổng đài di động: thiết lập cuộc gọi, chuyển SMS, kích hoạt tính cước trả trước (qua CAP tới IN) |
| **VLR** (Visitor Location Register) | Dữ liệu tạm của thuê bao đang ở vùng MSC phục vụ; thường tích hợp trong MSC |
| **GMSC** (Gateway MSC) | MSC làm cổng với mạng khác (cố định, nhà mạng khác) |
| **MSC-S / MGW** | Kiến trúc tách: MSC Server điều khiển, Media Gateway chuyển thoại |
| **HLR** (Home Location Register) | CSDL gốc của thuê bao: MSISDN ↔ IMSI, dịch vụ được dùng, đang ở MSC/VLR nào |
| **AuC** (Authentication Center) | Lưu khóa bí mật của SIM để xác thực; đi kèm HLR |
| **EIR** (Equipment Identity Register) | Danh sách IMEI thiết bị (cho phép/chặn) |
| **STP** (Signal Transfer Point) | Định tuyến bản tin báo hiệu SS7 giữa các phần tử |
| **SMSC** (Short Message Service Center) | Lưu và chuyển tiếp SMS; giao tiếp ứng dụng qua SMPP |
| **USSD GW / USSDC** | Xử lý phiên USSD (`*123#`), chuyển tới ứng dụng VAS |

## 3. Lõi chuyển mạch gói (PS) — data

| Phần tử | Thế hệ | Chức năng |
|---|---|---|
| **SGSN** | 2G/3G | Quản lý di động và phiên data của thuê bao |
| **GGSN** | 2G/3G | Cổng ra Internet, cấp IP, điểm tính cước data |
| **MME** (Mobility Management Entity) | 4G | Báo hiệu: đăng nhập mạng, xác thực, di động |
| **SGW** (Serving Gateway) | 4G | Chuyển gói giữa eNodeB và PGW |
| **PGW** (PDN Gateway) | 4G | Cổng ra Internet/APN, cấp IP, áp chính sách và tính cước |
| **HSS** (Home Subscriber Server) | 4G/IMS | "HLR của 4G": hồ sơ thuê bao, xác thực |
| **PCRF** (Policy and Charging Rules Function) | 4G | Chính sách: tốc độ, gói data, ưu tiên |
| **DRA** (Diameter Routing Agent) | 4G | Định tuyến bản tin Diameter (tương tự STP của SS7) |
| **AMF / SMF / UPF** | 5G | Tương ứng MME / quản lý phiên / chuyển gói user plane |
| **UDM / AUSF** | 5G | Dữ liệu thuê bao / xác thực (tương ứng HSS) |
| **PCF** | 5G | Chính sách (tương ứng PCRF) |
| **CHF** | 5G | Chức năng tính cước (giao tiếp với OCS/CCS) |

**APN** (Access Point Name): tên "cổng" data, ví dụ `internet`, `mms`. MMS thường đi qua APN riêng.

## 4. IMS — thoại trên IP

| Phần tử | Chức năng |
|---|---|
| **P-CSCF / I-CSCF / S-CSCF** | Các proxy/máy chủ SIP: tiếp nhận, định tuyến, điều khiển phiên |
| **TAS** (Telephony Application Server) | Logic dịch vụ thoại: chuyển tiếp, chờ cuộc gọi… |
| **IP-SM-GW** | Chuyển SMS giữa IMS và SMSC truyền thống |

Dùng cho **VoLTE**, **VoWiFi**, **VoNR**.

## 5. Định danh thuê bao và thiết bị

| Định danh | Là gì | Ví dụ / ghi chú |
|---|---|---|
| **MSISDN** | Số điện thoại | Định dạng quốc tế không dấu `+`: `51987654321` |
| **IMSI** | Mã thuê bao trên SIM, duy nhất | MCC + MNC + số riêng; không lộ ra cho người dùng |
| **ICCID** | Số serial của SIM | In trên thẻ SIM |
| **IMEI** | Mã thiết bị (máy) | `*#06#` |
| **MCC / MNC** | Mã quốc gia / mã nhà mạng | VN MCC 452; Peru MCC 716 |
| **Ki** | Khóa bí mật của SIM | Chỉ có trong SIM và AuC — không bao giờ xuất hiện trong tài liệu dự án |

Quy ước khi viết tài liệu: luôn ghi rõ trường nào là **MSISDN** hay **IMSI**, có mã quốc gia hay không, có số 0 đầu hay không — đây là nguồn lỗi tích hợp phổ biến nhất.
