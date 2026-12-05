#!/usr/bin/env python3
"""make_music.py - writes build/xmas.mod (ProTracker, music on channels 1+2
only, so channels 3+4 stay free for effects and wind) and build/sfx.bin with
src/music_gen.i.

Songs (all well-known public domain carols):
  0 Jingle Bells (title)            3 Deck the Halls (Act 2)
  1 Silent Night (story scenes)     4 God Rest Ye Merry Gentlemen (Act 3)
  2 We Wish You a Merry Christmas   5 Joy to the World (win / high scores)
    (Act 1)                         6 game over jingle
"""
import os, math, struct
import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'build')
PAL_CLOCK = 3546895
PERIODS = [856, 808, 762, 720, 678, 640, 604, 570, 538, 508, 480, 453,
           428, 404, 381, 360, 339, 320, 302, 285, 269, 254, 240, 226,
           214, 202, 190, 180, 170, 160, 151, 143, 135, 127, 120, 113]
RATE = PAL_CLOCK / 428          # sample rate at which C-2 plays "as recorded"
F0 = RATE / 32                  # C-2 frequency for 32-sample loops

def s8(a):
    a = np.clip(np.round(a * 127), -128, 127).astype(np.int8)
    if len(a) % 2: a = np.append(a, np.int8(0))
    return a.tobytes()

# ---------------------------------------------------------------- samples
def bell():
    n = int(RATE * 0.75); t = np.arange(n) / RATE
    f = F0 * 2
    w = (np.sin(2 * np.pi * f * t) * np.exp(-t * 4.0)
         + 0.45 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 7)
         + 0.25 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 11)
         + 0.15 * np.sin(2 * np.pi * f * 5.2 * t) * np.exp(-t * 18))
    w *= np.minimum(1, t * 400)
    return s8(w / np.abs(w).max() * 0.95)

def loop_wave(kind):
    x = np.arange(32) / 32
    if kind == 'lead':
        w = np.where(x < 0.3, 0.8, -0.8) + 0.2 * np.sin(2 * np.pi * x)
    elif kind == 'bass':
        w = 2 * np.abs(2 * x - 1) - 1
    elif kind == 'pad':
        w = 0.6 * np.sin(2 * np.pi * x) + 0.3 * np.sin(4 * np.pi * x) + 0.15 * np.sin(6 * np.pi * x)
    return s8(w / np.abs(w).max() * 0.9)

def jingle():
    rng = np.random.default_rng(3)
    n = int(RATE * 0.18); t = np.arange(n) / RATE
    noise = rng.uniform(-1, 1, n)
    hp = np.diff(np.concatenate([[0], noise]))
    ring = sum(np.sin(2 * np.pi * f * t) for f in (2900, 3400, 4100)) / 3
    w = (0.6 * hp + 0.6 * ring) * np.exp(-t * 28)
    w[: int(RATE * 0.02)] *= 1.0
    return s8(w / np.abs(w).max() * 0.9)

SAMPLES = [  # name, data, volume, loop
    ('bell', bell(), 64, False),
    ('lead', loop_wave('lead'), 34, True),
    ('bass', loop_wave('bass'), 52, True),
    ('pad', loop_wave('pad'), 30, True),
    ('jingle', jingle(), 48, False),
]
BELL, LEAD, BASS, PAD, JING = 1, 2, 3, 4, 5

# ---------------------------------------------------------------- notes
NOTE = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}
def n(s):
    """'E5' -> index into PERIODS (C4 = PT C-2 = 12, C3 = 0)"""
    name, octv = s[:-1], int(s[-1])
    return NOTE[name] + (octv - 3) * 12

class Song:
    def __init__(self, speed, mel_inst, bar_rows, jingle=False, rows_per_e=1):
        # one row per eighth note at double speed: the same tempo in half the patterns
        self.speed = speed * 2; self.inst = mel_inst; self.bar = bar_rows // 2
        self.jing = jingle; self.rpe = rows_per_e
        self.ch0 = []; self.ch1 = []
    def melody(self, notes):
        for item in notes.split():
            name, d = item.split(':')
            rows = int(d) * self.rpe
            if name == 'R':
                self.ch0 += [None] * rows
            else:
                self.ch0 += [(n(name), self.inst, 0, 0)] + [None] * (rows - 1)
    def chords(self, roots):
        """per bar: bass on the beats, chord stabs (arpeggio) and sleigh bells on the
        off-beats - a busy, festive second channel"""
        for r in roots.split():
            minor = r.endswith('m'); root = r.rstrip('m')
            b = NOTE[root]
            arp = 0x37 if minor else 0x47
            bar = [None] * self.bar
            if self.bar == 8:
                plan = [(0, 'B', b), (1, 'J', 0), (2, 'C', b), (3, 'J', 0),
                        (4, 'B', (b + 7) % 12), (5, 'J', 0), (6, 'C', b), (7, 'J', 0)]
            else:
                plan = [(0, 'B', b), (1, 'J', 0), (2, 'C', b), (3, 'J', 0), (4, 'C', b), (5, 'J', 0)]
            for row, kind, n in plan:
                if kind == 'B':
                    bar[row] = (n, BASS, 0, 0)
                elif kind == 'C':
                    bar[row] = (n + 12, PAD, 0, arp)
                elif self.jing:
                    bar[row] = (24, JING, 0, 0)
            self.ch1 += bar

songs = []
# 0 Jingle Bells (C major, 4/4)
s = Song(4, BELL, 16, jingle=True)
s.melody('G4:2 E5:2 D5:2 C5:2 G4:6 G4:1 G4:1 G4:2 E5:2 D5:2 C5:2 A4:8 '
         'A4:2 F5:2 E5:2 D5:2 B4:8 G5:2 G5:2 F5:2 D5:2 E5:8 '
         'G4:2 E5:2 D5:2 C5:2 G4:8 G4:2 E5:2 D5:2 C5:2 A4:6 A4:2 '
         'A4:2 F5:2 E5:2 D5:2 G5:2 G5:2 G5:2 G5:2 A5:2 G5:2 F5:2 D5:2 C5:4 G5:4 '
         'E5:2 E5:2 E5:4 E5:2 E5:2 E5:4 E5:2 G5:2 C5:3 D5:1 E5:8 '
         'F5:2 F5:2 F5:3 F5:1 F5:2 E5:2 E5:2 E5:1 E5:1 E5:2 D5:2 D5:2 E5:2 D5:4 G5:4 '
         'E5:2 E5:2 E5:4 E5:2 E5:2 E5:4 E5:2 G5:2 C5:3 D5:1 E5:8 '
         'F5:2 F5:2 F5:2 F5:2 F5:2 E5:2 E5:2 E5:1 E5:1 G5:2 G5:2 F5:2 D5:2 C5:8')
s.chords('C C C F F G G C C C C F F G G C  C C C C F C G G C C C C F C G C')
songs.append(s)
# 1 Silent Night (C major, 6/8)
s = Song(6, BELL, 12, jingle=True)
s.melody('G4:3 A4:1 G4:2 E4:6 G4:3 A4:1 G4:2 E4:6 D5:4 D5:2 B4:6 C5:4 C5:2 G4:6 '
         'A4:4 A4:2 C5:3 B4:1 A4:2 G4:3 A4:1 G4:2 E4:6 A4:4 A4:2 C5:3 B4:1 A4:2 G4:3 A4:1 G4:2 E4:6 '
         'D5:4 D5:2 F5:3 D5:1 B4:2 C5:6 E5:6 C5:2 G4:2 E4:2 G4:3 F4:1 D4:2 C4:6 R:6')
s.chords('C C C C G G C C F F C C F F C C G G C C C G C C')
songs.append(s)
# 2 We Wish You a Merry Christmas (G major, 3/4)
s = Song(4, BELL, 12, jingle=True)
s.melody('R:4 D4:2 '
         'G4:2 G4:1 A4:1 G4:1 F#4:1 E4:2 E4:2 E4:2 A4:2 A4:1 B4:1 A4:1 G4:1 F#4:2 D4:2 D4:2 '
         'B4:2 B4:1 C5:1 B4:1 A4:1 G4:2 E4:2 D4:1 D4:1 E4:2 A4:2 F#4:2 G4:4 D4:2 '
         'G4:2 G4:2 G4:2 F#4:4 F#4:2 G4:2 F#4:2 E4:2 D4:4 A4:2 '
         'B4:2 A4:2 G4:2 D5:2 D4:2 D4:1 D4:1 E4:2 A4:2 F#4:2 G4:4 D4:2 '
         'G4:2 G4:1 A4:1 G4:1 F#4:1 E4:2 E4:2 E4:2 A4:2 A4:1 B4:1 A4:1 G4:1 F#4:2 D4:2 D4:2 '
         'B4:2 B4:1 C5:1 B4:1 A4:1 G4:2 E4:2 D4:1 D4:1 E4:2 A4:2 F#4:2 G4:6 R:6')
s.chords('G  G C A D Em C D G  G D G D G D C G  G C A D Em C D G G')
songs.append(s)
# 3 Deck the Halls (C major, 4/4) one octave up
s = Song(4, BELL, 16, jingle=True)
s.melody('G5:3 F5:1 E5:2 D5:2 C5:2 D5:2 E5:2 C5:2 D5:1 E5:1 F5:1 D5:1 E5:3 D5:1 C5:2 B4:2 C5:4 '
         'G5:3 F5:1 E5:2 D5:2 C5:2 D5:2 E5:2 C5:2 D5:1 E5:1 F5:1 D5:1 E5:3 D5:1 C5:2 B4:2 C5:4 '
         'D5:3 E5:1 F5:2 D5:2 E5:3 F5:1 G5:2 D5:2 E5:1 F#5:1 G5:2 A5:1 B5:1 C5:2 B4:2 A4:2 G4:4 '
         'G5:3 F5:1 E5:2 D5:2 C5:2 D5:2 E5:2 C5:2 A5:1 A5:1 A5:1 A5:1 G5:3 F5:1 E5:2 D5:2 C5:4')
s.chords('C C G C C C G C G C D G C C F C')
songs.append(s)
# 4 God Rest Ye Merry Gentlemen (E minor, 4/4), lead + sleigh bells
s = Song(4, LEAD, 16, jingle=True)
s.melody('E4:2 E4:2 B4:2 B4:2 A4:2 G4:2 F#4:2 E4:2 D4:2 E4:2 F#4:2 G4:2 A4:2 B4:6 '
         'E4:2 E4:2 B4:2 B4:2 A4:2 G4:2 F#4:2 E4:2 D4:2 E4:2 F#4:2 G4:2 A4:2 B4:6 '
         'B4:2 C5:2 A4:2 B4:2 C5:2 D5:2 E5:2 B4:2 A4:2 G4:2 E4:2 F#4:2 G4:2 A4:2 B4:4 '
         'B4:2 C5:2 B4:2 A4:2 G4:2 F#4:2 E4:4 G4:1 F#4:1 E4:2 A4:2 G4:2 '
         'A4:2 B4:2 C5:2 D5:2 E5:2 B4:2 A4:2 G4:2 F#4:2 E4:6 R:16')
s.chords('Em Em G B Em Em G B  G C Em G  G Em C  A Em Em Em')
songs.append(s)
# 5 Joy to the World (D major)
s = Song(5, BELL, 16, jingle=True)
s.melody('D5:4 C#5:3 B4:1 A4:6 G4:2 F#4:4 E4:4 D4:6 A4:2 B4:6 B4:2 C#5:6 C#5:2 D5:6 D5:2 '
         'D5:2 C#5:2 B4:2 A4:2 A4:3 G4:1 F#4:2 D5:2 D5:2 C#5:2 B4:2 A4:2 A4:3 G4:1 F#4:2 F#4:2 '
         'F#4:2 F#4:2 F#4:2 F#4:1 G4:1 A4:6 G4:1 F#4:1 E4:2 E4:2 E4:2 E4:1 F#4:1 G4:6 F#4:1 E4:1 '
         'D4:2 D5:4 B4:2 A4:3 G4:1 F#4:2 G4:2 F#4:4 E4:4 D4:8 R:16')
s.chords('D G A D G A D D D D D D A A A D G A D D')
songs.append(s)
# 6 O Christmas Tree (G major, 3/4) - Advent calendar
s = Song(5, BELL, 12, jingle=True)
s.melody('R:4 D4:2 G4:2 G4:1 G4:2 A4:1 B4:2 B4:1 B4:3 B4:2 A4:1 B4:2 C5:1 F#4:2 A4:2 G4:2 '
         'R:4 D4:2 G4:2 G4:1 G4:2 A4:1 B4:2 B4:1 B4:3 B4:2 A4:1 B4:2 C5:1 F#4:2 A4:2 G4:2 '
         'D5:1 D5:1 B4:2 E5:2 D5:2 C5:2 C5:2 C5:1 C5:1 A4:2 D5:2 C5:2 B4:2 B4:2 '
         'R:4 D4:2 G4:2 G4:1 G4:2 A4:1 B4:2 B4:1 B4:3 B4:2 A4:1 B4:2 C5:1 F#4:2 A4:2 G4:4 R:2')
s.chords('G G G G D G  G G G G D G  G C D G  G G G G D G')
songs.append(s)
# 7 Up on the Housetop (C major, 4/4) - the workshop scene
s = Song(4, BELL, 16, jingle=True)
s.melody('G4:1 G4:1 A4:1 G4:1 E4:1 C4:1 E4:1 G4:1 A4:1 A4:1 G4:1 E4:1 D4:4 '
         'G4:1 G4:1 A4:1 G4:1 E4:1 C4:1 E4:1 G4:1 A4:1 G4:1 F4:1 D4:1 C4:4 '
         'F4:1 F4:1 A4:4 R:2 E4:1 E4:1 G4:4 R:2 D4:1 D4:1 G4:1 G4:1 E4:1 C4:1 E4:2 '
         'G4:1 G4:1 A4:1 G4:1 E4:1 C4:1 E4:1 G4:1 A4:1 G4:1 F4:1 D4:1 C4:4')
s.chords('C C C G C C G C F C G C C C G C')
songs.append(s)
# 8 Good King Wenceslas (G major, 4/4) - naughty or nice scene
s = Song(4, BELL, 16, jingle=True)
s.melody('G4:2 G4:2 G4:2 A4:2 G4:2 G4:2 D4:4 E4:2 D4:2 E4:2 F#4:2 G4:4 G4:4 '
         'G4:2 G4:2 G4:2 A4:2 G4:2 G4:2 D4:4 E4:2 D4:2 E4:2 F#4:2 G4:4 G4:4 '
         'D5:2 C5:2 B4:2 A4:2 B4:2 A4:2 G4:4 E4:2 D4:2 E4:2 F#4:2 G4:4 G4:4 '
         'D4:2 D4:2 E4:2 F#4:2 G4:2 G4:2 A4:4 D5:2 C5:2 B4:2 A4:2 G4:4 C5:4 G4:8')
s.chords('G G C G G G C G G G C G G D G C G')
songs.append(s)
# 9 O Come All Ye Faithful (G major, 4/4) - Santa flies away
s = Song(4, LEAD, 16, jingle=True)
s.melody('R:6 G4:2 G4:4 D4:2 G4:2 A4:4 D4:4 B4:2 A4:2 B4:2 C5:2 B4:4 A4:2 G4:2 '
         'G4:4 F#4:2 E4:2 F#4:2 G4:2 A4:2 B4:2 F#4:4 E4:3 D4:1 D4:8 '
         'B4:2 B4:2 A4:2 B4:2 C5:4 B4:4 A4:2 B4:2 G4:2 A4:2 F#4:3 E4:1 D4:2 G4:2 '
         'G4:2 F#4:2 G4:2 A4:2 G4:4 D4:2 B4:2 B4:2 A4:2 B4:2 C5:2 B4:4 A4:4 '
         'B4:2 C5:2 D5:2 C5:2 B4:4 A4:2 G4:2 F#4:4 G4:2 C5:2 B4:4 A4:3 G4:1 G4:8 R:8')
s.chords('G G D G G C D D  G C G D  G D G G  G D G D G G')
songs.append(s)
# 10 game over (a short falling tune, then silence)
s = Song(7, BELL, 16)
s.melody('E5:2 D5:2 C5:2 B4:2 A4:4 E4:4 F4:2 E4:2 D4:2 B3:2 C4:8 R:16')
s.chords('Am Am F G C C')
songs.append(s)

# ---------------------------------------------------------------- patterns
def cell(ev):
    if ev is None:
        return b'\0\0\0\0'
    note, smp, eff, par = ev
    per = PERIODS[max(0, min(35, note))] if note is not None else 0
    b0 = (smp & 0xF0) | (per >> 8)
    b1 = per & 0xFF
    b2 = ((smp & 0x0F) << 4) | eff
    return bytes([b0, b1, b2, par])

GO = len(songs) - 1            # the game over jingle is the last song
patterns = []
positions = []
song_start = []
silent = None
for si, s in enumerate(songs):
    rows = max(len(s.ch0), len(s.ch1))
    rows = (rows + 63) // 64 * 64
    s.ch0 += [None] * (rows - len(s.ch0)); s.ch1 += [None] * (rows - len(s.ch1))
    song_start.append(len(positions))
    npat = rows // 64
    for p in range(npat):
        pat = bytearray()
        for r in range(64):
            i = p * 64 + r
            c0 = s.ch0[i]; c1 = s.ch1[i]
            extra = None
            if i == 0:
                extra = (0xF, s.speed)
            if i == rows - 1:
                extra = (0xB, len(positions) - p if si != GO else 0)   # loop (game over: patched below)
            a = cell(c0)
            if extra and c0 is None:
                a = bytes([0, 0, extra[0], extra[1]])
            elif extra and c0 is not None:
                a = a[:2] + bytes([(a[2] & 0xF0) | extra[0], extra[1]])
            pat += a + cell(c1) + b'\0' * 8
        patterns.append(bytes(pat))
        positions.append(len(patterns) - 1)
# game over: the last row jumps to a silent pattern that loops on itself
silent_pos = len(positions)
pat = bytearray(b'\0' * 1024)
pat[63 * 16:63 * 16 + 4] = bytes([0, 0, 0xB, silent_pos])
patterns.append(bytes(pat)); positions.append(len(patterns) - 1)
# patch the game over song's loop jump
last = positions[silent_pos - 1]
p = bytearray(patterns[last])
p[63 * 16 + 2] = (p[63 * 16 + 2] & 0xF0) | 0xB
p[63 * 16 + 3] = silent_pos
patterns[last] = bytes(p)
assert len(positions) <= 128, len(positions)

mod = bytearray(b'StronkieXmas'.ljust(20, b'\0'))
for i in range(31):
    if i < len(SAMPLES):
        name, data, vol, loop = SAMPLES[i]
        ln = len(data) // 2
        hdr = name.encode().ljust(22, b'\0') + struct.pack('>HBBHH', ln, 0, vol, 0 if loop else 0, ln if loop else 1)
    else:
        hdr = b'\0' * 22 + struct.pack('>HBBHH', 0, 0, 0, 0, 1)
    mod += hdr
mod += bytes([len(positions), 127]) + bytes(positions + [0] * (128 - len(positions))) + b'M.K.'
for p in patterns:
    mod += p
for name, data, vol, loop in SAMPLES:
    mod += data
open(os.path.join(OUT, 'xmas.mod'), 'wb').write(mod)

# ---------------------------------------------------------------- sound effects
SR = 8000
def sfx_period(sr=SR): return int(round(PAL_CLOCK / sr))
def tone(freqs, dur, shape='sq', decay=6.0, vol=0.9):
    nn = int(SR * dur); t = np.arange(nn) / SR
    f = np.interp(t, np.linspace(0, dur, len(freqs)), freqs)
    ph = np.cumsum(2 * np.pi * f / SR)
    w = np.sign(np.sin(ph)) * 0.6 + 0.4 * np.sin(ph) if shape == 'sq' else np.sin(ph)
    return w * np.exp(-t * decay) * vol
def noise(dur, decay, hp=False, vol=0.9, seed=1):
    rng = np.random.default_rng(seed)
    nn = int(SR * dur); t = np.arange(nn) / SR
    w = rng.uniform(-1, 1, nn)
    if hp: w = np.diff(np.concatenate([[0], w]))
    return w * np.exp(-t * decay) * vol
def bellnote(f, dur=0.35):
    nn = int(SR * dur); t = np.arange(nn) / SR
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.7 * t) * np.exp(-t * 9)) * np.exp(-t * 7) * 0.6
def seq(*parts):
    return np.concatenate(parts)
def norm(w, v=0.95):
    return w / max(1e-9, np.abs(w).max()) * v

def wood(f=900, dur=0.07):
    """a wooden block 'tock': short damped partials + a click"""
    nn = int(SR * dur); t = np.arange(nn) / SR
    w = (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 2.63 * t) * np.exp(-t * 60)) * np.exp(-t * 45)
    w[:12] += np.linspace(0.8, 0, 12)
    return w
def jangle(dur=0.25, seed=1, strikes=6):
    """a shake of small sleigh bells"""
    rng = np.random.default_rng(seed)
    nn = int(SR * dur); w = np.zeros(nn)
    for k in range(strikes):
        st = int(rng.uniform(0, 0.35) * nn)
        f = rng.uniform(2300, 3800)
        t = np.arange(nn - st) / SR
        w[st:] += (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.48 * t)) * np.exp(-t * 26) * rng.uniform(0.5, 1)
    return w
def hohoho():
    """Santa: three deep 'ho's (glottal pulses through 'o' formants, breathy 'h' onsets)"""
    from scipy.signal import lfilter
    out = []
    rng = np.random.default_rng(5)
    for i, (f0a, f0b, dur) in enumerate(((128, 112, 0.22), (124, 108, 0.22), (118, 92, 0.34))):
        nn = int(SR * dur); t = np.arange(nn) / SR
        f0 = np.linspace(f0a, f0b, nn)
        ph = np.cumsum(f0 / SR)
        src = (np.diff(np.floor(ph), prepend=0) > 0).astype(float)          # pulse train
        src = lfilter([1], [1, -0.9], src)                                   # softer glottal pulse
        h = int(SR * 0.05)
        src[:h] = src[:h] * np.linspace(0, 1, h) + rng.uniform(-0.6, 0.6, h) * np.linspace(1, 0.2, h)
        y = np.zeros(nn)
        for fc, bw, g in ((480, 90, 1.0), (820, 110, 0.7), (2400, 200, 0.12)):
            r = np.exp(-np.pi * bw / SR); th = 2 * np.pi * fc / SR
            y += g * lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], src)
        env = np.minimum(1, t * 30) * np.minimum(1, (dur - t) * 14)
        out += [y * env, np.zeros(int(SR * 0.07))]
    return np.concatenate(out)

SFX = [
    ('PICKUP', norm(wood(1100, 0.06))),                                        # wooden tock
    ('DROP', norm(noise(0.14, 22, vol=0.6) * np.linspace(1, 0.2, int(SR * 0.14)) + 0.4 * tone([160, 90], 0.14, 'sine', decay=16))),  # soft thud in the snow
    ('CORRECT', norm(seq(bellnote(1047, 0.09), bellnote(1319, 0.09), bellnote(1568, 0.09), bellnote(2093, 0.35)))),
    ('WRONG', norm(seq(bellnote(392, 0.16), bellnote(370, 0.34)))),  # two low, sad bells
    ('STAMP', norm(tone([80, 45], 0.14, 'sine', decay=18) + noise(0.14, 30, vol=0.5) + 0.5 * wood(220, 0.14))),     # thunk
    ('PAPER', norm(noise(0.22, 9, hp=True, vol=0.7))),
    ('THROW', norm(noise(0.18, 8, hp=True) * np.linspace(0.3, 1, int(SR * 0.18)) + 0.25 * jangle(0.18, 4, 3))),
    ('CATCH', norm(seq(bellnote(1568, 0.07), bellnote(2093, 0.07), bellnote(2637, 0.22)))),   # little chime
    ('DELIVER', norm(seq(bellnote(784, 0.08), bellnote(1047, 0.08), bellnote(1319, 0.08), bellnote(1568, 0.3)))),
    ('SMASH', norm(noise(0.4, 7, hp=True) + 0.5 * tone([3000, 2500], 0.4, 'sine', decay=9))),
    ('HURT', norm(seq(bellnote(784, 0.1), bellnote(622, 0.1), bellnote(523, 0.3)))),       # falling bells
    ('HAMMER', norm(wood(700, 0.06) + noise(0.06, 40, vol=0.3))),
    ('TICK', norm(noise(0.02, 120, hp=True))),
    ('SELECT', norm(bellnote(2093, 0.09))),                                    # tiny bell
    ('SPARKLE', norm(seq(bellnote(2637, 0.06), bellnote(3136, 0.06), bellnote(3520, 0.2)))),
    ('LIFE', norm(seq(bellnote(1047, 0.1), bellnote(1319, 0.1), bellnote(1568, 0.1), bellnote(2093, 0.1), bellnote(2637, 0.3)))),
    ('JINGLE', norm(seq(jangle(0.11, 1), jangle(0.11, 2), jangle(0.2, 3)))),
    ('HOHO', norm(hohoho())),
    ('POP', norm(seq(tone([500, 1400], 0.05, 'sine', decay=30) + 0.3 * noise(0.05, 60), bellnote(1760, 0.1)))),  # into the chimney
    ('COOKIE', norm(seq(noise(0.05, 50, vol=0.8, seed=11), np.zeros(int(SR * 0.04)), noise(0.05, 50, vol=0.8, seed=12),
                        np.zeros(int(SR * 0.04)), noise(0.06, 45, vol=0.7, seed=13), bellnote(2093, 0.12)))),  # munch munch + ding
    ('NOSE', norm(seq(*[bellnote(f, 0.04) for f in (1319, 1760, 2349, 3136)], bellnote(3520, 0.16)))),   # Rudolph's nose
]
sfxdata = bytearray(); table = []
for name, w in SFX:
    data = s8(w)
    table.append((name, len(sfxdata), len(data)))
    sfxdata += data
# wind: filtered noise, seamless loop
rng = np.random.default_rng(9)
nn = 8192
w = rng.uniform(-1, 1, nn * 2)
k = np.ones(24) / 24
w = np.convolve(w, k, 'same')
w = w[:nn] * np.linspace(1, 0, nn) + w[nn:] * np.linspace(0, 1, nn)
w = w * (0.6 + 0.4 * np.sin(np.linspace(0, 4 * np.pi, nn)))
wind = s8(norm(w, 0.9))
# sleigh bells over soft wind (Act 3 + the sleigh scenes): 2 shakes, seamless, played at period 428
BR = PAL_CLOCK / 428
nb = int(BR * 0.5) & ~1
def jangle_r(start, seed):
    rng = np.random.default_rng(seed); out = np.zeros(nb)
    for k in range(7):
        st = (start + int(rng.uniform(0, 0.06) * BR)) % nb
        f = rng.uniform(2200, 3600); t = np.arange(nb) / BR
        tone_ = (np.sin(2 * np.pi * f * t) + 0.45 * np.sin(2 * np.pi * f * 1.48 * t)) * np.exp(-t * 22) * rng.uniform(0.5, 1)
        out += np.roll(tone_, st)
    return out
bw = jangle_r(0, 21) + 0.8 * jangle_r(nb // 2, 22)
ww = np.convolve(np.random.default_rng(23).uniform(-1, 1, nb * 2), np.ones(16) / 16, 'same')
ww = ww[:nb] * np.linspace(1, 0, nb) + ww[nb:] * np.linspace(0, 1, nb)
bells = s8(norm(norm(bw, 1) + 0.45 * norm(ww, 1), 0.9))
open(os.path.join(OUT, 'bells.bin'), 'wb').write(bells)
open(os.path.join(OUT, 'sfx.bin'), 'wb').write(bytes(sfxdata))
open(os.path.join(OUT, 'wind.bin'), 'wb').write(wind)

L = ['; generated by tools/make_music.py - do not edit']
names = ['TITLE', 'STORY', 'ACT1', 'ACT2', 'ACT3', 'WIN', 'TREE', 'HOUSETOP', 'WENCES', 'FAITHFUL', 'GAMEOVER']
for i, nme in enumerate(names):
    L.append('SONG_%s\tequ\t%d' % (nme, i))
for i, (nme, off, ln) in enumerate(table):
    L.append('SFX_%s\tequ\t%d' % (nme, i))
L.append('SMP_WIND_LEN\tequ\t%d' % len(wind))
L.append('SMP_BELLS_LEN\tequ\t%d' % len(bells))
L.append('\tsection\tmusicdata,data')
L.append('mt_songstart:\tdc.w\t' + ','.join(str(x) for x in song_start))
L.append('sfx_table:')
per = sfx_period()
for nme, off, ln in table:
    L.append('\tdc.l\tsfxdata+%d\n\tdc.w\t%d,%d,64' % (off, ln // 2, per))
L.append('\tsection\tmusicchip,data_c')
L.append('mod:\t\tincbin\t"../build/xmas.mod"')
L.append('sfxdata:\tincbin\t"../build/sfx.bin"')
L.append('smp_wind:\tincbin\t"../build/wind.bin"')
L.append('smp_bells:\tincbin\t"../build/bells.bin"')
L.append('\teven')
open(os.path.join(ROOT, 'src', 'music_gen.i'), 'w').write('\n'.join(L) + '\n')
print('mod %d bytes, %d patterns, %d positions; sfx %d bytes; wind %d; total sound %.1f KB'
      % (len(mod), len(patterns), len(positions), len(sfxdata), len(wind), (len(mod) + len(sfxdata) + len(wind) + len(bells)) / 1024))
print('bells loop %d bytes' % len(bells))
