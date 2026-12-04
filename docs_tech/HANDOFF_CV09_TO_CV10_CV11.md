# Handoff Document: FitGo CV09 → CV10 & CV11

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)  
> **Giai đoạn hoàn thành:** `CV09` (Thiết kế ERD 3NF, Prisma Migration & Seed, NestJS RESTful APIs, Swagger, Bảo mật giao dịch, Bộ Test E2E)  
> **Giai đoạn tiếp theo:** `CV10` (Tích hợp MediaPipe/ML Kit Pose on-device) và `CV11` (Nối End-to-End Mobile Flutter & Web Portal Next.js)

---

## 1. Tổng kết Database ERD, Migration & Seed (PostgreSQL 16 + Prisma)

- **Schema & Migration:** `backend/prisma/schema.prisma` và migration đầu tiên `backend/prisma/migrations/20261204060140_init_fitgo_schema/migration.sql`.
- **11 Bảng chuẩn hóa 3NF:**
  1. `users` (hội viên, đối tác gym, hạng `FREE | PREMIUM_B2B2C | PREMIUM_B2C`, `streak_days`, `medical_disclaimer_accepted_at`)
  2. `gym_partners` (`FitGym Q.10`, `IronCore Studio Q.3`)
  3. `membership_codes` (`AVAILABLE | ACTIVATED | EXPIRED | REVOKED`)
  4. `exercises` (`SQUAT`, `PUSHUP`, `PLANK`, `LUNGE`)
  5. `workout_sessions` (phiên tập, cờ `is_sample_plan`, `fit_points_earned`)
  6. `ai_logs` (**chỉ lưu telemetry**, không có cột video/ảnh; tuân thủ Luật `91/2025/QH15`)
  7. `wallets` (quan hệ `1-1`, `balance_fit_points >= 0` bằng `CHECK` constraint)
  8. `wallet_transactions` (sổ cái bất biến `WORKOUT_REWARD | STREAK_BONUS | VOUCHER_REDEEM | ADMIN_ADJUST`)
  9. `vouchers` (8 ưu đãi thuộc 3 nhóm `F_AND_B`, `NUTRITION_MART`, `APPAREL`, `stock >= 0`)
  10. `voucher_redemptions` (lưu `redemption_code`, `qr_payload`, `balance_before`, `balance_after`, `gym_partner_id` đối soát B2B)
  11. `subscription_orders` (đơn gói cá nhân B2C `79k / 199k / 599k` qua `MOMO | ZALOPAY | VNPAY`)
- **Tài liệu phục vụ `CV27` (Mục 4.2.1 & 4.2.2):**
  - [`ERD.md`](./ERD.md) (3NF, Data Dictionary đầy đủ, bảng API Spec)
  - [`diagrams/erd.mmd`](./diagrams/erd.mmd) & [`diagrams/erd.svg`](./diagrams/erd.svg)
  - [`FitGo_API.postman_collection.json`](./FitGo_API.postman_collection.json)
  - [`CV09_DIFFERENTIAL_SECURITY_REVIEW.md`](./CV09_DIFFERENTIAL_SECURITY_REVIEW.md)

---

## 2. Tài khoản Demo, Dữ liệu Mẫu & Lệnh Reset Nhanh

| Vai trò | Email | Mật khẩu | Thông tin khởi tạo sạch |
| :--- | :--- | :--- | :--- |
| **Hội viên chính (`MEMBER`)** | `member@fitgo.vn` | `FitGo@2026` | Hạng `FREE`, số dư **`1.250 FitPoints`**, `streakDays = 6`, 2 buổi tập lịch sử (ngày hôm qua/kia nên `dailyEarned` hôm nay bắt đầu ở `0 / 500`) |
| **Đối tác Gym (`GYM_PARTNER`)** | `partner@fitgymq10.vn` | `FitGo@2026` | Quản lý **`FitGym Q.10`** (`268 Lý Thường Kiệt, Quận 10, TP.HCM`) |
| **Hội viên BXH phụ** | `ngoc.tran@fitgo.vn`, `nam.le@fitgo.vn`, `han.pham@fitgo.vn`, `phat.vo@fitgo.vn` | `FitGo@2026` | Dữ liệu BXH phòng gym `FitGym Q.10` (`2.480`, `1.820`, `940`, `620 FitPoints`) |

- **Mã kích hoạt B2B2C demo sân khấu:** `FITGOGYM26` (trạng thái `AVAILABLE`, `90` ngày, thưởng chào mừng `+100 FitPoints`), kèm `FITGO-Q10-001` (`ACTIVATED`), `FITGO-Q10-002` (`AVAILABLE`), `FITGO-Q10-003` (`AVAILABLE`).
- **Lệnh khôi phục dữ liệu mẫu trước Demo:**
  - Qua HTTP (khi `ENABLE_DEMO_RESET=true` trong `backend/.env`): `POST http://localhost:4000/api/v1/demo/reset`
  - Qua CLI: `cd backend && npx prisma db seed`

---

## 3. Hướng dẫn Tích hợp sang `CV10` (Edge AI) & `CV11` (Mobile + Web Portal)

### 3.1. Hợp đồng Payload cho `CV10` (MediaPipe / ML Kit → `POST /api/v1/workouts/sessions`)
- **Headers:** `Authorization: Bearer <memberAccessToken>`, `Content-Type: application/json`
- **Lưu ý bảo mật:** API bật `forbidNonWhitelisted: true` — **TUYỆT ĐỐI KHÔNG** gửi thêm trường `video`, `videoBase64`, `image`, `frames`.
- **Body chuẩn:**
  ```json
  {
    "title": "Buổi tập Squat & Push-up cùng Camera AI",
    "durationSec": 180,
    "isSamplePlan": false,
    "aiLogs": [
      {
        "exerciseCode": "SQUAT",
        "repCount": 12,
        "accuracyScore": 96.5,
        "postureErrors": ["HIP_TOO_HIGH_REP_4"],
        "avgInferenceMs": 26,
        "clientPlatform": "android"
      }
    ]
  }
  ```
- **Response trả về:** `{ session, aiLogs, rawPoints, pointsAwarded, multiplier, capped, dailyEarned, dailyCap: 500, remainingDailyCap, streakDays, wallet }`.

### 3.2. Hướng dẫn Nối `CV11` cho `BTL/mobile-app/` (Flutter)
Cập nhật `mobile-app/lib/services/api_client.dart` và `fitgo_state_store.dart`:
1. **Đăng nhập / Hồ sơ:** `POST /api/v1/auth/login`, `GET /api/v1/auth/me`, `PATCH /api/v1/auth/profile`.
2. **Tab 1 (Kích hoạt):**
   - Khối B2B2C: `POST /api/v1/b2b2c/activate` với `{ "code": "FITGOGYM26" }`.
   - Khối B2C (`79k / 199k / 599k`): `GET /api/v1/subscriptions/plans` và `POST /api/v1/subscriptions/checkout-mock`.
3. **Tab 2 (Lộ trình):** `GET /api/v1/workouts/today-plan` (đọc cờ `isSamplePlan` để hiển thị nhãn `Lịch mẫu tân thủ` vs cá nhân hóa).
4. **Tab 3 (AI Pose):** `GET /api/v1/workouts/exercises` và `POST /api/v1/workouts/sessions`.
5. **Tab 4 (Dinh dưỡng & BXH):** `GET /api/v1/workouts/leaderboard`.
6. **Tab 5 (Đổi quà & Túi quà):**
   - Lọc danh mục: `GET /api/v1/vouchers?category=F_AND_B|NUTRITION_MART|APPAREL`
   - Modal xác nhận `Trước → Sau`: `POST /api/v1/vouchers/:id/preview`
   - Xác nhận đổi quà: `POST /api/v1/vouchers/:id/redeem`
   - Túi quà QR: `GET /api/v1/vouchers/my`

### 3.3. Hướng dẫn Nối `CV11` cho `BTL/web-portal/` (Next.js)
1. Đăng nhập tài khoản đối tác (`partner@fitgymq10.vn` / `FitGo@2026`) qua `POST /api/v1/auth/login` lấy `partnerToken`.
2. Đọc 4 KPI thực từ `GET /api/v1/portal/dashboard`.
3. Panel Cấp mã B2B2C (`T5`): gọi `GET /api/v1/portal/codes` (phân tách `AVAILABLE` vs `ACTIVATED`) và `POST /api/v1/portal/codes` để sinh mã mới.
4. Bảng đối soát E-Voucher: gọi `GET /api/v1/portal/redemptions` (hỗ trợ `?category=...`).

---

## 4. Kết quả Kiểm thử Tự động (Dùng trực tiếp cho `CV28`)

Chạy thực tế trên **PostgreSQL 16** tại `BTL/backend/` sau lần chỉnh sửa cuối cùng:

### 4.1. Unit Test (`npm test` — `test/redis-fallback.spec.ts`)
| # | Test Case | Kết quả |
| :---: | :--- | :---: |
| U1 | `RedisService Graceful Fallback`: khi `REDIS_URL` trỏ tới cổng không kết nối (`127.0.0.1:6399`), `pingCheck()` trả `false`, `getStatus()` báo `'fallback_mode'`, `setJson`/`getJson`/`del` hoạt động bình thường trên In-Memory cache không ném exception | ✅ **PASS** |

### 4.2. Integration & E2E Test (`npm run test:e2e` — `test/fitgo-e2e.spec.ts`)
| # | Kịch bản kiểm thử | Kết quả |
| :---: | :--- | :---: |
| 1 | `GET /api/v1/health` trả `200`, `dbStatus: 'connected'`, `redisStatus` hợp lệ | ✅ **PASS** |
| 2 | `POST /auth/login` thành công (`MEMBER` & `GYM_PARTNER`), sai mật khẩu trả `401`, `POST /auth/register` tạo tài khoản + ví `0 FitPoints` (`201`) | ✅ **PASS** |
| 3 | Phân quyền RBAC: `MEMBER` gọi `POST /portal/codes` và `GET /portal/dashboard` bị chặn `403 Forbidden` | ✅ **PASS** |
| 4 | `GYM_PARTNER` cấp mới mã B2B2C (`201`) → trạng thái `AVAILABLE` hiển thị trên `GET /portal/codes` | ✅ **PASS** |
| 5 | `MEMBER` nhập mã sai trả `404`; kích hoạt `FITGOGYM26` (`200`) nâng hạng `PREMIUM_B2B2C`, cộng `+100 FitPoints`, chuyển mã sang `ACTIVATED` | ✅ **PASS** |
| 6 | Nhập lại mã `FITGOGYM26` đã dùng → từ chối `409 Conflict` | ✅ **PASS** |
| 7 | `POST /workouts/sessions` từ chối payload có `videoBase64` (`400`), lưu telemetry hợp lệ (`201`), cộng điểm & ghi `WalletTransaction` | ✅ **PASS** |
| 8 | Kiểm chứng **Daily Cap (`500 FitPoints/ngày`)**: gửi liên tiếp nhiều phiên tập vượt trần → tổng thưởng ngày khóa chặt ở `500`, trả `capped: true` | ✅ **PASS** |
| 9 | `GET /vouchers` trả đủ `8` voucher 3 nhóm (`F_AND_B` 4, `NUTRITION_MART` 3, `APPAREL` 1); `POST /vouchers/:id/preview` trả đúng trước/sau không trừ điểm | ✅ **PASS** |
| 10 | `POST /vouchers/:id/redeem` trừ điểm nguyên tử, giảm stock, sinh `redemptionCode` + `qrPayload`, đồng bộ `GET /vouchers/my` & `GET /portal/redemptions` | ✅ **PASS** |
| 11 | Đổi voucher khi thiếu điểm trả `400 Bad Request`, số dư giữ nguyên | ✅ **PASS** |
| 12 | **Concurrency Double-Spend:** 2 request `POST /vouchers/:id/redeem` đồng thời khi số dư chỉ đủ mua 1 → đúng `1x 201` và `1x 400`, số dư không âm | ✅ **PASS** |
| 13 | `GET /workouts/leaderboard`, `GET /subscriptions/plans` (`79k/199k/599k`), `POST /subscriptions/checkout-mock` (`201`), `POST /demo/reset` (`200`) | ✅ **PASS** |
| 14 | Hardening: `GET /portal/codes?status=INVALID_ENUM` (`400`), đăng ký trùng email (`409`), telemetry phi lý (`500` reps/`1s` → `400`), tranh chấp kích hoạt cùng mã B2B2C đồng thời (`200 + 409`) | ✅ **PASS** |
