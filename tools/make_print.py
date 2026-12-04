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
REQ = 'Amiga 500 - 68000 - Kickstart 1.3-3.1 - 1 MB chip RAM - joystick in port 2'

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

# ---------------- manual (A5 pages)
W, H = A5
c = canvas.Canvas(os.path.join(OUT, 'SantaStronkie_Manual.pdf'), pagesize=A5)
c.setFillColor(NAVY); c.rect(0, 0, W, H, fill=1, stroke=0)
img(c, pic8(), 0, H * 0.42, W, W * 2 / 3)
outlined(c, W / 2, H - 40, 'SANTA STRONKIE', 'Helvetica-Bold', 26, RED)
outlined(c, W / 2, H - 66, 'ELF RESCUE', 'Helvetica-Bold', 20, GREEN)
c.setFillColor(white); c.setFont('Helvetica-Bold', 14); c.drawCentredString(W / 2, 150, 'INSTRUCTION MANUAL')
c.setFont('Helvetica', 9); c.drawCentredString(W / 2, 132, 'Version %s' % VER); c.drawCentredString(W / 2, 40, CRED)
c.drawImage(LOGO, W / 2 - 79, 60, 158, 44, mask='auto'); c.showPage()
pages = [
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
 (['#PASSWORDS AND HIGH SCORES', 'After every level you get a password. Choose', 'PASSWORD on the title to start there. The high scores',
   'are kept until you switch off. Extra life every 10000.', '', '#REQUIREMENTS', REQ, '', '#CREDITS', 'Game, code and design: Mark Stronks, Stronkie Soft',
   'Music: classic Christmas carols (public domain)', 'Boot intro music: "intro numma" by Animal / SAC', '', 'Merry Christmas!'], SH('01_title.png')),
]
for lines, shot in pages:
    y = text_block(c, 24, H - 34, lines, 8.5, 11)
    iw = min(W - 68, (y - 40) / 0.8)
    img(c, shot, (W - iw) / 2, 26, iw, iw * 0.8)
    c.setFont('Helvetica', 7); c.setFillColor(HexColor('#777777')); c.drawCentredString(W / 2, 14, NAME + '  V' + VER)
    c.showPage()
c.save()

# ---------------- box (A3 landscape: front, spine, back)
W, H = landscape(A3)
c = canvas.Canvas(os.path.join(OUT, 'SantaStronkie_Box.pdf'), pagesize=(W, H))
bw, bh, sp = 190 * mm, 250 * mm, 30 * mm
x0 = (W - 2 * bw - sp) / 2; y0 = (H - bh) / 2
c.setFillColor(NAVY); c.rect(x0, y0, 2 * bw + sp, bh, fill=1, stroke=1)
# back (left)
img(c, SRC(1), x0 + 10 * mm, y0 + bh - 120 * mm, bw - 20 * mm, (bw - 20 * mm) * 0.6)
c.setFillColor(white)
text_block(c, x0 + 12 * mm, y0 + 110 * mm, ['Make the toys in Santa\'s workshop, check the Naughty or', 'Nice list twice and chase Santa Stronkie through the',
  'snowy town to deliver the lost presents!', '', '- 3 acts, 10 levels, story scenes', '- Christmas carols, falling snow, passwords',
  '- Floppy, hard disk and WHDLoad', '', REQ], 11, 15, color=white)
img(c, SH('03_act1_workshop.png'), x0 + 12 * mm, y0 + 12 * mm, 52 * mm, 42 * mm)
img(c, SH('04_act2_naughty_or_nice.png'), x0 + 69 * mm, y0 + 12 * mm, 52 * mm, 42 * mm)
img(c, SH('05_act3_gift_chase.png'), x0 + 126 * mm, y0 + 12 * mm, 52 * mm, 42 * mm)
# spine
c.saveState(); c.translate(x0 + bw + sp / 2 + 4 * mm, y0 + bh / 2); c.rotate(90)
c.setFillColor(GOLD); c.setFont('Helvetica-Bold', 18); c.drawCentredString(0, 0, NAME); c.restoreState()
# front (right)
fx = x0 + bw + sp
ph = bw / (1920 / 1190)
img(c, pic8(), fx, y0 + 38 * mm, bw, ph)
outlined(c, fx + bw / 2, y0 + bh - 27 * mm, 'SANTA STRONKIE', 'Helvetica-Bold', 40, RED)
outlined(c, fx + bw / 2, y0 + bh - 43 * mm, 'ELF RESCUE', 'Helvetica-Bold', 30, GREEN)
c.drawImage(LOGO, fx + bw / 2 - 40 * mm, y0 + 12 * mm, 80 * mm, 22 * mm, mask='auto')
c.setFillColor(white); c.setFont('Helvetica', 10); c.drawCentredString(fx + bw / 2, y0 + 5 * mm, 'AMIGA 500  -  ' + CRED)
c.save()

# ---------------- disk labels (A4, 6 labels)
W, H = A4
c = canvas.Canvas(os.path.join(OUT, 'SantaStronkie_DiskLabels.pdf'), pagesize=A4)
lw, lh = 70 * mm, 60 * mm
for i in range(6):
    x = 25 * mm + (i % 2) * (lw + 10 * mm); y = H - 30 * mm - (i // 2 + 1) * (lh + 15 * mm)
    c.setFillColor(NAVY); c.rect(x, y, lw, lh, fill=1, stroke=1)
    img(c, pic8(), x + 2 * mm, y + 16 * mm, lw - 4 * mm, lh - 30 * mm)
    c.setFillColor(RED); c.setFont('Helvetica-Bold', 13); c.drawCentredString(x + lw / 2, y + lh - 9 * mm, 'SANTA STRONKIE')
    c.setFillColor(white); c.setFont('Helvetica-Bold', 9)
    c.drawCentredString(x + lw / 2, y + 9 * mm, 'ELF RESCUE  V%s%s' % (VER, '  DEMO' if i >= 4 else ''))
    c.setFont('Helvetica', 6); c.drawCentredString(x + lw / 2, y + 4 * mm, CRED)
c.save()
print('print kit done')
