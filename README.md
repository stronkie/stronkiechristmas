# SANTA STRONKIE - ELF RESCUE (Amiga 500)

Created By Mark Stronks, Stronkie Soft (c) 2026 - **V0.95** (needs testing on real hardware)

A Christmas game for the Amiga 500 in 68000 assembly: a magical Star wakes a little elf, who makes the toys
(Act 1), checks the Naughty or Nice list (Act 2) and chases Santa Stronkie through the town to deliver the
presents that fall out of the sleigh (Act 3, a vertical Paperboy-style scroller). Story scenes use Mark's 8 pictures
(picture at the top, the text scrolls up underneath, with falling snow, twinkling lights and the Star).

## Files

| File | What |
|---|---|
| `SantaStronkie_V0.95.adf` | the game disk: Stronkie Soft boot intro, Christmas loading screen, game, hard disk installer |
| `SantaStronkie_V0.95_Demo.adf` | free demo: Act 1 levels 1-2, Act 2 day 1 (5 children), Act 3 street 1 |
| `SantaStronkie_V0.95_WHDLoad.lha/.zip` | WHDLoad version (own slave, no Kickstart image needed) |
| `SantaStronkie_V0.95_harddrive.zip` | drawer for a hard disk / CF card |
| `print/` | manual (A5), fold-up box (A3), disk labels (A4) |

## Requirements
Amiga 500, **68000 only**, OCS/ECS, Kickstart 1.3 - 3.1, **1 MB chip RAM** (8372A Agnus; no fast RAM needed),
joystick in port 2, runs from one 880 KB floppy. 320x256 PAL, 50 Hz.

## Controls
Joystick port 2 or cursor keys + SPACE. **P** pause, **F1** help, **M** music on/off, **ESC** back to the title.
Act 1: left/right walk, fire grab / put on bench / throw away, up jump. Act 2: LEFT naughty, RIGHT nice,
UP Big Book, DOWN next. Act 3: left/right steer, up faster, down slower, fire throw.
Developer mode: **CTRL + ALT + D** on the title (DEV), then 1/2/3 = start an act, N = skip a level.

## Project layout
```
src/main.s        start, stage flow (story -> act -> password), score, lives, all variables (BSS)
src/config.i      ALL TUNABLES: LIVES, TOY_POINTS, CHILDREN_COUNT, PASS_CORRECT, CHILD_TIME1/2, timers, speeds...
src/levels.s      LEVEL DATA: toy recipes + Act 1 levels (orders, belt speed, timer, junk, broken belt),
                  20 children files (Act 2), 3 streets (Act 3 block lists), passwords
src/system.s      take over / give back the OS, level 2 (keyboard) + level 3 (VBL) interrupts, joystick, random
src/gfx.s         copper list builder (rebuilt every frame, double buffered), blitter bobs with restore,
                  multiplexed attached sprites, falling snow on sprites 6+7, 8x8 + 16x16 text, palette fades
src/music.s       ProTracker player (channels 1+2), sound effects (channel 3), wind loop (channel 4)
src/screens.s     title, story scenes, text pages: password, high scores, help, pause, game over, win, demo end
src/act1.s act2.s act3.s   the three acts
src/loader.s      loading screen (32 colours) that LoadSegs the game
src/install.s     hard disk installer (on the game disk)    src/whdload.s  WHDLoad slave
tools/make_assets.py  pictures -> Amiga data (palettes, bitplanes, bobs, sprites, street blocks)
tools/art_sprites.py  the pixel art of the sprites, parts and toys (edit here!)
tools/make_music.py   the Christmas module (carols written as notes) + sound effects
tools/font8.py        the 8x8 font          tools/make_print.py  print kit
tools/build.sh        everything -> build/   tools/htest.sh  68000 test harness (1 MB chip)  tools/emutest.py  vAmigaWeb test
art/source/           Mark's 8 pictures (story, title, loading screen, style of the acts)
```

## Memory map (1 MB chip, everything in chip)
| Part | Size | Budget |
|---|---|---|
| Code (all game code) | ~23 KB | < 250 KB |
| Graphics (9 story pictures 4 planes 320x176, title, act screens, street blocks + lit window patches, calendar pictures, sprites, bobs, font) | 445 KB | < 400 KB (V0.96: 45 KB over, see below) |
| Sound (module 40 KB + effects 57 KB + wind 8 KB + sleigh bells 4 KB) | 107 KB | < 120 KB (music + SFX 97 KB < 100 KB) |
| Level data + texts | ~8 KB | < 100 KB |
| Buffers (BSS): 3 screens / street ring 120 KB, text page 20 KB, story text 25 KB, 2 copper lists 16 KB, sprite buffers 16 KB | ~200 KB | |
| Loading picture (in the Loader, freed when the game runs) | 50 KB | |

Total in chip RAM when the game runs: 787 KB (V0.95: 719 KB) + the Loader (~60 KB). The V0.96 extras (Christmas
morning picture 28 KB, calendar pictures 12 KB, carols) push the graphics 45 KB over the original 400 KB budget.

Act 1: 2 screens + clean background (double buffered bobs). Act 3: 448-line street ring (2 x 224, hardware
scroll by moving the bitplane pointers), 40-line sky band (Santa's sleigh as a bob), 32-line HUD band (copper splits).

## Graphics
- Screens: 320 x 256, **4 bitplanes interleaved** (16 colours) + **16 sprite colours** (attached sprite pairs) = 32 on screen.
  Copper splits change the palette per band (story picture / text, desk, sky / street / HUD), sky gradients on colour 0.
- Sprites (16 wide, attached = 15 colours): elf 16x24 (stand, walk 4, carry 3, throw 2, jump 2, left/right),
  elf on sled 16x24 (2 + throw left/right), presents 16x10 (4 colours), Star 16x16 (2 frames), sparkle, snow.
  Pairs: 0 = player, 1 = falling presents / Star, 2 = thrown presents / sparkle, sprites 6+7 = snow (multiplexed).
- Bobs (Act 1, 16x16): parts block, wheel, stick, red/blue/yellow paint, spring, gear, buttons, coal;
  toys teddy, train, doll, robot, ball, sleigh; sparkle, smoke. Street icons: stocking, present, snowman, ice, glass.
- Street blocks 96x96: 3 houses (left + mirrored right, from picture 7), 2 gardens; road 128x64.
- Palettes ($RGB):
- **Sprites (colours 16-31, shared by everything; 29-31 = snow)**: `$000 $112 $FFF $FC9 $D86 $4D3 $191 $051 $F33 $A11 $FD3 $A62 $55E $FFF $BDF $88B`
- **Act 1 workshop (0-15)**: `$211 $000 $FFF $432 $753 $A75 $DB8 $E32 $911 $3A3 $163 $36D $FD3 $888 $CCC $F92`
- **Act 2 desk (0-15, below picture 5)**: `$112 $000 $FFF $FEB $CB8 $642 $853 $321 $D22 $2A3 $822 $FC3 $777 $239 $FB8 $AAA`
- **Act 3 street (0-15, 15 = glowing stocking, cycled)**: `$112 $FFF $E22 $FD4 $2A3 $BDF $DDE $000 $753 $568 $99B $EA5 $343 $222 $ABD $F92`
- **Act 3 sky band (0-15)**: `$014 $FFF $E22 $FD4 $B63 $211 $522 $BCF $012 $C63 $000 $346 $889 $026 $853 $DDC`
- **Act 3 HUD band (0-15)**: `$112 $000 $FFF $FEA $FD3 $BE4 $E33 $532 $853 $321 $4C4 $C84 $666 $AAA $36D $F92`
- **Title band (0-15)**: `$000 $FFF $FD3 $E33 $4D4 $9BF $112 $18B $2CE $D90 $F9C $FD2 $888 $888 $888 $888`
- **Story picture 1 (0-15)**: `$113 $FFF $024 $EB5 $EEC $458 $389 $257 $012 $77A $887 $554 $235 $953 $AAB $521`
- **Story picture 2 (0-15)**: `$113 $FFF $632 $246 $78A $433 $943 $ABD $D96 $469 $124 $EDA $654 $111 $322 $A75`
- **Story picture 3 (0-15)**: `$113 $FFF $001 $57A $DDD $013 $9AC $953 $EC7 $235 $C85 $457 $372 $777 $632 $321`
- **Story picture 4 (0-15)**: `$113 $FFF $842 $233 $358 $DCB $111 $C32 $68B $C84 $EA6 $554 $321 $987 $A63 $631`
- **Story picture 5 (0-15)**: `$113 $FFF $111 $CA8 $EDB $9AC $853 $123 $B74 $579 $554 $321 $632 $373 $876 $137`
- **Story picture 6 (0-15)**: `$113 $FFF $DEE $321 $357 $135 $A63 $112 $DA7 $47A $ABC $678 $024 $742 $79B $C21`
- **Story picture 7 (0-15)**: `$113 $FFF $111 $027 $643 $9BD $568 $68B $DA5 $123 $025 $322 $A53 $013 $DDD $346`
- **Story picture 8 (0-15)**: `$113 $FFF $E22 $2A2 $68A $125 $382 $532 $853 $DB8 $358 $CDD $B85 $9AC $112 $C32`
- **Title picture (picture 8 + logo)**: `$113 $FFF $E22 $2A2 $68A $125 $382 $532 $853 $DB8 $358 $CDD $B85 $9AC $112 $C32`

## Music
ProTracker module, 2 music channels (1+2), effects on 3, wind on 4. Songs: Jingle Bells (title),
Silent Night (story), We Wish You a Merry Christmas (Act 1), Deck the Halls (Act 2), God Rest Ye Merry
Gentlemen (Act 3), Joy to the World (ending / high scores), a short game over tune. All public domain carols.

## Build
```
. /home/claude/amiga-toolkit/setup.sh        # vasm + packer (toolkit: stronkie/empty-amiga-game)
sh tools/build.sh                            # assets, music, game, demo, loader, installer, WHDLoad, ADFs + intro
QUICK=1 NOASSETS=1 sh tools/build.sh         # just the game ADF for testing
python3 tools/make_print.py 0.9              # print kit
```
Tools: vasm (vasmm68k_mot -m68000), Python 3 + Pillow + numpy + scipy (pictures/music), reportlab (print kit).
Change a picture: put it in art/source and run the build. Draw sprites: edit tools/art_sprites.py (letters = colours).

## Testing
- `tools/htest.sh script.txt` runs the game in the 68000 harness (1 MB chip, interrupts) and saves screenshots.
- `tools/emutest.py` boots the ADF in vAmigaWeb (68000, chip RAM only, AROS ROM).
- WinUAE / FS-UAE: A500, 68000, **1 MB chip RAM** (or 512 KB chip + 512 KB "slow" is NOT enough), Kickstart 1.3 or 3.1,
  OCS/ECS, joystick port 2. Note: the free AROS ROM uses too much memory for a 1 MB chip machine (the loader says
  "not enough memory" there); with a real Kickstart it fits.

## TODO for Mark
- Test on the real A500 (1 MB chip), the ACA500 and WinUAE; check that the music sounds right (the carols are
  written as notes in tools/make_music.py - change a note there if one is off).
- Tune: belt speeds and timers (levels.s), children / pass marks (config.i), street lengths, number of presents and
  houses needed (levels.s), scroll speed (config.i).
- Art you may want to redraw: the elf and the parts/toys are simple 16x16 pixel art (tools/art_sprites.py); the
  street houses are cut out of picture 7; the Act 1 back wall is a darkened picture 4.
- Placeholders: sound effects are synthesized (tools/make_music.py); the Act 2 inspector is the elf in picture 5
  (the little elf next to the speech line is a sprite).
- Act 3: "dark houses" are not drawn darker; houses without a stocking simply want no present.

## On itch
V0.96 published on 05.12.2026 (paid full game + WHDLoad + hard drive zip, free demo, manual, box, labels;
devlog "Santa Stronkie V0.96 - a real Christmas feeling"). On the beta CF card since 05.12.2026.

## Changelog
- **V0.96** (05.12.2026): Christmas feeling - ho ho ho + sleigh bells loop (Act 3, sleigh scenes), Christmas sound
  effects (wood tock, chime, chimney pop, munch, nose), 4 more carols (one per act and scene), chasing lights
  (workshop garland via the copper, street houses via colours 12-14), snow piling up in Act 1, chimney smoke
  (sprite pair 2, sorted with the thrown presents) and breath clouds, dark windows that light up on delivery
  (window patches), Advent calendar screen (src/xmas.s), the Star in the corner of every act, Christmas Eve clock +
  midnight bonus, milk + cookies and Rudolph's nose in the streets, new letters, Christmas morning finale (picture 9,
  drawn in tools/make_room.py) with the credits, Christmas Eve/Day title secret (dos DateStamp), loading screen room
  with a fire cycled by a VBL interrupt server, print kit with wrapping paper + gift tag. Memory: 787 KB in chip.
- **V0.95** (04.12.2026): faster movement everywhere, title cursor keys fixed, faster/livelier music with
  sleigh bells, loading screen with percentage + bar + PRESS A KEY (own hunk loader in src/loader.s),
  HOW TO PLAY page before every act, Star guide + hint line in Act 1 (levels 1-3), forgiving Act 1 levels 1-2,
  inspector hints in Act 2, auto-aim + THROW NOW! hints in Act 3 (streets 1-2), no lost life for windows in street 1.
- **V0.9** (04.12.2026): first complete version - title, loading screen, story scenes from Mark's pictures,
  3 acts / 10 levels, passwords, high scores, pause, help, game over / win screens, demo, installer, WHDLoad.
