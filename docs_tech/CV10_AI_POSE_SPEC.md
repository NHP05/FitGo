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

### 2.3. Bảng Ngưỡng Chấm điểm 12 Bài tập thuộc 4 Nhóm cơ (V2 Full Production)

| Nhóm cơ | Mã bài tập (`exerciseCode`) | Cơ chế đếm | Khớp đo chính & Ngưỡng / Lỗi tư thế (`postureErrors`) |
| :--- | :--- | :--- | :--- |
| **Tập chân (`LEG`)** | **`SQUAT`** *(Video `squat.mp4`)* | Reps (`3×12`) | Gối (`≤100°` → `>155°`), Lưng (`BACK_LEAN_FORWARD`, `SHALLOW_SQUAT`) |
| **Tập chân (`LEG`)** | **`LUNGE`** | Reps (`3×10`) | Gối trước (`≤105°`) & Gối sau (`≤115°`), nghiêng thân (`TORSO_LEAN_FORWARD`, `SHALLOW_LUNGE`) |
| **Tập chân (`LEG`)** | **`GLUTE_BRIDGE`** | Reps (`3×15`) | Mở hông nằm ngửa `shoulder–hip–knee` (`≥160°` → `≤128°`), lỗi `LOW_HIP_EXTENSION` |
| **Tập ngực (`CHEST`)** | **`PUSHUP`** | Reps (`3×10`) | Khuỷu tay (`≤98°` → `>155°`) & thân thẳng (`HIP_SAG_OR_PIKE`, `SHALLOW_PUSHUP`) |
| **Tập ngực (`CHEST`)** | **`INCLINE_PUSHUP`** | Reps (`3×12`) | Khuỷu tay (`≤102°` → `>152°`) & độ thẳng thân trên bục (`HIP_SAG_OR_PIKE`) |
| **Tập ngực (`CHEST`)** | **`WIDE_PUSHUP`** | Reps (`3×10`) | Khuỷu tay (`≤100°` → `>152°`) & ổn định lõi (`HIP_SAG_OR_PIKE`) |
| **Tập vai (`SHOULDER`)** | **`PIKE_PUSHUP`** | Reps (`3×10`) | Góc chữ V ngược (`≤145°`, lỗi `HIPS_TOO_LOW`) + khuỷu tay (`≤102°` → `>150°`) |
| **Tập vai (`SHOULDER`)** | **`SHOULDER_TAP`** | Reps (`3×16`) | Khoảng cách cổ tay–vai đối diện luân phiên + kiểm soát lắc hông (`HIP_SWAY`) |
| **Tập vai (`SHOULDER`)** | **`ARM_CIRCLES`** | Hold Seconds (`3×30s`) | Giữ góc dang tay ngang vai (`65°–125°`), lỗi `ARMS_NOT_SHOULDER_LEVEL` |
| **Tập bụng (`CORE`)** | **`PLANK`** | Hold Seconds (`3×45s`) | Nằm ngang + thân thẳng `158°–185°` (`HIP_SAG_OR_PIKE`, `NOT_HORIZONTAL`) |
| **Tập bụng (`CORE`)** | **`CRUNCH`** | Reps (`3×15`) | Gập thân nằm ngửa `shoulder–hip–knee` (`≤95°` → `≥125°`), lỗi `INCOMPLETE_CRUNCH` |
| **Tập bụng (`CORE`)** | **`LEG_RAISE`** | Reps (`3×12`) | Nâng chân `shoulder–hip–ankle` (`≤112°` → `≥152°`), lỗi duỗi gối `KNEES_BENT` |

> **Split-Screen Kéo Thả (V2):** Màn hình AI Pose ẩn thanh điều hướng đáy, chia 2 khung kéo thả mượt (`0%–100%` + 4 preset `Video 100% | 70:30 | 50:50 | Camera 0%`): khung trên phát video thật `assets/videos/squat.mp4` (hoặc hoạt ảnh vector skeleton hướng dẫn tư thế chuẩn cho các bài chưa có `.mp4`), khung dưới chạy Live Camera + MediaPipe 33 landmarks overlay thật.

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
