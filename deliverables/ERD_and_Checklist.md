# ERD, Checklist & Hướng dẫn Nộp Bài — Thi Trắc Nghiệm TOEIC Reading

## 1. Sơ đồ quan hệ thực thể (ERD)

```mermaid
erDiagram
    USER ||--o{ EXAM : creates
    USER ||--o{ EXAMATTEMPT : takes
    EXAM ||--o{ QUESTIONGROUP : contains
    EXAM ||--o{ QUESTION : contains
    EXAM ||--o{ EXAMATTEMPT : receives
    QUESTIONGROUP ||--o{ QUESTION : groups
    EXAMATTEMPT ||--o{ ATTEMPTANSWER : records
    QUESTION ||--o{ ATTEMPTANSWER : answered_by

    USER {
        uuid id PK
        string email UK
        string full_name
        boolean is_superuser "true=GiangVien, false=SinhVien"
        boolean is_active
        datetime created_at
    }
    EXAM {
        uuid id PK
        string title
        text description
        int duration_minutes
        string tag_prefix
        boolean shuffle_questions
        boolean shuffle_answers
        boolean is_published
        datetime published_at
        string source_filename
        uuid created_by_id FK
    }
    QUESTIONGROUP {
        uuid id PK
        uuid exam_id FK
        int part "6 or 7"
        string group_code "131-134, 196-200..."
        string title
        text passage_content
        string passage_image_url
        int order_index
        boolean shuffle_questions
    }
    QUESTION {
        uuid id PK
        uuid exam_id FK
        uuid group_id FK "NULL for Part 5"
        int part "5, 6 or 7"
        int question_number
        text content
        text option_a
        text option_b
        text option_c
        text option_d
        char correct_option "A/B/C/D"
        text hint
        boolean shuffle_question
        boolean shuffle_answers
        int order_index
    }
    EXAMATTEMPT {
        uuid id PK
        uuid exam_id FK
        uuid user_id FK
        string status "in_progress/submitted/expired"
        datetime started_at
        datetime expires_at
        datetime submitted_at
        int total_questions
        int correct_count
        int wrong_count
        int skipped_count
        float score
        int toeic_score
        text question_order_json
        text option_order_json
    }
    ATTEMPTANSWER {
        uuid id PK
        uuid attempt_id FK
        uuid question_id FK
        char selected_option "A/B/C/D or NULL"
        boolean is_correct
        datetime updated_at
    }
```

## 2. Checklist nộp bài theo đề thi giữa kỳ v3 (10/10 điểm)

- [x] **1. File Word TOEIC gắn tags `[MSSV_TAG]`** (1.0đ):
  - `deliverables/TOEIC_Reading_Test10_2386400700.docx` (100 câu Q101–Q200, 19 nhóm Part 6/7, đầy đủ `KEY`, `HINT`, `SHUFFLE_Q`, `SHUFFLE_A`).
  - File test rollback lỗi: `deliverables/TOEIC_Sample_Invalid_Rollback_Test.docx`.
  - Đổi MSSV nhanh bằng lệnh: `python3 scripts/generate_toeic_docx.py --mssv <MSSV_CUA_BAN>`
- [x] **2. Phân tích & thiết kế CSDL** (1.0đ):
  - Migration Alembic: `backend/app/alembic/versions/a1b2c3d4e5f6_add_toeic_exam_models.py`
  - Script SQL Server DDL (theo đề bài): `deliverables/SQL_Server_TOEIC_Schema.sql`
- [x] **3. Import Word có rollback & kích hoạt ca thi** (1.5đ):
  - `POST /api/v1/exams/import` (atomic rollback, HTTP 422 kèm danh sách lỗi theo dòng/thẻ)
  - `PATCH /api/v1/exams/{id}/publish` (kích hoạt / đóng ca thi)
- [x] **4. Cập nhật, chỉnh sửa nội dung đề thi** (0.5đ):
  - Giao diện `/lecturer/exams/$examId` cho phép sửa đề thi, đoạn văn, câu hỏi, A–D, đáp án đúng, gợi ý, cờ hoán vị.
- [x] **5. Danh sách đề thi & thống kê phân tích** (1.0đ):
  - Sinh viên: `/exams` (tên đề, 75 phút, 100 câu, nút xem thử khung Mobile)
  - Giảng viên: `/lecturer/analytics/$examId` (lượt thi, điểm TB, tỷ lệ đúng từng Part, **Top 10 câu sai nhiều nhất**)
- [x] **6. Chức năng thi (đếm ngược 75p, tự nộp, lưu tạm, bỏ chọn, cảnh báo câu chưa làm, hoán vị)** (3.0đ):
  - `/exam/$attemptId`
  - [ ] **Bạn cần bổ sung:** Link thiết kế giao diện Figma / Google Stitch (Web Giảng viên & Mobile Sinh viên riêng biệt).
- [x] **7. Hiển thị kết quả thi** (1.0đ):
  - `/exam/$attemptId/result` (tổng đúng/sai/bỏ qua, điểm TOEIC 5–495, phân tích theo Part, lọc câu sai & gợi ý giải thích).
- [x] **8. Giao diện đẹp, thân thiện** (1.0đ):
  - React 19 + Tailwind CSS v4 + shadcn/ui + hỗ trợ Dark/Light mode + responsive mobile-first.
- [x] **Báo cáo Word (.docx)**:
  - `deliverables/Bao_Cao_Giua_Ky_TOEIC_Reading_2386400700.docx`
  - Đổi tên/MSSV nhanh: `python3 scripts/generate_report_docx.py --mssv <MSSV> --name "<Họ Tên>"`
- [ ] **Bạn cần hoàn tất khi nộp:**
  - Upload source code lên GitHub (`git remote add origin ... && git push -u origin main`).
  - Quay video full screen demo từng chức năng upload lên Google Drive.
  - Dán link Figma/Stitch, GitHub, Google Drive và ảnh chụp màn hình vào file báo cáo Word.

## 3. Hướng dẫn chạy ứng dụng

### Cách 1: Docker Compose (khuyến nghị)
```bash
docker compose up -d --build
# Chạy migration và seed dữ liệu TOEIC mẫu:
docker compose exec backend alembic upgrade head
docker compose exec backend python -m app.seed_toeic
```
- Frontend: `http://localhost:5173` (hoặc `http://localhost`)
- Backend API Docs: `http://localhost:8000/docs`
- Tài khoản Giảng viên: `admin@example.com` / `changethis` (theo `.env`)
- Tài khoản Sinh viên mẫu (sau khi seed): `student@hutech.edu.vn` / `Student@1234`

### Cách 2: Chạy trực tiếp trên máy (Local Dev)
```bash
# Backend
cd backend
uv sync
uv run alembic upgrade head
uv run python -m app.initial_data
uv run python -m app.seed_toeic
uv run fastapi dev app/main.py

# Frontend (terminal khác)
cd frontend
npm install
npm run dev
```
