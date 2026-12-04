# FitGo (CO3027) — Đặc tả Kỹ thuật Edge AI Pose Estimation (CV10)

> **Dự án:** FitGo — *"Tập có kỷ luật – Nhận quà mỗi ngày"* (CO3027 — Nhóm G4, ĐH Bách Khoa TP.HCM)  
> **Mục tiêu tài liệu:** Cung cấp kiến trúc kỹ thuật, công thức sinh cơ học 4 bài tập, cơ chế chống nhiễu/chống rò rỉ bộ nhớ và số đo thực nghiệm phục vụ trực tiếp cho **Mục 4.2.1 & Mục 4.3 (Chương 4)** và kiểm thử nghiệm thu (`CV10`).

---

## 1. Kiến trúc Edge AI 2 Tầng (Client-Side, Offline-First)

Để vừa đảm bảo trình diễn mượt trên **Flutter Web (`http://localhost:3001`)** vừa giữ khả năng tái sử dụng cho **Android/iOS (Google ML Kit)** và kiểm thử tự động bằng `flutter test`, module AI Pose được tách làm 2 tầng độc lập:

1. **Tầng Nhận diện Khung hình trên Trình duyệt (`mobile-app/web/mediapipe/`):**
   - Sử dụng `@mediapipe/tasks-vision@1.3.0` (`PoseLandmarker`, `runningMode: 'VIDEO'`, `numPoses: 1`) trích xuất **33 điểm mốc cơ thể (33 landmarks)** thời gian thực ngay trên thiết bị người dùng.
   - **Offline-First Asset Bundling:** Đóng gói cục bộ `vision_bundle.mjs`, bộ thư viện `wasm/*` (`vision_wasm_internal.*`, `vision_wasm_module_internal.*`) và mô hình `pose_landmarker_lite.task` (~5,78 MB) tại `mobile-app/web/mediapipe/`. Trình duyệt nạp 100% tài nguyên từ local (chỉ fallback CDN nếu file local bị thiếu), đảm bảo hoạt động ổn định ngay cả khi phòng học mất Wi-Fi.
   - **Delegate Tự động:** Ưu tiên `GPU` (WebGL) và tự động fallback sang `CPU` nếu thiết bị không hỗ trợ WebGL.
   - **Render Canvas Overlay:** Vẽ khung xương trên `<canvas>` giữ đúng tỷ lệ khung hình video (lật gương tự động khi dùng Webcam trước, không lật khi phát Video mẫu). Đoạn xương đạt chuẩn hiển thị màu `#10B981` (Emerald Green); đoạn xương vi phạm góc kỹ thuật đổi ngay sang `#F97316` (Energetic Orange).
2. **Tầng Sinh cơ học Thuần Dart (`mobile-app/lib/ai/`):**
   - Tách biệt khỏi `dart:js_interop` / `package:web` thông qua conditional import (`pose_bridge.dart` → `pose_bridge_web.dart` | `pose_bridge_stub.dart`).
   - Gồm 4 module thuần Dart: `pose_landmark.dart`, `angle_math.dart`, `exercise_analyzers.dart`, `workout_session_tracker.dart`.

---

## 2. Công thức Góc khớp, Làm mượt Tín hiệu & Ngưỡng 4 Bài tập

### 2.1. Toán học Góc khớp & Chọn bên Camera
- **Góc 3 điểm $(A, B, C)$ tại đỉnh khớp $B$:**
  $$\theta = \arccos\left(\operatorname{clamp}\left(\frac{\overrightarrow{BA} \cdot \overrightarrow{BC}}{\|\overrightarrow{BA}\|\,\|\overrightarrow{BC}\|}, -1, 1\right)\right) \cdot \frac{180}{\pi} \in [0^\circ, 180^\circ]$$
- **Độ nghiêng thân trên (Torso Tilt):** Góc giữa vector $\overrightarrow{Hip \rightarrow Shoulder}$ và trục thẳng đứng hướng lên $(0, -1)$.
- **Chọn bên theo `visibility` (`selectBestSide`):** Khi người tập đứng nghiêng $45^\circ\text{–}90^\circ$ theo hướng dẫn góc máy, thuật toán tự động tính trung bình `visibility` của chuỗi khớp trái và phải, chọn bên rõ hơn để tránh nhiễu từ bên bị che khuất. Nếu trung bình `visibility < 0.50`, phát cảnh báo `LOW_VISIBILITY` và tạm ngưng đếm.

### 2.2. Bộ lọc EMA, Hysteresis & Min-Rep Debounce
- **Làm mượt EMA (Exponential Moving Average):** $\hat{\theta}_t = \alpha \cdot \theta_t + (1 - \alpha) \cdot \hat{\theta}_{t-1}$ với $\alpha = 0.40$ ($\alpha = 0.45$ cho khuỷu tay Push-up, $\alpha = 0.38$ cho thân Plank) để triệt tiêu rung nhiễu từng frame.
- **State Machine có Hysteresis:** Ngưỡng vào trạng thái xuống (`< 145°`) và ngưỡng xác nhận đứng lên (`> 155°`) tách biệt nhau một vùng đệm $10^\circ$, tránh nhảy trạng thái liên tục quanh biên.
- **Min-Rep Debounce:** Khoảng cách tối thiểu giữa 2 rep hợp lệ là **`600 ms`** (`minRepIntervalMs = 600`) để chặn rung lắc nhiễu.

### 2.3. Bảng Ngưỡng Chấm điểm 4 Bài tập (Khớp DB CV09)

| Mã bài tập (`exerciseCode`) | Khớp đo chính | Chu kỳ / Cơ chế đếm | Mã lỗi tư thế (`postureErrors`) & Ngưỡng bắt lỗi |
| :--- | :--- | :--- | :--- |
| **`SQUAT`** | Gối (`23-25-27` / `24-26-28`) & Lưng (`11-23-25` / `12-24-26`) | `STANDING (>155°)` → `DESCENDING (<145°)` → `BOTTOM (≤100°)` → `STANDING (>155°)` (`+1 rep`) | `BACK_LEAN_FORWARD` (`backAngle < 135°` hoặc `torsoTilt > 45°` khi hạ); `SHALLOW_SQUAT` (xuống `< 135°` rồi đứng lên mà chưa chạm `≤ 100°`) |
| **`PUSHUP`** | Khuỷu tay (`11-13-15` / `12-14-16`) & Thân (`11-23-27`) | `TOP (>155°)` → `DESCENDING (<145°)` → `BOTTOM (≤98°)` → `TOP (>155°)` (`+1 rep`) | `HIP_SAG_OR_PIKE` (`bodyAngle < 155°`); `SHALLOW_PUSHUP` (xuống `< 135°` nhưng chưa chạm `≤ 98°`) |
| **`PLANK`** | Thân (`11-23-27` / `12-24-28`) & Phương ngang | **Hold Timer:** cộng giây tích lũy khi nằm ngang (`|dx| > 0.85|dy|`) và `158° ≤ bodyAngle ≤ 185°` | `HIP_SAG_OR_PIKE` (`bodyAngle < 158°` → tạm dừng đếm); `NOT_HORIZONTAL` (chưa vào tư thế nằm ngang) |
| **`LUNGE`** | Gối trước (`min`), Gối sau (`max`) & Nghiêng thân | `STANDING (cả 2 >155°)` → `BOTTOM (trước ≤105°, sau ≤115°)` → `STANDING` (`+1 rep`) | `TORSO_LEAN_FORWARD` (`torsoTilt > 25°`); `SHALLOW_LUNGE` (gối trước `< 135°` nhưng chưa đạt đáy) |

---

## 3. Chiến lược Live Demo 3 Chế độ & Tuân thủ Pháp lý (SV1, SV3, SV4)

- **3 Chế độ minh bạch:**
  1. **Camera AI Thực (Chính):** Webcam thật + MediaPipe 33 điểm khớp, hiển thị badge `MediaPipe Edge AI • XX FPS • XX ms`.
  2. **Video Mẫu AI Thực (Dự phòng chuyên nghiệp):** Chọn file `.mp4`/`.webm` từ máy tính, chạy MediaPipe Pose Landmarker thật vẽ khung xương, đếm rep và bắt lỗi trên video.
  3. **Mô phỏng Nhanh (Dự phòng khẩn cấp):** Gắn nhãn rõ `Chế độ Mô phỏng Dự phòng`, tự tính `durationSec = max(elapsedSec, max(10, repCount * 3))` để tuân thủ kiểm tra tính hợp lý vật lý `SEC-05` của Backend CV09.
- **UX & Pháp lý:** Đặt khung lời nhắc Brand Voice **phía trên** thông số góc khớp (cải tiến `T3`), bổ sung âm thanh phản hồi Web Audio API kèm nút tắt tiếng, hiển thị hướng dẫn đặt máy (`1,5–2m`, nghiêng `45°`) và miễn trừ y khoa/cam kết xử lý cục bộ (`Luật BVDLCN 91/2025/QH15`).

---

## 4. Số đo Thực nghiệm, Chống Rò rỉ Bộ nhớ & Kiểm chứng Network (04/12/2026)

Toàn bộ kết quả dưới đây được đo trực tiếp trên bản build `flutter build web --release` chạy với Chrome thật qua Chrome DevTools Protocol (CDP) và NestJS Backend (`:4000`) + PostgreSQL 16 + Redis 7:

### 4.1. Hiệu năng MediaPipe Edge AI & Tài nguyên Offline
- **Delegate thực thi:** `GPU`
- **Tốc độ khung hình (`fps`):** **`60 FPS`** (`61 FPS` lúc khởi tạo)
- **Độ trễ suy luận (`avgInferenceMs`):** **`9 ms`** (đạt vượt mức chỉ tiêu NFR `< 50 ms`)
- **Nạp tài nguyên Local:** `6/6` request tới `/mediapipe/*` trả **`200 OK`** từ `localhost:3001`, **`0`** request rơi về CDN (`0` lỗi 404/CORS), **`0` lỗi Console / Runtime Exception**.

### 4.2. Kiểm chứng Chống Rò rỉ Bộ nhớ & Vòng đời Camera (`6` chu kỳ chuyển Tab)
Thực hiện lặp 6 lần chu kỳ: bật Camera AI → chuyển sang tab `Lộ trình` (`IndexedStack` kích hoạt `didUpdateWidget` dừng `cancelAnimationFrame`, `track.stop()`, `URL.revokeObjectURL`) → quay lại `AI Pose`:

| Chu kỳ | `activeRafCount` (rời tab) | `activeStreamTrackCount` (rời tab) | `JSHeapUsedSize` (MB) | `JSEventListeners` |
| :---: | :---: | :---: | :---: | :---: |
| 1 | `0` | `0` | `26.61` | `68` |
| 2 | `0` | `0` | `34.60` | `132` |
| 3 | `0` | `0` | `41.91` | `207` |
| 4 | `0` | `0` | `30.02` *(GC thu hồi)* | `96` |
| 5 | `0` | `0` | `35.33` | `171` |
| 6 | `0` | `0` | `32.57` *(GC thu hồi)* | `120` |

### 4.3. Kiểm chứng Quyền riêng tư (`0 KB` Video Upload) & Đồng bộ Ví FitPoints
- **Request:** `POST http://localhost:4000/api/v1/workouts/sessions` → **`201 Created`**
- **Kích thước Payload:** **`253 bytes`** JSON thuần telemetry (`{"title":"Buổi tập Bodyweight Squat cùng AI Pose","durationSec":12,"isSamplePlan":true,"aiLogs":[{"exerciseCode":"SQUAT","repCount":4,"accuracyScore":90.4,"postureErrors":["BACK_LEAN_FORWARD_x1"],"avgInferenceMs":24,"clientPlatform":"simulation"}]}`)
- **Kiểm tra dữ liệu media:** `0` byte chuỗi `data:image/` hay `data:video/` (**`0 KB` video tải lên**).
- **Đồng bộ PostgreSQL (`GET /api/v1/wallet`):** Số dư trước `1.250 FitPoints` → sau buổi tập tăng chính xác lên **`1.290 FitPoints`** (`dailyEarned: 40 / 500`).

### 4.4. Kiểm thử Tự động Flutter (`flutter test` & `flutter analyze`)
- `flutter analyze`: **`No issues found!`**
- `flutter test`: **`11/11` tests passed** (`10` unit tests trong `test/ai_pose_engine_test.dart` phủ `angle_math`, `SquatAnalyzer`, `PushupAnalyzer`, `PlankAnalyzer`, `LungeAnalyzer`, `WorkoutSessionTracker` + `1` widget test `test/widget_test.dart`).
