# FitGo (CO3027) — Technology Stack & Architecture Decision Records (CV08)

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (Môn Thương mại Điện tử CO3027, Nhóm G4, ĐH Bách Khoa TP.HCM)  
> **Phạm vi tài liệu:** Chốt bộ công nghệ (Tech Stack) đồng bộ 100% với `BTL/Docs/` (SV1, SV2, SV3, SV4) và đặt mục tiêu Yêu cầu Phi chức năng (NFR) phục vụ Chương 4 (`CV08 → CV11`, `CV25–CV28`).

---

## 1. Bảng chốt Technology Stack (Đồng bộ liên chương)

| Tầng (Layer) | Công nghệ lựa chọn | Lý do lựa chọn & Căn cứ từ Docs | Phục vụ Milestone |
| :--- | :--- | :--- | :--- |
| **Mobile App (Hội viên)** | **Flutter (Dart)** — Build target: Android, iOS & **Flutter Web (`chrome`)** | Một codebase duy nhất chạy mượt trên Android/iOS và biên dịch ra Flutter Web để trình diễn Live Demo trực tiếp trên trình duyệt (05/12/2026) không phụ thuộc máy ảo hay dây cáp. | `CV08`, `CV10`, `CV11` |
| **Web Portal B2B & Landing** | **Next.js (App Router, TypeScript)** + **Tailwind CSS** + **lucide-react** | SSR/Static tối ưu SEO & tốc độ tải trên Vercel/CDN; TypeScript an toàn kiểu; triển khai nhanh Design System SV4 (`#10B981`, `#0F172A`, `#F97316`, `#F8FAFC`) và cải tiến `T5`. | `CV08`, `CV09`, `CV11` |
| **Backend API** | **Node.js** + **NestJS (TypeScript)** + **Prisma ORM** + **@nestjs/swagger** | Kiến trúc modular rõ ràng (Auth, B2B2C, Workouts, Wallet, Vouchers), tự sinh tài liệu OpenAPI/Swagger UI tại `/api/docs` phục vụ kiểm thử & báo cáo `CV27`. | `CV08`, `CV09`, `CV11` |
| **Database & Cache** | **PostgreSQL 16** + **Redis 7** (qua `docker-compose.yml`) | PostgreSQL bảo toàn tính toàn vẹn giao dịch ví `FitPoints`, mã B2B2C và đối soát e-voucher; Redis lưu cache Daily Streak, Bảng xếp hạng phòng gym (Leaderboard) và rate-limit chống gian lận. | `CV08`, `CV09` |
| **Client-side Edge AI** | **MediaPipe Pose Landmarker / Google ML Kit Pose Detection (33 Landmarks)** | Giấy phép **Apache-2.0** (thương mại miễn phí theo SV1), suy luận **100% on-device**. Video camera **không bao giờ rời thiết bị**; chỉ gửi telemetry `{exercise, reps, accuracy, posture_errors, duration_sec}` về NestJS. | Interface `CV08`, Tích hợp `CV10` |
| **Cloud, Storage & CDN** | **Vercel / Cloudflare CDN** (Web & Flutter Web), **Render / Cloud Run** (NestJS), **Managed PostgreSQL & Redis**, **Object Storage + CDN** (Video mẫu) | Tối ưu chi phí giai đoạn MVP (1–2 phòng gym, 500–1.000 hội viên), tận dụng CDN cho static assets & video hướng dẫn tập chuẩn ACSM. | `CV08`, `CV25` |

---

## 2. Architecture Decision Records (ADRs)

### ADR-001: Client-side Edge AI thay vì Server-side Video Inference
- **Bối cảnh:** Phân tích tư thế trực tiếp qua camera cần phản hồi tức thì để người tập điều chỉnh góc lưng/gối ngay trong hiệp tập; đồng thời Luật Bảo vệ dữ liệu cá nhân `91/2025/QH15` và `NĐ 356/2025/NĐ-CP` (SV1) xếp hình ảnh/video sinh trắc học là dữ liệu nhạy cảm.
- **Quyết định:** Chạy MediaPipe / ML Kit Pose (33 điểm mốc cơ thể) **100% trên thiết bị người dùng (Edge AI)**. Server chỉ nhận JSON telemetry nhẹ.
- **Hệ quả:**
  - Độ trễ suy luận mục tiêu `< 50 ms`/frame, không phụ thuộc băng thông upload video tại phòng gym.
  - Chi phí GPU server = `0đ` ở giai đoạn MVP; giảm tối đa rủi ro pháp lý về lưu trữ video sinh trắc học.
  - Cần gửi kèm cờ minh bạch trên UI (`Chế độ Mô phỏng` ở CV08 vs `Camera AI Thực` ở CV10).

### ADR-002: Monorepo Tinh gọn cho 1 Lập trình viên (CV08 → CV11)
- **Bối cảnh:** Thời gian đến Live Demo (05/12/2026) ngắn, toàn bộ Chương 4 do 1 lập trình viên triển khai liên tục.
- **Quyết định:** Tổ chức 3 ứng dụng độc lập trong cùng repo `BTL/` (`backend/`, `web-portal/`, `mobile-app/`) kèm 1 `docker-compose.yml` ở gốc, không thêm Turborepo/Nx hay microservice phức tạp.
- **Hệ quả:** Cài đặt và chạy từng dịch vụ đơn giản (`4000`, `3000`, `3001`), dễ kiểm soát lỗi build và bàn giao giữa `CV08 → CV09 → CV10 → CV11`.

### ADR-003: Thống nhất Đơn vị Điểm thưởng `FitPoints` & Chính sách Chống gian lận
- **Bối cảnh:** Chương 1 gọi là "Xu thể lực", giao diện SV4/SV3 gọi là `FitPoints`.
- **Quyết định:** Thống nhất hiển thị **`FitPoints`** trên toàn bộ UI, mã nguồn và API contract (mở ngoặc chú thích quy đổi "Xu thể lực" trong tài liệu kiến trúc).
- **Hệ quả:** Áp dụng **Daily Cap** (trần điểm/ngày) và quy tắc **FitPoints không quy đổi tiền mặt** ngay từ thiết kế domain model để tuân thủ SV1.

### ADR-004: Khởi động An toàn (Graceful Degradation) khi Thiếu Redis/DB Local
- **Bối cảnh:** Khi chạy demo nhanh trên máy trường hoặc môi trường chưa bật Docker daemon, Backend không được crash chỉ vì thiếu kết nối Redis/PostgreSQL tức thời.
- **Quyết định:** Endpoint `GET /api/v1/health` thực hiện probe không chặn với timeout ngắn (`500 ms`) và trả rõ trạng thái `connected` hoặc `offline (graceful-fallback)` để Portal & Mobile hiển thị trạng thái kết nối minh bạch.

---

## 3. Yêu cầu Phi chức năng mục tiêu (Phục vụ CV25)

| Nhóm NFR | Chỉ tiêu mục tiêu | Cách đo / Cơ chế đảm bảo |
| :--- | :--- | :--- |
| **Hiệu năng Edge AI** | Độ trễ suy luận khung xương `< 50 ms` (~20–60 FPS tùy thiết bị) | MediaPipe Pose Landmarker Lite/Full chạy cục bộ trên NPU/GPU/WebGL client. |
| **Hiệu năng API & Cache** | Phản hồi API `< 200 ms` (p95); truy vấn Leaderboard/Streak `< 20 ms` | Redis 7 cache bảng xếp hạng theo `gym_id` & chuỗi Streak ngày; index khóa ngoại PostgreSQL. |
| **Bảo mật & Pháp lý** | Video camera `0 KB` rời thiết bị; HTTPS TLS 1.3; tuân thủ Luật BVDLCN `91/2025/QH15` & `NĐ 356/2025/NĐ-CP`, Luật TMĐT `122/2025/QH15` | Kiến trúc Edge AI tách biệt hoàn toàn media stream khỏi API; hiển thị Medical Disclaimer + On-device AI Notice trong luồng onboarding. |
| **Chống gian lận (Anti-Fraud)** | Trần `Daily Cap` (mặc định `300 FitPoints/ngày`), rate-limit API telemetry, kiểm tra độ chính xác tối thiểu trước khi cộng điểm | Redis rate-limiter + ledger kiểm tra tổng điểm ngày trong PostgreSQL trước khi ghi nhận. |
| **Khả năng tiếp cận (WCAG 2.0)** | Tỷ lệ tương phản văn bản chính `>= 4.5:1` (`#1E293B` trên `#F8FAFC` đạt `13.5:1`) | Tuân thủ Design Tokens SV4 + semantic labels/ARIA + `tabular-nums` cho số liệu KPI và Reps. |
| **Sẵn sàng Demo** | Cả 3 thành phần chạy mượt trên trình duyệt Chrome (`localhost:3000`, `3001`, `4000`) | Flutter Web centered frame (`max-width: 412px`), Swagger UI tại `/api/docs`, graceful healthcheck. |
