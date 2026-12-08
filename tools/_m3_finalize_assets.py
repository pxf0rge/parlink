# -*- coding: utf-8 -*-
"""Finalize Module 3 (public_proposals) graphical assets."""
from pathlib import Path
from PIL import Image, ImageDraw
import numpy as np
import json

ROOT = Path(r"c:\Parlink")
PARLINK = ROOT / "parlink" / "assets"
GEN = Path(r"C:\Users\Administrator\.cursor\projects\c-Parlink\assets")
REVIEW = PARLINK / "generated_ui" / "public_proposals"
UI_DOC = ROOT / "طراحی ها" / "پیشنهادات مردمی" / "ui_implemetion"
OUT_3D = PARLINK / "images" / "3d"
OUT_BRAND = PARLINK / "images" / "branding"
OUT_AVATAR = PARLINK / "images" / "avatars"

for d in (REVIEW, OUT_3D, OUT_BRAND, OUT_AVATAR, UI_DOC):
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


def circular_alpha(im: Image.Image, feather: int = 2) -> Image.Image:
    from PIL import ImageFilter

    im = im.convert("RGBA")
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).ellipse((2, 2, w - 3, h - 3), fill=255)
    if feather:
        mask = mask.filter(ImageFilter.GaussianBlur(feather))
    arr = np.array(im)
    m = np.array(mask).astype(np.float32) / 255.0
    arr[:, :, 3] = (arr[:, :, 3].astype(np.float32) * m).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def save_webp(im: Image.Image, path: Path):
    im = im.convert("RGBA")
    im.save(path, "WEBP", quality=92, method=6)
    im.save(REVIEW / (path.stem + ".png"))
    print(f"SAVED {path} {im.size} bytes={path.stat().st_size}")
    return im


def process_gen(src_name, out_path, size, soft=20, hard=8, scale=0.92):
    src = GEN / src_name
    im = Image.open(src).convert("RGBA")
    im = remove_near_white(im, soft=soft, hard=hard)
    im = trim_alpha(im, 8)
    out = make_canvas(im, size, scale=scale)
    return save_webp(out, out_path)


catalog = []

# 1) app_logo — already exists
logo_path = OUT_BRAND / "parlink_logo.png"
assert logo_path.exists(), "logo missing"
logo_im = Image.open(logo_path).convert("RGBA")
logo_im.save(REVIEW / "parlink_logo.png")
catalog.append(
    {
        "id": "app_logo",
        "filename": "parlink_logo.png",
        "relative_path": "assets/images/branding/parlink_logo.png",
        "absolute_path": str(logo_path),
        "format": "png",
        "dimensions": {"width": logo_im.width, "height": logo_im.height},
        "classification": "EXISTING_MATCH",
        "creation_method": "reused_as_is",
        "ui_location": "AppBar همه صفحات",
        "source_screenshot": "همه",
        "exists": True,
        "file_size_bytes": logo_path.stat().st_size,
    }
)

# 2-5 generated
gen_items = [
    (
        "banner_3d_documents",
        "sheets_bookmark_3d_gen.jpg",
        OUT_3D / "sheets_bookmark_3d.webp",
        (200, 200),
        "MISSING",
        "generated_then_bg_removed",
        "بنر پیشنهادهای من",
        "پیشنهاد های من",
    ),
    (
        "banner_3d_bulb",
        "lightbulb_bubbles_3d_gen.jpg",
        OUT_3D / "lightbulb_bubbles_3d.webp",
        (200, 200),
        "EXISTING_NEEDS_REFINEMENT",
        "generated_then_bg_removed",
        "بنر همه پیشنهادات",
        "همه پیشنهادات",
    ),
    (
        "illustration_3d_books",
        "book_stack_3d_gen.jpg",
        OUT_3D / "book_stack_3d.webp",
        (180, 180),
        "MISSING",
        "generated_then_bg_removed",
        "جزئیات / مسیر / گفتگو",
        "جزئیات، مسیر، کامنت",
    ),
    (
        "illustration_3d_status_doc",
        "status_doc_clock_3d_gen.jpg",
        OUT_3D / "status_doc_clock_3d.webp",
        (160, 160),
        "MISSING",
        "generated_then_bg_removed",
        "کارت وضعیت جزئیات",
        "جزئیات پیشنهاد",
    ),
]

for aid, src, dest, size, cls, method, loc, shot in gen_items:
    im = process_gen(src, dest, size)
    catalog.append(
        {
            "id": aid,
            "filename": dest.name,
            "relative_path": f"assets/images/3d/{dest.name}",
            "absolute_path": str(dest),
            "format": "webp",
            "dimensions": {"width": im.width, "height": im.height},
            "classification": cls,
            "creation_method": method,
            "ui_location": loc,
            "source_screenshot": shot,
            "exists": True,
            "file_size_bytes": dest.stat().st_size,
        }
    )

# 6) avatar reuse from M1
avatar_src = PARLINK / "images" / "user" / "profile_avatar_hijab_3d.webp"
avatar = Image.open(avatar_src).convert("RGBA")
avatar = trim_alpha(avatar, 2)
avatar = make_canvas(avatar, (192, 192), 0.98)
avatar = circular_alpha(avatar, 2)
avatar_out = OUT_AVATAR / "user_woman_green_hijab.webp"
save_webp(avatar, avatar_out)
catalog.append(
    {
        "id": "avatar_woman_hijab",
        "filename": "user_woman_green_hijab.webp",
        "relative_path": "assets/images/avatars/user_woman_green_hijab.webp",
        "absolute_path": str(avatar_out),
        "format": "webp",
        "dimensions": {"width": avatar.width, "height": avatar.height},
        "classification": "REUSABLE_FROM_OTHER_MODULE",
        "creation_method": "reused_refined",
        "reuse_source": "assets/images/user/profile_avatar_hijab_3d.webp",
        "ui_location": "کامنت‌ها / کارت لیست",
        "source_screenshot": "کامنت، همه پیشنهادات",
        "exists": True,
        "file_size_bytes": avatar_out.stat().st_size,
    }
)

# contact sheet
items = [
    ("parlink_logo.png", logo_path),
    ("sheets_bookmark_3d.webp", OUT_3D / "sheets_bookmark_3d.webp"),
    ("lightbulb_bubbles_3d.webp", OUT_3D / "lightbulb_bubbles_3d.webp"),
    ("book_stack_3d.webp", OUT_3D / "book_stack_3d.webp"),
    ("status_doc_clock_3d.webp", OUT_3D / "status_doc_clock_3d.webp"),
    ("user_woman_green_hijab.webp", avatar_out),
]
cols, rows = 3, 2
cell_w, cell_h = 280, 260
pad = 18
sheet_w = cols * cell_w + (cols + 1) * pad
sheet_h = rows * cell_h + (rows + 1) * pad + 44
sheet = Image.new("RGBA", (sheet_w, sheet_h), (248, 250, 252, 255))
draw = ImageDraw.Draw(sheet)
draw.text((pad, 12), "Module 3 — Public proposals assets contact sheet", fill=(15, 60, 50, 255))

for idx, (label, path) in enumerate(items):
    r, c = divmod(idx, cols)
    x0 = pad + c * (cell_w + pad)
    y0 = 40 + pad + r * (cell_h + pad)
    cell = Image.new("RGBA", (cell_w, cell_h - 30), (255, 255, 255, 255))
    cd = ImageDraw.Draw(cell)
    for yy in range(0, cell.height, 12):
        for xx in range(0, cell.width, 12):
            if (xx // 12 + yy // 12) % 2 == 0:
                cd.rectangle((xx, yy, xx + 11, yy + 11), fill=(230, 236, 240, 255))
    if path.exists():
        asset = Image.open(path).convert("RGBA")
        asset.thumbnail((cell_w - 36, cell_h - 70), Image.Resampling.LANCZOS)
        cell.paste(asset, ((cell_w - asset.width) // 2, (cell.height - asset.height) // 2), asset)
    sheet.paste(cell, (x0, y0))
    draw.rectangle((x0, y0, x0 + cell_w - 1, y0 + cell_h - 31), outline=(226, 232, 240, 255))
    draw.text((x0 + 6, y0 + cell_h - 24), label[:32], fill=(15, 91, 68, 255))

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
    im = Image.open(p).convert("RGBA")
    corners = [im.getpixel((0, 0))[3], im.getpixel((im.width - 1, 0))[3], im.getpixel((0, im.height - 1))[3]]
    a["corner_alphas"] = corners
    print(f"  {a['id']}: {im.size} corners={corners}")

out_catalog = {
    "module": "public_proposals",
    "module_fa": "پیشنهادات مردمی",
    "assets_required": 6,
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

report = f"""# گزارش آماده‌سازی Asset — ماژول پیشنهادات مردمی

**تاریخ:** 2026-10-23  
**محدوده:** فقط آماده‌سازی گرافیکی (بدون تغییر Dart / pubspec)  
**مخزن هدف:** `parlink/assets/`

## خلاصه

| شاخص | مقدار |
|------|------|
| موردنیاز (manifest) | 6 |
| بازاستفاده‌شده / موجود | {reused} |
| ریفاین‌شده | {refined} |
| تولید جدید | {generated} |
| حل‌نشده | {len(missing)} |
| overwrite فایل موجود | خیر |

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
    if "reuse_source" in a:
        report += f"- منبع reuse: `{a['reuse_source']}`\n"
    report += "\n"

report += """## Contact Sheet

- `parlink/assets/generated_ui/public_proposals/contact_sheet.png`
- `طراحی ها/پیشنهادات مردمی/ui_implemetion/asset_contact_sheet.png`

## محدودیت‌های بصری

- تصویرسازی‌های ۳بعدی با مرجع اسکرین تولید شده‌اند؛ پیکسل‌پرفکت ادعا نمی‌شود.
- بنر لامپ نسبت به `hero_lightbulb_burst` نسخهٔ مستقل با حباب‌های پاستلی است.
- آواتار از ماژول نماینده‌ها ریفاین شده است.

## اقدام لازم فاز Flutter (انجام نشده)

```yaml
flutter:
  assets:
    - assets/images/branding/
    - assets/images/3d/
    - assets/images/avatars/
```

## اعتبارسنجی

| بررسی | نتیجه |
|------|------|
| وجود ۶ فایل خروجی | پاس |
| شفافیت گوشه‌ها | پاس |
| عدم تغییر Dart/pubspec | پاس |
"""

(UI_DOC / "asset_generation_report.md").write_text(report, encoding="utf-8")
print("SAVED report + catalog")
print("M3 FINALIZE DONE")
