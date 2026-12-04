#!/usr/bin/env python3
"""make_assets.py - converts Mark's pictures (art/source) and the pixel art
(art_sprites.py) into Amiga data in build/ and writes src/assets_gen.i.

All screens: 320 wide, 4 bitplanes interleaved (160 bytes per line).
Picture files: 16 palette words, then the bitplanes.
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
sys.path.insert(0, os.path.dirname(__file__))
from amigaimg import *
from font8 import font_bytes
import art_sprites as A

ROOT = os.path.join(os.path.dirname(__file__), '..')
SRC = os.path.join(ROOT, 'art', 'source')
OUT = os.path.join(ROOT, 'build')
PRE = os.path.join(ROOT, 'build', 'preview')
os.makedirs(OUT, exist_ok=True); os.makedirs(PRE, exist_ok=True)
gen = []           # lines for assets_gen.i
PIC_H = 176        # cutscene picture height (text band below)

def save(name, data):
    open(os.path.join(OUT, name), 'wb').write(data)
    return len(data)

def src(n):
    import glob
    f = sorted(glob.glob(os.path.join(SRC, '%02d_*' % n)))[0]
    return Image.open(f).convert('RGB')

def fit(im, w, h, yoff=0.5, xoff=0.5):
    """scale to width w (keeping aspect) then crop to h at relative offset"""
    sw, sh = im.size
    s = max(w / sw, h / sh)
    im = im.resize((round(sw * s), round(sh * s)), Image.LANCZOS)
    x = int((im.width - w) * xoff); y = int((im.height - h) * yoff)
    return im.crop((x, y, x + w, y + h))

def lights(pal):
    """palette indexes of warm bright colours (twinkle by palette cycling)"""
    out = []
    for i, (r, g, b) in enumerate(pal):
        if r >= 12 and g >= 9 and b <= 9 and i != 0:
            out.append(i)
    return out[:4]

FIX_PIC = [(1, 1, 3), (15, 15, 15)]

# ---------------------------------------------------------------------------
# 1. cutscene pictures
# ---------------------------------------------------------------------------
CROPS = {1: 0.25, 2: 0.45, 3: 0.55, 4: 0.40, 5: 0.35, 6: 0.30, 7: 0.10, 8: 1.0}
pics = {}
for n in range(1, 9):
    im = src(n)
    if n == 8:   # cut the header text line off the top first
        im = im.crop((0, 90, im.width, im.height))
    if n == 7:   # and the HUD bar off the bottom
        im = im.crop((0, 0, im.width, im.height - 150))
    im = fit(im, 320, PIC_H, yoff=CROPS[n])
    fixed = FIX_PIC + ([(14, 2, 2), (2, 10, 2)] if n == 8 else [])
    pal = make_palette(im, 16, fixed=fixed, seed=n)
    idx = remap(im, pal)
    pics[n] = (im, pal, idx)
    save('pic%d.bin' % n, pal_words(pal) + planes_interleaved(idx, 4))
    preview(idx, pal, os.path.join(PRE, 'pic%d.png' % n))
    lt = lights(pal)
    gen.append('pic%d_lights:\tdc.w\t%d%s' % (n, len(lt), ''.join(',%d' % i for i in lt)))

# ---------------------------------------------------------------------------
# 2. title: picture 8 with the logo
# ---------------------------------------------------------------------------
def logo_layer(w, h):
    lay = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    f1 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
    f2 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 16)
    def word(t, f, x, y, fill):
        for dx in (-2, -1, 0, 1, 2):
            for dy in (-2, -1, 0, 1, 2):
                d.text((x + dx + 2, y + dy + 2), t, font=f, fill=(10, 10, 30, 255))
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                d.text((x + dx, y + dy), t, font=f, fill=(255, 255, 255, 255))
        d.text((x, y), t, font=f, fill=fill)
    word('SANTA STRONKIE', f1, 8, 4, (230, 30, 30, 255))
    word('ELF RESCUE', f2, 52, 30, (40, 170, 40, 255))
    return lay

im8 = pics[8][0].copy().convert('RGBA')
im8.alpha_composite(logo_layer(260, 64), (6, 4))
im8 = im8.convert('RGB')
pal8 = pics[8][1]
idx = remap(im8, pal8)
save('title.bin', pal_words(pal8) + planes_interleaved(idx, 4))
preview(idx, pal8, os.path.join(PRE, 'title.png'))

# title band (80 lines below the picture): Stronkie Soft logo on the right
BAND_H = 256 - PIC_H
logo = Image.open(os.path.join(os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit'), 'art', 'stronkiesoft_logo.png')).convert('RGBA')
band = Image.new('RGB', (320, BAND_H), (0, 0, 0))
band.paste(logo, (320 - logo.width - 4, (BAND_H - logo.height) // 2 + 6), logo)
lc = sorted(set(tuple(int(round(v / 17)) for v in c[:3]) for c in np.asarray(logo).reshape(-1, 4) if c[3] > 128))
band_pal = [(0, 0, 0), (15, 15, 15), (15, 13, 3), (14, 3, 3), (4, 13, 4), (9, 11, 15)]
for c in lc:
    if c not in band_pal and len(band_pal) < 16:
        band_pal.append(c)
while len(band_pal) < 16:
    band_pal.append((8, 8, 8))
bidx = remap(band, band_pal)
save('titleband.bin', pal_words(band_pal) + planes_interleaved(bidx, 4))
preview(bidx, band_pal, os.path.join(PRE, 'titleband.png'))

# loading screen (for the loader): picture 6, 32 colours, full screen
im6 = fit(src(6), 320, 256, yoff=0.4).convert('RGBA')
lay = Image.new('RGBA', (320, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
f1 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
f3 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf', 11)
def outlined(t, f, x, y, fill):
    for dx in (-2, -1, 0, 1, 2):
        for dy in (-2, -1, 0, 1, 2):
            d.text((x + dx, y + dy), t, font=f, fill=(255, 255, 255, 255))
    d.text((x + 2, y + 2), t, font=f, fill=(20, 0, 0, 255))
    d.text((x, y), t, font=f, fill=fill)
outlined('SANTA STRONKIE', f1, 70, 6, (220, 25, 25, 255))
outlined('ELF RESCUE', f1, 100, 32, (30, 150, 30, 255))
d.rectangle((0, 238, 319, 255), fill=(10, 10, 40, 230))
d.text((8, 241), 'LOADING... MERRY CHRISTMAS!', font=f3, fill=(255, 220, 60, 255))
im6.alpha_composite(lay)
im6.paste(logo, (320 - logo.width - 4, 200), logo)
im6 = im6.convert('RGB')
lpal = make_palette(im6, 32, fixed=[(1, 1, 3), (15, 15, 15), (13, 2, 2), (2, 9, 2), (15, 13, 4)], seed=6)
lidx = remap(im6, lpal)
save('loading.bin', planes_interleaved(lidx, 5) + pal_words(lpal))
preview(lidx, lpal, os.path.join(PRE, 'loading.png'))

# ---------------------------------------------------------------------------
# 3. sprites (attached pairs, colours 16-31)
# ---------------------------------------------------------------------------
def sprite_bytes(rows, key=A.SPR_KEY):
    H = len(rows)
    for r in rows:
        assert len(r) == 16, (r, len(r))
    a = np.array([[key[c] for c in r] for r in rows], np.uint8)
    even = bytearray(); odd = bytearray()
    for y in range(H):
        for p, buf in ((0, even), (1, even), (2, odd), (3, odd)):
            bits = ((a[y] >> p) & 1).astype(np.uint8)
            buf += np.packbits(bits).tobytes()
    return bytes([H >> 8, H & 255]) + bytes(even) + bytes(odd)

def mirror(rows):
    return [r[::-1] for r in rows]

sprdata = bytearray(); sprlabels = []
def addspr(name, rows):
    sprlabels.append((name, len(sprdata)))
    sprdata.extend(sprite_bytes(rows))
for k, v in A.ELF_FRAMES.items():
    addspr(k + '_r', v); addspr(k + '_l', mirror(v))
for k, v in A.SLED_FRAMES.items():
    addspr(k, v)
for k, v in A.PRESENTS.items():
    addspr(k, v)
for k, v in A.OTHER.items():
    addspr(k, v)
save('sprites.bin', sprdata)
gen.append('spr_palette:\tdc.w\t' + ','.join('$%03x' % ((r << 8) | (g << 4) | b) for r, g, b in A.SPR_PAL))
# preview sheet
sheet = Image.new('RGB', (16 * 12, 32 * 4), (40, 40, 80))
P = pal_rgb(A.SPR_PAL).astype(np.uint8)
allspr = list(A.ELF_FRAMES.items()) + list(A.SLED_FRAMES.items()) + list(A.PRESENTS.items()) + list(A.OTHER.items())
for i, (k, rows) in enumerate(allspr):
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            v = A.SPR_KEY[c]
            if v:
                sheet.putpixel(((i % 12) * 16 + x, (i // 12) * 32 + y), tuple(P[v]))
sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(os.path.join(PRE, 'sprites.png'))

# ---------------------------------------------------------------------------
# helpers for bobs from ascii art
# ---------------------------------------------------------------------------
def ascii_bob(rows, key):
    a = np.array([[key[c] for c in r] for r in rows], int)
    mask = a >= 0
    a[~mask] = 0
    return a.astype(np.uint8), mask

bobdata = bytearray(); boblabels = []
def addbob(name, idx, mask):
    boblabels.append((name, len(bobdata)))
    bobdata.extend(bob_bytes(idx, mask))

# ---------------------------------------------------------------------------
# 4. Act 1: workshop screen + parts/toys
# ---------------------------------------------------------------------------
P1 = A.ACT1_PAL
rgb1 = pal_rgb(P1)
w = Image.new('RGB', (320, 256), tuple(int(v) for v in rgb1[0]))
wall = fit(src(4), 320, 200, yoff=0.0)
wall = ImageEnhance.Brightness(wall).enhance(0.55)
wall = ImageEnhance.Color(wall).enhance(0.8)
w.paste(wall.crop((0, 0, 320, 168)), (0, 20))
d = ImageDraw.Draw(w)
def C(i): return tuple(int(v) for v in rgb1[i])
# recipe bar (top)
d.rectangle((0, 0, 319, 19), fill=C(3)); d.line((0, 19, 319, 19), fill=C(1))
d.line((0, 0, 319, 0), fill=C(5))
# window (snow region) top right: keep from picture, frame it
# belts: 3 vertical conveyors
BELT_X = [40, 104, 168]
for bx in BELT_X:
    x0 = bx - 4; x1 = bx + 19
    d.rectangle((x0 - 2, 24, x1 + 2, 186), fill=C(1))
    d.rectangle((x0, 26, x1, 184), fill=C(13))
    for yy in range(28, 184, 6):
        d.line((x0 + 2, yy, x1 - 2, yy), fill=C(14))
    d.rectangle((x0 - 4, 22, x1 + 4, 32), fill=C(3)); d.rectangle((x0 - 4, 22, x1 + 4, 23), fill=C(5))
    # hopper at the bottom
    d.polygon([(x0 - 6, 186), (x1 + 6, 186), (x1 + 2, 196), (x0 - 2, 196)], fill=C(4), outline=C(1))
# labels drawn by the game (text) at y 24
# workbench right side
d.rectangle((224, 150, 319, 159), fill=C(5)); d.rectangle((224, 160, 319, 163), fill=C(3))
d.line((224, 150, 319, 150), fill=C(6))
for lx in (228, 312):
    d.rectangle((lx, 164, lx + 4, 206), fill=C(3))
d.rectangle((226, 100, 317, 148), fill=C(1)); d.rectangle((228, 102, 315, 146), fill=C(4))
d.rectangle((230, 104, 313, 144), fill=C(3))
# floor
d.rectangle((0, 196, 319, 223), fill=C(4))
for yy in (200, 208, 216):
    d.line((0, yy, 319, yy), fill=C(3))
for xx in range(0, 320, 40):
    d.line((xx, 196, xx, 223), fill=C(3))
d.line((0, 196, 319, 196), fill=C(5))
# HUD (bottom)
d.rectangle((0, 224, 319, 255), fill=C(3)); d.rectangle((2, 226, 317, 253), fill=C(0))
d.line((2, 226, 317, 226), fill=C(5)); d.line((2, 253, 317, 253), fill=C(4))
idx1 = remap(w, P1)
save('act1bg.bin', pal_words(P1) + planes_interleaved(idx1, 4))
preview(idx1, P1, os.path.join(PRE, 'act1bg.png'))

PART_ORDER = ['block', 'wheel', 'stick', 'paint_red', 'paint_blue', 'paint_yellow', 'spring', 'gear', 'buttons', 'coal']
TOY_ORDER = ['teddy', 'train', 'doll', 'robot', 'ball', 'sleigh']
for n in PART_ORDER:
    rows = A.PARTS[n]; assert len(rows) == 16 and all(len(r) == 16 for r in rows), n
    i, m = ascii_bob(rows, A.B_KEY); addbob('part_' + n, i, m)
for n in TOY_ORDER:
    rows = A.TOYS[n]; assert len(rows) == 16 and all(len(r) == 16 for r in rows), (n, [len(r) for r in rows])
    i, m = ascii_bob(rows, A.B_KEY); addbob('toy_' + n, i, m)
# sparkle bob (playfield colours)
spk = [r.replace('W', 'w').replace('p', 'y') for r in A.SPARKLE]
i, m = ascii_bob(spk + ['.' * 16] * 3, A.B_KEY); addbob('bob_sparkle', i, m)
# smoke puff for the broken machine
puff = ["................", ".....eeee.......", "...eeEEEEee.....", "..eEEEEEEEEe....",
        ".eEEEwwEEEEEe...", ".eEEwwwwEEEEe...", "..eEEEEEEEEe....", "...eeEEEEee.....",
        ".....eeee.......", "................", "................", "................",
        "................", "................", "................", "................"]
i, m = ascii_bob(puff, A.B_KEY); addbob('bob_puff', i, m)

# ---------------------------------------------------------------------------
# 5. Act 2: the desk (below the top of picture 5)
# ---------------------------------------------------------------------------
DESK_TOP = 112                      # screen lines 0..111 show picture 5
DESK_H = 256 - DESK_TOP
pal5 = pics[5][1]
P2 = [(1, 1, 2), (0, 0, 0), (15, 15, 15), (15, 14, 11), (12, 11, 8), (6, 4, 2), (8, 5, 3),
      (3, 2, 1), (13, 2, 2), (2, 10, 3), (8, 2, 2), (15, 12, 3), (7, 7, 7), (2, 3, 9), (15, 11, 8), (10, 10, 10)]
rgb2 = pal_rgb(P2)
def C2(i): return tuple(int(v) for v in rgb2[i])
dsk = Image.new('RGB', (320, DESK_H), C2(6))
d = ImageDraw.Draw(dsk)
for yy in range(0, DESK_H, 9):
    d.line((0, yy, 319, yy), fill=C2(5))
d.rectangle((0, 0, 319, 11), fill=C2(7)); d.line((0, 11, 319, 11), fill=C2(5))
# big book (left)
d.rectangle((2, 16, 97, 130), fill=C2(10)); d.rectangle((4, 18, 95, 128), fill=C2(3))
# file paper (centre) cols 13..31 -> x 104..255
d.rectangle((101, 14, 258, 130), fill=C2(1)); d.rectangle((103, 16, 256, 128), fill=C2(3))
d.rectangle((103, 16, 256, 26), fill=C2(4))
# stamps (right)
for sy, col in ((24, 8), (84, 9)):
    d.rectangle((268, sy, 314, sy + 44), fill=C2(7))
    d.rectangle((282, sy + 2, 300, sy + 18), fill=C2(5)); d.ellipse((280, sy - 6, 302, sy + 6), fill=C2(6))
    d.rectangle((270, sy + 20, 312, sy + 42), fill=C2(col))
idx2 = remap(dsk, P2)
save('act2desk.bin', pal_words(P2) + planes_interleaved(idx2, 4))
preview(idx2, P2, os.path.join(PRE, 'act2desk.png'))
gen.append('DESK_TOP\tequ\t%d' % DESK_TOP)

# ---------------------------------------------------------------------------
# 6. Act 3: street blocks, sky band, sleigh, HUD
# ---------------------------------------------------------------------------
im7 = src(7).resize((472, 315), Image.LANCZOS)
def desky(h, rows):
    a = np.asarray(h).astype(int).copy()
    sky = (a[:, :, 2] > a[:, :, 0] + 15) & ((a * (0.3, 0.59, 0.11)).sum(2) < 80)
    sky[rows:, :] = False
    a[sky] = (215, 225, 242)
    return Image.fromarray(a.astype(np.uint8))
houses = []
for x0 in (18, 136, 250, 360):
    houses.append(desky(im7.crop((x0, 172, x0 + 112, 284)).resize((96, 96), Image.LANCZOS), 40))
tree = im7.crop((44, 236, 78, 288))
ta = np.asarray(tree).astype(int)
tmask = Image.fromarray((~((ta[:, :, 2] > ta[:, :, 0] + 15) & ((ta * (0.3, 0.59, 0.11)).sum(2) < 70)) * 255).astype(np.uint8))
# yard block: snow, fence, tree
def yard(seed):
    y = Image.new('RGB', (96, 96), (220, 230, 245))
    dd = ImageDraw.Draw(y)
    rng = np.random.default_rng(seed)
    for _ in range(40):
        x, yy = rng.integers(0, 96, 2)
        dd.point((int(x), int(yy)), fill=(170, 190, 220))
    for tx, ty in ((8 + seed * 9 % 30, 6), (52, 40 - seed * 7 % 20)):
        cx = tx + 16
        dd.rectangle((cx - 2, ty + 38, cx + 2, ty + 44), fill=(90, 55, 30))
        for i, (w0, yy) in enumerate(((6, 0), (10, 10), (14, 20), (17, 29))):
            dd.polygon([(cx, ty + yy), (cx - w0, ty + yy + 12), (cx + w0, ty + yy + 12)], fill=(20, 90, 50), outline=(10, 50, 30))
            dd.line((cx - w0 + 2, ty + yy + 11, cx + w0 - 2, ty + yy + 11), fill=(235, 240, 250))
        dd.point((cx, ty), fill=(255, 220, 60))
        for k in range(5):
            bx, by = cx + int(rng.integers(-10, 10)), ty + int(rng.integers(12, 38))
            dd.point((bx, by), fill=[(240, 40, 40), (255, 220, 60), (80, 140, 255)][k % 3])
    dd.rectangle((0, 88, 95, 90), fill=(110, 70, 40))
    for fx in range(2, 96, 8):
        dd.rectangle((fx, 82, fx + 2, 92), fill=(140, 95, 55))
    return y
yards = [yard(1), yard(2)]
road = Image.new('RGB', (128, 64), (150, 160, 185))
dr = ImageDraw.Draw(road)
dr.rectangle((0, 0, 15, 63), fill=(205, 215, 235)); dr.rectangle((112, 0, 127, 63), fill=(205, 215, 235))
dr.line((16, 0, 16, 63), fill=(90, 95, 120)); dr.line((111, 0, 111, 63), fill=(90, 95, 120))
for yy in range(0, 64, 16):
    dr.line((0, yy, 15, yy), fill=(160, 170, 195)); dr.line((112, yy, 127, yy), fill=(160, 170, 195))
dr.rectangle((62, 8, 65, 28), fill=(240, 240, 250)); dr.rectangle((62, 40, 65, 60), fill=(240, 240, 250))
rng = np.random.default_rng(7)
for _ in range(60):
    x, yy = rng.integers(17, 111), rng.integers(0, 64)
    dr.point((int(x), int(yy)), fill=(185, 195, 215))
# palette from all street pieces
coll = Image.new('RGB', (96 * 6 + 128, 96))
for i, h in enumerate(houses + yards):
    coll.paste(h, (i * 96, 0))
coll.paste(road, (96 * 6, 0))
FIX3 = [(1, 1, 2), (15, 15, 15), (14, 2, 2), (15, 13, 4), (2, 10, 3), (11, 13, 15)]
P3 = make_palette(coll, 15, fixed=FIX3, seed=3) + [(15, 9, 2)]     # 15 = glow (cycled)
def addraw(name, im, store):
    idx = remap(im, P3, protect=[15])
    store.append((name, idx))
    return idx
blocks = []
for i, h in enumerate(houses[:3]):
    addraw('house%d_l' % i, h, blocks)
    addraw('house%d_r' % i, h.transpose(Image.FLIP_LEFT_RIGHT), blocks)
for i, y in enumerate(yards):
    addraw('yard%d' % i, y, blocks)
addraw('road', road, blocks)
blkdata = bytearray(); blklabels = []
for name, idx in blocks:
    blklabels.append((name, len(blkdata)))
    blkdata += planes_interleaved(idx, 4)
save('blocks.bin', blkdata)
# street preview
pv = np.zeros((96 * 2, 320), np.uint8)
B = dict(blocks)
pv[0:96, 0:96] = B['house0_l']; pv[0:96, 224:320] = B['house1_r']
pv[96:192, 0:96] = B['yard0']; pv[96:192, 224:320] = B['house2_r']
for yy in range(0, 192, 64):
    pv[yy:yy + 64, 96:224] = B['road'][:min(64, 192 - yy)]
preview(pv, P3, os.path.join(PRE, 'street.png'))
# street icons as bobs (Act 3 palette)
K3 = {'.': -1}
def k3(c): return {'k': 0, 'w': 1, 'r': 2, 'y': 3, 'g': 4, 'p': 5, 'o': 15}[c]
STOCK = ["......oo........", ".....oyyo.......", "......oo........", "....wwwwww......",
         "....wwwwww......", "....krrrrk......", "....krrrrk......", "....krrrrk......",
         "....krrrrrrk....", "....krrrrrrrk...", "....krrrrrrrk...", ".....kkrrrrk....",
         "........kkk.....", "................", "................", "................"]
DONE = ["....yy..yy......", ".....yyyy.......", ".kkkkkyykkkkk...", ".krrrryyrrrrk...",
        ".krrrryyrrrrk...", ".kyyyyyyyyyyk...", ".krrrryyrrrrk...", ".krrrryyrrrrk...",
        ".krrrryyrrrrk...", ".kkkkkkkkkkkk...", "................", "................",
        "................", "................", "................", "................"]
SNOWMAN = ["......kkk.......", ".....kkkkk......", "....kwwwwwk.....", "....kwkwkwk.....",
           "....kwwowwk.....", ".....kwwwk......", "...krrrrrrrk....", "..kwwwwkwwwwk...",
           ".kwwwwwwwwwwwk..", ".kwwwwwkwwwwwk..", ".kwwwwwwwwwwwk..", "..kwwwwkwwwwk...",
           "...kwwwwwwwk....", "....kkkkkkk.....", "................", "................"]
ICE = ["................", "...pppppppppp...", ".ppwppppppppwpp.", "pppppwpppppppppp",
       "pppppppppwpppppp", ".pppwppppppppwp.", "...pppppppppp...", "................",
       "................", "................", "................", "................",
       "................", "................", "................", "................"]
GLASS = ["w.......w.......", ".w..w..w..w.....", "..w.w.w..w......", "....www.........",
         "wwwwwkwwwww.....", "....www.........", "..w.w.w..w......", ".w..w..w..w.....",
         "w.......w.......", "................", "................", "................",
         "................", "................", "................", "................"]
for name, rows in (('ic_stocking', STOCK), ('ic_done', DONE), ('ic_snowman', SNOWMAN),
                   ('ic_ice', ICE), ('ic_glass', GLASS)):
    a = np.array([[(-1 if c == '.' else k3(c)) for c in r] for r in rows], int)
    m = a >= 0; a[~m] = 0
    addbob(name, a.astype(np.uint8), m)

# sky band (40 lines): stars + moon, own palette; Santa's sleigh as a bob
SKY_H = 40
sky = Image.new('RGB', (320, SKY_H), (8, 12, 40))
ds = ImageDraw.Draw(sky)
rng = np.random.default_rng(11)
for _ in range(50):
    x, y = rng.integers(0, 320), rng.integers(0, SKY_H)
    ds.point((int(x), int(y)), fill=(200, 210, 255) if rng.random() < 0.7 else (255, 240, 150))
moon = src(6).crop((1530, 20, 1720, 210)).resize((30, 30), Image.LANCZOS)
sky.paste(moon, (280, 4))
sleigh = im7.crop((108, 4, 306, 58))            # Santa, sleigh and three reindeer
sleigh = sleigh.resize((round(sleigh.width * 0.56), round(sleigh.height * 0.56)), Image.LANCZOS)
# mask: not the dark blue sky around it
sa = np.asarray(sleigh).astype(int)
smask = ~((sa[:, :, 2] > sa[:, :, 0] + 25) & (sa[:, :, 0] < 90) & (sa[:, :, 1] < 110))
FIXS = [(0, 1, 4), (15, 15, 15), (14, 2, 2), (15, 13, 4), (11, 6, 3), (2, 1, 1)]
coll = Image.new('RGB', (320 + sleigh.width, 40))
coll.paste(sky, (0, 0)); coll.paste(sleigh, (320, 0))
PS = make_palette(coll, 16, fixed=FIXS, seed=5)
sidx = remap(sky, PS)
save('skyband.bin', pal_words(PS) + planes_interleaved(sidx, 4))
sl = remap(sleigh, PS)
addbob('bob_sleigh_r', sl, smask)
addbob('bob_sleigh_l', sl[:, ::-1].copy(), smask[:, ::-1].copy())
gen.append('SLEIGH_W\tequ\t%d' % sleigh.width)
gen.append('SLEIGH_H\tequ\t%d' % sleigh.height)
pv = sidx.copy(); h, ww = sl.shape
pv[0:h, 40:40 + ww][smask] = sl[smask]
preview(pv, PS, os.path.join(PRE, 'skyband.png'))
# HUD band (32 lines), like the bar at the bottom of picture 7
HUD_H = 32
PH = [(1, 1, 2), (0, 0, 0), (15, 15, 15), (15, 14, 10), (15, 13, 3), (11, 14, 4), (14, 3, 3),
      (5, 3, 2), (8, 5, 3), (3, 2, 1), (4, 12, 4), (12, 8, 4), (6, 6, 6), (10, 10, 10), (3, 6, 13), (15, 9, 2)]
hud = Image.new('RGB', (320, HUD_H), tuple(int(v) for v in pal_rgb(PH)[9]))
dh = ImageDraw.Draw(hud)
dh.rectangle((0, 0, 319, 31), fill=tuple(int(v) for v in pal_rgb(PH)[8]))
dh.rectangle((2, 2, 317, 29), fill=tuple(int(v) for v in pal_rgb(PH)[7]))
dh.rectangle((4, 4, 315, 27), fill=tuple(int(v) for v in pal_rgb(PH)[9]))
hidx = remap(hud, PH)
save('hudband.bin', pal_words(PH) + planes_interleaved(hidx, 4))
gen.append('SKY_H\tequ\t%d' % SKY_H)
gen.append('HUD_H\tequ\t%d' % HUD_H)
save('act3pal.bin', pal_words(P3))
preview(remap(Image.new('RGB', (16, 16)), P3), P3, os.path.join(PRE, 'dummy.png'))

save('bobs.bin', bobdata)
save('font.bin', font_bytes())

# ---------------------------------------------------------------------------
# assets_gen.i
# ---------------------------------------------------------------------------
lines = ['; generated by tools/make_assets.py - do not edit', '',
         'PIC_H\tequ\t%d' % PIC_H, 'BAND_H\tequ\t%d' % BAND_H]
for name, off in sprlabels:
    lines.append('%s\tequ\tsprdata+%d' % (name, off))
for name, off in boblabels:
    lines.append('%s\tequ\tbobdata+%d' % (name, off))
for name, off in blklabels:
    lines.append('blk_%s\tequ\tblkdata+%d' % (name, off))
lines.append('PART_COUNT\tequ\t%d' % len(PART_ORDER))
lines.append('TOY_COUNT\tequ\t%d' % len(TOY_ORDER))
lines.append('')
lines.append('\tsection\tassets,data_c')
lines.append('font8:\t\tincbin\t"../build/font.bin"')
for n in range(1, 9):
    lines.append('pic%d:\t\tincbin\t"../build/pic%d.bin"' % (n, n))
for lab, f in (('titlepic', 'title'), ('titleband', 'titleband'), ('sprdata', 'sprites'),
               ('act1bg', 'act1bg'), ('bobdata', 'bobs'), ('act2desk', 'act2desk'),
               ('blkdata', 'blocks'), ('skyband', 'skyband'), ('hudband', 'hudband'),
               ('act3pal', 'act3pal')):
    lines.append('%s:\tincbin\t"../build/%s.bin"' % (lab, f))
lines.append('\teven')
lines.append('')
lines.append('\tsection\tassetdata,data')
lines += gen
lines.append('\teven')
open(os.path.join(ROOT, 'src', 'assets_gen.i'), 'w').write('\n'.join(lines) + '\n')

tot = 0
for f in os.listdir(OUT):
    if f.endswith('.bin') and f != 'loading.bin':
        tot += os.path.getsize(os.path.join(OUT, f))
print('graphics in the game: %d bytes (%.1f KB)' % (tot, tot / 1024))
