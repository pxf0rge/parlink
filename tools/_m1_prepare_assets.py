# -*- coding: utf-8 -*-
"""Prepare Module 1 (representatives) graphical assets — no Dart/pubspec changes."""
from pathlib import Path
from PIL import Image, ImageFilter, ImageDraw
import numpy as np
from rembg import remove
import io

ROOT = Path(r"c:\Parlink")
PARLINK = ROOT / "parlink" / "assets"
SHOTS = ROOT / "tools" / "_m1_shots"
WORK = ROOT / "tools" / "_m1_work"
OUT_DIRS = {
    "branding": PARLINK / "images" / "branding",
    "user": PARLINK / "images" / "user",
    "illustrations": PARLINK / "images" / "illustrations",
    "components": PARLINK / "images" / "components",
    "icons": PARLINK / "icons",
    "generated_review": PARLINK / "generated_ui" / "representatives",
}
for d in OUT_DIRS.values():
    d.mkdir(parents=True, exist_ok=True)
WORK.mkdir(parents=True, exist_ok=True)


def save_webp(im: Image.Image, path: Path):
    im = im.convert("RGBA")
    im.save(path, "WEBP", quality=92, method=6)
    print(f"SAVED {path} {im.size}")
    return im


def rembg_file(src: Path, out: Path | None = None) -> Image.Image:
    result = remove(src.read_bytes())
    im = Image.open(io.BytesIO(result)).convert("RGBA")
    if out:
        im.save(out)
    return im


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


def make_canvas(im: Image.Image, size: tuple[int, int], scale: float = 0.88) -> Image.Image:
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    im = trim_alpha(im)
    ratio = min((size[0] * scale) / im.width, (size[1] * scale) / im.height)
    nw, nh = max(1, int(im.width * ratio)), max(1, int(im.height * ratio))
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    x = (size[0] - nw) // 2
    y = (size[1] - nh) // 2
    canvas.paste(im, (x, y), im)
    return canvas


def remove_near_black(im: Image.Image, thr: int = 22) -> Image.Image:
    arr = np.array(im)
    rgb = arr[:, :, :3].astype(np.int16)
    dark = (rgb[:, :, 0] < thr) & (rgb[:, :, 1] < thr) & (rgb[:, :, 2] < thr)
    arr[dark, 3] = 0
    return Image.fromarray(arr, "RGBA")


# ---------- 1) LOGO ----------
logo = Image.open(PARLINK / "icon_transparent.png").convert("RGBA")
logo = remove_near_black(logo, 25)
logo = trim_alpha(logo, pad=8)
logo.save(WORK / "logo_raw.png")
logo_out = make_canvas(logo, (256, 96), scale=0.92)
save_webp(logo_out, OUT_DIRS["branding"] / "parlink_logo_3d.webp")
logo_out.save(OUT_DIRS["generated_review"] / "parlink_logo_3d.png")

# ---------- 2) GROUP from people.png ----------
people = Image.open(PARLINK / "icons" / "people.png").convert("RGBA")
people = remove_near_black(people, 18)
people = trim_alpha(people, pad=6)
group = make_canvas(people, (240, 160), scale=0.95)
save_webp(group, OUT_DIRS["illustrations"] / "group_badge_3d.webp")
group.save(OUT_DIRS["generated_review"] / "group_badge_3d.png")

# ---------- 3) AVATAR from screenshot ----------
im3 = Image.open(SHOTS / "shot_3.png")
w, h = im3.size
avatar_crop = im3.crop((int(w * 0.03), int(h * 0.055), int(w * 0.155), int(h * 0.115)))
avatar_crop = avatar_crop.resize(
    (avatar_crop.width * 3, avatar_crop.height * 3), Image.Resampling.LANCZOS
)
avatar_crop.save(WORK / "avatar_crop_hi.png")
avatar_rm = rembg_file(WORK / "avatar_crop_hi.png", WORK / "avatar_rm.png")
avatar_rm = trim_alpha(avatar_rm, pad=4)
avatar_out = make_canvas(avatar_rm, (192, 192), scale=0.98)
save_webp(avatar_out, OUT_DIRS["user"] / "profile_avatar_hijab_3d.webp")
avatar_out.save(OUT_DIRS["generated_review"] / "profile_avatar_hijab_3d.png")

# ---------- 4) EMPTY MAGNIFIER ----------
im5 = Image.open(SHOTS / "shot_5.png")
mag_crop = im5.crop((int(w * 0.12), int(h * 0.40), int(w * 0.88), int(h * 0.64)))
mag_crop = mag_crop.resize((mag_crop.width * 2, mag_crop.height * 2), Image.Resampling.LANCZOS)
mag_crop.save(WORK / "mag_crop_hi.png")
mag_rm = rembg_file(WORK / "mag_crop_hi.png", WORK / "mag_rm.png")
mag_rm = trim_alpha(mag_rm, pad=8)
mag_out = make_canvas(mag_rm, (380, 380), scale=0.92)
save_webp(mag_out, OUT_DIRS["illustrations"] / "empty_search_magnifier_3d.webp")
mag_out.save(OUT_DIRS["generated_review"] / "empty_search_magnifier_3d.png")

# ---------- 5) SPHERE — remove Persian letter ----------
sphere_crop = im3.crop((int(w * 0.74), int(h * 0.425), int(w * 0.955), int(h * 0.515)))
sphere_crop = sphere_crop.resize(
    (sphere_crop.width * 4, sphere_crop.height * 4), Image.Resampling.LANCZOS
)
sphere_crop.save(WORK / "sphere_crop_hi.png")
sphere_rm = rembg_file(WORK / "sphere_crop_hi.png", WORK / "sphere_rm.png")
sphere_rm = trim_alpha(sphere_rm, pad=4)
sarr = np.array(sphere_rm).astype(np.float32)
r, g, b, a = sarr[:, :, 0], sarr[:, :, 1], sarr[:, :, 2], sarr[:, :, 3]
is_letter = (a > 40) & (r < 80) & (g > 50) & (g < 140) & (b < 100) & (g > r + 10)
mask_sphere = (a > 40) & (~is_letter) & (g > 140)
if mask_sphere.any():
    fill = sarr[mask_sphere][:, :3].mean(axis=0)
else:
    fill = np.array([180.0, 230.0, 220.0], dtype=np.float32)
try:
    from scipy import ndimage

    is_letter = ndimage.binary_dilation(is_letter, iterations=2)
except Exception:
    # simple dilation fallback
    from PIL import Image as _I

    m = Image.fromarray((is_letter.astype(np.uint8) * 255), "L")
    m = m.filter(ImageFilter.MaxFilter(5))
    is_letter = np.array(m) > 128

for c in range(3):
    ch = sarr[:, :, c]
    ch[is_letter] = fill[c]
    sarr[:, :, c] = ch
sphere_clean = Image.fromarray(np.clip(sarr, 0, 255).astype(np.uint8), "RGBA")
blur = sphere_clean.filter(ImageFilter.GaussianBlur(radius=1.2))
letter_mask_img = Image.fromarray((is_letter.astype(np.uint8) * 180), "L")
sphere_clean = Image.composite(blur, sphere_clean, letter_mask_img)
sphere_out = make_canvas(sphere_clean, (140, 140), scale=0.95)
save_webp(sphere_out, OUT_DIRS["components"] / "avatar_sphere_mint.webp")
sphere_out.save(OUT_DIRS["generated_review"] / "avatar_sphere_mint.png")

# ---------- 6) VERIFIED BADGE SVG ----------
svg = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none">
  <!-- Emerald scalloped seal with white checkmark — matches representatives UI -->
  <path fill="#059669" d="M12 1.6l1.55 1.05 1.78-.55.95 1.6 1.85.2.35 1.85 1.7.8-.35 1.85.95 1.6-1.2 1.45.35 1.85-1.7.8-.35 1.85-1.85.2-.95 1.6-1.78-.55L12 22.4l-1.55-1.05-1.78.55-.95-1.6-1.85-.2-.35-1.85-1.7-.8.35-1.85-.95-1.6 1.2-1.45-.35-1.85 1.7-.8.35-1.85 1.85-.2.95-1.6 1.78.55L12 1.6z"/>
  <path stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" d="M7.8 12.2l2.6 2.6 5.8-5.8"/>
</svg>
"""
svg_path = OUT_DIRS["icons"] / "ic_verified_seal.svg"
svg_path.write_text(svg, encoding="utf-8")
print(f"SAVED {svg_path}")

# Also raster preview for contact sheet
preview = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
# simple rasterized approximation for contact sheet only
draw = ImageDraw.Draw(preview)
cx, cy, R = 48, 48, 40
# scalloped circle approx
import math

pts = []
for i in range(16):
    ang = math.pi * 2 * i / 16 - math.pi / 2
    rr = R if i % 2 == 0 else R * 0.86
    pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
draw.polygon(pts, fill=(5, 150, 105, 255))
draw.line([(30, 50), (42, 62), (68, 34)], fill=(255, 255, 255, 255), width=6, joint="curve")
preview.save(OUT_DIRS["generated_review"] / "ic_verified_seal_preview.png")

print("PHASE1 DONE")
