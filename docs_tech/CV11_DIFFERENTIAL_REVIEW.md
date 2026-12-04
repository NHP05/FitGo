# FitGo (CV11) — Differential Security & Integration Quality Review

> **Phạm vi đánh giá (`70a67f1..HEAD`):** So sánh toàn bộ thay đổi từ mốc nghiệm thu `CV10` (`70a67f1`) đến bản hoàn thiện `CV11` (`HEAD`) trên cả 2 frontend (`web-portal/src/`, `mobile-app/lib/`, `mobile-app/test/`) sau khi nối End-to-End vào Backend `CV09` (`backend/` không thay đổi schema hay phá vỡ hợp đồng API).

---

## 1. Kiến trúc Tích hợp & Quản lý Phiên (Auth / JWT / RBAC)

| Hạng mục | Cơ chế triển khai quan sát được | Vị trí tệp | Đánh giá |
| :--- | :--- | :--- | :---: |
| **Lưu trữ JWT an toàn** | Mobile App lưu `accessToken` thuần trong memory (`FitGoApiClient._accessToken`), xóa sạch khi `logout()` hoặc nhận `401`. Web Portal lưu `PortalSession` trong `window.sessionStorage` (`fitgo_partner_session_v1`) và tự động xóa khi gặp `401`/`403`. | `mobile-app/lib/services/api_client.dart` (`L22-L33`), `web-portal/src/app/page.tsx` (`L31`, `L148-L155`) | ✅ Đạt |
| **Thực thi RBAC Portal** | `loginPartner()` kiểm tra `data.user.role` phải là `GYM_PARTNER` hoặc `ADMIN`; tài khoản `MEMBER` nhận ngay lỗi `403` tiếng Việt rõ ràng. Backend `PortalController` khóa thêm `JwtAuthGuard + RolesGuard` ở server. | `web-portal/src/lib/api.ts` (`L136-L141`), `web-portal/src/components/PartnerLoginView.tsx` | ✅ Đạt |
| **Phân quyền & Gợi ý đăng nhập Mobile** | Khi token hết hạn hoặc chưa đăng nhập (`401`), màn hình Kích hoạt / Đổi quà mở modal `showFitGoAuthDialog` để người dùng đăng nhập/đăng ký qua `POST /auth/login` hoặc `POST /auth/register`. | `mobile-app/lib/widgets/auth_modal.dart`, `mobile-app/lib/screens/activation_screen.dart` (`L53-L55`, `L228-L230`) | ✅ Đạt |

---

## 2. An toàn Giao dịch, Chống Double-Submit & Xử lý Lỗi HTTP

| Rủi ro nghiệp vụ | Biện pháp bảo vệ trong CV11 | Vị trí tệp | Kiểm chứng |
| :--- | :--- | :--- | :--- |
| **Double-submit khi mạng chậm** | Dùng các cờ busy (`isActivatingCode`, `isCheckingOutB2c`, `isRedeemingVoucher`, `isSubmittingWorkout`, `isSavingProfile`, `isResettingDemo` trên Flutter; `isCreatingCode`, `isLoggingIn`, `isResetting` trên Next.js) để vô hiệu hóa nút bấm trong lúc chờ HTTP response, kết hợp với transaction row-lock `FOR UPDATE` của Backend CV09. | `mobile-app/lib/services/fitgo_state_store.dart`, `mobile-app/lib/screens/*.dart`, `web-portal/src/app/page.tsx` | ✅ Đạt |
| **Xử lý mã lỗi HTTP chuẩn xác** | Cả `FitGoApiClient` và `PortalApiError` trích xuất thông điệp lỗi JSON từ NestJS và ánh xạ rõ `400`, `401`, `403`, `404`, `409`, `429`, `timeout (0)`. Không nuốt lỗi âm thầm ở các tác vụ giao dịch (`activate`, `checkout`, `redeem`). | `mobile-app/lib/services/api_client.dart` (`L35-L65`), `web-portal/src/lib/api.ts` (`L42-L63`) | ✅ Đạt (E2E-3 xác nhận `404` & `409`) |
| **Xác nhận số dư trước khi đổi quà** | Nút đổi voucher gọi `POST /api/v1/vouchers/:id/preview` trước; chỉ khi người dùng bấm `Xác nhận đổi` mới gọi `POST /api/v1/vouchers/:id/redeem`. Bấm `Hủy` không trừ điểm. | `mobile-app/lib/screens/reward_hub_screen.dart` (`L145-L200`) | ✅ Đạt (E2E-7 xác nhận `1430 → 1030`) |
| **Graceful Offline Fallback** | Khi `:4000` không phản hồi hoặc `timeout = 2–5s`, `FitGoStateStore` tự động chuyển cờ `isOfflineFallbackMode`, hiển thị banner `Backend Offline — Chế độ Dự phòng` kèm nút `Thử kết nối lại` và vẫn giữ mô phỏng hợp lệ cho UI. | `mobile-app/lib/screens/main_shell.dart` (`L158-L205`), `mobile-app/lib/services/fitgo_state_store.dart` | ✅ Đạt (`state_store_contract_test.dart`) |

---

## 3. Tuân thủ Quy tắc Kỹ thuật & Quyền riêng tư

1. **Bảo toàn Edge AI (`CV10`):** Các file trong `mobile-app/web/mediapipe/*` và `mobile-app/lib/ai/*` không bị phá vỡ; `ai_pose_screen.dart` chỉ nâng cấp liên kết dropdown bài tập sang `store.exercises` (tải từ `GET /workouts/exercises`, có seed fallback) và họa tiết lưới nền tĩnh khi ở trạng thái chờ. Payload gửi đi trong E2E-6 chỉ **`229 bytes`** JSON, **`0 KB` video/ảnh**.
2. **Bảo toàn Backend (`CV09`) & Tài liệu gốc (`Docs/`):** Không có chỉnh sửa nào trong `backend/` hay `Docs/`.
3. **Tuân thủ `GEMINI.md` Rule #1:** Kiểm tra toàn bộ mã nguồn `mobile-app/lib/` và `web-portal/src/` xác nhận **0** mã nội bộ (`CV*`, `SV*`, `CO3027`, `Nhóm G4`, `SEC-*`) xuất hiện trong UI người dùng hay comment code.
4. **Hồ sơ Kiểm thử & Accessibility:**
   - Automated tests: Backend `1/1 + 14/14`, Mobile `18/18`, Web Portal `tsc + build` 0 lỗi.
   - Live Chrome CDP: `8/8` kịch bản (`E2E-1` → `E2E-8`) đạt **PASS**, `0` console/runtime errors, desktop & mobile `390px` `overflowX = false`, `orphanedInputs = 0`, `lang = "vi"`.
