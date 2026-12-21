"""Generate complete midterm report Word (.docx) document.

Usage:
    python3 scripts/generate_report_docx.py [--mssv 2386400700] [--name "Họ và tên"]
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

from docx_builder import DocxBuilder


def generate_report(mssv: str, student_name: str, out_path: Path) -> Path:
    doc = DocxBuilder(
        title=f"Báo cáo Giữa kỳ - Ứng dụng Thi TOEIC Reading ({mssv})",
        author=student_name,
    )

    # ---------------- COVER PAGE ----------------
    doc.add_paragraph(
        "TRƯỜNG ĐẠI HỌC CÔNG NGHỆ TP.HCM (HUTECH)",
        bold=True,
        color="1E3A8A",
        size=28,
        align="center",
        space_before=400,
        space_after=40,
    )
    doc.add_paragraph(
        "KHOA CÔNG NGHỆ THÔNG TIN",
        bold=True,
        color="334155",
        size=24,
        align="center",
        space_after=240,
    )
    doc.add_paragraph(
        "BÁO CÁO ĐỒ ÁN GIỮA KỲ",
        bold=True,
        color="1D4ED8",
        size=40,
        align="center",
        space_before=360,
        space_after=80,
    )
    doc.add_paragraph(
        "PHÂN TÍCH VÀ XÂY DỰNG ỨNG DỤNG\nTHI TRẮC NGHIỆM TOEIC READING",
        bold=True,
        color="0F172A",
        size=32,
        align="center",
        space_after=240,
        border_bottom="2563EB",
    )
    doc.add_table(
        col_widths=[3000, 6360],
        rows=[
            ["Mã số sinh viên (MSSV)", mssv],
            ["Họ và tên sinh viên", student_name],
            ["Thư mục đồ án", f"{mssv}_GiuaKy (backend/ & frontend/)"],
            ["Bộ thẻ chuẩn hóa", f"[{mssv}_TAG]"],
            ["Nguồn đề thi", "ETS TOEIC Test 10 (Reading v10.pdf — 100 câu Q101–Q200)"],
            ["Backend", "FastAPI + SQLModel + Alembic (Template full-stack-fastapi-template-0.12.0)"],
            ["Frontend", "React 19 + Vite + TanStack Router + Tailwind CSS v4 + shadcn/ui"],
            ["CSDL chạy thực tế & Thiết kế", "PostgreSQL 18 (theo template) kèm script SQL Server DDL (.sql)"],
            ["Link GitHub", "[Điền link repository GitHub]"],
            ["Link Video Demo (Google Drive)", "[Điền link video full screen demo]"],
            ["Link Figma / Google Stitch (Web GV)", "[Điền link thiết kế Web Giảng viên]"],
            ["Link Figma / Google Stitch (Mobile SV)", "[Điền link thiết kế Mobile Sinh viên]"],
        ],
    )

    # ---------------- 1. TỔNG QUAN & CẤU TRÚC ĐỀ THI ----------------
    doc.add_heading("1. Phân tích đề thi TOEIC Reading thực tế", level=1, page_break_before=True)
    doc.add_paragraph(
        "Đề thi TOEIC Reading chuẩn gồm 100 câu hỏi (từ câu 101 đến câu 200), thời gian làm bài 75 phút, "
        "được chia thành 2 cấp độ cấu trúc rõ ràng:"
    )
    doc.add_table(
        headers=["Cấp độ", "Phần thi", "Phạm vi câu", "Số câu", "Đặc điểm cấu trúc"],
        col_widths=[1200, 1100, 1300, 960, 4800],
        rows=[
            ["Level 1", "Part 5", "101 – 130", "30", "Câu hỏi độc lập: [Câu hỏi] → [4 đáp án A/B/C/D] → [Đáp án đúng], không có đoạn văn."],
            ["Level 2", "Part 6", "131 – 146", "16 (4 nhóm)", "Điền từ/câu vào chỗ trống trong đoạn văn (memo, letter, e-mail). Mỗi nhóm 4 câu hỏi phụ thuộc."],
            ["Level 2", "Part 7", "147 – 200", "54 (15 nhóm)", "Đọc hiểu văn bản đơn (single), kép (double: 176–185) và ba (triple: 186–200)."],
        ],
    )

    # ---------------- 2. QUY ƯỚC BỘ THẺ (TAGS) ----------------
    doc.add_heading("2. Chuẩn hóa file Word đề thi bằng bộ thẻ Tags", level=1)
    doc.add_paragraph(
        f"Tệp đề thi Word đã tạo: deliverables/TOEIC_Reading_Test10_{mssv}.docx (kèm tệp kiểm thử rollback "
        "deliverables/TOEIC_Sample_Invalid_Rollback_Test.docx). Mọi thẻ đều bắt đầu bằng mã số sinh viên "
        f"theo đúng quy ước [{mssv}_TAG], đáp ứng đầy đủ 5 nhóm thẻ yêu cầu:"
    )
    doc.add_table(
        headers=["Thẻ chuẩn", "Nhóm yêu cầu đề bài", "Ý nghĩa & Ví dụ"],
        col_widths=[2800, 2300, 4260],
        rows=[
            [f"[{mssv}_EXAM_TITLE]", "Thông tin đề thi", "Tên đề thi (VD: ETS TOEIC Reading Test 10)."],
            [f"[{mssv}_DURATION]", "Thông tin đề thi", "Thời gian làm bài tính bằng phút (VD: 75)."],
            [f"[{mssv}_DESCRIPTION]", "Thông tin đề thi", "Mô tả ngắn gọn về đề thi."],
            [f"[{mssv}_PART]", "Phân phần", "Xác định Part 5, Part 6 hoặc Part 7."],
            [f"[{mssv}_GROUP_START] / [_GROUP_END]", "Cấu trúc Level 2", "Mở/đóng nhóm câu hỏi phụ thuộc đoạn văn (VD: 131-134)."],
            [f"[{mssv}_GROUP_TITLE]", "Cấu trúc Level 2", "Tiêu đề hướng dẫn (VD: Questions 131-134 refer to the following memo.)."],
            [f"[{mssv}_PASSAGE] / [_END_PASSAGE]", "Cấu trúc Level 2", "Bao đóng nội dung bài đọc (hỗ trợ văn bản đơn/kép/ba)."],
            [f"[{mssv}_Q], [_A], [_B], [_C], [_D]", "(a) Nội dung câu hỏi & ĐA", "Số thứ tự, nội dung câu hỏi và 4 lựa chọn."],
            [f"[{mssv}_KEY]", "(b) Đáp án đúng", "Chữ cái đáp án đúng (A, B, C hoặc D)."],
            [f"[{mssv}_HINT]", "(c) Gợi ý câu trả lời", "Giải thích ngữ pháp/từ vựng/dẫn chứng tiếng Việt."],
            [f"[{mssv}_SHUFFLE_Q]", "(d) Hoán vị câu hỏi", "TRUE/FALSE (hỗ trợ cấp đề, cấp nhóm, cấp câu)."],
            [f"[{mssv}_SHUFFLE_A]", "(e) Hoán vị câu trả lời", "TRUE/FALSE (hỗ trợ cấp đề và cấp câu hỏi)."],
        ],
    )
    doc.add_paragraph(
        "Cơ chế kiểm tra lỗi và Rollback khi Import: Bộ parser backend/app/services/docx_parser.py đọc "
        "trực tiếp cấu trúc XML của tệp .docx (word/document.xml), tích lũy toàn bộ lỗi định dạng "
        "(sai tiền tố MSSV, thiếu thẻ bắt buộc, thiếu A/B/C/D, đáp án KEY ngoài A–D, trùng số câu, "
        "chưa đóng END_PASSAGE/GROUP_END, nhóm rỗng...). Nếu phát hiện dù chỉ 1 lỗi, API trả HTTP 422 "
        "kèm bảng danh sách lỗi theo dòng/thẻ và KHÔNG ghi bất kỳ bản ghi nào vào CSDL."
    )

    # ---------------- 3. THIẾT KẾ CƠ SỞ DỮ LIỆU ----------------
    doc.add_heading("3. Phân tích và thiết kế cơ sở dữ liệu", level=1, page_break_before=True)
    doc.add_paragraph(
        "Hệ thống sử dụng 6 bảng quan hệ chuẩn hóa (khóa chính UUID/UNIQUEIDENTIFIER), tương thích cả "
        "PostgreSQL 18 (chạy trong template) và Microsoft SQL Server (script deliverables/SQL_Server_TOEIC_Schema.sql):"
    )
    doc.add_table(
        headers=["Tên bảng", "Khóa chính / Ngoại", "Vai trò & Ràng buộc chính"],
        col_widths=[1800, 2500, 5060],
        rows=[
            ["user", "PK: id", "Lưu tài khoản Giảng viên (is_superuser = true) và Sinh viên (is_superuser = false)."],
            ["exam", "PK: id | FK: created_by_id → user.id", "Thông tin đề thi, thời lượng, tiền tố MSSV, cờ shuffle, trạng thái is_published (kích hoạt ca thi)."],
            ["questiongroup", "PK: id | FK: exam_id → exam.id", "Nhóm câu hỏi / đoạn văn Part 6 & Part 7 (đơn/kép/ba), ảnh đính kèm, cờ shuffle_questions."],
            ["question", "PK: id | FK: exam_id, group_id (nullable)", "Câu hỏi Level 1 (group_id=NULL) & Level 2. UNIQUE(exam_id, question_number), CHECK correct_option IN (A,B,C,D)."],
            ["examattempt", "PK: id | FK: exam_id, user_id", "Lượt làm bài, started_at, expires_at, status (in_progress/submitted/expired), điểm %, TOEIC (5–495), JSON lưu thứ tự hoán vị."],
            ["attemptanswer", "PK: id | FK: attempt_id, question_id", "Lưu tạm từng lựa chọn (cho phép NULL khi bỏ chọn) và kết quả chấm is_correct. UNIQUE(attempt_id, question_id)."],
        ],
    )
    doc.add_paragraph(
        "Trong script Microsoft SQL Server còn định nghĩa sẵn 2 view phục vụ thống kê giảng viên: "
        "dbo.vw_exam_analytics (lượt làm bài, điểm TB) và dbo.vw_top_wrong_questions (Top 10 câu hỏi nhiều sinh viên làm sai nhất)."
    )

    # ---------------- 4. KIẾN TRÚC API BACKEND ----------------
    doc.add_heading("4. Thiết kế API Backend (FastAPI)", level=1)
    doc.add_table(
        headers=["Method & Endpoint", "Vai trò", "Chức năng"],
        col_widths=[3600, 1500, 4260],
        rows=[
            ["POST /api/v1/exams/import", "Giảng viên", "Upload .docx, validate strict + rollback toàn bộ nếu có lỗi."],
            ["GET /api/v1/exams/manage", "Giảng viên", "Danh sách tất cả đề thi (nháp + đang mở)."],
            ["GET /api/v1/exams/{id}/manage", "Giảng viên", "Xem trước toàn bộ đoạn văn, câu hỏi, đáp án, gợi ý."],
            ["PATCH /api/v1/exams/{id}", "Giảng viên", "Cập nhật tên, mô tả, thời lượng, cờ hoán vị cấp đề."],
            ["PATCH /api/v1/exams/{id}/publish", "Giảng viên", "Xuất bản / đóng ca thi (kích hoạt cho sinh viên)."],
            ["PATCH /api/v1/exams/{id}/groups/{gid}", "Giảng viên", "Chỉnh sửa tiêu đề, đoạn văn, cờ hoán vị nhóm."],
            ["PATCH /api/v1/exams/{id}/questions/{qid}", "Giảng viên", "Chỉnh sửa nội dung câu hỏi, A–D, KEY, HINT, cờ hoán vị."],
            ["DELETE /api/v1/exams/{id}", "Giảng viên", "Xóa đề thi và dữ liệu liên quan (cascade)."],
            ["GET /api/v1/exams/{id}/analytics", "Giảng viên", "Thống kê lượt thi, điểm TB, tỷ lệ đúng từng Part, Top 10 câu sai."],
            ["GET /api/v1/exams/", "Sinh viên", "Danh sách đề thi đã xuất bản (tên, thời lượng, số câu)."],
            ["POST /api/v1/attempts/start/{exam_id}", "Sinh viên", "Bắt đầu / làm tiếp ca thi, sinh thứ tự hoán vị lưu JSON."],
            ["GET /api/v1/attempts/{id}", "Sinh viên", "Lấy phiên làm bài (không lộ đáp án/gợi ý), tự nộp nếu hết giờ."],
            ["PUT /api/v1/attempts/{id}/answer", "Sinh viên", "Lưu tạm đáp án hoặc truyền null để bỏ chọn."],
            ["POST /api/v1/attempts/{id}/submit", "Sinh viên", "Nộp bài và chấm điểm tự động ngay lập tức."],
            ["GET /api/v1/attempts/{id}/result", "Sinh viên", "Xem kết quả đúng/sai/bỏ qua, điểm TOEIC và giải thích từng câu."],
            ["GET /api/v1/attempts/me", "Sinh viên", "Lịch sử các lượt làm bài của sinh viên."],
        ],
    )

    # ---------------- 5. CÁC CHỨC NĂNG ĐÃ HOÀN THÀNH ----------------
    doc.add_heading("5. Giao diện và chức năng đã xây dựng", level=1, page_break_before=True)
    doc.add_heading("5.1. Dành cho Giảng viên (Website)", level=2)
    for item in [
        "Upload file Word (.docx) với kiểm tra tiền tố MSSV tùy chọn và bảng báo lỗi rollback chi tiết.",
        "Xem trước toàn bộ đề thi theo từng tab Part 5 / Part 6 / Part 7 kèm đáp án đúng và gợi ý giải thích.",
        "Chỉnh sửa trực tiếp thông tin đề thi, nội dung đoạn văn, câu hỏi, 4 đáp án, đáp án đúng, gợi ý và cờ hoán vị.",
        "Nút Kích hoạt / Đóng ca thi (is_published) kiểm soát tức thì danh sách đề phía sinh viên.",
        "Trang Thống kê & Phân tích: KPI tổng lượt thi, điểm TB (%), điểm TOEIC Reading TB, biểu đồ tỷ lệ đúng theo Part, bảng Top 10 câu sai nhiều nhất và lịch sử nộp bài gần đây.",
    ]:
        doc.add_paragraph(f"• {item}", indent_left=240, space_after=40)

    doc.add_heading("5.2. Dành cho Sinh viên (Mobile-first Responsive Web)", level=2)
    for item in [
        "Danh sách đề thi trực quan hiển thị tên đề, thời gian (75 phút), tổng số câu, cơ cấu P5/P6/P7 và nút xem thử khung Mobile.",
        "Màn hình làm bài không gây xao nhãng: đồng hồ đếm ngược thời gian thực (cảnh báo vàng ≤10 phút, đỏ nhấp nháy ≤5 phút, tự nộp và khóa chọn khi hết giờ).",
        "Chia 2 cột thông minh trên máy tính cho bài đọc Part 6/7 (cuộn độc lập đoạn văn và câu hỏi) và tự xếp dọc tối ưu trên điện thoại.",
        "Lưu tạm đồng thời trên Backend + localStorage, hỗ trợ đổi đáp án hoặc bấm bỏ chọn đáp án trước khi nộp.",
        "Hộp thoại xác nhận trước khi nộp bài hiển thị chính xác số câu đã làm / chưa làm.",
        "Trang kết quả chấm điểm tự động: điểm TOEIC ước lượng (5–495), số câu đúng/sai/bỏ qua, thanh tiến độ theo từng Part và bộ lọc xem lại câu sai/bỏ qua kèm gợi ý giải thích tiếng Việt.",
    ]:
        doc.add_paragraph(f"• {item}", indent_left=240, space_after=40)

    # ---------------- 6. ĐỐI CHIẾU TIÊU CHÍ CHẤM ĐIỂM ----------------
    doc.add_heading("6. Checklist đối chiếu tiêu chí đánh giá (10/10 điểm)", level=1)
    doc.add_table(
        headers=["STT", "Tiêu chí đánh giá", "Điểm", "Trạng thái hoàn thành"],
        col_widths=[600, 4000, 860, 3900],
        rows=[
            ["1", "File WORD TOEIC gắn đủ tags [MSSV_TAG]", "1.0", "Hoàn thành (100 câu Q101–Q200, KEY, HINT, SHUFFLE_Q/A)"],
            ["2", "Phân tích và thiết kế CSDL phù hợp", "1.0", "Hoàn thành (6 bảng SQLModel + Alembic + SQL Server DDL)"],
            ["3", "Upload file, tạo đề từ Word (rollback), kích hoạt ca thi", "1.5", "Hoàn thành (kèm file lỗi test rollback)"],
            ["4", "Cập nhật, chỉnh sửa nội dung đề thi", "0.5", "Hoàn thành (sửa đề, đoạn văn, câu hỏi, ĐA, KEY, HINT)"],
            ["5", "Danh sách đề thi & thống kê kết quả sau khi thi", "1.0", "Hoàn thành (lượt thi, điểm TB, Top 10 câu sai)"],
            ["6", "Chức năng thi + Link thiết kế giao diện", "3.0", "Đã hoàn thành chức năng thi; sinh viên bổ sung link Figma/Stitch"],
            ["7", "Chức năng hiển thị kết quả thi", "1.0", "Hoàn thành (đúng/sai/bỏ qua, TOEIC score, xem lại + gợi ý)"],
            ["8", "Giao diện đẹp, thân thiện người sử dụng", "1.0", "Hoàn thành (Tailwind v4 + shadcn/ui + Mobile-first + Dark/Light)"],
        ],
    )

    doc.add_heading("7. Kịch bản quay video demo & hướng dẫn nộp bài", level=1)
    for step in [
        "1. Mở file TOEIC_Reading_Test10_2386400700.docx giới thiệu cấu trúc thẻ [MSSV_TAG] (a–e).",
        "2. Đăng nhập Giảng viên (admin@example.com) → Upload file lỗi TOEIC_Sample_Invalid_Rollback_Test.docx → chứng minh rollback toàn bộ & hiển thị bảng lỗi chi tiết.",
        "3. Upload file hợp lệ TOEIC_Reading_Test10_2386400700.docx → hiển thị import thành công 100 câu / 19 nhóm.",
        "4. Mở Xem trước & Chỉnh sửa → sửa thử gợi ý hoặc nội dung 1 câu hỏi → lưu thành công → bấm Kích hoạt ca thi.",
        "5. Đăng nhập Sinh viên (student@hutech.edu.vn) → xem danh sách đề thi (bật thử chế độ Mobile) → Bắt đầu làm bài.",
        "6. Trình diễn chọn/đổi/bỏ chọn đáp án, kiểm tra lưu tạm (reload trang vẫn còn đáp án), đồng hồ đếm ngược, hộp thoại cảnh báo câu chưa làm khi bấm Nộp bài.",
        "7. Xem trang Kết quả: đúng/sai/bỏ qua, điểm TOEIC ước lượng, lọc câu sai & xem gợi ý giải thích.",
        "8. Quay lại tài khoản Giảng viên → mở Thống kê & Phân tích → trình diễn số lượt thi, điểm TB và Top 10 câu sai nhiều nhất.",
    ]:
        doc.add_paragraph(step, indent_left=200, space_after=35)

    doc.add_paragraph(
        "Lưu ý chụp ảnh màn hình minh họa: Sau khi chạy ứng dụng bằng Docker Compose / local, "
        "sinh viên chèn thêm ảnh chụp màn hình từng chức năng và đường dẫn Figma/Stitch, GitHub, Google Drive vào các mục tương ứng trước khi nộp."
    )

    return doc.save(out_path)


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Midterm Report DOCX")
    parser.add_argument("--mssv", default="2386400700")
    parser.add_argument("--name", default="[Điền họ tên sinh viên]")
    parser.add_argument(
        "--out",
        default=str(ROOT / "deliverables" / "Bao_Cao_Giua_Ky_TOEIC_Reading_2386400700.docx"),
    )
    args = parser.parse_args()
    saved = generate_report(args.mssv, args.name, Path(args.out))
    print(f"Generated report DOCX: {saved} ({saved.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
