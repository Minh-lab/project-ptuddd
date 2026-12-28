# Danh Sách Thành Viên – Nhóm 03 (65KTPM)

- **Repo quản lý:** https://github.com/Minh-lab/project-ptuddd (nhánh `nhom03-65ktpm`)
- **Bảng tiến độ:** https://github.com/users/Minh-lab/projects/6
- **Kế hoạch chi tiết:** [docs/ke_hoach_cong_viec.md](docs/ke_hoach_cong_viec.md)
- **Lớp học phần / Lớp sinh hoạt:** 65KTPM
- **Tên đề tài / Ứng dụng:** NoteSmart – Ứng dụng ghi chú thông minh
- **Giảng viên hướng dẫn:** Đỗ Oanh Cường
- **Thời gian thực hiện:** 16/11/2026 – 28/11/2026 (02 tuần, 4 sprint)
- **Hạn nộp (deadline):** **28/11/2026**
- **Cập nhật tình trạng:** 29/11/2026, theo nhánh `nhom03-65ktpm` trên GitHub (commit `bf900a8`)

## 1. Thông Tin Thành Viên

| STT | Họ và Tên | Mã Sinh Viên | Lớp Sinh Hoạt | Vai Trò | Nhiệm Vụ Phân Công | Đóng Góp (%) | Email |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Nguyễn Minh | 2351170607 | 65KTPM | Trưởng nhóm | Kiến trúc ứng dụng, khởi tạo dự án, đăng nhập (Firebase Auth, sau chuyển Supabase Auth), UI/UX nền tảng, tóm tắt AI, đồng bộ đa thiết bị, review và tích hợp PR | 100% | [email] |
| 2 | Dương Hải Đăng | 2351170579 | 65KTPM | Thành viên | Tìm kiếm ghi chú, chia sẻ ghi chú chỉ xem, sao lưu và khôi phục; gợi ý tag AI | 100% | [email] |
| 3 | Nguyễn Hữu Quân | 2351170612 | 65KTPM | Thành viên | Quét vở, OCR bằng ML Kit, đóng gói APK và CI release | 100% | nguyenhuuquan01122k5@gmail.com |
| 4 | Mông Thị Bích Hạnh | 2251061770 | 65KTPM | Thành viên | Phân loại theo môn học và tag, nhắc nhở học tập, thống kê streak, tài liệu và báo cáo | 100% | [email] |
| 5 | Nguyễn Tiến Đạt | 2251161967 | 65KTPM | Thành viên | Ghi chú CRUD và tự lưu, nhật ký hằng ngày, xuất Word, bài kiểm tra trắc nghiệm AI | 100% | [email] |

> Ghi chú: ô Email của 4 thành viên cần được điền đúng **email đã đăng ký GitHub** (yêu cầu `README.md` §5.2) trước khi nộp bài.

## 2. Phân Công Theo Thành Viên

Trạng thái lấy theo mã nguồn đã nằm trong nhánh `nhom03-65ktpm` ngày 29/11/2026.

| Thành viên | Issue | Nội dung | Sprint | Trạng thái | Minh chứng |
| --- | --- | --- | --- | --- | --- |
| **Nguyễn Minh** (nhóm trưởng) | #1 | Khởi tạo dự án Flutter, Clean Architecture | S1 | Hoàn thành | PR #24 |
| | #2 | Đăng nhập, đăng ký, đăng xuất (chuyển từ Firebase sang Supabase Auth) | S1 | Hoàn thành | PR #25, #27, #46 |
| | #4 | Thiết kế UI/UX nền tảng: theme, điều hướng, widget dùng chung | S1 | Hoàn thành | PR #29, #41, #52, #53 |
| | #12 | Tóm tắt AI: ngắn, dài, gạch ý chính | S3 | Hoàn thành | PR #29, #52 |
| | #21 | (P1) Đồng bộ đa thiết bị nâng cao | S4 | Hoàn thành | PR #29 |
| **Nguyễn Tiến Đạt** | #3 | Ghi chú CRUD và tự lưu | S1 | Hoàn thành | PR #26 |
| | #5 | Nhật ký hằng ngày | S2 | Hoàn thành | PR #42, #43 |
| | #11 | Xuất Word nhiều ghi chú ra `.docx` | S3 | Hoàn thành | PR #42, #43 |
| | #13 | Bài kiểm tra trắc nghiệm AI, chấm điểm, lưu điểm | S3 | Hoàn thành | PR #32 |
| **Mông Thị Bích Hạnh** | #6 | Phân loại theo môn học và tag | S2 | Hoàn thành | PR #42, #43 (commit `ac68703`) |
| | #10 | Nhắc nhở học tập | S2 | Hoàn thành | PR #42, #43 (commit `e80a2c3`) |
| | #17 | Thống kê tuần và chuỗi ngày học (streak) | S4 | Hoàn thành | PR #42, #43 (commit `7ca62fa`) |
| | #20 | Tài liệu kỹ thuật, báo cáo cuối kỳ | S4 | Hoàn thành | [Báo cáo](docs/Nhom03_SmartNote_BaoCaoBaiTapLon.pdf), [slide](docs/Nhom03_SmartNote_SlideThuyetTrinh.pptx) |
| **Nguyễn Hữu Quân** | #8 | Quét vở: chụp/chọn ảnh và cắt ảnh | S2 | Hoàn thành | PR #44, #47, #54 |
| | #9 | OCR bằng ML Kit và sửa văn bản sau quét | S2 | Hoàn thành | PR #45, #47, #54 |
| | #19 | Đóng gói APK và CI release | S4 | Một phần | Build APK bằng lệnh; chưa có GitHub Actions |
| **Dương Hải Đăng** | #7 | Tìm kiếm ghi chú theo tiêu đề và nội dung | S2 | Hoàn thành | PR #50 |
| | #14 | Chia sẻ ghi chú với quyền chỉ xem | S3 | Hoàn thành | PR #50 |
| | #16 | Sao lưu và khôi phục dữ liệu với Supabase | S4 | Hoàn thành | PR #50 |
| | #22 | (P1) Gợi ý tag thông minh bằng AI | S4 | Chưa làm | Chưa có trong mã nguồn |

> **Cập nhật 22/11/2026:** hoán đổi #4 (UI/UX nền tảng) và #5 (Nhật ký hằng ngày) — Nguyễn Minh nhận #4, Nguyễn Tiến Đạt nhận #5. Milestone/sprint giữ nguyên theo issue.

> **Cập nhật 29/11/2026:** các PR riêng #28, #38, #39, #40 (Hạnh), #31 (Đạt) và #49 (Đăng) được đóng vì nhóm trưởng gộp mã nguồn qua PR tích hợp (#42, #50) và giữ commit gốc của thành viên qua PR #43. Các issue đã có mã nguồn trong nhánh nhóm cần được đóng trên GitHub cho khớp bảng trên.

> **#15 — Bản Web (S3) và #18 — Bộ kiểm thử (S4) vẫn chưa có người phụ trách.** #18 đạt một phần: mỗi thành viên viết test unit và widget cho phần của mình (291 test, chạy qua toàn bộ), còn thiếu integration test và CI. #15 chưa thực hiện.

## 3. Tổng Hợp Theo Sprint

| Sprint | Thời gian | Thành viên tham gia | Issue |
| --- | --- | --- | --- |
| S1 | 16/11 – 19/11 | Nguyễn Minh, Nguyễn Tiến Đạt | #1 – #4 |
| S2 | 20/11 – 22/11 | Nguyễn Tiến Đạt, Dương Hải Đăng, Nguyễn Hữu Quân, Mông Thị Bích Hạnh | #5 – #10 |
| S3 | 23/11 – 25/11 | Nguyễn Minh, Nguyễn Tiến Đạt, Dương Hải Đăng | #11 – #15 |
| S4 | 26/11 – 28/11 | Nguyễn Minh, Mông Thị Bích Hạnh, Dương Hải Đăng | #16 – #22 |

## 4. Quy Ước Làm Việc Nhóm

1. Mỗi đầu việc tương ứng **một issue** trên repo, gắn nhãn `area:*`, `priority:*`, `sprint:*`.
2. Mỗi người làm việc trên **nhánh phụ theo đúng định dạng của môn học** (`README.md` §7.1): `feature/nhom03-65ktpm/<tinh-nang>`, tạo từ nhánh `nhom03-65ktpm`.
3. Commit theo Conventional Commits và **đúng tài khoản GitHub của thành viên** (xem [rules/AGENTS.md](rules/AGENTS.md)).
4. Mở Pull Request vào `nhom03-65ktpm`, mô tả có `Closes #<số issue>`, nhóm trưởng review rồi merge.
5. Cập nhật `Status` trên board: **In Progress** khi bắt đầu, **Done** khi PR được merge.

## 5. Hướng Dẫn Thiết Lập Môi Trường Và Khởi Chạy Ứng Dụng

### Yêu cầu
- **Flutter SDK 3.47.5** (khai báo trong `src/.fvmrc`; khuyến nghị dùng [FVM](https://fvm.app/)) — Dart `^3.13.2`
- Android Studio (kèm Android SDK) hoặc Xcode (tuỳ nền tảng chạy)
- Git, tài khoản GitHub đã được thêm làm Collaborator của kho fork nhóm

### Các bước khởi chạy

```bash
# 1. Clone kho fork của nhóm và chuyển sang nhánh nhóm
git clone https://github.com/Minh-lab/project-ptuddd.git
cd project-ptuddd
git checkout --track origin/nhom03-65ktpm

# 2. Vào thư mục mã nguồn
cd nhom03-65ktpm/src

# 3. Cài Flutter theo phiên bản của dự án (nếu dùng FVM)
fvm install
fvm use

# 4. Tải gói phụ thuộc
fvm flutter pub get

# 5. Chạy ứng dụng trên thiết bị/emulator
fvm flutter run

# 6. Chạy kiểm thử
fvm flutter test

# 7. Đóng gói APK debug (kiểm tra build)
fvm flutter build apk --debug
```

### Cấu hình môi trường
- **Supabase** (đăng nhập, dữ liệu, lưu tệp, máy chủ AI): địa chỉ project và **publishable key** công khai của nhóm đã có giá trị mặc định trong `lib/core/services/shared_client_config.dart`, nên chạy được ngay. Muốn dùng project khác, truyền khi chạy:
  ```bash
  fvm flutter run     --dart-define=SUPABASE_URL=...     --dart-define=SUPABASE_PUBLISHABLE_KEY=...
  ```
  Khoá `service_role` và khoá Gemini **tuyệt đối không** đưa vào app (test `test/security/no_api_key_test.dart` sẽ chặn).
- **Đồng bộ nhiều thiết bị:** thêm `--dart-define=SMARTNOTE_ENABLE_SYNC=true` (xem [docs/dong_bo_du_lieu.md](docs/dong_bo_du_lieu.md)).
- **Xem giao diện không cần tài khoản:** `fvm flutter run -t lib/main_preview.dart` (dữ liệu mẫu, AI chạy chế độ demo).
- **Máy chủ AI (Edge Function `summarize-note`):** khoá Gemini đặt trong Edge Function Secrets, xem [docs/tom_tat_ai.md](docs/tom_tat_ai.md) §7.
- Chi tiết schema Supabase xem [docs/co_so_du_lieu.md](docs/co_so_du_lieu.md); báo cáo cuối kỳ ở [docs/Nhom03_SmartNote_BaoCaoBaiTapLon.pdf](docs/Nhom03_SmartNote_BaoCaoBaiTapLon.pdf).
