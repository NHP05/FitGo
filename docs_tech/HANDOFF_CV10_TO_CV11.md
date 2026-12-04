# Handoff Document: FitGo CV10 → CV11

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)  
> **Giai đoạn hoàn thành:** `CV10` (MediaPipe Pose Landmarker 33 điểm khớp Offline-Ready trên Flutter Web, Engine Sinh cơ học Thuần Dart cho 4 bài tập, Chiến lược Demo 3 chế độ & Đồng bộ Telemetry CV09)  
> **Giai đoạn tiếp theo:** `CV11` (Nối End-to-End toàn bộ các màn hình còn lại của `mobile-app/` và `web-portal/` vào NestJS Backend `:4000`)

---

## 1. Những Điểm Đã Nối Thật vào Backend CV09 ở Giai đoạn CV10

Trong `mobile-app/lib/services/api_client.dart` và `mobile-app/lib/services/fitgo_state_store.dart`:
1. **Health Check:** `GET /api/v1/health` — tự động kiểm tra trạng thái Backend, PostgreSQL & Redis khi khởi động và khi bấm `Reset Demo`.
2. **Demo Auth Helper (tạm phục vụ CV10):**
   - `FitGoApiClient.loginDemoMember()` gọi `POST /api/v1/auth/login` với tài khoản demo (`member@fitgo.vn` / `FitGo@2026`), lưu JWT `accessToken` trong memory và tự động thử đăng nhập lại 1 lần nếu gặp `401`.
   - `FitGoStateStore.ensureDemoMemberConnected()` đồng bộ `streakDays`, `fitPoints`, `dailyEarnedPoints`, `dailyCap` (`500`) từ `/auth/login` (và `GET /api/v1/wallet`).
3. **Nộp Telemetry Buổi tập AI Pose:**
   - `POST /api/v1/workouts/sessions` gửi payload chuẩn DTO CV09 (`title`, `durationSec`, `isSamplePlan`, `aiLogs[{exerciseCode, repCount, accuracyScore, postureErrors, avgInferenceMs, clientPlatform}]`).
   - Đồng bộ response `201 Created` (`pointsAwarded`, `capped`, `dailyEarned`, `dailyCap: 500`, `remainingDailyCap`, `streakDays`, `wallet.balanceFitPoints`) vào `FitGoStateStore`.
   - Tự động fallback tính điểm cục bộ nếu Backend ngoại tuyến và hiển thị trạng thái minh bạch trên `Workout Summary Dialog`.
4. **Thống nhất Daily Cap `500 FitPoints/ngày`:** Đã cập nhật đồng bộ từ `300` → `500` tại `seed_data.dart`, `fitgo_state_store.dart`, `reward_hub_screen.dart` và `docs_tech/TECH_STACK_ADR.md`.

---

## 2. Danh sách Chính xác Phần Việc Còn Lại cho CV11

### 2.1. `mobile-app/` (Flutter)
Cần thay phần state cục bộ còn lại bằng lời gọi API thật từ `FitGoApiClient` (kèm UI Auth gọn và fallback offline an toàn):
1. **Đăng nhập / Đăng ký / Hồ sơ (bổ sung cho `FitGoApiClient` & `Auth` flow):**
   - Thay thế dần cơ chế auto-login demo ẩn bằng màn hình/sheet **Đăng nhập & Đăng ký** (`POST /api/v1/auth/login`, `POST /api/v1/auth/register`) kèm nút "Đăng nhập nhanh Hội viên Demo".
   - Đọc profile & ví khi mở app: `GET /api/v1/auth/me` + `GET /api/v1/wallet`.
   - Tab 2 sheet "Hồ sơ nhanh": gọi `PATCH /api/v1/auth/profile` để lưu `fitnessGoal`, `experienceLevel`, `sessionsPerWeek`, `profileCompleted = true`.
2. **Tab 1 (`activation_screen.dart` — Kích hoạt B2B2C & B2C):**
   - Khối B2B2C Gym: gọi `POST /api/v1/b2b2c/activate` với `{ "code": "FITGOGYM26" }` thay vì kiểm tra danh sách cứng `validGymCodes`; xử lý `404` / `409` và cập nhật `+100 FitPoints` + hạng `PREMIUM_B2B2C`.
   - Khối B2C (`79k / 199k / 599k`): lấy danh sách từ `GET /api/v1/subscriptions/plans` và bấm thanh toán qua `POST /api/v1/subscriptions/checkout-mock` (`MOMO | ZALOPAY | VNPAY`).
3. **Tab 2 (`workout_plan_screen.dart` — Lộ trình tập):**
   - Gọi `GET /api/v1/workouts/today-plan` để đồng bộ `isSamplePlan`, `exercises`, `streakDays`, `dailyEarned / dailyCap`.
   - Tab 3 (`ai_pose_screen.dart`) có thể tải danh mục bài tập động từ `GET /api/v1/workouts/exercises` (giữ seed fallback khi offline).
4. **Tab 4 (`nutrition_social_screen.dart` — Dinh dưỡng & BXH):**
   - Nối Bảng xếp hạng phòng gym thật từ `GET /api/v1/workouts/leaderboard`.
5. **Tab 5 (`reward_hub_screen.dart` — Đổi quà & Túi quà QR):**
   - Tải danh mục & lọc 3 nhóm từ `GET /api/v1/vouchers?category=...`.
   - Hộp thoại xác nhận **Số dư trước → Số dư sau**: gọi `POST /api/v1/vouchers/:id/preview`.
   - Xác nhận đổi quà: gọi `POST /api/v1/vouchers/:id/redeem` (cập nhật ví, giảm stock, thêm vào Túi quà).
   - Túi quà QR: tải từ `GET /api/v1/vouchers/my`.
6. **Đồng bộ nút `Reset Demo` trên `_DesktopDemoTopBar` (`main_shell.dart`):**
   - Khi Backend online, gọi `POST /api/v1/demo/reset` rồi refresh lại `loginDemoMember()` / `fetchWalletSummary()` để đồng bộ cả DB và UI về `1.250 FitPoints`.

### 2.2. `web-portal/` (Next.js B2B Partner Portal)
1. Thêm luồng đăng nhập tài khoản đối tác (`partner@fitgymq10.vn` / `FitGo@2026`) qua `POST /api/v1/auth/login` để lấy `partnerAccessToken`.
2. Nối 4 KPI thực từ `GET /api/v1/portal/dashboard`.
3. Panel **Cấp mã Kích hoạt B2B2C**:
   - Tải danh sách mã từ `GET /api/v1/portal/codes` (phân tách `AVAILABLE` vs `ACTIVATED`).
   - Sinh mã mới qua `POST /api/v1/portal/codes` và giữ nút **Sao chép** một chạm.
4. Bảng **Đối soát E-Voucher**: tải từ `GET /api/v1/portal/redemptions` (hỗ trợ lọc `?category=...`).

---

## 3. Lệnh Chạy & Kiểm tra Nhanh Trước Khi Bắt đầu CV11

```bash
# 1. Đảm bảo PostgreSQL 16 & Redis 7 đang chạy
docker compose up -d

# 2. Khôi phục dữ liệu demo chuẩn & chạy Backend test
cd backend
npx prisma db seed
npm test && npm run test:e2e
npm run start:prod

# 3. Kiểm tra Mobile Flutter Web
cd ../mobile-app
flutter analyze && flutter test
flutter run -d chrome --web-port=3001
```
