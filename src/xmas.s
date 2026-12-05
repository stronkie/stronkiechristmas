; ---------------------------------------------------------------------------
; xmas.s - the Christmas extras (V0.96): the date check (Christmas Day
;          secret), the Christmas Eve clock, the Advent calendar screen and
;          the Star that sparkles in the corner of every act
; ---------------------------------------------------------------------------

	section	code,code

; ===========================================================================
; the date from the Amiga's clock (dos.library DateStamp), before taking the
; machine over -> xmas_day = 24 / 25 on Christmas Eve / Christmas Day, else 0
; (under WHDLoad DateStamp gives day 0, so the secret stays off there)
; ===========================================================================
get_date:
	movem.l	d0-d7/a0-a6,-(sp)
	clr.w	xmas_day
	move.l	4.w,a6
	lea	dosname,a1
	moveq	#0,d0
	jsr	-552(a6)			; OpenLibrary
	tst.l	d0
	beq	.x
	move.l	d0,a6
	clr.l	datestamp
	move.l	#datestamp,d1
	jsr	-192(a6)			; DateStamp
	move.l	a6,a1
	move.l	4.w,a6
	jsr	-414(a6)			; CloseLibrary
	move.l	datestamp,d0			; days since 1.1.1978
	beq	.x
	cmp.l	#100000,d0
	bhs	.x
	move.w	#1978,d2			; year
.y	move.l	#365,d3
	move.w	d2,d4
	and.w	#3,d4				; leap year (good until 2099)
	bne.s	.ny
	addq.w	#1,d3
.ny	cmp.l	d3,d0
	blo.s	.yd
	sub.l	d3,d0
	addq.w	#1,d2
	bra.s	.y
.yd	; d0 = day of the year (0..365), December starts at day 334 (335 in a leap year)
	move.w	#334,d3
	and.w	#3,d2
	bne.s	.nl
	addq.w	#1,d3
.nl	sub.w	d3,d0
	bmi.s	.x
	addq.w	#1,d0				; day of December 1..31
	cmp.w	#24,d0
	beq.s	.xm
	cmp.w	#25,d0
	bne.s	.x
.xm	move.w	d0,xmas_day
.x	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ===========================================================================
; the Christmas Eve clock: 6 PM at the start, midnight after 360 minutes
; ===========================================================================
; set the clock for a game starting at stage d0 (password games start later)
eve_start:
	movem.l	d0-d1,-(sp)
	subq.w	#1,d0
	bpl.s	.p
	moveq	#0,d0
.p	mulu.w	#30,d0				; 30 minutes per stage
	mulu.w	#EVE_FRAMES_PER_MIN,d0
	move.l	d0,eve_frames
	movem.l	(sp)+,d0-d1
	rts

; one frame of play (called from game_keys)
eve_tick:
	cmp.l	#360*EVE_FRAMES_PER_MIN,eve_frames
	bhs.s	.x
	addq.l	#1,eve_frames
.x	rts

; minutes since 6 PM -> d0 (0..360)
eve_minutes:
	move.l	eve_frames,d0
	divu.w	#EVE_FRAMES_PER_MIN,d0
	and.l	#$ffff,d0
	cmp.w	#360,d0
	bls.s	.x
	move.w	#360,d0
.x	rts

; the time as text "9:15 PM" (or "MIDNIGHT") at a1 -> a1 = the end (0 written)
eve_str:
	movem.l	d0-d2/a0,-(sp)
	bsr	eve_minutes
	cmp.w	#360,d0
	blo.s	.t
	lea	t_midnight,a0
.c	move.b	(a0)+,(a1)+
	bne.s	.c
	subq.l	#1,a1
	bra.s	.x
.t	ext.l	d0
	divu.w	#60,d0				; d0 = hours, high word = minutes
	move.w	d0,d1
	addq.w	#6,d1				; 6..11 PM
	cmp.w	#10,d1
	blo.s	.h1
	move.b	#'1',(a1)+
	sub.w	#10,d1
.h1	add.b	#'0',d1
	move.b	d1,(a1)+
	move.b	#':',(a1)+
	swap	d0
	ext.l	d0
	divu.w	#10,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#' ',(a1)+
	move.b	#'P',(a1)+
	move.b	#'M',(a1)+
	clr.b	(a1)
.x	movem.l	(sp)+,d0-d2/a0
	rts

; the time left until midnight "2:45" at a1 -> a1 = the end
eve_left_str:
	movem.l	d0/a0,-(sp)
	bsr	eve_minutes
	neg.w	d0
	add.w	#360,d0
	ext.l	d0
	divu.w	#60,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#':',(a1)+
	swap	d0
	ext.l	d0
	divu.w	#10,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	movem.l	(sp)+,d0/a0
	rts

; the bonus for the minutes left before midnight -> d0.l (added to the score)
eve_bonus:
	bsr	eve_minutes
	neg.w	d0
	add.w	#360,d0
	mulu.w	#EVE_BONUS_PER_MIN,d0
	rts

; ===========================================================================
; the Star in the corner of every act: d0 = x, d1 = y, d2 = sprite pair
; ===========================================================================
star_corner:
	movem.l	d0-d3/a1,-(sp)
	lea	star1,a1
	move.w	framecnt,d3
	and.w	#16,d3
	beq.s	.s
	lea	star2,a1
.s	bsr	spr_pair
	movem.l	(sp)+,d0-d3/a1
	rts

; ===========================================================================
; a filled rectangle in a 4-plane interleaved screen (stride 160)
; a1 = screen, d0 = x (multiple of 16), d1 = y, d2 = width (words),
; d3 = lines, d4 = colour
; ===========================================================================
fill_rect4:
	movem.l	d0-d7/a1-a3,-(sp)
	mulu.w	#STRIDE,d1
	lsr.w	#4,d0
	add.w	d0,d0
	add.w	d0,d1
	add.l	d1,a1
	subq.w	#1,d3
.ln	move.l	a1,a2
	moveq	#0,d5				; plane
.pl	moveq	#0,d6
	btst	d5,d4
	beq.s	.z
	moveq	#-1,d6
.z	move.l	a2,a3
	move.w	d2,d0
	subq.w	#1,d0
.w	move.w	d6,(a3)+
	dbra	d0,.w
	lea	PLROW(a2),a2
	addq.w	#1,d5
	cmp.w	#4,d5
	blo.s	.pl
	lea	STRIDE(a1),a1
	dbra	d3,.ln
	movem.l	(sp)+,d0-d7/a1-a3
	rts

; ===========================================================================
; THE ADVENT CALENDAR: 24 doors; d0 = doors open before, d1 = doors open now
; (the new ones open one after the other with a sparkle)
; ===========================================================================
CAL_X		equ	16
CAL_Y		equ	44
CAL_COL		equ	0			; colour behind the doors (copper gradient)

cal_show:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	d0,cal_old
	move.w	d1,cal_new
	cmp.w	#24,cal_new
	bls.s	.n24
	move.w	#24,cal_new
.n24	move.w	cal_new,d0
	cmp.w	cal_best,d0
	bls.s	.nb
	move.w	d0,cal_best
.nb	moveq	#SONG_TREE,d0
	bsr	play_song
	moveq	#0,d0
	bsr	wind_set
	lea	bigbuf,a1
	move.w	#1024,d1
	bsr	clear_plane
	; title
	lea	cal_t1,a0
	bsr	strlen
	add.w	d0,d0
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#6,d1
	moveq	#12,d2
	moveq	#4,d4
	lea	bigbuf,a1
	bsr	text_big
	lea	cal_t2,a0
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#28,d1
	moveq	#2,d2
	moveq	#-1,d3
	bsr	text_draw
	; the doors as they were
	moveq	#0,d7
.d	move.w	d7,d0
	cmp.w	cal_old,d7
	blo.s	.op
	bsr	cal_door_closed
	bra.s	.nd
.op	bsr	cal_door_open
.nd	addq.w	#1,d7
	cmp.w	#24,d7
	blo.s	.d
	bsr	cal_clock_text
	moveq	#0,d0
	move.w	#320,d1
	moveq	#0,d2
	move.w	#256,d3
	bsr	snow_init
	clr.w	wind
	clr.w	fade
	move.w	#16,fade_target
	clr.w	dbuf_on
	move.w	#-1,cal_spark
	bsr	flush_input
	move.w	#60,d6
.fi	bsr	cal_frame
	subq.w	#1,d6
	bne.s	.fi
	; open the new doors
	move.w	cal_old,d7
.o	cmp.w	cal_new,d7
	bhs.s	.wait
	move.w	d7,cal_spark
	moveq	#SFX_SPARKLE,d0
	bsr	sfx_play
	move.w	d7,d0
	moveq	#2,d1				; white flash
	bsr	cal_door_fill
	moveq	#4,d6
.f1	bsr	cal_frame
	subq.w	#1,d6
	bne.s	.f1
	move.w	d7,d0
	bsr	cal_door_open
	move.w	#30,d6
.f2	bsr	cal_frame
	subq.w	#1,d6
	bne.s	.f2
	addq.w	#1,d7
	bra.s	.o
.wait	move.w	#-1,cal_spark
	bsr	flush_input
	move.w	#50*8,d6
.l	bsr	cal_frame
	bsr	get_key
	cmp.w	#K_RETURN,d0
	beq.s	.out
	cmp.w	#K_M,d0
	bne.s	.nm
	bsr	mt_toggle
.nm	btst	#J_FIRE,joynew+1
	bne.s	.out
	subq.w	#1,d6
	bne.s	.l
.out	clr.w	fade_target
.fo	bsr	cal_frame
	tst.w	fade
	bne.s	.fo
	movem.l	(sp)+,d0-d7/a0-a4
	rts

; door d0 -> d0 = x, d1 = y
cal_door_xy:
	move.l	d2,-(sp)
	ext.l	d0
	divu.w	#6,d0
	move.w	d0,d1				; row
	swap	d0				; column
	mulu.w	#48,d0
	add.w	#CAL_X,d0
	mulu.w	#48,d1
	add.w	#CAL_Y,d1
	move.l	(sp)+,d2
	rts

; fill door d0 with colour d1 (32 x 40)
cal_door_fill:
	movem.l	d0-d4/a1,-(sp)
	move.w	d1,d4
	bsr	cal_door_xy
	lea	bigbuf,a1
	moveq	#2,d2
	moveq	#40,d3
	bsr	fill_rect4
	movem.l	(sp)+,d0-d4/a1
	rts

; a closed door: gold frame, red or green, the number
cal_door_closed:
	movem.l	d0-d7/a0-a1,-(sp)
	move.w	d0,d7
	moveq	#12,d1				; gold frame
	bsr	cal_door_fill
	move.w	d7,d0
	bsr	cal_door_xy
	move.w	d0,d5
	move.w	d1,d6
	; inside: 2 lines down, 1 word wide strips can't be narrower: the door is
	; 2 words, so the colour fills the middle lines and the frame shows at the
	; top and bottom; the sides get a 1 pixel gold line from a mask below
	moveq	#9,d4				; green
	move.w	d7,d0
	ext.l	d0
	divu.w	#6,d0
	move.w	d0,d1
	swap	d0
	add.w	d1,d0
	btst	#0,d0
	beq.s	.g
	moveq	#7,d4				; red
.g	lea	bigbuf,a1
	move.w	d5,d0
	move.w	d6,d1
	addq.w	#2,d1
	moveq	#2,d2
	moveq	#36,d3
	bsr	fill_rect4
	; gold side lines (pixel 0 and 31 of every line)
	move.w	d6,d1
	addq.w	#2,d1
	mulu.w	#STRIDE,d1
	move.w	d5,d0
	lsr.w	#3,d0
	add.w	d0,d1
	lea	bigbuf,a1
	add.l	d1,a1
	moveq	#35,d3
	moveq	#12,d1				; gold
.sl	move.l	a1,a0
	moveq	#3,d2
	moveq	#0,d0
.sp	btst	d0,d1
	beq.s	.s0
	bset	#7,(a0)
	bset	#0,3(a0)
	bra.s	.s1
.s0	bclr	#7,(a0)
	bclr	#0,3(a0)
.s1	lea	PLROW(a0),a0
	addq.w	#1,d0
	dbra	d2,.sp
	lea	STRIDE(a1),a1
	dbra	d3,.sl
	; the number (white)
	move.w	d7,d0
	addq.w	#1,d0
	ext.l	d0
	moveq	#2,d1
	bsr	num_str_sp
	move.w	d5,d0
	lsr.w	#3,d0
	addq.w	#1,d0
	move.w	d6,d1
	add.w	#16,d1
	moveq	#2,d2
	moveq	#-1,d3
	moveq	#4,d4
	lea	bigbuf,a1
	bsr	text_draw
	movem.l	(sp)+,d0-d7/a0-a1
	rts

; an open door: the picture behind it (32 x 32 on the dark inside)
cal_door_open:
	movem.l	d0-d7/a0-a1,-(sp)
	move.w	d0,d7
	moveq	#3,d1
	bsr	cal_door_fill
	move.w	d7,d0
	bsr	cal_door_xy
	addq.w	#4,d1
	mulu.w	#STRIDE,d1
	lsr.w	#3,d0
	add.w	d0,d1
	lea	bigbuf,a1
	add.l	d1,a1
	lea	calicons,a0
	move.w	d7,d0
	mulu.w	#512,d0
	add.l	d0,a0
	moveq	#2,d0				; 2 words
	move.w	#32*4,d1			; 32 lines x 4 planes
	moveq	#0,d2
	moveq	#PLROW-4,d3
	bsr	blit_copy
	bsr	blit_wait
	movem.l	(sp)+,d0-d7/a0-a1
	rts

; the clock line at the bottom
cal_clock_text:
	movem.l	d0-d4/a0-a1,-(sp)
	lea	linebuf,a1
	lea	cal_t3,a0
.c1	move.b	(a0)+,(a1)+
	bne.s	.c1
	subq.l	#1,a1
	bsr	eve_str
	bsr	eve_minutes
	cmp.w	#360,d0
	bhs.s	.late
	lea	cal_t4,a0
.c2	move.b	(a0)+,(a1)+
	bne.s	.c2
	subq.l	#1,a1
	bsr	eve_left_str
	lea	cal_t5,a0
.c3	move.b	(a0)+,(a1)+
	bne.s	.c3
	bra.s	.pr
.late	lea	cal_t6,a0
.c4	move.b	(a0)+,(a1)+
	bne.s	.c4
.pr	lea	linebuf,a0
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	move.w	#234,d1
	moveq	#12,d2
	moveq	#-1,d3
	moveq	#4,d4
	lea	bigbuf,a1
	bsr	text_draw
	lea	cal_t7,a0
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	move.w	#246,d1
	moveq	#14,d2
	bsr	text_draw
	movem.l	(sp)+,d0-d4/a0-a1
	rts

cal_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	spr_begin
	move.w	cal_spark,d0
	bmi.s	.ns
	bsr	cal_door_xy
	addq.w	#8,d0
	add.w	#12,d1
	move.w	framecnt,d2
	and.w	#2,d2
	add.w	d2,d1
	lea	sparkle,a1
	moveq	#1,d2
	bsr	spr_pair
.ns	move.w	#296,d0				; and the Star watches
	moveq	#4,d1
	moveq	#0,d2
	bsr	star_corner
	bsr	snow_draw
	bsr	spr_end
	bsr	cb_begin
	lea	bigbuf,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	act1bg,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	move.w	framecnt,d0
	lsr.w	#2,d0
	and.w	#7,d0
	add.w	d0,d0
	lea	glow_tab,a1
	move.w	(a1,d0.w),d2
	moveq	#15,d0
	bsr	cb_color
	lea	spr_palette,a1
	moveq	#16,d0
	moveq	#16,d1
	bsr	cb_palette
	lea	cal_grad,a1
	moveq	#0,d0
	move.w	#256,d1
	bsr	cb_gradient
	bsr	cb_end
	bsr	frame_end
	movem.l	(sp)+,d0-d7/a0-a4
	rts

	section	xmasdata,data
dosname		dc.b	"dos.library",0
t_midnight	dc.b	"MIDNIGHT",0
cal_t1		dc.b	"ADVENT CALENDAR",0
cal_t2		dc.b	"A DOOR OPENS FOR EVERY LEVEL!",0
cal_t3		dc.b	"IT IS ",0
cal_t4		dc.b	" - ",0
cal_t5		dc.b	" TO MIDNIGHT",0
cal_t6		dc.b	" - HURRY UP, ELF!",0
cal_t7		dc.b	"FIRE TO GO ON",0
	even
cal_grad:	dc.w	$102,$102,$203,$203,$213,$214,$314,$315,$315,$325,$326,$326
		dc.w	$326,$326,$325,$325,$315,$314,$214,$213,$203,$203,$202,$102
		dc.w	$102,$102,$102,$102,$102,$102,$102,$102

	section	xmasvars,bss
xmas_day	ds.w	1
datestamp	ds.l	3
eve_frames	ds.l	1
cal_old		ds.w	1
cal_new		ds.w	1
cal_spark	ds.w	1
cal_best	ds.w	1
