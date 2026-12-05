# Pixel art for the hardware sprites (colours 16-31, attached pairs) and the
# Act 1 bobs (Act 1 playfield palette). Edit the pictures here and rebuild.

# ---- sprite palette (colours 16..31). 29-31 are also the snow colours ----
SPR_PAL = [
    (0, 0, 0),       # 16 (transparent)
    (1, 1, 2),       # 17 k outline
    (15, 15, 15),    # 18 w white
    (15, 12, 9),     # 19 s skin
    (13, 8, 6),      # 20 S skin shade
    (4, 13, 3),      # 21 g green light
    (1, 9, 1),       # 22 G green
    (0, 5, 1),       # 23 d green dark
    (15, 3, 3),      # 24 r red
    (10, 1, 1),      # 25 R red dark
    (15, 13, 3),     # 26 y yellow / gold
    (10, 6, 2),      # 27 b brown
    (5, 5, 14),      # 28 u blue
    (15, 15, 15),    # 29 W snow white
    (11, 13, 15),    # 30 p pale blue
    (8, 8, 11),      # 31 e grey blue
]
SPR_KEY = {'.': 0, 'k': 1, 'w': 2, 's': 3, 'S': 4, 'g': 5, 'G': 6, 'd': 7,
           'r': 8, 'R': 9, 'y': 10, 'b': 11, 'u': 12, 'W': 13, 'p': 14, 'e': 15}

HEAD = [
    "........kkk.....",
    ".......kgGGk....",
    "......kgGGGkkk..",
    ".....kgGGGGkyyk.",
    "....kgGGGGGGkyk.",
    "...kwwwwwwwwk.k.",
    "..kSwwwwwwwwSk..",
    ".kSssssssssssSk.",
    "kSsskssssskssSk.",
    ".kssssssSssssk..",
    "..ksssRRRsssk...",
    "...kssssssk.....",
]
BODY = [
    "...krrrrrrrrk...",
    "..kRrrrrrrrRrk..",
    ".kgkgggggggkRk..",
    "kssggggyygggkRk.",
    "kskgggggggggksk.",
    ".k.kGgggggGk.k..",
]
LEGS_STAND = [
    "...kGGGGGGGk....",
    "...kGGk.kGGk....",
    "...kddk.kddk....",
    "..kbbbk.kbbbk...",
    ".kbbbbk.kbbbbk..",
    ".kkkkk...kkkkk..",
]
LEGS_WALK1 = [
    "...kGGGGGGGk....",
    "..kGGk...kGGk...",
    ".kddk.....kddk..",
    "kbbbk.....kbbbk.",
    "kbbbbk....kbbbbk",
    "kkkkk......kkkkk",
]
LEGS_WALK2 = [
    "...kGGGGGGGk....",
    "....kGGkGGk.....",
    "....kddkddk.....",
    "...kbbbkbbbk....",
    "..kbbbbkbbbbk...",
    "..kkkkk.kkkkk...",
]
BODY_SWING = [
    "...krrrrrrrrk...",
    "..kRrrrrrrrRrk..",
    "..kgggggggkRk...",
    ".kssgggyyggkRk..",
    ".kskgggggggksk..",
    "..k.kGgggGk.k...",
]
BODY_ARMSUP = [
    ".ks.krrrrrrk.sk.",
    ".kskrrrrrrrrksk.",
    "..kkRrrrrrrRkk..",
    "...kgggggggk....",
    "...kgggyygggk...",
    "...kGgggggGk....",
]
BODY_THROW = [
    "...krrrrrrrrkkk.",
    "..kRrrrrrrrRkssk",
    ".kgkggggggggkkk.",
    "kssgggyygggk....",
    "kskgggggggggk...",
    ".k.kGgggggGk....",
]
LEGS_JUMP = [
    "...kGGGGGGGk....",
    "..kGGGk.kGGGk...",
    ".kbbddk.kddbbk..",
    ".kbbbk...kbbbk..",
    "..kkk.....kkk...",
    "................",
]

def elf(body, legs):
    return HEAD + body + legs

ELF_FRAMES = {
    'elf_stand': elf(BODY, LEGS_STAND),
    'elf_walk1': elf(BODY_SWING, LEGS_WALK1),
    'elf_walk2': elf(BODY, LEGS_WALK2),
    'elf_walk3': elf(BODY_SWING, LEGS_WALK1[:1] + [r[::-1] for r in LEGS_WALK1[1:]]),
    'elf_carry': elf(BODY_ARMSUP, LEGS_STAND),
    'elf_carry1': elf(BODY_ARMSUP, LEGS_WALK1),
    'elf_carry2': elf(BODY_ARMSUP, LEGS_WALK2),
    'elf_throw1': elf(BODY_SWING, LEGS_STAND),
    'elf_throw2': elf(BODY_THROW, LEGS_STAND),
    'elf_jump1': elf(BODY_ARMSUP, LEGS_JUMP),
    'elf_jump2': elf(BODY_ARMSUP, LEGS_STAND),
}

SLED = [
    "..kkkkkkkkkkkk..",
    ".kRrrrrrrrrrrRk.",
    ".kRrryyyyyyrrRk.",
    ".kRRRRRRRRRRRRk.",
    "..kkkkkkkkkkkk..",
    ".ky...k..k...yk.",
    "kyyyyyyyyyyyyyyk",
    ".kkkkkkkkkkkkkk.",
]
SLED_ELF_TOP = HEAD + [
    "..kkrrrrrrrrk...",
    ".kskRrrrrrrRksk.",
    ".kskgggyygggksk.",
    ".kssgggggggkssk.",
]
SLED_ELF_THROWR = HEAD + [
    "..kkrrrrrrrrkkk.",
    ".kskRrrrrrrRkssk",
    ".kskgggyygggkkk.",
    "..kkgggggggk....",
]
SLED_ELF_THROWL = [r[::-1] for r in SLED_ELF_THROWR]
def sled(top, flame):
    s = [r for r in SLED]
    s[5] = (".ky..pk..kp..yk." if flame else ".ky...k..k...yk.")
    return top + s
SLED_FRAMES = {
    'sled1': sled(SLED_ELF_TOP, False),
    'sled2': sled(SLED_ELF_TOP, True),
    'sled_throwr': sled(SLED_ELF_THROWR, False),
    'sled_throwl': sled([r[::-1] for r in HEAD] + SLED_ELF_THROWL[12:], False),
}

PRESENT_RED = [
    "....yy..yy......",
    ".....yyyy.......",
    ".kkkkkyykkkkk...",
    ".krrrryyrrrrk...",
    ".krrrryyrrrrk...",
    ".kyyyyyyyyyyk...",
    ".krrrryyrrrrk...",
    ".krrrryyrrrrk...",
    ".kRRRRyyRRRRk...",
    ".kkkkkkkkkkkk...",
]
def recolor(rows, m):
    return [''.join(m.get(c, c) for c in r) for r in rows]
PRESENTS = {
    'present_red': PRESENT_RED,
    'present_green': recolor(PRESENT_RED, {'r': 'g', 'R': 'G', 'y': 'r'}),
    'present_blue': recolor(PRESENT_RED, {'r': 'u', 'R': 'e', 'y': 'w'}),
    'present_gold': recolor(PRESENT_RED, {'r': 'y', 'R': 'b', 'y': 'r'}),
}

STAR1 = [
    ".......w........",
    ".......y........",
    "......yWy.......",
    "......yWy.......",
    ".....yyWyy......",
    "yyyyyyyWyyyyyyy.",
    ".yyyyyWWWyyyyy..",
    "...yyyWWWyyy....",
    "....yyWWWyy.....",
    "....yyyWyyy.....",
    "...yyy...yyy....",
    "...yy.....yy....",
    "..yy.......yy...",
    "..y.........y...",
    "................",
    "................",
]
STAR2 = [
    "...w...p...w....",
    "....w..y..w.....",
    "......yWy.......",
    "...p..yWy..p....",
    ".....yyWyy......",
    "pyyyyyyWyyyyyyp.",
    ".yyyyyWWWyyyyy..",
    "...yyyWWWyyy....",
    "....yyWWWyy.....",
    "....yyyWyyy.....",
    "...yyy.w.yyy....",
    "..pyy.....yyp...",
    "..yy.......yy...",
    ".wy....p....yw..",
    "................",
    "........w.......",
]
SPARKLE = [
    "................",
    ".......w........",
    ".......W........",
    "....w..p..w.....",
    ".....p.W.p......",
    "......pWp.......",
    ".wWpWWWyWWWpWw..",
    "......pWp.......",
    ".....p.W.p......",
    "....w..p..w.....",
    ".......W........",
    ".......w........",
    "................",
]
OTHER = {'star1': STAR1, 'star2': STAR2, 'sparkle': SPARKLE}

# ---- Act 1 playfield palette (the bobs use it too) ----
ACT1_PAL = [
    (2, 1, 1),      # 0 background darkest
    (0, 0, 0),      # 1 k outline
    (15, 15, 15),   # 2 w white
    (4, 3, 2),      # 3 D dark wood
    (7, 5, 3),      # 4 b wood
    (10, 7, 5),     # 5 B light wood
    (13, 11, 8),    # 6 t tan / skin
    (14, 3, 2),     # 7 r red
    (9, 1, 1),      # 8 R dark red
    (3, 10, 3),     # 9 g green
    (1, 6, 3),      # 10 G dark green
    (3, 6, 13),     # 11 u blue
    (15, 13, 3),    # 12 y yellow
    (8, 8, 8),      # 13 e grey
    (12, 12, 12),   # 14 E light grey
    (15, 9, 2),     # 15 o glow (cycled)
]
B_KEY = {'.': -1, 'O': 0, 'k': 1, 'w': 2, 'D': 3, 'b': 4, 'B': 5, 't': 6, 'r': 7,
         'R': 8, 'g': 9, 'G': 10, 'u': 11, 'y': 12, 'e': 13, 'E': 14, 'o': 15}

PARTS = {
'block': [
    "................",
    "....kkkkkkkkk...",
    "...kBBBBBBBBBk..",
    "..kBBBBBBBBBkbk.",
    "..kkkkkkkkkkbbk.",
    "..kbbBbbbbbkbbk.",
    "..kbBbbbbbbkbbk.",
    "..kbbbbbBbbkbbk.",
    "..kbbbbBbbbkbbk.",
    "..kbbbbbbbbkbbk.",
    "..kbbbbbbbbkbk..",
    "..kDDDDDDDDkk...",
    "..kkkkkkkkkk....",
    "................",
    "................",
    "................"],
'wheel': [
    "................",
    ".....kkkkkk.....",
    "....kDDDDDDk....",
    "...kDbbbbbbDk...",
    "..kDbBBkkBBbDk..",
    "..kDbBkBBkBbDk..",
    "..kDbkBkkBkbDk..",
    "..kDbkBkkBkbDk..",
    "..kDbBkBBkBbDk..",
    "..kDbBBkkBBbDk..",
    "...kDbbbbbbDk...",
    "....kDDDDDDk....",
    ".....kkkkkk.....",
    "................",
    "................",
    "................"],
'stick': [
    "................",
    "............kk..",
    "...........kBbk.",
    "..........kBbk..",
    ".........kBbk...",
    "........kBbk....",
    ".......kBbk.....",
    "......kBbk......",
    ".....kBbk.......",
    "....kBbk........",
    "...kBbk.........",
    "..kBbk..........",
    "..kDk...........",
    "...k............",
    "................",
    "................"],
'paint_red': [
    "................",
    "....kkkkkkkk....",
    "...keeeeeeeek...",
    "...kErrrrrrek...",
    "...kkkkkkkkkk...",
    "...kEEEEEEEek...",
    "...kErrrrrRek...",
    "...kErrrrrRek...",
    "...kErrrrrRek...",
    "...kEEEEEEEek...",
    "...keeeeeeeek...",
    "....kkkkkkkk....",
    "......r.........",
    "......R.........",
    "................",
    "................"],
'spring': [
    "................",
    "......kkkk......",
    "....kkEEEEkk....",
    "....keeeeeek....",
    ".....kkkkkk.....",
    "....kkEEEEkk....",
    "....keeeeeek....",
    ".....kkkkkk.....",
    "....kkEEEEkk....",
    "....keeeeeek....",
    ".....kkkkkk.....",
    "....kkEEEEkk....",
    "....keeeeeek....",
    ".....kkkkkk.....",
    "................",
    "................"],
'gear': [
    "................",
    ".......kk.......",
    "...kk.kEEk.kk...",
    "..kEEkkEEkkEEk..",
    "...kEEEEEEEEk...",
    "...kEEekkeEEk...",
    ".kkkEek..keEkkk.",
    "kEEEEk....kEEEEk",
    "kEEEEk....kEEEEk",
    ".kkkEek..keEkkk.",
    "...kEEekkeEEk...",
    "...kEEEEEEEEk...",
    "..kEEkkEEkkEEk..",
    "...kk.kEEk.kk...",
    ".......kk.......",
    "................"],
'buttons': [
    "................",
    "................",
    "..kkkk....kkkk..",
    ".kuuuuk..kuuuuk.",
    ".kukkuk..kukkuk.",
    ".kuuuuk..kuuuuk.",
    "..kkkk....kkkk..",
    "................",
    ".....kkkkkk.....",
    "....kwwwwwwk....",
    "....kwkwwkwk....",
    "....kwwwwwwk....",
    ".....kkkkkk.....",
    "................",
    "................",
    "................"],
'coal': [
    "................",
    "................",
    "................",
    "......kkkk......",
    "....kkDkkDkk....",
    "...kkDkkkkDkk...",
    "..kkkkkkDkkkkk..",
    "..kDkkkkkkkkDk..",
    "..kkkkDkkkkkkk..",
    "...kkkkkkDkkk...",
    "....kkkDkkkk....",
    "......kkkk......",
    "....o..o...o....",
    "................",
    "................",
    "................"],
}
PARTS['paint_blue'] = recolor(PARTS['paint_red'], {'r': 'u', 'R': 'G'})
PARTS['paint_yellow'] = recolor(PARTS['paint_red'], {'r': 'y', 'R': 'o'})

TOYS = {
'teddy': [
    "..kkk......kkk..",
    ".kbBbk....kbBbk.",
    ".kBtbkkkkkkbtBk.",
    "..kkbbbbbbbbkk..",
    "...kbkbbbbkbk...",
    "...kbbbkkbbbk...",
    "...kbbbttbbbk...",
    "..kkkbbbbbbkkk..",
    ".kbbkkbbbbkkbbk.",
    ".kbbkuubbuukbbk.",
    "..kkkbbbbbbkkk..",
    "...kbbttttbbk...",
    "..kbbbttttbbbk..",
    "..kBbbkkkkbbBk..",
    "...kkk....kkk...",
    "................"],
'train': [
    "................",
    "..kkk...........",
    "..kek...kkkkkk..",
    ".kkekk..krrrrk..",
    ".kRRRk..kruurk..",
    ".kRrrkkkkruurk..",
    ".kRrrrrrrrrrrk..",
    ".kRrrrryrrrrrk..",
    ".kRRRRRRRRRRRk..",
    ".kkkkkkkkkkkkkk.",
    ".kDkk.kDkk.kDkk.",
    "kDeDkkDeDkkDeDk.",
    ".kDk..kDk..kDk..",
    "..k....k....k...",
    "................",
    "................"],
'doll': [
    "......kkkk......",
    ".....kyyyyk.....",
    "....kyttttyk....",
    "....kytkktyk....",
    "....kyttttyk....",
    ".....ktrrtk.....",
    "......kttk......",
    "....kkuuuukk....",
    "...ktkuwwukt k..",
    "...ktkuuuukt k..",
    "....kkuuuukk....",
    "...kuuuuuuuuk...",
    "..kuuwuuuuwuuk..",
    "..kkkkkkkkkkkk..",
    ".....kt..tk.....",
    ".....kk..kk....."],
'robot': [
    "......kyk.......",
    ".......k........",
    "....kkkkkkk.....",
    "....kEEEEEk.....",
    "....kEuEuEk.....",
    "....kEEEEEk.....",
    "....kErrrEk.....",
    "..kkkkkkkkkkk...",
    ".kekEEEEEEEkek..",
    ".kekEEyyyEEkek..",
    ".kekEEEEEEEkek..",
    "..k.kkkkkkk.k...",
    "....kek.kek.....",
    "....kek.kek.....",
    "...kkkk.kkkk....",
    "................"],
'ball': [
    "................",
    ".....kkkkkk.....",
    "...kkrrrrwwkk...",
    "..krrrrrwwwwwk..",
    "..krrrrwwwwwwk..",
    ".kyyyyyyyyyyyyk.",
    ".kyyyyyyyyyyyyk.",
    ".kuuuuuuuuuuuuk.",
    ".kuuuuuuuuuuuuk.",
    ".kggggggggggggk.",
    "..kgggggggggGk..",
    "..kGGggggggGGk..",
    "...kkGGGGGGkk...",
    ".....kkkkkk.....",
    "................",
    "................"],
'sleigh': [
    "................",
    "..kk............",
    ".krrk...........",
    ".krRk...........",
    ".krRkkkkkkkkk...",
    ".krRrrrrrrrrrk..",
    ".krRryyyyyyrrk..",
    ".krRrrrrrrrrRk..",
    "..kRRRRRRRRRRk..",
    "...kkkkkkkkkk...",
    "...k..k...k.....",
    ".kyyyyyyyyyyyyk.",
    "..kkkkkkkkkkkk..",
    "................",
    "................",
    "................"],
}
TOYS['doll'] = [r.replace(' ', 'k') for r in TOYS['doll']]

# ---- V0.96: breath clouds (Act 3), chimney smoke puffs (sprites) ----
def with_breath(rows):
    r = [list(x) for x in rows]
    for y, x, c in ((8, 14, 'p'), (9, 14, 'W'), (9, 15, 'p'), (10, 13, 'p'), (10, 14, 'W'), (10, 15, 'W'), (11, 13, 'W'), (11, 14, 'p')):
        if r[y][x] == '.':
            r[y][x] = c
    return [''.join(x) for x in r]
SLED_FRAMES['sled1b'] = with_breath(SLED_FRAMES['sled1'])
SLED_FRAMES['sled2b'] = with_breath(SLED_FRAMES['sled2'])
PUFF_BIG = [
    "................",
    ".....eeee.......",
    "...eepppppe.....",
    "..epppWWppppe...",
    ".eppWWWWWpppe...",
    ".eppWWWWWWppe...",
    "..epppWWppppe...",
    "...eepppppee....",
    ".....eeeee......",
    "................",
]
PUFF_SMALL = [
    "................",
    "......eee.......",
    ".....epppe......",
    ".....epWpe......",
    "......eee.......",
    "................",
]
OTHER['puff_big'] = PUFF_BIG
OTHER['puff_small'] = PUFF_SMALL

# ---- V0.96: Advent calendar icons (16x16, Act 1 palette letters, drawn 2x) ----
CAL_ICONS = {
 'tree': [".......y........", "......yyy.......", ".......G........", "......GgG.......", ".....GgrgG......",
          "....GgggggG.....", ".....GgygG......", "....GgggggrG....", "...GgugggggG....", "..GgggggyggggG..",
          "...GgrgggggG....", "..GggggguggggG..", ".GgygggggggrggG.", "......DbD.......", "......DbD.......", "....DDDDDDD....."],
 'candle': [".......o........", "......oyo.......", "......oyo.......", ".......y........", ".......k........",
            "......wEw.......", "......wwE.......", "......wwE.......", "......wwE.......", "......wwE.......",
            "......wwE.......", "......wwE.......", "....GgwwEgG.....", "...rGgggggGr....", "....RDDDDDR.....", "................"],
 'bell': [".......kk.......", "......kyyk......", ".....kyyyyk.....", "....kyywyyyk....", "....kyywyyyk....",
          "....kyyyyyyk....", "...kyyyyyyyyk...", "...kyyyyyyyyk...", "..kyyyyyyyyyyk..", ".kkkkkkkkkkkkkk.",
          "......kyyk......", ".......kk.......", "...gG.....Gg....", "..gGrG...GrGg...", "...G.......G....", "................"],
 'candycane': [".....wwrrw......", "....rr...wr.....", "...ww.....rw....", "...rr.....ww....", "...w.......r....",
               "..........wr....", "..........rw....", "..........ww....", "..........rr....", "..........wr....",
               "..........rw....", "..........ww....", "..........rr....", "..........wr....", "..........rw....", "..........ww...."],
 'mitten': ["................", ".....kkkkk......", "....krrrrrk.....", "...krrrrrrrk....", "...krrrrrrrk.kk.",
            "...krrrrrrrkkrk.", "...krrrrrrrrrrk.", "...krrwrrwrrrk..", "...krrrrrrrrk...", "...krrwrrwrrk...",
            "...krrrrrrrrk...", "...kwwwwwwwwk...", "...kwEwEwEwEk...", "...kwwwwwwwwk...", "....kkkkkkkk....", "................"],
 'holly': ["................", "...GG.....GG....", "..GggG...GggG...", ".GgggGG.GGgggG..", "GgggggGGGgggggG.",
           ".GgggggGgggggG..", "..GgggrrrggggG..", "...Ggrrwrrgg....", "....GrrrrrG.....", "...GgrrrrrgG....",
           "..GgggrrrgggG...", ".GgggG...GgggG..", "GggGG.....GGggG.", ".GG.........GG..", "................", "................"],
 'ginger': ["......kkkk......", ".....kBBBBk.....", ".....kBkBkB.....", ".....kBBBBk.....", "......kwwk......",
            "..kkkkBBBBkkkk..", ".kBwBBBrBBBBwBk.", ".kBBkkBBBkkBBBk.", "..kk.kBrBk.kk...", ".....kBBBBk.....",
            ".....kBBBBBk....", "....kBBkkBBk....", "....kBk..kBk....", "...kwBk..kBwk...", "...kkk....kkk...", "................"],
 'ornament': [".......yy.......", "......kyyk......", ".......kk.......", ".....kkkkkk.....", "....kuuuuuuk....",
              "...kuwuuuuuuk...", "..kuwwuuuuuuuk..", "..kyyyyyyyyyyk..", "..kryryryryryk..", "..kyyyyyyyyyyk..",
              "..kuuuuuuuuuuk..", "...kuuuuuuuuk...", "....kuuuuuuk....", ".....kkkkkk.....", "................", "................"],
 'flake': [".......w........", "....w..w..w.....", ".....w.w.w......", "..w...www...w...", "...w..wEw..w....",
           "....wwwEwww.....", ".w...wEEEw...w..", "wwwwwEEuEEwwwww.", ".w...wEEEw...w..", "....wwwEwww.....",
           "...w..wEw..w....", "..w...www...w...", ".....w.w.w......", "....w..w..w.....", ".......w........", "................"],
 'hat': ["................", "..............ww", ".............wEw", "...........rRww.", ".........rrrRk..",
         ".......rrrrrRk..", "......rrrrrrRk..", ".....rrrrrrrRk..", "....rrrrrrrrRk..", "...rrrrrrrrrrk..",
         "..wwwwwwwwwwwwk.", ".wEwEwEwEwEwEwwk", ".wwwwwwwwwwwwwwk", "..kkkkkkkkkkkkk.", "................", "................"],
 'cookie': ["................", ".....kkkkkk.....", "...kkBBBBBBkk...", "..kBBDBBBBDBBk..", ".kBBBBBBBBBBBBk.",
            ".kBDBBBBDBBBBBk.", "kBBBBBBBBBBDBBBk", "kBBBBDBBBBBBBBBk", "kBBBBBBBBDBBBBBk", ".kBDBBBBBBBBDBk.",
            ".kBBBBBDBBBBBBk.", "..kBBBBBBBBBBk..", "...kkBBBBBBkk...", ".....kkkkkk.....", "................", "................"],
 'reindeer': ["..b..b....b..b..", "..bb.b....b.bb..", "...bbb....bbb...", "....bb....bb....", ".....kbbbbk.....",
              "....kbbbbbbk....", "....kbwbbwbk....", "....kbkbbkbk....", ".....kbbbbk.....", ".....kbbbbk.....",
              "......kbbk......", "......krrk......", ".....krrwrk.....", "......krrk......", ".......kk.......", "................"],
 'santa': ["......rrrr......", ".....rrrrrrw....", "....rrrrrrrrww..", "...wwwwwwwwww...", "...ttttttttttt..",
           "...tkttttttkt...", "...ttttrrtttt...", "..wwttttttttww..", "..wwwwwwwwwwww..", "..wwwwwrrwwwww..",
           "...wwwwwwwwww...", "....wwwwwwww....", ".....wwwwww.....", "......wwww......", "................", "................"],
}
CAL_ORDER = ['star', 'tree', 'candle', 'bell', 'candycane', 'stocking', 'present', 'snowman', 'mitten', 'holly',
             'ginger', 'ornament', 'flake', 'hat', 'cookie', 'teddy', 'train', 'doll', 'robot', 'ball', 'sleigh',
             'reindeer', 'elf', 'santa']
