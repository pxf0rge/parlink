# -*- coding: utf-8 -*-
"""Finalize Module 1 assets without slow rembg dependency."""
from pathlib import Path
from PIL import Image, ImageFilter, ImageDraw, ImageFont, ImageOps
import numpy as np
import math
import json

ROOT = Path(r"c:\Parlink")
PARLINK = ROOT / "parlink" / "assets"
GEN_SRC = Path(r"C:\Users\Administrator\.cursor\projects\c-Parlink\assets")
WORK = ROOT / "tools" / "_m1_work"
SHOTS = ROOT / "tools" / "_m1_shots"
REVIEW = PARLINK / "generated_ui" / "representatives"
UI_DOC = ROOT / "طراحی ها" / "نماینده ها" / "ui_implemention"

DIRS = {
    "branding": PARLINK / "images" / "branding",
    "user": PARLINK / "images" / "user",
    "illustrations": PARLINK / "images" / "illustrations",
    "components": PARLINK / "images" / "components",
    "icons": PARLINK / "icons",
}
for d in list(DIRS.values()) + [REVIEW, WORK]:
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


def remove_near_black(im: Image.Image, thr: int = 22) -> Image.Image:
    arr = np.array(im.convert("RGBA"))
    rgb = arr[:, :, :3].astype(np.int16)
    dark = (rgb[:, :, 0] < thr) & (rgb[:, :, 1] < thr) & (rgb[:, :, 2] < thr)
    arr[dark, 3] = 0
    return Image.fromarray(arr, "RGBA")


def remove_near_white(im: Image.Image, soft: int = 18, hard: int = 8) -> Image.Image:
    """Turn near-white background into transparency with soft edges."""
    arr = np.array(im.convert("RGBA")).astype(np.float32)
    rgb = arr[:, :, :3]
    # distance from pure white
    dist = 255.0 - np.min(rgb, axis=2)  # how far from white in darkest channel
    # also use mean darkness
    mean_dark = 255.0 - rgb.mean(axis=2)
    score = np.maximum(dist, mean_dark)
    alpha = np.clip((score - hard) / max(1, soft - hard) * 255.0, 0, 255)
    # keep existing alpha if already transparent
    arr[:, :, 3] = np.minimum(arr[:, :, 3], alpha)
    out = Image.fromarray(arr.astype(np.uint8), "RGBA")
    # slight erode of residual white fringe
    return out


def circular_alpha(im: Image.Image, feather: int = 2) -> Image.Image:
    im = im.convert("RGBA")
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    inset = feather + 1
    draw.ellipse((inset, inset, w - inset - 1, h - inset - 1), fill=255)
    if feather > 0:
        mask = mask.filter(ImageFilter.GaussianBlur(feather))
    arr = np.array(im)
    m = np.array(mask).astype(np.float32) / 255.0
    arr[:, :, 3] = (arr[:, :, 3].astype(np.float32) * m).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def save_webp(im: Image.Image, path: Path):
    im = im.convert("RGBA")
    im.save(path, "WEBP", quality=92, method=6)
    png = REVIEW / (path.stem + ".png")
    im.save(png)
    print(f"SAVED {path} size={im.size}")
    return im


meta = {}

# ===== 1. LOGO =====
logo = Image.open(PARLINK / "icon_transparent.png").convert("RGBA")
logo = remove_near_black(logo, 25)
logo = trim_alpha(logo, 8)
logo_out = make_canvas(logo, (256, 96), 0.92)
save_webp(logo_out, DIRS["branding"] / "parlink_logo_3d.webp")
meta["parlink_header_logo"] = {
    "method": "refined_existing",
    "source": "parlink/assets/icon_transparent.png",
    "path": str(DIRS["branding"] / "parlink_logo_3d.webp"),
    "dims": list(logo_out.size),
}

# ===== 2. GROUP =====
people = Image.open(PARLINK / "icons" / "people.png").convert("RGBA")
people = remove_near_black(people, 18)
people = trim_alpha(people, 6)
group = make_canvas(people, (240, 160), 0.95)
save_webp(group, DIRS["illustrations"] / "group_badge_3d.webp")
meta["group_representatives_icon_3d"] = {
    "method": "reused_refined",
    "source": "parlink/assets/icons/people.png",
    "path": str(DIRS["illustrations"] / "group_badge_3d.webp"),
    "dims": list(group.size),
}

# ===== 3. AVATAR (generated) =====
avatar_src = GEN_SRC / "profile_avatar_hijab_3d_gen.jpg"
avatar = Image.open(avatar_src).convert("RGBA")
avatar = remove_near_white(avatar, soft=22, hard=10)
avatar = trim_alpha(avatar, 6)
# square crop around subject
avatar = make_canvas(avatar, (256, 256), 0.98)
avatar = circular_alpha(avatar, feather=2)
avatar_out = make_canvas(avatar, (192, 192), 0.98)
save_webp(avatar_out, DIRS["user"] / "profile_avatar_hijab_3d.webp")
meta["header_profile_avatar"] = {
    "method": "generated_then_bg_removed",
    "source": str(avatar_src),
    "path": str(DIRS["user"] / "profile_avatar_hijab_3d.webp"),
    "dims": list(avatar_out.size),
}

# ===== 4. EMPTY MAGNIFIER (generated) =====
mag_src = GEN_SRC / "empty_search_magnifier_3d_gen.jpg"
mag = Image.open(mag_src).convert("RGBA")
mag = remove_near_white(mag, soft=20, hard=8)
mag = trim_alpha(mag, 10)
mag_out = make_canvas(mag, (380, 380), 0.94)
save_webp(mag_out, DIRS["illustrations"] / "empty_search_magnifier_3d.webp")
meta["empty_state_magnifier_3d"] = {
    "method": "generated_then_bg_removed",
    "source": str(mag_src),
    "reference": "screenshots empty state",
    "path": str(DIRS["illustrations"] / "empty_search_magnifier_3d.webp"),
    "dims": list(mag_out.size),
}

# ===== 5. SPHERE (generated, empty) =====
sph_src = GEN_SRC / "avatar_sphere_mint_gen.jpg"
sph = Image.open(sph_src).convert("RGBA")
sph = remove_near_white(sph, soft=18, hard=6)
sph = trim_alpha(sph, 4)
# prefer circular crop of orb
sph = make_canvas(sph, (200, 200), 0.98)
sph = circular_alpha(sph, feather=1)
sph_out = make_canvas(sph, (140, 140), 0.96)
save_webp(sph_out, DIRS["components"] / "avatar_sphere_mint.webp")
meta["avatar_sphere_mint"] = {
    "method": "generated_then_bg_removed",
    "source": str(sph_src),
    "path": str(DIRS["components"] / "avatar_sphere_mint.webp"),
    "dims": list(sph_out.size),
}

# ===== 6. VERIFIED SVG =====
svg = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" role="img" aria-label="verified">
  <path fill="#059669" d="M12 1.55l1.62 1.1 1.86-.58.99 1.67 1.93.21.37 1.93 1.78.84-.37 1.93.99 1.67-1.25 1.51.37 1.93-1.78.84-.37 1.93-1.93.21-.99 1.67-1.86-.58L12 22.45l-1.62-1.1-1.86.58-.99-1.67-1.93-.21-.37-1.93-1.78-.84.37-1.93-.99-1.67 1.25-1.51-.37-1.93 1.78-.84.37-1.93 1.93-.21.99-1.67 1.86.58L12 1.55z"/>
  <path fill="none" stroke="#FFFFFF" stroke-width="2.25" stroke-linecap="round" stroke-linejoin="round" d="M7.6 12.15l2.75 2.75 6.05-6.05"/>
</svg>
"""
svg_path = DIRS["icons"] / "ic_verified_seal.svg"
svg_path.write_text(svg, encoding="utf-8")
print(f"SAVED {svg_path}")

# raster preview
prev = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
draw = ImageDraw.Draw(prev)
cx, cy, R = 48, 48, 40
pts = []
for i in range(16):
    ang = math.pi * 2 * i / 16 - math.pi / 2
    rr = R if i % 2 == 0 else R * 0.86
    pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
draw.polygon(pts, fill=(5, 150, 105, 255))
draw.line([(30, 50), (43, 63), (70, 33)], fill=(255, 255, 255, 255), width=7)
prev.save(REVIEW / "ic_verified_seal_preview.png")
meta["icon_verified_badge"] = {
    "method": "vector_reconstructed",
    "path": str(svg_path),
    "dims": [24, 24],
    "format": "svg",
}

# ===== CONTACT SHEET =====
items = [
    ("parlink_logo_3d.webp", DIRS["branding"] / "parlink_logo_3d.webp"),
    ("profile_avatar_hijab_3d.webp", DIRS["user"] / "profile_avatar_hijab_3d.webp"),
    ("group_badge_3d.webp", DIRS["illustrations"] / "group_badge_3d.webp"),
    ("empty_search_magnifier_3d.webp", DIRS["illustrations"] / "empty_search_magnifier_3d.webp"),
    ("avatar_sphere_mint.webp", DIRS["components"] / "avatar_sphere_mint.webp"),
    ("ic_verified_seal.svg", REVIEW / "ic_verified_seal_preview.png"),
]

cols, rows = 3, 2
cell_w, cell_h = 340, 300
pad = 24
sheet_w = cols * cell_w + (cols + 1) * pad
sheet_h = rows * cell_h + (rows + 1) * pad + 48
sheet = Image.new("RGBA", (sheet_w, sheet_h), (248, 250, 252, 255))
draw = ImageDraw.Draw(sheet)
draw.text((pad, 14), "Module 1 — Representatives assets contact sheet", fill=(15, 41, 37, 255))

for idx, (label, path) in enumerate(items):
    r, c = divmod(idx, cols)
    x0 = pad + c * (cell_w + pad)
    y0 = 48 + pad + r * (cell_h + pad)
    # checkerboard for transparency
    cell = Image.new("RGBA", (cell_w, cell_h - 36), (255, 255, 255, 255))
    for yy in range(0, cell.height, 16):
        for xx in range(0, cell.width, 16):
            if (xx // 16 + yy // 16) % 2 == 0:
                ImageDraw.Draw(cell).rectangle((xx, yy, xx + 15, yy + 15), fill=(230, 236, 240, 255))
    if path.exists():
        asset = Image.open(path).convert("RGBA")
        # fit
        max_box = (cell_w - 40, cell_h - 80)
        asset.thumbnail(max_box, Image.Resampling.LANCZOS)
        ax = (cell_w - asset.width) // 2
        ay = (cell.height - asset.height) // 2
        cell.paste(asset, (ax, ay), asset)
    sheet.paste(cell, (x0, y0))
    draw.rectangle((x0, y0, x0 + cell_w - 1, y0 + cell_h - 37), outline=(226, 232, 240, 255))
    draw.text((x0 + 8, y0 + cell_h - 28), label, fill=(5, 91, 83, 255))

contact_path = REVIEW / "contact_sheet.png"
sheet.convert("RGB").save(contact_path, quality=95)
sheet.convert("RGB").save(UI_DOC / "asset_contact_sheet.png", quality=95)
print(f"SAVED contact sheet {contact_path}")

# verify files
catalog = {"module": "representatives", "module_fa": "نماینده‌ها", "assets": []}
manifest_map = [
    (
        "parlink_header_logo",
        "parlink_logo_3d.webp",
        "assets/images/branding/parlink_logo_3d.webp",
        DIRS["branding"] / "parlink_logo_3d.webp",
        "webp",
        "EXISTING_NEEDS_REFINEMENT",
        "refined_existing",
        "هدر — لوگوی برند",
        "همه اسکرین‌شات‌ها",
    ),
    (
        "header_profile_avatar",
        "profile_avatar_hijab_3d.webp",
        "assets/images/user/profile_avatar_hijab_3d.webp",
        DIRS["user"] / "profile_avatar_hijab_3d.webp",
        "webp",
        "MISSING",
        "generated_then_bg_removed",
        "هدر — آواتار کاربر",
        "shot پارلمان/شورا",
    ),
    (
        "group_representatives_icon_3d",
        "group_badge_3d.webp",
        "assets/images/illustrations/group_badge_3d.webp",
        DIRS["illustrations"] / "group_badge_3d.webp",
        "webp",
        "REUSABLE_FROM_OTHER_MODULE",
        "reused_refined",
        "کنار عنوان بخش",
        "لیست مجلس/شورا",
    ),
    (
        "empty_state_magnifier_3d",
        "empty_search_magnifier_3d.webp",
        "assets/images/illustrations/empty_search_magnifier_3d.webp",
        DIRS["illustrations"] / "empty_search_magnifier_3d.webp",
        "webp",
        "EXISTING_NEEDS_REFINEMENT",
        "generated_then_bg_removed",
        "empty state جستجو",
        "نتیجه‌ای پیدا نشد",
    ),
    (
        "avatar_sphere_mint",
        "avatar_sphere_mint.webp",
        "assets/images/components/avatar_sphere_mint.webp",
        DIRS["components"] / "avatar_sphere_mint.webp",
        "webp",
        "MISSING",
        "generated_then_bg_removed",
        "کارت نماینده — پس‌زمینه حروف",
        "لیست نمایندگان",
    ),
    (
        "icon_verified_badge",
        "ic_verified_seal.svg",
        "assets/icons/ic_verified_seal.svg",
        DIRS["icons"] / "ic_verified_seal.svg",
        "svg",
        "STANDARD_VECTOR_ICON",
        "vector_reconstructed",
        "کنار نام نماینده",
        "کارت‌های لیست",
    ),
]

for aid, fname, rel, abspath, fmt, classification, method, ui_loc, shot in manifest_map:
    exists = abspath.exists()
    dims = None
    if exists and fmt != "svg":
        with Image.open(abspath) as im:
            dims = {"width": im.width, "height": im.height}
            mode = im.mode
    elif exists:
        dims = {"width": 24, "height": 24}
        mode = "svg"
    else:
        mode = None
    catalog["assets"].append(
        {
            "id": aid,
            "filename": fname,
            "relative_path": rel,
            "absolute_path": str(abspath),
            "exists": exists,
            "format": fmt,
            "dimensions": dims,
            "classification": classification,
            "creation_method": method,
            "ui_location": ui_loc,
            "source_screenshot": shot,
            "file_size_bytes": abspath.stat().st_size if exists else 0,
            "mode": mode,
        }
    )

catalog_path = UI_DOC / "generated_asset_catalog.json"
catalog_path.write_text(json.dumps(catalog, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"SAVED {catalog_path}")

# transparency sanity: sample corner alphas for webp assets
print("\nTRANSPARENCY CHECK:")
for a in catalog["assets"]:
    if a["format"] == "webp" and a["exists"]:
        im = Image.open(a["absolute_path"]).convert("RGBA")
        corners = [im.getpixel((0, 0))[3], im.getpixel((im.width - 1, 0))[3], im.getpixel((0, im.height - 1))[3]]
        print(f"  {a['id']}: corner_alphas={corners} mode={im.mode}")

print("FINALIZE DONE")
