# FitGo (CO3027) — *"Tập có kỷ luật – Nhận quà mỗi ngày"*

> **Đồ án môn Thương mại Điện tử (CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)**  
> Trạng thái hiện tại: **Hoàn thành Toàn bộ Chương 4 (CV08 → CV11 — Sẵn sàng Live Demo 05/12/2026)**: Kết nối End-to-End 3 tầng (`Flutter Mobile Web :3001` ↔ `Next.js Partner Portal :3000` ↔ `NestJS :4000` + PostgreSQL 16 + Redis 7), tích hợp Edge AI MediaPipe 33 Landmarks Offline-Ready & xác thực đầy đủ qua Chrome CDP (`E2E-1` → `E2E-8`).

---

## 1. Cấu trúc Thư mục Dự án (Monorepo Tinh gọn)

```text
FitGo/
├── Docs/                    # [CHỈ ĐỌC] Tài liệu gốc SV1, SV2, SV3, SV4 & TaskDescription
├── docs_tech/               # Tài liệu kỹ thuật Chương 4 (ADR, System Architecture, ERD, Postman, Handoff)
│   ├── TECH_STACK_ADR.md
│   ├── SYSTEM_ARCHITECTURE.md
│   ├── ERD.md
│   ├── FitGo_API.postman_collection.json
│   ├── CV09_DIFFERENTIAL_SECURITY_REVIEW.md
│   ├── HANDOFF_CV08_TO_CV09.md
│   ├── HANDOFF_CV09_TO_CV10_CV11.md
│   ├── CV10_AI_POSE_SPEC.md
│   ├── HANDOFF_CV10_TO_CV11.md
│   ├── CV11_DIFFERENTIAL_REVIEW.md
│   ├── HANDOFF_CV11_DEMO_READY.md
│   └── diagrams/
│       ├── system-architecture.mmd / .svg
│       └── erd.mmd / .svg
├── Baocao.md                # Báo cáo tổng hợp kỹ thuật & vận hành FitGo (CV08 -> CV11)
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
| **Mobile App** | Flutter (Dart) — Android/iOS + Flutter Web | `http://localhost:3001` | 5 Tabs + Medical Disclaimer + Edge AI Telemetry client |
| **Web Portal B2B** | Next.js (App Router, TypeScript) + Tailwind CSS + Lucide | `http://localhost:3000` | KPI + Cấp mã B2B2C (`AVAILABLE`/`ACTIVATED`) + Đối soát E-Voucher |
| **Backend API** | Node.js + NestJS (TypeScript) + Prisma ORM + Swagger | `http://localhost:4000` | API: `/api/v1/*` · Health: `/api/v1/health` · Swagger: `/api/docs` |
| **Database & Cache** | PostgreSQL 16 + Redis 7 | `5432` / `6379` | Chạy qua Docker; Backend có graceful fallback sang In-Memory/DB |
| **Edge AI (CV10)** | MediaPipe Pose Landmarker / ML Kit Pose (33 Keypoints) | On-Device | Video xử lý 100% cục bộ, chỉ gửi JSON telemetry |

---

## 3. Hướng dẫn Cài đặt, Migration, Seed & Kiểm thử Local

### Bước 1: Khởi chạy PostgreSQL 16 & Redis 7
```bash
docker compose up -d
```

### Bước 2: Chạy Migration, Seed & NestJS Backend (`:4000`)
```bash
cd backend
cp .env.example .env   # (Windows PowerShell: Copy-Item .env.example .env nếu chưa có .env)
npm install
npx prisma migrate dev
npx prisma db seed
npm run build
npm run start:prod
```
- Kiểm tra Health: `http://localhost:4000/api/v1/health`
- Xem & thử nghiệm Swagger UI: `http://localhost:4000/api/docs`
- Import Postman Collection: `docs_tech/FitGo_API.postman_collection.json`
- Khôi phục dữ liệu mẫu nhanh: `POST http://localhost:4000/api/v1/demo/reset` (khi `ENABLE_DEMO_RESET=true`)

### Bước 3: Chạy Kiểm thử Tự động (Unit + E2E trên PostgreSQL thật)
```bash
cd backend
npm test          # Kiểm tra Redis Graceful Fallback
npm run test:e2e  # Chạy 14 kịch bản Integration/E2E (RBAC, Daily Cap, Double-Spend Concurrency...)
```

### Bước 4: Chạy Next.js Web Portal B2B (`:3000`) & Flutter Mobile App (`:3001`)
```bash
# Web Portal B2B
cd web-portal
npm install && npm run build && npm run start

# Flutter Mobile App (Web Demo Target)
cd mobile-app
flutter pub get
flutter run -d chrome --web-port=3001
```

---

## 4. Tài khoản & Dữ liệu Demo Chuẩn

- **Hội viên (`MEMBER`):** `member@fitgo.vn` / `FitGo@2026` (`1.250 FitPoints`, hạng `FREE`)
- **Đối tác Gym (`GYM_PARTNER`):** `partner@fitgymq10.vn` / `FitGo@2026` (quản lý `FitGym Q.10`)
- **Mã kích hoạt B2B2C mẫu:** `FITGOGYM26` (`AVAILABLE`, `+100 FitPoints` thưởng chào mừng)

---

## 5. Tiến độ Chương 4 (CV08 → CV11)

| Mã CV | Nội dung | Trạng thái |
| :--- | :--- | :--- |
| **CV08** | Chốt Tech Stack, Sơ đồ Kiến trúc 5 lớp, Docker, Backend/Web/Mobile Skeletons | ✅ **Hoàn thành** |
| **CV09** | Thiết kế ERD Prisma 11 bảng (3NF), Migration, Seed, 7 nhóm NestJS RESTful APIs, Swagger, Postman & 14 E2E Tests | ✅ **Hoàn thành** |
| **CV10** | Tích hợp MediaPipe Pose Landmarker (33 điểm khớp) Offline-Ready trên Flutter Web (`SQUAT`, `PUSHUP`, `PLANK`, `LUNGE`) & đồng bộ telemetry CV09 | ✅ **Hoàn thành** |
| **CV11** | Kết nối End-to-End Mobile App & Web Portal vào NestJS Backend, đồng bộ UI Figma, kiểm chứng `E2E-1` → `E2E-8` & tài liệu Live Demo | ✅ **Hoàn thành** |

---

## 6. Tài liệu Bàn giao & Kịch bản Live Demo 05/12/2026

- Xem hướng dẫn pre-flight, bảng kiểm chứng `E2E-1` → `E2E-8` và kịch bản trình diễn chi tiết 15 phút tại [`docs_tech/HANDOFF_CV11_DEMO_READY.md`](docs_tech/HANDOFF_CV11_DEMO_READY.md).
- Xem đánh giá bảo mật & chất lượng tích hợp tại [`docs_tech/CV11_DIFFERENTIAL_REVIEW.md`](docs_tech/CV11_DIFFERENTIAL_REVIEW.md).
- Xem báo cáo kỹ thuật tổng hợp tại [`Baocao.md`](Baocao.md).
