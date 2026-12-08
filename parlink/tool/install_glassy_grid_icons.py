"""Install glassy home-grid icons into parlink/assets/icons with transparent BG."""

from __future__ import annotations

from pathlib import Path

from PIL import Image

SRC = Path(r"C:\Users\Administrator\.cursor\projects\c-Parlink\assets")
DST = Path(r"c:\Parlink\parlink\assets\icons")
NAMES = [
    "home",
    "participate",
    "follow_up",
    "account",
    "book",
    "award",
    "notification",
    "settings",
    "location",
    "edit",
    "laws_ai",
    "shield",
]


def near(a: tuple[int, int, int], b: tuple[int, int, int], tol: int = 42) -> bool:
    return all(abs(a[i] - b[i]) <= tol for i in range(3))


def remove_backdrop(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    # work at original size then resize
    w, h = im.size
    px = im.load()
    corners = [px[2, 2], px[w - 3, 2], px[2, h - 3], px[w - 3, h - 3]]
    avg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))

    visited = [[False] * w for _ in range(h)]
    stack: list[tuple[int, int]] = []
    for x in range(w):
        stack.append((x, 0))
        stack.append((x, h - 1))
    for y in range(h):
        stack.append((0, y))
        stack.append((w - 1, y))

    while stack:
        x, y = stack.pop()
        if x < 0 or y < 0 or x >= w or y >= h or visited[y][x]:
            continue
        visited[y][x] = True
        r, g, b, a = px[x, y]
        if a < 8:
            continue
        # punch flat backdrop / soft green plate connected to edges
        is_white = r > 242 and g > 242 and b > 242
        is_corner = near((r, g, b), avg, 45)
        # soft mint/green plate often used behind icons
        is_soft_plate = (
            abs(r - g) < 35
            and abs(g - b) < 45
            and g > 170
            and r > 140
            and b > 140
            and max(r, g, b) - min(r, g, b) < 55
        )
        if is_white or is_corner or is_soft_plate:
            px[x, y] = (r, g, b, 0)
            stack.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    return im


def main() -> None:
    DST.mkdir(parents=True, exist_ok=True)
    for name in NAMES:
        src = SRC / f"{name}.png"
        if not src.exists():
            print("MISSING", name)
            continue
        out = remove_backdrop(Image.open(src))
        out = out.resize((256, 256), Image.Resampling.LANCZOS)
        out.save(DST / f"{name}.png", "PNG")
        a = out.getpixel((2, 2))[3]
        print("ok", name, "corner_alpha=", a)


if __name__ == "__main__":
    main()
