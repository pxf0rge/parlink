#!/usr/bin/env python3
"""Fast near-white → transparent using numpy."""
from pathlib import Path
import numpy as np
from PIL import Image

SRC = Path(r"C:\Users\Administrator\.cursor\projects\c-Parlink\assets")
DST = Path(r"c:\Parlink\parlink\assets\images\people_dialogue")
DST.mkdir(parents=True, exist_ok=True)

MAPPING = {
    "pd_banner_feed.jpg": "banner_feed.png",
    "pd_banner_review.jpg": "banner_review.png",
    "pd_to_suggestion.jpg": "banner_to_suggestion.png",
    "pd_icon_photo.jpg": "icon_photo.png",
    "pd_icon_doc.jpg": "icon_doc.png",
    "pd_icon_poll.jpg": "icon_poll.png",
    "pd_icon_edit.jpg": "icon_needs_edit.png",
    "pd_icon_activity.jpg": "icon_activity.png",
    "pd_icon_flag.jpg": "icon_report.png",
}


def knock(path: Path, hard: int = 248, soft: int = 228) -> Image.Image:
    arr = np.asarray(Image.open(path).convert("RGBA"), dtype=np.float32)
    rgb = arr[..., :3]
    mn = rgb.min(axis=2)
    # fully transparent if all channels high
    alpha = np.ones(mn.shape, dtype=np.float32) * 255
    alpha[mn >= hard] = 0
    mid = (mn >= soft) & (mn < hard)
    alpha[mid] = ((hard - mn[mid]) / (hard - soft) * 255).clip(0, 255)
    arr[..., 3] = alpha
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def main() -> None:
    for src_name, dst_name in MAPPING.items():
        src = SRC / src_name
        if not src.exists():
            print("missing", src_name)
            continue
        out = knock(src)
        # downscale large banners for app size
        if out.width > 900:
            ratio = 900 / out.width
            out = out.resize((900, int(out.height * ratio)), Image.Resampling.LANCZOS)
        out.save(DST / dst_name, "PNG", optimize=True)
        print("ok", dst_name, out.size, (DST / dst_name).stat().st_size)
    aliases = {
        "banner_attach.png": "banner_to_suggestion.png",
        "icon_draft.png": "icon_needs_edit.png",
        "icon_compass.png": "icon_activity.png",
        "banner_activity.png": "icon_activity.png",
    }
    for alias, target in aliases.items():
        t = DST / target
        if t.exists():
            (DST / alias).write_bytes(t.read_bytes())
    print("done", sorted(p.name for p in DST.glob("*.png")))


if __name__ == "__main__":
    main()
