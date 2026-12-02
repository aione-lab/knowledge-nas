# Dịch vụ giá trị gia tăng (VAS)

VAS là các dịch vụ chạy trên mạng nhà mạng ngoài thoại/data cơ bản: SMS dịch vụ, USSD, MMS, nhạc chờ, tin nhắn thoại, nạp/ứng tiền, nội dung số… Đây là mảng chính của Arabica.

## 1. Các bên tham gia

| Bên | Vai trò |
|---|---|
| **Nhà mạng** (MNO, telco, operator) | Sở hữu thuê bao, mạng, đầu số, hệ thống tính cước |
| **CP** (Content Provider) | Cung cấp nội dung/dịch vụ (game, tin tức, nhạc…) |
| **SP** (Service Provider) | Doanh nghiệp vận hành dịch vụ trên mạng nhà mạng; nhiều khi CP và SP là một |
| **Aggregator / VAS gateway provider** | Đứng giữa nhà mạng và nhiều CP: một kết nối tới nhà mạng, chia cho nhiều CP |
| **MVNO** | Nhà mạng ảo: bán dịch vụ di động dựa trên mạng của MNO khác |

Doanh thu thường chia theo **revenue share** giữa nhà mạng và CP/SP.

## 2. Kênh tương tác với thuê bao

| Kênh | Đặc điểm | Hệ thống phía nhà mạng |
|---|---|---|
| **SMS** | Thuê bao nhắn cú pháp tới đầu số; dịch vụ trả lời bằng SMS | SMSC, SMS Gateway, giao thức SMPP |
| **USSD** | Menu `*123#`, phiên tương tác thời gian thực, không lưu trên máy | USSD Gateway, MAP |
| **MMS** | Tin nhắn có ảnh/âm thanh/video | MMSC, giao thức MM7 cho ứng dụng |
| **IVR** | Gọi tới tổng đài, nghe và bấm phím | IVR platform, SIP/ISUP |
| **WAP/Web/App** | Đăng ký qua trang web/ứng dụng, xác thực bằng số thuê bao (header enrichment) hoặc OTP | WAP gateway, portal |
| **OTA** | Cập nhật cấu hình/ứng dụng trên SIM qua sóng | OTA platform, SMS loại đặc biệt |

## 3. MO và MT

- **MO** (Mobile Originated): tin xuất phát từ thuê bao. Ví dụ thuê bao nhắn `DK GAME` gửi `1234`.
- **MT** (Mobile Terminated): tin gửi tới thuê bao. Ví dụ dịch vụ trả lời "Bạn đã đăng ký thành công…".

Hai thuật ngữ này dùng cho mọi kênh (SMS, MMS, cuộc gọi), nhưng hay gặp nhất với SMS dịch vụ. Tính cước VAS thường theo một trong hai hướng:

| Kiểu | Ai bị trừ tiền | Khi nào |
|---|---|---|
| **MO charging** | Thuê bao, khi gửi MO tới đầu số có giá | Đầu số dịch vụ có mức cước theo đầu số (vd đầu số 8xxx ở VN) |
| **MT charging** | Thuê bao, khi nhận MT có tính phí | Dịch vụ nội dung trả tiền theo tin nhận được |
| **Subscription** | Thuê bao, trừ định kỳ (ngày/tuần/tháng) | Dịch vụ thuê bao, gia hạn tự động |
| **Event / one-off** | Thuê bao, trừ một lần khi mua | Mua nội dung lẻ |

Ngoài ra còn **MT miễn phí** (thông báo, OTP) và **MT quảng cáo** — thường bị quy định chặt (giờ gửi, danh sách từ chối nhận, nội dung).

## 4. Vòng đời thuê bao dịch vụ (subscription)

```
Đăng ký (MO "DK", USSD, web)
   │
   ▼
Xác nhận (double opt-in: thuê bao trả lời "Y" hoặc nhập OTP) ── theo quy định nhà mạng/quốc gia
   │
   ▼
Trừ tiền lần đầu (gọi IN/OCS) ──► thất bại (không đủ tiền) → retry / chờ gia hạn
   │
   ▼
Đang hoạt động ─► gia hạn định kỳ (renew): trừ tiền + MT thông báo
   │                    └─► hết tiền nhiều lần → tạm dừng (suspend) → hủy
   ▼
Hủy (MO "HUY", USSD, CSKH, nhà mạng chủ động)
```

Thuật ngữ hay gặp: **register / unregister (subscribe / unsubscribe)**, **renew / renewal**, **retry charging**, **grace period**, **churn** (tỉ lệ rời bỏ), **ARPU** (doanh thu trung bình/thuê bao).

## 5. Các luồng tích hợp điển hình

**SMS dịch vụ (qua SMPP)**

1. SMSC → SMS GW: `deliver_sm` (MO).
2. SMS GW → ứng dụng: HTTP/queue.
3. Ứng dụng → OCS: trừ tiền (nếu MT charging hoặc đăng ký).
4. Ứng dụng → SMS GW → SMSC: `submit_sm` (MT).
5. SMSC → SMS GW: `deliver_sm` dạng **DLR** (delivery report) cho biết MT đã tới máy chưa.

**USSD**

1. Thuê bao bấm `*123#` → MSC → USSD GW (MAP `processUnstructuredSS-Request`).
2. USSD GW → ứng dụng (HTTP/XML); ứng dụng trả menu.
3. Phiên kéo dài vài chục giây, có timeout; mỗi bước là một request/response.

**Nạp tiền / ứng tiền (airtime)**

- **Top-up / recharge**: nạp tiền vào tài khoản trả trước — ứng dụng gọi IN/OCS cộng tiền.
- **Airtime credit / advance (ứng tiền)**: cho thuê bao ứng trước tiền khi hết tiền, trừ lại ở lần nạp sau (kèm phí). Cần dữ liệu lịch sử nạp/tiêu dùng để chấm điểm.

## 6. Một số dịch vụ VAS phổ biến

| Dịch vụ | Mô tả |
|---|---|
| **CRBT / RBT** (nhạc chờ) | Người gọi nghe nhạc thay tiếng tút |
| **Missed call alert (MCA)** | SMS báo cuộc gọi nhỡ khi máy tắt/ngoài vùng |
| **Voice SMS / Voice message** | Gửi tin nhắn thoại |
| **Call me back / Please call me** | Nhắn yêu cầu gọi lại khi hết tiền |
| **Me2U / share balance** | Chuyển tiền tài khoản giữa thuê bao |
| **Content subscription** | Tin tức, game, video, học tiếng Anh… theo gói |
| **A2P SMS / Bulk SMS / Brandname** | Doanh nghiệp gửi SMS tới khách hàng (OTP, thông báo, quảng cáo) |

## 7. Lưu ý khi làm dự án VAS

- Mỗi nhà mạng có **quy định riêng**: cú pháp, nội dung MT bắt buộc (giá, cách hủy), giờ được gửi, double opt-in, đối soát doanh thu.
- **Đối soát (reconciliation)**: so số giao dịch/doanh thu giữa hệ thống Arabica, nhà mạng và CP theo kỳ — luôn giữ CDR/log giao dịch đủ để đối soát.
- **TPS** (transaction per second) giới hạn trên kết nối SMPP/USSD/OCS — thiết kế hàng đợi và rate limit.
- Không ghi số thuê bao thật vào tài liệu, log mẫu hoặc ticket; dùng số giả.
