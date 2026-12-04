; ---------------------------------------------------------------------------
; system.s - take over / give back the machine, interrupts, keyboard,
;            joystick, frame sync, random numbers
; ---------------------------------------------------------------------------

	section	code,code

; --- take over the system (called once at start) ---------------------------
sys_takeover:
	move.l	4.w,a6
	lea	gfxname,a1
	moveq	#0,d0
	jsr	-552(a6)			; OpenLibrary
	move.l	d0,gfxbase
	beq	.fail
	move.l	d0,a6
	move.l	34(a6),oldview
	move.l	38(a6),oldcop
	jsr	-456(a6)			; OwnBlitter
	jsr	-228(a6)			; WaitBlit
	sub.l	a1,a1
	jsr	-222(a6)			; LoadView(0)
	jsr	-270(a6)			; WaitTOF
	jsr	-270(a6)
	move.l	4.w,a6
	jsr	-132(a6)			; Forbid
	lea	CUSTOM,a5
	move.w	INTENAR(a5),oldint
	move.w	DMACONR(a5),olddma
	move.w	$010(a5),oldadk
	move.w	#$7fff,INTENA(a5)
	move.w	#$7fff,INTREQ(a5)
	move.w	#$7fff,INTREQ(a5)
	bsr	sys_waitvb
	move.w	#$7fff,DMACON(a5)
	move.w	#$00ff,ADKCON(a5)		; no audio modulation
	; own interrupt vectors (68000: vector base is 0)
	move.l	$68.w,oldlev2
	move.l	$6c.w,oldlev3
	move.l	#lev2_int,$68.w
	move.l	#lev3_int,$6c.w
	; keyboard: CIA-A serial port interrupt on
	move.b	#$7f,CIAA_ICR
	move.b	#$88,CIAA_ICR			; SP interrupt on
	tst.b	CIAA_ICR
	move.l	#nullcop,COP1LC(a5)
	move.w	d0,COPJMP1(a5)
	move.w	#$83e0,DMACON(a5)		; master, bitplanes, copper, blitter, sprites
	move.w	#$c028,INTENA(a5)		; master, vertb, ports
	moveq	#1,d0
	rts
.fail	moveq	#0,d0
	rts

; --- give the system back ----------------------------------------------------
sys_restore:
	lea	CUSTOM,a5
	bsr	mt_stop
	bsr	sys_waitvb
	move.w	#$7fff,INTENA(a5)
	move.w	#$7fff,INTREQ(a5)
	move.w	#$7fff,DMACON(a5)
	move.l	oldlev2,$68.w
	move.l	oldlev3,$6c.w
	move.l	oldcop,COP1LC(a5)
	move.w	d0,COPJMP1(a5)
	move.w	#$7fff,ADKCON(a5)
	move.w	oldadk,d0
	or.w	#$8000,d0
	move.w	d0,ADKCON(a5)
	move.w	olddma,d0
	or.w	#$8000,d0
	move.w	d0,DMACON(a5)
	move.b	#$9b,CIAA_ICR			; OS keyboard/timer interrupts back
	move.w	oldint,d0
	or.w	#$c000,d0
	move.w	d0,INTENA(a5)
	move.l	gfxbase,a6
	move.l	oldview,a1
	jsr	-222(a6)			; LoadView
	jsr	-270(a6)
	jsr	-270(a6)
	jsr	-462(a6)			; DisownBlitter
	move.l	4.w,a6
	jsr	-138(a6)			; Permit
	move.l	gfxbase,a1
	jsr	-414(a6)			; CloseLibrary
	rts

; wait for raster line 300 (bottom border)
sys_waitvb:
.w	move.l	VPOSR(a5),d0
	and.l	#$1ff00,d0
	cmp.l	#300<<8,d0
	bne.s	.w
	rts

; wait until raster line d0 (0..311) has been reached
wait_line:
	lsl.l	#8,d0
.w	move.l	VPOSR(a5),d1
	and.l	#$1ff00,d1
	cmp.l	d0,d1
	blo.s	.w
	rts

; --- level 3: vertical blank -------------------------------------------------
lev3_int:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a5
	move.w	INTREQR(a5),d0
	btst	#5,d0
	beq	.nov
	addq.l	#1,vbcount
	tst.w	music_on
	beq.s	.nomus
	tst.w	mt_playing
	beq.s	.nomus
	bsr	mt_music
.nomus	bsr	sfx_vbl
	bsr	read_joy
.nov	move.w	#$0070,INTREQ(a5)
	move.w	#$0070,INTREQ(a5)
	movem.l	(sp)+,d0-d7/a0-a6
	rte

; --- level 2: keyboard (CIA-A serial port) ----------------------------------------
lev2_int:
	movem.l	d0-d2/a0,-(sp)
	move.b	CIAA_ICR,d0			; clears the CIA interrupt
	btst	#3,d0
	beq	.done
	move.b	CIAA_SDR,d0
	or.b	#$40,CIAA_CRA			; handshake: SP output low
	not.b	d0
	ror.b	#1,d0				; d0 = raw key code, bit 7 = released
	moveq	#0,d1
	move.b	d0,d1
	and.w	#$7f,d1
	lea	keymap,a0
	tst.b	d0
	bmi.s	.up
	tst.b	(a0,d1.w)
	bne.s	.held
	move.b	d1,lastkey			; a new key press
	addq.b	#1,lastkey+1
.held	move.b	#1,(a0,d1.w)
	bra.s	.hs
.up	clr.b	(a0,d1.w)
.hs	; keep the handshake low for at least 85 microseconds (3 raster lines)
	moveq	#3,d2
.l	move.b	CUSTOM+VHPOSR,d1
.l2	cmp.b	CUSTOM+VHPOSR,d1
	beq.s	.l2
	dbra	d2,.l
	and.b	#$bf,CIAA_CRA			; SP back to input
.done	move.w	#$0008,CUSTOM+INTREQ
	move.w	#$0008,CUSTOM+INTREQ
	movem.l	(sp)+,d0-d2/a0
	rte

; --- joystick in port 2 + cursor keys + space, into joy (held) ----------------
; called from the vertical blank, so joynew collects presses between frames
read_joy:
	moveq	#0,d1
	move.w	CUSTOM+JOY1DAT,d0
	btst	#1,d0
	beq.s	.nr
	bset	#J_RIGHT,d1
.nr	btst	#9,d0
	beq.s	.nl
	bset	#J_LEFT,d1
.nl	move.w	d0,d2
	lsr.w	#1,d2
	eor.w	d0,d2
	btst	#0,d2
	beq.s	.nd
	bset	#J_DOWN,d1
.nd	btst	#8,d2
	beq.s	.nu
	bset	#J_UP,d1
.nu	btst	#7,CIAA_PRA
	bne.s	.nf
	bset	#J_FIRE,d1
.nf	lea	keymap,a0
	tst.b	K_UP(a0)
	beq.s	.k1
	bset	#J_UP,d1
.k1	tst.b	K_DOWN(a0)
	beq.s	.k2
	bset	#J_DOWN,d1
.k2	tst.b	K_LEFT(a0)
	beq.s	.k3
	bset	#J_LEFT,d1
.k3	tst.b	K_RIGHT(a0)
	beq.s	.k4
	bset	#J_RIGHT,d1
.k4	tst.b	K_SPACE(a0)
	beq.s	.k5
	bset	#J_FIRE,d1
.k5	move.w	joy,d0
	not.w	d0
	and.w	d1,d0				; newly pressed this vblank
	or.w	d0,joyacc
	move.w	d1,joy
	rts

; --- once per game frame: fetch the presses collected since the last frame --
input_frame:
	move.w	#$4000,CUSTOM+INTENA		; (no privileged SR access: user mode)
	move.w	joyacc,joynew
	clr.w	joyacc
	move.w	#$c000,CUSTOM+INTENA
	rts

; did a new key press come in? d0 = key code or -1 (consumes it)
get_key:
	move.b	lastkey+1,d0
	cmp.b	lastkeyseen,d0
	beq.s	.none
	move.b	d0,lastkeyseen
	moveq	#0,d0
	move.b	lastkey,d0
	rts
.none	moveq	#-1,d0
	rts

; forget pending key presses and joystick presses
flush_input:
	move.b	lastkey+1,lastkeyseen
	clr.w	joyacc
	clr.w	joynew
	rts

; wait for the next vertical blank (frame sync)
wait_frame:
	move.l	vbcount,d0
.w	cmp.l	vbcount,d0
	beq.s	.w
	rts

; wait d0 frames
wait_frames:
	subq.w	#1,d0
	bmi.s	.x
.l	move.w	d0,-(sp)
	bsr	wait_frame
	move.w	(sp)+,d0
	dbra	d0,.l
.x	rts

; --- random numbers: d0 = 0..65535 --------------------------------------------
rnd:	move.l	d1,-(sp)
	move.l	seed,d0
	move.l	d0,d1
	lsl.l	#8,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,d1
	clr.w	d1
	swap	d1
	lsr.l	#1,d1
	eor.l	d1,d0
	move.l	d0,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,seed
	and.l	#$ffff,d0
	move.l	(sp)+,d1
	rts

; d0 = random 0..d1-1  (d1 word, > 0)
rnd_range:
	move.w	d1,-(sp)
	bsr	rnd
	move.w	(sp)+,d1
	mulu.w	d1,d0
	swap	d0
	and.l	#$ffff,d0
	rts

gfxname	dc.b	"graphics.library",0
	even
