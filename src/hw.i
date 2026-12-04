; ---------------------------------------------------------------------------
; hw.i - Amiga hardware equates (OCS/ECS, 68000)
; ---------------------------------------------------------------------------
CUSTOM		equ	$dff000
DMACONR		equ	$002
VPOSR		equ	$004
VHPOSR		equ	$006
JOY0DAT		equ	$00a
JOY1DAT		equ	$00c
POTGOR		equ	$016
INTENAR		equ	$01c
INTREQR		equ	$01e
BLTCON0		equ	$040
BLTCON1		equ	$042
BLTAFWM		equ	$044
BLTALWM		equ	$046
BLTCPT		equ	$048
BLTBPT		equ	$04c
BLTAPT		equ	$050
BLTDPT		equ	$054
BLTSIZE		equ	$058
BLTCMOD		equ	$060
BLTBMOD		equ	$062
BLTAMOD		equ	$064
BLTDMOD		equ	$066
BLTADAT		equ	$074
COP1LC		equ	$080
COPJMP1		equ	$088
DIWSTRT		equ	$08e
DIWSTOP		equ	$090
DDFSTRT		equ	$092
DDFSTOP		equ	$094
DMACON		equ	$096
INTENA		equ	$09a
INTREQ		equ	$09c
ADKCON		equ	$09e
AUD0LC		equ	$0a0
BPL1PT		equ	$0e0
BPLCON0		equ	$100
BPLCON1		equ	$102
BPLCON2		equ	$104
BPL1MOD		equ	$108
BPL2MOD		equ	$10a
SPR0PT		equ	$120
SPR0POS		equ	$140
COLOR00		equ	$180

CIAA_PRA	equ	$bfe001
CIAA_SDR	equ	$bfec01
CIAA_ICR	equ	$bfed01
CIAA_CRA	equ	$bfee01

; screen layout (interleaved, 4 bitplanes)
PLROW		equ	40			; bytes per plane row
STRIDE		equ	160			; bytes per screen line (4 planes)
SCRSIZE		equ	STRIDE*256
SPRBUF		equ	1024			; bytes per sprite channel buffer

; raw key codes
K_ESC		equ	$45
K_SPACE		equ	$40
K_RETURN	equ	$44
K_ENTER		equ	$43
K_BS		equ	$41
K_P		equ	$19
K_M		equ	$37
K_N		equ	$36
K_D		equ	$22
K_F1		equ	$50
K_UP		equ	$4c
K_DOWN		equ	$4d
K_RIGHT		equ	$4e
K_LEFT		equ	$4f
K_CTRL		equ	$63
K_LALT		equ	$64
K_RALT		equ	$65
K_1		equ	$01
K_2		equ	$02
K_3		equ	$03

; joystick bits in joy / joynew
J_UP		equ	0
J_DOWN		equ	1
J_LEFT		equ	2
J_RIGHT		equ	3
J_FIRE		equ	4
