# Handoff & Readiness Guide: FitGo CV11 (Live Demo 05/12/2026)

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (Môn Thương mại Điện tử CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)  
> **Trạng thái:** ✅ **SẴN SÀNG LIVE DEMO (CV08 + CV09 + CV10 + CV11 HOÀN TẤT 100%)**  
> **Cập nhật lần cuối:** 04/12/2026

---

## 1. Tổng hợp Kết quả Nghiệm thu Kỹ thuật CV11

Toàn bộ luồng thương mại điện tử giữa **Next.js Partner Portal (`http://localhost:3000`)**, **Flutter Mobile App Web Target (`http://localhost:3001`)**, và **NestJS Backend (`http://localhost:4000`) + PostgreSQL 16 + Redis 7** đã được kiểm chứng End-to-End bằng Chrome thật qua Chrome DevTools Protocol (CDP) và bộ test tự động:

### 1.1. Kiểm thử Tự động Sau Chỉnh sửa Cuối cùng
| Thành phần | Lệnh kiểm tra | Kết quả thực tế |
| :--- | :--- | :--- |
| **Backend (`backend/`)** | `npm run build && npm test && npm run test:e2e` | **Build 0 lỗi**, **1/1 unit test pass** (Redis graceful fallback), **14/14 PostgreSQL E2E tests pass** |
| **Web Portal (`web-portal/`)** | `npx tsc --noEmit && npm run build` | **0 lỗi TypeScript**, Next.js production build thành công |
| **Mobile App (`mobile-app/`)** | `flutter analyze && flutter test && flutter build web --release` | **No issues found!**, **18/18 tests pass** (`ai_pose_engine_test.dart`, `state_store_contract_test.dart`, `widget_test.dart`), release build sạch |

### 1.2. Kiểm chứng Cross-App Chrome CDP Thực tế (`E2E-1` → `E2E-8`)

| Kịch bản | Phạm vi & Endpoint thực tế | Kết quả HTTP & Đồng bộ đo được | Trạng thái |
| :--- | :--- | :--- | :---: |
| **E2E-1** | Khởi động đồng thời `:3000` & `:3001` kết nối `:4000`, `POST /api/v1/demo/reset` | Mobile hiển thị `API :4000 Kết nối` và số dư seed `1250 FitPoints` | ✅ PASS |
| **E2E-2** | RBAC trên Partner Portal: nhập tài khoản `MEMBER` (`member@fitgo.vn`) → bị chặn; bấm đăng nhập nhanh `partner@fitgymq10.vn` | Cảnh báo RBAC hiển thị đúng vai trò bị chặn; `POST /api/v1/auth/login` trả `200 OK`, nạp Dashboard & danh sách | ✅ PASS |
| **E2E-3** | Cấp mã B2B2C trên `:3000` (`POST /api/v1/portal/codes`) → nhập mã sai `INVALID-999` → nhập mã mới tạo → thử dùng lại mã → refresh Portal | Tạo mã `FG-FITGY-1D46` (`201 Created`); mã sai trả `404`; kích hoạt thành công `200 OK`; dùng lại trả `409 Conflict`; Portal cập nhật trạng thái kích hoạt bởi `Nguyễn Minh Khôi` | ✅ PASS |
| **E2E-4** | Đăng ký hội viên mới trên `:3001` (`POST /api/v1/auth/register`) & Checkout B2C MoMo giả lập (`POST /api/v1/subscriptions/checkout-mock`) | Đăng ký `201 Created`; thanh toán gói `79.000đ/tháng` trả `201 Created` (`orderCode: FG-B2C-E136602D`, hạng `PREMIUM_B2C`) | ✅ PASS |
| **E2E-5** | Tab 2 `Hồ sơ nhanh`: lưu lộ trình qua `PATCH /api/v1/auth/profile` | `200 OK`; badge Tab 2 chuyển từ `Lịch mẫu tân thủ` sang `Lịch cá nhân hóa` | ✅ PASS |
| **E2E-6** | Đổi về `member@fitgo.vn`, tập AI Pose & nộp telemetry `POST /api/v1/workouts/sessions`, kiểm tra Tab 4 `BXH Kỷ Luật` | `201 Created`, payload chỉ **`229 bytes`** JSON thuần telemetry (`0 KB` video/ảnh); BXH hiển thị `Nguyễn Minh Khôi` | ✅ PASS |
| **E2E-7** | Tab 5 Reward Hub đủ 3 nhóm (`F&B`, `Dinh dưỡng & Siêu thị`, `Đồ tập thể thao`), `POST /api/v1/vouchers/:id/preview` (Hủy giữ nguyên số dư) → `POST /api/v1/vouchers/:id/redeem` → Túi quà QR → Đối soát Portal `:3000` | Preview `200 OK` (`1430 → 1030 FitPoints`); Redeem `201 Created` (mã `FG-PH-4F5E0AF3`); hiển thị trong `Túi quà` và đồng bộ lên bảng đối soát Web Portal `:3000` | ✅ PASS |
| **E2E-8** | Kiểm tra Console/Runtime Errors, Accessibility (`lang="vi"`, nhãn input, horizontal overflow `1280px` & `390px`) & nút `Reset Demo` | `0` runtime/console errors trên cả 2 tab, `0` unexpected network errors, `orphanedInputs: 0`, `overflowX: false` (desktop & `390px`), sau `POST /api/v1/demo/reset` (`200 OK`) PostgreSQL khôi phục về `1250 FitPoints` (`dailyEarned: 0`) | ✅ PASS |

---

## 2. Checklist Khởi động Pre-Flight Trước Giờ Thuyết trình (05/12/2026)

Mở 4 terminal (PowerShell / Bash) theo thứ tự sau:

```powershell
# Terminal 1 — Hạ tầng PostgreSQL 16 & Redis 7
docker compose up -d

# Terminal 2 — NestJS Backend API (:4000) & khôi phục seed chuẩn
cd backend
npm run start:prod
# (Hoặc kiểm tra nhanh: Invoke-RestMethod http://localhost:4000/api/v1/health)

# Terminal 3 — Next.js Partner Portal B2B (:3000)
cd web-portal
npm run start

# Terminal 4 — Flutter Mobile App Web Target (:3001)
cd mobile-app
flutter run -d chrome --web-port=3001
```

- **Swagger UI kiểm tra API trực tiếp:** `http://localhost:4000/api/docs`
- **Tài khoản Demo chuẩn:**
  - Hội viên (`MEMBER`): `member@fitgo.vn` / `FitGo@2026` (`1.250 FitPoints`, `FITGOGYM26` sẵn sàng)
  - Đối tác phòng gym (`GYM_PARTNER`): `partner@fitgymq10.vn` / `FitGo@2026` (`FitGym Q.10`)
- **Reset 1 chạm trước khi lên sân khấu:** Bấm nút **`Reset Demo`** ở thanh trên cùng của Mobile App (`:3001`) hoặc Web Portal (`:3000`), hoặc gọi `POST http://localhost:4000/api/v1/demo/reset` để khôi phục sạch về `1.250 FitPoints`, `FITGOGYM26 = AVAILABLE`.

---

## 3. Kịch bản Live Demo 15 Phút (Ngày 05/12/2026)

| Mốc thời gian | Phân đoạn | Thao tác thực tế trên Màn hình (`:3000` & `:3001`) | Điểm nhấn ghi điểm với Giảng viên |
| :---: | :--- | :--- | :--- |
| **00:00 – 02:00** | **Bối cảnh & Đặt vấn đề** | Mở song song Web Portal (`:3000`) & Mobile App (`:3001`), chỉ badge `API :4000 Kết nối` + `PostgreSQL` + `Redis`. | Giải quyết 2 nỗi đau: người mới bỏ tập tuần đầu & phòng gym vừa/nhỏ khó giữ chân hội viên. |
| **02:00 – 05:00** | **Luồng B2B2C & B2C** | 1) Trên Portal (`:3000`), đăng nhập nhanh `FitGym Q.10`, bấm **`Tạo mã kích hoạt B2B2C mới`** → **`Sao chép`**.<br>2) Trên Mobile Tab 1 (`Kích hoạt`), dán mã (hoặc bấm chip `FITGOGYM26`), bấm **`Kích hoạt`** → nhận `+100 FitPoints` & mở khóa `PREMIUM_B2B2C` (`×2` điểm).<br>3) Quay lại Portal xem mã đổi trạng thái sang `Đã kích hoạt` + KPI tăng.<br>4) Chỉ nhanh khối `Gói B2C Trực tiếp (79k/199k/599k)` với MoMo/ZaloPay/VNPAY & thẻ `Miễn trừ Y khoa`. | Chứng minh doanh thu B2B2C + B2C nối DB PostgreSQL thật theo thời gian thực. |
| **05:00 – 06:30** | **Onboarding & Lộ trình ACSM** | Sang Tab 2 (`Lộ trình`), chỉ badge `Lịch mẫu tân thủ` (tránh bỏ cuộc do khảo sát dài) → bấm **`Hồ sơ nhanh`** → lưu mục tiêu → chuyển tức thì thành `Lịch cá nhân hóa`. | Giải quyết UX tân thủ dựa trên khuyến nghị công khai ACSM. |
| **06:30 – 10:30** | **Điểm nhấn AI Pose Edge AI** | Bấm vào bài `Bodyweight Squat` → mở Tab 3 (`AI Pose`).<br>1) Cho thấy 3 chế độ minh bạch: `Camera AI` / `Video Mẫu AI` / `Mô phỏng`.<br>2) Bật Camera (hoặc Video mẫu `.mp4`) → khung xương MediaPipe 33 điểm khớp chạy mượt `~60 FPS`, `< 15 ms`, xương đổi Xanh (`#10B981`) ↔ Cam (`#F97316`), lời nhắc Brand Voice đặt phía trên thông số góc.<br>3) Bấm **`Hoàn thành & Lưu buổi tập`** → mở Network tab F12 chứng minh payload chỉ ~`230–260 bytes` JSON, **`0 KB` video gửi lên server**. | Điểm nhấn kỹ thuật & pháp lý (`Luật 91/2025/QH15`): Edge AI cục bộ 100%, không xâm phạm dữ liệu hình ảnh. |
| **10:30 – 13:30** | **BXH, Reward Hub & Đối soát** | 1) Lướt Tab 4 (`Dinh dưỡng`) cho xem thực đơn Việt + `BXH Kỷ Luật` cập nhật điểm.<br>2) Sang Tab 5 (`Đổi quà`), lọc 3 nhóm (`Phúc Long`, `WheyStore VN / Co.opmart`, `Coolmate Active`) → đổi voucher Phúc Long → xem modal `Số dư trước → Số dư sau` → hiện mã QR trong **`Túi quà`**.<br>3) Chuyển sang Web Portal (`:3000`), bảng **Đối soát E-Voucher Thời gian thực** lập tức hiện giao dịch mới kèm hoa hồng. | Khép kín vòng lặp thương mại điện tử đa bên (Gym ↔ Hội viên ↔ Nhãn hàng). |
| **13:30 – 15:00** | **Reset Demo & Dự phòng Rớt mạng** | Bấm **`Reset Demo`** trả ví về `1.250 FitPoints`. Giới thiệu ngắn chế độ fallback (nếu Backend `:4000` mất kết nối, banner `Backend Offline — Chế độ Dự phòng` tự bật để app không sập). | Chứng minh độ tin cậy cao trong mọi tình huống demo. |

### Kịch bản Quay Video Dự phòng (`3 – 4 phút`)
1. `00:00 – 00:35`: Giới thiệu tổng quan 2 màn hình Portal (`:3000`) + Mobile (`:3001`) + Swagger (`/api/docs`).
2. `00:35 – 01:25`: Tạo mã B2B2C trên Portal → kích hoạt trên Mobile (`200 OK`) → cập nhật trạng thái trên Portal.
3. `01:25 – 02:35`: Chạy AI Pose MediaPipe 33 điểm khớp (`Camera AI` / `Video Mẫu AI`), hiển thị badge FPS/ms, hoàn thành set tập và mở DevTools Network chứng minh `201 Created` với `0 KB` video.
4. `02:35 – 03:25`: Đổi E-Voucher trên Reward Hub (`Preview` → `Redeem` → `QR Code` → `Túi quà`) → đối soát ngay trên Portal (`:3000`).
5. `03:25 – 03:45`: Bấm `Reset Demo` đưa hệ thống về `1.250 FitPoints` và kết thúc.
