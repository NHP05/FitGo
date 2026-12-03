# Handoff Document: FitGo CV08 → CV09 & CV10

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (CO3027 — Nhóm G4)  
> **Giai đoạn hoàn thành:** `CV08` (Kiến trúc 5 lớp, Tech Stack ADR, Docker Infra, NestJS Skeleton, Next.js B2B Portal, Flutter Mobile App Web-Ready)  
> **Giai đoạn tiếp theo:** `CV09` (ERD Prisma + RESTful APIs) và `CV10` (Edge AI MediaPipe/ML Kit thực tế)

---

## 1. Hợp đồng Cổng & Điểm cuối Dịch vụ (Service Ports & URLs)

| Dịch vụ | Công nghệ | Local URL | Điểm kiểm tra |
| :--- | :--- | :--- | :--- |
| **NestJS Backend** | Node.js + NestJS + Prisma + Swagger | `http://localhost:4000` | `GET /api/v1/health` · Swagger: `/api/docs` |
| **Next.js B2B Portal** | Next.js App Router + Tailwind + Lucide | `http://localhost:3000` | `http://localhost:3000` |
| **Flutter Mobile App** | Flutter (Dart) — Web Demo & Mobile | `http://localhost:3001` | `http://localhost:3001` |
| **PostgreSQL 16** | `postgres:16-alpine` (Docker) | `localhost:5432` | DB: `fitgo_db` (`fitgo` / `fitgo_secret`) |
| **Redis 7** | `redis:7-alpine` (Docker) | `localhost:6379` | `redis-cli ping` |

---

## 2. Hợp đồng Health Check hiện tại (`GET /api/v1/health`)

```json
{
  "status": "ok",
  "service": "fitgo-backend",
  "stage": "CV08",
  "rewardUnit": "FitPoints",
  "stack": {
    "runtime": "NestJS + TypeScript",
    "orm": "Prisma ORM",
    "database": "PostgreSQL 16",
    "cache": "Redis 7",
    "edgeAi": "MediaPipe / ML Kit Pose (On-Device)"
  },
  "dbStatus": "connected | offline (graceful-fallback)",
  "redisStatus": "connected | offline (graceful-fallback)",
  "timestamp": "ISO-8601"
}
```

---

## 3. Phạm vi Bàn giao cho CV09 (Database ERD & NestJS APIs)

1. **Mở rộng `backend/prisma/schema.prisma`:**
   - Định nghĩa đủ 8 bảng cốt lõi: `User`, `GymPartner`, `MembershipCode`, `WorkoutSession`, `AiLog`, `Wallet`, `Voucher`, `Redemption`.
   - Ràng buộc `MembershipCode.status` gồm `READY` (`Sẵn sàng (Chưa dùng)`) và `ACTIVATED` (`Đã kích hoạt (Đồng bộ từ API)`).
   - Ràng buộc `Wallet` sử dụng đơn vị `FitPoints`, lưu lịch sử giao dịch và kiểm tra `Daily Cap` (`300 FitPoints/ngày`).
2. **Triển khai các NestJS Modules đã tạo sẵn trong `backend/src/modules/`:**
   - `auth`: `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `PATCH /api/v1/auth/profile` (lưu hồ sơ ACSM + cờ đồng ý Miễn trừ Y khoa SV1).
   - `b2b2c`: `POST /api/v1/b2b2c/codes` (tạo mã từ Web Portal), `GET /api/v1/b2b2c/codes`, `POST /api/v1/b2b2c/redeem` (hội viên nhập mã `FITGOGYM26` kích hoạt `FitGo Premium B2B2C`), `POST /api/v1/b2c/subscribe` (3 gói `79k / 199k / 599k` giả lập).
   - `workouts`: `GET /api/v1/workouts/plan`, `POST /api/v1/workouts/telemetry` (nhận payload JSON từ Edge AI CV10).
   - `wallet`: `GET /api/v1/wallet/me`, `GET /api/v1/wallet/leaderboard/:gymId` (cache Redis).
   - `vouchers`: `GET /api/v1/vouchers` (đủ 3 nhóm đối tác SV2+SV4: `F&B`, `Dinh dưỡng & Siêu thị`, `Đồ tập thể thao`), `POST /api/v1/vouchers/redeem` (trả số dư trước/sau + QR code), `GET /api/v1/vouchers/redemptions` (đồng bộ sang bảng đối soát Web Portal).
3. **Nối API từ Client (`web-portal/` & `mobile-app/`):**
   - `web-portal/src/app/page.tsx` gọi `/api/v1/b2b2c/codes` và `/api/v1/vouchers/redemptions`.
   - `mobile-app/lib/services/api_client.dart` thay thế state giả lập trong `FitGoStateStore` bằng API calls thật.

---

## 4. Hợp đồng Giao diện Edge AI cho CV10 (MediaPipe / ML Kit)

- **Nguyên tắc bất biến:** Video camera **tuyệt đối không** rời thiết bị (`Luật 91/2025/QH15` & `NĐ 356/2025/NĐ-CP`).
- **Tích hợp tại:** `mobile-app/lib/screens/ai_pose_screen.dart` (chuyển cờ `isSimulationMode = false` sang `Camera AI Thực`, thay `CustomPaint` mô phỏng bằng Camera preview + MediaPipe/ML Kit 33 landmarks).
- **Telemetry JSON gửi về `POST /api/v1/workouts/telemetry`:**
  ```json
  {
    "exercise": "BODYWEIGHT_SQUAT",
    "reps": 12,
    "accuracy": 96.0,
    "posture_errors": ["HIP_TOO_HIGH_REP_4"],
    "duration_sec": 48
  }
  ```

---

## 5. Ghi chú Môi trường tại Thời điểm Kết thúc CV08

- **Flutter SDK:** Đã cài đặt bản stable (`3.50.1`, Dart `3.14.0`) tại `C:\src\flutter` và thêm vào User `PATH`.
- **Docker Daemon:** Tại phiên kiểm tra CV08, Docker Desktop chưa bật daemon nên healthcheck DB/Redis trả về `offline (graceful-fallback)`. Ở đầu CV09 cần khởi động Docker Desktop và chạy `docker compose up -d` trước khi `npx prisma migrate dev`.
- **Thư mục `BTL/Docs/`:** Được bảo toàn nguyên vẹn 100%, không chỉnh sửa hoặc xóa bất kỳ tệp nào.
