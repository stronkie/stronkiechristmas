# helpers: quantize to Amiga 12-bit palettes, write interleaved bitplanes
import numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2

def to12(c):
    return tuple(int(round(v / 17.0)) for v in c[:3])

def pal_rgb(p12):
    return np.array([[r * 17, g * 17, b * 17] for r, g, b in p12], float)

def make_palette(img, n, fixed=(), seed=1, sample=60000):
    """img: RGB PIL image. returns list of n 12-bit (r,g,b) tuples; fixed ones first."""
    a = np.asarray(img.convert('RGB')).reshape(-1, 3).astype(float)
    rng = np.random.default_rng(seed)
    if len(a) > sample:
        a = a[rng.choice(len(a), sample, replace=False)]
    k = n - len(fixed)
    np.random.seed(seed)
    cent, lab = kmeans2(a, k, minit='++', iter=30, seed=seed)
    pal = list(fixed) + [to12(c) for c in cent]
    # remove duplicates by nudging
    seen = set(); out = []
    import itertools
    for p in pal:
        if p in seen:
            for dr, dg, db in itertools.product((0, 1, -1, 2, -2), repeat=3):
                q = (min(15, max(0, p[0] + dr)), min(15, max(0, p[1] + dg)), min(15, max(0, p[2] + db)))
                if q not in seen:
                    p = q; break
        seen.add(p); out.append(p)
    return out

def remap(img, pal12, dither=False, protect=None):
    """returns index array (H,W). protect: list of palette indices not used."""
    a = np.asarray(img.convert('RGB')).astype(float)
    P = pal_rgb(pal12)
    allowed = np.ones(len(P), bool)
    if protect:
        allowed[list(protect)] = False
    Pm = P.copy(); Pm[~allowed] = 1e9
    H, W, _ = a.shape
    if not dither:
        d = ((a[:, :, None, :] - Pm[None, None]) ** 2 * (0.30, 0.59, 0.11)).sum(-1)
        return d.argmin(-1).astype(np.uint8)
    out = np.zeros((H, W), np.uint8)
    a = a.copy()
    for y in range(H):
        for x in range(W):
            c = a[y, x]
            d = ((Pm - c) ** 2 * (0.30, 0.59, 0.11)).sum(1)
            i = d.argmin(); out[y, x] = i
            e = (c - P[i]) * 0.75
            if x + 1 < W: a[y, x + 1] += e * 7 / 16
            if y + 1 < H:
                if x > 0: a[y + 1, x - 1] += e * 3 / 16
                a[y + 1, x] += e * 5 / 16
                if x + 1 < W: a[y + 1, x + 1] += e * 1 / 16
    return out

def planes_interleaved(idx, nplanes):
    """idx: (H,W) with W multiple of 16 -> bytes, each line = nplanes rows of W/8 bytes"""
    H, W = idx.shape
    out = bytearray()
    for y in range(H):
        row = idx[y]
        for p in range(nplanes):
            bits = ((row >> p) & 1).astype(np.uint8)
            out += np.packbits(bits).tobytes()
    return bytes(out)

def pal_words(pal12):
    b = bytearray()
    for r, g, bl in pal12:
        v = (r << 8) | (g << 4) | bl
        b += bytes([v >> 8, v & 255])
    return bytes(b)

def preview(idx, pal12, path, scale=2):
    P = pal_rgb(pal12).astype(np.uint8)
    im = Image.fromarray(P[idx])
    im.resize((im.width * scale, im.height * scale), Image.NEAREST).save(path)

def bob_bytes(idx, mask, nplanes=4):
    """idx (H,W) palette indexes, mask (H,W) bool -> dc.w W(words incl. extra), H, data, mask"""
    H, W = idx.shape
    Wp = ((W + 15) // 16) * 16 + 16
    a = np.zeros((H, Wp), np.uint8); a[:, :W] = idx
    m = np.zeros((H, Wp), np.uint8); m[:, :W] = mask
    a[m == 0] = 0
    words = Wp // 16
    out = bytearray([0, words, H >> 8, H & 255])
    out += planes_interleaved(a, nplanes)
    mm = bytearray()
    for y in range(H):
        bits = np.packbits(m[y]).tobytes()
        for p in range(nplanes):
            mm += bits
    return bytes(out + mm)
