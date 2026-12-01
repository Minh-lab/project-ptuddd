# -*- coding: utf-8 -*-
"""Dựng báo cáo cuối kỳ SmartNote (DOCX) theo mẫu đề cương của nhóm.

Nội dung: tài liệu kỹ thuật (kiến trúc, API Supabase và Edge Function AI,
cài đặt và chạy), hướng dẫn sử dụng, kết quả nghiệm thu, thành viên và phân
công theo tình trạng thực tế trên GitHub.

Dùng lại bộ định dạng `../de_cuong_project/docx_helpers.py` để cùng kiểu
trình bày với đề cương. Mục lục là trường TOC; `export_pdf.ps1` mở tệp bằng
WPS, cập nhật mục lục và xuất PDF.

Chạy:  python build_bao_cao.py
"""

from __future__ import annotations

import sys
from pathlib import Path

from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt

BASE_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE_DIR.parent / "de_cuong_project"))
sys.path.insert(0, str(BASE_DIR))

from docx_helpers import (  # noqa: E402
    ReportBuilder,
    _add_field,
    _bottom_border,
    _set_cant_split,
    _set_cell_margins,
    _set_repeat_header,
    _set_run_font,
    _set_table_borders,
    _shade_cell,
)
from figures import make_all  # noqa: E402

OUTPUT = BASE_DIR / "Nhom03_GhiChepThongMinh_BaoCaoCuoiKy.docx"
ASSETS = BASE_DIR / "assets"

# Số liệu đo trên nhánh nhom03-65ktpm, commit bf900a8 (29/11/2026).
COMMIT = "bf900a8"
TEST_TOTAL = 291
TEST_FILES = 53

MEMBERS = [
    ("Nguyễn Minh", "2351170607", "Minh-lab", "Nhóm trưởng"),
    ("Nguyễn Tiến Đạt", "2251161967", "dattom1234567", "Thành viên"),
    ("Mông Thị Bích Hạnh", "2251061770", "bhanh8762-jpg", "Thành viên"),
    ("Nguyễn Hữu Quân", "2351170612", "quan-IT", "Thành viên"),
    ("Dương Hải Đăng", "2351170579", "dangit2005", "Thành viên"),
]

DONE = "Hoàn thành"
PARTIAL = "Một phần"
TODO = "Chưa làm"


class FinalReportBuilder(ReportBuilder):
    """Cùng kiểu đề cương: đổi đầu trang, trang bìa và dùng mục lục tự động."""

    def _setup_header_footer(self):
        section = self.doc.sections[0]
        p = section.header.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        p.paragraph_format.space_after = Pt(2)
        run = p.add_run("Báo cáo dự án cuối kỳ – Nhóm 03 – Lớp 65KTPM")
        _set_run_font(run, size=9, italic=True)
        _bottom_border(p, sz=4)
        fp = section.footer.paragraphs[0]
        fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = fp.add_run("Trang ")
        _set_run_font(run, size=10)
        _add_field(fp, "PAGE", "1", size=10)

    def _center(self, text, size=14, bold=True, italic=False, before=0, after=2):
        p = self.doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        pf = p.paragraph_format
        pf.first_line_indent = Cm(0)
        pf.space_before = Pt(before)
        pf.space_after = Pt(after)
        pf.line_spacing = 1.15
        run = p.add_run(text)
        _set_run_font(run, size=size, bold=bold, italic=italic)
        return p

    def add_cover(self, members):
        self._center("TRƯỜNG ĐẠI HỌC THỦY LỢI", 14)
        self._center("KHOA CÔNG NGHỆ THÔNG TIN", 14, after=4)
        rule = self.doc.add_paragraph()
        rule.paragraph_format.space_after = Pt(18)
        _bottom_border(rule, sz=12)
        self._center("BÁO CÁO", 20, before=8)
        self._center("DỰ ÁN CUỐI KỲ", 20, after=16)
        self._center("Tên đề tài:", 14, bold=False, italic=True, after=4)
        self._center("XÂY DỰNG ỨNG DỤNG", 16.5, after=0)
        self._center("GHI CHÉP THÔNG MINH CHO HỌC SINH", 16.5, after=0)
        self._center("SMARTNOTE", 16.5, after=14)

        info = [
            ("Học phần", "Phát triển ứng dụng di động"),
            ("Nhóm thực hiện", "Nhóm 03 – Lớp 65KTPM"),
            ("Giảng viên hướng dẫn", "Đỗ Oanh Cường"),
            ("Thời gian thực hiện", "16/11/2026 – 29/11/2026"),
        ]
        table = self.doc.add_table(rows=0, cols=2)
        table.alignment = WD_TABLE_ALIGNMENT.CENTER
        table.autofit = False
        for label, value in info:
            row = table.add_row()
            row.height = Cm(0.68)
            for idx, text in enumerate((label, value)):
                cell = row.cells[idx]
                cell.width = Cm(5.2 if idx == 0 else 9.8)
                cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
                _set_cell_margins(cell, 10, 60, 10, 60)
                p = cell.paragraphs[0]
                p.paragraph_format.first_line_indent = Cm(0)
                p.paragraph_format.space_after = Pt(0)
                p.alignment = WD_ALIGN_PARAGRAPH.LEFT
                run = p.add_run(text)
                _set_run_font(run, size=12.5, bold=(idx == 0))

        self._center("THÀNH VIÊN THỰC HIỆN", 12, before=12, after=4)
        widths = [1.2, 5.6, 3.4, 5.8]
        mt = self.doc.add_table(rows=1, cols=4)
        mt.alignment = WD_TABLE_ALIGNMENT.CENTER
        mt.autofit = False
        for i, text in enumerate(("STT", "Họ và tên", "Mã sinh viên", "Vai trò")):
            cell = mt.rows[0].cells[i]
            cell.width = Cm(widths[i])
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            _shade_cell(cell, "E7E6E6")
            _set_cell_margins(cell)
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.first_line_indent = Cm(0)
            p.paragraph_format.space_after = Pt(0)
            run = p.add_run(text)
            _set_run_font(run, size=11, bold=True)
        _set_repeat_header(mt.rows[0])
        for idx, (name, code, _login, role) in enumerate(members, start=1):
            row = mt.add_row()
            _set_cant_split(row)
            for i, text in enumerate((str(idx), name, code, role)):
                cell = row.cells[i]
                cell.width = Cm(widths[i])
                cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
                _set_cell_margins(cell)
                p = cell.paragraphs[0]
                p.alignment = WD_ALIGN_PARAGRAPH.LEFT if i == 1 else WD_ALIGN_PARAGRAPH.CENTER
                p.paragraph_format.first_line_indent = Cm(0)
                p.paragraph_format.space_after = Pt(0)
                run = p.add_run(text)
                _set_run_font(run, size=10.5)
        _set_table_borders(mt)
        self._center("Hà Nội, tháng 11 năm 2026", 12.5, bold=False, before=16)
        self.page_break()

    def add_toc(self):
        self._center("MỤC LỤC", 16, after=14)
        p = self.doc.add_paragraph()
        p.paragraph_format.first_line_indent = Cm(0)
        run = p.add_run()
        for kind, text in (("begin", None), ("instr", 'TOC \\o "1-2" \\h \\z \\u'),
                           ("separate", None)):
            if kind == "instr":
                el = OxmlElement("w:instrText")
                el.set(qn("xml:space"), "preserve")
                el.text = text
            else:
                el = OxmlElement("w:fldChar")
                el.set(qn("w:fldCharType"), kind)
            run._r.append(el)
        hint = p.add_run("Nhấp chuột phải vào đây → Update Field để hiện mục lục.")
        _set_run_font(hint, size=12, italic=True)
        end = OxmlElement("w:fldChar")
        end.set(qn("w:fldCharType"), "end")
        p.add_run()._r.append(end)
        self.page_break()

    def code(self, text):
        p = self.doc.add_paragraph()
        pf = p.paragraph_format
        pf.first_line_indent = Cm(0)
        pf.left_indent = Cm(0.75)
        pf.space_after = Pt(1)
        pf.line_spacing = 1.05
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        run = p.add_run(text)
        _set_run_font(run, size=10, name="Consolas")
        return p

    def grid(self, headers, rows, widths, center=None, size=10):
        return self.table(headers, rows, widths=widths, font_size=size,
                          header_size=10.5, align_center=center or [], zebra=True)

    def _sync_grid_widths(self):
        """Ghi độ rộng cột vào lưới bảng (tblGrid).

        python-docx chỉ đặt độ rộng trên từng ô; Word đọc được nhưng WPS và
        LibreOffice lấy độ rộng từ tblGrid, nếu thiếu thì chia đều các cột.
        """
        for table in self.doc.tables:
            cells = table.rows[0].cells
            for idx, column in enumerate(table.columns):
                if idx < len(cells) and cells[idx].width:
                    column.width = cells[idx].width
            # Bảng ngắn: giữ liền một khối, không để tiêu đề bảng nằm cuối trang.
            if len(table.rows) <= 12:
                for row in table.rows[:-1]:
                    for cell in row.cells:
                        for paragraph in cell.paragraphs:
                            paragraph.paragraph_format.keep_with_next = True

    def save(self, path):
        self._sync_grid_widths()
        props = self.doc.core_properties
        props.title = "Báo cáo dự án cuối kỳ – Ứng dụng Ghi Chép Thông Minh SmartNote"
        props.subject = "Tài liệu kỹ thuật, hướng dẫn sử dụng và nghiệm thu – Phát triển ứng dụng di động"
        props.author = "Nhóm 03 – Lớp 65KTPM"
        props.last_modified_by = "Nhóm 03 – Lớp 65KTPM"
        props.keywords = "báo cáo cuối kỳ, SmartNote, Flutter, Supabase, nghiệm thu"
        props.comments = "Tài liệu bàn giao học phần Phát triển ứng dụng di động."
        settings = self.doc.settings.element
        update = OxmlElement("w:updateFields")
        update.set(qn("w:val"), "true")
        settings.append(update)
        self.doc.save(str(path))


# ===================================================================== 1
def section_1(b):
    b.h1("1. MỞ ĐẦU", page_break=False)
    b.h2("1.1. Giới thiệu đề tài")
    b.p(
        "Học sinh, sinh viên thường ghi chép ở nhiều nơi: vở giấy, ứng dụng ghi "
        "chú, ảnh chụp bảng. Việc ôn lại vì thế mất thời gian và dễ quên. Đề "
        "tài xây dựng ứng dụng SmartNote (Ghi Chép Thông Minh) trên điện thoại, "
        "gom việc ghi chú, chụp vở, ôn tập bằng AI và nhắc học vào một nơi."
    )
    b.p(
        "Ứng dụng cho phép viết ghi chú và nhật ký, chụp trang vở để chuyển "
        "thành chữ, phân loại theo môn học và tag, tóm tắt và tạo câu hỏi trắc "
        "nghiệm bằng AI, xuất ra tệp Word, chia sẻ cho bạn học, nhắc học đúng "
        "giờ và thống kê chuỗi ngày học. Dữ liệu lưu trên máy trước, đồng bộ "
        "lên Supabase khi có mạng."
    )
    b.h2("1.2. Mục đích của báo cáo")
    b.bullet("Mô tả kỹ thuật của sản phẩm: kiến trúc, dữ liệu, API và cách cài đặt, để người mới đọc có thể chạy lại và phát triển tiếp.")
    b.bullet("Hướng dẫn người dùng sử dụng các chức năng chính.")
    b.bullet("Tổng hợp kết quả, đối chiếu với đề cương để nghiệm thu.")
    b.bullet("Cập nhật danh sách thành viên và phân công theo tình trạng thực tế trên GitHub.")
    b.h2("1.3. Phương pháp thực hiện")
    b.p(
        "Nhóm chia công việc thành 22 issue trên GitHub, gắn nhãn sprint (S1–S4) "
        "và mức ưu tiên (P0, P1). Mỗi thành viên làm trên nhánh riêng theo định "
        "dạng feature/nhom03-65ktpm/<tính-năng>, commit bằng tài khoản của mình "
        "và mở pull request vào nhánh nhom03-65ktpm. Nhóm trưởng review rồi "
        "merge. Mã nguồn tuân theo quy định chung trong rules/AGENTS.md: Clean "
        "Architecture, không import chéo giữa các tính năng, chạy dart format, "
        "flutter analyze và flutter test trước khi mở pull request."
    )
    b.p(
        f"Số liệu trong báo cáo lấy từ kho Minh-lab/project-ptuddd, nhánh "
        f"nhom03-65ktpm, commit {COMMIT}, ngày 29/11/2026."
    )


# ===================================================================== 2
def section_2(b):
    b.h1("2. TỔNG QUAN SẢN PHẨM")
    b.h2("2.1. Thông tin chung")
    b.table_caption("Thông tin chung của sản phẩm")
    b.table(
        ["Mục", "Nội dung"],
        [
            ("Tên sản phẩm", "SmartNote – Ghi Chép Thông Minh"),
            ("Nền tảng", "Android (chính); mã nguồn Flutter có sẵn cấu hình Web"),
            ("Công nghệ", "Flutter 3.47, Dart 3.13; flutter_bloc; Drift (SQLite); Supabase Auth, Postgres, Realtime, Storage, Edge Functions; Gemini API; Google ML Kit; flutter_local_notifications"),
            ("Cách lưu dữ liệu", "Lưu trên máy trước, đồng bộ lên Supabase khi có mạng"),
            ("Kho mã nguồn", "github.com/Minh-lab/project-ptuddd, nhánh nhom03-65ktpm"),
            ("Thời gian", "16/11/2026 – 29/11/2026, 4 sprint"),
            ("Kết quả", f"18/22 issue hoàn thành; {TEST_TOTAL} test tự động qua toàn bộ"),
        ],
        widths=[4.0, 12.0],
    )
    b.h2("2.2. Người dùng")
    b.table_caption("Người dùng của ứng dụng")
    b.table(
        ["Người dùng", "Mô tả"],
        [
            ("Học sinh, sinh viên", "Tạo ghi chú, quét vở, dùng AI, đặt nhắc nhở, xem thống kê, chia sẻ và sao lưu."),
            ("Bạn học được chia sẻ", "Nhận ghi chú qua hộp thư SmartNote hoặc liên kết; chỉ xem, không sửa."),
            ("Hệ thống", "Supabase, Google ML Kit, Gemini API (qua Edge Function)."),
        ],
        widths=[4.2, 11.8],
    )
    b.h2("2.3. Chức năng chính")
    b.table_caption("Các nhóm chức năng F01–F09")
    b.table(
        ["Mã", "Chức năng", "Mô tả"],
        [
            ("F01", "Tài khoản", "Đăng ký, đăng nhập, đăng xuất bằng email."),
            ("F02", "Ghi chú và nhật ký", "Tạo, sửa, xoá, tự lưu; nhật ký hằng ngày xem theo tuần."),
            ("F03", "Môn học, tag, tìm kiếm", "Môn học có màu, gắn môn và tag, lọc, tìm theo tiêu đề và nội dung."),
            ("F04", "Quét vở", "Chụp/chọn ảnh, cắt, xoay, nhận dạng chữ, sửa và lưu kèm ảnh gốc."),
            ("F05", "Xuất Word", "Chọn nhiều ghi chú và xuất ra tệp .docx."),
            ("F06", "Tóm tắt bằng AI", "Tóm tắt ngắn, dài, gạch ý chính; lưu bản tóm tắt."),
            ("F07", "Trắc nghiệm AI, flashcard", "Tạo câu hỏi, chấm điểm, giải thích, lưu lịch sử điểm; thẻ lật ôn tập."),
            ("F08", "Nhắc nhở và thống kê", "Nhắc theo giờ (một lần, hằng ngày, theo thứ); streak và biểu đồ tuần."),
            ("F09", "Chia sẻ, đồng bộ, sao lưu", "Chia sẻ chỉ xem; đồng bộ nhiều thiết bị; sao lưu, khôi phục ZIP."),
        ],
        widths=[1.4, 4.4, 10.2],
        align_center=[0],
    )
    b.h2("2.4. Thay đổi so với đề cương")
    b.table_caption("Các điểm thay đổi so với đề cương")
    b.table(
        ["Nội dung", "Đề cương", "Thực tế"],
        [
            ("Đăng nhập", "Firebase Authentication", "Chuyển sang Supabase Auth để dùng chung phiên với cơ sở dữ liệu và Edge Function (PR #46)."),
            ("Thời gian", "8 tuần", "Rút còn 2 tuần (16/11–29/11), chia 4 sprint."),
            ("Tag", "Bảng tags và note_tags", "Lưu trong cột notes.tags (mảng chuỗi) cho gọn; thao tác đổi tên, xoá tag áp dụng trên mọi ghi chú."),
            ("Nhắc nhở", "Đồng bộ bảng reminders", "Chỉ lưu trên máy vì thông báo do từng máy tự lên lịch."),
            ("Bổ sung", "–", "Flashcard ôn tập, lưu bản tóm tắt, giao diện sáng/tối, hộp thư chia sẻ."),
        ],
        widths=[2.8, 4.4, 8.8],
    )


# ===================================================================== 3
def section_3(b):
    b.h1("3. TÀI LIỆU KỸ THUẬT")

    b.h2("3.1. Kiến trúc tổng thể")
    b.p(
        "Ứng dụng gồm hai phần: ứng dụng Flutter chạy trên điện thoại và các "
        "dịch vụ Supabase trên đám mây (Hình 1). Bên trong ứng dụng, mã nguồn "
        "chia ba lớp theo Clean Architecture; lớp dữ liệu đọc ghi Drift trên "
        "máy, gọi Supabase qua HTTPS và dùng các thư viện của thiết bị (ML Kit, "
        "thông báo). Tóm tắt và tạo câu hỏi đi qua Edge Function để khoá Gemini "
        "không nằm trong ứng dụng."
    )
    b.figure(ASSETS / "kien_truc_tong_the.png", "Kiến trúc tổng thể của SmartNote", width_cm=15.5)

    b.h2("3.2. Cấu trúc mã nguồn")
    b.p("Mã nguồn Flutter nằm trong nhom03-65ktpm/src. Các thư mục chính:", indent=False)
    b.table_caption("Cấu trúc thư mục mã nguồn")
    b.table(
        ["Thư mục", "Nội dung"],
        [
            ("lib/main.dart", "Điểm khởi động: khởi tạo Supabase, tạo AppDependencies, chạy SmartNoteApp."),
            ("lib/main_preview.dart", "Bản xem trước: dữ liệu mẫu, đăng nhập giả, AI chế độ demo."),
            ("lib/core/database", "Drift: định nghĩa bảng (tables.dart), AppDatabase, các DAO."),
            ("lib/core/di", "AppDependencies (nơi duy nhất tạo repository) và các adapter nối giữa tính năng."),
            ("lib/core/services", "AiClient (gọi máy chủ AI), cấu hình Supabase."),
            ("lib/core/navigation, theme, widgets", "Khung 4 tab, theme Cobalt & Slate, widget dùng chung."),
            ("lib/features/<tên>", "auth, notes, subjects, scan, summary, reminders, stats, backup, settings; mỗi tính năng có domain/, data/, presentation/."),
            ("test/", f"{TEST_FILES} tệp test unit và widget, chia theo cùng cấu trúc với lib/."),
            ("../supabase/functions/summarize-note", "Edge Function AI viết bằng TypeScript (Deno)."),
            ("../docs", "Tài liệu: cơ sở dữ liệu, đồng bộ, AI, UI/UX; thư mục sql/ chứa các tệp migration."),
        ],
        widths=[5.4, 10.6],
    )

    b.h2("3.3. Quy tắc phụ thuộc giữa các lớp")
    b.table_caption("Quy tắc phụ thuộc theo lớp")
    b.table(
        ["Lớp", "Được phép dùng", "Không được dùng"],
        [
            ("Domain", "Dart thuần, entity và use case của chính tính năng", "Flutter, Drift, Supabase, HTTP"),
            ("Data", "Domain của chính tính năng; Drift, Supabase, ML Kit", "Presentation"),
            ("Presentation", "Domain, Cubit, core/theme, widget dùng chung", "Gọi thẳng database hoặc API"),
        ],
        widths=[3.0, 7.2, 5.8],
    )
    b.p(
        "Luồng bắt buộc: Widget → Cubit → Use case → Repository (interface) → "
        "RepositoryImpl → Datasource. Các tính năng không import chéo; khi cần "
        "dữ liệu của nhau, tính năng khai báo interface ở lớp domain và "
        "lib/core/di nối hai bên (ví dụ NoteClassificationAdapter, "
        "ReminderNoteAdapter, StudyActivityAdapter cùng đọc ghi chú qua "
        "NoteRepository)."
    )

    b.h2("3.4. Cơ sở dữ liệu trên máy")
    b.p("Drift (SQLite) giữ bản sao dữ liệu để dùng khi mất mạng; schema hiện ở phiên bản 6.", indent=False)
    b.table_caption("Các bảng Drift trên thiết bị")
    b.table(
        ["Bảng", "Cột chính", "Mục đích"],
        [
            ("Notes", "id, title, content, subjectId, tags, kind, createdAt, updatedAt, deletedAt", "Ghi chú và nhật ký (kind = note/diary), xoá mềm"),
            ("Subjects", "id, name, color, createdAt, updatedAt, deletedAt", "Môn học, đồng bộ với bảng subjects"),
            ("NoteAttachments", "id, noteId, storagePath, croppedPath, pageOrder, ocrText", "Ảnh gốc, ảnh đã cắt và chữ OCR của ghi chú quét"),
            ("SavedSummaries", "noteId, mode, content, model, createdAt", "Bản tóm tắt AI đã lưu"),
            ("QuizScores", "id, noteId, noteTitle, correctAnswers, totalQuestions, completedAt", "Lịch sử điểm trắc nghiệm"),
            ("Reminders", "id, noteId, repeatRule, remindAt, weekdays", "Nhắc nhở học tập (chỉ lưu trên máy)"),
        ],
        widths=[3.2, 7.6, 5.2],
    )
    b.p(
        "Khi bật đồng bộ, mỗi tài khoản dùng một tệp SQLite riêng nên đổi tài "
        "khoản không lẫn dữ liệu."
    )

    b.h2("3.5. Cơ sở dữ liệu Supabase và bảo mật")
    b.p(
        "Supabase Postgres là nơi lưu dữ liệu dùng chung. Mọi bảng bật Row "
        "Level Security; chính sách so sánh user_id với auth.jwt() ->> 'sub' "
        "nên mỗi người chỉ đọc, sửa dữ liệu của mình. Cấu trúc đầy đủ ở "
        "docs/co_so_du_lieu.md."
    )
    b.table_caption("Các bảng chính trên Supabase")
    b.table(
        ["Bảng", "Mục đích"],
        [
            ("profiles", "Thông tin tài khoản, dùng để tìm người nhận khi chia sẻ qua email"),
            ("notes", "Ghi chú và nhật ký dùng chung giữa các thiết bị"),
            ("note_versions", "Phiên bản thua khi hai thiết bị cùng sửa"),
            ("subjects", "Môn học của người dùng"),
            ("note_attachments", "Thông tin ảnh quét gắn với ghi chú"),
            ("note_shares", "Bản chụp chỉ xem của ghi chú được chia sẻ"),
            ("summaries, quizzes, quiz_questions, quiz_attempts", "Theo schema đề cương; ứng dụng hiện lưu bản tóm tắt và điểm trên máy"),
            ("summary_quota", "Bộ đếm lượt gọi AI theo người dùng, chỉ máy chủ được ghi"),
            ("reminders, study_stats", "Dự phòng cho nhắc nhở và thống kê (hiện tính trên máy)"),
        ],
        widths=[6.2, 9.8],
    )
    b.bullet("Ứng dụng chỉ dùng publishable key công khai; service_role key và khoá Gemini chỉ có ở máy chủ.")
    b.bullet("Ảnh vở lưu trong bucket riêng tư note-images; chính sách Storage chỉ cho chủ sở hữu đọc, ghi, xoá.")
    b.bullet("Test test/security/no_api_key_test.dart quét mã nguồn, báo lỗi nếu thấy chuỗi giống khoá Google hoặc service_role.")

    b.h2("3.6. Đồng bộ dữ liệu")
    b.p(
        "SyncedNoteRepository gộp Drift và Supabase (Hình 2). Khi người dùng "
        "lưu, ghi chú được ghi vào Drift trước nên luôn thành công kể cả khi "
        "mất mạng; sau đó ứng dụng gọi RPC save_note_revision để đẩy lên. Thiết "
        "bị khác nhận thay đổi qua Realtime trên bảng notes."
    )
    b.figure(ASSETS / "luong_dong_bo.png", "Luồng ghi và đồng bộ một ghi chú", width_cm=15.5)
    b.bullet("Bản có updated_at mới hơn thắng, áp dụng cho cả hai chiều.")
    b.bullet("Hoà thời gian mà nội dung khác nhau thì bản trên máy chủ thắng để mọi máy hội tụ cùng kết quả.")
    b.bullet("Bản thua được lưu vào note_versions trước khi bị thay.")
    b.bullet("Xoá là xoá mềm (deleted_at), để ghi chú không bị hồi sinh khi đồng bộ lại.")
    b.bullet("Lỗi mạng: thay đổi giữ ở Drift, chỉ báo Lỗi đồng bộ và tự thử lại sau 5 giây.")

    b.h2("3.7. API Supabase")
    b.p(
        "Ứng dụng gọi Supabase qua thư viện supabase_flutter. "
        f"Bảng {b.table_no + 1} liệt kê các thành phần được dùng; các hàm RPC "
        "chạy với security definer và tự kiểm tra người gọi."
    )
    b.table_caption("Các API Supabase ứng dụng sử dụng")
    b.table(
        ["Thành phần", "Lời gọi", "Mục đích"],
        [
            ("Auth", "signUp, signInWithPassword, signOut", "Đăng ký (xác nhận qua email), đăng nhập, đăng xuất"),
            ("REST", "from('notes').select()", "Đọc ghi chú của người dùng khi đồng bộ"),
            ("REST", "from('subjects').select() / upsert()", "Đọc và đẩy môn học"),
            ("RPC", "save_note_revision(p_note jsonb)", "Ghi ghi chú, khoá dòng, lưu phiên bản thua vào note_versions"),
            ("RPC", "create_note_share_by_email(p_source_note_id, p_recipient_email, p_title, p_content, p_kind, p_tags)", "Gửi bản chụp chỉ xem vào hộp thư của email nhận"),
            ("RPC", "create_note_share(...), revoke_note_share(p_share_id)", "Tạo liên kết chỉ xem, thu hồi quyền xem"),
            ("RPC", "list_received_note_shares(), open_note_share(p_share_id)", "Hộp thư ghi chú được chia sẻ, mở bản chụp"),
            ("RPC", "sync_my_profile()", "Cập nhật hồ sơ để người khác chia sẻ được qua email"),
            ("RPC (máy chủ)", "consume_summary_quota(p_user_id)", "Trừ lượt gọi AI; chỉ Edge Function được gọi"),
            ("Realtime", "from('notes').stream(primaryKey: ['id'])", "Nhận thay đổi từ thiết bị khác"),
            ("Storage", "storage.from('note-images')", "Lưu ảnh vở; tải và xoá ảnh khi sao lưu, khôi phục"),
        ],
        widths=[2.6, 7.4, 6.0],
        font_size=9.5,
    )

    b.h2("3.8. API Edge Function AI")
    b.p(
        "Tóm tắt và tạo câu hỏi trắc nghiệm dùng chung một endpoint: Edge "
        "Function summarize-note (triển khai với tên summarize-note-supabase). "
        "Ứng dụng tự suy ra địa chỉ từ SUPABASE_URL. Luồng xử lý như Hình 3."
    )
    b.figure(ASSETS / "luong_goi_ai.png", "Luồng gọi tóm tắt và trắc nghiệm AI", width_cm=15.5)
    b.h3("Yêu cầu")
    b.code("POST {SUPABASE_URL}/functions/v1/summarize-note-supabase")
    b.code("Authorization: Bearer <access token phiên Supabase>")
    b.code("Content-Type: application/json; charset=utf-8")
    b.code('{ "noteId": "…", "title": "…", "text": "…", "mode": "short" }')
    b.p(
        "Trường mode nhận short, long, bullets (tóm tắt) hoặc quiz (trắc "
        "nghiệm). Nội dung tối đa 30.000 ký tự, tiêu đề tối đa 200 ký tự. Với "
        "quiz, ứng dụng chỉ gửi khi ghi chú có ít nhất 20 từ."
    )
    b.h3("Phản hồi")
    b.code('Tóm tắt:    { "summary": "…", "model": "gemini-…" }')
    b.code('Trắc nghiệm: { "quiz": [ { "question": "…", "options": ["…","…","…","…"],')
    b.code('                "correctIndex": 0, "explanation": "…" } ], "model": "…" }')
    b.p(
        "Máy chủ trả 5–10 câu, mỗi câu bốn phương án khác nhau; phản hồi sai "
        "cấu trúc bị từ chối thay vì hiển thị đề sai."
    )
    b.table_caption("Mã lỗi của Edge Function và cách ứng dụng xử lý")
    b.table(
        ["HTTP", "Mã", "Ý nghĩa và thông báo trên ứng dụng"],
        [
            ("401", "unauthorized", "Phiên đăng nhập không hợp lệ hoặc hết hạn"),
            ("405", "method_not_allowed", "Chỉ nhận POST (và OPTIONS cho CORS)"),
            ("413", "–", "Ghi chú quá dài, cần chia nhỏ"),
            ("429", "quota_exceeded", "Hết lượt: tối đa 10 lượt mỗi giờ cho mỗi tài khoản"),
            ("502", "empty_summary, invalid_quiz, service_unavailable", "AI trả kết quả rỗng, đề sai cấu trúc hoặc dịch vụ lỗi"),
            ("504", "timeout", "Gemini phản hồi quá 12,5 giây"),
        ],
        widths=[1.6, 5.6, 8.8],
        align_center=[0],
    )
    b.p(
        "Phía ứng dụng, AiClient chờ tối đa 15 giây và chuyển mọi lỗi thành "
        "thông báo tiếng Việt (mất mạng, hết thời gian, ghi chú rỗng, chưa cấu "
        "hình máy chủ). Khi không có máy chủ, bản preview dùng chế độ demo trích "
        "câu trên máy và có ghi nhãn demo."
    )

    b.h2("3.9. Cấu hình và biến môi trường")
    b.table_caption("Biến cấu hình của ứng dụng và máy chủ")
    b.table(
        ["Biến", "Nơi đặt", "Ý nghĩa"],
        [
            ("SUPABASE_URL", "--dart-define (có mặc định)", "Địa chỉ project Supabase của nhóm"),
            ("SUPABASE_PUBLISHABLE_KEY", "--dart-define (có mặc định)", "Khoá công khai, an toàn để nằm trong ứng dụng"),
            ("SMARTNOTE_ENABLE_SYNC", "--dart-define", "true để bật đồng bộ ghi chú nhiều thiết bị"),
            ("GEMINI_API_KEY", "Edge Function Secrets", "Khoá Gemini; không bao giờ nằm trong ứng dụng"),
            ("GEMINI_MODEL", "Edge Function Secrets", "Tuỳ chọn, mặc định gemini-3.5-flash-lite"),
            ("SUPABASE_SERVICE_ROLE_KEY", "Do Supabase cấp cho Edge Function", "Chỉ máy chủ dùng để gọi consume_summary_quota"),
        ],
        widths=[5.2, 4.8, 6.0],
        font_size=9.5,
    )


# ===================================================================== 4
def section_4(b):
    b.h1("4. HƯỚNG DẪN CÀI ĐẶT VÀ CHẠY")
    b.h2("4.1. Yêu cầu môi trường")
    b.bullet("Flutter SDK 3.47 (khai báo trong src/.fvmrc, khuyến nghị dùng FVM), Dart 3.13.")
    b.bullet("Android Studio kèm Android SDK, JDK 17, Git.")
    b.bullet("Điện thoại hoặc máy ảo Android 8.0 trở lên; Android 13+ để thử quyền thông báo.")
    b.bullet("Máy tính nên có từ 8 GB RAM khi chạy cùng máy ảo.")
    b.h2("4.2. Lấy mã nguồn và chạy ứng dụng")
    for line in (
        "git clone https://github.com/Minh-lab/project-ptuddd.git",
        "cd project-ptuddd",
        "git checkout --track origin/nhom03-65ktpm",
        "cd nhom03-65ktpm/src",
        "flutter pub get",
        "flutter run",
    ):
        b.code(line)
    b.p(
        "Địa chỉ Supabase và publishable key của nhóm đã có giá trị mặc định nên "
        "chạy được ngay. Dùng project khác thì thêm --dart-define=SUPABASE_URL=... "
        "và --dart-define=SUPABASE_PUBLISHABLE_KEY=...; bật đồng bộ bằng "
        "--dart-define=SMARTNOTE_ENABLE_SYNC=true."
    )
    b.h2("4.3. Bản xem trước không cần máy chủ")
    b.code("flutter run -t lib/main_preview.dart")
    b.p("Bản này có dữ liệu mẫu, đăng nhập bằng email và mật khẩu bất kỳ hợp lệ, AI chạy chế độ demo.")
    b.h2("4.4. Thiết lập Supabase")
    b.p("Khi dựng project Supabase mới, chạy lần lượt các tệp trong docs/sql/ bằng SQL Editor:", indent=False)
    b.table_caption("Thứ tự chạy các tệp migration")
    b.table(
        ["STT", "Tệp", "Nội dung"],
        [
            ("1", "20261121_tao_bang_co_ban.sql", "Tạo bảng cơ bản, index, bật RLS và policy"),
            ("2", "20261126_chia_se_ghi_chu_chi_xem.sql", "Chia sẻ chỉ xem, policy ghi chú"),
            ("3", "20261126_chia_se_bang_email_hop_thu.sql", "Chia sẻ qua email và hộp thư"),
            ("4", "20261126_mo_ban_chup_ghi_chu_duoc_chia_se.sql", "Mở bản chụp ghi chú được chia sẻ"),
            ("5", "20261127_dong_bo_phien_ban_ghi_chu.sql", "note_versions, save_note_revision, Realtime"),
            ("6", "20261127_gioi_han_tom_tat.sql", "summary_quota, consume_summary_quota"),
            ("7", "20261129_bucket_anh_sao_luu.sql", "Bucket note-images và policy Storage"),
        ],
        widths=[1.2, 7.6, 7.2],
        align_center=[0],
    )
    b.p("Trong Authentication, bật đăng nhập Email/Password và xác nhận email.")
    b.h2("4.5. Triển khai Edge Function AI")
    b.code("supabase secrets set GEMINI_API_KEY=<khoá Gemini>")
    b.code("supabase functions deploy summarize-note-supabase --project-ref <mã project>")
    b.p(
        "Chạy lệnh từ thư mục nhom03-65ktpm/. Trước khi phát hành, kiểm tra hợp "
        "đồng bằng deno test supabase/functions/summarize-note/handler_test.ts."
    )
    b.h2("4.6. Đóng gói APK")
    b.code("flutter build apk --release")
    b.p(
        "Tệp nằm tại build/app/outputs/flutter-apk/app-release.apk. Nếu máy ít "
        "RAM, giảm bộ nhớ Gradle khi build bằng tham số "
        "-Dorg.gradle.jvmargs=-Xmx2g."
    )
    b.h2("4.7. Kiểm tra mã nguồn")
    for line in ("dart format lib test", "flutter analyze", "flutter test"):
        b.code(line)
    b.p(f"Trên commit {COMMIT}: flutter analyze không có lỗi; flutter test qua {TEST_TOTAL}/{TEST_TOTAL} test.")


# ===================================================================== 5
def section_5(b):
    b.h1("5. HƯỚNG DẪN SỬ DỤNG")
    b.p("Tên nút trong hướng dẫn được đặt trong ngoặc kép, giống chữ hiển thị trên ứng dụng.")

    b.h2("5.1. Tài khoản")
    b.numbered(1, "Mở ứng dụng, bấm “Chưa có tài khoản? Đăng ký”, nhập email, mật khẩu (tối thiểu 6 ký tự), nhập lại mật khẩu, bấm “Tạo tài khoản”.")
    b.numbered(2, "Mở email để xác nhận, quay lại ứng dụng, nhập email và mật khẩu, bấm “Đăng nhập”.")
    b.numbered(3, "Đăng xuất: tab Cài đặt → “Đăng xuất” → xác nhận.")

    b.h2("5.2. Màn hình chính")
    b.p(
        "Thanh dưới có bốn tab: Ghi chú, Nhật ký, Thống kê, Cài đặt; nút tròn ở "
        "giữa mở Quét vở. Tab Ghi chú có ô “Tìm trong ghi chú”, các lối tắt "
        "“Trắc nghiệm AI”, “Ôn tập / Flashcard”, “Tóm tắt AI”, nút “Hộp thư” và "
        "nút “Bộ lọc và công cụ”."
    )

    b.h2("5.3. Ghi chú và nhật ký")
    b.numbered(1, "Bấm “+” để tạo ghi chú, nhập Tiêu đề và Nội dung. Ứng dụng tự lưu, góc trên hiện “Đang lưu…” rồi “Đã lưu”.")
    b.numbered(2, "Bấm vào thẻ để sửa; trong ghi chú chọn “Xoá ghi chú” để xoá.")
    b.numbered(3, "Tab Nhật ký hiện bảy ngày của tuần; chạm một ngày để viết, dùng “Tuần trước”, “Tuần sau” hoặc “Chọn ngày” để xem lại.")

    b.h2("5.4. Tìm kiếm, môn học và tag")
    b.numbered(1, "Gõ từ khoá vào ô tìm kiếm để lọc theo tiêu đề và nội dung; chọn chip dưới “Theo chủ đề” để lọc.")
    b.numbered(2, "Mở “Bộ lọc và công cụ” → biểu tượng nhãn → màn “Phân loại ghi chú”.")
    b.numbered(3, "Bấm biểu tượng quản lý ở góc trên → “Môn học & tag” → “Thêm môn học”, nhập tên, chọn màu, “Lưu”.")
    b.numbered(4, "Bấm biểu tượng nhãn cuối mỗi ghi chú để chọn môn và thêm tag; lọc bằng “Tất cả”, “Chưa phân loại”, tên môn hoặc #tag.")

    b.h2("5.5. Quét vở")
    b.numbered(1, "Bấm nút tròn Quét vở, chọn “Chụp ảnh bằng Camera” hoặc “Chọn ảnh từ thư viện” (cho phép quyền khi được hỏi).")
    b.numbered(2, "Ở “Cắt & Căn chỉnh vở”, kéo khung vừa trang vở, dùng “Xoay 90°” nếu cần.")
    b.numbered(3, "Bấm “Tiếp tục OCR”, sửa chữ ở “So sánh & Sửa văn bản”, nhập tiêu đề rồi “Lưu thành ghi chú”.")
    b.p("Ghi chú được lưu kèm ảnh gốc; ảnh mờ thì chọn “Chụp lại ảnh” hoặc “Nhập thủ công”.")

    b.h2("5.6. Tóm tắt, trắc nghiệm và flashcard")
    b.numbered(1, "Trong ghi chú bấm “Tóm tắt”, chọn “Ngắn”, “Dài” hoặc “Gạch ý chính”, bấm “Tóm tắt” (thường dưới 15 giây); lưu để xem lại ở “Bản tóm tắt đã lưu”.")
    b.numbered(2, "Bấm “Trắc nghiệm AI”, chọn ghi chú (ít nhất 20 từ), trả lời rồi “Nộp bài và lưu điểm”; xem đáp án, giải thích và “Lịch sử điểm”.")
    b.numbered(3, "Bấm “Ôn tập / Flashcard”, chọn ghi chú, chạm thẻ để lật giữa tiêu đề và nội dung.")
    b.p("Các chức năng AI cần mạng, tối đa 10 lượt mỗi giờ; khi lỗi có nút thử lại.")

    b.h2("5.7. Xuất Word và chia sẻ")
    b.numbered(1, "Nhấn giữ một thẻ để chọn, chạm thêm thẻ khác, bấm “Xuất Word”, chọn nơi lưu hoặc ứng dụng để gửi.")
    b.numbered(2, "Trong ghi chú chọn “Chia sẻ ghi chú”: nhập email rồi “Gửi vào hộp thư”, hoặc “Sao chép liên kết chỉ xem”.")
    b.numbered(3, "Người nhận mở “Hộp thư” để xem; chủ ghi chú bấm “Thu hồi quyền xem” để dừng chia sẻ.")

    b.h2("5.8. Nhắc nhở học tập")
    b.numbered(1, "Tab Cài đặt → “Nhắc nhở” → “Thêm nhắc nhở”, chọn ghi chú cần ôn.")
    b.numbered(2, "Chọn “Một lần” (ngày và giờ), “Hằng ngày” (giờ) hoặc “Theo thứ” (các thứ và giờ), bấm “Lưu nhắc nhở”, cho phép thông báo.")
    b.numbered(3, "Đến giờ, chạm thông báo “Đến giờ ôn bài rồi” để mở đúng ghi chú, kể cả khi ứng dụng đã đóng.")
    b.p("Nếu thông báo bị tắt, màn hình hiện hướng dẫn và nút “Mở cài đặt”.")

    b.h2("5.9. Thống kê")
    b.p(
        "Tab Thống kê có thẻ streak (số ngày học liên tiếp, kỷ lục, dải bảy "
        "ngày), ba ô số liệu (tổng ghi chú, nhật ký, ngày học trong tháng), biểu "
        "đồ ghi chú theo tuần có so sánh với tuần trước và biểu đồ 8 tuần gần "
        "nhất. Một ngày học là ngày có ít nhất một ghi chú hoặc nhật ký mới. "
        "Bấm “Xem dạng bảng” để đọc số liệu dạng bảng."
    )

    b.h2("5.10. Đồng bộ, sao lưu và giao diện")
    b.numbered(1, "Tab Cài đặt, mục “Đồng bộ” cho biết trạng thái: Đang đồng bộ, Đã đồng bộ, Đang lưu trên thiết bị hoặc Lỗi đồng bộ.")
    b.numbered(2, "“Sao lưu và khôi phục” → “Sao lưu dữ liệu” để tạo tệp ZIP; “Khôi phục từ tệp ZIP” để nhập lại (chỉ thêm phần còn thiếu).")
    b.numbered(3, "Mục “Giao diện” chọn Sáng, Tối hoặc Theo hệ thống.")

    b.h2("5.11. Lỗi thường gặp")
    b.table_caption("Lỗi thường gặp và cách xử lý")
    b.table(
        ["Hiện tượng", "Cách xử lý"],
        [
            ("AI báo không kết nối được hoặc hết lượt", "Kiểm tra mạng rồi thử lại; hết lượt thì chờ khoảng một giờ."),
            ("Không nhận dạng được chữ", "Chụp lại nơi đủ sáng, cắt sát trang vở, hoặc “Nhập thủ công”."),
            ("Không thấy thông báo nhắc nhở", "Bật quyền thông báo (nút “Mở cài đặt”); Android 14+ bật thêm quyền báo thức và lời nhắc."),
            ("Đồng bộ báo lỗi", "Ghi chú vẫn lưu trên máy; ứng dụng tự thử lại khi có mạng."),
        ],
        widths=[5.8, 10.2],
    )


# ===================================================================== 6
ISSUES = [
    ("#1", "Khởi tạo dự án, Clean Architecture", "Nguyễn Minh", DONE, "PR #24"),
    ("#2", "Đăng nhập, đăng ký, đăng xuất", "Nguyễn Minh", DONE, "PR #25, #27, #46"),
    ("#3", "Ghi chú CRUD và tự lưu", "Nguyễn Tiến Đạt", DONE, "PR #26"),
    ("#4", "UI/UX nền tảng", "Nguyễn Minh", DONE, "PR #29, #41, #52, #53"),
    ("#5", "Nhật ký hằng ngày", "Nguyễn Tiến Đạt", DONE, "PR #42, #43"),
    ("#6", "Phân loại theo môn học và tag", "Mông Thị Bích Hạnh", DONE, "PR #42, #43"),
    ("#7", "Tìm kiếm ghi chú", "Dương Hải Đăng", DONE, "PR #50"),
    ("#8", "Quét vở, cắt ảnh", "Nguyễn Hữu Quân", DONE, "PR #44, #47, #54"),
    ("#9", "OCR bằng ML Kit", "Nguyễn Hữu Quân", DONE, "PR #45, #47, #54"),
    ("#10", "Nhắc nhở học tập", "Mông Thị Bích Hạnh", DONE, "PR #42, #43"),
    ("#11", "Xuất Word", "Nguyễn Tiến Đạt", DONE, "PR #42, #43"),
    ("#12", "Tóm tắt AI", "Nguyễn Minh", DONE, "PR #29, #52"),
    ("#13", "Trắc nghiệm AI, lưu điểm", "Nguyễn Tiến Đạt", DONE, "PR #32"),
    ("#14", "Chia sẻ chỉ xem", "Dương Hải Đăng", DONE, "PR #50"),
    ("#15", "Bản Web", "Chưa phân công", TODO, "Issue đã đóng nhưng chưa kiểm chứng chạy trên trình duyệt"),
    ("#16", "Sao lưu và khôi phục", "Dương Hải Đăng", DONE, "PR #50 (issue còn mở)"),
    ("#17", "Thống kê tuần và streak", "Mông Thị Bích Hạnh", DONE, "PR #42, #43"),
    ("#18", "Bộ kiểm thử", "Chưa phân công", PARTIAL, f"{TEST_TOTAL} test unit/widget; chưa có integration test"),
    ("#19", "Đóng gói APK và CI", "Nguyễn Hữu Quân", PARTIAL, "Build APK bằng lệnh; chưa có GitHub Actions"),
    ("#20", "Tài liệu, báo cáo cuối kỳ", "Mông Thị Bích Hạnh", DONE, "Báo cáo này, docs/"),
    ("#21", "(P1) Đồng bộ đa thiết bị", "Nguyễn Minh", DONE, "PR #29"),
    ("#22", "(P1) Gợi ý tag bằng AI", "Dương Hải Đăng", TODO, "Issue đã đóng nhưng chưa có mã nguồn"),
]


def section_6(b):
    b.h1("6. KẾT QUẢ THỰC HIỆN VÀ NGHIỆM THU")
    b.h2("6.1. Kết quả theo từng đầu việc")
    done = sum(1 for r in ISSUES if r[3] == DONE)
    partial = sum(1 for r in ISSUES if r[3] == PARTIAL)
    todo = sum(1 for r in ISSUES if r[3] == TODO)
    b.p(
        f"Bảng {b.table_no + 1} ghi trạng thái từng issue dựa trên mã nguồn đã "
        "nằm trong nhánh nhom03-65ktpm, không chỉ dựa vào trạng thái đóng/mở "
        "của issue trên GitHub."
    )
    b.table_caption("Trạng thái nghiệm thu từng issue")
    b.grid(["Issue", "Nội dung", "Phụ trách", "Trạng thái", "Minh chứng"],
           ISSUES, [1.3, 4.6, 3.6, 2.1, 4.4], center=[0, 3])
    b.p(
        f"Tổng kết: {done}/22 issue hoàn thành, {partial} hoàn thành một phần, "
        f"{todo} chưa làm. Cả 9 nhóm chức năng F01–F09 đều có trên ứng dụng. "
        "Trên GitHub, #15 và #22 đã bị đóng dù chưa có sản phẩm kiểm chứng, còn "
        "#16 đã xong nhưng issue vẫn mở; nhóm cần chỉnh lại cho khớp."
    )
    b.h2("6.2. Đối chiếu mục tiêu của đề cương")
    b.table_caption("Đối chiếu mục tiêu M1–M6")
    b.grid(
        ["Mã", "Mục tiêu", "Kết quả đạt được", "Đánh giá"],
        [
            ("M1", "Ghi chú, nhật ký, môn học, tag, tìm kiếm", "Tạo, sửa, xoá, tự lưu; nhật ký theo tuần; môn học có màu và tag; tìm theo tiêu đề và nội dung.", DONE),
            ("M2", "Quét vở, nhận dạng chữ", "Chụp/chọn ảnh, cắt, xoay, OCR tiếng Việt, sửa chữ, lưu ảnh gốc; hiển thị thời gian nhận dạng.", DONE),
            ("M3", "Xuất Word", "Chọn nhiều ghi chú, xuất .docx tiếng Việt, chia sẻ tệp.", DONE),
            ("M4", "Tóm tắt bằng AI", "Ba kiểu tóm tắt qua Edge Function; giới hạn lượt; báo lỗi khi mất mạng; lưu bản tóm tắt.", DONE),
            ("M5", "Trắc nghiệm bằng AI", "Tạo 5–10 câu, chấm điểm, giải thích, lưu lịch sử; thêm flashcard.", DONE),
            ("M6", "Nhắc nhở, thói quen, chia sẻ, sao lưu", "Nhắc theo giờ, mở đúng ghi chú; streak, biểu đồ tuần; chia sẻ chỉ xem có thu hồi; sao lưu ZIP.", DONE),
        ],
        [1.3, 4.2, 8.4, 2.1], center=[0, 3],
    )
    b.h2("6.3. Đối chiếu sản phẩm bàn giao")
    b.table_caption("Đối chiếu sản phẩm bàn giao D1–D6")
    b.grid(
        ["Mã", "Sản phẩm", "Kết quả", "Đánh giá"],
        [
            ("D1", "Mã nguồn", "Trên GitHub, làm theo pull request, không lộ khoá bí mật.", DONE),
            ("D2", "Bản cài APK", "Build và cài chạy được trên máy ảo Android; chưa có bản release tự động.", PARTIAL),
            ("D3", "Tài liệu kỹ thuật", "Mục 3–4 báo cáo này; docs/ (cơ sở dữ liệu, đồng bộ, AI, UI/UX); rules/AGENTS.md.", DONE),
            ("D4", "Bộ kiểm thử", f"{TEST_TOTAL} test unit/widget qua toàn bộ; chưa có integration test và CI.", PARTIAL),
            ("D5", "Báo cáo và demo", "Báo cáo này (DOCX, PDF); demo trực tiếp trên ứng dụng.", DONE),
            ("D6", "Hướng dẫn cài đặt", "Mục 4 báo cáo này và danhsachnhom.md mục 5.", DONE),
        ],
        [1.3, 3.4, 9.2, 2.1], center=[0, 3],
    )
    b.h2("6.4. Kết quả kiểm thử")
    b.p(
        f"Chạy flutter test trên commit {COMMIT}: {TEST_TOTAL}/{TEST_TOTAL} test "
        f"qua; flutter analyze không có lỗi. Bộ test gồm {TEST_FILES} tệp, phân "
        f"bố như Bảng {b.table_no + 1}."
    )
    b.table_caption("Phân bố bộ kiểm thử theo nhóm chức năng")
    b.table(
        ["Nhóm", "Số tệp", "Nội dung kiểm thử chính"],
        [
            ("Ghi chú (notes)", "13", "CRUD, tự lưu, đồng bộ, chia sẻ, xuất Word, trắc nghiệm, mở ghi chú từ thông báo"),
            ("Quét vở (scan)", "10", "Chọn ảnh, cắt ảnh, OCR, ảnh mờ, lưu ảnh gốc"),
            ("Tóm tắt (summary)", "4", "Gọi máy chủ AI, xử lý lỗi, lưu bản tóm tắt"),
            ("Môn học, tag (subjects)", "4", "Quy tắc phân loại, bộ lọc, đồng bộ môn học"),
            ("Nhắc nhở (reminders)", "3", "Tính lần nhắc kế tiếp, lên lịch và huỷ thông báo"),
            ("Thống kê (stats)", "2", "Tính streak, thống kê tuần, màn Thống kê"),
            ("Tài khoản, sao lưu", "5", "Đăng nhập, đăng ký, sao lưu và khôi phục"),
            ("Lõi, điều hướng (core)", "11", "Database, dịch vụ, điều hướng, giao diện co giãn"),
            ("Bảo mật", "1", "Quét mã nguồn chống lộ khoá API"),
        ],
        widths=[4.2, 1.6, 10.2],
        align_center=[1],
    )
    b.p(
        "Edge Function có test riêng bằng Deno (handler_test.ts, "
        "verify_user_test.ts). Nhóm cũng cài bản build lên máy ảo Android "
        "(Pixel 6, Android 17) và thử các luồng chính."
    )
    b.h2("6.5. Yêu cầu phi chức năng")
    b.table_caption("Đánh giá yêu cầu phi chức năng")
    b.table(
        ["Nhóm", "Kết quả"],
        [
            ("Hoạt động khi mất mạng", "Ghi chú, môn học, nhắc nhở, điểm lưu trên Drift; AI báo rõ khi cần mạng."),
            ("Bảo mật", "RLS mọi bảng; chỉ dùng khoá công khai; khoá Gemini ở máy chủ; test chống lộ khoá."),
            ("Ổn định", "Tự lưu; đồng bộ tự thử lại; lỗi AI có nút thử lại."),
            ("Dễ bảo trì", "Clean Architecture; analyze không lỗi; có tài liệu kiến trúc và dữ liệu."),
            ("Tốc độ", "Có hiển thị thời gian OCR và chờ AI; chưa đo hiệu năng có hệ thống trên nhiều máy."),
        ],
        widths=[4.2, 11.8],
    )
    b.h2("6.6. Phần chưa hoàn thành và hướng phát triển")
    b.bullet("Bản Web (#15): kiểm tra và hoàn thiện giao diện trên trình duyệt.")
    b.bullet("Integration test và CI (#18, #19): kiểm thử luồng đầy đủ, GitHub Actions tự chạy test và build APK.")
    b.bullet("Gợi ý tag bằng AI (#22): dùng Edge Function sẵn có để đề xuất tag.")
    b.bullet("Đồng bộ nhắc nhở lên Supabase; màn khôi phục lịch sử phiên bản ghi chú.")
    b.bullet("Chế độ dùng thử không cần tài khoản cho người dùng Khách như đề cương.")


# ===================================================================== 7
def section_7(b):
    b.h1("7. THÀNH VIÊN VÀ PHÂN CÔNG")
    b.h2("7.1. Danh sách thành viên")
    b.table_caption("Danh sách thành viên nhóm 03")
    b.table(
        ["STT", "Họ và tên", "Mã sinh viên", "Tài khoản GitHub", "Vai trò"],
        [(str(i), n, c, g, r) for i, (n, c, g, r) in enumerate(MEMBERS, start=1)],
        widths=[1.2, 4.6, 3.2, 4.0, 3.0],
        align_center=[0, 2],
    )
    b.h2("7.2. Phân công và kết quả thực tế")
    b.p("Trạng thái cập nhật theo nhánh nhom03-65ktpm trên GitHub ngày 29/11/2026.", indent=False)
    b.table_caption("Phân công và kết quả thực tế của từng thành viên")
    b.grid(
        ["Thành viên", "Issue", "Kết quả", "Minh chứng chính"],
        [
            ("Nguyễn Minh\n(nhóm trưởng)", "#1, #2, #4, #12, #21",
             "Hoàn thành cả 5. Khởi tạo dự án, kiến trúc; đăng nhập (chuyển sang Supabase Auth); giao diện Cobalt & Slate; tóm tắt AI và Edge Function; đồng bộ đa thiết bị; review và tích hợp pull request.",
             "PR #24, #25, #27, #29, #41, #42, #43, #46, #50, #52, #53"),
            ("Nguyễn Tiến Đạt", "#3, #5, #11, #13",
             "Hoàn thành cả 4. Ghi chú CRUD và tự lưu; nhật ký hằng ngày; xuất Word; trắc nghiệm AI và lưu điểm.",
             "PR #26, #32; commit gộp qua #42, #43"),
            ("Mông Thị Bích Hạnh", "#6, #10, #17, #20",
             "Hoàn thành cả 4. Phân loại môn học và tag (đồng bộ Supabase); nhắc nhở bằng thông báo cục bộ; thống kê tuần và streak; tài liệu và báo cáo cuối kỳ.",
             "Commit ac68703, e80a2c3, 7ca62fa gộp qua #42, #43"),
            ("Nguyễn Hữu Quân", "#8, #9, #19",
             "Hoàn thành #8, #9; #19 một phần (build APK được, chưa có CI). Quét vở, cắt ảnh; OCR ML Kit, lưu ảnh gốc.",
             "PR #44, #45, #47, #54"),
            ("Dương Hải Đăng", "#7, #14, #16, #22",
             "Hoàn thành #7, #14, #16; #22 chưa làm. Tìm kiếm; chia sẻ chỉ xem qua hộp thư và liên kết; sao lưu và khôi phục ZIP.",
             "Commit gộp qua PR #50"),
        ],
        [3.2, 2.8, 6.4, 3.6], size=9.5,
    )
    b.p(
        "Issue #15 (bản Web) và #18 (bộ kiểm thử) không có người phụ trách; mỗi "
        "thành viên tự viết test cho phần của mình. Đóng góp của mỗi thành viên "
        "được nhóm thống nhất là 100% theo danhsachnhom.md."
    )
    b.h2("7.3. Quy trình phối hợp")
    b.p(
        "Mỗi issue làm trên một nhánh riêng và một commit chính, commit bằng "
        "tài khoản GitHub của thành viên, không dùng tài khoản chung. Do các "
        "nhánh phát triển song song, nhóm trưởng tạo pull request tích hợp "
        "(#42, #50) để gộp và giải quyết xung đột, sau đó dùng PR #43 để ghi "
        "nhận commit gốc của từng thành viên vào lịch sử nhánh nhóm. Vì vậy "
        "một số pull request riêng (#28, #31, #38, #39, #40, #49) được đóng mà "
        "không merge trực tiếp nhưng mã nguồn vẫn có trong nhánh nhóm."
    )


# ===================================================================== 8
def section_8(b):
    b.h1("8. KẾT LUẬN")
    b.p(
        "Sau bốn sprint, nhóm hoàn thành ứng dụng SmartNote với đủ chín nhóm "
        "chức năng chính: ghi chú và nhật ký, phân loại và tìm kiếm, quét vở, "
        "xuất Word, tóm tắt và trắc nghiệm bằng AI, nhắc nhở và thống kê, chia "
        "sẻ, đồng bộ và sao lưu. Ứng dụng chạy trên Android, dùng được khi mất "
        "mạng và đồng bộ lên Supabase khi có mạng."
    )
    b.p(
        f"Mã nguồn theo Clean Architecture, có {TEST_TOTAL} test tự động qua toàn "
        "bộ và không có lỗi phân tích tĩnh; khoá bí mật được giữ ở máy chủ. Phần "
        "còn thiếu là bản Web, integration test, CI và gợi ý tag bằng AI, đã ghi "
        "ở mục 6.6 để phát triển tiếp."
    )
    b.p(
        "Qua dự án, các thành viên thực hành làm việc nhóm trên GitHub theo "
        "issue và pull request, tổ chức dữ liệu cục bộ kết hợp đám mây có RLS, "
        "dùng ML Kit, gọi AI qua máy chủ trung gian, viết kiểm thử và tài liệu "
        "bàn giao."
    )


def references(b):
    b.h1("TÀI LIỆU THAM KHẢO")
    refs = [
        "Flutter documentation. https://docs.flutter.dev",
        "Dart language documentation. https://dart.dev/guides",
        "flutter_bloc (Bloc library). https://bloclibrary.dev",
        "Drift – Reactive persistence library for Dart. https://drift.simonbinder.eu",
        "Supabase documentation: Auth, Database, Row Level Security, Realtime, Storage, Edge Functions. https://supabase.com/docs",
        "Google ML Kit Text Recognition v2. https://developers.google.com/ml-kit/vision/text-recognition/v2",
        "Gemini API documentation. https://ai.google.dev/gemini-api/docs",
        "flutter_local_notifications. https://pub.dev/packages/flutter_local_notifications",
        "Nhóm 03 – 65KTPM. Đề cương chi tiết dự án cuối kỳ, docs/de_cuong_project/.",
        "Nhóm 03 – 65KTPM. Quy định làm việc rules/AGENTS.md và tài liệu docs/ trong kho mã nguồn.",
    ]
    for i, ref in enumerate(refs, start=1):
        b.numbered(i, ref)


def appendix_a(b):
    b.h1("PHỤ LỤC A. DANH SÁCH TÀI LIỆU TRONG KHO MÃ NGUỒN")
    b.table_caption("Tài liệu kèm theo trong thư mục nhom03-65ktpm")
    b.table(
        ["Tệp", "Nội dung"],
        [
            ("README.md", "Giới thiệu nhóm, cách chạy nhanh, liên kết bảng tiến độ"),
            ("danhsachnhom.md", "Thành viên, phân công và trạng thái, hướng dẫn thiết lập môi trường"),
            ("rules/AGENTS.md", "Quy định kiến trúc, đặt tên nhánh, commit, kiểm tra trước khi mở PR"),
            ("docs/co_so_du_lieu.md", "Schema Supabase, RLS, ánh xạ xuống Drift, lịch sử thay đổi"),
            ("docs/dong_bo_du_lieu.md", "Kiến trúc và quy tắc đồng bộ đa thiết bị"),
            ("docs/tom_tat_ai.md", "Hợp đồng API AI, mã lỗi, triển khai Edge Function"),
            ("docs/ui_ux.md, bao_cao_ui_ux.md", "Hệ thống thiết kế giao diện và báo cáo UI/UX"),
            ("docs/ke_hoach_cong_viec.md", "Kế hoạch theo sprint và issue"),
            ("docs/sql/", "Các tệp migration Supabase theo ngày"),
            ("docs/de_cuong_project/", "Đề cương chi tiết (DOCX, PDF) và mã dựng tài liệu"),
            ("docs/bao_cao_cuoi_ky/", "Báo cáo cuối kỳ này (DOCX, PDF) và mã dựng tài liệu"),
        ],
        widths=[5.6, 10.4],
    )


def build():
    make_all()
    b = FinalReportBuilder()
    b.add_cover(MEMBERS)
    b.add_toc()
    for section in (section_1, section_2, section_3, section_4, section_5,
                    section_6, section_7, section_8, references, appendix_a):
        section(b)
    return b


def main():
    b = build()
    b.save(OUTPUT)
    print(f"Đã tạo: {OUTPUT}")


if __name__ == "__main__":
    main()
