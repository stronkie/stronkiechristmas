#!/usr/bin/env python3
"""make_box3d.py - a 3D picture of the box (front + spine) from the print kit box PDF."""
import os, subprocess, numpy as np
from PIL import Image, ImageFilter, ImageDraw
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
pdf = os.path.join(ROOT, 'build', 'print', 'SantaStronkie_Box.pdf')
subprocess.run(['pdftoppm', '-r', '150', '-png', '-singlefile', pdf, '/tmp/box150'], check=True)
im = Image.open('/tmp/box150.png').convert('RGB')
mm = 150 / 25.4
W, H = im.size
bw, bh, sp, gl, tk = 150 * mm, 195 * mm, 30 * mm, 12 * mm, 15 * mm   # same net as make_print.py
x0 = (W - (gl + 2 * bw + 2 * sp)) / 2; xa = x0 + gl
y0 = (H - (bh + 2 * sp + 2 * tk)) / 2 + sp + tk      # body bottom (PDF y)
yi = H - (y0 + bh)                                   # image y of body top
front = im.crop((int(xa + bw + sp), int(yi), int(xa + 2 * bw + sp), int(yi + bh)))
spine = im.crop((int(xa + bw), int(yi), int(xa + bw + sp), int(yi + bh)))
def coeffs(src, dst):
    A = []; B = []
    for (x, y), (u, v) in zip(dst, src):
        A.append([x, y, 1, 0, 0, 0, -u * x, -u * y]); B.append(u)
        A.append([0, 0, 0, x, y, 1, -v * x, -v * y]); B.append(v)
    return np.linalg.solve(np.array(A, float), np.array(B, float)).tolist()
OW, OH = 1100, 1250
out = Image.new('RGBA', (OW, OH), (0, 0, 0, 0))
fw, fh = front.size; sw, sh = spine.size
# front: slightly turned, spine on the left going back
F = [(250, 80), (1000, 140), (1000, 1110), (250, 1170)]
S = [(110, 30), (250, 80), (250, 1170), (110, 1110)]
fr = front.transform((OW, OH), Image.PERSPECTIVE, coeffs([(0, 0), (fw, 0), (fw, fh), (0, fh)], F), Image.BICUBIC)
mask = Image.new('L', (OW, OH), 0); ImageDraw.Draw(mask).polygon(F, fill=255)
spm = spine.point(lambda v: int(v * 0.72))
sr = spm.transform((OW, OH), Image.PERSPECTIVE, coeffs([(0, 0), (sw, 0), (sw, sh), (0, sh)], S), Image.BICUBIC)
smask = Image.new('L', (OW, OH), 0); ImageDraw.Draw(smask).polygon(S, fill=255)
shadow = Image.new('RGBA', (OW, OH), (0, 0, 0, 0))
ImageDraw.Draw(shadow).polygon([(130, 1180), (1010, 1120), (1080, 1180), (200, 1230)], fill=(0, 0, 0, 140))
shadow = shadow.filter(ImageFilter.GaussianBlur(18))
out.alpha_composite(shadow)
out.paste(sr, (0, 0), smask); out.paste(fr, (0, 0), mask)
# a bit of shine on the front
shine = Image.new('L', (OW, OH), 0); d = ImageDraw.Draw(shine)
for i in range(60):
    d.line([(250 + i * 6, 80), (250 + i * 6 + 300, 1170)], fill=max(0, 22 - abs(i - 30)), width=6)
white = Image.new('RGBA', (OW, OH), (255, 255, 255, 0)); white.putalpha(Image.composite(shine, Image.new('L', (OW, OH), 0), mask))
out.alpha_composite(white)
out.save(os.path.join(ROOT, 'build', 'print', 'SantaStronkie_Box3D.png'))
bg = Image.new('RGBA', (OW, OH), (14, 20, 48, 255)); bg.alpha_composite(out)
bg.convert('RGB').save(os.path.join(ROOT, 'build', 'print', 'SantaStronkie_Box3D.jpg'), quality=90)
print('3D box done')
