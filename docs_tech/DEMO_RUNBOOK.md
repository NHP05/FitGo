# FitGo — Sổ tay Vận hành Live Demo (05/12/2026)

> **Phạm vi:** Hướng dẫn vận hành cả bản **Production công khai trên Vercel (HTTPS)** và bản **Local 1 chạm trên Windows**, trình tự chuyển đổi mượt mà giữa **Mobile App** và **Web Portal B2B**, khôi phục dữ liệu mẫu và xử lý sự cố tức thời trong buổi thuyết trình môn Thương mại Điện tử (`CO3027` — Nhóm G4).
>
> **Link Production công khai (Vercel `sin1` + Neon Postgres):**
> - **Mobile App (B2C):** https://fitgo-app.vercel.app
> - **Web Portal (B2B):** https://fitgo-portal.vercel.app
> - **Backend API / Swagger Docs:** https://fitgo-api-ten.vercel.app/api/docs *(Health: https://fitgo-api-ten.vercel.app/api/v1/health)*

---

## 1. Checklist Chuẩn bị Trước Giờ Thuyết trình (T-15 phút)

1. **Mở Docker Desktop** và đợi biểu tượng cá voi báo trạng thái `Engine running`.
2. **Chạy khởi động 1 chạm:**
   - Nếu vừa kéo code mới hoặc chưa build lần nào: bấm đúp **`start-demo.bat`** (mất khoảng 1–2 phút để biên dịch sạch Backend + Next.js + Flutter Web).
   - Nếu máy đã build sẵn từ buổi tổng duyệt: bấm đúp **`start-demo-fast.bat`** (sẵn sàng sau ~10 giây).
3. **Xác nhận 3 tab trình duyệt tự mở:**
   - **Mobile App (Hội viên):** `http://localhost:3001`
   - **Web Portal B2B (Phòng Gym):** `http://localhost:3000`
   - **Swagger API Docs (Dự phòng khi giảng viên hỏi API):** `http://localhost:4000/api/docs`
4. **Bấm nút `Reset Demo`** (góc trên bên phải thanh header Mobile App hoặc Web Portal) trước khi bắt đầu trình diễn để đảm bảo:
   - Hội viên `member@fitgo.vn` về đúng trạng thái sạch: **`1.250 FitPoints`**, hạng **`FREE`**, chuỗi **`5 ngày`**.
   - Mã B2B2C **`FITGOGYM26`** ở trạng thái **`AVAILABLE`** (chưa kích hoạt).
   - Danh mục **8 E-Voucher** thuộc đủ 3 nhóm (F&B, Dinh dưỡng & Bán lẻ, Thời trang Thể thao) sẵn sàng.
5. **Kiểm tra độ phân giải màn hình chiếu:** Giao diện đã được tối ưu hiển thị trọn khung (không cắt Bottom Nav, không vỡ header) trên cả **`1440×900`** và **`1366×768`**.

---

## 2. Bộ Script Khởi chạy & Dừng Demo 1 Chạm

| File | Lệnh tương đương | Ghi chú vận hành |
| :--- | :--- | :--- |
| **`start-demo.bat`** | `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1` | Tự dọn tiến trình cũ, bật PostgreSQL 16 + Redis 7, tạo `backend/.env` nếu thiếu, chạy `prisma migrate deploy` + `db seed`, build sạch 3 dự án, khởi chạy 3 dịch vụ nền, healthcheck `200 OK`, mở Chrome. |
| **`start-demo-fast.bat`** | `powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1 -Fast` | Bỏ qua bước build lại nếu đã có `backend/dist`, `web-portal/.next`, `mobile-app/build/web`. Tự động kiểm tra và bật lại dịch vụ trong ~10 giây. |
| **`stop-demo.bat`** | `powershell -ExecutionPolicy Bypass -File scripts/stop-demo.ps1` | Dừng sạch tiến trình Node/Next/Flutter static server trên các cổng `4000`, `3000`, `3001` theo `.demo-pids.json` + kiểm tra cổng hệ thống, giữ nguyên container Docker. |

- **Vị trí Log chẩn đoán (không push lên Git):**
  - `logs/backend.out.log` / `logs/backend.err.log`
  - `logs/web-portal.out.log` / `logs/web-portal.err.log`
  - `logs/mobile-web.out.log` / `logs/mobile-web.err.log`

---

## 3. Tài khoản & Dữ liệu Mẫu

| Vai trò | Email | Mật khẩu | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Hội viên (`MEMBER`)** | `member@fitgo.vn` | `FitGo@2026` | Mặc định tự đăng nhập nhanh trên Mobile App (`1.250 FitPoints`, `FREE`). |
| **Đối tác Gym (`GYM_PARTNER`)** | `partner@fitgymq10.vn` | `FitGo@2026` | Có nút **Đăng nhập nhanh FitGym Q.10 (Demo)** trên trang đăng nhập Web Portal. |
| **Mã B2B2C mẫu** | `FITGOGYM26` | — | Cấp bởi `FitGym Q.10`, tặng ngay `+100 FitPoints` và mở gói `PREMIUM_B2B` khi kích hoạt. |

---

## 4. Kịch bản Chuyển Qua Lại Giữa Mobile App (`:3001`) và Web Portal (`:3000`)

### Chặng 1 — Cấp mã & Kích hoạt B2B2C (2 phút)
1. Mở tab **Web Portal B2B (`:3000`)** → bấm **`Đăng nhập nhanh FitGym Q.10 (Demo)`**.
2. Chỉ vào 4 thẻ KPI tổng quan và bảng **Quản lý mã thành viên B2B2C** đang có mã **`FITGOGYM26`** ở trạng thái `AVAILABLE` (có thể bấm **Tạo thêm mã** để minh họa cấp mã mới tức thì).
3. Chuyển sang tab **Mobile App (`:3001`)** (hoặc bấm nút **`Mở Mobile App`** trên thanh header) tại **Tab 1 (`Kích hoạt`)**:
   - Chỉ ra thẻ **Miễn trừ Y khoa & Cam kết Edge AI** (chạm để mở hộp thoại giải thích 100% xử lý trên thiết bị).
   - Nhập `FITGOGYM26` → bấm **`Kích hoạt`** → Hội viên nâng lên **`PREMIUM_B2B`** và ví tăng ngay từ `1.250` lên **`1.350 FitPoints`** (`+100 FitPoints`).
4. Quay lại **Web Portal (`:3000`)** → bấm **`Làm mới`** → mã `FITGOGYM26` lập tức chuyển sang **`ACTIVATED`**, KPI **Hội viên kích hoạt** tăng realtime.

### Chặng 2 — Cá nhân hóa & Lộ trình tập (1.5 phút)
1. Trên **Mobile App (`:3001`)**, bấm **`Đi tới Lộ trình tập hôm nay`** (hoặc chọn **Tab 2 — `Lộ trình`**).
2. Trình bày thẻ **Chuỗi tập luyện (Streak)**, mục tiêu ngày và thanh trần chống gian lận (`500 FitPoints/ngày`).
3. Bấm nút cam **`Tập AI ngay`** để chuyển thẳng vào phòng tập AI.

### Chặng 3 — Chấm điểm Tư thế Edge AI MediaPipe 33 Landmarks (3 phút)
1. Tại **Tab 3 (`AI Pose`)**, giới thiệu 3 chế độ nguồn đầu vào gọn trên 1 thanh điều khiển:
   - **`Camera AI`**: Dùng Webcam thật + MediaPipe Pose Landmarker (33 điểm khớp) chạy hoàn toàn trên trình duyệt (100% on-device, không tải video lên server).
   - **`Video Mẫu`**: Dùng video bài tập có sẵn qua đúng pipeline MediaPipe thật nếu máy chiếu/phòng họp không tiện quay người thật.
   - **`Mô phỏng`**: Dự phòng an toàn 100% khi không có webcam hoặc cần tua nhanh số rep.
2. Thực hiện hoàn thành buổi tập → Backend ghi nhận JSON telemetry (`Workout_Session` + `AI_Log`), tính thưởng `x2 FitPoints` cho hội viên Premium và cộng điểm vào ví.

### Chặng 4 — Dinh dưỡng & Cộng đồng (1 phút)
1. Chuyển sang **Tab 4 (`Dinh dưỡng`)**:
   - Xem gợi ý thực đơn theo mức calo mục tiêu (`1.950 kcal`), cộng nước uống nhanh.
   - Xem **Bảng xếp hạng tuần** đồng bộ dữ liệu thật từ Backend.

### Chặng 5 — Đổi E-Voucher Đa ngành & Đối soát Partner B2B (2.5 phút)
1. Chuyển sang **Tab 5 (`Đổi quà`)**:
   - Lọc theo 3 nhóm ngành: **F&B** (`Phúc Long`, `Jollibee`, `Lotteria`, `FreshBowl Healthy`), **Dinh dưỡng & Bán lẻ** (`WheyStore VN`, `Co.opmart`, `WinMart`), **Thời trang Thể thao** (`Coolmate Active`).
   - Bấm **`Đổi ngay`** trên một voucher → hiện hộp thoại xem trước số dư **Trước khi đổi → Sau khi đổi** → xác nhận đổi thành công, nhận **mã E-Voucher** ngay lập tức.
2. Quay sang **Web Portal B2B (`:3000`)** → bấm **`Làm mới`** → bảng **Đối soát E-Voucher** hiển thị ngay giao dịch vừa đổi từ Mobile App (hỗ trợ lọc trạng thái & xuất báo cáo đối soát).

---

## 4A. Đối chiếu Thiết kế High-Fi UI ↔ Low-Fi Wireframe (Tuỳ chọn khi Giảng viên hỏi Chương 3)

- **Trạng thái mặc định:** Cả **Mobile App (`:3001`)** và **Web Portal B2B (`:3000`)** luôn khởi động ở **`Chế độ: High-Fi UI`** để phục vụ kịch bản thuyết trình thương mại điện tử mượt mà nhất.
- **Cách bật đối chiếu Wireframe:**
  1. Bấm nút **`Chế độ: High-Fi UI`** trên thanh top bar của Web Portal (`:3000`) hoặc Mobile App (`:3001`) để chuyển sang **`Chế độ: Low-Fi Wireframe`** (hiển thị khung xương bố cục đơn sắc, viền nét đứt, font Monospace và khử màu nhận diện).
  2. **Đồng bộ chéo tự động:** Khi đang bật Low-Fi trên `:3000` và bấm **`Mở Mobile App`** (hoặc ngược lại từ `:3001` bấm **`Mở Web Portal`**), URL đích tự động nối tham số `?mode=lowfi` để mở thẳng giao diện Wireframe đồng bộ cả hai màn hình.
  3. Bấm lại nút **`Chế độ: Low-Fi Wireframe`** để quay về **`High-Fi UI`** tức thì.

---

## 5. Xử lý Sự cố Nhanh (Troubleshooting)

| Tình huống | Cách xử lý trong < 30 giây |
| :--- | :--- |
| **Docker chưa chạy** (`docker info` báo lỗi) | Mở ứng dụng **Docker Desktop**, chờ icon chuyển xanh (~20s), rồi chạy lại `start-demo-fast.bat`. |
| **Cổng `4000`/`3000`/`3001` báo bận** | Chạy `stop-demo.bat` rồi chạy lại `start-demo-fast.bat` (`start-demo.ps1` cũng tự gọi `stop-demo.ps1` ở đầu). |
| **Máy thuyết trình không có Webcam / bị từ chối quyền Camera** | Ngay tại **Tab 3 (`AI Pose`)**, chuyển chế độ từ `Camera AI` sang **`Video Mẫu`** (vẫn chạy MediaPipe thật) hoặc **`Mô phỏng`** — toàn bộ luồng cộng điểm FitPoints và lưu Backend vẫn hoạt động 100%. |
| **Dữ liệu bị thay đổi sau lượt test trước** | Bấm nút **`Reset Demo`** ở góc trên bên phải Mobile App hoặc Web Portal (hoặc gọi `POST http://localhost:4000/api/v1/demo/reset`). |
| **Trình duyệt lưu cache giao diện cũ** | Nhấn `Ctrl + Shift + R` (Hard Reload). Static server `serve-mobile-web.mjs` đã đặt `Cache-Control: no-store` cho `index.html` và `flutter_bootstrap.js`. |
| **Flutter chưa có trong `PATH` của Windows** | `scripts/start-demo.ps1` tự động ưu tiên tìm `C:\src\flutter\bin\flutter.bat`; nếu cài ở thư mục khác, đặt biến môi trường `FLUTTER_BIN` hoặc thêm vào `PATH`. |
| **Cần xem nguyên nhân 1 dịch vụ không lên** | Mở file `logs/backend.err.log`, `logs/web-portal.err.log` hoặc `logs/mobile-web.err.log`. |
