; ---------------------------------------------------------------------------
; music.s - ProTracker player (from the Stronkie Soft intro, cut down to the
;           2 music channels 0+1) and the sound effects (channel 2) + wind (3)
; ---------------------------------------------------------------------------
CH_SPTR		equ	0
CH_SLEN		equ	4
CH_LPTR		equ	6
CH_LLEN		equ	10
CH_VOL		equ	12
CH_PER		equ	14
CH_TPT		equ	16
CH_TPS		equ	18
CH_VIBPOS	equ	20
CH_VIBCMD	equ	21
CH_CMD		equ	22
CH_SMP		equ	24
CH_SIZE		equ	32

	section	code,code

; start song d0 (see SONG_ equates in music_gen.i)
mt_start:
	movem.l	d0/a0,-(sp)
	clr.w	mt_playing
	bsr	mt_end
	lea	mt_songstart,a0
	add.w	d0,d0
	move.w	(a0,d0.w),mt_pos
	clr.w	mt_row
	move.w	#6,mt_speed
	move.w	#5,mt_count
	clr.w	mt_ended
	move.w	#MUSIC_VOLUME,mt_master
	lea	mt_chan,a0
	moveq	#CH_SIZE*4/4-1,d0
.c	clr.l	(a0)+
	dbra	d0,.c
	move.w	#1,mt_playing
	movem.l	(sp)+,d0/a0
	rts

mt_stop:
	clr.w	mt_playing
	bsr	mt_end
	rts

; M key: music on/off
mt_toggle:
	eor.w	#1,music_on
	bne.s	.x
	moveq	#0,d0
	move.w	d0,$a8(a5)
	move.w	d0,$b8(a5)
.x	rts

; ---------------------------------------------------------------------------
; sound effects: d0 = effect number (SFX_ equates), channel 2
sfx_play:
	movem.l	d0-d1/a0,-(sp)
	lea	sfx_table,a0
	mulu.w	#10,d0
	add.w	d0,a0
	move.w	#$0004,DMACON(a5)
	move.l	(a0)+,$c0(a5)
	move.w	(a0)+,$c4(a5)
	move.w	(a0)+,$c6(a5)
	move.w	(a0)+,$c8(a5)
	bsr	mt_wait
	move.w	#$8004,DMACON(a5)
	bsr	mt_wait
	move.l	#mt_null,$c0(a5)		; then loop silence
	move.w	#1,$c4(a5)
	movem.l	(sp)+,d0-d1/a0
	rts

; called every vertical blank (nothing to do yet, kept for later effects)
sfx_vbl:
	rts

; the wind loop on channel 3: d0 = volume 0..64 (0 = off); wind_bells <> 0:
; the sleigh bells loop instead (switch it off first to change the sound)
wind_set:
	movem.l	d0-d1,-(sp)
	tst.w	d0
	beq.s	.off
	tst.w	wind_playing
	bne.s	.vol
	tst.w	wind_bells			; sleigh bells instead of the wind?
	bne.s	.bells
	move.l	#smp_wind,$d0(a5)
	move.w	#SMP_WIND_LEN/2,$d4(a5)
	move.w	#300,$d6(a5)
	bra.s	.go
.bells	move.l	#smp_bells,$d0(a5)
	move.w	#SMP_BELLS_LEN/2,$d4(a5)
	move.w	#428,$d6(a5)
.go	move.w	d0,$d8(a5)
	move.w	#$8008,DMACON(a5)
	move.w	#1,wind_playing
.vol	move.w	d0,$d8(a5)
	bra.s	.x
.off	move.w	#$0008,DMACON(a5)
	clr.w	$d8(a5)
	clr.w	wind_playing
.x	movem.l	(sp)+,d0-d1
	rts

; ===========================================================================
; ProTracker player
; ===========================================================================
mt_init:
	lea	mod,a0
	moveq	#0,d0
	move.b	950(a0),d0
	move.w	d0,mt_songlen
	lea	952(a0),a1
	moveq	#127,d1
	moveq	#0,d2
.o	move.b	(a1)+,d0
	cmp.b	d2,d0
	bls.s	.o2
	move.b	d0,d2
.o2	dbra	d1,.o
	addq.w	#1,d2
	mulu.w	#1024,d2
	lea	1084(a0),a1
	add.l	d2,a1				; first sample
	lea	20(a0),a2			; sample headers
	lea	mt_samples,a3
	moveq	#30,d7
.smp	moveq	#0,d0
	move.w	22(a2),d0			; length in words
	move.l	a1,(a3)				; start
	moveq	#0,d1
	move.b	25(a2),d1			; volume
	move.w	d1,8(a3)
	moveq	#0,d1
	move.w	26(a2),d1			; repeat start (words)
	moveq	#0,d2
	move.w	28(a2),d2			; repeat length (words)
	cmp.w	#1,d2
	bls.s	.noloop
	move.l	a1,d3
	add.l	d1,d3
	add.l	d1,d3
	move.l	d3,10(a3)			; loop start
	move.w	d2,14(a3)			; loop length
	add.w	d2,d1
	move.w	d1,4(a3)			; play length = start + loop
	bra.s	.nx
.noloop	move.l	#mt_null,10(a3)
	move.w	#1,14(a3)
	move.w	d0,4(a3)
.nx	add.l	d0,a1
	add.l	d0,a1
	lea	30(a2),a2
	lea	16(a3),a3
	dbra	d7,.smp
	move.w	#6,mt_speed
	move.w	#6,mt_count
	clr.w	mt_pos
	clr.w	mt_row
	move.w	#64,mt_master
	rts

mt_end:	moveq	#0,d0
	move.w	d0,$a8(a5)
	move.w	d0,$b8(a5)
	move.w	#$0003,DMACON(a5)
	rts

mt_music:
	clr.w	mt_trig
	addq.w	#1,mt_count
	move.w	mt_count,d0
	cmp.w	mt_speed,d0
	blo	mt_effects
	clr.w	mt_count
; --- a new row
	lea	mod,a0
	move.w	mt_pos,d0
	lea	952(a0),a2
	move.b	(a2,d0.w),d0
	and.w	#$ff,d0
	mulu.w	#1024,d0
	lea	1084(a0),a2
	add.l	d0,a2
	move.w	mt_row,d0
	lsl.w	#4,d0
	add.w	d0,a2				; a2 = row data
	lea	mt_chan,a1
	moveq	#0,d7				; channels to start
	moveq	#0,d6				; channel number
	clr.w	mt_break
.ch	move.l	(a2)+,d0
	move.w	d0,d2
	and.w	#$0fff,d2
	move.w	d2,CH_CMD(a1)
	move.l	d0,d1
	swap	d1
	move.w	d1,d3
	and.w	#$0fff,d3			; period
	and.w	#$f000,d1
	lsr.w	#8,d1
	move.w	d0,d4
	lsr.w	#8,d4
	lsr.w	#4,d4
	or.w	d4,d1				; sample number
	beq.s	.nos
	move.w	d1,CH_SMP(a1)
	subq.w	#1,d1
	lsl.w	#4,d1
	lea	mt_samples,a3
	add.w	d1,a3
	move.l	(a3),CH_SPTR(a1)
	move.w	4(a3),CH_SLEN(a1)
	move.w	8(a3),CH_VOL(a1)
	move.l	10(a3),CH_LPTR(a1)
	move.w	14(a3),CH_LLEN(a1)
.nos	move.w	d2,d4
	and.w	#$0f00,d4
	tst.w	d3
	beq.s	.nop
	cmp.w	#$0300,d4
	beq.s	.tp
	cmp.w	#$0500,d4
	beq.s	.tp
	move.w	d3,CH_PER(a1)
	clr.b	CH_VIBPOS(a1)
	bset	d6,d7
	bra.s	.nop
.tp	move.w	d3,CH_TPT(a1)
.nop	moveq	#0,d5
	move.b	d2,d5				; parameter
	lsr.w	#8,d4				; effect
	cmp.w	#$c,d4
	bne.s	.e1
	cmp.w	#64,d5
	bls.s	.v
	moveq	#64,d5
.v	move.w	d5,CH_VOL(a1)
	bra	.edone
.e1	cmp.w	#$f,d4
	bne.s	.e2
	tst.w	d5
	beq	.edone
	cmp.w	#32,d5
	bhs	.edone
	move.w	d5,mt_speed
	bra	.edone
.e2	cmp.w	#3,d4
	bne.s	.e3
	tst.w	d5
	beq	.edone
	move.w	d5,CH_TPS(a1)
	bra	.edone
.e3	cmp.w	#4,d4
	bne.s	.e4
	move.b	CH_VIBCMD(a1),d0
	move.b	d5,d1
	and.b	#$0f,d1
	beq.s	.v1
	and.b	#$f0,d0
	or.b	d1,d0
.v1	move.b	d5,d1
	and.b	#$f0,d1
	beq.s	.v2
	and.b	#$0f,d0
	or.b	d1,d0
.v2	move.b	d0,CH_VIBCMD(a1)
	bra	.edone
.e4	cmp.w	#$d,d4
	bne.s	.e5
	move.w	d5,d0
	lsr.w	#4,d0
	mulu.w	#10,d0
	and.w	#$f,d5
	add.w	d5,d0
	move.w	d0,mt_brow
	move.w	#1,mt_break
	bra	.edone
.e5	cmp.w	#$b,d4
	bne	.edone
	subq.w	#1,d5
	move.w	d5,mt_pos			; next row goes to d5
	clr.w	mt_brow
	move.w	#1,mt_break
.edone	lea	CH_SIZE(a1),a1
	addq.w	#1,d6
	cmp.w	#4,d6
	bne	.ch
	and.w	#3,d7
	move.w	d7,mt_trig
; --- start the new notes
	move.w	d7,DMACON(a5)			; stop them
	lea	mt_chan,a1
	lea	$a0(a5),a3
	moveq	#0,d6
.hw	btst	d6,d7
	beq.s	.h1
	move.l	CH_SPTR(a1),(a3)
	move.w	CH_SLEN(a1),4(a3)
.h1	move.w	CH_PER(a1),6(a3)
	bsr	mt_vol
	lea	CH_SIZE(a1),a1
	lea	$10(a3),a3
	addq.w	#1,d6
	cmp.w	#2,d6
	bne.s	.hw
	tst.w	d7
	beq.s	.nodma
	bsr	mt_wait
	move.w	d7,d0
	or.w	#$8000,d0
	move.w	d0,DMACON(a5)
	bsr	mt_wait
	lea	mt_chan,a1
	lea	$a0(a5),a3
	moveq	#0,d6
.lp	btst	d6,d7
	beq.s	.l1
	move.l	CH_LPTR(a1),(a3)
	move.w	CH_LLEN(a1),4(a3)
.l1	lea	CH_SIZE(a1),a1
	lea	$10(a3),a3
	addq.w	#1,d6
	cmp.w	#2,d6
	bne.s	.lp
.nodma	; --- next row
	tst.w	mt_break
	beq.s	.nb
	move.w	mt_brow,mt_row
	bra.s	.np
.nb	addq.w	#1,mt_row
	cmp.w	#64,mt_row
	blo.s	.r
	clr.w	mt_row
.np	addq.w	#1,mt_pos
	move.w	mt_pos,d0
	cmp.w	mt_songlen,d0
	blo.s	.r
	clr.w	mt_pos
	move.w	#1,mt_ended
.r	rts

; volume of channel a1 into hardware a3, scaled by the master volume
mt_vol:	move.w	CH_VOL(a1),d0
	mulu.w	mt_master,d0
	lsr.w	#6,d0
	move.w	d0,8(a3)
	rts

; let the audio DMA pick up the new sample (a few raster lines)
mt_wait:
	moveq	#4,d1
.a	move.b	6(a5),d0
.b	cmp.b	6(a5),d0
	beq.s	.b
	dbra	d1,.a
	rts

; --- the ticks between rows
mt_effects:
	lea	mt_chan,a1
	lea	$a0(a5),a3
	moveq	#1,d7
.ch	move.w	CH_CMD(a1),d2
	moveq	#0,d5
	move.b	d2,d5				; parameter
	move.w	d2,d4
	lsr.w	#8,d4				; effect
	move.w	CH_PER(a1),d3
	beq	.next
	tst.w	d4
	bne.s	.f1
	tst.w	d5				; 0: arpeggio
	beq	.out
	moveq	#0,d0
	move.w	mt_count,d0
	divu.w	#3,d0
	swap	d0
	tst.w	d0
	beq	.out
	cmp.w	#1,d0
	bne.s	.a2
	lsr.w	#4,d5
	bra.s	.a3
.a2	and.w	#$f,d5
.a3	lea	mt_periods,a0
	moveq	#0,d0
.fi	cmp.w	(a0,d0.w),d3
	bhs.s	.fo
	addq.w	#2,d0
	cmp.w	#35*2,d0
	blo.s	.fi
.fo	add.w	d5,d5
	add.w	d5,d0
	cmp.w	#35*2,d0
	bls.s	.a4
	moveq	#35*2,d0
.a4	move.w	(a0,d0.w),6(a3)
	bra	.vol
.f1	cmp.w	#1,d4
	bne.s	.f2
	sub.w	d5,d3
	cmp.w	#113,d3
	bge.s	.s1
	moveq	#113,d3
.s1	move.w	d3,CH_PER(a1)
	bra	.out
.f2	cmp.w	#2,d4
	bne.s	.f3
	add.w	d5,d3
	cmp.w	#856,d3
	ble.s	.s1
	move.w	#856,d3
	bra.s	.s1
.f3	cmp.w	#3,d4
	beq.s	.tp
	cmp.w	#5,d4
	bne.s	.f4
	bsr	.tp0
	bra	.vs
.tp	bsr	.tp0
	bra	.vol
.f4	cmp.w	#4,d4
	beq.s	.vib
	cmp.w	#6,d4
	bne.s	.f5
	bsr	.vib0
	bra	.vs
.vib	bsr	.vib0
	bra	.vol
.f5	cmp.w	#$a,d4
	beq	.vs
	bra	.out
; tone portamento
.tp0	move.w	CH_TPT(a1),d0
	beq.s	.tpx
	move.w	CH_TPS(a1),d1
	cmp.w	d0,d3
	beq.s	.tpx
	blo.s	.up
	sub.w	d1,d3
	cmp.w	d0,d3
	bge.s	.tps
	move.w	d0,d3
	bra.s	.tps
.up	add.w	d1,d3
	cmp.w	d0,d3
	ble.s	.tps
	move.w	d0,d3
.tps	move.w	d3,CH_PER(a1)
.tpx	move.w	d3,6(a3)
	rts
; vibrato
.vib0	moveq	#0,d0
	move.b	CH_VIBPOS(a1),d0
	move.w	d0,d1
	and.w	#31,d1
	lea	mt_vibtab,a0
	moveq	#0,d6
	move.b	(a0,d1.w),d6
	moveq	#0,d1
	move.b	CH_VIBCMD(a1),d1
	and.w	#$f,d1
	mulu.w	d1,d6
	lsr.w	#7,d6
	btst	#5,d0
	beq.s	.vp
	neg.w	d6
.vp	add.w	d3,d6
	move.w	d6,6(a3)
	move.b	CH_VIBCMD(a1),d1
	lsr.b	#4,d1
	add.b	d1,d0
	and.b	#63,d0
	move.b	d0,CH_VIBPOS(a1)
	rts
; volume slide (A, also for 5 and 6)
.vs	move.w	d5,d0
	lsr.w	#4,d0
	beq.s	.vd
	add.w	d0,CH_VOL(a1)
	cmp.w	#64,CH_VOL(a1)
	bls.s	.vol
	move.w	#64,CH_VOL(a1)
	bra.s	.vol
.vd	and.w	#$f,d5
	sub.w	d5,CH_VOL(a1)
	bpl.s	.vol
	clr.w	CH_VOL(a1)
	bra.s	.vol
.out	move.w	CH_PER(a1),6(a3)
.vol	bsr	mt_vol
.next	lea	CH_SIZE(a1),a1
	lea	$10(a3),a3
	dbra	d7,.ch
	rts

mt_periods:
	dc.w	856,808,762,720,678,640,604,570,538,508,480,453
	dc.w	428,404,381,360,339,320,302,285,269,254,240,226
	dc.w	214,202,190,180,170,160,151,143,135,127,120,113
mt_vibtab:
	dc.b	0,24,49,74,97,120,141,161,180,197,212,224,235,244,250,253
	dc.b	255,253,250,244,235,224,212,197,180,161,141,120,97,74,49,24

