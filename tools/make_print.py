#!/usr/bin/env python3
"""make_print.py <version> - print kit: A5 manual, A3 fold-up box, A4 disk labels (PDF)."""
import os, sys
from reportlab.lib.pagesizes import A5, A4, A3, landscape
from reportlab.pdfgen import canvas
from reportlab.lib.units import mm
from reportlab.lib.colors import HexColor, white
from reportlab.lib.utils import ImageReader
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
VER = sys.argv[1] if len(sys.argv) > 1 else '0.9'
OUT = os.path.join(ROOT, 'build', 'print'); os.makedirs(OUT, exist_ok=True)
SH = lambda n: os.path.join(ROOT, 'screenshots', n)
SRC = lambda n: [os.path.join(ROOT, 'art', 'source', f) for f in sorted(os.listdir(os.path.join(ROOT, 'art', 'source'))) if f.startswith('%02d' % n)][0]
TK = os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit')
LOGO = os.path.join(TK, 'art', 'stronkiesoft_logo.png')
RED, GREEN, NAVY, GOLD = HexColor('#c8102e'), HexColor('#1f7a2e'), HexColor('#121735'), HexColor('#f2c230')
NAME = 'SANTA STRONKIE - ELF RESCUE'
CRED = 'Created By Mark Stronks, Stronkie Soft (c) 2026'
REQ = 'Amiga 500 - 68000 - 1 MB chip RAM - Kickstart 3.1 - joystick in port 2'
REQ_LINES = ['#MINIMUM SYSTEM REQUIREMENTS', 'Floppy disk version:', '- Amiga 500 or any later Amiga, 68000 CPU (7 MHz)',
  '- 1 MB chip RAM (512K + trapdoor, 8372A Agnus)', '- Kickstart 3.1 (tested); 1.3 / 2.0 not tested yet',
  '- 1 floppy drive, joystick in port 2 (or keyboard)', '- PAL display', '',
  'Hard disk / CF card version:', '- Hard drive or CF card with Workbench 3.1', '- WHDLoad installed (for the WHDLoad version)',
  '- 1 MB chip RAM, joystick in port 2']

def pic8():
    from PIL import Image
    p = '/tmp/pic8_noheader.png'
    if not os.path.exists(p):
        im = Image.open(SRC(8)).convert('RGB'); im = im.crop((0, 90, im.width, im.height)); im.save(p)
    return p

def outlined(c, x, y, txt, font, size, fill, centre=True):
    w = c.stringWidth(txt, font, size); x0 = x - w / 2 if centre else x
    o = size * 0.06
    c.setFont(font, size); c.setFillColor(white)
    for dx in (-o, 0, o):
        for dy in (-o, 0, o):
            if dx or dy: c.drawString(x0 + dx, y + dy, txt)
    c.setFillColor(fill); c.drawString(x0, y, txt)

def img(c, path, x, y, w, h):
    from PIL import Image
    import io
    im = Image.open(path).convert('RGB')
    mx = 1400
    if im.width > mx:
        im = im.resize((mx, int(im.height * mx / im.width)), Image.LANCZOS)
    buf = io.BytesIO(); im.save(buf, 'JPEG', quality=88); buf.seek(0)
    c.drawImage(ImageReader(buf), x, y, w, h)

def text_block(c, x, y, lines, size=9, lead=12, font='Helvetica', color=None):
    c.setFont(font, size)
    if color: c.setFillColor(color)
    for l in lines:
        if l.startswith('#'):
            c.setFont('Helvetica-Bold', size + 2); c.setFillColor(RED); c.drawString(x, y, l[1:]); y -= lead + 2
            c.setFont(font, size); c.setFillColor(color or HexColor('#111111'))
        else:
            c.drawString(x, y, l); y -= lead
    return y

# ---------------- wrapping paper and a gift tag (V0.96)
import math
def wrapping(c, x, y, w, h, base=RED, motif=GOLD, size=14, star=True):
    """Christmas wrapping paper in the rectangle: little stars / snowflakes"""
    c.saveState()
    pth = c.beginPath(); pth.rect(x, y, w, h); c.clipPath(pth, stroke=0, fill=0)
    c.setFillColor(base); c.rect(x, y, w, h, fill=1, stroke=0)
    k = 0
    yy = y - size
    while yy < y + h + size:
        xx = x - size + (size / 2 if k % 2 else 0)
        while xx < x + w + size:
            if star and (int(xx / size) + k) % 2 == 0:
                c.setFillColor(motif)
                pts = []
                for i in range(10):
                    r = size * (0.30 if i % 2 == 0 else 0.13)
                    a = math.pi / 2 + i * math.pi / 5
                    pts.append((xx + r * math.cos(a), yy + r * math.sin(a)))
                p2 = c.beginPath(); p2.moveTo(*pts[0])
                for q in pts[1:]: p2.lineTo(*q)
                p2.close(); c.drawPath(p2, fill=1, stroke=0)
            else:
                c.setStrokeColor(white); c.setLineWidth(0.6)
                for i in range(3):
                    a = i * math.pi / 3
                    r = size * 0.18
                    c.line(xx - r * math.cos(a), yy - r * math.sin(a), xx + r * math.cos(a), yy + r * math.sin(a))
            xx += size
        yy += size * 0.9; k += 1
    c.restoreState()

def gift_tag(c, x, y, w=46 * mm, h=24 * mm, angle=-12, to='YOU', frm='SANTA STRONKIE'):
    """a little brown paper gift tag with a string"""
    c.saveState(); c.translate(x, y); c.rotate(angle)
    p = c.beginPath()
    p.moveTo(0, h * 0.3); p.lineTo(h * 0.3, 0); p.lineTo(w, 0); p.lineTo(w, h); p.lineTo(h * 0.3, h); p.lineTo(0, h * 0.7); p.close()
    c.setFillColor(HexColor('#e9d3a6')); c.setStrokeColor(HexColor('#7a5a2a')); c.setLineWidth(1)
    c.drawPath(p, fill=1, stroke=1)
    c.setFillColor(white); c.circle(h * 0.28, h / 2, h * 0.08, fill=1, stroke=1)
    c.setStrokeColor(RED); c.setLineWidth(1.4)
    c.line(h * 0.28, h / 2, -h * 0.7, h * 0.9)
    room = w - h * 0.55 - 3
    def fit(t, sz):
        while c.stringWidth(t, 'Helvetica-Bold', sz) > room and sz > 4: sz -= 0.25
        return sz
    c.setFillColor(HexColor('#5a3a12'))
    c.setFont('Helvetica-Bold', fit('TO: ' + to, h * 0.24)); c.drawString(h * 0.55, h * 0.58, 'TO: ' + to)
    c.setFont('Helvetica-Bold', fit('FROM: ' + frm, h * 0.2)); c.drawString(h * 0.55, h * 0.24, 'FROM: ' + frm)
    c.restoreState()

def ribbon(c, x, y, w, h, vertical=True, width=7 * mm):
    c.setFillColor(GOLD)
    if vertical:
        c.rect(x + w / 2 - width / 2, y, width, h, fill=1, stroke=0)
        c.setFillColor(HexColor('#c99a12')); c.rect(x + w / 2 - width / 2, y, 1.2, h, fill=1, stroke=0)
    else:
        c.rect(x, y + h / 2 - width / 2, w, width, fill=1, stroke=0)
        c.setFillColor(HexColor('#c99a12')); c.rect(x, y + h / 2 - width / 2, w, 1.2, fill=1, stroke=0)

def bow(c, cx, cy, s=10 * mm):
    c.setFillColor(GOLD); c.setStrokeColor(HexColor('#a77c0a')); c.setLineWidth(0.8)
    c.ellipse(cx - s, cy - s * 0.35, cx, cy + s * 0.35, fill=1, stroke=1)
    c.ellipse(cx, cy - s * 0.35, cx + s, cy + s * 0.35, fill=1, stroke=1)
    c.circle(cx, cy, s * 0.22, fill=1, stroke=1)

# ---------------- manual (A5 pages)
W, H = A5
c = canvas.Canvas(os.path.join(OUT, 'SantaStronkie_Manual.pdf'), pagesize=A5)
wrapping(c, 0, 0, W, H, size=16)                      # the cover is wrapped like a present
c.setFillColor(NAVY); c.roundRect(10 * mm, 10 * mm, W - 20 * mm, H - 20 * mm, 8, fill=1, stroke=0)
img(c, pic8(), 10 * mm, H * 0.42, W - 20 * mm, (W - 20 * mm) * 2 / 3)
outlined(c, W / 2, H - 40, 'SANTA STRONKIE', 'Helvetica-Bold', 26, RED)
outlined(c, W / 2, H - 66, 'ELF RESCUE', 'Helvetica-Bold', 20, GREEN)
c.setFillColor(white); c.setFont('Helvetica-Bold', 14); c.drawCentredString(W / 2, 150, 'INSTRUCTION MANUAL')
c.setFont('Helvetica', 9); c.drawCentredString(W / 2, 132, 'Version %s' % VER); c.drawCentredString(W / 2, 40, CRED)
c.drawImage(LOGO, W / 2 - 79, 60, 158, 44, mask='auto')
gift_tag(c, W - 62 * mm, H * 0.40, 44 * mm, 22 * mm, angle=-10)
c.showPage()
pages = [
 (REQ_LINES + ['', '#WHAT IS IN THE BOX', '- 1 game disk (Santa Stronkie - Elf Rescue V%s)' % VER, '- this manual'], SH('06_password.png')),
 (['#THE STORY', 'Christmas Eve at the North Pole. In Christmas Town', 'the snow is falling and the wind is blowing.',
   'A magical sparkling Star comes down from the sky to', 'a little sleeping elf. It wakes him up and guides',
   'him to the Workshop: the toys are not made yet!', 'After making the toys he must check the Naughty or',
   'Nice list. Then Santa Stronkie flies away to deliver', 'the gifts - but the presents fall out of the sleigh!',
   'The little elf chases Santa, throws the presents into', 'the houses and catches the falling ones, until he', 'hops on the sleigh and they fly home together.', '',
   '#LOADING', 'Insert the disk and switch on (or reset). After the', 'Stronkie Soft intro and the loading picture the title', 'appears. Hard disk: run Install from the disk.',
   'WHDLoad: unpack the WHDLoad archive and double-click', 'the icon.', '', '#CONTROLS', 'Joystick in port 2, or the cursor keys + SPACE.',
   'P = pause   F1 = help   M = music on/off', 'ESC = back to the title (on the title: quit)'], SH('02_story.png')),
 (['#ACT 1 - THE TOY WORKSHOP', 'The order at the top tells you which toys to make.', 'Every toy needs one WOOD part, one PAINT and one',
   'PART. The bench shows what the toy needs.', 'Left/Right: walk. Fire under a belt: grab a part.', 'Fire at the bench: put it on. Fire elsewhere: throw',
   'it away. Up: jump. Wrong parts and coal cost a life', '(or 5 seconds in the timed levels 4 and 5).', 'Level 5: a belt breaks - stand under it and hit fire!',
   '5 levels, toys 3 / 5 / 7 / 9 / 12.'], SH('03_act1_workshop.png')),
 (['#ACT 2 - NAUGHTY OR NICE', 'The files of the children come in one by one.', 'LEFT = stamp NAUGHTY    RIGHT = stamp NICE',
   'UP = Big Book (rules / record)  DOWN = next file', 'The rule: 2+ good deeds = NICE, 2+ bad deeds =', 'NAUGHTY, otherwise the letter decides.',
   'A forged letter is always NAUGHTY. Children lie, and', 'there are twins: check the Big Book record!', '2 days, 10 children, 20 / 12 seconds each.',
   '7 right to pass - 3 mistakes and the day starts again.'], SH('04_act2_naughty_or_nice.png')),
 (['#ACT 3 - THE GIFT CHASE', 'The street scrolls down. Santa Stronkie flies ahead', 'at the top and drops presents: catch them!',
   'Left/Right: steer   Up: faster   Down: slower', 'Fire: throw a present to the side you steer.', 'Houses with a stocking want a present: hit the door',
   'or the chimney - NOT the windows. Houses without a', 'stocking want none. Street 2: wind gusts.', 'Street 3: ice and snowmen. Deliver enough presents',
   'to catch up with Santa!'], SH('05_act3_gift_chase.png')),
 (['#CHRISTMAS EXTRAS', 'The Advent calendar: after every level two doors', 'open with a little picture - all 24 at the end.',
   'The Christmas Eve clock starts at 6 PM and runs while', 'you play. Every minute left before midnight at the end',
   'is worth bonus points. In the gift chase: grab the milk', 'and cookies on the pavement (every 3rd plate = an extra',
   'life) and Rudolph\'s red nose: it lights up the street', 'and no window breaks for a while. Chimneys smoke, the',
   'windows light up when a house gets its present, and', 'Santa laughs. A secret waits on Christmas Day...'], SH('07_calendar.png')),
 (['#PASSWORDS AND HIGH SCORES', 'After every level you get a password. Choose', 'PASSWORD on the title to start there. The high scores',
   'are kept until you switch off. Extra life every 10000.', '', '#CREDITS', 'Game, code and design: Mark Stronks, Stronkie Soft',
   'Music: classic Christmas carols (public domain)', 'Boot intro music: "intro numma" by Animal / SAC', '', 'Merry Christmas!'], SH('08_christmas_morning.png')),
]
for lines, shot in pages:
    y = text_block(c, 24, H - 34, lines, 8.5, 11)
    iw = min(W - 68, (y - 40) / 0.8)
    img(c, shot, (W - iw) / 2, 26, iw, iw * 0.8)
    c.setFont('Helvetica', 7); c.setFillColor(HexColor('#777777')); c.drawCentredString(W / 2, 14, NAME + '  V' + VER)
    c.showPage()
c.save()

# ---------------- fold-up box (A3 landscape net, reverse tuck end)
# Finished box 150 x 195 x 30 mm. Print at 100% (actual size) on A3 card.
W, H = landscape(A3)
c = canvas.Canvas(os.path.join(OUT, 'SantaStronkie_Box.pdf'), pagesize=(W, H))
BW, BH, BD, GL, TK_ = 150 * mm, 195 * mm, 30 * mm, 12 * mm, 15 * mm
FL = 25 * mm                                   # dust flap height
x0 = (W - (GL + 2 * BW + 2 * BD)) / 2
xa = x0 + GL; xb = xa + BW; xc = xb + BD; xd = xc + BW; xe = xd + BD
yb = (H - (BH + 2 * BD + 2 * TK_)) / 2 + TK_ + BD; yt = yb + BH

def panel(x, y, w, h, col=NAVY):
    c.setFillColor(col); c.rect(x, y, w, h, fill=1, stroke=0)

def poly(pts, col=NAVY):
    c.setFillColor(col); pth = c.beginPath(); pth.moveTo(*pts[0])
    for q in pts[1:]: pth.lineTo(*q)
    pth.close(); c.drawPath(pth, fill=1, stroke=0)

# --- fills
panel(xa, yb, BW, BH); panel(xc, yb, BW, BH)
wrapping(c, xb, yb, BD, BH, RED, GOLD, 10); wrapping(c, xd, yb, BD, BH, RED, GOLD, 10)      # sides: wrapping paper
wrapping(c, xc, yt, BW, BD, GREEN, GOLD, 10); wrapping(c, xa, yb - BD, BW, BD, GREEN, GOLD, 10)   # lids
tuck_t = [(xc + 3 * mm, yt + BD + TK_), (xd - 3 * mm, yt + BD + TK_), (xd, yt + BD), (xc, yt + BD)]
tuck_b = [(xa, yb - BD), (xb, yb - BD), (xb - 3 * mm, yb - BD - TK_), (xa + 3 * mm, yb - BD - TK_)]
poly(tuck_t, GREEN); poly(tuck_b, GREEN)
flaps = []
for sx in (xb, xd):
    flaps.append([(sx, yt), (sx + BD, yt), (sx + BD - 4 * mm, yt + FL), (sx + 2 * mm, yt + FL)])
    flaps.append([(sx, yb), (sx + 2 * mm, yb - FL), (sx + BD - 4 * mm, yb - FL), (sx + BD, yb)])
for f in flaps: poly(f, RED)
ribbon(c, xb, yb, BD, BH, True, 6 * mm); ribbon(c, xd, yb, BD, BH, True, 6 * mm)            # the ribbon goes round
ribbon(c, xc, yt, BW, BD, False, 6 * mm); ribbon(c, xa, yb - BD, BW, BD, False, 6 * mm)
glue = [(xa, yb), (xa, yt), (x0, yt - 8 * mm), (x0, yb + 8 * mm)]
poly(glue, HexColor('#dddddd'))
c.setFillColor(HexColor('#777777')); c.setFont('Helvetica', 6)
c.saveState(); c.translate(x0 + GL / 2 + 2, yb + BH / 2); c.rotate(90); c.drawCentredString(0, 0, 'GLUE'); c.restoreState()

# --- front
img(c, pic8(), xc, yb + 38 * mm, BW, BW / (1920 / 1190))
outlined(c, xc + BW / 2, yt - 24 * mm, 'SANTA STRONKIE', 'Helvetica-Bold', 30, RED)
outlined(c, xc + BW / 2, yt - 37 * mm, 'ELF RESCUE', 'Helvetica-Bold', 22, GREEN)
c.drawImage(LOGO, xc + BW / 2 - 32 * mm, yb + 13 * mm, 64 * mm, 18 * mm, mask='auto')
gift_tag(c, xc + BW - 52 * mm, yb + 40 * mm, 46 * mm, 20 * mm, angle=10)
c.setFillColor(white); c.setFont('Helvetica', 8); c.drawCentredString(xc + BW / 2, yb + 6 * mm, 'AMIGA 500  -  ' + CRED)

# --- back
img(c, SRC(1), xa + 8 * mm, yt - 68 * mm, BW - 16 * mm, 60 * mm)
yy = text_block(c, xa + 9 * mm, yt - 76 * mm, ["Make the toys in Santa's workshop, check the Naughty", 'or Nice list twice and chase Santa Stronkie through',
  'the snowy town to deliver the lost presents!', '- 3 acts, 10 levels, story scenes, step-by-step help', '- Christmas carols, falling snow, passwords',
  '- Floppy, hard disk and WHDLoad'], 8, 10, color=white)
c.setFillColor(HexColor('#0b0f26')); c.roundRect(xa + 6 * mm, yb + 36 * mm, BW - 12 * mm, yy - yb - 36 * mm + 2, 6, fill=1, stroke=0)
c.setStrokeColor(GOLD); c.setLineWidth(1); c.roundRect(xa + 6 * mm, yb + 36 * mm, BW - 12 * mm, yy - yb - 36 * mm + 2, 6, fill=0, stroke=1)
ry = yy - 10
c.setFillColor(GOLD); c.setFont('Helvetica-Bold', 10); c.drawString(xa + 10 * mm, ry, 'MINIMUM SYSTEM REQUIREMENTS'); ry -= 14
c.setFont('Helvetica', 7)
for l in REQ_LINES[1:]:
    if l.endswith(':'): c.setFillColor(GOLD); c.setFont('Helvetica-Bold', 8.5)
    else: c.setFillColor(white); c.setFont('Helvetica', 8.5)
    if l: c.drawString(xa + 10 * mm, ry, l)
    ry -= 11 if l else 6
for k, n in enumerate(('03_act1_workshop.png', '04_act2_naughty_or_nice.png', '05_act3_gift_chase.png')):
    img(c, SH(n), xa + 6 * mm + k * 47 * mm, yb + 5 * mm, 44 * mm, 28 * mm)

# --- sides (spines), top and bottom
for sx in (xb, xd):
    c.setFillColor(NAVY); c.rect(sx + 3 * mm, yb + 30 * mm, BD - 6 * mm, BH - 60 * mm, fill=1, stroke=0)
    c.saveState(); c.translate(sx + BD / 2 + 4, yb + BH / 2); c.rotate(90)
    c.setFillColor(white); c.setFont('Helvetica-Bold', 16); c.drawCentredString(0, 0, NAME)
    c.setFont('Helvetica', 7); c.drawCentredString(0, -10, 'STRONKIE SOFT  -  AMIGA 500'); c.restoreState()
bow(c, xc + BW / 2, yt + BD / 2, 9 * mm)
c.setFillColor(white); c.setFont('Helvetica-Bold', 10); c.drawString(xc + 6 * mm, yt + BD / 2 - 3, 'SANTA STRONKIE')
c.drawRightString(xd - 6 * mm, yt + BD / 2 - 3, 'ELF RESCUE')
c.setFillColor(NAVY); c.roundRect(xa + BW / 2 - 40 * mm, yb - BD / 2 - 3.2 * mm, 80 * mm, 6.4 * mm, 3, fill=1, stroke=0)
c.setFillColor(white); c.setFont('Helvetica-Bold', 10); c.drawCentredString(xa + BW / 2, yb - BD / 2 - 3, 'STRONKIE SOFT  -  AMIGA 500  -  V' + VER)

# --- cut lines (solid) and fold lines (dashed)
c.setStrokeColor(HexColor('#000000')); c.setLineWidth(0.6); c.setDash()
outline = [(x0, yb + 8 * mm), (xa, yb), tuck_b[0], tuck_b[3], tuck_b[2], tuck_b[1], (xb, yb),
           flaps[1][1], flaps[1][2], (xc, yb), (xd, yb), flaps[3][1], flaps[3][2], (xe, yb), (xe, yt),
           flaps[2][2], flaps[2][3], (xd, yt), tuck_t[2], tuck_t[1], tuck_t[0], tuck_t[3], (xc, yt),
           flaps[0][2], flaps[0][3], (xb, yt), (xa, yt), (x0, yt - 8 * mm)]
pth = c.beginPath(); pth.moveTo(*outline[0])
for q in outline[1:]: pth.lineTo(*q)
pth.close(); c.drawPath(pth, fill=0, stroke=1)
c.setDash(4, 3); c.setStrokeColor(HexColor('#444444')); c.setLineWidth(0.5)
for (p1, p2) in [((xa, yb), (xa, yt)), ((xb, yb), (xb, yt)), ((xc, yb), (xc, yt)), ((xd, yb), (xd, yt)),
                 ((xc, yt), (xd, yt)), ((xc, yt + BD), (xd, yt + BD)), ((xa, yb), (xb, yb)), ((xa, yb - BD), (xb, yb - BD)),
                 ((xb, yt), (xc, yt)), ((xd, yt), (xe, yt)), ((xb, yb), (xc, yb)), ((xd, yb), (xe, yb))]:
    c.line(p1[0], p1[1], p2[0], p2[1])
c.setDash()
# instructions in the free corner above the back panel
c.setFillColor(HexColor('#222222')); c.setFont('Helvetica-Bold', 9)
iy = yt + 40 * mm
c.drawString(xa, iy, 'SANTA STRONKIE - FOLD-UP BOX (150 x 195 x 30 mm)'); c.setFont('Helvetica', 7.5)
for l in ['Print at 100% / actual size on A3 card (no "fit to page").', 'Cut along the solid lines, fold along the dashed lines.',
          'Glue the grey tab inside the right side panel.', 'Tuck in the dust flaps, then close the top and bottom lids.']:
    iy -= 10; c.drawString(xa, iy, l)
c.save()

# ---------------- disk labels (A4: one game label, one demo label, with cut lines)
W, H = A4
c = canvas.Canvas(os.path.join(OUT, 'SantaStronkie_DiskLabels.pdf'), pagesize=A4)
lw, lh = 70 * mm, 54 * mm                       # fits a 3.5" floppy label area
c.setFillColor(HexColor('#222222')); c.setFont('Helvetica-Bold', 11); c.drawString(25 * mm, H - 22 * mm, 'SANTA STRONKIE - DISK LABELS')
c.setFont('Helvetica', 8); c.drawString(25 * mm, H - 28 * mm, 'Print at 100% / actual size. Cut along the lines (70 x 54 mm) and stick the label on the disk.')
for i, (title, sub) in enumerate((('GAME DISK', 'V%s' % VER), ('FREE DEMO', 'V%s DEMO' % VER))):
    x = 25 * mm + i * (lw + 15 * mm); y = H - 45 * mm - lh
    c.setFillColor(NAVY); c.rect(x, y, lw, lh, fill=1, stroke=0)
    img(c, pic8(), x + 2 * mm, y + 14 * mm, lw - 4 * mm, lh - 26 * mm)
    c.setFillColor(RED); c.setFont('Helvetica-Bold', 12); c.drawCentredString(x + lw / 2, y + lh - 8 * mm, 'SANTA STRONKIE')
    c.setFillColor(GOLD); c.setFont('Helvetica-Bold', 8.5); c.drawCentredString(x + lw / 2, y + 8 * mm, 'ELF RESCUE  -  %s  -  %s' % (title, sub))
    c.setFillColor(white); c.setFont('Helvetica', 5.5); c.drawCentredString(x + lw / 2, y + 3.5 * mm, CRED)
    c.setStrokeColor(HexColor('#000000')); c.setLineWidth(0.4); c.setDash(3, 2); c.rect(x, y, lw, lh, fill=0, stroke=1); c.setDash()
c.save()
print('print kit done')
