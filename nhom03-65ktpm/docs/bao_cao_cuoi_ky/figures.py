# -*- coding: utf-8 -*-
"""Vẽ các hình minh hoạ cho báo cáo cuối kỳ (đen trắng, cùng kiểu đề cương)."""

from __future__ import annotations

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import FancyArrowPatch, Rectangle  # noqa: E402

ASSET_DIR = Path(__file__).resolve().parent / "assets"


def _setup(figsize, xlim, ylim):
    plt.rcParams["font.family"] = "DejaVu Sans"
    fig, ax = plt.subplots(figsize=figsize)
    ax.set_xlim(0, xlim)
    ax.set_ylim(0, ylim)
    ax.axis("off")
    return fig, ax


def _box(ax, x, y, w, h, title, subtitle=None, fill="white", fontsize=10.5):
    ax.add_patch(Rectangle((x, y), w, h, facecolor=fill, edgecolor="black",
                           linewidth=1.1, zorder=2))
    if subtitle:
        ax.text(x + w / 2, y + h * 0.66, title, ha="center", va="center",
                fontsize=fontsize, fontweight="bold", zorder=3)
        ax.text(x + w / 2, y + h * 0.28, subtitle, ha="center", va="center",
                fontsize=fontsize - 1.8, zorder=3)
    else:
        ax.text(x + w / 2, y + h / 2, title, ha="center", va="center",
                fontsize=fontsize, fontweight="bold", zorder=3)


def _arrow(ax, start, end, dashed=False, both=False):
    ax.add_patch(FancyArrowPatch(
        start, end, arrowstyle="<|-|>" if both else "-|>", mutation_scale=11,
        linewidth=1.05, linestyle=(0, (4, 2)) if dashed else "-",
        color="black", zorder=4, shrinkA=0, shrinkB=0))


def _label(ax, x, y, text, size=8.2, rotation=0):
    ax.text(x, y, text, ha="center", va="center", fontsize=size, rotation=rotation,
            bbox=dict(facecolor="white", edgecolor="none", pad=0.8), zorder=5)


def _save(fig, name):
    ASSET_DIR.mkdir(parents=True, exist_ok=True)
    out = ASSET_DIR / name
    fig.savefig(out, dpi=300, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    return out


def architecture():
    """Hình kiến trúc tổng thể: ứng dụng Flutter và các dịch vụ."""
    fig, ax = _setup((9.4, 5.6), 13.4, 8.0)

    _box(ax, 0.3, 1.0, 7.6, 6.7, "", fill="#FAFAFA")
    ax.text(4.1, 7.42, "Ứng dụng SmartNote (Flutter, Android)", ha="center",
            va="center", fontsize=10.5, fontweight="bold")
    _box(ax, 0.7, 5.75, 6.8, 1.1, "Presentation",
         "Pages • Widgets • Cubit (flutter_bloc)", fill="white")
    _box(ax, 0.7, 4.25, 6.8, 1.1, "Domain",
         "Entities • Use cases • Repository interfaces", fill="#F2F2F2")
    _box(ax, 0.7, 2.75, 6.8, 1.1, "Data",
         "Repository impl • Datasources • Mappers", fill="white")
    _box(ax, 0.7, 1.3, 3.2, 1.0, "Drift (SQLite)", "Cache offline", fill="#E6E6E6", fontsize=9.6)
    _box(ax, 4.3, 1.3, 3.2, 1.0, "Thiết bị", "ML Kit OCR • Thông báo", fill="#E6E6E6", fontsize=9.6)
    _arrow(ax, (4.1, 5.75), (4.1, 5.35))
    _arrow(ax, (4.1, 4.25), (4.1, 3.85))
    _arrow(ax, (2.3, 2.75), (2.3, 2.30))
    _arrow(ax, (5.9, 2.75), (5.9, 2.30))

    _box(ax, 9.0, 1.0, 4.1, 6.7, "", fill="#FAFAFA")
    ax.text(11.05, 7.42, "Supabase", ha="center", va="center",
            fontsize=10.5, fontweight="bold")
    _box(ax, 9.3, 6.05, 3.5, 0.85, "Auth", "Email/mật khẩu • JWT", fontsize=9.6)
    _box(ax, 9.3, 4.85, 3.5, 0.85, "Postgres + RLS", "REST • RPC", fill="#F2F2F2", fontsize=9.6)
    _box(ax, 9.3, 3.65, 3.5, 0.85, "Realtime", "Thay đổi bảng notes", fontsize=9.6)
    _box(ax, 9.3, 2.45, 3.5, 0.85, "Storage", "Bucket note-images", fill="#F2F2F2", fontsize=9.6)
    _box(ax, 9.3, 1.25, 3.5, 0.85, "Edge Function", "summarize-note", fontsize=9.6)

    _arrow(ax, (7.5, 3.3), (9.0, 4.0), both=True)
    _label(ax, 8.25, 3.95, "HTTPS", size=7.8)
    _box(ax, 9.3, 0.05, 3.5, 0.65, "Gemini API", fill="white", fontsize=9.6)
    _arrow(ax, (11.05, 1.25), (11.05, 0.70))

    ax.text(0.3, 0.45, "Ứng dụng chỉ giữ khoá công khai; khoá Gemini nằm ở Edge Function.",
            ha="left", va="center", fontsize=7.8)
    return _save(fig, "kien_truc_tong_the.png")


def sync_flow():
    """Hình luồng ghi và đồng bộ một ghi chú."""
    fig, ax = _setup((9.4, 4.2), 13.4, 6.0)
    _box(ax, 0.2, 2.2, 2.2, 1.2, "Màn hình", "NotesCubit", fontsize=9.8)
    _box(ax, 3.0, 2.2, 2.6, 1.2, "SyncedNote", "Repository", fill="#F2F2F2", fontsize=9.8)
    _box(ax, 7.0, 3.6, 2.6, 1.2, "Drift", "Ghi trước (offline)", fill="#E6E6E6", fontsize=9.8)
    _box(ax, 7.0, 0.8, 2.6, 1.2, "RPC", "save_note_revision", fontsize=9.8)
    _box(ax, 10.3, 0.8, 2.9, 1.2, "Postgres", "notes • note_versions", fill="#F2F2F2", fontsize=9.8)
    _box(ax, 10.3, 3.6, 2.9, 1.2, "Thiết bị khác", "nhận qua Realtime", fontsize=9.8)

    _arrow(ax, (2.4, 2.8), (3.0, 2.8))
    _label(ax, 2.7, 3.1, "1", size=8.5)
    _arrow(ax, (5.6, 3.1), (7.0, 4.0))
    _label(ax, 6.0, 3.85, "2. ghi ngay", size=8)
    _arrow(ax, (5.6, 2.5), (7.0, 1.6))
    _label(ax, 6.0, 1.75, "3. đẩy lên", size=8)
    _arrow(ax, (9.6, 1.4), (10.3, 1.4))
    _arrow(ax, (11.75, 2.0), (11.75, 3.6))
    _label(ax, 11.75, 2.8, "4. Realtime", size=8)
    ax.plot([8.3, 8.3, 1.3], [4.8, 5.45, 5.45], color="black", linewidth=1.05,
            linestyle=(0, (4, 2)), zorder=1)
    _arrow(ax, (1.3, 5.45), (1.3, 3.4), dashed=True)
    _label(ax, 4.8, 5.45, "5. giao diện tự cập nhật từ Drift", size=8)
    ax.text(0.2, 0.25, "Mất mạng: bước 2 vẫn thành công, bước 3 tự thử lại sau 5 giây. "
            "Hai máy cùng sửa: bản updated_at mới hơn thắng, bản thua lưu vào note_versions.",
            ha="left", va="center", fontsize=7.8)
    return _save(fig, "luong_dong_bo.png")


def ai_flow():
    """Hình luồng gọi tóm tắt / trắc nghiệm AI."""
    fig, ax = _setup((9.4, 3.6), 13.4, 4.6)
    ax.set_ylim(-0.7, 4.3)
    _box(ax, 0.2, 1.7, 2.6, 1.3, "Ứng dụng", "AiClient", fontsize=9.8)
    _box(ax, 3.9, 1.7, 3.0, 1.3, "Edge Function", "summarize-note", fill="#F2F2F2", fontsize=9.8)
    _box(ax, 8.0, 3.0, 2.4, 1.0, "Auth", "kiểm tra JWT", fontsize=9.4)
    _box(ax, 8.0, 1.85, 2.4, 1.0, "consume_", "summary_quota", fill="#E6E6E6", fontsize=9.4)
    _box(ax, 8.0, 0.7, 2.4, 1.0, "Gemini API", fontsize=9.4)
    _box(ax, 11.2, 1.7, 2.0, 1.3, "Kết quả", "JSON", fontsize=9.8)

    _arrow(ax, (2.8, 2.55), (3.9, 2.55))
    _label(ax, 3.35, 3.35, "POST + Bearer", size=7.6)
    _arrow(ax, (6.9, 2.9), (8.0, 3.5))
    _label(ax, 7.35, 3.45, "1", size=8)
    _arrow(ax, (6.9, 2.35), (8.0, 2.35))
    _label(ax, 7.45, 2.6, "2", size=8)
    _arrow(ax, (6.9, 1.85), (8.0, 1.2))
    _label(ax, 7.35, 1.35, "3", size=8)
    _arrow(ax, (10.4, 1.2), (11.2, 2.0))
    ax.plot([12.2, 12.2, 1.5], [1.7, 0.3, 0.3], color="black", linewidth=1.05,
            linestyle=(0, (4, 2)), zorder=1)
    _arrow(ax, (1.5, 0.3), (1.5, 1.7), dashed=True)
    _label(ax, 4.6, 0.3, "trả kết quả hoặc mã lỗi", size=7.8)
    ax.text(0.2, -0.35, "1. xác thực phiên  2. trừ lượt (10 lượt/giờ)  3. gọi Gemini, "
            "dừng sau 12,5 giây; nội dung tối đa 30.000 ký tự.",
            ha="left", va="center", fontsize=7.8)
    return _save(fig, "luong_goi_ai.png")


def make_all():
    return architecture(), sync_flow(), ai_flow()


if __name__ == "__main__":
    for path in make_all():
        print(path)
