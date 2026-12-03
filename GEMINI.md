# FitGo Workspace Engineering Rules

## 1. No Internal Course, Task, or Member Codes in Product Artifacts

- **NEVER** hardcode internal assignment, task, UX-test, course, or student identifiers (`CV01`–`CV30`, `SV1`–`SV6`, `T1b`, `T2`–`T5`, `CO3027`, `Nhóm G4`, `Slide Trang X`, `Mục X.Y`) inside:
  - User-facing UI copy, badges, headers, tooltips, dialogs, `<title>`, or form hints in `web-portal/` and `mobile-app/`.
  - Code comments inside `web-portal/`, `mobile-app/`, and `backend/`.
  - API responses, JSON metadata, or Swagger/OpenAPI titles and descriptions in `backend/`.
  - Visual architecture diagrams intended for presentation (`docs_tech/diagrams/*.svg`, `*.mmd`).
- Always write natural, production-grade **FitGo** product copy (`Partner Dashboard`, `Chế độ Mô phỏng (Chưa kết nối Camera AI)`, `Miễn trừ Y khoa & Cam kết Edge AI`, `Phạm vi hiện tại`, etc.).
- Internal milestone/task codes (`CV08`, `CV09`, `SV1`, etc.) may appear **only** in engineering documentation (`docs_tech/*.md`, `README.md`, `HANDOFF_*.md`) and Git commit messages.

## 2. Read-Only Reference Docs

- **NEVER** modify, move, rename, or delete any file inside `Docs/`. Copy brand assets when needed instead of moving them.

## 3. Product Invariants

- Reward unit is always **`FitPoints`** on UI, code, and APIs.
- Partner E-Voucher catalog covers all 3 groups: F&B (`Phúc Long`, `Jollibee`, `Lotteria`, `FreshBowl Healthy`), Nutrition & Retail (`WheyStore VN`, `Co.opmart`, `WinMart`), and Sportswear (`Coolmate Active`).
- Video/camera frames are processed 100% on-device (Edge AI); only workout telemetry JSON is sent to the backend.
