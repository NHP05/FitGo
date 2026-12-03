# FitGo — Kiến trúc Hệ thống 5 Lớp (CV08)

> Tài liệu phục vụ **Slide Trang 8** và **Mục 4.1.2 Báo cáo Chương 4 (CO3027)**.  
> Sơ đồ nguồn: [`diagrams/system-architecture.mmd`](./diagrams/system-architecture.mmd) · Bản đồ họa chuẩn nộp Slide: [`diagrams/system-architecture.svg`](./diagrams/system-architecture.svg)

---

## 1. Tổng quan Kiến trúc 5 Lớp (5-Layer Hybrid Edge-Cloud Architecture)

FitGo áp dụng kiến trúc lai **Edge AI + Cloud RESTful Backend** nhằm cân bằng 3 mục tiêu cốt lõi: **(1) phản hồi tư thế tức thì `< 50 ms`**, **(2) bảo vệ quyền riêng tư hình ảnh sinh trắc học theo Luật `91/2025/QH15` & `NĐ 356/2025/NĐ-CP`**, và **(3) tối ưu chi phí hạ tầng cho mô hình B2B2C tại phòng gym vừa và nhỏ**.

```text
[1. Presentation Layer]         Flutter Mobile App (iOS/Android/Web :3001)  |  Next.js B2B Portal (:3000)
          │                                                                            │
[2. On-Device Edge AI Layer]    Camera Feed ─▶ MediaPipe / ML Kit (33 Keypoints) ─▶ Angle & Rep Engine
                                (Video xử lý 100% cục bộ — KHÔNG tải lên Server; chỉ xuất JSON telemetry)
          │                                                                            │
[3. Edge / Delivery Layer]      Vercel / Cloudflare CDN (Static/SSR) + API Gateway / HTTPS TLS 1.3
          │                                                                            │
[4. Application Layer]          NestJS RESTful API + Swagger (:4000/api/v1 & /api/docs)
                                Auth | B2B2C Code | Workout/AI Telemetry | Rule-based Plan | FitPoints Ledger | Reward Hub
          │
[5. Data & 3rd-Party Layer]     PostgreSQL 16 (Core DB) | Redis 7 (Streak/Leaderboard/Rate-Limit)
                                Object Storage + CDN (Video mẫu) | IAP/MoMo | Partner E-Voucher API
```

---

## 2. Chi tiết từng Lớp & Luồng Dữ liệu

### Lớp 1 — Presentation Layer (Giao diện Đa nền tảng)
- **Mobile App (`BTL/mobile-app/`, Flutter/Dart):** Phục vụ hội viên gym và người dùng cá nhân với 5 màn hình chính khớp Design System SV4 (`Kích hoạt`, `Lộ trình`, `AI Pose`, `Dinh dưỡng`, `Đổi quà`). Hỗ trợ biên dịch Android/iOS và **Flutter Web** (`localhost:3001`) để demo trực tiếp trên Chrome.
- **Web Portal B2B (`BTL/web-portal/`, Next.js TypeScript + Tailwind):** Phục vụ quản lý/lễ tân phòng gym đối tác cấp mã kích hoạt `B2B2C` (`T5`), theo dõi 4 KPI giữ chân hội viên và đối soát e-voucher theo thời gian thực (`localhost:3000`).

### Lớp 2 — On-Device Edge AI Layer (Xử lý tại Biên)
- Chạy **MediaPipe Pose Landmarker / Google ML Kit Pose Detection (33 landmarks)** trực tiếp trên thiết bị người dùng.
- Pipeline cục bộ: `Camera Feed → Pose Landmarks (33 điểm khớp) → Tính góc khớp (Gối, Hông, Lưng, Khuỷu tay) → Bộ đếm Rep & Phản hồi giọng điệu thân thiện`.
- **Biên giới riêng tư (Privacy Boundary):** Khung hình camera tuyệt đối **không** gửi lên server. Khi hoàn tất bài tập hoặc hiệp tập, ứng dụng chỉ gửi gói tin telemetry JSON gọn nhẹ:
  ```json
  {
    "exercise": "BODYWEIGHT_SQUAT",
    "reps": 12,
    "accuracy": 96.0,
    "posture_errors": ["HIP_TOO_HIGH_REP_4"],
    "duration_sec": 48
  }
  ```

### Lớp 3 — Edge / Delivery Layer
- **Vercel / Cloudflare CDN:** Phân phối Web Portal Next.js, bản build tĩnh Flutter Web và cache tài sản tĩnh ở biên với HTTPS TLS 1.3.
- **API Gateway / Reverse Proxy:** Định tuyến `/api/v1/*` về cụm NestJS, kiểm soát CORS chặt chẽ cho domain Portal & Mobile Web.

### Lớp 4 — Application Layer (`BTL/backend/`, NestJS + Swagger)
- **Auth & Profile Module:** Đăng ký/đăng nhập JWT, hồ sơ thể chất cơ bản (ACSM rule-based onboarding).
- **B2B2C Code Module:** Phát hành mã từ Web Portal, xác thực mã tại quầy (`FITGOGYM26`) để nâng hạng `FitGo Premium B2B2C`, đồng bộ trạng thái `Sẵn sàng (Chưa dùng)` ↔ `Đã kích hoạt`.
- **Workout & AI Telemetry Module:** Lưu lịch sử buổi tập, nhận JSON telemetry từ Edge AI và tính điểm thưởng hợp lệ.
- **Rule-based Plan & Nutrition Module:** Lộ trình mẫu tân thủ theo khuyến nghị công khai ACSM và gợi ý Macro món Việt.
- **FitPoints Ledger & Anti-Fraud Module:** Sổ cái điểm `FitPoints` *(quy đổi "Xu thể lực" trong Chương 1)* áp dụng trần **Daily Cap**, chống spam request và khẳng định **không quy đổi tiền mặt**.
- **Reward Hub & Redemption Module:** Quản lý kho ưu đãi 3 nhóm đối tác (`F&B`, `Dinh dưỡng & Siêu thị`, `Đồ tập thể thao`), xác nhận số dư trước/sau và cấp mã QR đa voucher trong Túi quà.

### Lớp 5 — Data & 3rd-Party Layer
- **PostgreSQL 16 (qua Prisma ORM):** Lưu dữ liệu quan hệ cốt lõi (`User`, `Gym_Partner`, `Membership_Code`, `Workout_Session`, `AI_Log`, `Wallet`, `Voucher`, `Redemption`).
- **Redis 7:** Cache chuỗi `Daily Streak`, Bảng xếp hạng theo phòng gym (`Leaderboard`), và `Rate Limiter` chống gian lận telemetry. *(Thiết kế graceful fallback để hệ thống vẫn chạy kiểm thử healthcheck khi Redis local tạm tắt).*
- **Object Storage + CDN:** Lưu video mẫu động tác chuẩn hướng dẫn người mới tập (34/60 người khảo sát gặp khó dùng máy).
- **3rd-Party Gateways & APIs:** Cổng thanh toán (`Google Play IAP`, `Apple IAP`, `MoMo/ZaloPay/VNPAY`) cho gói B2C (`79k / 199k / 599k`) và kết nối đối soát mã e-voucher với đối tác bán lẻ (`Phúc Long`, `Jollibee`, `Lotteria`, `FreshBowl Healthy`, `WheyStore VN`, `Co.opmart`, `WinMart`, `Coolmate Active`).
