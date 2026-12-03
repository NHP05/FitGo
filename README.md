# FitGo (CO3027) — *"Tập có kỷ luật – Nhận quà mỗi ngày"*

> **Đồ án môn Thương mại Điện tử (CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)**  
> Trạng thái hiện tại: **Hoàn thành Giai đoạn CV08** (Kiến trúc Hệ thống, Tech Stack chuẩn Docs & Khung Dự án Production cho Backend, Web Portal B2B và Mobile App Flutter).

---

## 1. Cấu trúc Thư mục Dự án (Monorepo Tinh gọn)

```text
BTL/
├── Docs/                    # [CHỈ ĐỌC] Tài liệu gốc SV1, SV2, SV3, SV4 & TaskDescription
├── docs_tech/               # Tài liệu kỹ thuật Chương 4 (ADR, System Architecture, SVG, Handoff)
│   ├── TECH_STACK_ADR.md
│   ├── SYSTEM_ARCHITECTURE.md
│   ├── HANDOFF_CV08_TO_CV09.md
│   └── diagrams/
│       ├── system-architecture.mmd
│       └── system-architecture.svg
├── docker-compose.yml       # PostgreSQL 16 (:5432) + Redis 7 (:6379)
├── .env.example             # Mẫu biến môi trường chuẩn
├── backend/                 # NestJS + TypeScript + Prisma + Swagger (:4000)
├── web-portal/              # Next.js App Router + TypeScript + Tailwind B2B Portal (:3000)
└── mobile-app/              # Flutter (Android/iOS + Web Demo Target :3001)
```

---

## 2. Tech Stack Chính thức (100% Đồng bộ Docs)

| Thành phần | Công nghệ | Cổng mặc định | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Mobile App** | Flutter (Dart) — Android/iOS + Flutter Web | `http://localhost:3001` | 5 Tabs SV4 + T1b/T2/T3/T4 + Medical Disclaimer SV1 |
| **Web Portal B2B** | Next.js (App Router, TypeScript) + Tailwind CSS + Lucide | `http://localhost:3000` | KPI + Cấp mã B2B2C (T5) + Đối soát E-Voucher |
| **Backend API** | Node.js + NestJS (TypeScript) + Prisma ORM + Swagger | `http://localhost:4000` | Health: `/api/v1/health` · Swagger: `/api/docs` |
| **Database & Cache** | PostgreSQL 16 + Redis 7 | `5432` / `6379` | Chạy qua Docker; Backend có graceful fallback khi offline |
| **Edge AI (CV10)** | MediaPipe Pose Landmarker / ML Kit (33 Keypoints) | On-Device | Video xử lý 100% cục bộ, chỉ gửi JSON telemetry |

---

## 3. Hướng dẫn Cài đặt & Chạy Local

### Bước 1: Khởi chạy Database & Cache (tùy chọn khi có Docker Desktop)
```bash
docker compose up -d
```
*(Nếu chưa bật Docker Desktop, NestJS Backend vẫn khởi động bình thường và báo `offline (graceful-fallback)` tại `/api/v1/health`.)*

### Bước 2: Chạy NestJS Backend (`:4000`)
```bash
cd backend
npm install
npx prisma generate
npm run build
npm run start:prod
```
- Kiểm tra Health: `http://localhost:4000/api/v1/health`
- Xem Swagger UI: `http://localhost:4000/api/docs`

### Bước 3: Chạy Next.js Web Portal B2B (`:3000`)
```bash
cd web-portal
npm install
npm run build
npm run start
```
- Truy cập: `http://localhost:3000`

### Bước 4: Chạy Flutter Mobile App (`:3001` — Web Demo Target)
```bash
cd mobile-app
flutter pub get
flutter build web --release
# Chạy dev trực tiếp trên Chrome:
flutter run -d chrome --web-port=3001
# Hoặc serve bản build tĩnh:
python -m http.server 3001 --directory build/web
```
- Truy cập: `http://localhost:3001`

---

## 4. Kịch bản Demo Chuẩn (05/12/2026)

1. **Web Portal B2B (`:3000`):** Kiểm tra badge `NestJS API: Kết nối`, tạo mã B2B2C mới ở panel `Cấp mã Kích hoạt B2B2C`, bấm nút **Sao chép** một chạm (`T5`) và quan sát trạng thái `Sẵn sàng (Chưa dùng)` vs `Đã kích hoạt`.
2. **Mobile App (`:3001`):**
   - **Tab 1 (`Kích hoạt`):** Xem Miễn trừ Y khoa SV1, tách rõ khối B2B2C Gym (`FITGOGYM26`) và 3 gói B2C (`79k / 199k / 599k`) (`T2`).
   - **Tab 2 (`Lộ trình`):** Nhãn `Lịch mẫu tân thủ`, mở sheet thiết lập hồ sơ kèm nút `Thiết lập sau`, bấm `Xem bài hôm nay` (`T1b`).
   - **Tab 3 (`AI Pose`):** Khung hướng dẫn camera, nhãn `Chế độ Mô phỏng (Chờ gắn MediaPipe CV10)`, bấm `Rep chuẩn (+25đ)` / `Sai góc lưng` / `Thử lại` (`T3`).
   - **Tab 4 (`Dinh dưỡng`):** Macro món Việt & BXH FitGym Q.10.
   - **Tab 5 (`Đổi quà`):** Đủ 3 nhóm đối tác (`F&B`, `Dinh dưỡng & Siêu thị`, `Đồ tập thể thao`), hộp thoại xác nhận **Số dư trước → Số dư sau** và **Túi quà** mở lại từng mã QR (`T4`).

---

## 5. Tiến độ Chương 4 (CV08 → CV11)

| Mã CV | Nội dung | Trạng thái |
| :--- | :--- | :--- |
| **CV08** | Chốt Tech Stack, Sơ đồ Kiến trúc 5 lớp, Docker, Backend/Web/Mobile Skeletons | ✅ **Hoàn thành** |
| **CV09** | Thiết kế ERD Prisma đầy đủ, RESTful APIs (Auth, B2B2C, Workouts, Wallet, Vouchers) | 🔜 Tiếp theo |
| **CV10** | Tích hợp MediaPipe / ML Kit Pose Estimation thực tế (Squat, Push-up, Plank) | ⏳ Chờ CV09 |
| **CV11** | Kết nối End-to-End B2B2C, giả lập thanh toán B2C & đối soát E-Voucher | ⏳ Chờ CV10 |
