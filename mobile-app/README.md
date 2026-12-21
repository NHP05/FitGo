# FitGo Mobile App (Flutter — Android / iOS / Web)

Ứng dụng hội viên B2C của hệ thống **FitGo** (*“Tập có kỷ luật – Nhận quà mỗi ngày”*), hỗ trợ chạy đa nền tảng và bản trình diễn **Flutter Web** có tích hợp **MediaPipe Pose Landmarker (33 điểm mốc)** xử lý 100% trên thiết bị (Edge AI).

- **Live Web App (HTTPS):** https://fitgo-app.vercel.app

## Cấu trúc Mã nguồn chính

```text
mobile-app/
├── lib/
│   ├── ai/                  # Bộ phân tích góc khớp & đếm rep cho 12 bài tập (4 nhóm cơ) + Telemetry Tracker
│   ├── data/                # Dữ liệu khởi tạo chuẩn (12 bài tập, 8 món Việt, 8 E-Voucher, 7 mục tiêu)
│   ├── models/              # Kiểu dữ liệu đồng bộ 1:1 với NestJS RESTful API
│   ├── screens/             # 5 màn hình chính (Home, AI Pose, Dinh dưỡng, Đổi quà, Tài khoản) + Nâng cấp
│   ├── services/            # FitGoApiClient (hỗ trợ --dart-define) & FitGoStateStore
│   ├── theme/               # Design System FitGo (#10B981, #0F172A, #F97316, Montserrat & Inter)
│   └── widgets/             # FitGoLogoMark, AuthModal, WireframePrimitives (High-Fi ↔ Low-Fi)
├── web/
│   ├── mediapipe/           # MediaPipe Pose Landmarker JS bridge, .wasm & pose_landmarker_lite.task
│   ├── assets/videos/       # Video mẫu hướng dẫn tập luyện (squat.mp4)
│   └── vercel.json          # Cấu hình SPA rewrite & MIME chuẩn cho .wasm/.task/.mp4 trên Vercel
└── test/                    # 21 Unit & Widget tests (12 AI Analyzers, Mifflin-St Jeor, State Store, UI Shell)
```

## Lệnh Chạy & Kiểm thử

```bash
# Cài gói phụ thuộc & kiểm tra phân tích tĩnh + 21 bài test
flutter pub get
flutter analyze
flutter test

# Chạy local (mặc định nối http://localhost:4000/api/v1 và http://localhost:3000)
flutter run -d chrome --web-port=3001

# Build bản Production cho Vercel HTTPS
flutter build web --release \
  --dart-define=FITGO_API_URL=https://fitgo-api-ten.vercel.app/api/v1 \
  --dart-define=FITGO_PORTAL_URL=https://fitgo-portal.vercel.app
```
