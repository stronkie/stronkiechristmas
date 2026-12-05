; ---------------------------------------------------------------------------
; loader.s - Santa Stronkie loading screen
; Shows the Christmas loading picture (32 colours), loads the game ("Santa")
; with its own hunk loader so it can show the percentage and a progress bar,
; then waits for a key / fire / mouse button ("PRESS A KEY TO GO ON") and
; starts the game. Created By Mark Stronks, Stronkie Soft (c) 2026
; vasmm68k_mot -m68000 -Fhunkexe -kick1hunks -nosym -o Loader loader.s
; ---------------------------------------------------------------------------
	include	"hw.i"

LP_STRIDE	equ	200			; 5 planes interleaved
BUFSIZE		equ	8192
MAXHUNKS	equ	32
TEXT_Y		equ	242			; the status line in the picture
BAR_X		equ	22			; progress bar: bytes 22..38, lines 243..250
BAR_W		equ	17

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
	bsr	make_copper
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
	; the fire flickers: a vertical blank server cycles the flame colours
	move.l	4.w,a6
	moveq	#5,d0				; INTB_VERTB
	lea	fireint,a1
	jsr	-168(a6)			; AddIntServer
	bsr	draw_status
	bsr	load_game
	tst.l	d0
	beq.s	.back
	move.w	#100,d0
	bsr	show_pct
	lea	t_press,a0
	bsr	status_text
	bsr	wait_key
	bsr	fire_off
	movem.l	d2-d7/a2-a6,-(sp)
	lea	nullarg(pc),a0
	moveq	#1,d0
	move.l	hunkaddr,a1
	jsr	(a1)				; the game (its unpacker first)
	movem.l	(sp)+,d2-d7/a2-a6
	bsr	free_hunks
.back	bsr	fire_off
	move.l	gfxbase,a6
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

; ---------------------------------------------------------------------------
; the flickering fire: colours 28-31 (the flame classes, hottest first) get a
; random shade from the fire table every 3 frames
fire_server:
	subq.w	#1,firecnt
	bpl.s	.x
	move.w	#2,firecnt
	bsr.s	fire_step
.x	moveq	#0,d0				; Z set: go on with the chain
	rts

fire_step:
	movem.l	d0-d2/a0-a1,-(sp)
	lea	cop_cols+28*4+2,a0
	lea	firetab,a1
	moveq	#0,d1				; class
.c	move.w	fireseed,d0			; xorshift
	move.w	d0,d2
	lsl.w	#7,d2
	eor.w	d2,d0
	move.w	d0,d2
	lsr.w	#8,d2
	lsr.w	#1,d2
	eor.w	d2,d0
	move.w	d0,d2
	lsl.w	#8,d2
	eor.w	d2,d0
	move.w	d0,fireseed
	and.w	#3,d0
	cmp.w	#3,d0
	bne.s	.r
	moveq	#1,d0
.r	add.w	d1,d0				; shade = class + 0..2
	add.w	d0,d0
	move.w	(a1,d0.w),(a0)
	addq.l	#4,a0
	addq.w	#1,d1
	cmp.w	#4,d1
	blo.s	.c
	movem.l	(sp)+,d0-d2/a0-a1
	rts

fire_off:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	tst.w	fireon
	beq.s	.x
	clr.w	fireon
	move.l	4.w,a6
	moveq	#5,d0
	lea	fireint,a1
	jsr	-174(a6)			; RemIntServer
.x	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

make_copper:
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
	lea	loadpic+LP_STRIDE*256,a0	; 32 colours after the planes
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
	rts

; ---------------------------------------------------------------------------
; the hunk loader: reads "Santa" in 8 KB blocks (percentage after each one),
; allocates the hunks like LoadSeg (size, next segment, data) and relocates.
; d0 = 1 ok, 0 failed
load_game:
	movem.l	d1-d7/a0-a6,-(sp)
	clr.w	nhunks
	move.l	dosbase,a6
	move.l	#gamename,d1
	move.l	#1005,d2			; MODE_OLDFILE
	jsr	-30(a6)				; Open
	move.l	d0,fh
	beq	.fail
	move.l	fh,d1
	moveq	#0,d2
	moveq	#1,d3				; OFFSET_END
	jsr	-66(a6)				; Seek
	move.l	fh,d1
	moveq	#0,d2
	moveq	#-1,d3				; OFFSET_BEGINNING
	jsr	-66(a6)				; returns the old position = size
	move.l	d0,fsize
	clr.l	floaded
	clr.l	bufleft
	bsr	get_long
	cmp.l	#$3f3,d0
	bne	.close
.name	bsr	get_long			; resident library names (none)
	tst.l	d0
	beq.s	.hn
	lsl.l	#2,d0
	bsr	skip_bytes
	bra.s	.name
.hn	bsr	get_long			; table size
	bsr	get_long			; first
	move.l	d0,d6
	bsr	get_long			; last
	sub.l	d6,d0
	addq.l	#1,d0
	cmp.l	#MAXHUNKS,d0
	bhi	.close
	move.w	d0,d3				; hunks in the file
	lea	hunkaddr,a3
	lea	hunkmem,a4
	sub.l	a2,a2				; previous segment
.al	bsr	get_long
	move.l	d0,d2
	and.l	#$3fffffff,d0
	lsl.l	#2,d0
	addq.l	#8,d0
	move.l	d0,d4				; bytes to allocate
	move.l	#$10001,d1			; MEMF_PUBLIC | MEMF_CLEAR
	btst	#30,d2
	beq.s	.nc
	move.l	#$10002,d1			; MEMF_CHIP | MEMF_CLEAR
.nc	move.l	4.w,a6
	move.l	d4,d0
	jsr	-198(a6)			; AllocMem
	tst.l	d0
	beq	.nomem
	move.l	d0,a0
	move.l	d4,(a0)				; size (for FreeMem)
	clr.l	4(a0)				; next segment
	move.l	a0,(a4)+
	lea	8(a0),a1
	move.l	a1,(a3)+			; data
	addq.w	#1,nhunks
	move.l	a2,d1				; link the previous segment to this one
	beq.s	.first
	lea	4(a0),a1
	move.l	a1,d0
	lsr.l	#2,d0
	move.l	d0,4(a2)
.first	move.l	a0,a2
	cmp.w	nhunks,d3
	bne.s	.al
	moveq	#0,d7				; current hunk
.ht	cmp.w	nhunks,d7
	bhs	.done
	bsr	get_long
	and.l	#$3fffffff,d0
	cmp.l	#$3e9,d0
	beq.s	.data
	cmp.l	#$3ea,d0
	beq.s	.data
	cmp.l	#$3eb,d0
	beq.s	.bss
	cmp.l	#$3ec,d0
	beq.s	.reloc
	cmp.l	#$3f2,d0
	beq	.end
	cmp.l	#$3f0,d0
	beq.s	.sym
	cmp.l	#$3f1,d0
	beq.s	.dbg
	bra	.close				; something we do not know
.data	bsr	get_long
	lsl.l	#2,d0
	move.w	d7,d1
	lsl.w	#2,d1
	lea	hunkaddr,a0
	move.l	(a0,d1.w),a0
	bsr	get_bytes
	bra.s	.ht
.bss	bsr	get_long			; (cleared by AllocMem)
	bra.s	.ht
.reloc	bsr	get_long			; number of offsets
	tst.l	d0
	beq.s	.ht
	move.l	d0,d5
	bsr	get_long			; target hunk
	lsl.w	#2,d0
	lea	hunkaddr,a0
	move.l	(a0,d0.w),d4			; its address
	move.w	d7,d1
	lsl.w	#2,d1
	move.l	(a0,d1.w),a1			; this hunk
	subq.l	#1,d5
.ro	bsr	get_long
	add.l	d4,(a1,d0.l)
	subq.l	#1,d5
	bpl.s	.ro
	bra.s	.reloc
.sym	bsr	get_long
	tst.l	d0
	beq	.ht
	addq.l	#1,d0
	lsl.l	#2,d0
	bsr	skip_bytes
	bra.s	.sym
.dbg	bsr	get_long
	lsl.l	#2,d0
	bsr	skip_bytes
	bra	.ht
.end	addq.w	#1,d7
	bra	.ht
.done	move.l	dosbase,a6
	move.l	fh,d1
	jsr	-36(a6)				; Close
	moveq	#1,d0
	bra.s	.x
.nomem	lea	t_nomem,a0
	bsr	status_text
	move.w	#250,d0
	bsr	wait_frames
.close	move.l	dosbase,a6
	move.l	fh,d1
	jsr	-36(a6)
	bsr	free_hunks
.fail	moveq	#0,d0
.x	movem.l	(sp)+,d1-d7/a0-a6
	rts

free_hunks:
	movem.l	d0-d1/d7/a0-a1/a6,-(sp)
	move.l	4.w,a6
	lea	hunkmem,a0
	move.w	nhunks,d7
	bra.s	.n
.l	move.l	(a0)+,a1
	move.l	(a1),d0
	move.l	a0,-(sp)
	jsr	-210(a6)			; FreeMem
	move.l	(sp)+,a0
.n	dbra	d7,.l
	clr.w	nhunks
	movem.l	(sp)+,d0-d1/d7/a0-a1/a6
	rts

; --- buffered reading
refill:
	movem.l	d0-d3/a0-a1/a6,-(sp)
	move.l	dosbase,a6
	move.l	fh,d1
	move.l	#buffer,d2
	move.l	#BUFSIZE,d3
	jsr	-42(a6)				; Read
	tst.l	d0
	bgt.s	.ok
	moveq	#0,d0
.ok	move.l	d0,bufleft
	move.l	#buffer,bufptr
	add.l	d0,floaded
	move.l	floaded,d0			; percentage = loaded*100/size
	lsr.l	#8,d0
	mulu.w	#100,d0
	move.l	fsize,d1
	lsr.l	#8,d1
	addq.l	#1,d1
	divu.w	d1,d0
	cmp.w	#99,d0
	bls.s	.p
	moveq	#99,d0
.p	bsr	show_pct
	movem.l	(sp)+,d0-d3/a0-a1/a6
	rts

get_long:
	movem.l	d1/a0,-(sp)
	moveq	#3,d1
.b	tst.l	bufleft
	bne.s	.h
	bsr	refill
	tst.l	bufleft
	beq.s	.eof
.h	move.l	bufptr,a0
	lsl.l	#8,d0
	move.b	(a0)+,d0
	move.l	a0,bufptr
	subq.l	#1,bufleft
	dbra	d1,.b
	movem.l	(sp)+,d1/a0
	rts
.eof	moveq	#0,d0
	movem.l	(sp)+,d1/a0
	rts

; read d0 bytes into a0
get_bytes:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	d0,d1
.l	tst.l	d1
	beq.s	.x
	tst.l	bufleft
	bne.s	.h
	bsr	refill
	tst.l	bufleft
	beq.s	.x
.h	move.l	bufptr,a1
	move.l	bufleft,d0
	cmp.l	d1,d0
	bls.s	.c
	move.l	d1,d0
.c	sub.l	d0,d1
	sub.l	d0,bufleft
	subq.l	#1,d0
.cp	move.b	(a1)+,(a0)+
	dbra	d0,.cp				; (at most 8 KB at a time)
	move.l	a1,bufptr
	bra.s	.l
.x	movem.l	(sp)+,d0-d1/a0-a1
	rts

skip_bytes:
	movem.l	d0-d1,-(sp)
	move.l	d0,d1
	subq.l	#1,d1
	bmi.s	.x
.l	bsr	get_byte
	subq.l	#1,d1
	bpl.s	.l
.x	movem.l	(sp)+,d0-d1
	rts
get_byte:
	tst.l	bufleft
	bne.s	.h
	bsr	refill
	tst.l	bufleft
	beq.s	.x
.h	addq.l	#1,bufptr
	subq.l	#1,bufleft
.x	rts

; ---------------------------------------------------------------------------
; status line: "LOADING...  45%" and the bar
show_pct:
	movem.l	d0-d5/a0-a1,-(sp)
	cmp.w	lastpct,d0
	beq	.x
	move.w	d0,lastpct
	lea	t_loadpct,a0
	moveq	#0,d1
	move.w	d0,d1
	divu.w	#100,d1
	move.b	#' ',(a0)
	tst.w	d1
	beq.s	.h
	add.b	#'0',d1
	move.b	d1,(a0)
.h	clr.w	d1
	swap	d1
	divu.w	#10,d1
	add.b	#'0',d1
	cmp.b	#'0',d1
	bne.s	.t
	cmp.b	#' ',(a0)
	bne.s	.t
	move.b	#' ',d1
.t	move.b	d1,1(a0)
	swap	d1
	add.b	#'0',d1
	move.b	d1,2(a0)
	lea	t_loading,a0
	bsr	status_text
	mulu.w	#BAR_W*8,d0
	divu.w	#100,d0				; pixels filled
	lea	loadpic+243*LP_STRIDE+BAR_X,a0
	moveq	#7,d2				; 8 lines
.ln	move.l	a0,a1
	move.w	d0,d1
	moveq	#BAR_W-1,d3
.by	move.b	#$ff,d4				; gold = colour 4 (plane 2)
	cmp.w	#8,d1
	bge.s	.full
	tst.w	d1
	ble.s	.empty
	move.w	d1,d5
	move.b	#$ff,d4
	lsr.b	d5,d4
	not.b	d4
	bra.s	.full
.empty	moveq	#0,d4
.full	clr.b	(a1)
	clr.b	40(a1)
	move.b	d4,80(a1)
	clr.b	120(a1)
	clr.b	160(a1)
	addq.l	#1,a1
	subq.w	#8,d1
	dbra	d3,.by
	lea	LP_STRIDE(a0),a0
	dbra	d2,.ln
.x	movem.l	(sp)+,d0-d5/a0-a1
	rts

draw_status:
	move.w	#-1,lastpct
	moveq	#0,d0
	bra	show_pct

; text a0 at column 1 of the status line (white on dark, 20 letters)
status_text:
	movem.l	d0-d7/a0-a3,-(sp)
	lea	loadpic+TEXT_Y*LP_STRIDE+1,a2
	moveq	#20,d7
.ch	moveq	#0,d0
	move.b	(a0),d0
	beq.s	.sp
	addq.l	#1,a0
	bra.s	.g
.sp	moveq	#' ',d0
.g	sub.w	#32,d0
	bmi.s	.blank
	cmp.w	#64,d0
	blo.s	.ok
.blank	moveq	#0,d0
.ok	lsl.w	#3,d0
	lea	font8,a1
	add.w	d0,a1
	move.l	a2,a3
	moveq	#7,d6
.r	move.b	(a1)+,(a3)			; colour 1 = white: plane 0 only
	clr.b	40(a3)
	clr.b	80(a3)
	clr.b	120(a3)
	clr.b	160(a3)
	lea	LP_STRIDE(a3),a3
	dbra	d6,.r
	addq.l	#1,a2
	subq.w	#1,d7
	bne.s	.ch
	movem.l	(sp)+,d0-d7/a0-a3
	rts

wait_frames:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	gfxbase,a6
	move.w	d0,-(sp)
.l	jsr	-270(a6)			; WaitTOF
	subq.w	#1,(sp)
	bne.s	.l
	addq.l	#2,sp
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; wait for a key, the fire button or the mouse button (keyboard read
; directly from the CIA with interrupts off)
wait_key:
	movem.l	d0-d2/a6,-(sp)
	move.l	4.w,a6
	jsr	-120(a6)			; Disable
	tst.b	CIAA_ICR			; forget old events
.l	move.l	CUSTOM+VPOSR,d0			; a new frame: the fire flickers on
	and.l	#$1ff00,d0
	cmp.l	#$12c00,d0
	bne.s	.nf
	tst.w	firelast
	bne.s	.nf2
	move.w	#1,firelast
	subq.w	#1,firecnt
	bpl.s	.nf2
	move.w	#2,firecnt
	bsr	fire_step
	bra.s	.nf2
.nf	clr.w	firelast
.nf2	btst	#7,CIAA_PRA			; fire (port 2)
	beq.s	.rel
	btst	#6,CIAA_PRA			; left mouse button
	beq.s	.rel
	move.b	CIAA_ICR,d0
	btst	#3,d0
	beq.s	.l
	move.b	CIAA_SDR,d1
	bsr	.hs
	not.b	d1
	ror.b	#1,d1
	tst.b	d1				; a key going down?
	bmi.s	.l
	bra.s	.done
.rel	btst	#7,CIAA_PRA			; wait until fire / mouse are let go
	beq.s	.rel
	btst	#6,CIAA_PRA
	beq.s	.rel
	bra.s	.out
.done	move.w	#60,d2				; and the key's key-up (or a second)
.u	move.b	CIAA_ICR,d0
	btst	#3,d0
	beq.s	.nu
	move.b	CIAA_SDR,d1
	bsr	.hs
	bra.s	.out
.nu	move.l	CUSTOM+VPOSR,d0
	and.l	#$1ff00,d0
	cmp.l	#$12c00,d0
	bne.s	.u
.w	move.l	CUSTOM+VPOSR,d0
	and.l	#$1ff00,d0
	cmp.l	#$12c00,d0
	beq.s	.w
	dbra	d2,.u
.out	jsr	-126(a6)			; Enable
	movem.l	(sp)+,d0-d2/a6
	rts
.hs	or.b	#$40,CIAA_CRA			; keyboard handshake (85 microseconds)
	moveq	#3,d0
.h1	move.b	CUSTOM+VHPOSR,d2
.h2	cmp.b	CUSTOM+VHPOSR,d2
	beq.s	.h2
	dbra	d0,.h1
	and.b	#$bf,CIAA_CRA
	rts

dosname	dc.b	"dos.library",0
gfxname	dc.b	"graphics.library",0
gamename dc.b	"Santa",0
nullarg	dc.b	10,0
t_loading	dc.b	"LOADING... "
t_loadpct	dc.b	"  0%",0
t_press		dc.b	"PRESS A KEY TO GO ON",0
t_nomem		dc.b	"NOT ENOUGH CHIP RAM!",0
	dc.b	"$VER: Santa Stronkie Loader 0.96 (05.12.2026) Stronkie Soft",0
firename	dc.b	"Santa fire",0
	even
fireint	dc.l	0,0
	dc.b	2,0				; NT_INTERRUPT, priority
	dc.l	firename
	dc.l	0				; is_Data
	dc.l	fire_server			; is_Code
firetab	dc.w	$ffd,$fe7,$fc3,$f81,$d40,$a20
fireseed dc.w	$1234
firecnt	dc.w	0
fireon	dc.w	1
firelast dc.w	0
	even

	section	vars,bss
dosbase	ds.l	1
gfxbase	ds.l	1
oldview	ds.l	1
fh	ds.l	1
fsize	ds.l	1
floaded	ds.l	1
bufptr	ds.l	1
bufleft	ds.l	1
nhunks	ds.w	1
lastpct	ds.w	1
hunkaddr ds.l	MAXHUNKS
hunkmem	ds.l	MAXHUNKS
buffer	ds.b	BUFSIZE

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

	section	fontdata,data
font8	incbin	"../build/font.bin"
