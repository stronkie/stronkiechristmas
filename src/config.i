; ===========================================================================
;  SANTA STRONKIE - ELF RESCUE      CONFIG / TUNABLES
;  Change the numbers here and rebuild (tools/build.sh).
;  Level data (recipes, children files, streets) is in src/levels.s
; ===========================================================================

VERSION_STR	macro
		dc.b	"V0.96"
		endm
VERSION_DATE	macro
		dc.b	"05.12.2026"
		endm

; --- general -----------------------------------------------------------------
LIVES		equ	3		; lives at the start of a game
MAX_LIVES	equ	5		; extra lives never go above this
HISCORE_COUNT	equ	8		; entries in the high score table (RAM only)
MUSIC_VOLUME	equ	40		; music master volume 0..64 (effects play at 64)
WIND_VOLUME	equ	10		; wind sound volume 0..64
BELLS_VOLUME	equ	22		; sleigh bells (Act 3 and the sleigh scenes) 0..64
SNOW_FLAKES	equ	22		; snow flakes per sprite channel (2 channels)

; --- ACT 1: toy workshop (levels in levels.s: act1_levels) ----------------------
ACT1_LEVELS	equ	5		; how many workshop levels are played
TOY_POINTS	equ	100		; points for a finished toy
PART_POINTS	equ	10		; points for a correct part on the bench
WRONG_TIME	equ	5		; seconds lost for a wrong part in a timed level
BELT_GAP	equ	40		; pixels between parts on a belt
REPAIR_HITS	equ	6		; fire presses to repair the broken machine
TIME_BONUS	equ	10		; points per second left on the clock

; --- ACT 2: naughty or nice (children in levels.s: act2_children) ---------------
ACT2_LEVELS	equ	2		; days at the desk
CHILDREN_COUNT	equ	10		; children per day
PASS_CORRECT	equ	7		; correct stamps needed to pass a day
MAX_MISTAKES	equ	3		; this many mistakes = the day is failed (retry)
CHILD_TIME1	equ	20		; seconds per child on day 1
CHILD_TIME2	equ	12		; seconds per child on day 2
STAMP_POINTS	equ	100		; points for a correct stamp
SPEED_BONUS	equ	5		; points per second left on a correct stamp

; --- ACT 3: gift chase (streets in levels.s: act3_streets) ----------------------
ACT3_LEVELS	equ	3		; streets
GIFT_POINTS	equ	250		; points for a delivered present
CATCH_POINTS	equ	50		; points for catching a falling present
START_GIFTS	equ	3		; presents in the elf's sack at the start of a street
MAX_GIFTS	equ	9		; most presents the sack can hold
SCROLL_SPEED	equ	26		; normal scroll speed in 1/16 pixel per frame (x2 holding UP, /2 DOWN)
WRONG_HOUSE_LIFE equ	1		; 1 = a window / house without stocking costs a life (from street 2 on)
HINT_STREETS	equ	2		; streets with the "THROW NOW" hints (1-2)
FORGIVE_LEVELS	equ	2		; Act 1 levels where a wrong part only costs time/nothing (1-2)
ELF_SPEED	equ	3		; Act 1: elf walking speed (pixels per frame)
A1_GUIDE_LEVELS	equ	3		; Act 1 levels where the Star shows the way + hints (0-5)

; --- Christmas feeling (V0.96) -----------------------------------------------------
EVE_FRAMES_PER_MIN equ	250		; Christmas Eve clock: frames of play per clock minute (6 PM .. midnight)
EVE_BONUS_PER_MIN equ	20		; points for every minute left before midnight at the end
COOKIE_POINTS	equ	300		; Act 3: a plate of milk and cookies
COOKIE_LIFE_EVERY equ	3		; every 3rd plate in a street is also an extra life
NOSE_TIME	equ	50*8		; Act 3: Rudolph's red nose lights up the street (frames)
NOSE_POINTS	equ	500		; points for grabbing Rudolph's nose
PILE_STEP	equ	50*15		; Act 1: a new layer of snow on the sills every ... frames
PILE_MAX	equ	3		; most layers of snow on a sill
CAL_DOORS_PER_LEVEL equ	2		; Advent calendar doors opened per finished level (the end opens the rest)

; --- extra life every ... points --------------------------------------------------
EXTRA_LIFE	equ	10000
