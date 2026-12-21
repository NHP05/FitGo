# FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"*

> **Nền tảng Thương mại Điện tử & Thể hình Thông minh (CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)**  
> Kiến trúc **3 tầng Production trên Vercel (`sin1` Singapore) + Neon PostgreSQL 16**: kết nối đồng bộ thời gian thực giữa **Mobile App B2C (Flutter Web + On-Device Edge AI MediaPipe 33 landmarks)**, **Web Portal B2B (Next.js 15)** và **Backend API (NestJS 11 + Prisma 6 + Swagger UI)**.

---

## 1. Live Production Demo (Vercel HTTPS)

| Thành phần | URL Production (HTTPS) | Vai trò chính |
| :--- | :--- | :--- |
| **Mobile App (B2C)** | https://fitgo-app.vercel.app | 5 Tabs, AI Pose MediaPipe 33 điểm mốc (12 bài tập · 4 nhóm cơ), Dinh dưỡng Mifflin-St Jeor, Reward Hub & Quản lý tài khoản |
| **Web Portal (B2B)** | https://fitgo-portal.vercel.app | Cổng quản trị Đối tác Phòng Gym (`FitGym Q.10`), KPI giữ chân, cấp mã B2B2C & đối soát E-Voucher thời gian thực (`ISSUED → USED`) |
| **Backend API & Swagger** | https://fitgo-api-ten.vercel.app/api/docs | Tài liệu OpenAPI/Swagger UI đầy đủ 10 nhóm endpoint *(Health Check: https://fitgo-api-ten.vercel.app/api/v1/health)* |

### Tài khoản Trải nghiệm Nhanh
- **Hội viên B2C (Mobile App):** `member@fitgo.vn` / `FitGo@2026` *(1.250 FitPoints, 10/10 lượt AI Free, chuỗi 6 ngày)*
- **Đối tác Phòng Gym B2B (Web Portal):** `partner@fitgymq10.vn` / `FitGo@2026` *(Quản lý FitGym Q.10)*
- **Mã kích hoạt Gym B2B2C mẫu:** `FITGOGYM26` *(hoặc `FITGO-Q10-001`, `FITGO-Q10-002`)*
- **Khôi phục dữ liệu mẫu sạch:** Bấm nút **Reset Demo** trên Web Portal hoặc gọi `POST https://fitgo-api-ten.vercel.app/api/v1/demo/reset`.

---

## 2. Tính năng Nổi bật (FitGo V2 Full Production)

- **Edge AI Pose Estimation 100% On-Device (`0 KB` Video Upload):** Sử dụng MediaPipe Pose Landmarker (33 điểm mốc) chạy trực tiếp trên trình duyệt/thiết bị cho **12 bài tập thuộc 4 nhóm cơ** (`Tập chân`, `Tập ngực`, `Tập vai`, `Tập bụng`), giao diện Split-Screen kéo thả kèm video hướng dẫn `squat.mp4`. Chỉ gửi gói JSON telemetry `< 2 KB` về server, tuân thủ Luật BVDLCN `91/2025/QH15`.
- **Mô hình Thương mại Kết hợp B2B2C · B2C · B2B:**
  - **Free vs. Premium (`79.000đ/tháng`):** Giới hạn `10` lượt AI Free (trừ nguyên tử `FOR UPDATE`), mở khóa không giới hạn AI, `×2 FitPoints` và Dinh dưỡng cá nhân hóa khi nâng cấp (Liên kết ngân hàng chỉ lưu 4 số cuối `••1234`, bật/tắt tự động gia hạn).
  - **B2B2C Phòng Gym:** Cấp & đồng bộ mã tài trợ phòng gym (`FITGOGYM26`) thời gian thực giữa Web Portal và Mobile App.
  - **B2B Reward Hub (`FitPoints`):** 8 ưu đãi E-Voucher thuộc 3 nhóm đối tác (**F&B:** `Phúc Long`, `Jollibee`, `Lotteria`, `FreshBowl Healthy`; **Dinh dưỡng & Siêu thị:** `WheyStore VN`, `Co.opmart`, `WinMart`; **Đồ tập thể thao:** `Coolmate Active`), xác nhận số dư `Trước → Sau`, Túi quà QR `FG-XXXXXX` và đối soát `ISSUED → USED` trên Web Portal.
- **Dinh dưỡng Cá nhân hóa (Premium RBAC):** Tự động tính BMI, BMR/TDEE theo công thức **Mifflin-St Jeor** cho 7 mục tiêu thể hình, ghi nhật ký món Việt theo gram và cảnh báo đỏ đạt chuẩn WCAG khi vượt ngưỡng calo.
- **Quyền riêng tư & Xóa dữ liệu (Right to Erasure):** Modal Consent khi khởi chạy lần đầu và chức năng xóa sạch dữ liệu nhạy cảm ngay trong tài khoản.
- **Chuyển đổi chế độ `High-Fi UI` ↔ `Low-Fi Wireframe`:** Hỗ trợ đối chiếu trực tiếp thiết kế khung xương trên cả Mobile App và Web Portal.

---

## 3. Kiến trúc & Tech Stack

| Lớp / Thành phần | Công nghệ | Local Port | Production Hosting |
| :--- | :--- | :---: | :--- |
| **Mobile App (B2C)** | Flutter (Dart) — Android/iOS + Flutter Web | `:3001` | Vercel Static CDN (`fitgo-app.vercel.app`) |
| **Web Portal (B2B)** | Next.js 15 (App Router, TypeScript) + Tailwind CSS + Lucide | `:3000` | Vercel (`fitgo-portal.vercel.app`, `sin1`) |
| **Backend API** | NestJS 11 (TypeScript) + Prisma ORM 6 + Swagger | `:4000` | Vercel Functions (`fitgo-api-ten.vercel.app`, `sin1`) |
| **Database & Cache** | PostgreSQL 16 (13 bảng chuẩn 3NF) + Redis 7 | `:5432` / `:6379` | Neon PostgreSQL 16 (Singapore) + Redis Graceful Fallback |
| **Edge AI Engine** | MediaPipe Pose Landmarker (33 Landmarks) + Biomechanics FSM | On-Device | Static `.wasm` & `.task` trên Vercel CDN |

---

## 4. Cấu trúc Thư mục (Monorepo)

```text
FitGo/
├── backend/                 # NestJS 11 RESTful API, Prisma Schema & Migrations, Jest Unit/E2E Tests
├── web-portal/              # Next.js 15 B2B Partner Portal (KPI, Cấp mã B2B2C, Đối soát E-Voucher)
├── mobile-app/              # Flutter App (Mobile + Web), 12 AI Pose Analyzers, MediaPipe Web Bridge
├── scripts/                 # Script tự động build/chạy/dừng Demo local (PowerShell & Node static server)
├── docs_tech/               # Tài liệu kỹ thuật: ADR, System Architecture, ERD, Postman, Security Review, Demo Runbook
├── Docs/                    # [CHỈ ĐỌC] Tài liệu nghiệp vụ, khảo sát & bộ nhận diện thương hiệu gốc
├── start-demo.bat           # [1 CHẠM] Full build sạch & khởi chạy toàn bộ Demo local (Windows)
├── start-demo-fast.bat      # [1 CHẠM] Khởi động nhanh bản build sẵn (~10s)
├── stop-demo.bat            # [1 CHẠM] Dừng sạch 3 dịch vụ local & giải phóng cổng 4000/3000/3001
├── docker-compose.yml       # PostgreSQL 16 (:5432) + Redis 7 (:6379) cho môi trường local
└── .env.example             # Mẫu biến môi trường chuẩn
```

---

## 5. Khởi chạy Local 1 Chạm (Windows)

Mở **Docker Desktop**, sau đó bấm đúp 1 trong 3 tệp ở thư mục gốc:

| Tệp | Công dụng |
| :--- | :--- |
| **`start-demo.bat`** | Khởi động Docker (PostgreSQL + Redis), tự tạo `backend/.env`, chạy `prisma migrate` + `seed`, build sạch 3 ứng dụng và mở Chrome (`:3001`, `:3000`, `:4000/api/docs`). |
| **`start-demo-fast.bat`** | Khởi động nhanh trong ~10 giây bằng bản build có sẵn. |
| **`stop-demo.bat`** | Tắt gọn 3 tiến trình (`:4000`, `:3000`, `:3001`) và giải phóng cổng. |

---

## 6. Cài đặt & Kiểm thử Tự động Thủ công

```bash
# 1. Hạ tầng local
docker compose up -d

# 2. Backend API (:4000) + Kiểm thử (19/19 PASS: 1 Unit + 18 E2E)
cd backend
cp .env.example .env
npm install
npx prisma migrate deploy
npx prisma db seed
npm test
npm run test:e2e
npm run build && npm run start:prod

# 3. Web Portal B2B (:3000)
cd ../web-portal
npm install && npx tsc --noEmit && npm run build && npm run start

# 4. Mobile App Flutter Web (:3001) + Kiểm thử (21/21 PASS)
cd ../mobile-app
flutter pub get
flutter analyze && flutter test
flutter run -d chrome --web-port=3001
```

---

## 7. Triển khai & Cập nhật Production trên Vercel

- **Backend (`fitgo-api`) & Web Portal (`fitgo-portal`):** Đã kết nối GitHub `NHP05/FitGo` — chỉ cần `git push origin main` là Vercel tự động build & deploy lên vùng `sin1`.
- **Mobile App (`fitgo-app` — Flutter Web Static):** Build release trên máy kèm biến môi trường Production rồi đẩy lên Vercel:

```powershell
Push-Location mobile-app
flutter build web --release `
  --dart-define=FITGO_API_URL=https://fitgo-api-ten.vercel.app/api/v1 `
  --dart-define=FITGO_PORTAL_URL=https://fitgo-portal.vercel.app
Pop-Location

Push-Location mobile-app\build\web
npx vercel deploy --prod --yes --scope phucnghuy2810-2395s-projects
Pop-Location
```

---

## 8. Tài liệu Kỹ thuật Liên quan

- **Sổ tay vận hành Demo:** [docs_tech/DEMO_RUNBOOK.md](docs_tech/DEMO_RUNBOOK.md)
- **Kiến trúc Hệ thống & Tech Stack ADR:** [docs_tech/SYSTEM_ARCHITECTURE.md](docs_tech/SYSTEM_ARCHITECTURE.md) · [docs_tech/TECH_STACK_ADR.md](docs_tech/TECH_STACK_ADR.md)
- **Thiết kế CSDL (ERD) & Postman Collection:** [docs_tech/ERD.md](docs_tech/ERD.md) · [docs_tech/FitGo_API.postman_collection.json](docs_tech/FitGo_API.postman_collection.json)
- **Tổng kết phát hành V2 & Báo cáo kỹ thuật:** [docs_tech/RELEASE_V2_SUMMARY.md](docs_tech/RELEASE_V2_SUMMARY.md) · [Baocao.md](Baocao.md)
