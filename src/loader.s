; ---------------------------------------------------------------------------
; loader.s - Santa Stronkie loading screen: shows the Christmas loading
; picture (32 colours) while the game ("Santa") loads, then starts it.
; Created By Mark Stronks, Stronkie Soft (c) 2026
; vasmm68k_mot -m68000 -Fhunkexe -kick1hunks -nosym -o Loader loader.s
; ---------------------------------------------------------------------------
	include	"hw.i"

	section	code,code
start:	move.l	4.w,a6
	lea	dosname(pc),a1
	moveq	#0,d0
	jsr	-552(a6)			; OpenLibrary
	move.l	d0,dosbase
	beq	.x
	lea	gfxname(pc),a1
	moveq	#0,d0
	jsr	-552(a6)
	move.l	d0,gfxbase
	beq	.closedos
	; build the copper list
	lea	copper,a0
	move.l	#loadpic,d0
	lea	cop_planes,a1
	moveq	#4,d1
.p	swap	d0
	move.w	d0,2(a1)
	swap	d0
	move.w	d0,6(a1)
	addq.l	#8,a1
	add.l	#40,d0
	dbra	d1,.p
	lea	loadpic+200*256,a0		; 32 colours after the planes
	lea	cop_cols,a1
	move.w	#COLOR00,d0
	moveq	#31,d1
.c	move.w	d0,(a1)+
	move.w	(a0)+,(a1)+
	addq.w	#2,d0
	dbra	d1,.c
	move.l	#nullspr,d0
	lea	cop_spr,a1
	moveq	#7,d1
	move.w	#SPR0PT,d2
.s	move.w	d2,(a1)
	addq.w	#2,d2
	move.w	d2,4(a1)
	addq.w	#2,d2
	swap	d0
	move.w	d0,2(a1)
	swap	d0
	move.w	d0,6(a1)
	addq.l	#8,a1
	dbra	d1,.s
	; show it
	move.l	gfxbase,a6
	move.l	34(a6),oldview
	sub.l	a1,a1
	jsr	-222(a6)			; LoadView(0)
	jsr	-270(a6)			; WaitTOF
	jsr	-270(a6)
	lea	CUSTOM,a5
	move.l	#copper,COP1LC(a5)
	move.w	#$8380,DMACON(a5)		; bitplanes + copper on
	move.w	#$0020,DMACON(a5)		; no sprites (mouse pointer)
	; load the game while the picture is shown
	move.l	dosbase,a6
	move.l	#gamename,d1
	jsr	-150(a6)			; LoadSeg
	move.l	d0,seglist
	beq.s	.back
	lsl.l	#2,d0
	move.l	d0,a0
	movem.l	d2-d7/a2-a6,-(sp)
	lea	nullarg(pc),a0
	moveq	#1,d0
	move.l	seglist,a1
	add.l	a1,a1
	add.l	a1,a1
	jsr	4(a1)				; run the game
	movem.l	(sp)+,d2-d7/a2-a6
	move.l	dosbase,a6
	move.l	seglist,d1
	jsr	-156(a6)			; UnLoadSeg
.back	move.l	gfxbase,a6
	move.l	oldview,a1
	jsr	-222(a6)			; LoadView(old)
	jsr	-270(a6)
	move.l	38(a6),CUSTOM+COP1LC
	move.l	4.w,a6
	move.l	gfxbase,a1
	jsr	-414(a6)			; CloseLibrary
.closedos
	move.l	4.w,a6
	move.l	dosbase,a1
	jsr	-414(a6)
.x	moveq	#0,d0
	rts

dosname	dc.b	"dos.library",0
gfxname	dc.b	"graphics.library",0
gamename dc.b	"Santa",0
nullarg	dc.b	10,0
	dc.b	"$VER: Santa Stronkie Loader 0.9 (04.12.2026) Stronkie Soft",0
	even

	section	vars,bss
dosbase	ds.l	1
gfxbase	ds.l	1
oldview	ds.l	1
seglist	ds.l	1

	section	chip,data_c
copper:	dc.w	DIWSTRT,$2c81,DIWSTOP,$2cc1,DDFSTRT,$0038,DDFSTOP,$00d0
	dc.w	BPLCON0,$5200,BPLCON1,0,BPLCON2,$0024
	dc.w	BPL1MOD,160,BPL2MOD,160
cop_spr:
	rept	8
	dc.w	0,0,0,0
	endr
cop_planes:
	dc.w	BPL1PT,0,BPL1PT+2,0,BPL1PT+4,0,BPL1PT+6,0,BPL1PT+8,0
	dc.w	BPL1PT+10,0,BPL1PT+12,0,BPL1PT+14,0,BPL1PT+16,0,BPL1PT+18,0
cop_cols:
	ds.w	64
	dc.l	$fffffffe
nullspr	dc.l	0,0
loadpic	incbin	"../build/loading.bin"
