# BÁO CÁO KỸ THUẬT & VẬN HÀNH HỆ THỐNG THƯƠNG MẠI ĐIỆN TỬ FITGO

> **Môn học:** Thương mại Điện tử (`CO3027`) — ĐH Bách Khoa TP.HCM  
> **Nhóm thực hiện:** Nhóm G4 · **Sản phẩm:** **FitGo** — *"Tập có kỷ luật – Nhận quà mỗi ngày"*  
> **Phạm vi tổng hợp:** Hoàn thiện Hệ thống Chương 4 (`CV08` → `CV11`) · **Phiên bản:** MVP Ready for Live Demo (`05/12/2026`)

---

## 1. Tổng quan Dự án & Mô hình Thương mại Điện tử

FitGo là nền tảng kết nối tập luyện thể hình và thương mại điện tử đa bên (**B2B2C + B2C + Partner E-Voucher**), giải quyết đồng thời hai bài toán thực tế:
1. **Người mới tập (`Beginner`) dễ bỏ cuộc sớm:** Thiếu hướng dẫn kỹ thuật chuẩn, ngại sử dụng máy tập và thiếu động lực duy trì thói quen.
2. **Phòng gym vừa và nhỏ (`SME Gym Partners`) khó giữ chân hội viên:** Tỷ lệ hội viên ngưng gia hạn cao và thiếu công cụ theo dõi độ gắn kết (`Retention`) & đối soát ưu đãi theo thời gian thực.

### Các luồng doanh thu & giá trị cốt lõi
- **Luồng B2B2C (Phòng gym đối tác tài trợ):** Phòng gym (ví dụ `FitGym Q.10`) phát hành mã kích hoạt (VD: `FITGOGYM26`) trên **Web Portal B2B** (`:3000`). Hội viên kích hoạt trên Mobile App (`:3001`) để mở khóa hạng `PREMIUM_B2B2C` (`0đ`), nhận ngay **`+100 FitPoints` chào mừng** và **nhân đôi (`×2`) điểm thưởng buổi tập**.
- **Luồng B2C Trực tiếp:** Người dùng tự đăng ký 3 gói cá nhân (`79.000đ/tháng`, `199.000đ/3 tháng`, `599.000đ/năm`) qua cổng thanh toán giả lập (`MoMo`, `ZaloPay`, `VNPAY`) trên tab `Kích hoạt`.
- **Luồng Reward Hub & E-Voucher Đối tác:** Hội viên tích lũy **`FitPoints`** *(giới hạn trần `500 FitPoints/ngày` để chống lạm phát điểm)* và quy đổi thành E-Voucher QR của **8 đối tác thuộc 3 nhóm ngành hàng**:
  - **F&B:** `Phúc Long`, `Jollibee`, `Lotteria`, `FreshBowl Healthy`
  - **Dinh dưỡng & Siêu thị:** `WheyStore VN`, `Co.opmart`, `WinMart`
  - **Đồ tập thể thao:** `Coolmate Active`

---

## 2. Hệ thống Thiết kế Giao diện (Design System) & Trải nghiệm Người dùng

Hệ thống giao diện trên cả Mobile App (`mobile-app/`) và Web Portal B2B (`web-portal/`) được đồng bộ theo bản mẫu Figma HTML của nhóm:
- **Bảng màu & Typography (`mobile-app/lib/theme/fitgo_theme.dart`):**
  - Màu nền tối (`Navy Fit` `#0F172A`, `Navy Surface` `#1E293B`), màu trạng thái đúng (`Emerald Fit` `#10B981`), màu hành động/cảnh báo (`Orange Fit` `#F97316`), nền sáng sạch (`Slate Bg` `#F8FAFC`).
  - Font tiêu đề `Montserrat` kết hợp font thân `Inter` và `FontFeature.tabularFigures()` cho toàn bộ con số điểm `FitPoints`, FPS, thời gian, giá gói và bảng đối soát.
- **Mobile App (`http://localhost:3001`) — 5 Tabs trong Khung Mobile Frame + Desktop Demo Bar:**
  1. **Tab 1 — `Kích hoạt` (`activation_screen.dart`):** Đăng nhập/Đăng ký (`auth_modal.dart`), Hero trạng thái gói, nhập/quét mã B2B2C, chọn gói B2C (`79k/199k/599k`) và thẻ Miễn trừ Y khoa.
  2. **Tab 2 — `Lộ trình` (`workout_plan_screen.dart`):** Chào theo tên hội viên, huy hiệu `Lịch mẫu tân thủ` ↔ `Lịch cá nhân hóa`, streak 7 ngày (`T2 ✓` – `CN ✓`), nút **`Hồ sơ nhanh`** lưu cấu hình ACSM (`PATCH /auth/profile`), thẻ CTA **`AI COACH`** và 4 bài tập kèm nút play.
  3. **Tab 3 — `AI Pose` (`ai_pose_screen.dart`):** Nút điều hướng giữa nâng nổi (floating center button), badge 3 chế độ minh bạch (`Camera AI`, `Video Mẫu AI`, `Mô phỏng`), lời nhắc Brand Voice đặt **phía trên** khung thông số góc khớp, thanh tiến độ `Daily Cap 500 FitPoints` và hộp thoại tổng kết buổi tập.
  4. **Tab 4 — `Dinh dưỡng` (`nutrition_social_screen.dart`):** Gợi ý Macro & thực đơn món Việt cân bằng dinh dưỡng + Bảng xếp hạng kỷ luật (`BXH Kỷ Luật`) nối API theo phòng gym.
  5. **Tab 5 — `Đổi quà` (`reward_hub_screen.dart`):** Thẻ ví FitPoints Navy, bộ lọc 3 nhóm ngành hàng, hộp thoại **xem trước số dư (`Balance Before → Balance After`)**, mã QR đối soát và **`Túi quà`** + **`Lịch sử điểm`**.
- **Web Portal B2B (`http://localhost:3000`):**
  - Màn hình đăng nhập đối tác (`PartnerLoginView.tsx`) kiểm tra vai trò (`GYM_PARTNER`/`ADMIN`).
  - 4 thẻ KPI thời gian thực (`KpiGrid.tsx`), bảng **Cấp mã Kích hoạt B2B2C** (`B2bCodePanel.tsx`: tạo mã + sao chép 1 chạm + tách `Sẵn sàng` / `Đã kích hoạt`), bảng **Đối soát E-Voucher Thời gian thực** (`VoucherReconciliationTable.tsx` có badge `Live Sync`) và nút **`Reset Demo`**.

---

## 3. Kiến trúc Hệ thống 5 Lớp & Tech Stack (`CV08`)

Chi tiết kiến trúc được lưu tại [`docs_tech/SYSTEM_ARCHITECTURE.md`](docs_tech/SYSTEM_ARCHITECTURE.md) và sơ đồ [`docs_tech/diagrams/system-architecture.svg`](docs_tech/diagrams/system-architecture.svg):

| Lớp | Công nghệ | Cổng / Phạm vi | Trách nhiệm chính |
| :--- | :--- | :--- | :--- |
| **1. Presentation** | Flutter (Dart) + Next.js (App Router, Tailwind CSS) | `:3001` / `:3000` | Giao diện 5 Tabs hội viên & B2B Portal đối tác |
| **2. On-Device Edge AI** | `@mediapipe/tasks-vision@1.3.0` (`33` landmarks) + Pure Dart Engine | On-Device (Chrome WebGL / CPU) | Suy luận khung xương, đếm rep & bắt lỗi 100% cục bộ |
| **3. Edge / Delivery** | HTTP / CORS Policy / Reverse Proxy | CDN / API Gateway | Phân phối static asset (offline-first `/mediapipe/*`) & định tuyến API |
| **4. Application** | Node.js + NestJS (TypeScript) + Prisma ORM + Swagger | `:4000` (`/api/v1`, `/api/docs`) | Nghiệp vụ Auth JWT/RBAC, B2B2C, B2C, Workout Scoring, Ledger, Reward Hub |
| **5. Data & Cache** | PostgreSQL 16 (`fitgo-postgres`) + Redis 7 (`fitgo-redis`) | `:5432` / `:6379` (Docker) | Dữ liệu quan hệ 3NF, row-lock giao dịch & cache streak/leaderboard/rate-limit *(có graceful fallback khi Redis tắt)* |

---

## 4. Cơ sở Dữ liệu 3NF & Hệ thống RESTful API (`CV09`)

CSDL được thiết kế chuẩn hóa **3NF gồm 11 bảng** trong `backend/prisma/schema.prisma` (chi tiết tại [`docs_tech/ERD.md`](docs_tech/ERD.md) và [`docs_tech/diagrams/erd.svg`](docs_tech/diagrams/erd.svg)):
1. **Định danh & Thương mại:** `users`, `gym_partners`, `membership_codes`, `subscription_orders`.
2. **Tập luyện & Telemetry:** `exercises` (`SQUAT`, `PUSHUP`, `PLANK`, `LUNGE`), `workout_sessions`, `ai_logs` *(tuyệt đối không có cột ảnh/video)*.
3. **Ví điểm bất biến:** `wallets` (`CHECK balance_fit_points >= 0`), `wallet_transactions` (append-only: `WORKOUT_REWARD`, `STREAK_BONUS`, `VOUCHER_REDEEM`, `ADMIN_ADJUST`).
4. **Reward Hub:** `vouchers` (`F_AND_B`, `NUTRITION_MART`, `APPAREL`, `CHECK stock >= 0`), `voucher_redemptions`.

### 7 Nhóm API `/api/v1` Chính (`backend/src/modules/`)
- **`health` & `demo`:** `GET /health`, `POST /demo/reset` (khôi phục DB seed `1.250 FitPoints`, `FITGOGYM26 = AVAILABLE`).
- **`auth`:** `POST /auth/register`, `POST /auth/login`, `GET /auth/me`, `PATCH /auth/profile`.
- **`b2b2c` & `subscriptions`:** `POST /b2b2c/activate`, `GET /subscriptions/plans`, `POST /subscriptions/checkout-mock`.
- **`workouts`:** `GET /workouts/exercises`, `GET /workouts/today-plan`, `POST /workouts/sessions`, `GET /workouts/leaderboard`.
- **`wallet`:** `GET /wallet`, `GET /wallet/transactions`.
- **`vouchers`:** `GET /vouchers`, `POST /vouchers/:id/preview`, `POST /vouchers/:id/redeem`, `GET /vouchers/my`.
- **`portal` (RBAC `GYM_PARTNER` / `ADMIN`):** `GET /portal/dashboard`, `GET /portal/codes`, `POST /portal/codes`, `GET /portal/redemptions`.

---

## 5. Công nghệ AI Pose Estimation Thời gian thực On-Device (`CV10`)

Đặc tả đầy đủ nằm tại [`docs_tech/CV10_AI_POSE_SPEC.md`](docs_tech/CV10_AI_POSE_SPEC.md):
- **Kiến trúc 2 tầng tách biệt:**
  - *Tầng trình duyệt (`mobile-app/web/mediapipe/`):* Bundled sẵn `@mediapipe/tasks-vision@1.3.0` (`vision_bundle.mjs`, `wasm/*`, `pose_landmarker_lite.task` ~5,78 MB). Nạp **100% cục bộ** (không phụ thuộc Wi-Fi/CDN khi demo), ưu tiên GPU WebGL và fallback sang CPU.
  - *Tầng sinh cơ học thuần Dart (`mobile-app/lib/ai/`):* `pose_landmark.dart`, `angle_math.dart`, `exercise_analyzers.dart`, `workout_session_tracker.dart`.
- **Thuật toán chống nhiễu:** Chọn bên camera rõ nhất (`visibility >= 0.50`), làm mượt EMA ($\alpha \in [0.38, 0.45]$), State Machine có hysteresis ($>155^\circ$ vs $<145^\circ$), và `minRepIntervalMs = 600 ms`. Hỗ trợ đủ 4 bài tập: `SQUAT`, `PUSHUP`, `PLANK` (tính theo giây giữ chuẩn), `LUNGE`.
- **Số liệu đo thực nghiệm trên Chrome thật (CDP):**
  - Delegate: **`GPU`** · Tốc độ: **`60 FPS`** · Độ trễ suy luận trung bình: **`9 ms`** (vượt chuẩn `< 50 ms`).
  - Nạp tài nguyên `/mediapipe/*`: **`6/6` HTTP `200 OK`** từ local, `0` CDN fallback.
  - Kiểm thử chống rò rỉ bộ nhớ qua **6 chu kỳ chuyển tab liên tiếp**: khi rời tab `AI Pose`, `activeRafCount = 0`, `activeStreamTrackCount = 0`, JS Heap tự thu hồi qua GC (`26.61 → 41.91 → 30.02 → 35.33 → 32.57 MB`).
  - Gửi telemetry thật lên `:4000`: `201 Created`, chỉ **`253 bytes`** (hoặc `229 bytes` trong E2E-6) JSON thuần, **`0 KB` video**.

---

## 6. Tích hợp End-to-End & Tổng hợp Kết quả Kiểm thử (`CV11`)

### 6.1. Bộ Kiểm thử Tự động (Automated Tests)
- **Backend (`backend/`):** `npm run build` (`0` lỗi) · `npm test` (**1/1 unit test pass** kiểm tra Redis graceful fallback) · `npm run test:e2e` (**14/14 integration/E2E tests pass** trên PostgreSQL thật: Auth/RBAC, B2B2C activate & `409` reuse, B2C mock checkout, Workout telemetry & Daily Cap `500`, `400` plausibility guard, `429` rate-limit, concurrency double-spend `SELECT ... FOR UPDATE`, Gym Partner Portal RBAC `403`, Prisma exception mapping).
- **Web Portal (`web-portal/`):** `npx tsc --noEmit && npm run build` (**0 lỗi TypeScript & Next.js build**).
- **Mobile App (`mobile-app/`):** `flutter analyze` (**No issues found!**) · `flutter test` (**18/18 tests pass**: `ai_pose_engine_test.dart`, `state_store_contract_test.dart`, `widget_test.dart`) · `flutter build web --release` (**build sạch**).

### 6.2. Kiểm chứng Cross-App Thực tế qua Chrome DevTools Protocol (`E2E-1` → `E2E-8`)

| Kịch bản | Hành động kiểm chứng trên Chrome thật | Kết quả ghi nhận | Trạng thái |
| :---: | :--- | :--- | :---: |
| **E2E-1** | Khởi động đồng thời Portal `:3000` & Mobile `:3001`, kết nối API `:4000` | Badge `API :4000 Kết nối`, ví seed `1250 FitPoints` | ✅ PASS |
| **E2E-2** | Đăng nhập Portal với tài khoản `MEMBER` → bị chặn RBAC; sau đó dùng `GYM_PARTNER` | Alert RBAC hiển thị chính xác; đăng nhập `partner@fitgymq10.vn` trả `200 OK` | ✅ PASS |
| **E2E-3** | Portal tạo mã mới (`FG-FITGY-1D46`, `201`) → Mobile nhập sai `INVALID-999` (`404`) → nhập mã đúng (`200`) → dùng lại (`409`) → Portal đồng bộ | Portal tự cập nhật mã sang trạng thái đã kích hoạt bởi `Nguyễn Minh Khôi` | ✅ PASS |
| **E2E-4** | Mobile đăng ký user mới (`201`) & thanh toán B2C MoMo gói `79.000đ/tháng` | `POST /subscriptions/checkout-mock` trả `201 Created`, mã đơn `FG-B2C-E136602D`, hạng `PREMIUM_B2C` | ✅ PASS |
| **E2E-5** | Tab 2 `Hồ sơ nhanh`: lưu thay đổi qua `PATCH /auth/profile` | Trả `200 OK`; badge chuyển `Lịch mẫu tân thủ` → `Lịch cá nhân hóa` | ✅ PASS |
| **E2E-6** | Đăng nhập lại `member@fitgo.vn`, hoàn thành buổi tập AI Pose & kiểm tra Tab 4 `BXH Kỷ Luật` | `POST /workouts/sessions` trả `201 Created`, payload `229 bytes` (`0 KB` video); BXH hiển thị `Nguyễn Minh Khôi` | ✅ PASS |
| **E2E-7** | Tab 5 hiển thị đủ 3 nhóm voucher; `Preview` (`1430 → 1030 FitPoints`) → Hủy → `Redeem` (`201`, mã `FG-PH-4F5E0AF3`) → `Túi quà` → Portal `:3000` | Mã đổi quà xuất hiện trong `Túi quà` và đồng bộ lên bảng đối soát Web Portal | ✅ PASS |
| **E2E-8** | Kiểm tra Runtime/Console errors, Accessibility (`lang`, nhãn form, overflow `1280px` & `390px`) & `Reset Demo` | `0` runtime/console errors, `0` unexpected network errors, `orphanedInputs = 0`, `overflowX = false` (`1280px` & `390px`), reset DB về `1250 FitPoints` (`dailyEarned = 0`) | ✅ PASS |

---

## 7. Tuân thủ Pháp lý, Bảo mật & Đạo đức AI

1. **Bảo vệ Dữ liệu Cá nhân & Sinh trắc học (`Luật BVDLCN 91/2025/QH15` & `NĐ 356/2025/NĐ-CP`):** Video camera được xử lý 100% trong trình duyệt/thiết bị (`Edge AI`); Backend `ai_logs` không chứa cột lưu video/ảnh và chủ động từ chối mọi payload chứa `data:image/` hoặc `data:video/` (`forbidNonWhitelisted: true`).
2. **Miễn trừ Y khoa & An toàn Tập luyện:** Hiển thị công khai tại Tab 1 (`Kích hoạt`) và trong quy trình đăng ký: FitGo là trợ lý kỹ thuật tham khảo khuyến nghị ACSM, không thay thế bác sĩ hay huấn luyện viên chuyên môn.
3. **Chống Gian lận & Lạm phát Điểm thưởng:**
   - Trần tích điểm **`500 FitPoints/ngày`** (`Daily Cap`) tính theo múi giờ `UTC+7`.
   - Kiểm tra tính hợp lý vật lý (chặn gửi rep phi thực tế trong thời gian ngắn) & rate-limit Redis (`30 req/phút` → `429`).
   - Khóa dòng PostgreSQL (`SELECT ... FOR UPDATE` + `CHECK >= 0`) chống đổi quà vượt số dư hay race condition (double-spend).
   - Quy định rõ `FitPoints` **không quy đổi thành tiền mặt**, chỉ đổi E-Voucher đối tác hợp lệ.

---

## 8. Hướng dẫn Chạy Demo & Kịch bản Trình diễn 15 Phút (`05/12/2026`)

Hướng dẫn khởi động chi tiết từng terminal và kịch bản trình diễn 15 phút (cùng phương án dự phòng video 3–4 phút & Offline Fallback) được đóng gói sẵn tại:
- [`docs_tech/HANDOFF_CV11_DEMO_READY.md`](docs_tech/HANDOFF_CV11_DEMO_READY.md)
- [`docs_tech/CV11_DIFFERENTIAL_REVIEW.md`](docs_tech/CV11_DIFFERENTIAL_REVIEW.md)
- [`README.md`](README.md)
