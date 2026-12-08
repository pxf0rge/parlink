"""Compress images in طراحی ها (recursive) for easier upload."""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(r"c:\Parlink")
MAX_SIDE = 1920
JPEG_QUALITY = 82
WEBP_QUALITY = 80
SKIP_DIRS = {"compressed", "فشرده", "__pycache__"}
IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".tif", ".tiff"}


def find_designs_folder() -> Path | None:
    for p in ROOT.iterdir():
        if p.is_dir() and "\u0637\u0631\u0627\u062d" in p.name:  # طراح
            return p
    return None


def collect_images(src_dir: Path) -> list[Path]:
    images: list[Path] = []
    for p in src_dir.rglob("*"):
        if not p.is_file():
            continue
        if p.suffix.lower() not in IMAGE_EXTS:
            continue
        # skip files already inside output folders
        if any(part in SKIP_DIRS for part in p.relative_to(src_dir).parts):
            continue
        images.append(p)
    return sorted(images)


def compress_one(src: Path, dst_base: Path) -> tuple[int, int, Path]:
    original_size = src.stat().st_size
    dst_base.parent.mkdir(parents=True, exist_ok=True)

    with Image.open(src) as im:
        im = im.convert("RGB")
        w, h = im.size
        scale = min(1.0, MAX_SIDE / max(w, h))
        if scale < 1.0:
            im = im.resize((int(w * scale), int(h * scale)), Image.Resampling.LANCZOS)

        jpg_path = dst_base.with_suffix(".jpg")
        webp_path = dst_base.with_suffix(".webp")

        im.save(jpg_path, "JPEG", quality=JPEG_QUALITY, optimize=True, progressive=True)
        im.save(webp_path, "WEBP", quality=WEBP_QUALITY, method=6)

        jpg_size = jpg_path.stat().st_size
        webp_size = webp_path.stat().st_size

        if webp_size <= jpg_size:
            jpg_path.unlink(missing_ok=True)
            return original_size, webp_size, webp_path
        webp_path.unlink(missing_ok=True)
        return original_size, jpg_size, jpg_path


def main() -> int:
    src_dir = find_designs_folder()
    if not src_dir:
        print("Designs folder not found under", ROOT)
        return 1

    out_dir = src_dir / "compressed"
    # clean previous output
    if out_dir.exists():
        for old in out_dir.rglob("*"):
            if old.is_file():
                old.unlink()
    out_dir.mkdir(parents=True, exist_ok=True)

    images = collect_images(src_dir)
    if not images:
        print("No images found in", src_dir)
        return 1

    total_in = 0
    total_out = 0
    print(f"Source: {src_dir}")
    print(f"Output: {out_dir}")
    print(f"Compressing {len(images)} images...\n")

    for i, src in enumerate(images, 1):
        rel = src.relative_to(src_dir)
        out_base = out_dir / rel.with_suffix("")
        try:
            before, after, kept = compress_one(src, out_base)
            total_in += before
            total_out += after
            ratio = (1 - after / before) * 100 if before else 0
            print(
                f"[{i:03d}/{len(images)}] {rel.as_posix()} | "
                f"{before/1024/1024:.2f} MB -> {after/1024:.0f} KB "
                f"(-{ratio:.0f}%) {kept.suffix}"
            )
        except Exception as exc:
            print(f"[{i:03d}/{len(images)}] FAILED {rel.as_posix()}: {exc}")

    print("\n==========")
    print(f"Before: {total_in/1024/1024:.2f} MB")
    print(f"After:  {total_out/1024/1024:.2f} MB")
    if total_in:
        print(f"Saved:  {(1 - total_out / total_in) * 100:.0f}%")
    print(f"Output folder: {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
