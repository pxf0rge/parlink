"""Generate flat feature glyphs as transparent PNGs (no plate / no backdrop)."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "icons"
SIZE = 256
CX = CY = SIZE // 2

TEAL = (0, 168, 152, 255)
TEAL_D = (0, 143, 130, 255)
TEAL_L = (77, 201, 187, 255)
SKY = (2, 132, 199, 255)
GREEN = (5, 150, 105, 255)
ORANGE = (234, 88, 12, 255)
AMBER = (217, 119, 6, 255)
ROSE = (225, 29, 72, 255)
INDIGO = (99, 102, 241, 255)
SOFT = (90, 101, 112, 255)
WHITE = (255, 255, 255, 255)


def blank() -> Image.Image:
    return Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))


def save(img: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / f"{name}.png", "PNG")
    print("wrote", name)


def rr(d: ImageDraw.ImageDraw, xy, r, fill):
    d.rounded_rectangle(xy, radius=r, fill=fill)


def circ(d: ImageDraw.ImageDraw, c, r, fill):
    x, y = c
    d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def line(d: ImageDraw.ImageDraw, a, b, fill, w):
    d.line([a, b], fill=fill, width=w)


def icon_calendar() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    # body outline as solid teal frame only — white holes = transparent via cut
    rr(d, (52, 72, 204, 214), 28, TEAL)
    # cut inner (draw transparent by compositing)
    inner = blank()
    idr = ImageDraw.Draw(inner)
    rr(idr, (68, 112, 188, 198), 18, WHITE)
    # punch holes for grid using mask later — simpler: redraw days as dots on teal top
    # Replace: solid calendar silhouette without dark fill
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (52, 88, 204, 214), 26, TEAL_L)
    rr(d, (52, 72, 204, 120), 26, TEAL)
    d.rectangle([52, 100, 204, 120], fill=TEAL)
    for x in (88, 128, 168):
        circ(d, (x, 86), 9, WHITE)
    for i, x in enumerate((84, 128, 172)):
        for j, y in enumerate((142, 176)):
            circ(d, (x, y), 11, TEAL if (i + j) % 2 == 0 else TEAL_D)
    save(im, "meeting")


def icon_chat() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (44, 48, 168, 148), 30, TEAL)
    d.polygon([(66, 142), (52, 196), (112, 148)], fill=TEAL)
    rr(d, (92, 98, 214, 198), 30, TEAL_L)
    d.polygon([(186, 192), (210, 228), (148, 198)], fill=TEAL_L)
    for x in (76, 104, 132):
        circ(d, (x, 98), 8, WHITE)
    for x in (124, 152, 180):
        circ(d, (x, 148), 8, TEAL_D)
    save(im, "chat")


def icon_people() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    circ(d, (CX - 38, 90), 30, TEAL_L)
    rr(d, (CX - 72, 128, CX - 2, 214), 38, TEAL_L)
    circ(d, (CX + 30, 86), 34, TEAL)
    rr(d, (CX - 6, 126, CX + 76, 218), 42, TEAL)
    save(im, "people")


def icon_chart() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    for b, c in zip(
        [(66, 158, 100, 214), (112, 118, 146, 214), (158, 86, 192, 214)],
        [TEAL_L, TEAL, TEAL_D],
    ):
        rr(d, b, 12, c)
    pts = [(82, 148), (128, 108), (174, 78)]
    line(d, pts[0], pts[1], SKY, 10)
    line(d, pts[1], pts[2], SKY, 10)
    for p in pts:
        circ(d, p, 9, SKY)
    save(im, "poll")


def icon_network() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    nodes = [(CX, 64), (72, 168), (184, 168), (CX, 126)]
    for a, b in ((0, 3), (1, 3), (2, 3), (1, 2)):
        line(d, nodes[a], nodes[b], GREEN, 9)
    for i, n in enumerate(nodes):
        circ(d, n, 24 if i else 28, TEAL if i == 0 else GREEN)
        circ(d, n, 10, WHITE)
    save(im, "network")


def icon_lamp() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    for ang in range(-45, 46, 22):
        rad = math.radians(ang - 90)
        line(d, (CX, 96), (CX + math.cos(rad) * 88, 72 + math.sin(rad) * 44), ORANGE, 7)
    circ(d, (CX, 120), 50, ORANGE)
    circ(d, (CX - 14, 106), 12, (255, 230, 190, 220))
    rr(d, (CX - 24, 162, CX + 24, 184), 8, AMBER)
    rr(d, (CX - 16, 184, CX + 16, 204), 6, SOFT)
    save(im, "suggestions")


def icon_mic() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (CX - 30, 42, CX + 30, 148), 30, ROSE)
    d.arc([CX - 58, 108, CX + 58, 214], 10, 170, fill=ROSE, width=14)
    line(d, (CX, 200), (CX, 222), ROSE, 12)
    rr(d, (CX - 42, 220, CX + 42, 236), 8, ROSE)
    rr(d, (CX - 14, 66, CX - 2, 118), 6, (255, 255, 255, 140))
    save(im, "media")


def icon_folder() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (44, 96, 212, 214), 22, AMBER)
    rr(d, (44, 74, 124, 116), 16, TEAL)
    # paper sheets as lighter amber strips (not white plate)
    rr(d, (72, 124, 184, 148), 8, (255, 214, 160, 255))
    rr(d, (72, 156, 184, 180), 8, (255, 214, 160, 255))
    save(im, "support")


def icon_video() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (40, 76, 166, 180), 24, SKY)
    circ(d, (103, 128), 22, WHITE)
    circ(d, (103, 128), 12, SKY)
    d.polygon([(166, 98), (220, 74), (220, 182), (166, 158)], fill=TEAL)
    circ(d, (58, 96), 8, WHITE)
    save(im, "video")


def icon_home() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    d.polygon([(CX, 42), (40, 130), (216, 130)], fill=TEAL)
    rr(d, (68, 120, 188, 218), 16, TEAL_L)
    rr(d, (108, 154, 148, 218), 10, TEAL_D)
    rr(d, (80, 142, 110, 172), 8, WHITE)
    rr(d, (150, 142, 180, 172), 8, WHITE)
    save(im, "home")


def icon_participate() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    circ(d, (94, 88), 32, TEAL)
    rr(d, (60, 128, 128, 214), 36, TEAL)
    circ(d, (162, 88), 32, TEAL_L)
    rr(d, (128, 128, 196, 214), 36, TEAL_L)
    circ(d, (204, 68), 24, GREEN)
    line(d, (204, 54), (204, 82), WHITE, 7)
    line(d, (190, 68), (218, 68), WHITE, 7)
    save(im, "participate")


def icon_followup() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (60, 42, 196, 214), 20, TEAL)
    rr(d, (78, 68, 178, 90), 8, WHITE)
    for y in (118, 148, 178):
        line(d, (78, y), (178, y), WHITE, 9)
    circ(d, (182, 192), 30, GREEN)
    line(d, (168, 192), (178, 204), WHITE, 7)
    line(d, (178, 204), (198, 178), WHITE, 7)
    save(im, "follow_up")


def icon_account() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    circ(d, (CX, 92), 46, TEAL)
    circ(d, (CX - 12, 80), 12, (255, 255, 255, 170))
    # torso clipped
    rr(d, (CX - 74, 152, CX + 74, 250), 64, TEAL_L)
    mask = blank()
    ImageDraw.Draw(mask).rectangle([0, 0, SIZE, 228], fill=WHITE)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    save(out, "account")


def icon_book() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (54, 44, 126, 216), 14, INDIGO)
    rr(d, (126, 44, 202, 216), 14, (*INDIGO[:3], 210))
    line(d, (126, 50), (126, 210), WHITE, 7)
    for y in (78, 112, 146):
        line(d, (70, y), (112, y), WHITE, 6)
        line(d, (144, y), (188, y), (255, 255, 255, 150), 6)
    save(im, "book")


def icon_award() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    circ(d, (CX, 98), 54, AMBER)
    circ(d, (CX, 98), 36, (255, 228, 150, 255))
    circ(d, (CX, 98), 18, AMBER)
    d.polygon([(CX - 30, 146), (CX - 10, 146), (CX - 38, 224), (CX - 58, 212)], fill=ROSE)
    d.polygon([(CX + 10, 146), (CX + 30, 146), (CX + 58, 212), (CX + 38, 224)], fill=TEAL)
    save(im, "award")


def icon_notification() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (CX - 50, 66, CX + 50, 172), 42, TEAL)
    d.polygon([(CX - 64, 160), (CX + 64, 160), (CX, 206)], fill=TEAL)
    circ(d, (CX, 54), 15, TEAL_D)
    circ(d, (CX + 42, 68), 18, ROSE)
    save(im, "notification")


def icon_settings() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(16):
        ang = math.radians(i * 22.5 - 90)
        r = 80 if i % 2 == 0 else 52
        pts.append((CX + math.cos(ang) * r, CY + math.sin(ang) * r))
    d.polygon(pts, fill=TEAL)
    circ(d, (CX, CY), 30, WHITE)
    circ(d, (CX, CY), 16, TEAL_D)
    save(im, "settings")


def icon_location() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    d.ellipse([CX - 52, 36, CX + 52, 140], fill=TEAL)
    d.polygon([(CX - 50, 112), (CX + 50, 112), (CX, 218)], fill=TEAL)
    circ(d, (CX, 94), 24, WHITE)
    circ(d, (CX, 94), 12, TEAL_D)
    save(im, "location")


def icon_edit() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    d.polygon([(66, 174), (88, 196), (196, 88), (174, 66)], fill=TEAL)
    d.polygon([(174, 66), (196, 88), (216, 54), (196, 42)], fill=AMBER)
    d.polygon([(66, 174), (50, 216), (88, 196)], fill=TEAL_D)
    line(d, (64, 220), (158, 220), SOFT, 9)
    save(im, "edit")


def icon_laws_ai() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    rr(d, (54, 44, 126, 216), 14, INDIGO)
    rr(d, (126, 44, 202, 216), 14, (*INDIGO[:3], 210))
    circ(d, (196, 66), 28, AMBER)
    line(d, (196, 50), (196, 82), WHITE, 6)
    line(d, (180, 66), (212, 66), WHITE, 6)
    save(im, "laws_ai")


def icon_shield() -> None:
    im = blank()
    d = ImageDraw.Draw(im)
    d.polygon(
        [(CX, 36), (206, 78), (206, 142), (CX, 224), (50, 142), (50, 78)],
        fill=TEAL,
    )
    line(d, (CX - 22, 122), (CX - 2, 144), WHITE, 12)
    line(d, (CX - 2, 144), (CX + 32, 100), WHITE, 12)
    save(im, "shield")


def main() -> None:
    for fn in (
        icon_calendar,
        icon_chat,
        icon_people,
        icon_chart,
        icon_network,
        icon_lamp,
        icon_mic,
        icon_folder,
        icon_video,
        icon_home,
        icon_participate,
        icon_followup,
        icon_account,
        icon_book,
        icon_award,
        icon_notification,
        icon_settings,
        icon_location,
        icon_edit,
        icon_laws_ai,
        icon_shield,
    ):
        fn()
    print("done", len(list(OUT.glob("*.png"))))


if __name__ == "__main__":
    main()
