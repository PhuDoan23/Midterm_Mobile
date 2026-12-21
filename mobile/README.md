# TOEIC Reading Studio — Flutter App (`mobile/`)

Ứng dụng Flutter native (iOS / Android) hỗ trợ 2 chế độ tách biệt rõ ràng:
- **`APP_MODE=demo` (offline):** Dữ liệu fixture 100 câu ETS Test 10 & 19 nhóm lưu cục bộ (`SharedPreferences`), hiển thị nhãn **"Demo — dữ liệu trên thiết bị"**. Không gọi máy chủ hay Firebase từ xa.
- **`APP_MODE=api` (FastAPI thật):** Kết nối backend `/api/v1`, lưu JWT bằng `FlutterSecureStorage` (Keychain / Keystore), upload file `.docx` thật qua multipart, **không tự fallback sang demo** khi API lỗi.

Trong API mode, mở lại phòng thi cần tải được session từ backend. Nếu mất mạng hoàn toàn, app báo lỗi tải và giữ nguyên draft pending trên thiết bị; khi có mạng, tải lại session để khôi phục lựa chọn chưa đồng bộ (kể cả thao tác bỏ chọn). Phiên bản này chưa cache session/câu hỏi để tiếp tục làm bài sau khi mở lại hoàn toàn offline.

## Chạy ứng dụng

### 1. Chế độ Demo trên iOS Simulator
```bash
cd mobile
flutter pub get
flutter run -d <ios-simulator-id> --dart-define=APP_MODE=demo
```

### 2. Chế độ API FastAPI thật
- Trên **iOS Simulator**: `API_BASE_URL=http://localhost:8000`
- Trên **Android Emulator**: `API_BASE_URL=http://10.0.2.2:8000`

```bash
cd mobile
flutter run -d <device-id> \
  --dart-define=APP_MODE=api \
  --dart-define=API_BASE_URL=http://localhost:8000
```

## Kiểm thử
```bash
cd mobile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test/app_test.dart -d <ios-simulator-id> --dart-define=APP_MODE=demo
```

## Chụp ảnh giao diện cho Figma

Mở iPhone Simulator, lấy ID từ `flutter devices` rồi chạy trong `mobile/`:

```bash
flutter drive --no-pub -d <ios-simulator-id> \
  --driver=test_driver/screenshot_driver.dart \
  --target=integration_test/capture_screenshots_test.dart
```

Ảnh PNG mới nằm trong `deliverables/figma-assets/recaptured/`. Kịch bản chụp
sáu màn hình, kèm các khung cuộn chồng nhau cho ba tab sửa đề, bảng thống kê
và phần xem lại câu đã trả lời. Thêm
`--dart-define=CAPTURE_ALL_RESULT_QUESTIONS=true` nếu cần chụp phần xem lại cả
100 câu. Có thể đặt `TOEIC_SCREENSHOT_DIR` để xuất ảnh sang thư mục khác.

## Lưu ý về Firebase
Project Firebase hiện tại (`toeic-reading-hutech`) chỉ cấu hình **Firebase Hosting cho web**. Ứng dụng Flutter gọi trực tiếp FastAPI backend nên **chưa cần FlutterFire / `firebase_options.dart`**.
