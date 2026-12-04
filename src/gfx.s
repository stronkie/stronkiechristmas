; ---------------------------------------------------------------------------
; gfx.s - copper list builder, double buffering, blitter bobs, hardware
;         sprites (multiplexed), falling snow, text, palette fades
; ---------------------------------------------------------------------------

	section	code,code

; ===========================================================================
; frame flipping
; ===========================================================================
; init the buffers (once)
gfx_init:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	copbufA,a0
	move.l	a0,cop_front
	lea	copbufB,a0
	move.l	a0,cop_back
	lea	sprbufA,a0
	move.l	a0,spr_front
	lea	sprbufB,a0
	move.l	a0,spr_back
	; the 2x font expansion table
	lea	expand,a0
	moveq	#0,d0
.e	moveq	#0,d1
	moveq	#7,d2
.b	add.w	d1,d1
	add.w	d1,d1
	btst	d2,d0
	beq.s	.z
	or.w	#3,d1
.z	dbra	d2,.b
	move.w	d1,(a0)+
	addq.w	#1,d0
	cmp.w	#256,d0
	bne.s	.e
	; fade table: level 0..16 x component 0..15
	lea	fadetab,a0
	moveq	#0,d0				; level
.fl	moveq	#0,d1				; component
.fc	move.w	d1,d2
	mulu.w	d0,d2
	add.w	#8,d2
	lsr.w	#4,d2
	move.b	d2,(a0)+
	addq.w	#1,d1
	cmp.w	#16,d1
	bne.s	.fc
	addq.w	#1,d0
	cmp.w	#17,d0
	bne.s	.fl
	move.w	#16,fade
	move.w	#16,fade_target
	clr.w	snow_on
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; show the back copper list from the next frame on, wait, swap buffers
frame_end:
	movem.l	d0-d1/a0,-(sp)
	move.l	cop_back,COP1LC(a5)
	bsr	wait_frame
	move.l	cop_back,a0
	move.l	cop_front,cop_back
	move.l	a0,cop_front
	move.l	spr_back,a0
	move.l	spr_front,spr_back
	move.l	a0,spr_front
	tst.w	dbuf_on
	beq.s	.nodb
	move.l	scr_back,a0
	move.l	scr_front,scr_back
	move.l	a0,scr_front
	move.l	rest_back,a0
	move.l	rest_front,rest_back
	move.l	a0,rest_front
.nodb	; palette fade step
	move.w	fade,d0
	cmp.w	fade_target,d0
	beq.s	.f
	blo.s	.up
	subq.w	#1,fade
	bra.s	.f
.up	addq.w	#1,fade
.f	bsr	input_frame
	addq.w	#1,framecnt
	movem.l	(sp)+,d0-d1/a0
	rts

; ===========================================================================
; copper list builder - a0 = write pointer into the back copper list
; ===========================================================================
cb_begin:
	move.l	cop_back,a0
	move.l	#(DIWSTRT<<16)|$2c81,(a0)+
	move.l	#(DIWSTOP<<16)|$2cc1,(a0)+
	move.l	#(DDFSTRT<<16)|$0038,(a0)+
	move.l	#(DDFSTOP<<16)|$00d0,(a0)+
	move.l	#(BPLCON1<<16)|$0000,(a0)+
	move.l	#(BPLCON2<<16)|$0024,(a0)+	; sprites in front
	move.l	#(BPLCON0<<16)|$0200,(a0)+	; no planes until a segment
	; sprite pointers from the back sprite buffers
	move.l	spr_back,d0
	move.w	#SPR0PT,d1
	moveq	#7,d2
.s	swap	d0
	move.w	d1,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d1
	swap	d0
	move.w	d1,(a0)+
	move.w	d0,(a0)+
	addq.w	#2,d1
	add.l	#SPRBUF,d0
	dbra	d2,.s
	clr.w	cb_wrapped
	rts

; wait for screen line d0 (0 = first display line)
cb_wait:
	move.l	d0,-(sp)
	add.w	#$2c,d0
	cmp.w	#256,d0
	blo.s	.lo
	tst.w	cb_wrapped
	bne.s	.lo
	move.l	#$ffdffffe,(a0)+
	move.w	#1,cb_wrapped
.lo	and.w	#$ff,d0
	lsl.w	#8,d0
	or.w	#$07,d0
	move.w	d0,(a0)+
	move.w	#$fffe,(a0)+
	move.l	(sp)+,d0
	rts

; bitplanes: a1 = bitmap (first line shown), d0 = planes, d1 = line stride
; (interleaved: plane offset 40; a 1-plane bitmap uses stride 40)
cb_planes:
	movem.l	d0-d3/a1,-(sp)
	move.w	#BPLCON0,(a0)+
	move.w	d0,d2
	lsl.w	#8,d2
	lsl.w	#4,d2
	or.w	#$0200,d2
	move.w	d2,(a0)+
	move.w	d1,d2
	sub.w	#PLROW,d2			; modulo
	move.w	#BPL1MOD,(a0)+
	move.w	d2,(a0)+
	move.w	#BPL2MOD,(a0)+
	move.w	d2,(a0)+
	move.l	a1,d3
	move.w	#BPL1PT,d2
	subq.w	#1,d0
.p	swap	d3
	move.w	d2,(a0)+
	move.w	d3,(a0)+
	addq.w	#2,d2
	swap	d3
	move.w	d2,(a0)+
	move.w	d3,(a0)+
	addq.w	#2,d2
	add.l	#PLROW,d3
	dbra	d0,.p
	movem.l	(sp)+,d0-d3/a1
	rts

; colours: a1 = palette (words), d0 = count, d1 = first colour (faded)
cb_palette:
	movem.l	d0-d4/a1-a2,-(sp)
	add.w	d1,d1
	add.w	#COLOR00,d1
	subq.w	#1,d0
.c	move.w	(a1)+,d2
	bsr	fadecol
	move.w	d1,(a0)+
	move.w	d2,(a0)+
	addq.w	#2,d1
	dbra	d0,.c
	movem.l	(sp)+,d0-d4/a1-a2
	rts

; d2 = colour $0RGB -> faded by the global fade level
fadecol:
	movem.l	d3-d4/a2,-(sp)
	move.w	fade,d3
	cmp.w	#16,d3
	beq.s	.x
	lea	fadetab,a2
	lsl.w	#4,d3
	add.w	d3,a2
	moveq	#0,d4
	move.w	d2,d3
	and.w	#$f,d3
	move.b	(a2,d3.w),d4
	move.w	d2,d3
	lsr.w	#4,d3
	and.w	#$f,d3
	move.b	(a2,d3.w),d3
	lsl.w	#4,d3
	or.w	d3,d4
	move.w	d2,d3
	lsr.w	#8,d3
	and.w	#$f,d3
	move.b	(a2,d3.w),d3
	lsl.w	#8,d3
	or.w	d3,d4
	move.w	d4,d2
.x	movem.l	(sp)+,d3-d4/a2
	rts

; one register move: d0 = register, d1 = value
cb_move:
	move.w	d0,(a0)+
	move.w	d1,(a0)+
	rts

; one faded colour move: d0 = colour number, d2 = $RGB
cb_color:
	movem.l	d0/d2,-(sp)
	bsr	fadecol
	add.w	d0,d0
	add.w	#COLOR00,d0
	move.w	d0,(a0)+
	move.w	d2,(a0)+
	movem.l	(sp)+,d0/d2
	rts

; a sky gradient on colour 0: a1 = table of words (one colour per 8 lines),
; d0 = first line, d1 = last line (exclusive)
cb_gradient:
	movem.l	d0-d3/a1,-(sp)
	move.w	d1,d3
.g	cmp.w	d3,d0
	bhs.s	.x
	bsr	cb_wait
	move.w	(a1)+,d2
	move.w	d0,-(sp)
	moveq	#0,d0
	bsr	cb_color
	move.w	(sp)+,d0
	addq.w	#8,d0
	bra.s	.g
.x	movem.l	(sp)+,d0-d3/a1
	rts

cb_end:	move.l	#$fffffffe,(a0)+
	rts

; ===========================================================================
; sprites
; ===========================================================================
; start building the back sprite buffers
spr_begin:
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	spr_back,a0
	lea	spr_wptr,a1
	moveq	#7,d1
.c	move.l	a0,(a1)+
	add.l	#SPRBUF,a0
	dbra	d1,.c
	lea	spr_last,a1
	moveq	#7,d1
.l	move.w	#-2,(a1)+
	dbra	d1,.l
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; end all 8 channels
spr_end:
	movem.l	d1/a0-a1,-(sp)
	lea	spr_wptr,a1
	moveq	#7,d1
.c	move.l	(a1)+,a0
	clr.l	(a0)
	dbra	d1,.c
	movem.l	(sp)+,d1/a0-a1
	rts

; control words for d0 = x, d1 = y, d2 = height -> d3 = pos/ctl long
spr_ctl:
	movem.l	d0-d2/d4,-(sp)
	add.w	#$80,d0				; horizontal start
	add.w	#$2c,d1				; vertical start
	add.w	d1,d2				; vertical stop
	move.w	d1,d3
	lsl.w	#8,d3
	move.w	d0,d4
	lsr.w	#1,d4
	move.b	d4,d3				; POS
	swap	d3
	move.w	d2,d4
	lsl.w	#8,d4				; VSTOP low
	btst	#8,d1
	beq.s	.a
	bset	#2,d4
.a	btst	#8,d2
	beq.s	.b
	bset	#1,d4
.b	btst	#0,d0
	beq.s	.c
	bset	#0,d4
.c	move.w	d4,d3				; CTL
	movem.l	(sp)+,d0-d2/d4
	rts

; attached pair: d0 = x, d1 = y (screen, may be negative/off), a1 = image
; (dc.w H, then H*2 words even sprite, H*2 words odd sprite), d2 = pair 0..3
; Objects in one pair must be added top to bottom; an object that overlaps
; the previous one in its pair is skipped. Returns Z clear if drawn.
spr_pair:
	movem.l	d0-d7/a0-a3,-(sp)
	move.w	(a1)+,d5			; height
	cmp.w	#-31,d1
	ble	.skip
	cmp.w	#256,d1
	bge	.skip
	; clip the top
	moveq	#0,d6				; lines skipped
	tst.w	d1
	bpl.s	.t
	move.w	d1,d6
	neg.w	d6
	moveq	#0,d1
.t	move.w	d5,d7
	sub.w	d6,d7				; visible height
	ble	.skip
	move.w	d1,d4
	add.w	d7,d4
	cmp.w	#256,d4
	ble.s	.bt
	move.w	#256,d7
	sub.w	d1,d7
	ble	.skip
.bt	cmp.w	#-16,d0
	ble	.skip
	cmp.w	#336,d0
	bge	.skip
	add.w	d2,d2				; even channel
	lea	spr_last,a2
	move.w	d2,d4
	add.w	d4,d4
	cmp.w	(a2,d4.w),d1
	ble	.skip				; overlaps the previous object
	move.w	d1,d4
	add.w	d7,d4
	move.w	d2,d3
	add.w	d3,d3
	move.w	d4,(a2,d3.w)			; last line used (both channels)
	move.w	d4,2(a2,d3.w)
	movem.w	d0-d2,-(sp)
	move.w	d7,d2
	bsr	spr_ctl				; d3 = control words
	movem.w	(sp)+,d0-d2
	lea	spr_wptr,a2
	move.w	d2,d4
	lsl.w	#2,d4
	move.l	(a2,d4.w),a0			; even channel write pointer
	move.l	4(a2,d4.w),a3			; odd channel
	move.l	d3,(a0)+
	bset	#7,d3				; attach bit
	move.l	d3,(a3)+
	move.w	d6,d0
	lsl.w	#2,d0
	lea	(a1,d0.w),a2			; even data (skipping clipped lines)
	move.w	d5,d0
	lsl.w	#2,d0
	lea	(a1,d0.w),a1
	move.w	d6,d0
	lsl.w	#2,d0
	add.w	d0,a1				; odd data
	subq.w	#1,d7
.cp	move.l	(a2)+,(a0)+
	move.l	(a1)+,(a3)+
	dbra	d7,.cp
	lea	spr_wptr,a2
	move.l	a0,(a2,d4.w)
	move.l	a3,4(a2,d4.w)
	movem.l	(sp)+,d0-d7/a0-a3
	moveq	#1,d0				; Z clear
	rts
.skip	movem.l	(sp)+,d0-d7/a0-a3
	cmp.w	d0,d0				; Z set
	rts

; ===========================================================================
; falling snow on sprites 6 (small, slow) and 7 (big, fast)
; ===========================================================================
; d0 = x min, d1 = x max, d2 = y min, d3 = y max  (region the snow falls in)
snow_init:
	movem.l	d0-d7/a0,-(sp)
	movem.w	d0-d3,snow_x0
	move.w	#1,snow_on
	clr.w	snow_y6
	clr.w	snow_y7
	lea	snow_xs,a0
	move.w	#SNOW_FLAKES*2-1,d7
.f	move.w	snow_x1,d1
	sub.w	snow_x0,d1
	bsr	rnd_range
	add.w	snow_x0,d0
	move.w	d0,(a0)+
	dbra	d7,.f
	movem.l	(sp)+,d0-d7/a0
	rts

snow_off:
	clr.w	snow_on
	rts

; move the snow and put it in the back sprite buffers (call after spr_begin)
snow_draw:
	tst.w	snow_on
	beq	.x
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	snow_y1,d6
	sub.w	snow_y0,d6			; region height
	move.w	d6,d0
	ext.l	d0
	divu.w	#SNOW_FLAKES,d0
	move.w	d0,snow_gap
	; channel 6: slow
	move.w	framecnt,d0
	and.w	#1,d0
	add.w	d0,snow_y6
	move.w	snow_y6,d0
	cmp.w	snow_gap,d0
	blo.s	.a
	sub.w	snow_gap,d0
	move.w	d0,snow_y6
	addq.w	#1,snow_r6			; one flake wrapped: rotate
	cmp.w	#SNOW_FLAKES,snow_r6
	blo.s	.a
	clr.w	snow_r6
.a	addq.w	#2,snow_y7
	move.w	snow_y7,d0
	cmp.w	snow_gap,d0
	blo.s	.b
	sub.w	snow_gap,d0
	move.w	d0,snow_y7
	addq.w	#1,snow_r7
	cmp.w	#SNOW_FLAKES,snow_r7
	blo.s	.b
	clr.w	snow_r7
.b	; draw channel 6
	moveq	#6,d5
	lea	snow_xs,a2
	move.w	snow_r6,d4
	move.w	snow_y6,d7
	lea	flake_small,a3
	bsr	.chan
	moveq	#7,d5
	lea	snow_xs+SNOW_FLAKES*2,a2
	move.w	snow_r7,d4
	move.w	snow_y7,d7
	lea	flake_big,a3
	bsr	.chan
	movem.l	(sp)+,d0-d7/a0-a4
.x	rts
; d5 = channel, a2 = x table, d4 = rotation, d7 = offset in gap, a3 = image
.chan	lea	spr_wptr,a4
	move.w	d5,d0
	lsl.w	#2,d0
	add.w	d0,a4
	move.l	(a4),a0
	moveq	#0,d6				; flake index (top to bottom)
.fl	move.w	d6,d1
	mulu.w	snow_gap,d1
	add.w	d7,d1
	add.w	snow_y0,d1			; y
	move.w	d6,d0
	sub.w	d4,d0
	bpl.s	.ix
	add.w	#SNOW_FLAKES,d0
.ix	add.w	d0,d0
	move.w	(a2,d0.w),d2			; x
	; wobble + wind
	move.w	d1,d3
	add.w	d6,d3
	lsr.w	#3,d3
	and.w	#7,d3
	move.b	wobble(pc,d3.w),d3
	ext.w	d3
	add.w	d3,d2
	move.w	d1,d3
	sub.w	snow_y0,d3
	muls.w	wind,d3
	asr.l	#6,d3
	add.w	d3,d2
	; wrap x into the region
	move.w	snow_x1,d3
	sub.w	snow_x0,d3
.w1	cmp.w	snow_x0,d2
	bge.s	.w2
	add.w	d3,d2
	bra.s	.w1
.w2	cmp.w	snow_x1,d2
	blt.s	.w3
	sub.w	d3,d2
	bra.s	.w2
.w3	move.w	d1,d3
	addq.w	#2,d3
	cmp.w	snow_y1,d3
	bgt.s	.nx
	movem.w	d0-d2,-(sp)
	move.w	d2,d0
	moveq	#2,d2
	move.l	d3,-(sp)
	bsr	spr_ctl
	move.l	d3,(a0)+
	move.l	(sp)+,d3
	movem.w	(sp)+,d0-d2
	move.l	(a3),(a0)+
	move.l	4(a3),(a0)+
.nx	addq.w	#1,d6
	cmp.w	#SNOW_FLAKES,d6
	blo	.fl
	move.l	a0,(a4)
	rts
wobble	dc.b	0,1,2,2,1,0,-1,-1
	even
	; (d0 was used as index above, recompute the channel slot)

; ===========================================================================
; blitter
; ===========================================================================
blit_wait:
	tst.w	DMACONR(a5)
.w	btst	#6,DMACONR(a5)
	bne.s	.w
	rts

; A->D copy: a0 = source, a1 = dest, d0 = width (words), d1 = rows,
; d2 = source modulo, d3 = dest modulo
blit_copy:
	bsr	blit_wait
	move.l	#$09f00000,BLTCON0(a5)
	move.l	#-1,BLTAFWM(a5)
	move.l	a0,BLTAPT(a5)
	move.l	a1,BLTDPT(a5)
	move.w	d2,BLTAMOD(a5)
	move.w	d3,BLTDMOD(a5)
	move.w	d1,-(sp)
	lsl.w	#6,d1
	or.w	d0,d1
	move.w	d1,BLTSIZE(a5)
	move.w	(sp)+,d1
	rts

; fill: a1 = dest, d0 = width (words), d1 = rows, d3 = dest modulo,
; d2 = 0 (clear) or -1 (set)
blit_fill:
	bsr	blit_wait
	move.w	#$0100,BLTCON0(a5)		; D only, minterm 0
	tst.w	d2
	beq.s	.c
	move.w	#$01ff,BLTCON0(a5)		; minterm FF
.c	clr.w	BLTCON1(a5)
	move.l	a1,BLTDPT(a5)
	move.w	d3,BLTDMOD(a5)
	move.w	d1,-(sp)
	lsl.w	#6,d1
	or.w	d0,d1
	move.w	d1,BLTSIZE(a5)
	move.w	(sp)+,d1
	rts

; copy a whole screen (a0 -> a1), d1 = lines, stride 160
copy_screen:
	movem.l	d0-d3,-(sp)
	moveq	#20,d0
	lsl.w	#2,d1				; rows = lines * 4 planes
.l	cmp.w	#1000,d1
	bls.s	.last
	movem.l	d1,-(sp)
	move.w	#1000,d1
	moveq	#0,d2
	moveq	#0,d3
	bsr	blit_copy
	bsr	blit_wait
	add.l	#1000*PLROW,a0
	add.l	#1000*PLROW,a1
	movem.l	(sp)+,d1
	sub.w	#1000,d1
	bra.s	.l
.last	moveq	#0,d2
	moveq	#0,d3
	bsr	blit_copy
	bsr	blit_wait
	movem.l	(sp)+,d0-d3
	rts

; ===========================================================================
; bobs (Act 1): double buffered screens, restored from the clean background
; ===========================================================================
; a0 = clean background (stays), a1 = screen 0, a2 = screen 1: copies the
; background into both screens and turns double buffering on
bobs_setup:
	movem.l	d0-d3/a0-a2,-(sp)
	move.l	a0,scr_clean
	move.l	a1,scr_front
	move.l	a2,scr_back
	move.l	#restA,rest_front
	move.l	#restB,rest_back
	clr.w	restA
	clr.w	restB
	move.l	scr_clean,a0
	move.l	scr_front,a1
	move.w	#256,d1
	bsr	copy_screen
	move.l	scr_clean,a0
	move.l	scr_back,a1
	move.w	#256,d1
	bsr	copy_screen
	move.w	#1,dbuf_on
	movem.l	(sp)+,d0-d3/a0-a2
	rts

; restore everything drawn into the back screen two frames ago
bobs_restore:
	movem.l	d0-d4/a0-a3,-(sp)
	move.l	rest_back,a2
	move.w	(a2)+,d4			; count
	beq.s	.x
	subq.w	#1,d4
.r	move.l	(a2)+,d0			; offset
	move.l	scr_clean,a0
	add.l	d0,a0
	move.l	scr_back,a1
	add.l	d0,a1
	move.w	(a2)+,d0			; width words
	move.w	(a2)+,d1			; rows
	moveq	#PLROW,d2
	sub.w	d0,d2
	sub.w	d0,d2
	move.w	d2,d3
	bsr	blit_copy
	dbra	d4,.r
.x	move.l	rest_back,a2
	clr.w	(a2)
	movem.l	(sp)+,d0-d4/a0-a3
	rts

; draw a bob into the back screen: d0 = x, d1 = y, a1 = bob (dc.w W,H; data; mask)
bob_draw:
	movem.l	d0-d7/a0-a3,-(sp)
	move.w	(a1)+,d4			; width in words (incl. shift word)
	move.w	(a1)+,d5			; height
	cmp.w	#0,d1
	blt	.x
	move.w	d1,d2
	add.w	d5,d2
	cmp.w	#256,d2
	bgt	.x
	tst.w	d0
	blt	.x
	move.w	d0,d2
	move.w	d4,d3
	lsl.w	#4,d3
	add.w	d3,d2
	cmp.w	#336,d2
	bgt	.x
	; destination offset
	move.w	d1,d6
	mulu.w	#STRIDE,d6
	move.w	d0,d7
	lsr.w	#4,d7
	add.w	d7,d7
	add.l	d7,d6
	move.l	scr_back,a2
	add.l	d6,a2
	move.w	d5,d7
	lsl.w	#2,d7				; rows (4 planes)
	; remember for restoring
	move.l	rest_back,a3
	move.w	(a3),d2
	cmp.w	#60,d2
	bhs.s	.nore
	addq.w	#1,(a3)
	lsl.w	#3,d2
	lea	2(a3,d2.w),a3
	move.l	d6,(a3)+
	move.w	d4,(a3)+
	move.w	d7,(a3)+
.nore	; mask after the data
	move.w	d4,d2
	mulu.w	d7,d2
	add.l	d2,d2
	lea	(a1,d2.l),a0			; mask
	and.w	#15,d0
	ror.w	#4,d0				; shift in bits 12..15
	bsr	blit_wait
	move.w	d0,d1
	or.w	#$0fca,d1
	move.w	d1,BLTCON0(a5)
	move.w	d0,BLTCON1(a5)
	move.l	#$ffffffff,BLTAFWM(a5)
	move.l	a0,BLTAPT(a5)
	move.l	a1,BLTBPT(a5)
	move.l	a2,BLTCPT(a5)
	move.l	a2,BLTDPT(a5)
	clr.w	BLTAMOD(a5)
	clr.w	BLTBMOD(a5)
	moveq	#PLROW,d1
	sub.w	d4,d1
	sub.w	d4,d1
	move.w	d1,BLTCMOD(a5)
	move.w	d1,BLTDMOD(a5)
	lsl.w	#6,d7
	or.w	d4,d7
	move.w	d7,BLTSIZE(a5)
.x	movem.l	(sp)+,d0-d7/a0-a3
	rts

; draw a bob into any 4-plane screen a2 (no restore): d0 = x, d1 = y, a1 = bob
bob_stamp:
	movem.l	d0-d7/a0-a3,-(sp)
	move.w	(a1)+,d4
	move.w	(a1)+,d5
	move.w	d1,d6
	mulu.w	#STRIDE,d6
	move.w	d0,d7
	lsr.w	#4,d7
	add.w	d7,d7
	add.l	d7,d6
	add.l	d6,a2
	move.w	d5,d7
	lsl.w	#2,d7
	move.w	d4,d2
	mulu.w	d7,d2
	add.l	d2,d2
	lea	(a1,d2.l),a0
	and.w	#15,d0
	ror.w	#4,d0
	bsr	blit_wait
	move.w	d0,d1
	or.w	#$0fca,d1
	move.w	d1,BLTCON0(a5)
	move.w	d0,BLTCON1(a5)
	move.l	#$ffffffff,BLTAFWM(a5)
	move.l	a0,BLTAPT(a5)
	move.l	a1,BLTBPT(a5)
	move.l	a2,BLTCPT(a5)
	move.l	a2,BLTDPT(a5)
	clr.w	BLTAMOD(a5)
	clr.w	BLTBMOD(a5)
	moveq	#PLROW,d1
	sub.w	d4,d1
	sub.w	d4,d1
	move.w	d1,BLTCMOD(a5)
	move.w	d1,BLTDMOD(a5)
	lsl.w	#6,d7
	or.w	d4,d7
	move.w	d7,BLTSIZE(a5)
	bsr	blit_wait
	movem.l	(sp)+,d0-d7/a0-a3
	rts

; stamp a bob into the clean background and both screens
bob_stamp_all:
	move.l	a2,-(sp)
	move.l	scr_clean,a2
	bsr	bob_stamp
	move.l	scr_front,a2
	bsr	bob_stamp
	move.l	scr_back,a2
	bsr	bob_stamp
	move.l	(sp)+,a2
	rts

; copy a rectangle from the clean background into both screens
; d0 = x (multiple of 16), d1 = y, d2 = width (words), d3 = lines
clean_rect:
	movem.l	d0-d7/a0-a1,-(sp)
	move.w	d1,d6
	mulu.w	#STRIDE,d6
	lsr.w	#4,d0
	add.w	d0,d0
	ext.l	d0
	add.l	d0,d6
	move.w	d2,d0
	move.w	d3,d1
	lsl.w	#2,d1
	moveq	#PLROW,d2
	sub.w	d0,d2
	sub.w	d0,d2
	move.w	d2,d3
	move.l	scr_clean,a0
	add.l	d6,a0
	move.l	scr_front,a1
	add.l	d6,a1
	bsr	blit_copy
	move.l	scr_clean,a0
	add.l	d6,a0
	move.l	scr_back,a1
	add.l	d6,a1
	bsr	blit_copy
	bsr	blit_wait
	movem.l	(sp)+,d0-d7/a0-a1
	rts

; ===========================================================================
; text (8x8 font, cell aligned)
; ===========================================================================
; a0 = string (0 ends, 10 = new line), d0 = column 0..39, d1 = y (pixels),
; d2 = colour, d3 = background colour (-1 = see through),
; a1 = bitmap, d4 = planes (line stride = planes*40, planes interleaved)
text_draw:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	d0,d7				; start column (for new lines)
.ch	moveq	#0,d5
	move.b	(a0)+,d5
	beq	.x
	cmp.b	#10,d5
	bne.s	.nn
	move.w	d7,d0
	add.w	#9,d1
	bra.s	.ch
.nn	cmp.w	#40,d0
	bhs	.adv
	cmp.b	#'a',d5
	blo.s	.up
	cmp.b	#'z',d5
	bhi.s	.up
	sub.b	#32,d5
.up	sub.w	#32,d5
	bmi	.adv
	cmp.w	#64,d5
	bhs	.adv
	lsl.w	#3,d5
	lea	font8,a2
	add.w	d5,a2				; glyph
	; destination
	move.w	d4,d6
	mulu.w	#PLROW,d6			; line stride
	move.w	d1,d5
	mulu.w	d6,d5
	add.w	d0,d5
	lea	(a1,d5.l),a3
	moveq	#7,d5				; 8 rows
.row	moveq	#0,d6
	move.b	(a2)+,d6			; font byte
	move.l	a3,a4
	movem.w	d0-d1,-(sp)
	moveq	#0,d0				; plane
.pl	tst.w	d3
	bmi.s	.tr
	; solid: plane byte = (font & fg) | (~font & bg)
	moveq	#0,d1
	btst	d0,d2
	beq.s	.s1
	move.b	d6,d1
.s1	btst	d0,d3
	beq.s	.s2
	move.b	d6,-(sp)
	not.b	d6
	or.b	d6,d1
	move.b	(sp)+,d6
.s2	move.b	d1,(a4)
	bra.s	.np
.tr	btst	d0,d2
	beq.s	.t0
	or.b	d6,(a4)
	bra.s	.np
.t0	move.b	d6,d1
	not.b	d1
	and.b	d1,(a4)
.np	lea	PLROW(a4),a4
	addq.w	#1,d0
	cmp.w	d4,d0
	blo.s	.pl
	movem.w	(sp)+,d0-d1
	move.w	d4,d6
	mulu.w	#PLROW,d6
	add.w	d6,a3
	dbra	d5,.row
.adv	addq.w	#1,d0
	bra	.ch
.x	movem.l	(sp)+,d0-d7/a0-a4
	rts

; 2x size text (16x16 cells): same registers as text_draw, d0 = column of
; 8 pixels (each letter takes 2 columns), background see through
text_big:
	movem.l	d0-d7/a0-a4,-(sp)
.ch	moveq	#0,d5
	move.b	(a0)+,d5
	beq	.x
	cmp.w	#39,d0
	bhs	.adv
	cmp.b	#'a',d5
	blo.s	.up
	cmp.b	#'z',d5
	bhi.s	.up
	sub.b	#32,d5
.up	sub.w	#32,d5
	bmi	.adv
	cmp.w	#64,d5
	bhs	.adv
	lsl.w	#3,d5
	lea	font8,a2
	add.w	d5,a2
	move.w	d4,d6
	mulu.w	#PLROW,d6
	move.w	d1,d5
	mulu.w	d6,d5
	add.w	d0,d5
	lea	(a1,d5.l),a3
	moveq	#15,d5				; 16 rows
.row	moveq	#0,d6
	move.w	d5,d7
	not.w	d7
	and.w	#15,d7
	lsr.w	#1,d7
	move.b	(a2,d7.w),d6
	add.w	d6,d6
	lea	expand,a4
	move.w	(a4,d6.w),d6			; 16 pixels
	move.l	a3,a4
	moveq	#0,d7
.pl	btst	d7,d2
	beq.s	.t0
	or.b	d6,1(a4)
	ror.w	#8,d6
	or.b	d6,(a4)
	ror.w	#8,d6
	bra.s	.np
.t0	move.w	d6,-(sp)
	not.w	d6
	and.b	d6,1(a4)
	ror.w	#8,d6
	and.b	d6,(a4)
	move.w	(sp)+,d6
.np	lea	PLROW(a4),a4
	addq.w	#1,d7
	cmp.w	d4,d7
	blo.s	.pl
	move.w	d4,d7
	mulu.w	#PLROW,d7
	add.w	d7,a3
	dbra	d5,.row
.adv	addq.w	#2,d0
	bra	.ch
.x	movem.l	(sp)+,d0-d7/a0-a4
	rts

; text into the clean background and both screens (4 planes)
text_all:
	move.l	a1,-(sp)
	move.l	d4,-(sp)
	moveq	#4,d4
	move.l	scr_clean,a1
	bsr	text_draw
	move.l	scr_front,a1
	bsr	text_draw
	move.l	scr_back,a1
	bsr	text_draw
	move.l	(sp)+,d4
	move.l	(sp)+,a1
	rts

; length of string a0 -> d0
strlen:	move.l	a0,-(sp)
	moveq	#-1,d0
.l	addq.w	#1,d0
	tst.b	(a0)+
	bne.s	.l
	move.l	(sp)+,a0
	rts

; d0.l = number, d1 = digits -> a0 = string (leading zeros)
num_str:
	movem.l	d0-d4/a1,-(sp)
	lea	numbuf+12,a0
	clr.b	(a0)
	subq.w	#1,d1
.d	; d0 / 10
	move.l	d0,d2
	clr.w	d2
	swap	d2
	divu.w	#10,d2
	move.w	d2,d3
	move.w	d0,d2
	divu.w	#10,d2
	swap	d3
	move.w	d2,d3
	swap	d2
	add.b	#'0',d2
	move.b	d2,-(a0)
	move.l	d3,d0
	dbra	d1,.d
	movem.l	(sp)+,d0-d4/a1
	rts

; same, but leading zeros become spaces (at least one digit)
num_str_sp:
	bsr	num_str
	movem.l	a1,-(sp)
	move.l	a0,a1
.l	tst.b	1(a1)
	beq.s	.x
	cmp.b	#'0',(a1)
	bne.s	.x
	move.b	#' ',(a1)+
	bra.s	.l
.x	movem.l	(sp)+,a1
	rts

; clear a 1-plane text bitmap: a1 = bitmap, d1 = lines
clear_plane:
	movem.l	d0-d3/a1,-(sp)
	moveq	#20,d0
	moveq	#0,d3
	moveq	#0,d2
.l	cmp.w	#1000,d1
	bls.s	.last
	move.w	d1,-(sp)
	move.w	#1000,d1
	bsr	blit_fill
	move.w	(sp)+,d1
	add.l	#40000,a1
	sub.w	#1000,d1
	bra.s	.l
.last	tst.w	d1
	beq.s	.x
	bsr	blit_fill
.x	bsr	blit_wait
	movem.l	(sp)+,d0-d3/a1
	rts

; sprite images for the snow (2 lines each: plane words for sprite 6/7)
	section	chipdata,data_c
flake_small:	dc.w	$4000,$0000,$0000,$4000
flake_big:	dc.w	$c000,$0000,$c000,$4000
nullcop:	dc.w	BPLCON0,$0200,COLOR00,$0000
		dc.l	$fffffffe
