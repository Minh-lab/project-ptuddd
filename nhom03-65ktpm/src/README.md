# SmartNote

Ứng dụng ghi chép thông minh cho học sinh, viết bằng Flutter.

## Tính năng chính

- Ghi chú hằng ngày: tạo, sửa, xoá, tự lưu; phân loại theo môn học và tag; tìm kiếm.
- Quét vở giấy: chụp/chọn ảnh, cắt ảnh, nhận dạng chữ bằng ML Kit, sửa văn bản.
- Xuất Word: chọn một hoặc nhiều ghi chú, xuất tệp `.docx`.
- AI: tóm tắt nội dung, gạch ý chính và tạo bài kiểm tra trắc nghiệm.
- Nhắc nhở, chuỗi ngày học, thống kê tuần, chia sẻ ghi chú và sao lưu.

## Yêu cầu môi trường

- [FVM](https://fvm.app/) và Flutter 3.47.5 (xem `.fvmrc`)
- Android SDK (nền tảng chính) hoặc Xcode nếu chạy iOS

## Chạy ứng dụng

Từ thư mục gốc repo:

```bash
cd nhom03-65ktpm/src
flutter pub get
flutter run
```

Dự án đã có URL và publishable key công khai của Supabase. Đăng ký bằng
email/mật khẩu, mở email xác nhận nếu được yêu cầu, rồi quay lại màn đăng nhập.
Tài khoản Firebase cũ cần đăng ký tài khoản Supabase mới. Bản này dùng vùng
SQLite riêng theo Supabase ID và bắt đầu với dữ liệu trống.

Nếu project dùng dịch vụ email mặc định của Supabase, thư xác nhận chỉ gửi được
đến địa chỉ thuộc nhóm Supabase. Quản trị viên có thể cấu hình SMTP riêng hoặc
cấp trước tài khoản thử có email đã được xác minh.

Chạy Web bằng `flutter run -d chrome`. SQLite trên Web dùng `web/sqlite3.wasm`
và `web/drift_worker.js` từ [bản phát hành Drift](https://github.com/simolus3/drift/releases)
cùng phiên bản khóa trong `pubspec.lock`.

Chạy giao diện mẫu với dữ liệu cục bộ bằng `flutter run -t lib/main_preview.dart`.
Kiểm thử bằng `flutter test` và kiểm tra mã nguồn bằng `flutter analyze`.

## Cấu hình tính năng cloud

- Ghi chú lưu theo tài khoản trên máy mặc định. Bật đồng bộ bằng
  `flutter run --dart-define=SMARTNOTE_ENABLE_SYNC=true`. Đồng bộ cần schema
  và chính sách RLS theo [hướng dẫn](../docs/dong_bo_du_lieu.md).
- Để dùng dự án Supabase riêng, truyền cả `--dart-define=SUPABASE_URL=…` và
  `--dart-define=SUPABASE_PUBLISHABLE_KEY=…`.
- Tóm tắt và trắc nghiệm gọi Edge Function `summarize-note-supabase`.
  Khóa Gemini nằm trong secret của Edge Function. Xem [hướng dẫn triển khai](../docs/tom_tat_ai.md).
