# FitGo (CO3027) — Thiết kế Cơ sở Dữ liệu (ERD), Từ điển Dữ liệu & Đặc tả API (CV09)

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (Môn Thương mại Điện tử CO3027, Nhóm G4, ĐH Bách Khoa TP.HCM)  
> **Mục đích tài liệu:** Phục vụ trực tiếp cho **Mục 4.2.1 & 4.2.2 Báo cáo Chương 4 (`CV27`)**, tích hợp Edge AI (`CV10`) và nối End-to-End Frontend (`CV11`).  
> **Sơ đồ nguồn:** [`diagrams/erd.mmd`](./diagrams/erd.mmd) · **Bản đồ họa SVG nộp báo cáo:** [`diagrams/erd.svg`](./diagrams/erd.svg)

---

## 1. Tổng quan Kiến trúc CSDL & Chuẩn hóa 3NF

CSDL FitGo chạy trên **PostgreSQL 16** thông qua **Prisma ORM** (schema tại `backend/prisma/schema.prisma`), gồm **13 bảng chuẩn hóa đạt chuẩn 3NF** (Third Normal Form) chia thành 5 cụm nghiệp vụ chính (nâng cấp V2 bổ sung `food_items`, `meal_logs`, hạn mức `ai_turns_remaining`, 12 bài tập 4 nhóm cơ và thông tin ngân hàng che 4 số cuối):

1. **Định danh & Hợp tác B2B2C / B2C (`users`, `gym_partners`, `membership_codes`, `subscription_orders`):**
   - Tách riêng thực thể phòng gym đối tác (`gym_partners`) và từng mã kích hoạt (`membership_codes`) để đảm bảo tính duy nhất toàn cục (`code UNIQUE`), truy vết chính xác hội viên nào đã kích hoạt mã nào (`activated_by_user_id`, `activated_at`) và phục vụ đối soát doanh thu B2B theo từng phòng gym.
   - Tách riêng `subscription_orders` cho luồng thanh toán B2C cá nhân (`79.000đ/tháng`, `199.000đ/3 tháng`, `599.000đ/năm` qua MoMo/ZaloPay/VNPAY) khỏi mã tài trợ B2B2C.
2. **Danh mục Bài tập & Telemetry Edge AI (`exercises`, `workout_sessions`, `ai_logs`):**
   - Bảng `exercises` chuẩn hóa 4 bài tập cốt lõi (`SQUAT`, `PUSHUP`, `PLANK`, `LUNGE`) để không lặp metadata bài tập trên từng buổi tập.
   - Bảng `workout_sessions` tổng hợp phiên tập, liên kết `1-N` với `ai_logs`.
   - **Tuân thủ Luật Bảo vệ DLCN `91/2025/QH15` & `NĐ 356/2025/NĐ-CP`:** Bảng `ai_logs` **chỉ lưu telemetry số/JSON** (`exercise_code`, `rep_count`, `accuracy_score`, `posture_errors`, `avg_inference_ms`, `client_platform`). Tuyệt đối **không có** cột `BLOB`/`TEXT`/`URL` lưu video hoặc ảnh khuôn mặt/khung xương.
3. **Ví FitPoints & Sổ cái Bất biến (`wallets`, `wallet_transactions`):**
   - Quan hệ `1-1` giữa `users` và `wallets`. Ràng buộc `CHECK (balance_fit_points >= 0)` ở tầng PostgreSQL kết hợp khóa dòng `SELECT ... FOR UPDATE` trong `prisma.$transaction` chống số dư âm và double-spend.
   - `wallet_transactions` là sổ cái append-only (bất biến), lưu đầy đủ `balance_before`, `balance_after`, `type` (`WORKOUT_REWARD`, `STREAK_BONUS`, `VOUCHER_REDEEM`, `ADMIN_ADJUST`) và `reference_id` để kiểm toán dòng điểm.
   - Áp dụng trần thưởng ngày (`DAILY_FITPOINTS_CAP`, mặc định `500 FitPoints/ngày`) kết hợp Redis cache + truy vấn sổ cái PostgreSQL.
4. **Reward Hub & Đối soát E-Voucher B2B (`vouchers`, `voucher_redemptions`):**
   - `vouchers` phân nhóm theo 3 ngành hàng (`F_AND_B`, `NUTRITION_MART`, `APPAREL`) với ràng buộc `CHECK (stock >= 0)` và `CHECK (cost_fit_points > 0)`.
   - `voucher_redemptions` lưu snapshot chi phí tại thời điểm đổi (`cost_fit_points`, `balance_before`, `balance_after`), mã đối soát duy nhất (`redemption_code`), chuỗi QR (`qr_payload`), và gắn `gym_partner_id` để Web Portal phòng gym đối soát theo thời gian thực.

5. **Dinh dưỡng Cá nhân hóa Premium (`food_items`, `meal_logs` — bổ sung V2):**
   - `food_items` lưu danh mục 12 thực phẩm Việt chuẩn hóa (`kcal_per_100g`, `protein_per_100g`, `carbs_per_100g`, `fat_per_100g`).
   - `meal_logs` ghi nhật ký ăn uống theo ngày `UTC+7` (`logged_date_key`), có ràng buộc `CHECK (grams > 0)` và composite index `(user_id, logged_date_key)`, bảo vệ bằng `PremiumGuard` (`403 PREMIUM_REQUIRED`) và kiểm tra quyền sở hữu khi xóa.
   - Bảng `users` mở rộng thêm: `ai_turns_remaining` (`CHECK >= 0`, mặc định `10` cho gói Free), `age`, `gender`, `bmi`, `target_kcal`, `target_protein_g` (Mifflin-St Jeor), `linked_bank_name`, `linked_bank_last4` (tuyệt đối không lưu số tài khoản gốc), `auto_renew`, `privacy_consent_accepted` / `privacy_consent_accepted_at`.
   - Bảng `exercises` mở rộng đầy đủ **12 bài tập thuộc 4 nhóm cơ** (`group_code`: `LEG | CHEST | SHOULDER | CORE`, `measurement_type`: `REPS | SECONDS`, `video_url`, `is_today_featured`).

### Chiến lược Đánh Chỉ mục (Indexing Strategy)
- **Khóa duy nhất (`UNIQUE`):** `users.email`, `gym_partners.code_prefix`, `membership_codes.code`, `exercises.code`, `wallets.user_id`, `vouchers.code`, `voucher_redemptions.redemption_code`, `subscription_orders.order_code`.
- **Composite Indexes tối ưu truy vấn phổ biến:**
  - `users(home_gym_id, streak_days)` → tăng tốc truy vấn bảng xếp hạng phòng gym (Leaderboard) khi Redis miss/fallback.
  - `membership_codes(gym_partner_id, status)` → lọc nhanh danh sách mã `AVAILABLE` vs `ACTIVATED` trên Portal B2B.
  - `workout_sessions(user_id, completed_at)` → tính lịch sử tập luyện và Daily Streak.
  - `wallet_transactions(wallet_id, created_at)` & `wallet_transactions(type, created_at)` → tính nhanh `dailyEarned` trong ngày (`WORKOUT_REWARD`).
  - `voucher_redemptions(gym_partner_id, redeemed_at)` & `voucher_redemptions(user_id, redeemed_at)` → đối soát Portal B2B và lịch sử Túi quà trên Mobile App.

---

## 2. Từ điển Dữ liệu (Data Dictionary)

### 2.1. Bảng `users` (Người dùng & Hội viên)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh duy nhất (CUID) |
| `email` | `VARCHAR(150)` | `UNIQUE, NOT NULL` | Email đăng nhập |
| `password_hash` | `VARCHAR(255)` | `NOT NULL` | Mật khẩu đã băm `bcrypt` |
| `full_name` | `VARCHAR(120)` | `NOT NULL` | Họ tên hiển thị |
| `role` | `UserRole` | `NOT NULL, DEFAULT 'MEMBER'` | Vai trò: `MEMBER` \| `GYM_PARTNER` \| `ADMIN` |
| `membership_tier` | `MembershipTier` | `NOT NULL, DEFAULT 'FREE'` | Hạng gói: `FREE` \| `PREMIUM_B2B2C` \| `PREMIUM_B2C` |
| `membership_expires_at` | `TIMESTAMP(3)` | `NULL` | Ngày hết hạn gói Premium |
| `home_gym_id` | `TEXT` | `FK -> gym_partners(id), NULL` | Phòng gym gắn kết để tính BXH & đối soát B2B |
| `streak_days` | `INTEGER` | `NOT NULL, DEFAULT 0` | Chuỗi ngày tập liên tiếp hiện tại |
| `longest_streak` | `INTEGER` | `NOT NULL, DEFAULT 0` | Chuỗi ngày tập dài nhất |
| `last_workout_date` | `TIMESTAMP(3)` | `NULL` | Thời điểm hoàn thành buổi tập gần nhất |
| `fitness_goal` | `VARCHAR(120)` | `NULL` | Mục tiêu tập luyện (VD: Giảm mỡ, Tăng cơ) |
| `experience_level` | `ExperienceLevel` | `NOT NULL, DEFAULT 'BEGINNER'` | Trình độ: `BEGINNER` \| `INTERMEDIATE` \| `ADVANCED` |
| `sessions_per_week` | `INTEGER` | `NOT NULL, DEFAULT 3` | Số buổi tập mục tiêu mỗi tuần |
| `height_cm` | `INTEGER` | `NULL` | Chiều cao (cm) phục vụ gợi ý lộ trình |
| `weight_kg` | `DECIMAL(5,2)` | `NULL` | Cân nặng (kg) |
| `medical_disclaimer_accepted` | `BOOLEAN` | `NOT NULL, DEFAULT false` | Cờ chấp thuận miễn trừ y khoa |
| `medical_disclaimer_accepted_at` | `TIMESTAMP(3)` | `NULL` | Dấu thời gian đồng ý miễn trừ y khoa |
| `profile_completed` | `BOOLEAN` | `NOT NULL, DEFAULT false` | Đánh dấu đã hoàn tất onboarding cá nhân |
| `is_active` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Trạng thái hoạt động tài khoản |
| `created_at` / `updated_at` | `TIMESTAMP(3)` | `NOT NULL` | Thời điểm tạo và cập nhật bản ghi |

### 2.2. Bảng `gym_partners` (Đối tác Phòng Gym B2B2C)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh phòng gym |
| `owner_user_id` | `TEXT` | `FK -> users(id), NULL` | Tài khoản quản lý đối tác (`GYM_PARTNER`) |
| `code_prefix` | `VARCHAR(20)` | `UNIQUE, NOT NULL` | Tiền tố sinh mã B2B2C (VD: `FITGYMQ10`) |
| `name` | `VARCHAR(150)` | `NOT NULL` | Tên phòng gym (VD: `FitGym Q.10`) |
| `address` | `VARCHAR(255)` | `NOT NULL` | Địa chỉ chi tiết |
| `district` | `VARCHAR(80)` | `NOT NULL` | Quận/Huyện |
| `partner_tier` | `GymPartnerTier` | `NOT NULL, DEFAULT 'PILOT'` | Gói hợp tác: `PILOT` \| `STANDARD` \| `PRO` |
| `member_quota` | `INTEGER` | `NOT NULL, DEFAULT 500` | Hạn mức hội viên tài trợ B2B2C |
| `status` | `GymPartnerStatus` | `NOT NULL, DEFAULT 'ACTIVE'` | Trạng thái: `ACTIVE` \| `SUSPENDED` |
| `created_at` / `updated_at` | `TIMESTAMP(3)` | `NOT NULL` | Thời điểm tạo và cập nhật |

### 2.3. Bảng `membership_codes` (Mã kích hoạt B2B2C)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh mã |
| `code` | `VARCHAR(40)` | `UNIQUE, NOT NULL` | Mã kích hoạt duy nhất (VD: `FITGOGYM26`) |
| `gym_partner_id` | `TEXT` | `FK -> gym_partners(id), NOT NULL` | Phòng gym phát hành mã |
| `plan_name` | `VARCHAR(120)` | `NOT NULL` | Tên gói tài trợ hiển thị trên Portal |
| `duration_days` | `INTEGER` | `NOT NULL, DEFAULT 90` | Số ngày hiệu lực khi hội viên kích hoạt |
| `bonus_fit_points` | `INTEGER` | `NOT NULL, DEFAULT 100` | Điểm thưởng chào mừng khi kích hoạt thành công |
| `status` | `MembershipCodeStatus` | `NOT NULL, DEFAULT 'AVAILABLE'` | `AVAILABLE` \| `ACTIVATED` \| `EXPIRED` \| `REVOKED` |
| `note` | `VARCHAR(255)` | `NULL` | Ghi chú tại quầy lễ tân |
| `activated_by_user_id` | `TEXT` | `FK -> users(id), NULL` | Hội viên đã kích hoạt mã |
| `activated_at` | `TIMESTAMP(3)` | `NULL` | Thời điểm kích hoạt |
| `expires_at` | `TIMESTAMP(3)` | `NULL` | Hạn cuối có thể sử dụng mã |
| `created_at` | `TIMESTAMP(3)` | `NOT NULL, DEFAULT now()` | Thời điểm phát hành mã |

### 2.4. Bảng `exercises` (Danh mục Bài tập AI)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh bài tập |
| `code` | `VARCHAR(40)` | `UNIQUE, NOT NULL` | Mã chuẩn: `SQUAT`, `PUSHUP`, `PLANK`, `LUNGE` |
| `name` | `VARCHAR(120)` | `NOT NULL` | Tên bài tập |
| `target_muscles` | `VARCHAR(120)` | `NOT NULL` | Nhóm cơ tác động chính |
| `difficulty` | `ExperienceLevel` | `NOT NULL, DEFAULT 'BEGINNER'` | Độ khó theo lộ trình |
| `prescription` | `VARCHAR(80)` | `NOT NULL` | Khuyến nghị hiệp & số lần (VD: `3 hiệp × 12 lần`) |
| `target_reps` | `INTEGER` | `NOT NULL, DEFAULT 12` | Mục tiêu rep/giây mỗi hiệp |
| `points_per_rep` | `INTEGER` | `NOT NULL, DEFAULT 10` | Hệ số FitPoints thưởng mỗi rep hợp lệ |
| `base_reward_points` | `INTEGER` | `NOT NULL, DEFAULT 50` | Điểm cơ bản hoàn thành bài |
| `guide_summary` | `TEXT` | `NOT NULL` | Hướng dẫn đặt camera chuẩn góc quay |
| `safety_note` | `TEXT` | `NOT NULL` | Lưu ý an toàn khớp & cột sống |
| `is_active` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Trạng thái hiển thị |
| `sort_order` | `INTEGER` | `NOT NULL, DEFAULT 1` | Thứ tự hiển thị trên ứng dụng |

### 2.5. Bảng `workout_sessions` (Phiên tập luyện)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh phiên tập |
| `user_id` | `TEXT` | `FK -> users(id), NOT NULL` | Hội viên thực hiện buổi tập |
| `gym_partner_id` | `TEXT` | `FK -> gym_partners(id), NULL` | Phòng gym (nếu hội viên gắn home gym) |
| `title` | `VARCHAR(150)` | `NOT NULL` | Tên buổi tập |
| `duration_sec` | `INTEGER` | `NOT NULL, DEFAULT 0` | Tổng thời lượng (giây) |
| `total_reps` | `INTEGER` | `NOT NULL, DEFAULT 0` | Tổng số rep hợp lệ |
| `fit_points_earned` | `INTEGER` | `NOT NULL, DEFAULT 0` | Tổng `FitPoints` thực nhận (sau khi áp Daily Cap) |
| `is_sample_plan` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Cờ phân biệt lịch mẫu tân thủ vs lịch cá nhân hóa |
| `status` | `WorkoutSessionStatus` | `NOT NULL, DEFAULT 'COMPLETED'` | `IN_PROGRESS` \| `COMPLETED` \| `CANCELLED` |
| `started_at` / `completed_at` | `TIMESTAMP(3)` | `NOT NULL / NULL` | Thời điểm bắt đầu và hoàn thành |
| `created_at` | `TIMESTAMP(3)` | `NOT NULL, DEFAULT now()` | Dấu thời gian tạo bản ghi |

### 2.6. Bảng `ai_logs` (Nhật ký Telemetry Edge AI — Không chứa Video)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh bản ghi telemetry |
| `workout_session_id` | `TEXT` | `FK -> workout_sessions(id), NOT NULL` | Phiên tập chứa log bài tập |
| `user_id` | `TEXT` | `FK -> users(id), NOT NULL` | Hội viên thực hiện |
| `exercise_id` | `TEXT` | `FK -> exercises(id), NULL` | Liên kết chuẩn danh mục `exercises` |
| `exercise_code` | `VARCHAR(40)` | `NOT NULL` | Mã bài tập (`SQUAT`, `PUSHUP`, `PLANK`, `LUNGE`) |
| `rep_count` | `INTEGER` | `NOT NULL, DEFAULT 0` | Số rep AI đếm được |
| `accuracy_score` | `DOUBLE PRECISION` | `NOT NULL, DEFAULT 0` | Độ chuẩn xác tư thế (`0–100`) |
| `posture_errors` | `JSONB` | `NOT NULL, DEFAULT '[]'` | Danh sách mã lỗi góc khớp dạng JSON nhẹ |
| `avg_inference_ms` | `INTEGER` | `NOT NULL, DEFAULT 28` | Độ trễ suy luận trung bình on-device (ms) |
| `client_platform` | `VARCHAR(40)` | `NOT NULL, DEFAULT 'flutter-web'` | Nền tảng gửi telemetry (`android`/`ios`/`flutter-web`/`simulation`) |
| `created_at` | `TIMESTAMP(3)` | `NOT NULL, DEFAULT now()` | Dấu thời gian ghi nhận |

### 2.7. Bảng `wallets` (Ví điểm thưởng FitPoints)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh ví |
| `user_id` | `TEXT` | `UNIQUE, FK -> users(id), NOT NULL` | Chủ sở hữu ví (quan hệ `1-1`) |
| `balance_fit_points` | `INTEGER` | `NOT NULL, DEFAULT 0, CHECK (>= 0)` | Số dư `FitPoints` khả dụng (không âm, không quy đổi tiền mặt) |
| `lifetime_earned` | `INTEGER` | `NOT NULL, DEFAULT 0` | Tổng điểm đã tích lũy lũy kế |
| `lifetime_spent` | `INTEGER` | `NOT NULL, DEFAULT 0` | Tổng điểm đã dùng đổi E-Voucher |
| `created_at` / `updated_at` | `TIMESTAMP(3)` | `NOT NULL` | Thời điểm tạo và cập nhật |

### 2.8. Bảng `wallet_transactions` (Sổ cái Biến động FitPoints)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh bút toán |
| `wallet_id` | `TEXT` | `FK -> wallets(id), NOT NULL` | Ví liên quan |
| `type` | `WalletTransactionType` | `NOT NULL` | `WORKOUT_REWARD` \| `STREAK_BONUS` \| `VOUCHER_REDEEM` \| `ADMIN_ADJUST` |
| `amount` | `INTEGER` | `NOT NULL` | Số điểm thay đổi (`+` khi cộng, `-` khi trừ) |
| `balance_before` | `INTEGER` | `NOT NULL` | Số dư trước giao dịch |
| `balance_after` | `INTEGER` | `NOT NULL` | Số dư sau giao dịch |
| `reference_id` | `VARCHAR(80)` | `NULL` | ID phiên tập, lượt đổi voucher hoặc mã B2B2C |
| `description` | `VARCHAR(255)` | `NOT NULL` | Diễn giải giao dịch |
| `created_at` | `TIMESTAMP(3)` | `NOT NULL, DEFAULT now()` | Thời điểm ghi sổ |

### 2.9. Bảng `vouchers` (Danh mục E-Voucher Reward Hub)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh ưu đãi |
| `code` | `VARCHAR(40)` | `UNIQUE, NOT NULL` | Mã định danh mẫu ưu đãi |
| `category` | `VoucherCategory` | `NOT NULL` | `F_AND_B` \| `NUTRITION_MART` \| `APPAREL` |
| `partner_name` | `VARCHAR(100)` | `NOT NULL` | Tên thương hiệu đối tác (Phúc Long, WheyStore VN, Coolmate...) |
| `title` | `VARCHAR(180)` | `NOT NULL` | Tiêu đề ưu đãi |
| `description` | `TEXT` | `NULL` | Mô tả điều kiện áp dụng |
| `discount_label` | `VARCHAR(80)` | `NULL` | Nhãn tóm tắt mức giảm (VD: `Giảm 30.000đ`) |
| `cost_fit_points` | `INTEGER` | `NOT NULL, CHECK (> 0)` | Số `FitPoints` cần để đổi |
| `stock` | `INTEGER` | `NOT NULL, DEFAULT 100, CHECK (>= 0)` | Tồn kho khả dụng |
| `is_active` | `BOOLEAN` | `NOT NULL, DEFAULT true` | Trạng thái hiển thị |
| `valid_until` | `TIMESTAMP(3)` | `NULL` | Hạn hiệu lực chương trình |
| `created_at` / `updated_at` | `TIMESTAMP(3)` | `NOT NULL` | Thời điểm tạo và cập nhật |

### 2.10. Bảng `voucher_redemptions` (Lịch sử Đổi Quà & Đối soát B2B)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh lượt đổi |
| `redemption_code` | `VARCHAR(40)` | `UNIQUE, NOT NULL` | Mã e-voucher duy nhất (VD: `FG-PL-9F2A1C`) |
| `qr_payload` | `VARCHAR(255)` | `NOT NULL` | Dữ liệu mã hóa QR để quét tại quầy đối tác |
| `user_id` | `TEXT` | `FK -> users(id), NOT NULL` | Hội viên đổi quà |
| `voucher_id` | `TEXT` | `FK -> vouchers(id), NOT NULL` | Voucher được đổi |
| `gym_partner_id` | `TEXT` | `FK -> gym_partners(id), NULL` | Phòng gym chủ quản hội viên (dùng đối soát B2B) |
| `cost_fit_points` | `INTEGER` | `NOT NULL` | Số `FitPoints` đã trừ tại thời điểm đổi |
| `balance_before` | `INTEGER` | `NOT NULL` | Số dư trước khi đổi |
| `balance_after` | `INTEGER` | `NOT NULL` | Số dư sau khi đổi |
| `status` | `VoucherRedemptionStatus` | `NOT NULL, DEFAULT 'ISSUED'` | `ISSUED` \| `USED` \| `EXPIRED` |
| `redeemed_at` | `TIMESTAMP(3)` | `NOT NULL, DEFAULT now()` | Thời điểm đổi quà |
| `used_at` / `expires_at` | `TIMESTAMP(3)` | `NULL` | Thời điểm dùng tại quầy / hết hạn |

### 2.11. Bảng `subscription_orders` (Đơn mua gói cá nhân B2C)
| Tên cột | Kiểu PostgreSQL | Ràng buộc | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `id` | `TEXT` | `PK` | Định danh đơn hàng |
| `order_code` | `VARCHAR(40)` | `UNIQUE, NOT NULL` | Mã đơn thanh toán |
| `user_id` | `TEXT` | `FK -> users(id), NOT NULL` | Người mua gói |
| `plan_code` | `B2cPlanCode` | `NOT NULL` | `MONTHLY_79K` \| `QUARTERLY_199K` \| `YEARLY_599K` |
| `amount_vnd` | `INTEGER` | `NOT NULL` | Số tiền VNĐ (`79000` / `199000` / `599000`) |
| `duration_days` | `INTEGER` | `NOT NULL` | Thời hạn (`30` / `90` / `365` ngày) |
| `payment_provider` | `PaymentProvider` | `NOT NULL` | `MOMO` \| `ZALOPAY` \| `VNPAY` |
| `status` | `SubscriptionOrderStatus` | `NOT NULL, DEFAULT 'PAID'` | `PENDING` \| `PAID` \| `FAILED` |
| `paid_at` / `created_at` | `TIMESTAMP(3)` | `NULL / NOT NULL` | Thời điểm thanh toán thành công |

---

## 3. Đặc tả RESTful API Tiêu biểu (Phục vụ Mục 4.2.2 — CV27)

Base URL: `http://localhost:4000/api/v1` · Swagger UI: `http://localhost:4000/api/docs`

| Nhóm | Method | Endpoint | Auth / Role | Request DTO chính | Response chuẩn (200/201) | Mã lỗi chính |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Auth** | `POST` | `/auth/register` | Public | `{ email, password, fullName, medicalDisclaimerAccepted }` | `{ accessToken, user, wallet }` (`201`) | `400`, `409` (email trùng) |
| **Auth** | `POST` | `/auth/login` | Public | `{ email, password }` | `{ accessToken, user, wallet }` (`200`) | `400`, `401` (sai thông tin) |
| **Auth** | `GET` | `/auth/me` | JWT (Any) | — | `{ user, wallet, unlockedBenefits, homeGym }` (`200`) | `401` |
| **Auth** | `PATCH` | `/auth/profile` | JWT (Any) | `{ fullName?, fitnessGoal?, experienceLevel?, sessionsPerWeek?, medicalDisclaimerAccepted? }` | `{ user }` (`200`) | `400`, `401` |
| **B2B2C** | `POST` | `/b2b2c/activate` | JWT (Any) | `{ code }` | `{ membershipTier: 'PREMIUM_B2B2C', gymPartner, welcomeBonusFitPoints, wallet, unlockedBenefits }` (`200`) | `404` (sai mã), `409` (đã dùng), `400` (hết hạn/thu hồi) |
| **B2C** | `GET` | `/subscriptions/plans` | Public | — | `{ plans: [79k, 199k, 599k], b2b2cSeparationNote }` (`200`) | — |
| **B2C** | `POST` | `/subscriptions/checkout-mock` | JWT (Any) | `{ planCode, paymentProvider }` | `{ order, membershipTier: 'PREMIUM_B2C', membershipExpiresAt }` (`201`) | `400`, `401` |
| **Workouts** | `GET` | `/workouts/exercises` | Public | — | `{ exercises: [SQUAT, PUSHUP, PLANK, LUNGE] }` (`200`) | — |
| **Workouts** | `GET` | `/workouts/today-plan` | JWT (Any) | — | `{ isSamplePlan, planTitle, exercises, dailyCap, dailyEarned, remainingDailyCap }` (`200`) | `401` |
| **Workouts** | `POST` | `/workouts/sessions` | JWT (Any) | `{ title?, durationSec, aiLogs: [{ exerciseCode, repCount, accuracyScore, postureErrors, avgInferenceMs, clientPlatform }] }` | `{ session, aiLogs, rawPoints, pointsAwarded, capped, dailyEarned, dailyCap, streakDays, wallet }` (`201`) | `400` (payload video/invalid), `401`, `429` |
| **Workouts** | `GET` | `/workouts/history` | JWT (Any) | — | `{ summary, sessions }` (`200`) | `401` |
| **Workouts** | `GET` | `/workouts/leaderboard` | JWT (Any) | `?gymPartnerId=...` | `{ gymPartnerId, source: 'redis'\|'memory-cache'\|'postgres', entries }` (`200`) | `401`, `404` |
| **Wallet** | `GET` | `/wallet` | JWT (Any) | — | `{ balanceFitPoints, lifetimeEarned, lifetimeSpent, dailyEarned, dailyCap, remainingDailyCap, nonCashablePolicy }` (`200`) | `401` |
| **Wallet** | `GET` | `/wallet/transactions` | JWT (Any) | — | `{ transactions }` (`200`) | `401` |
| **Vouchers** | `GET` | `/vouchers` | Public | `?category=F_AND_B\|NUTRITION_MART\|APPAREL` | `{ vouchers }` (`200`) | `400` |
| **Vouchers** | `POST` | `/vouchers/:id/preview` | JWT (Any) | — | `{ voucherId, balanceBefore, costFitPoints, balanceAfter, canRedeem, missingPoints }` (`200`) | `401`, `404` |
| **Vouchers** | `POST` | `/vouchers/:id/redeem` | JWT (Any) | — | `{ redemptionCode, qrPayload, costFitPoints, balanceBefore, balanceAfter, status: 'ISSUED' }` (`201`) | `400` (thiếu điểm/hết hàng), `401`, `404` |
| **Vouchers** | `GET` | `/vouchers/my` | JWT (Any) | — | `{ redemptions }` (`200`) | `401` |
| **Portal B2B** | `GET` | `/portal/dashboard` | JWT (`GYM_PARTNER`) | — | `{ gymPartner, kpis: { activatedMembersCount, activationRate, retentionRate, voucherRedemptionsCount, estimatedCommissionVnd } }` (`200`) | `401`, `403` |
| **Portal B2B** | `GET` | `/portal/codes` | JWT (`GYM_PARTNER`) | `?status=AVAILABLE\|ACTIVATED` | `{ codes }` (`200`) | `401`, `403` |
| **Portal B2B** | `POST` | `/portal/codes` | JWT (`GYM_PARTNER`) | `{ durationDays, note?, planName? }` | `{ code, status: 'AVAILABLE', ... }` (`201`) | `400`, `401`, `403` |
| **Portal B2B** | `GET` | `/portal/redemptions` | JWT (`GYM_PARTNER`) | `?category=...` | `{ redemptions }` (`200`) | `401`, `403` |
| **System** | `GET` | `/health` | Public | — | `{ status: 'ok', dbStatus: 'connected', redisStatus: 'connected'\|'fallback_mode', ... }` (`200`) | — |
| **Demo** | `POST` | `/demo/reset` | Public (Env-gated) | — | `{ reset: true, summary }` (`200`) | `403` (khi `ENABLE_DEMO_RESET != 'true'`) |
