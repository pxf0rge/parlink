import os
from PIL import Image, ImageDraw, ImageFilter

def create_glass_city_council_assets():
    base_dir = r"c:\Parlink\parlink\assets\images\city_council"
    os.makedirs(base_dir, exist_ok=True)

    # 1. banner_city_hall_glass.png (800x450)
    w, h = 800, 450
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    # Background soft gradient
    for y in range(h):
        r = int(0 + (10 - 0) * (y / h))
        g = int(168 + (143 - 168) * (y / h))
        b = int(152 + (130 - 152) * (y / h))
        a = int(35 + 45 * (y / h))
        draw.line([(0, y), (w, y)], fill=(r, g, b, a))

    # City hall silhouette & dome
    draw.rounded_rectangle([150, 180, 650, 400], radius=24, fill=(255, 255, 255, 70), outline=(255, 255, 255, 180), width=3)
    # Columns
    for cx in range(210, 600, 65):
        draw.rounded_rectangle([cx, 220, cx + 35, 395], radius=10, fill=(0, 168, 152, 90), outline=(255, 255, 255, 140), width=2)
    # Pediment / Dome
    draw.polygon([(130, 180), (400, 70), (670, 180)], fill=(0, 143, 130, 120), outline=(255, 255, 255, 190))
    draw.ellipse([340, 30, 460, 150], fill=(77, 201, 187, 140), outline=(255, 215, 0, 220), width=3)
    # Glow blur
    img_blur = img.filter(ImageFilter.GaussianBlur(1))
    final_banner = Image.alpha_composite(img, img_blur)
    final_banner.save(os.path.join(base_dir, "banner_city_hall_glass.png"), "PNG")
    print("Generated banner_city_hall_glass.png")

    # 2. icon_council_badge.png (256x256)
    size = (256, 256)
    b_img = Image.new("RGBA", size, (0, 0, 0, 0))
    b_draw = ImageDraw.Draw(b_img)
    b_draw.ellipse([20, 20, 236, 236], fill=(0, 168, 152, 220), outline=(255, 255, 255, 240), width=4)
    b_draw.ellipse([36, 36, 220, 220], fill=(0, 128, 216, 90), outline=(255, 215, 0, 190), width=2)
    # Council mini emblem inside
    b_draw.polygon([(60, 170), (128, 90), (196, 170)], fill=(255, 255, 255, 220))
    b_draw.rounded_rectangle([80, 170, 176, 205], radius=6, fill=(255, 255, 255, 200))
    b_img.save(os.path.join(base_dir, "icon_council_badge.png"), "PNG")
    print("Generated icon_council_badge.png")

    # 3. icon_urban_development.png (256x256)
    u_img = Image.new("RGBA", size, (0, 0, 0, 0))
    u_draw = ImageDraw.Draw(u_img)
    u_draw.rounded_rectangle([25, 25, 231, 231], radius=32, fill=(245, 248, 248, 230), outline=(0, 168, 152, 180), width=3)
    u_draw.rectangle([60, 110, 110, 200], fill=(0, 168, 152, 190))
    u_draw.rectangle([125, 70, 185, 200], fill=(0, 128, 216, 210))
    u_img.save(os.path.join(base_dir, "icon_urban_development.png"), "PNG")
    print("Generated icon_urban_development.png")

    # 4. icon_green_city.png (256x256)
    g_img = Image.new("RGBA", size, (0, 0, 0, 0))
    g_draw = ImageDraw.Draw(g_img)
    g_draw.rounded_rectangle([25, 25, 231, 231], radius=32, fill=(236, 246, 245, 230), outline=(5, 150, 105, 180), width=3)
    g_draw.ellipse([70, 70, 186, 186], fill=(5, 150, 105, 180), outline=(255, 255, 255, 230), width=3)
    g_img.save(os.path.join(base_dir, "icon_green_city.png"), "PNG")
    print("Generated icon_green_city.png")

    # 5. icon_city_resolution.png (256x256)
    r_img = Image.new("RGBA", size, (0, 0, 0, 0))
    r_draw = ImageDraw.Draw(r_img)
    r_draw.rounded_rectangle([25, 25, 231, 231], radius=32, fill=(255, 255, 255, 240), outline=(217, 119, 6, 180), width=3)
    r_draw.rectangle([65, 55, 191, 205], fill=(245, 248, 248, 220), outline=(217, 119, 6, 150), width=2)
    for ly in range(90, 180, 25):
        r_draw.line([(85, ly), (170, ly)], fill=(0, 168, 152, 180), width=3)
    r_img.save(os.path.join(base_dir, "icon_city_resolution.png"), "PNG")
    print("Generated icon_city_resolution.png")

if __name__ == "__main__":
    create_glass_city_council_assets()
