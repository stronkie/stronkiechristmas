#!/usr/bin/env python3
"""make_room.py - the cosy living room, drawn in code (used by make_assets.py):
  room(w, h, morning=False) -> (RGB image, flame class map)
  * night  : the loading screen - fire in the fireplace (4 flame classes for
             the colour cycling in the loader), snow and the moon outside
  * morning: the Christmas morning finale - the elf asleep on the rug under
             the tree, presents unwrapped, dawn outside
Drawn at 2x and scaled down so it sits with the painted story pictures."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 2   # drawing scale


def room(w, h, morning=False, seed=4):
    W, H = w * S, h * S
    rng = np.random.default_rng(seed)
    im = Image.new('RGB', (W, H), (90, 20, 24))
    d = ImageDraw.Draw(im)
    fy = int(H * 0.70)                                   # floor line
    # wallpaper: dark red with soft stripes and little gold dots
    for x in range(0, W, 24):
        d.rectangle((x, 0, x + 11, fy), fill=(104, 24, 30))
    for y in range(10, fy - 30, 36):
        for x in range(12 + (y // 36 % 2) * 12, W, 24):
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(170, 120, 50))
    # wainscot
    d.rectangle((0, fy - 34, W, fy), fill=(70, 38, 22))
    d.line((0, fy - 34, W, fy - 34), fill=(120, 74, 40), width=3)
    for x in range(10, W, 60):
        d.rectangle((x, fy - 28, x + 46, fy - 6), outline=(52, 28, 16), width=2)
    # floor planks
    d.rectangle((0, fy, W, H), fill=(110, 66, 34))
    for i, y in enumerate(range(fy, H, 14)):
        d.line((0, y, W, y), fill=(80, 46, 24), width=2)
        off = (i * 37) % 90
        for x in range(off, W, 90):
            d.line((x, y, x, y + 14), fill=(80, 46, 24), width=2)
    # window (centre)
    wx0, wy0, wx1, wy1 = int(W * 0.40), int(H * 0.10), int(W * 0.66), int(H * 0.50)
    sky_top, sky_bot = ((70, 90, 160), (230, 170, 170)) if morning else ((8, 14, 48), (30, 50, 110))
    for y in range(wy0, wy1):
        t = (y - wy0) / (wy1 - wy0)
        c = tuple(int(sky_top[k] * (1 - t) + sky_bot[k] * t) for k in range(3))
        d.line((wx0, y, wx1, y), fill=c)
    if not morning:
        d.ellipse((wx1 - 44, wy0 + 12, wx1 - 16, wy0 + 40), fill=(240, 236, 200))
        d.ellipse((wx1 - 38, wy0 + 10, wx1 - 12, wy0 + 36), fill=sky_top)
    # snowy roofs outside
    d.polygon([(wx0, wy1 - 30), (wx0 + 40, wy1 - 52), (wx0 + 80, wy1 - 30)], fill=(235, 240, 255))
    d.polygon([(wx0 + 60, wy1 - 22), (wx0 + 110, wy1 - 46), (wx1, wy1 - 26), (wx1, wy1)], fill=(220, 228, 250))
    d.rectangle((wx0, wy1 - 22, wx1, wy1), fill=(240, 244, 255))
    for _ in range(40):
        x, y = rng.integers(wx0, wx1), rng.integers(wy0, wy1 - 20)
        d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=(250, 250, 255))
    # window frame + cross + sill with snow
    d.rectangle((wx0 - 6, wy0 - 6, wx1 + 6, wy1 + 6), outline=(240, 236, 226), width=8)
    d.line(((wx0 + wx1) // 2, wy0, (wx0 + wx1) // 2, wy1), fill=(240, 236, 226), width=5)
    d.line((wx0, (wy0 + wy1) // 2, wx1, (wy0 + wy1) // 2), fill=(240, 236, 226), width=5)
    d.rectangle((wx0 - 14, wy1 + 6, wx1 + 14, wy1 + 14), fill=(200, 196, 186))
    # garland over the window
    for i in range(0, 12):
        x = wx0 - 10 + i * (wx1 - wx0 + 20) // 11
        y = wy0 - 10 + int(6 * math.sin(i * math.pi / 2))
        d.ellipse((x - 8, y - 6, x + 8, y + 6), fill=(20, 90, 40))
        d.ellipse((x - 2, y + 2, x + 2, y + 6), fill=[(230, 30, 30), (250, 210, 60), (60, 120, 240)][i % 3])
    # fireplace (left)
    fx0, fx1 = int(W * 0.05), int(W * 0.33)
    fy0 = int(H * 0.30)
    d.rectangle((fx0, fy0, fx1, fy), fill=(130, 120, 112))
    for y in range(fy0, fy, 12):                              # stones
        off = 0 if (y // 12) % 2 else 14
        for x in range(fx0 + off, fx1, 28):
            d.rectangle((x, y, min(x + 26, fx1), min(y + 10, fy)), outline=(96, 88, 82), width=2)
    d.rectangle((fx0 - 10, fy0 - 12, fx1 + 10, fy0), fill=(88, 50, 26))       # mantel
    d.line((fx0 - 10, fy0 - 12, fx1 + 10, fy0 - 12), fill=(140, 90, 50), width=3)
    ox0, ox1, oy0 = fx0 + 22, fx1 - 22, fy0 + 30
    d.rectangle((ox0, oy0, ox1, fy), fill=(20, 10, 8))
    d.pieslice((ox0, oy0 - 30, ox1, oy0 + 30), 180, 360, fill=(20, 10, 8))
    # logs
    d.ellipse((ox0 + 10, fy - 18, ox1 - 30, fy - 4), fill=(90, 50, 22))
    d.ellipse((ox0 + 30, fy - 16, ox1 - 8, fy - 2), fill=(110, 62, 28))
    # flames: classes 1..4 (1 = hottest), shaped tongues
    flame = Image.new('L', (W, H), 0)
    fd = ImageDraw.Draw(flame)
    cx, base = (ox0 + ox1) // 2, fy - 12
    fw = (ox1 - ox0) // 2 - 6
    for k in range(9):
        x = cx - fw + k * (2 * fw) // 8 + int(rng.integers(-4, 5))
        hgt = int((60 if morning else 70) * (1 - abs(k - 4) / 6) * rng.uniform(0.8, 1.15))
        for cls, sc in ((4, 1.0), (3, 0.78), (2, 0.55), (1, 0.32)):
            hh = int(hgt * sc); ww = int(10 * sc) + 3
            fd.polygon([(x - ww, base), (x, base - hh), (x + ww, base)], fill=cls)
    farr = np.array(flame)
    fcol = {1: (255, 250, 190), 2: (255, 200, 60), 3: (250, 120, 20), 4: (190, 40, 10)}
    a = np.array(im)
    for c, col in fcol.items():
        a[farr == c] = col
    im = Image.fromarray(a); d = ImageDraw.Draw(im)
    # warm glow on the floor in front of the fire
    glow = Image.new('L', (W, H), 0)
    ImageDraw.Draw(glow).ellipse((fx0 - 30, fy - 10, fx1 + 30, fy + 50), fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(14))
    a = np.array(im).astype(int)
    g = np.array(glow)[:, :, None] / 255.0
    a = np.clip(a + g * np.array([150, 80, 10]), 0, 255).astype(np.uint8)
    a[farr > 0] = np.array(Image.fromarray(a))[farr > 0]
    im = Image.fromarray(a); d = ImageDraw.Draw(im)
    # stockings on the mantel
    for i, x in enumerate((fx0 + 10, fx0 + 52, fx0 + 94)):
        col = [(200, 24, 30), (30, 140, 50), (200, 24, 30)][i]
        d.rectangle((x, fy0 - 2, x + 18, fy0 + 4), fill=(245, 245, 245))
        d.polygon([(x + 2, fy0 + 4), (x + 16, fy0 + 4), (x + 16, fy0 + 30), (x + 24, fy0 + 34),
                   (x + 22, fy0 + 42), (x + 4, fy0 + 40), (x + 2, fy0 + 30)], fill=col)
        if morning:   # full: a candy cane sticks out
            d.line((x + 12, fy0 - 2, x + 12, fy0 - 14), fill=(240, 240, 240), width=3)
            d.arc((x + 12, fy0 - 20, x + 22, fy0 - 10), 180, 360, fill=(220, 30, 30), width=3)
    # candles on the mantel
    for x in (fx1 - 30, fx1 - 16):
        d.rectangle((x, fy0 - 30, x + 6, fy0 - 12), fill=(240, 236, 220))
        d.ellipse((x, fy0 - 40, x + 6, fy0 - 30), fill=(255, 210, 80))
    # the tree (right)
    tx = int(W * 0.84); tt = int(H * 0.08); tb = fy + 16
    d.rectangle((tx - 8, tb - 18, tx + 8, tb + 4), fill=(90, 50, 25))
    layers = 5
    for i in range(layers):
        y0 = tt + i * (tb - tt - 30) // layers
        y1 = y0 + (tb - tt) // layers + 26
        half = 22 + i * 18
        d.polygon([(tx, y0), (tx - half, y1), (tx + half, y1)], fill=(22, 96 - i * 6, 46))
        d.line((tx - half + 6, y1 - 2, tx + half - 6, y1 - 2), fill=(14, 64, 32), width=3)
    # garland + lights + baubles on the tree
    lights = []
    for i in range(layers):
        y = tt + 30 + i * (tb - tt - 30) // layers
        half = 14 + i * 18
        for k in range(-half, half + 1, 12):
            yy = y + int(abs(k) * 0.35)
            lights.append((tx + k, yy))
    for k, (x, y) in enumerate(lights):
        col = [(255, 60, 60), (255, 220, 70), (90, 150, 255), (255, 255, 230)][k % 4]
        d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=col)
    for _ in range(14):
        i = rng.integers(1, layers)
        y = tt + 20 + i * (tb - tt - 30) // layers + int(rng.integers(0, 20))
        half = 10 + i * 16
        x = tx + int(rng.integers(-half, half))
        d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=[(200, 30, 40), (220, 180, 40), (40, 80, 200)][int(rng.integers(0, 3))])
        d.ellipse((x - 2, y - 3, x, y - 1), fill=(255, 255, 255))
    # star on top
    pts = []
    for k in range(10):
        r = 14 if k % 2 == 0 else 6
        a_ = -math.pi / 2 + k * math.pi / 5
        pts.append((tx + r * math.cos(a_), tt + 4 + r * math.sin(a_)))
    d.polygon(pts, fill=(255, 225, 60), outline=(255, 250, 200))
    # presents under the tree
    boxes = [(tx - 70, 26, 22, (200, 30, 40), (250, 210, 60)), (tx - 40, 34, 28, (40, 120, 60), (240, 240, 240)),
             (tx + 2, 30, 24, (50, 80, 200), (250, 210, 60)), (tx + 34, 24, 20, (230, 200, 60), (200, 30, 40))]
    for i, (x, bw, bh, c1, c2) in enumerate(boxes):
        y1 = tb + 10; y0 = y1 - bh
        if morning and i in (1, 2):   # unwrapped: open box, paper on the floor
            d.rectangle((x, y0 + 8, x + bw, y1), fill=(170, 130, 80))
            d.rectangle((x - 2, y0 + 4, x + bw + 2, y0 + 10), fill=(140, 100, 60))
            for j in range(4):
                px = x - 20 + int(rng.integers(0, bw + 30)); py = y1 + int(rng.integers(2, 14))
                d.polygon([(px, py), (px + 10, py - 4), (px + 14, py + 4), (px + 4, py + 8)], fill=c1)
            continue
        d.rectangle((x, y0, x + bw, y1), fill=c1)
        d.rectangle((x + bw // 2 - 2, y0, x + bw // 2 + 2, y1), fill=c2)
        d.rectangle((x, y0 + bh // 2 - 2, x + bw, y0 + bh // 2 + 2), fill=c2)
        d.ellipse((x + bw // 2 - 7, y0 - 6, x + bw // 2, y0 + 1), outline=c2, width=2)
        d.ellipse((x + bw // 2, y0 - 6, x + bw // 2 + 7, y0 + 1), outline=c2, width=2)
    # rug
    d.ellipse((int(W * 0.12), fy + 22, int(W * 0.62), H - 6), fill=(30, 100, 50))
    d.ellipse((int(W * 0.15), fy + 28, int(W * 0.59), H - 12), outline=(200, 40, 40), width=3)
    if morning:
        # toys on the floor: a train and a teddy
        x0 = int(W * 0.66); y0 = H - 40
        d.rectangle((x0, y0, x0 + 36, y0 + 18), fill=(200, 30, 30))
        d.rectangle((x0 + 24, y0 - 12, x0 + 36, y0), fill=(200, 30, 30))
        for xx in (x0 + 6, x0 + 28):
            d.ellipse((xx - 6, y0 + 14, xx + 6, y0 + 26), fill=(30, 30, 30))
        tx0 = int(W * 0.10); ty0 = H - 58
        d.ellipse((tx0, ty0 + 16, tx0 + 30, ty0 + 46), fill=(170, 110, 60))
        d.ellipse((tx0 + 5, ty0, tx0 + 25, ty0 + 20), fill=(170, 110, 60))
        d.ellipse((tx0 + 2, ty0 - 4, tx0 + 10, ty0 + 4), fill=(170, 110, 60))
        d.ellipse((tx0 + 20, ty0 - 4, tx0 + 28, ty0 + 4), fill=(170, 110, 60))
        d.point([(tx0 + 11, ty0 + 8), (tx0 + 18, ty0 + 8)], fill=(0, 0, 0))
    im = im.resize((w, h), Image.LANCZOS)
    farr_small = np.array(Image.fromarray(farr).resize((w, h), Image.NEAREST))
    if morning:
        im = sleeping_elf(im, int(w * 0.30), h - 30)
    return im, farr_small


def sleeping_elf(im, x, y):
    """the little elf (the sprite art) lying asleep on the rug, with 'Z z z'"""
    import art_sprites as A
    rows = A.ELF_FRAMES['elf_stand_x'] if 'elf_stand_x' in A.ELF_FRAMES else A.elf(A.BODY, A.LEGS_STAND)
    pal = {k: tuple(v * 17 for v in A.SPR_PAL[i]) for k, i in A.SPR_KEY.items()}
    spr = Image.new('RGBA', (16, len(rows)), (0, 0, 0, 0))
    for yy, r in enumerate(rows):
        for xx, c in enumerate(r):
            if c != '.':
                spr.putpixel((xx, yy), pal[c] + (255,))
    spr = spr.rotate(90, expand=True)                 # lying down, head to the left
    spr = spr.resize((spr.width * 2, spr.height * 2), Image.NEAREST)
    im = im.convert('RGBA')
    im.alpha_composite(spr, (x, y - spr.height // 2))
    d = ImageDraw.Draw(im)
    from PIL import ImageFont
    f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 9)
    f2 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 7)
    d.text((x + 2, y - 30), 'Z', font=f, fill=(255, 255, 255, 255))
    d.text((x + 11, y - 38), 'z', font=f2, fill=(255, 255, 255, 255))
    d.text((x + 17, y - 44), 'z', font=f2, fill=(230, 230, 255, 255))
    return im.convert('RGB')


if __name__ == '__main__':
    import sys, os
    sys.path.insert(0, os.path.dirname(__file__))
    a, f = room(320, 256)
    a.save('/tmp/room_night.png')
    b, _ = room(320, 176, morning=True)
    b.save('/tmp/room_morning.png')
