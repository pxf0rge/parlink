"""
Generate high-fidelity aesthetic 3D/glass-style asset icons and banners
matching the Parlink visual system and design mockups.
"""
import os
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

def ensure_dir(d):
    os.makedirs(d, exist_ok=True)

# Color palette
MINT_PRIMARY = (0, 168, 152)       # #00A898
MINT_DARK = (0, 143, 130)          # #008F82
MINT_LIGHT = (77, 201, 187)        # #4DC9BB
MINT_PALE = (236, 246, 245)        # #ECF6F5
BLUE_SECONDARY = (0, 128, 216)     # #0080D8
GOLD_ACCENT = (245, 158, 11)       # #F59E0B
WHITE = (255, 255, 255)
DARK_TEXT = (30, 41, 59)

def create_smooth_circle_icon(size, bg_gradient_colors, icon_draw_fn, outline_color=None):
    """Render supersampled rounded icon with soft 3D glass look"""
    scale = 3
    s = size * scale
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Outer soft drop shadow
    shadow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    s_draw = ImageDraw.Draw(shadow)
    margin = int(18 * scale)
    s_draw.ellipse([margin, margin + int(10 * scale), s - margin, s - margin + int(10 * scale)], fill=(0, 60, 50, 45))
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(12 * scale)))
    img.paste(shadow, (0, 0), shadow)

    # Base gradient circle
    base = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    b_draw = ImageDraw.Draw(base)
    c0, c1 = bg_gradient_colors
    for y in range(margin, s - margin):
        ratio = (y - margin) / float(s - 2 * margin)
        r = int(c0[0] * (1 - ratio) + c1[0] * ratio)
        g = int(c0[1] * (1 - ratio) + c1[1] * ratio)
        b = int(c0[2] * (1 - ratio) + c1[2] * ratio)
        b_draw.line([(margin, y), (s - margin, y)], fill=(r, g, b, 255))
    
    # Mask to rounded circle
    mask = Image.new("L", (s, s), 0)
    m_draw = ImageDraw.Draw(mask)
    m_draw.ellipse([margin, margin, s - margin, s - margin], fill=255)
    
    # Glass highlight shine on top half
    shine = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    sh_draw = ImageDraw.Draw(shine)
    sh_draw.ellipse([margin + int(10 * scale), margin + int(6 * scale), s - margin - int(10 * scale), margin + int((s - 2 * margin) * 0.45)], fill=(255, 255, 255, 65))
    shine = shine.filter(ImageFilter.GaussianBlur(int(8 * scale)))
    base.paste(shine, (0, 0), shine)

    # Outline
    if outline_color:
        b_draw.ellipse([margin, margin, s - margin, s - margin], outline=outline_color, width=int(2 * scale))

    base.putalpha(mask)
    img.paste(base, (0, 0), base)

    # Foreground symbol
    fg = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    fg_draw = ImageDraw.Draw(fg)
    icon_draw_fn(fg_draw, s, scale)
    img.paste(fg, (0, 0), fg)

    # Downsample
    return img.resize((size, size), Image.Resampling.LANCZOS)

def create_banner(width, height, bg_colors, banner_draw_fn):
    """Render high quality card banner with glass styling"""
    scale = 2
    w, h = width * scale, height * scale
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Gradient background
    c0, c1 = bg_colors
    for y in range(h):
        ratio = y / float(h)
        r = int(c0[0] * (1 - ratio) + c1[0] * ratio)
        g = int(c0[1] * (1 - ratio) + c1[1] * ratio)
        b = int(c0[2] * (1 - ratio) + c1[2] * ratio)
        draw.line([(0, y), (w, y)], fill=(r, g, b, 255))

    # Decorative geometric / soft glass spheres in background
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    o_draw = ImageDraw.Draw(overlay)
    o_draw.ellipse([int(w * 0.65), int(-h * 0.2), int(w * 1.15), int(h * 1.1)], fill=(255, 255, 255, 30))
    o_draw.ellipse([int(w * 0.1), int(h * 0.4), int(w * 0.45), int(h * 1.3)], fill=(255, 255, 255, 20))
    overlay = overlay.filter(ImageFilter.GaussianBlur(int(20 * scale)))
    img.paste(overlay, (0, 0), overlay)

    # Foreground illustration
    banner_draw_fn(draw, w, h, scale)

    return img.resize((width, height), Image.Resampling.LANCZOS)

# ==================== ICON SYMBOL RENDERERS ====================

def draw_law_new(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Document sheet
    w, h = int(70 * scale), int(95 * scale)
    x0, y0 = cx - w // 2 - int(5 * scale), cy - h // 2
    draw.rounded_rectangle([x0, y0, x0 + w, y0 + h], radius=int(8 * scale), fill=WHITE, outline=MINT_LIGHT, width=int(3 * scale))
    # Document lines
    for i in range(3):
        ly = y0 + int((24 + i * 16) * scale)
        draw.rounded_rectangle([x0 + int(12 * scale), ly, x0 + w - int(12 * scale), ly + int(4 * scale)], radius=int(2 * scale), fill=(200, 230, 225))
    # Plus badge with gold
    bx, by = cx + int(22 * scale), cy + int(22 * scale)
    br = int(22 * scale)
    draw.ellipse([bx - br, by - br, bx + br, by + br], fill=GOLD_ACCENT, outline=WHITE, width=int(3 * scale))
    pw, pl = int(4 * scale), int(14 * scale)
    draw.rounded_rectangle([bx - pw, by - pl, bx + pw, by + pl], radius=int(2 * scale), fill=WHITE)
    draw.rounded_rectangle([bx - pl, by - pw, bx + pl, by + pw], radius=int(2 * scale), fill=WHITE)

def draw_law_edit(draw, s, scale):
    cx, cy = s // 2, s // 2
    w, h = int(70 * scale), int(95 * scale)
    x0, y0 = cx - w // 2 - int(8 * scale), cy - h // 2
    draw.rounded_rectangle([x0, y0, x0 + w, y0 + h], radius=int(8 * scale), fill=WHITE, outline=MINT_LIGHT, width=int(3 * scale))
    for i in range(3):
        ly = y0 + int((24 + i * 16) * scale)
        draw.rounded_rectangle([x0 + int(12 * scale), ly, x0 + w - int(12 * scale), ly + int(4 * scale)], radius=int(2 * scale), fill=(200, 230, 225))
    # Pencil badge
    bx, by = cx + int(20 * scale), cy + int(18 * scale)
    draw.ellipse([bx - int(20 * scale), by - int(20 * scale), bx + int(20 * scale), by + int(20 * scale)], fill=BLUE_SECONDARY, outline=WHITE, width=int(3 * scale))
    # Diagonal pencil
    draw.polygon([(bx - int(8 * scale), by + int(8 * scale)),
                  (bx + int(10 * scale), by - int(10 * scale)),
                  (bx + int(14 * scale), by - int(6 * scale)),
                  (bx - int(4 * scale), by + int(12 * scale))], fill=WHITE)

def draw_law_delete(draw, s, scale):
    cx, cy = s // 2, s // 2
    w, h = int(70 * scale), int(95 * scale)
    x0, y0 = cx - w // 2 - int(5 * scale), cy - h // 2
    draw.rounded_rectangle([x0, y0, x0 + w, y0 + h], radius=int(8 * scale), fill=WHITE, outline=MINT_LIGHT, width=int(3 * scale))
    for i in range(3):
        ly = y0 + int((24 + i * 16) * scale)
        draw.rounded_rectangle([x0 + int(12 * scale), ly, x0 + w - int(12 * scale), ly + int(4 * scale)], radius=int(2 * scale), fill=(200, 230, 225))
    # Minus badge
    bx, by = cx + int(22 * scale), cy + int(22 * scale)
    br = int(22 * scale)
    draw.ellipse([bx - br, by - br, bx + br, by + br], fill=(225, 29, 72), outline=WHITE, width=int(3 * scale))
    draw.rounded_rectangle([bx - int(12 * scale), by - int(3 * scale), bx + int(12 * scale), by + int(3 * scale)], radius=int(2 * scale), fill=WHITE)

def draw_local(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Pin / City silhouette
    r = int(32 * scale)
    draw.ellipse([cx - r, cy - int(45 * scale), cx + r, cy + int(15 * scale)], fill=GOLD_ACCENT, outline=WHITE, width=int(4 * scale))
    draw.polygon([(cx - int(24 * scale), cy - int(6 * scale)),
                  (cx + int(24 * scale), cy - int(6 * scale)),
                  (cx, cy + int(48 * scale))], fill=GOLD_ACCENT)
    draw.ellipse([cx - int(14 * scale), cy - int(30 * scale), cx + int(14 * scale), cy - int(2 * scale)], fill=WHITE)

def draw_oversight(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Shield with eye
    w, h = int(60 * scale), int(75 * scale)
    draw.polygon([(cx, cy - int(40 * scale)),
                  (cx + w // 2, cy - int(25 * scale)),
                  (cx + w // 2, cy + int(10 * scale)),
                  (cx, cy + int(40 * scale)),
                  (cx - w // 2, cy + int(10 * scale)),
                  (cx - w // 2, cy - int(25 * scale))], fill=WHITE, outline=MINT_LIGHT, width=int(3 * scale))
    # Eye in center
    draw.ellipse([cx - int(18 * scale), cy - int(14 * scale), cx + int(18 * scale), cy + int(14 * scale)], fill=BLUE_SECONDARY)
    draw.ellipse([cx - int(8 * scale), cy - int(8 * scale), cx + int(8 * scale), cy + int(8 * scale)], fill=WHITE)

def draw_receipt_check(draw, s, scale):
    cx, cy = s // 2, s // 2
    r = int(50 * scale)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WHITE)
    # Checkmark
    coords = [
        (cx - int(26 * scale), cy - int(2 * scale)),
        (cx - int(8 * scale), cy + int(18 * scale)),
        (cx + int(28 * scale), cy - int(20 * scale))
    ]
    draw.line(coords, fill=MINT_PRIMARY, width=int(8 * scale), joint="curve")

def draw_meeting_in_person(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Table (oval)
    draw.ellipse([cx - int(45 * scale), cy - int(10 * scale), cx + int(45 * scale), cy + int(28 * scale)], fill=WHITE, outline=MINT_LIGHT, width=int(3 * scale))
    # Two people / chairs
    # Person 1 (left)
    draw.ellipse([cx - int(38 * scale), cy - int(34 * scale), cx - int(18 * scale), cy - int(14 * scale)], fill=GOLD_ACCENT)
    draw.rounded_rectangle([cx - int(44 * scale), cy - int(12 * scale), cx - int(12 * scale), cy + int(10 * scale)], radius=int(6 * scale), fill=GOLD_ACCENT)
    # Person 2 (right)
    draw.ellipse([cx + int(18 * scale), cy - int(34 * scale), cx + int(38 * scale), cy - int(14 * scale)], fill=MINT_PRIMARY)
    draw.rounded_rectangle([cx + int(12 * scale), cy - int(12 * scale), cx + int(44 * scale), cy + int(10 * scale)], radius=int(6 * scale), fill=MINT_PRIMARY)

def draw_meeting_phone(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Smartphone with call icon
    w, h = int(50 * scale), int(85 * scale)
    draw.rounded_rectangle([cx - w // 2, cy - h // 2, cx + w // 2, cy + h // 2], radius=int(12 * scale), fill=WHITE, outline=MINT_LIGHT, width=int(4 * scale))
    draw.rounded_rectangle([cx - w // 2 + int(6 * scale), cy - h // 2 + int(10 * scale), cx + w // 2 - int(6 * scale), cy + h // 2 - int(14 * scale)], radius=int(6 * scale), fill=(220, 245, 242))
    # Phone handset inside screen
    r = int(14 * scale)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=MINT_PRIMARY)
    draw.arc([cx - int(10 * scale), cy - int(10 * scale), cx + int(10 * scale), cy + int(10 * scale)], start=210, end=330, fill=WHITE, width=int(4 * scale))

def draw_meeting_online(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Video camera body
    bw, bh = int(56 * scale), int(44 * scale)
    draw.rounded_rectangle([cx - bw // 2 - int(10 * scale), cy - bh // 2, cx + bw // 2 - int(10 * scale), cy + bh // 2], radius=int(10 * scale), fill=WHITE, outline=MINT_LIGHT, width=int(4 * scale))
    # Camera lens triangle
    lx = cx + bw // 2 - int(6 * scale)
    draw.polygon([(lx, cy - int(8 * scale)),
                  (lx + int(24 * scale), cy - int(22 * scale)),
                  (lx + int(24 * scale), cy + int(22 * scale)),
                  (lx, cy + int(8 * scale))], fill=WHITE)
    # Lens circle inside
    draw.ellipse([cx - int(20 * scale), cy - int(12 * scale), cx - int(4 * scale), cy + int(12 * scale)], fill=MINT_PRIMARY)

def draw_three_people(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Central leader
    draw.ellipse([cx - int(16 * scale), cy - int(42 * scale), cx + int(16 * scale), cy - int(10 * scale)], fill=MINT_PRIMARY, outline=WHITE, width=int(2 * scale))
    draw.rounded_rectangle([cx - int(26 * scale), cy - int(8 * scale), cx + int(26 * scale), cy + int(36 * scale)], radius=int(12 * scale), fill=MINT_PRIMARY, outline=WHITE, width=int(2 * scale))
    # Left person
    draw.ellipse([cx - int(48 * scale), cy - int(32 * scale), cx - int(22 * scale), cy - int(6 * scale)], fill=GOLD_ACCENT)
    draw.rounded_rectangle([cx - int(54 * scale), cy - int(4 * scale), cx - int(16 * scale), cy + int(28 * scale)], radius=int(10 * scale), fill=GOLD_ACCENT)
    # Right person
    draw.ellipse([cx + int(22 * scale), cy - int(32 * scale), cx + int(48 * scale), cy - int(6 * scale)], fill=BLUE_SECONDARY)
    draw.rounded_rectangle([cx + int(16 * scale), cy - int(4 * scale), cx + int(54 * scale), cy + int(28 * scale)], radius=int(10 * scale), fill=BLUE_SECONDARY)

def draw_commission_social(draw, s, scale):
    draw_three_people(draw, s, scale)

def draw_commission_economy(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Bar chart 3 bars
    draw.rounded_rectangle([cx - int(36 * scale), cy + int(4 * scale), cx - int(16 * scale), cy + int(34 * scale)], radius=int(4 * scale), fill=WHITE)
    draw.rounded_rectangle([cx - int(10 * scale), cy - int(16 * scale), cx + int(10 * scale), cy + int(34 * scale)], radius=int(4 * scale), fill=GOLD_ACCENT)
    draw.rounded_rectangle([cx + int(16 * scale), cy - int(36 * scale), cx + int(36 * scale), cy + int(34 * scale)], radius=int(4 * scale), fill=WHITE)

def draw_commission_education(draw, s, scale):
    cx, cy = s // 2, s // 2
    # Graduation cap / open book
    draw.polygon([(cx, cy - int(34 * scale)),
                  (cx + int(44 * scale), cy - int(12 * scale)),
                  (cx, cy + int(10 * scale)),
                  (cx - int(44 * scale), cy - int(12 * scale))], fill=WHITE)
    draw.polygon([(cx - int(30 * scale), cy - int(2 * scale)),
                  (cx + int(30 * scale), cy - int(2 * scale)),
                  (cx + int(24 * scale), cy + int(22 * scale)),
                  (cx - int(24 * scale), cy + int(22 * scale))], fill=WHITE)

def draw_empty_magnifier(draw, s, scale):
    cx, cy = s // 2 - int(10 * scale), s // 2 - int(10 * scale)
    r = int(36 * scale)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, 180), outline=MINT_LIGHT, width=int(6 * scale))
    # Handle
    hx, hy = cx + int(28 * scale), cy + int(28 * scale)
    draw.line([(hx, hy), (hx + int(32 * scale), hy + int(32 * scale))], fill=MINT_PRIMARY, width=int(10 * scale))

def draw_official_stamp(draw, s, scale):
    cx, cy = s // 2, s // 2
    r = int(48 * scale)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=None, outline=GOLD_ACCENT, width=int(5 * scale))
    draw.ellipse([cx - r + int(8 * scale), cy - r + int(8 * scale), cx + r - int(8 * scale), cy + r - int(8 * scale)], fill=None, outline=GOLD_ACCENT, width=int(2 * scale))
    # Star in center
    draw.polygon([(cx, cy - int(22 * scale)),
                  (cx + int(7 * scale), cy - int(7 * scale)),
                  (cx + int(22 * scale), cy - int(5 * scale)),
                  (cx + int(11 * scale), cy + int(7 * scale)),
                  (cx + int(14 * scale), cy + int(22 * scale)),
                  (cx, cy + int(14 * scale)),
                  (cx - int(14 * scale), cy + int(22 * scale)),
                  (cx - int(11 * scale), cy + int(7 * scale)),
                  (cx - int(22 * scale), cy - int(5 * scale)),
                  (cx - int(7 * scale), cy - int(7 * scale))], fill=GOLD_ACCENT)

# ==================== BANNER RENDERERS ====================

def draw_banner_suggestions_wizard(draw, w, h, scale):
    # 3D floating book + lightbulb
    cx = int(w * 0.78)
    cy = int(h * 0.5)
    r = int(44 * scale)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GOLD_ACCENT, outline=WHITE, width=int(4 * scale))
    draw.polygon([(cx, cy - int(28 * scale)),
                  (cx + int(18 * scale), cy - int(12 * scale)),
                  (cx + int(12 * scale), cy + int(16 * scale)),
                  (cx - int(12 * scale), cy + int(16 * scale)),
                  (cx - int(18 * scale), cy - int(12 * scale))], fill=WHITE)

def draw_banner_meetings(draw, w, h, scale):
    # 3D calendar with gold clock
    cx = int(w * 0.8)
    cy = int(h * 0.5)
    cw, ch = int(70 * scale), int(60 * scale)
    draw.rounded_rectangle([cx - cw // 2, cy - ch // 2, cx + cw // 2, cy + ch // 2], radius=int(10 * scale), fill=WHITE)
    draw.rounded_rectangle([cx - cw // 2, cy - ch // 2, cx + cw // 2, cy - ch // 2 + int(16 * scale)], radius=int(8 * scale), fill=MINT_PRIMARY)
    # Gold clock overlay
    bx, by = cx + int(22 * scale), cy + int(18 * scale)
    br = int(22 * scale)
    draw.ellipse([bx - br, by - br, bx + br, by + br], fill=GOLD_ACCENT, outline=WHITE, width=int(3 * scale))
    draw.line([(bx, by), (bx, by - int(12 * scale))], fill=WHITE, width=int(3 * scale))
    draw.line([(bx, by), (bx + int(8 * scale), by)], fill=WHITE, width=int(3 * scale))

def draw_banner_majlis(draw, w, h, scale):
    # Majlis columns & dome silhouettes
    cx = int(w * 0.78)
    cy = int(h * 0.5)
    # Dome
    dr = int(46 * scale)
    draw.chord([cx - dr, cy - int(38 * scale), cx + dr, cy + int(20 * scale)], start=180, end=360, fill=(255, 255, 255, 180))
    # Columns
    for dx in [-36, -18, 0, 18, 36]:
        col_x = cx + int(dx * scale)
        draw.rounded_rectangle([col_x - int(5 * scale), cy + int(10 * scale), col_x + int(5 * scale), cy + int(45 * scale)], radius=int(3 * scale), fill=WHITE)

def main():
    base_parlink = "parlink/assets/images"
    base_rep = "representatives/assets/images"

    sections = {
        "suggestions": [
            ("icon_type_law_new.png", 160, (MINT_PRIMARY, MINT_DARK), draw_law_new),
            ("icon_type_law_edit.png", 160, (MINT_PRIMARY, MINT_DARK), draw_law_edit),
            ("icon_type_law_delete.png", 160, (MINT_PRIMARY, MINT_DARK), draw_law_delete),
            ("icon_type_local.png", 160, (MINT_PRIMARY, MINT_DARK), draw_local),
            ("icon_type_oversight.png", 160, (MINT_PRIMARY, MINT_DARK), draw_oversight),
            ("icon_receipt_check.png", 160, (MINT_PRIMARY, MINT_LIGHT), draw_receipt_check),
        ],
        "meetings": [
            ("icon_meeting_in_person.png", 160, (MINT_PRIMARY, MINT_DARK), draw_meeting_in_person),
            ("icon_meeting_phone.png", 160, (MINT_PRIMARY, MINT_DARK), draw_meeting_phone),
            ("icon_meeting_online.png", 160, (BLUE_SECONDARY, MINT_PRIMARY), draw_meeting_online),
            ("icon_reschedule.png", 160, (GOLD_ACCENT, (217, 119, 6)), draw_law_edit),
            ("icon_cancel_meeting.png", 160, ((225, 29, 72), (190, 18, 60)), draw_law_delete),
        ],
        "representatives": [
            ("icon_three_people.png", 160, (MINT_PRIMARY, MINT_DARK), draw_three_people),
            ("icon_commission_social.png", 160, (MINT_PRIMARY, MINT_LIGHT), draw_commission_social),
            ("icon_commission_economy.png", 160, (BLUE_SECONDARY, MINT_DARK), draw_commission_economy),
            ("icon_commission_education.png", 160, (GOLD_ACCENT, (217, 119, 6)), draw_commission_education),
            ("icon_empty_magnifier.png", 160, (MINT_PALE, (210, 235, 230)), draw_empty_magnifier),
        ],
        "office_chat": [
            ("icon_official_stamp.png", 160, (MINT_PRIMARY, MINT_DARK), draw_official_stamp),
            ("icon_doc_pdf.png", 160, ((225, 29, 72), (190, 18, 60)), draw_law_new),
            ("icon_chat_gallery.png", 160, (BLUE_SECONDARY, MINT_PRIMARY), draw_meeting_online),
            ("icon_failed_retry.png", 160, (GOLD_ACCENT, (217, 119, 6)), draw_law_delete),
        ]
    }

    # Banners: (filename, width, height, bg_colors, draw_fn)
    banners = {
        "suggestions": [
            ("banner_wizard.png", 720, 280, (MINT_PRIMARY, MINT_DARK), draw_banner_suggestions_wizard),
        ],
        "meetings": [
            ("banner_meetings.png", 720, 280, (MINT_PRIMARY, BLUE_SECONDARY), draw_banner_meetings),
        ],
        "representatives": [
            ("banner_majlis_dome.png", 720, 280, (MINT_DARK, (0, 100, 90)), draw_banner_majlis),
        ]
    }

    for target_base in [base_parlink, base_rep]:
        for sec, items in sections.items():
            dir_path = os.path.join(target_base, sec)
            ensure_dir(dir_path)
            for fname, size, colors, draw_fn in items:
                out_path = os.path.join(dir_path, fname)
                img = create_smooth_circle_icon(size, colors, draw_fn)
                img.save(out_path, "PNG")
                print(f"Generated: {out_path}")

        for sec, b_items in banners.items():
            dir_path = os.path.join(target_base, sec)
            ensure_dir(dir_path)
            for fname, w, h, colors, draw_fn in b_items:
                out_path = os.path.join(dir_path, fname)
                img = create_banner(w, h, colors, draw_fn)
                img.save(out_path, "PNG")
                print(f"Generated Banner: {out_path}")

if __name__ == "__main__":
    main()
