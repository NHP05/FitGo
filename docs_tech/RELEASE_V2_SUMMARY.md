# FitGo V2 Full Production — Release & Verification Summary

> **Phiên bản:** `2.0.0` · **Kiến trúc:** Monorepo 3 tầng (`backend/` NestJS + Prisma + PostgreSQL 16 + Redis 7, `mobile-app/` Flutter Web/Mobile + MediaPipe 33 Landmarks, `web-portal/` Next.js App Router + Tailwind CSS)

---

## 1. Các Nâng cấp Chính trong Phiên bản V2 (Đồng bộ 100% `FitGo.html`)

### 1.1. Cơ sở Dữ liệu PostgreSQL 16 (13 Bảng Chuẩn hóa 3NF)
- **Migration mới:** `backend/prisma/migrations/20261219142615_v2_nutrition_quota_12_exercises/migration.sql` (thuần additive, bảo toàn toàn bộ dữ liệu & ràng buộc trước đó).
- **Bảng mới (`2` bảng):**
  - `food_items`: Danh mục 12 thực phẩm Việt (`Cơm trắng 130`, `Ức gà 165`, `Trứng gà 155`, `Phở bò 90`, `Chuối 89`, `Bông cải 34`, `Sữa tươi 61`, `Bánh mì 265` + 4 món phổ biến).
  - `meal_logs`: Nhật ký ăn uống theo ngày `UTC+7` (`logged_date_key`), kèm `CHECK (grams > 0)` và index `(user_id, logged_date_key)`.
- **Cập nhật `users` & `exercises`:**
  - `users`: bổ sung `ai_turns_remaining` (`CHECK >= 0`, mặc định `10`), `age`, `gender`, `bmi`, `target_kcal`, `target_protein_g`, `linked_bank_name`, `linked_bank_last4` (chỉ lưu 4 số cuối, không bao giờ lưu số tài khoản đầy đủ), `auto_renew`, `privacy_consent_accepted` / `privacy_consent_accepted_at`.
  - `exercises`: mở rộng đủ **12 bài tập thuộc 4 nhóm cơ** (`LEG`, `CHEST`, `SHOULDER`, `CORE`), `measurement_type` (`REPS` | `SECONDS`), `video_url` (`assets/videos/squat.mp4`), `is_today_featured` (3 bài nổi bật hôm nay).

### 1.2. Backend NestJS RESTful APIs (Swagger `/api/docs` v2.0.0)
- **Auth & Quyền riêng tư:**
  - `GET /api/v1/auth/me`: trả đầy đủ `effectiveMembershipTier`, `daysRemaining`, `isExpiringSoon` (`<= 3` ngày), `aiTurnsRemaining`, `linkedBankDisplay`, `autoRenew`, `privacyConsentAccepted`, hồ sơ cơ thể và ví.
  - `PATCH /api/v1/auth/profile`: cập nhật hồ sơ cá nhân/cơ thể, validate email duy nhất (`409`), tự tính công thức **Mifflin-St Jeor** (`BMI`, `targetKcal`, `targetProteinG`) cho đủ 7 mục tiêu.
  - `DELETE /api/v1/auth/me/data`: **Right to Erasure** thực thi trong `$transaction` xóa sạch lịch sử tập, dinh dưỡng, giao dịch, voucher, liên kết ngân hàng, đặt ví về `0`, về gói `FREE` (`10` lượt AI) và xóa cache Redis.
- **Gói dịch vụ & Ngân hàng (`SubscriptionsModule`):**
  - `GET /api/v1/subscriptions/comparison`: 7 dòng so sánh Free (`0đ`) vs Premium (`79.000đ/tháng`) & 4 ngân hàng hỗ trợ.
  - `POST /api/v1/subscriptions/bank-subscribe`: xác thực ngân hàng, số TK `>= 6` số, checkbox đồng ý gia hạn, chỉ lưu `last4`, kích hoạt `PREMIUM_B2C` 30 ngày + `autoRenew: true`.
  - `POST /api/v1/subscriptions/cancel-auto-renew`: tắt `autoRenew`, giữ nguyên đặc quyền Premium đến hết hạn.
- **Dinh dưỡng Premium-Gated (`NutritionModule` + `PremiumGuard`):**
  - `GET /api/v1/nutrition/foods`, `GET /api/v1/nutrition/today`, `POST /api/v1/nutrition/meals`, `DELETE /api/v1/nutrition/meals/:id` — chặn `FREE` bằng `403 PREMIUM_REQUIRED`, kiểm tra ownership `403` khi xóa bữa ăn của người khác.
- **Workouts & Hạn mức AI Free (`WorkoutsModule`):**
  - `POST /api/v1/workouts/sessions/start`: khóa dòng `users FOR UPDATE`, trừ nguyên tử `ai_turns_remaining` cho tài khoản `FREE` (`403 AI_QUOTA_EXCEEDED` khi về `0`), không giới hạn cho `PREMIUM`.
  - `POST /api/v1/workouts/sessions`: hỗ trợ đủ 12 `exerciseCode` & liên kết `sessionId`, giữ nguyên `Daily Cap 500`, `x2` Premium và chính sách `0 KB video upload`.
- **Đối soát E-Voucher B2B (`PortalModule`):**
  - `PATCH /api/v1/portal/redemptions/:redemptionCode/use`: chuyển trạng thái `ISSUED → USED`, lưu `usedAt`, chặn xác nhận trùng `409 Conflict`.

### 1.3. Edge AI MediaPipe (12 Bài tập) & Flutter Mobile App 5 Tab V2
- **Tầng Sinh cơ học Dart (`mobile-app/lib/ai/`):** mở rộng đầy đủ 12 analyzer (`Squat`, `Lunge`, `GluteBridge`, `Pushup`, `InclinePushup`, `WidePushup`, `PikePushup`, `ShoulderTap`, `ArmCircles`, `Plank`, `Crunch`, `LegRaise`) với EMA + hysteresis + debounce.
- **AI Pose Split-Screen Kéo Thả (`ai_pose_screen.dart`):** ẩn Bottom Nav khi tập, kéo thanh chia `0%–100%` + 4 preset (`Video 100% | 70:30 | 50:50 | Camera 0%`), phát video thật `assets/videos/squat.mp4` qua HTTP Range (`206 Partial Content`) và hiển thị hoạt ảnh vector skeleton hướng dẫn mượt mà cho các bài chưa có `.mp4`.
- **5 Tab chuẩn sản phẩm:** `Home` | `AI Pose` | `Dinh dưỡng` | `Đổi quà` | `Tài khoản` + màn hình `Chọn gói của bạn` (so sánh 2 cột + liên kết ngân hàng + khối mã B2B2C `FITGOGYM26`) + Modal Quyền riêng tư & Miễn trừ Y khoa lần đầu. Loại bỏ nút giả lập khỏi giao diện người dùng cuối (QA reset chỉ bật khi `?qa=1`).

### 1.4. Next.js Web Portal B2B & Launcher Scripts
- Bổ sung nút **`Xác nhận đã dùng`** trong `VoucherReconciliationTable.tsx` gọi `PATCH /api/v1/portal/redemptions/:code/use`.
- Nâng cấp `scripts/serve-mobile-web.mjs` hỗ trợ HTTP `Range` (`206 Partial Content` + `Accept-Ranges: bytes`) cho phát/lặp video `.mp4` mượt trên Chrome.

---

## 2. Kết quả Kiểm thử Tự động & Kiểm chứng Thực tế

| Hạng mục | Lệnh kiểm tra | Kết quả |
| :--- | :--- | :--- |
| **Backend Build & Unit** | `npm run build && npm test` | **PASS** (0 errors, 1/1 unit test) |
| **Backend E2E (PostgreSQL 16 + Redis 7)** | `npm run test:e2e` | **PASS — 18/18 tests** |
| **Flutter Static Analysis** | `flutter analyze` | **PASS — 0 issues** |
| **Flutter Unit & Widget Tests** | `flutter test` | **PASS — 21/21 tests** (12 AI exercises + Mifflin-St Jeor + Contracts + High-Fi/Low-Fi Widget) |
| **Flutter Web Release Build** | `flutter build web --release` | **PASS** (kèm `assets/videos/squat.mp4` + MediaPipe offline) |
| **Next.js Typecheck & Build** | `npx tsc --noEmit && npm run build` | **PASS** (0 errors) |
| **Internal Code Leak Scan & `Docs/` Integrity** | Quét mã nội bộ trên `backend/src`, `web-portal/src`, `mobile-app/lib`, `mobile-app/web` | **PASS — 0 vi phạm**, `Docs/` nguyên vẹn 100% |
