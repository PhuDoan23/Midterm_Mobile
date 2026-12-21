# TOEIC Reading Studio

TOEIC Reading Studio là ứng dụng thi thử TOEIC Reading cho sinh viên và công cụ quản lý đề cho giảng viên. Repo có web React, app Flutter cho iOS/Android và API FastAPI dùng PostgreSQL.

## Chạy nhanh để xem sản phẩm

### Web demo offline

Cần [Bun](https://bun.sh/) và Node.js. Từ thư mục gốc repo:

```bash
bun install
VITE_DEMO_MODE=true bun run dev
```

Mở <http://localhost:5173>. Ở màn hình đăng nhập, chọn **Vào cổng Giảng viên** hoặc **Vào phòng thi Sinh viên**; không cần tài khoản hay backend. Demo có sẵn đề TOEIC Reading Test 10, gồm 100 câu và 19 nhóm. Dữ liệu lượt thi được lưu trong `localStorage` của trình duyệt; xóa dữ liệu trang để bắt đầu lại.

> Web demo dùng dữ liệu giả lập trên máy. Chức năng import trong chế độ này mô phỏng thao tác với fixture, không gửi DOCX đến parser hay lưu vào PostgreSQL. Muốn xem import thật, chạy API theo phần bên dưới.

### Flutter demo offline

Cần Flutter SDK tương thích với Dart constraint trong [`mobile/pubspec.yaml`](mobile/pubspec.yaml), cùng iOS Simulator trên macOS hoặc Android Emulator.

```bash
cd mobile
flutter pub get
flutter devices
flutter run -d <device-id> --dart-define=APP_MODE=demo
```

Demo Flutter dùng fixture trên thiết bị, không cần backend, Firebase hay đăng nhập thật. Có thể chọn vai trò giảng viên hoặc sinh viên ngay trong app. Hướng dẫn đầy đủ nằm trong [`mobile/README.md`](mobile/README.md).

## Chạy web cùng API thật

Cần Docker Desktop với Docker Compose, [uv](https://docs.astral.sh/uv/), Bun và Python 3.14 trở lên.

### 1. Cấu hình môi trường

Từ thư mục gốc:

```bash
if [ ! -f .env ]; then cp .env.example .env; fi
```

Đổi `SECRET_KEY`, `FIRST_SUPERUSER_PASSWORD` và `POSTGRES_PASSWORD` thành giá trị riêng cho máy chạy. Nếu đổi `POSTGRES_PASSWORD`, cập nhật cùng mật khẩu trong `DATABASE_URL`. Có thể tạo secret bằng:

```bash
python3 -c 'import secrets; print(secrets.token_urlsafe(32))'
```

Các giá trị trong `.env.example` chỉ dành cho môi trường local. Không dùng chúng khi public hoặc deploy.

### 2. Khởi động PostgreSQL và chuẩn bị dữ liệu

Từ thư mục gốc, chạy PostgreSQL và Mailcatcher:

```bash
docker compose up -d db mailcatcher
```

Trong terminal backend:

```bash
cd backend
uv sync
uv run bash scripts/prestart.sh
uv run python -m app.seed_toeic
uv run fastapi dev
```

`prestart.sh` chạy migration và tạo tài khoản giảng viên lấy từ `FIRST_SUPERUSER` trong `.env`. Lệnh seed tạo đề mẫu đã xuất bản và tài khoản sinh viên mẫu khi bảng đề thi còn trống.

### 3. Khởi động web frontend

Trong terminal khác, tại thư mục gốc:

```bash
bun install
VITE_API_URL=http://localhost:8000 bun run dev
```

Mở <http://localhost:5173>. Đăng nhập giảng viên bằng email và mật khẩu trong `.env`. Tài khoản sinh viên mẫu do lệnh seed tạo là `student@hutech.edu.vn` với mật khẩu `Student@1234` (chỉ dùng local).

Giảng viên có thể vào **Quản lý đề thi**, xem đề mẫu, sửa nội dung, xuất bản/ẩn đề và xem thống kê. Để thử import thật, dùng file [`deliverables/TOEIC_Reading_Test10_2386400700.docx`](deliverables/TOEIC_Reading_Test10_2386400700.docx), sau đó xuất bản đề đã import để sinh viên làm bài. Tài khoản sinh viên có thể làm bài, xem kết quả và lịch sử.

Địa chỉ hữu ích:

- Frontend: <http://localhost:5173>
- Backend API: <http://localhost:8000>
- Swagger UI: <http://localhost:8000/docs>
- Mailcatcher: <http://localhost:1080>
- PostgreSQL: `localhost:5432`

## Kết nối Flutter với API thật

Khởi động backend như phần trên. Từ `mobile/`, chọn device ID thực tế bằng `flutter devices` rồi chạy:

```bash
flutter run -d <device-id> \
  --dart-define=APP_MODE=api \
  --dart-define=API_BASE_URL=http://localhost:8000
```

Với Android Emulator, thay địa chỉ API bằng `http://10.0.2.2:8000`. Đăng nhập bằng một trong các tài khoản API. Chế độ API dùng FastAPI/PostgreSQL; khi máy chủ lỗi, app báo lỗi và không tự chuyển sang demo.

## Chạy kiểm tra

Các lệnh dưới đây chạy test có sẵn; môi trường simulator cần được cài riêng cho integration test Flutter.

```bash
# Web demo logic
cd frontend
bun run test:toeic

# Flutter unit/widget
cd ../mobile
flutter analyze
flutter test

# Flutter integration trên simulator/emulator đang chạy
flutter test integration_test/app_test.dart \
  -d <device-id> \
  --dart-define=APP_MODE=demo
```

Để chạy backend tests, bật PostgreSQL rồi dùng `cd backend && uv run bash scripts/test.sh`. Các test API cần database và môi trường backend đã cài.

## Firebase và triển khai

`firebase.json` hiện cấu hình Firebase Hosting để phục vụ bản web tĩnh từ `backend/app/frontend`. Firebase không cung cấp API cho app này: web/API thật và Flutter API mode đều gọi FastAPI. Flutter demo offline không cần Firebase.

Để build bản demo offline cho Firebase Hosting, chạy từ `frontend/`:

```bash
VITE_DEMO_MODE=true bun run build
```

Muốn deploy Hosting, cần cài Firebase CLI, đăng nhập tài khoản có quyền vào project được chọn và xác nhận đúng project trước khi chạy từ thư mục gốc:

```bash
firebase deploy --only hosting
```

Lệnh deploy cập nhật website từ nội dung đã build; không deploy API hoặc database. Bản Hosting này chạy demo offline. Để có backend thật, cần triển khai FastAPI/PostgreSQL riêng rồi build frontend với `VITE_API_URL` trỏ tới API đó.

## Cấu trúc repo

| Đường dẫn | Nội dung |
| --- | --- |
| `frontend/` | Web React, demo offline, giao diện sinh viên và giảng viên |
| `backend/` | FastAPI, PostgreSQL models, DOCX parser, chấm điểm và analytics |
| `mobile/` | Ứng dụng Flutter iOS/Android; demo offline và API mode |
| `deliverables/` | Báo cáo, đề mẫu DOCX, ERD, schema và tài liệu bàn giao |
| `scripts/` | Script tạo DOCX, kiểm tra parser và tiện ích repo |

Tài liệu liên quan: [ERD và checklist](deliverables/ERD_and_Checklist.md), [backend](backend/README.md), [frontend](frontend/README.md), [Flutter app](mobile/README.md), [quy trình phát triển](development.md).
