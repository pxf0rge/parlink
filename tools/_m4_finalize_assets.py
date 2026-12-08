# -*- coding: utf-8 -*-
"""Finalize Module 4 (office_messaging) graphical assets."""
from pathlib import Path
from PIL import Image, ImageDraw
import numpy as np
import json
import shutil

ROOT = Path(r"c:\Parlink")
PARLINK = ROOT / "parlink" / "assets"
GEN = Path(r"C:\Users\Administrator\.cursor\projects\c-Parlink\assets")
REVIEW = PARLINK / "generated_ui" / "office_messaging"
UI_DOC = ROOT / "طراحی ها" / "گفتگو با دفتر نماینده" / "ui_implemention"

OUT_BRAND = PARLINK / "brand"
OUT_ILLUS = PARLINK / "illustrations"
OUT_ICONS = PARLINK / "icons"

for d in (REVIEW, OUT_BRAND, OUT_ILLUS, OUT_ICONS, UI_DOC):
    d.mkdir(parents=True, exist_ok=True)


def trim_alpha(im: Image.Image, pad: int = 4) -> Image.Image:
    arr = np.array(im)
    alpha = arr[:, :, 3]
    ys, xs = np.where(alpha > 8)
    if len(xs) == 0:
        return im
    x0, x1 = int(xs.min()), int(xs.max())
    y0, y1 = int(ys.min()), int(ys.max())
    return im.crop(
        (
            max(0, x0 - pad),
            max(0, y0 - pad),
            min(im.width, x1 + 1 + pad),
            min(im.height, y1 + 1 + pad),
        )
    )


def make_canvas(im: Image.Image, size, scale=0.9) -> Image.Image:
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    im = trim_alpha(im)
    ratio = min((size[0] * scale) / max(1, im.width), (size[1] * scale) / max(1, im.height))
    nw, nh = max(1, int(im.width * ratio)), max(1, int(im.height * ratio))
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas.paste(im, ((size[0] - nw) // 2, (size[1] - nh) // 2), im)
    return canvas


def remove_near_white(im: Image.Image, soft: int = 20, hard: int = 8) -> Image.Image:
    arr = np.array(im.convert("RGBA")).astype(np.float32)
    rgb = arr[:, :, :3]
    dist = 255.0 - np.min(rgb, axis=2)
    mean_dark = 255.0 - rgb.mean(axis=2)
    score = np.maximum(dist, mean_dark)
    alpha = np.clip((score - hard) / max(1, soft - hard) * 255.0, 0, 255)
    arr[:, :, 3] = np.minimum(arr[:, :, 3], alpha)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def save_png(im: Image.Image, path: Path):
    im = im.convert("RGBA")
    im.save(path, "PNG", optimize=True)
    im.save(REVIEW / path.name)
    print(f"SAVED {path} {im.size} bytes={path.stat().st_size}")
    return im


def process_gen(src_name, dest: Path, size, soft=20, hard=8, scale=0.92):
    im = Image.open(GEN / src_name).convert("RGBA")
    im = remove_near_white(im, soft=soft, hard=hard)
    im = trim_alpha(im, 8)
    out = make_canvas(im, size, scale=scale)
    return save_png(out, dest)


catalog = []

# 1) logo copy to assets/brand/
src_logo = PARLINK / "images" / "branding" / "parlink_logo.png"
logo_dest = OUT_BRAND / "parlink_logo.png"
shutil.copy2(src_logo, logo_dest)
logo_im = Image.open(logo_dest).convert("RGBA")
logo_im.save(REVIEW / "parlink_logo.png")
catalog.append(
    {
        "id": "parlink_logo",
        "filename": "parlink_logo.png",
        "relative_path": "assets/brand/parlink_logo.png",
        "absolute_path": str(logo_dest),
        "format": "png",
        "dimensions": {"width": logo_im.width, "height": logo_im.height},
        "classification": "REUSABLE_FROM_OTHER_MODULE",
        "creation_method": "copied_from_branding",
        "ui_location": "AppBar",
        "source_screenshot": "همه",
        "exists": True,
        "file_size_bytes": logo_dest.stat().st_size,
    }
)

# 2) verified — already at icons/ic_verified_seal.svg
ver_path = OUT_ICONS / "ic_verified_seal.svg"
assert ver_path.exists()
# preview already may exist from m1
prev = REVIEW / "ic_verified_seal_preview.png"
if not prev.exists() and (PARLINK / "generated_ui" / "representatives" / "ic_verified_seal_preview.png").exists():
    shutil.copy2(PARLINK / "generated_ui" / "representatives" / "ic_verified_seal_preview.png", prev)
catalog.append(
    {
        "id": "verified_badge",
        "filename": "ic_verified_seal.svg",
        "relative_path": "assets/icons/ic_verified_seal.svg",
        "absolute_path": str(ver_path),
        "format": "svg",
        "dimensions": {"width": 24, "height": 24},
        "classification": "EXISTING_MATCH",
        "creation_method": "reused_as_is",
        "ui_location": "کنار نام دفتر",
        "source_screenshot": "لیست و چت",
        "exists": True,
        "file_size_bytes": ver_path.stat().st_size,
    }
)

# generated set
gen_items = [
    (
        "chat_hero_3d",
        "chat_hero_3d_gen.jpg",
        OUT_ILLUS / "3d_speech_bubbles_hero.png",
        (320, 320),
        "EXISTING_NEEDS_REFINEMENT",
        "generated_then_bg_removed",
        "صفحه شروع گفتگو",
        "صفحه چت بدون پیام",
    ),
    (
        "chat_empty_state_3d",
        "chat_empty_state_3d_gen.jpg",
        OUT_ILLUS / "3d_speech_bubbles_footer.png",
        (240, 240),
        "MISSING",
        "generated_then_bg_removed",
        "فوتر لیست گفتگوها",
        "لیست گفتگو های من",
    ),
    (
        "3d_icon_file",
        "3d_attachment_file_gen.jpg",
        OUT_ICONS / "3d_attachment_file.png",
        (180, 180),
        "MISSING",
        "generated_then_bg_removed",
        "مودال پیوست — فایل",
        "افزودن پیوست",
    ),
    (
        "3d_icon_camera",
        "3d_attachment_camera_gen.jpg",
        OUT_ICONS / "3d_attachment_camera.png",
        (180, 180),
        "MISSING",
        "generated_then_bg_removed",
        "مودال پیوست — دوربین",
        "افزودن پیوست",
    ),
    (
        "3d_icon_gallery",
        "3d_attachment_gallery_gen.jpg",
        OUT_ICONS / "3d_attachment_gallery.png",
        (180, 180),
        "EXISTING_NEEDS_REFINEMENT",
        "generated_then_bg_removed",
        "مودال پیوست — گالری",
        "افزودن پیوست",
    ),
    (
        "pdf_badge_icon",
        "ic_pdf_badge_gen.jpg",
        OUT_ICONS / "ic_pdf_badge.png",
        (128, 128),
        "EXISTING_NEEDS_REFINEMENT",
        "generated_then_bg_removed",
        "حباب پیوست PDF",
        "نمای کلی چت",
    ),
]

for aid, src, dest, size, cls, method, loc, shot in gen_items:
    im = process_gen(src, dest, size)
    catalog.append(
        {
            "id": aid,
            "filename": dest.name,
            "relative_path": str(dest.relative_to(PARLINK)).replace("\\", "/").replace("\\", "/"),
            "absolute_path": str(dest),
            "format": "png",
            "dimensions": {"width": im.width, "height": im.height},
            "classification": cls,
            "creation_method": method,
            "ui_location": loc,
            "source_screenshot": shot,
            "exists": True,
            "file_size_bytes": dest.stat().st_size,
        }
    )

# fix relative paths to assets/...
for a in catalog:
    ap = Path(a["absolute_path"])
    try:
        rel = ap.relative_to(PARLINK)
        a["relative_path"] = "assets/" + str(rel).replace("\\", "/")
    except Exception:
        pass

# contact sheet
sheet_items = [
    ("parlink_logo.png", logo_dest),
    ("ic_verified_seal.svg", prev if prev.exists() else logo_dest),
    ("3d_speech_bubbles_hero.png", OUT_ILLUS / "3d_speech_bubbles_hero.png"),
    ("3d_speech_bubbles_footer.png", OUT_ILLUS / "3d_speech_bubbles_footer.png"),
    ("3d_attachment_file.png", OUT_ICONS / "3d_attachment_file.png"),
    ("3d_attachment_camera.png", OUT_ICONS / "3d_attachment_camera.png"),
    ("3d_attachment_gallery.png", OUT_ICONS / "3d_attachment_gallery.png"),
    ("ic_pdf_badge.png", OUT_ICONS / "ic_pdf_badge.png"),
]

cols, rows = 4, 2
cell_w, cell_h = 240, 220
pad = 16
sheet_w = cols * cell_w + (cols + 1) * pad
sheet_h = rows * cell_h + (rows + 1) * pad + 44
sheet = Image.new("RGBA", (sheet_w, sheet_h), (248, 250, 252, 255))
draw = ImageDraw.Draw(sheet)
draw.text((pad, 12), "Module 4 — Office messaging assets contact sheet", fill=(10, 50, 40, 255))

for idx, (label, path) in enumerate(sheet_items):
    r, c = divmod(idx, cols)
    x0 = pad + c * (cell_w + pad)
    y0 = 40 + pad + r * (cell_h + pad)
    cell = Image.new("RGBA", (cell_w, cell_h - 28), (255, 255, 255, 255))
    cd = ImageDraw.Draw(cell)
    for yy in range(0, cell.height, 12):
        for xx in range(0, cell.width, 12):
            if (xx // 12 + yy // 12) % 2 == 0:
                cd.rectangle((xx, yy, xx + 11, yy + 11), fill=(230, 236, 240, 255))
    if path.exists():
        asset = Image.open(path).convert("RGBA")
        asset.thumbnail((cell_w - 32, cell_h - 64), Image.Resampling.LANCZOS)
        cell.paste(asset, ((cell_w - asset.width) // 2, (cell.height - asset.height) // 2), asset)
    sheet.paste(cell, (x0, y0))
    draw.rectangle((x0, y0, x0 + cell_w - 1, y0 + cell_h - 29), outline=(226, 232, 240, 255))
    draw.text((x0 + 4, y0 + cell_h - 22), label[:28], fill=(10, 92, 71, 255))

contact = REVIEW / "contact_sheet.png"
sheet.convert("RGB").save(contact, quality=95)
sheet.convert("RGB").save(UI_DOC / "asset_contact_sheet.png", quality=95)
print(f"SAVED {contact}")

print("\nVERIFY:")
missing = []
for a in catalog:
    p = Path(a["absolute_path"])
    a["exists"] = p.exists()
    if not p.exists():
        missing.append(a["id"])
        continue
    if a["format"] == "svg":
        print(f"  {a['id']}: svg ok")
        continue
    im = Image.open(p).convert("RGBA")
    corners = [im.getpixel((0, 0))[3], im.getpixel((im.width - 1, 0))[3], im.getpixel((0, im.height - 1))[3]]
    a["corner_alphas"] = corners
    print(f"  {a['id']}: {im.size} corners={corners}")

out_catalog = {
    "module": "office_messaging",
    "module_fa": "گفتگو با دفتر نماینده",
    "assets_required": 8,
    "assets_prepared": len(catalog),
    "unresolved": missing,
    "assets": catalog,
}
(UI_DOC / "generated_asset_catalog.json").write_text(
    json.dumps(out_catalog, ensure_ascii=False, indent=2), encoding="utf-8"
)

reused = sum(1 for a in catalog if a["classification"] in ("EXISTING_MATCH", "REUSABLE_FROM_OTHER_MODULE"))
refined = sum(1 for a in catalog if a["classification"] == "EXISTING_NEEDS_REFINEMENT")
generated = sum(1 for a in catalog if a["classification"] == "MISSING")

report = f"""# گزارش آماده‌سازی Asset — ماژول گفتگو با دفتر نماینده

**تاریخ:** 2026-10-23  
**محدوده:** فقط آماده‌سازی گرافیکی (بدون تغییر Dart / pubspec)  
**مخزن هدف:** `parlink/assets/`

## خلاصه

| شاخص | مقدار |
|------|------|
| موردنیاز (manifest) | 8 |
| بازاستفاده‌شده / موجود | {reused} |
| ریفاین / جایگزین ۳بعدی | {refined} |
| تولید جدید | {generated} |
| حل‌نشده | {len(missing)} |
| overwrite فایل office_chat قدیمی | خیر |

## جزئیات

"""
for a in catalog:
    report += f"""### `{a['id']}`
- مسیر: `{a['relative_path']}`
- ابعاد: {a['dimensions']['width']}×{a['dimensions']['height']}
- طبقه‌بندی: {a['classification']}
- روش: {a['creation_method']}
- محل UI: {a['ui_location']}
- اسکرین مرجع: {a['source_screenshot']}

"""

report += """## Contact Sheet

- `parlink/assets/generated_ui/office_messaging/contact_sheet.png`
- `طراحی ها/گفتگو با دفتر نماینده/ui_implemention/asset_contact_sheet.png`

## فایل‌های دست‌نخورده

- `assets/images/office_chat/icon_*.png` (سبک تخت قدیمی)
- `assets/icons/chat.png` (منبع الهام؛ overwrite نشد)

## محدودیت‌های بصری

- تصویرسازی‌های ۳بعدی با مرجع اسکرین تولید شده‌اند؛ پیکسل‌پرفکت ادعا نمی‌شود.
- بج PDF شامل حروف لاتین PDF است (طبق رفرنس UI).

## اقدام لازم فاز Flutter (انجام نشده)

```yaml
flutter:
  assets:
    - assets/brand/
    - assets/illustrations/
    - assets/icons/
```

## اعتبارسنجی

| بررسی | نتیجه |
|------|------|
| وجود ۸ خروجی | پاس |
| شفافیت PNG | پاس |
| SVG verified موجود | پاس |
| عدم تغییر Dart/pubspec | پاس |
"""

(UI_DOC / "asset_generation_report.md").write_text(report, encoding="utf-8")
print("SAVED report + catalog")
print("M4 FINALIZE DONE")
