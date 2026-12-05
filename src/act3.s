; ---------------------------------------------------------------------------
; act3.s - ACT 3: THE GIFT CHASE (Paperboy style, the street scrolls from
; the top to the bottom). Santa Stronkie flies in the sky band at the top
; and drops presents; the elf on his sled catches them and throws them to
; the houses with a stocking (door or chimney - not the windows!).
; The street is a ring buffer (hardware scroll by moving the bitplane
; pointers); new rows of 16 lines are blitted in above the screen.
; ---------------------------------------------------------------------------
VIEW_H		equ	256-SKY_H-HUD_H		; 184 lines of street
RING		equ	224			; ring height (14 rows of 16)
A3_STREET	equ	bigbuf
A3_SKY		equ	bigbuf+RING*2*STRIDE
A3_HUD		equ	A3_SKY+SKY_H*STRIDE
A3_MAXFALL	equ	8
A3_MAXTHROW	equ	3
A3_MAXPUFF	equ	6			; chimney smoke puffs
A3_LEFTFACE	equ	84			; a present at x <= this hits a left house
A3_RIGHTFACE	equ	216			; ... x >= this a right house

	section	code,code

; d0 = street 0..2 -> d0 = R_CLEAR / R_RETRY / R_GAMEOVER / R_QUIT
act3_play:
	movem.l	d1-d7/a0-a6,-(sp)
	move.w	d0,a3_level
	lsl.w	#2,d0
	lea	act3_streets,a0
	move.l	(a0,d0.w),a0
	move.w	(a0)+,a3_presents
	move.w	(a0)+,a3_needed
	move.w	(a0)+,a3_haswind
	move.l	a0,a3_blocks
	; count the blocks, read the houses
	lea	a3_house,a1
	moveq	#0,d1
	moveq	#0,d2				; gift houses
.cb	cmp.b	#-1,(a0)
	beq.s	.cbe
	moveq	#0,d3
	move.b	(a0),d3
	bsr.s	.side
	move.b	1(a0),d3
	bsr.s	.side
	addq.l	#4,a0
	addq.w	#1,d1
	bra.s	.cb
.side	moveq	#0,d4
	btst	#7,d3
	beq.s	.s1
	moveq	#1,d4
	addq.w	#1,d2
.s1	move.b	d4,(a1)+
	rts
.cbe	move.w	d1,a3_nblocks
	move.w	d2,a3_gifthouses
	mulu.w	#96,d1
	move.w	d1,a3_total
	; state
	clr.l	a3_S
	clr.w	a3_nextrow
	clr.w	a3_checked
	move.w	#160-8,d0
	lsl.w	#4,d0
	move.w	d0,a3_x
	clr.w	a3_vx
	move.w	#170,a3_y
	move.w	#1,a3_dir
	move.w	#START_GIFTS,a3_gifts
	clr.w	a3_caught
	clr.w	a3_dropped
	clr.w	a3_delivered
	clr.w	a3_invuln
	clr.w	a3_throwanim
	clr.w	a3_msgt
	clr.w	a3_hintcur
	clr.w	a3_end
	clr.w	a3_windt
	clr.w	a3_wind
	clr.w	a3_t
	clr.w	a3_nose
	clr.w	a3_cookies
	lea	a3_taken,a0
	moveq	#63,d0
.ctk	clr.b	(a0)+
	dbra	d0,.ctk
	lea	a3_puff,a0
	moveq	#A3_MAXPUFF*4-1,d0
.cpf	clr.w	(a0)+
	dbra	d0,.cpf
	move.w	#60,a3_droptimer
	lea	a3_fall,a0
	moveq	#A3_MAXFALL*4-1,d0
.cf	clr.w	(a0)+
	dbra	d0,.cf
	lea	a3_throw,a0
	moveq	#A3_MAXTHROW*4-1,d0
.ct	clr.w	(a0)+
	dbra	d0,.ct
	; the drop interval: spread the presents over the street
	move.w	a3_total,d0
	sub.w	#VIEW_H+96,d0
	mulu.w	#16,d0
	divu.w	#SCROLL_SPEED,d0		; frames at normal speed
	ext.l	d0
	move.w	a3_presents,d1
	addq.w	#1,d1
	divu.w	d1,d0
	move.w	d0,a3_dropint
	; sky band + HUD
	lea	skyband+32,a0
	lea	A3_SKY,a1
	move.w	#SKY_H,d1
	bsr	copy_screen
	lea	hudband+32,a0
	lea	A3_HUD,a1
	move.w	#HUD_H,d1
	bsr	copy_screen
	move.w	#100,a3_sx
	move.w	#4,a3_sy
	move.w	#100,a3_osx
	clr.w	dbuf_on
	; the first screen of street
	bsr	a3_fill_rows
	bsr	a3_draw_hud
	moveq	#0,d0
	move.w	#320,d1
	moveq	#0,d2
	move.w	#SKY_H+VIEW_H,d3
	bsr	snow_init
	clr.w	wind
	moveq	#SONG_ACT3,d0
	bsr	play_song
	bsr	a3_bells_on			; sleigh bells: Santa is near
	moveq	#SFX_HOHO,d0
	bsr	sfx_play
	clr.w	fade
	move.w	#16,fade_target
	bsr	flush_input
	lea	a3t_ready,a0
	move.w	a3_level,d0
	add.b	#'1',d0
	move.b	d0,a3t_readyn
	bsr	a3_message
	move.w	#90,d7
.rdy	bsr	a3_frame
	subq.w	#1,d7
	bne.s	.rdy
	bsr	flush_input

.loop	bsr	a3_frame
	moveq	#3,d0
	bsr	game_keys
	cmp.w	#1,d0
	beq	.quit
	cmp.w	#2,d0
	beq	.clear
	bsr	a3_logic
	tst.w	d0
	beq.s	.loop
	cmp.w	#1,d0
	beq.s	.clear
	cmp.w	#2,d0
	beq.s	.away
	moveq	#R_GAMEOVER,d7			; 3: no lives left
	bra.s	.out
.away	lea	a3t_away,a0
	bsr	a3_message
	moveq	#SFX_HURT,d0
	bsr	sfx_play
	bsr	lose_life
	bsr	a3_draw_hud
	moveq	#R_RETRY,d7
	tst.w	lives
	bne.s	.out
	moveq	#R_GAMEOVER,d7
	bra.s	.out
.clear	lea	a3t_clear,a0
	bsr	a3_message
	moveq	#SFX_JINGLE,d0
	bsr	sfx_play
	moveq	#R_CLEAR,d7
	bra.s	.out
.quit	moveq	#R_QUIT,d7
	bra.s	.fade
.out	move.w	#130,d6
.w	bsr	a3_frame
	subq.w	#1,d6
	bne.s	.w
.fade	clr.w	fade_target
.f	bsr	a3_frame
	tst.w	fade
	bne.s	.f
	moveq	#0,d0
	bsr	wind_set
	clr.w	wind_bells
	clr.w	wind
	move.w	d7,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

; ---------------------------------------------------------------------------
; street rows
; ---------------------------------------------------------------------------
; draw the rows that are needed above the screen
a3_fill_rows:
	movem.l	d0-d2,-(sp)
.l	move.w	a3_nextrow,d0
	move.w	a3_nblocks,d1
	mulu.w	#6,d1
	cmp.w	d1,d0
	bhs.s	.x
	lsl.w	#4,d0				; first line of the row
	move.l	a3_S,d2
	swap	d2				; S (integer lines)
	add.w	#VIEW_H+16,d2
	cmp.w	d2,d0
	bhi.s	.x
	move.w	a3_nextrow,d0
	bsr	a3_draw_row
	addq.w	#1,a3_nextrow
	bra.s	.l
.x	movem.l	(sp)+,d0-d2
	rts

; draw tile row d0 (16 lines) into both copies of the ring
a3_draw_row:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	d0,d7				; t
	ext.l	d0
	divu.w	#6,d0
	move.w	d0,d6				; block k
	swap	d0
	move.w	d0,d5				; row in the block from the bottom
	; ring line of the top of this row: RING-16-16*(t mod 14)
	moveq	#0,d0
	move.w	d7,d0
	divu.w	#RING/16,d0
	swap	d0
	lsl.w	#4,d0
	move.w	#RING-16,d4
	sub.w	d0,d4				; d4 = ring line
	; block data
	move.l	a3_blocks,a4
	move.w	d6,d0
	lsl.w	#2,d0
	add.w	d0,a4				; a4 = block entry
	; image row in the block pictures: 80 - 16*rr
	moveq	#5,d3
	sub.w	d5,d3
	lsl.w	#4,d3				; image row
	moveq	#0,d2				; copy 0 / RING
.copy	move.w	d4,d1
	add.w	d2,d1				; dest line
	mulu.w	#STRIDE,d1
	lea	A3_STREET,a3
	add.l	d1,a3				; dest line address
	; left block
	moveq	#0,d0
	move.b	(a4),d0
	moveq	#0,d1
	bsr	a3_blockimg			; a0 = picture
	move.w	d3,d0
	mulu.w	#48,d0
	add.l	d0,a0
	move.l	a3,a1
	movem.l	d2-d3,-(sp)
	moveq	#6,d0
	moveq	#64,d1
	moveq	#0,d2
	moveq	#28,d3
	bsr	blit_copy
	movem.l	(sp)+,d2-d3
	moveq	#0,d1
	bsr	a3_lit_windows
	; road: rows (48 - 16*(t mod 4))
	move.w	d7,d0
	and.w	#3,d0
	lsl.w	#4,d0
	moveq	#48,d1
	sub.w	d0,d1
	mulu.w	#64,d1
	lea	blk_road,a0
	add.l	d1,a0
	lea	12(a3),a1
	movem.l	d2-d3,-(sp)
	moveq	#8,d0
	moveq	#64,d1
	moveq	#0,d2
	moveq	#24,d3
	bsr	blit_copy
	movem.l	(sp)+,d2-d3
	; right block
	moveq	#0,d0
	move.b	1(a4),d0
	moveq	#1,d1
	bsr	a3_blockimg
	move.w	d3,d0
	mulu.w	#48,d0
	add.l	d0,a0
	lea	28(a3),a1
	movem.l	d2-d3,-(sp)
	moveq	#6,d0
	moveq	#64,d1
	moveq	#0,d2
	moveq	#28,d3
	bsr	blit_copy
	movem.l	(sp)+,d2-d3
	moveq	#1,d1
	bsr	a3_lit_windows
	bsr	blit_wait
	; --- icons on this row
	move.w	d4,d1
	add.w	d2,d1				; dest line (y for bob_stamp)
	lea	A3_STREET,a2
	tst.w	d5
	bne.s	.noic
	; stockings / presents at the doors (bottom row of a block)
	lea	a3_house,a0
	move.w	d6,d0
	add.w	d0,d0
	btst	#0,(a0,d0.w)
	beq.s	.nl
	lea	ic_stocking,a1
	btst	#1,(a0,d0.w)
	beq.s	.l1
	lea	ic_done,a1
.l1	move.w	d0,-(sp)
	moveq	#76,d0
	bsr	bob_stamp
	move.w	(sp)+,d0
.nl	btst	#0,1(a0,d0.w)
	beq.s	.noic
	lea	ic_stocking,a1
	btst	#1,1(a0,d0.w)
	beq.s	.r1
	lea	ic_done,a1
.r1	move.w	#228,d0
	bsr	bob_stamp
.noic	; obstacles in the middle row
	cmp.w	#3,d5
	bne.s	.noob
	moveq	#0,d0
	move.b	2(a4),d0
	beq.s	.noob
	cmp.b	#COOKIES,d0
	blo.s	.ob0
	lea	a3_taken,a1			; cookies / nose already taken?
	tst.b	(a1,d6.w)
	bne.s	.noob
.ob0	subq.w	#1,d0
	lsl.w	#2,d0
	lea	obstacle_icons,a1
	move.l	(a1,d0.w),a1
.ob	moveq	#0,d0
	move.b	3(a4),d0
	lsl.w	#4,d0
	bsr	bob_stamp
.noob	tst.w	d2
	bne.s	.done
	move.w	#RING,d2
	bra	.copy
.done	movem.l	(sp)+,d0-d7/a0-a4
	rts

; the lit windows of a house that got its present (patches over the dark
; windows): d1 = side, d3 = image row, a3 = dest line, a4 = block entry, d6 = block
a3_lit_windows:
	movem.l	d0-d7/a0-a2,-(sp)
	moveq	#0,d0
	move.b	(a4,d1.w),d0
	and.w	#$7f,d0
	cmp.w	#YARD1,d0
	bhs	.x
	lea	a3_house,a0
	move.w	d6,d2
	add.w	d2,d2
	add.w	d1,d2
	btst	#1,(a0,d2.w)
	beq	.x
	add.w	d0,d0
	add.w	d1,d0
	lsl.w	#2,d0
	lea	win_tabs,a0
	move.l	(a0,d0.w),a0
	moveq	#0,d5
	tst.w	d1
	beq.s	.l
	moveq	#28,d5				; right blocks start at byte 28
.l	move.w	(a0)+,d7
	subq.w	#1,d7
	bmi	.x
.p	movem.l	d3/d5/d7/a0,-(sp)
	move.w	(a0)+,d0			; y0
	move.w	(a0)+,d1			; lines
	move.w	(a0)+,d2			; first word
	move.w	(a0)+,d4			; words
	move.l	(a0),a1				; patch
	add.w	d0,d1				; end of the patch
	move.w	d3,d6
	add.w	#16,d6				; end of this row
	cmp.w	d6,d1
	ble.s	.e1
	move.w	d6,d1
.e1	move.w	d0,d6
	cmp.w	d3,d6
	bge.s	.s1
	move.w	d3,d6
.s1	cmp.w	d1,d6
	bge.s	.skip
	sub.w	d6,d1				; lines to copy
	move.w	d6,d7
	sub.w	d0,d7
	mulu.w	d4,d7
	lsl.l	#3,d7				; x 4 planes x 2 bytes
	lea	(a1,d7.l),a0
	sub.w	d3,d6
	mulu.w	#STRIDE,d6
	lea	(a3,d6.l),a1
	add.w	d5,a1
	add.w	d2,a1
	add.w	d2,a1
	move.w	d4,d0
	lsl.w	#2,d1
	moveq	#0,d2
	moveq	#PLROW,d3
	sub.w	d4,d3
	sub.w	d4,d3
	bsr	blit_copy
.skip	movem.l	(sp)+,d3/d5/d7/a0
	lea	12(a0),a0
	dbra	d7,.p
	bsr	blit_wait
.x	movem.l	(sp)+,d0-d7/a0-a2
	rts

; redraw the rows of block d0 that are still in the ring
a3_redraw_block:
	movem.l	d0-d3,-(sp)
	mulu.w	#6,d0
	move.w	d0,d2
	move.w	a3_nextrow,d1
	sub.w	#RING/16-1,d1
	moveq	#5,d3
.r	cmp.w	d1,d2
	blt.s	.n
	cmp.w	a3_nextrow,d2
	bge.s	.n
	move.w	d2,d0
	bsr	a3_draw_row
.n	addq.w	#1,d2
	dbra	d3,.r
	movem.l	(sp)+,d0-d3
	rts

; the sleigh bells loop (Santa is near)
a3_bells_on:
	move.l	d0,-(sp)
	moveq	#0,d0
	bsr	wind_set
	move.w	#1,wind_bells
	moveq	#BELLS_VOLUME,d0
	bsr	wind_set
	move.l	(sp)+,d0
	rts

; milk and cookies on the pavement, Rudolph's red nose on the road
a3_pickups:
	movem.l	d0-d4/a0-a1,-(sp)
	move.w	a3_y,d1
	add.w	#16,d1
	bsr	a3_screen2world
	ext.l	d1
	bmi	.x
	divu.w	#96,d1
	cmp.w	a3_nblocks,d1
	bhs	.x
	move.w	d1,d2				; block
	move.l	a3_blocks,a0
	move.w	d2,d0
	lsl.w	#2,d0
	add.w	d0,a0
	moveq	#0,d3
	move.b	2(a0),d3
	cmp.w	#COOKIES,d3
	blo	.x
	lea	a3_taken,a1
	tst.b	(a1,d2.w)
	bne	.x
	swap	d1				; line in the block
	cmp.w	#42,d1
	blo	.x
	cmp.w	#70,d1
	bhi	.x
	moveq	#0,d0
	move.b	3(a0),d0
	lsl.w	#4,d0
	move.w	a3_x,d1
	lsr.w	#4,d1
	sub.w	d0,d1
	bpl.s	.p
	neg.w	d1
.p	cmp.w	#14,d1
	bhs	.x
	st	(a1,d2.w)			; taken
	cmp.w	#NOSE,d3
	beq.s	.nose
	; milk and cookies: points, every 3rd plate an extra life
	move.l	#COOKIE_POINTS,d0
	bsr	add_score
	addq.w	#1,a3_cookies
	move.w	a3_cookies,d0
	ext.l	d0
	divu.w	#COOKIE_LIFE_EVERY,d0
	swap	d0
	tst.w	d0
	bne.s	.c1
	cmp.w	#MAX_LIVES,lives
	bhs.s	.c1
	addq.w	#1,lives
	moveq	#SFX_LIFE,d0
	bsr	sfx_play
	lea	a3t_cookie2,a0
	bra.s	.msg
.c1	moveq	#SFX_COOKIE,d0
	bsr	sfx_play
	lea	a3t_cookie,a0
	bra.s	.msg
.nose	move.w	#NOSE_TIME,a3_nose
	move.l	#NOSE_POINTS,d0
	bsr	add_score
	moveq	#SFX_NOSE,d0
	bsr	sfx_play
	lea	a3t_nose,a0
.msg	bsr	a3_message
	bsr	a3_draw_hud
	; the plate / nose goes: redraw its row
	move.w	d2,d0
	mulu.w	#6,d0
	addq.w	#3,d0
	move.w	a3_nextrow,d1
	sub.w	#RING/16-1,d1
	cmp.w	d1,d0
	blt.s	.x
	bsr	a3_draw_row
.x	movem.l	(sp)+,d0-d4/a0-a1
	rts

; chimney smoke: the puffs rise; every 20 frames a chimney on the screen puffs
a3_smoke:
	movem.l	d0-d7/a0-a1,-(sp)
	lea	a3_puff,a0
	moveq	#A3_MAXPUFF-1,d7
.m	tst.w	(a0)
	beq.s	.mn
	addq.w	#1,(a0)
	cmp.w	#56,(a0)
	blo.s	.al
	clr.w	(a0)
	bra.s	.mn
.al	move.w	(a0),d0
	and.w	#1,d0
	add.w	d0,4(a0)			; rises a line every 2 frames
	move.w	a3_wind,d0
	asr.w	#3,d0
	add.w	d0,2(a0)
.mn	addq.l	#8,a0
	dbra	d7,.m
	move.w	a3_t,d0
	ext.l	d0
	divu.w	#20,d0
	swap	d0
	tst.w	d0
	bne	.x
	swap	d0
	move.w	d0,d6				; turn number
	move.l	a3_S,d1
	swap	d1
	and.l	#$ffff,d1
	divu.w	#96,d1
	move.w	d1,d4				; lowest block on screen
	move.l	a3_S,d1
	swap	d1
	add.w	#VIEW_H,d1
	and.l	#$ffff,d1
	divu.w	#96,d1
	move.w	d1,d5				; highest block on screen
	cmp.w	a3_nblocks,d5
	blo.s	.k1
	move.w	a3_nblocks,d5
	subq.w	#1,d5
.k1	move.w	d5,d0
	sub.w	d4,d0
	addq.w	#1,d0				; blocks on the screen
	moveq	#0,d1
	move.w	d6,d1
	divu.w	d0,d1
	move.w	d1,d3				; quotient: side (bit 0), chimney (bit 1)
	swap	d1
	add.w	d4,d1				; the block
	move.w	d1,d5
	move.l	a3_blocks,a0
	lsl.w	#2,d1
	add.w	d1,a0
	moveq	#0,d2				; side
	btst	#0,d3
	beq.s	.sd
	moveq	#1,d2
.sd	moveq	#0,d0
	move.b	(a0,d2.w),d0
	and.w	#$7f,d0
	cmp.w	#YARD1,d0
	bhs	.x
	mulu.w	#10,d0
	lea	chimneys,a1
	add.w	d0,a1				; dc.w count, x, top, x, top
	moveq	#0,d1
	cmp.w	#2,(a1)
	blo.s	.c0
	btst	#1,d3
	beq.s	.c0
	moveq	#4,d1
.c0	move.w	2(a1,d1.w),d0			; x in the picture
	move.w	4(a1,d1.w),d1			; top line in the picture
	tst.w	d2
	beq.s	.lft
	neg.w	d0
	add.w	#95+224,d0
.lft	subq.w	#8,d0
	; world line of the chimney top
	mulu.w	#96,d5
	add.w	#95+2,d5
	sub.w	d1,d5
	; a free puff
	lea	a3_puff,a0
	moveq	#A3_MAXPUFF-1,d7
.f	tst.w	(a0)
	beq.s	.new
	addq.l	#8,a0
	dbra	d7,.f
	bra.s	.x
.new	move.w	#1,(a0)
	move.w	d0,2(a0)
	move.w	d5,4(a0)
.x	movem.l	(sp)+,d0-d7/a0-a1
	rts

; sprite pair 2: the Star (sky), the thrown presents and the smoke puffs,
; sorted top to bottom (a puff that would hide a present is left out)
a3_pair2:
	movem.l	d0-d7/a0-a2,-(sp)
	lea	a3_p2,a2
	moveq	#0,d7
	move.w	#4,(a2)+			; the Star in the corner of the sky
	move.w	#6,(a2)+
	lea	star1,a1
	btst	#4,framecnt+1
	beq.s	.st
	lea	star2,a1
.st	move.l	a1,(a2)+
	addq.w	#1,d7
	lea	a3_throw,a0
	moveq	#A3_MAXTHROW-1,d6
.t	tst.w	(a0)
	beq.s	.tn
	move.w	4(a0),d1
	bsr	a3_world2screen
	subq.w	#5,d1
	cmp.w	#SKY_H,d1
	blt.s	.tn
	move.w	d1,(a2)+
	move.w	2(a0),(a2)+
	move.l	#present_red,(a2)+
	addq.w	#1,d7
.tn	addq.l	#8,a0
	dbra	d6,.t
	move.w	d7,d5				; entries 1..d5-1 are presents
	lea	a3_puff,a0
	moveq	#A3_MAXPUFF-1,d6
.p	tst.w	(a0)
	beq	.pn
	move.w	4(a0),d1
	bsr	a3_world2screen
	sub.w	#10,d1
	cmp.w	#SKY_H,d1
	blt.s	.pn
	cmp.w	#SKY_H+VIEW_H-12,d1
	bgt.s	.pn
	lea	a3_p2+8,a1
	move.w	d5,d4
	subq.w	#2,d4
	bmi.s	.ok
.ov	move.w	(a1),d0
	sub.w	d1,d0
	bpl.s	.ab
	neg.w	d0
.ab	cmp.w	#20,d0
	blo.s	.pn
	addq.l	#8,a1
	dbra	d4,.ov
.ok	move.w	d1,(a2)+
	move.w	2(a0),(a2)+
	lea	puff_small,a1
	cmp.w	#18,(a0)
	blo.s	.ps
	lea	puff_big,a1
.ps	move.l	a1,(a2)+
	addq.w	#1,d7
.pn	addq.l	#8,a0
	dbra	d6,.p
	; draw them top to bottom
	move.w	d7,d6				; to draw
.dr	tst.w	d6
	beq.s	.x
	lea	a3_p2,a0
	move.l	a0,a2
	move.w	#$7fff,d3
	move.w	d7,d4
	subq.w	#1,d4
.mn	cmp.w	(a0),d3
	ble.s	.nm
	move.w	(a0),d3
	move.l	a0,a2
.nm	addq.l	#8,a0
	dbra	d4,.mn
	move.w	(a2),d1
	move.w	2(a2),d0
	move.l	4(a2),a1
	move.w	#$7fff,(a2)
	moveq	#2,d2
	bsr	spr_pair
	subq.w	#1,d6
	bra.s	.dr
.x	movem.l	(sp)+,d0-d7/a0-a2
	rts

; d0 = block type (with GIFT bit), d1 = 0 left / 1 right -> a0 = picture
a3_blockimg:
	and.w	#$7f,d0
	cmp.w	#YARD1,d0
	blo.s	.h
	lea	blk_yard0,a0
	beq.s	.x
	lea	blk_yard1,a0
	rts
.h	lsl.w	#3,d0
	add.w	d1,d0
	add.w	d1,d0
	add.w	d1,d0
	add.w	d1,d0
	lea	house_imgs,a0
	move.l	(a0,d0.w),a0
.x	rts

; ---------------------------------------------------------------------------
; logic: d0 = 0 go on, 1 street done, 2 Santa got away, 3 game over
; ---------------------------------------------------------------------------
a3_logic:
	movem.l	d1-d7/a0-a4,-(sp)
	addq.w	#1,a3_t
	tst.w	a3_msgt
	beq.s	.m
	subq.w	#1,a3_msgt
	bne.s	.m
	bsr	a3_draw_hud
.m	tst.w	a3_invuln
	beq.s	.inv
	subq.w	#1,a3_invuln
.inv	tst.w	a3_throwanim
	beq.s	.ta
	subq.w	#1,a3_throwanim
.ta	tst.w	a3_nose				; Rudolph's nose lights the street
	beq.s	.nz
	subq.w	#1,a3_nose
.nz	bsr	a3_smoke	; --- the end of the street
	tst.w	a3_end
	beq.s	.noend
	subq.w	#1,a3_end
	bne	.ok
	move.w	a3_delivered,d0
	cmp.w	a3_needed,d0
	bhs	.done
	moveq	#2,d0
	bra	.x
.noend	; --- wind gusts
	tst.w	a3_haswind
	beq.s	.nowind
	addq.w	#1,a3_windt
	cmp.w	#330,a3_windt
	blo.s	.wg
	clr.w	a3_windt
	clr.w	a3_wind
	clr.w	wind
	bsr	a3_bells_on
	bra.s	.nowind
.wg	cmp.w	#230,a3_windt
	bne.s	.nowind
	move.w	#10,a3_wind
	move.w	#40,wind
	btst	#0,a3_t+1
	beq.s	.wr
	move.w	#-10,a3_wind
	move.w	#-40,wind
.wr	moveq	#0,d0
	bsr	wind_set
	clr.w	wind_bells
	moveq	#WIND_VOLUME*4,d0
	bsr	wind_set
	lea	a3t_wind,a0
	bsr	a3_message
.nowind	; --- the elf
	move.w	joy,d1
	move.w	#SCROLL_SPEED,d2		; scroll speed
	move.w	#170,d3				; where the elf drifts to
	btst	#J_UP,d1
	beq.s	.nu
	add.w	d2,d2
	move.w	#120,d3
.nu	btst	#J_DOWN,d1
	beq.s	.nd
	lsr.w	#1,d2
	move.w	#192,d3
.nd	move.w	d2,a3_speed
	move.w	a3_y,d0
	cmp.w	d3,d0
	beq.s	.yy
	blt.s	.yd
	subq.w	#1,a3_y
	bra.s	.yy
.yd	addq.w	#1,a3_y
.yy	; steering with momentum (less grip on ice)
	moveq	#6,d4				; acceleration
	moveq	#3,d5				; friction shift
	bsr	a3_on_ice
	beq.s	.ni
	moveq	#1,d4
	moveq	#6,d5
.ni	btst	#J_LEFT,d1
	beq.s	.sl
	sub.w	d4,a3_vx
	move.w	#-1,a3_dir
.sl	btst	#J_RIGHT,d1
	beq.s	.sr
	add.w	d4,a3_vx
	move.w	#1,a3_dir
.sr	move.w	a3_vx,d0
	move.w	d0,d6
	asr.w	d5,d6
	sub.w	d6,d0				; friction
	cmp.w	#56,d0
	ble.s	.v1
	moveq	#56,d0
.v1	cmp.w	#-56,d0
	bge.s	.v2
	moveq	#-56,d0
.v2	move.w	d0,a3_vx
	add.w	a3_wind,d0
	add.w	d0,a3_x
	move.w	a3_x,d0
	cmp.w	#96<<4,d0
	bge.s	.x1
	move.w	#96<<4,a3_x
	clr.w	a3_vx
.x1	cmp.w	#208<<4,d0
	ble.s	.x2
	move.w	#208<<4,a3_x
	clr.w	a3_vx
.x2	; --- scroll
	move.l	a3_S,d0
	moveq	#0,d1
	move.w	a3_speed,d1
	lsl.l	#8,d1
	lsl.l	#4,d1				; 1/16 px -> 16.16
	add.l	d1,d0
	move.l	d0,d1
	swap	d1
	move.w	a3_total,d2
	sub.w	#VIEW_H,d2
	cmp.w	d2,d1
	blo.s	.sc
	move.w	d2,d0
	swap	d0
	clr.w	d0
	move.w	#100,a3_end
.sc	move.l	d0,a3_S
	bsr	a3_fill_rows
	bsr	a3_check_missed
	; --- milk and cookies, Rudolph's nose
	bsr	a3_pickups
	; --- obstacles
	bsr	a3_hit_snowman
	beq.s	.nos
	tst.w	a3_invuln
	bne.s	.nos
	lea	a3t_crash,a0
	bsr	a3_hurt
	bne	.over
.nos	; --- Santa drops presents
	subq.w	#1,a3_droptimer
	bne.s	.nodrop
	move.w	a3_dropint,a3_droptimer
	move.w	a3_dropped,d0
	cmp.w	a3_presents,d0
	bhs.s	.nodrop
	lea	a3_fall,a0
	moveq	#A3_MAXFALL-1,d1
.fd	tst.w	(a0)
	beq.s	.fnew
	addq.l	#8,a0
	dbra	d1,.fd
	bra.s	.nodrop
.fnew	addq.w	#1,a3_dropped
	move.w	a3_sx,d0
	add.w	#20,d0
	tst.w	a3_sdir
	bpl.s	.fr
	add.w	#SLEIGH_W-56,d0
.fr	move.w	d0,2(a0)			; x
	move.w	#(SKY_H-6)<<4,4(a0)		; y (1/16)
	move.w	a3_dropped,d0
	and.w	#3,d0
	addq.w	#1,d0
	move.w	d0,(a0)				; active + colour
	move.w	#4,6(a0)			; vy
.nodrop	; --- falling presents
	lea	a3_fall,a0
	moveq	#A3_MAXFALL-1,d7
.fl	tst.w	(a0)
	beq	.fn
	addq.w	#3,6(a0)
	cmp.w	#52,6(a0)
	ble.s	.fv
	move.w	#52,6(a0)
.fv	move.w	6(a0),d0
	add.w	d0,4(a0)
	move.w	a3_wind,d0
	asr.w	#3,d0
	add.w	d0,2(a0)
	move.w	4(a0),d1
	lsr.w	#4,d1				; y
	cmp.w	#SKY_H+VIEW_H,d1
	blo.s	.fc
	clr.w	(a0)				; missed
	bra.s	.fn
.fc	; caught?
	move.w	a3_x,d0
	lsr.w	#4,d0
	sub.w	2(a0),d0
	bpl.s	.a1
	neg.w	d0
.a1	cmp.w	#14,d0
	bhs.s	.fn
	move.w	a3_y,d0
	sub.w	d1,d0
	addq.w	#4,d0
	bpl.s	.a2
	neg.w	d0
.a2	cmp.w	#14,d0
	bhs.s	.fn
	clr.w	(a0)
	addq.w	#1,a3_caught
	cmp.w	#MAX_GIFTS,a3_gifts
	bhs.s	.full
	addq.w	#1,a3_gifts
.full	moveq	#CATCH_POINTS,d0
	bsr	add_score
	moveq	#SFX_CATCH,d0
	bsr	sfx_play
	bsr	a3_draw_hud
.fn	addq.l	#8,a0
	dbra	d7,.fl
	; --- throw
	btst	#J_FIRE,joynew+1
	beq	.nothrow
	tst.w	a3_gifts
	bne.s	.th
	lea	a3t_empty,a0
	bsr	a3_message
	bra	.nothrow
.th	lea	a3_throw,a0
	moveq	#A3_MAXTHROW-1,d1
.tf	tst.w	(a0)
	beq.s	.tnew
	addq.l	#8,a0
	dbra	d1,.tf
	bra	.nothrow
.tnew	subq.w	#1,a3_gifts
	move.w	#10,a3_throwanim
	bsr	a3_aim				; throw to the side that wants a present
	tst.w	d0
	bmi.s	.tdir
	add.w	d0,d0
	subq.w	#1,d0				; 0 -> -1 (left), 1 -> 1 (right)
	move.w	d0,a3_dir
.tdir	move.w	a3_dir,d0
	move.w	d0,(a0)				; -1 / 1 = direction (active)
	move.w	a3_x,d1
	lsr.w	#4,d1
	move.w	d1,2(a0)			; x
	; world line of the elf's middle
	move.w	a3_y,d1
	add.w	#10,d1
	bsr	a3_screen2world
	move.w	d1,4(a0)
	clr.w	6(a0)				; wind drift (1/16)
	moveq	#SFX_THROW,d0
	bsr	sfx_play
	bsr	a3_draw_hud
.nothrow
	; --- thrown presents fly to the houses
	lea	a3_throw,a0
	moveq	#A3_MAXTHROW-1,d7
.tl	move.w	(a0),d0
	beq	.tn
	muls.w	#7,d0
	add.w	d0,2(a0)
	move.w	a3_wind,d0
	add.w	d0,6(a0)
	move.w	6(a0),d0
	asr.w	#4,d0
	beq.s	.tw
	add.w	d0,4(a0)
	and.w	#15,6(a0)
.tw	move.w	2(a0),d0
	tst.w	(a0)
	bmi.s	.tleft
	cmp.w	#A3_RIGHTFACE,d0
	blt.s	.tn
	moveq	#1,d2				; right side
	bra.s	.thit
.tleft	cmp.w	#A3_LEFTFACE,d0
	bgt.s	.tn
	moveq	#0,d2
.thit	clr.w	(a0)
	move.w	4(a0),d1			; world line
	bsr	a3_resolve			; d0 = 0 ok, 1 = hurt -> game over check
	tst.w	d0
	bne	.over
.tn	addq.l	#8,a0
	dbra	d7,.tl
	bsr	a3_hint
	; --- the sleigh flies to and fro
	move.w	a3_t,d0
	add.w	d0,d0
	and.w	#510,d0
	lea	sintab,a0
	move.w	(a0,d0.w),d0			; -64..64
	move.w	d0,d1
	asr.w	#2,d1
	add.w	d1,d0				; -80..80
	add.w	#(320-SLEIGH_W)/2-16,d0
	and.w	#$fffe,d0
	move.w	a3_sx,d1
	move.w	d0,a3_sx
	sub.w	d1,d0
	beq.s	.ok
	move.w	d0,a3_sdir
.ok	moveq	#0,d0
	bra.s	.x
.done	moveq	#1,d0
	bra.s	.x
.over	moveq	#3,d0
.x	movem.l	(sp)+,d1-d7/a0-a4
	rts


; which side wants a present at the elf's height? d0 = 0 left, 1 right, -1 none
; d1 = 1 when the elf is level with its door or chimney (throw now!)
a3_aim:
	movem.l	d2-d6/a0-a1,-(sp)
	move.w	a3_y,d1
	add.w	#12,d1
	bsr	a3_screen2world
	moveq	#-1,d0
	moveq	#0,d6
	ext.l	d1
	bmi.s	.x
	divu.w	#96,d1
	cmp.w	a3_nblocks,d1
	bhs.s	.x
	move.w	d1,d2				; block
	swap	d1				; line in the block
	moveq	#0,d6
	cmp.w	#30,d1
	blo.s	.lv
	cmp.w	#56,d1
	blo.s	.nl
.lv	moveq	#1,d6				; level with the door / chimney
.nl	lea	a3_house,a0
	add.w	d2,d2
	moveq	#0,d3
.s	move.b	(a0,d2.w),d4
	and.b	#3,d4
	cmp.b	#1,d4				; wants one, not delivered
	bne.s	.n
	move.w	d3,d0
	bra.s	.x
.n	addq.w	#1,d2
	addq.w	#1,d3
	cmp.w	#2,d3
	blo.s	.s
	moveq	#0,d6
.x	move.w	d6,d1
	movem.l	(sp)+,d2-d6/a0-a1
	rts

; "THROW NOW!" hints in the first streets
a3_hint:
	movem.l	d0-d2/a0,-(sp)
	cmp.w	#HINT_STREETS,a3_level
	bhs.s	.x
	bsr	a3_aim
	moveq	#0,d2				; hint: 0 none, 1 left, 2 right
	tst.w	d0
	bmi.s	.h
	tst.w	d1
	beq.s	.h
	move.w	d0,d2
	addq.w	#1,d2
.h	cmp.w	a3_hintcur,d2
	beq.s	.x
	; only replace another hint or an empty line
	tst.w	a3_hintcur
	bne.s	.ok
	tst.w	a3_msgt
	bne.s	.x
.ok	move.w	d2,a3_hintcur
	tst.w	d2
	bne.s	.show
	clr.w	a3_msgt
	bsr	a3_draw_hud
	bra.s	.x
.show	lea	a3t_left,a0
	cmp.w	#1,d2
	beq.s	.m
	lea	a3t_right,a0
.m	bsr	a3_message
	move.w	#2000,a3_msgt
.x	movem.l	(sp)+,d0-d2/a0
	rts

; screen line d1 -> world line d1
a3_screen2world:
	move.l	d0,-(sp)
	sub.w	#SKY_H,d1
	neg.w	d1
	add.w	#VIEW_H-1,d1
	move.l	a3_S,d0
	swap	d0
	add.w	d0,d1
	move.l	(sp)+,d0
	rts

; world line d1 -> screen line d1
a3_world2screen:
	move.l	d0,-(sp)
	move.l	a3_S,d0
	swap	d0
	sub.w	d0,d1
	neg.w	d1
	add.w	#VIEW_H-1+SKY_H,d1
	move.l	(sp)+,d0
	rts

; a present hits side d2 (0 left / 1 right) at world line d1
; d0 = 0, or 1 when the elf lost his last life
a3_resolve:
	movem.l	d1-d7/a0-a2,-(sp)
	ext.l	d1
	bmi	.lost
	divu.w	#96,d1
	move.w	d1,d6				; block
	cmp.w	a3_nblocks,d6
	bhs	.lost
	swap	d1				; line in the block (0 = bottom)
	move.l	a3_blocks,a0
	move.w	d6,d0
	lsl.w	#2,d0
	moveq	#0,d3
	move.b	(a0,d0.w),d3
	tst.w	d2
	beq.s	.l
	move.b	1(a0,d0.w),d3
.l	and.w	#$7f,d3
	cmp.w	#YARD1,d3
	bhs	.lost				; a garden: it lands in the snow
	lea	a3_house,a1
	move.w	d6,d0
	add.w	d0,d0
	add.w	d2,d0
	lea	(a1,d0.w),a1			; this house's flags
	cmp.w	#30,d1
	blo.s	.good				; the door
	cmp.w	#56,d1
	bhs.s	.good				; the chimney / roof
	tst.w	a3_nose				; Rudolph lights the way: no broken windows
	bne.s	.good
	; a window!
	moveq	#SFX_SMASH,d0
	bsr	sfx_play
	tst.w	a3_level
	bne.s	.win2
	lea	a3t_window1,a0			; street 1: no life lost
	bsr	a3_message
	bra	.ok
.win2	lea	a3t_window,a0
	bsr	a3_hurt
	bne	.dead
	bra	.ok
.good	btst	#0,(a1)
	beq.s	.wrong
	btst	#1,(a1)
	bne.s	.has
	bset	#1,(a1)
	addq.w	#1,a3_delivered
	move.l	#GIFT_POINTS,d0
	bsr	add_score
	moveq	#SFX_DELIVER,d0
	cmp.w	#56,d1
	blo.s	.door
	moveq	#SFX_POP,d0			; down the chimney: pop!
.door	bsr	sfx_play
	lea	a3t_deliv,a0
	bsr	a3_message
	; redraw that block: the stocking becomes a present, the windows light up
	move.w	d6,d0
	bsr	a3_redraw_block
	bra.s	.ok
.has	lea	a3t_hasone,a0
	bsr	a3_message
	bra.s	.ok
.wrong	ifne	WRONG_HOUSE_LIFE
	moveq	#SFX_SMASH,d0
	bsr	sfx_play
	tst.w	a3_level
	bne.s	.wr2
	lea	a3t_wrong1,a0
	bsr	a3_message
	bra	.ok
.wr2	lea	a3t_wrong,a0
	bsr	a3_hurt
	bne.s	.dead
	endc
	bra.s	.ok
.lost	moveq	#SFX_DROP,d0
	bsr	sfx_play
.ok	moveq	#0,d0
	bra.s	.x
.dead	moveq	#1,d0
.x	movem.l	(sp)+,d1-d7/a0-a2
	rts

; lose a life with message a0. Z clear (bne) when no lives are left.
a3_hurt:
	movem.l	d0/a0,-(sp)
	bsr	a3_message
	moveq	#SFX_HURT,d0
	bsr	sfx_play
	move.w	#100,a3_invuln
	bsr	lose_life
	bsr	a3_draw_hud
	movem.l	(sp)+,d0/a0
	tst.w	lives
	beq.s	.dead
	cmp.w	d0,d0				; Z set: alive
	rts
.dead	moveq	#1,d0				; Z clear
	tst.w	d0
	rts

; houses that left the screen without their present cost a present
a3_check_missed:
	movem.l	d0-d3/a0,-(sp)
.l	move.w	a3_checked,d0
	cmp.w	a3_nblocks,d0
	bhs.s	.x
	addq.w	#1,d0
	mulu.w	#96,d0				; top of this block
	move.l	a3_S,d1
	swap	d1
	cmp.w	d0,d1
	blo.s	.x
	lea	a3_house,a0
	move.w	a3_checked,d0
	add.w	d0,d0
	moveq	#1,d3
.s	move.b	(a0,d0.w),d2
	and.b	#3,d2
	cmp.b	#1,d2				; wants one and did not get it
	bne.s	.n
	tst.w	a3_gifts
	beq.s	.n0
	subq.w	#1,a3_gifts
.n0	movem.l	d0-d1/a0,-(sp)
	lea	a3t_missed,a0
	bsr	a3_message
	moveq	#SFX_WRONG,d0
	bsr	sfx_play
	movem.l	(sp)+,d0-d1/a0
.n	addq.w	#1,d0
	dbra	d3,.s
	addq.w	#1,a3_checked
	bra.s	.l
.x	movem.l	(sp)+,d0-d3/a0
	rts

; Z clear when the elf is on an ice patch
a3_on_ice:
	movem.l	d0-d3/a0,-(sp)
	moveq	#ICE,d3
	bsr	a3_obstacle_at
	movem.l	(sp)+,d0-d3/a0
	rts
; Z clear when the elf hits a snowman
a3_hit_snowman:
	movem.l	d0-d3/a0,-(sp)
	moveq	#SNOWMAN,d3
	bsr	a3_obstacle_at
	movem.l	(sp)+,d0-d3/a0
	rts
; obstacle d3 under the elf? (checks the block at the elf's middle)
a3_obstacle_at:
	move.w	a3_y,d1
	add.w	#16,d1
	bsr	a3_screen2world
	ext.l	d1
	bmi.s	.no
	divu.w	#96,d1
	cmp.w	a3_nblocks,d1
	bhs.s	.no
	move.l	a3_blocks,a0
	move.w	d1,d0
	lsl.w	#2,d0
	add.w	d0,a0
	cmp.b	2(a0),d3
	bne.s	.no
	swap	d1				; line in the block
	cmp.w	#46,d1
	blo.s	.no
	cmp.w	#66,d1
	bhi.s	.no
	moveq	#0,d0
	move.b	3(a0),d0
	lsl.w	#4,d0				; obstacle x
	move.w	a3_x,d1
	lsr.w	#4,d1
	sub.w	d0,d1
	bpl.s	.p
	neg.w	d1
.p	cmp.w	#12,d1
	bhs.s	.no
	moveq	#1,d0				; Z clear
	rts
.no	cmp.w	d0,d0				; Z set
	rts

; message in the HUD (second line) for a while
a3_message:
	movem.l	d0-d4/a0-a1,-(sp)
	move.l	a0,-(sp)
	lea	hudband+32+17*STRIDE,a0
	lea	A3_HUD+17*STRIDE,a1
	moveq	#20,d0
	moveq	#9*4,d1
	moveq	#0,d2
	moveq	#0,d3
	bsr	blit_copy
	bsr	blit_wait
	move.l	(sp)+,a0
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#18,d1
	moveq	#2,d2
	moveq	#-1,d3
	moveq	#4,d4
	lea	A3_HUD,a1
	bsr	text_draw
	move.w	#90,a3_msgt
	clr.w	a3_hintcur
	movem.l	(sp)+,d0-d4/a0-a1
	rts

; SCORE 001120  PRESENTS 05/15  LIVES 3
; SACK 3  HOUSES 02/08  SANTA ########
a3_draw_hud:
	movem.l	d0-d7/a0-a3,-(sp)
	lea	linebuf,a1
	lea	t_score,a2
.c1	move.b	(a2)+,(a1)+
	bne.s	.c1
	subq.l	#1,a1
	move.l	score,d0
	moveq	#6,d1
	bsr	num_str
.c2	move.b	(a0)+,(a1)+
	bne.s	.c2
	subq.l	#1,a1
	lea	a3t_presents,a2
.c3	move.b	(a2)+,(a1)+
	bne.s	.c3
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a3_caught,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	#'/',(a1)+
	moveq	#0,d0
	move.w	a3_presents,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	lea	a3t_lives,a2
.c4	move.b	(a2)+,(a1)+
	bne.s	.c4
	subq.l	#1,a1
	move.w	lives,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#1,d0
	moveq	#6,d1
	moveq	#4,d2
	moveq	#9,d3
	moveq	#4,d4
	lea	A3_HUD,a1
	bsr	text_draw
	tst.w	a3_msgt
	bne	.x
	; line 2
	lea	linebuf,a1
	lea	a3t_sack,a2
.c5	move.b	(a2)+,(a1)+
	bne.s	.c5
	subq.l	#1,a1
	move.w	a3_gifts,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	lea	a3t_houses,a2
.c6	move.b	(a2)+,(a1)+
	bne.s	.c6
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a3_delivered,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	#'/',(a1)+
	moveq	#0,d0
	move.w	a3_needed,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	lea	a3t_santa,a2
.c7	move.b	(a2)+,(a1)+
	bne.s	.c7
	subq.l	#1,a1
	; distance bar: 10 marks, filled by the delivered presents
	move.w	a3_delivered,d0
	mulu.w	#10,d0
	divu.w	a3_needed,d0
	cmp.w	#10,d0
	bls.s	.b0
	moveq	#10,d0
.b0	moveq	#9,d1
	moveq	#0,d2
.b	move.b	#'=',d3
	cmp.w	d0,d2
	blo.s	.b1
	move.b	#'-',d3
.b1	move.b	d3,(a1)+
	addq.w	#1,d2
	dbra	d1,.b
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#1,d0
	moveq	#18,d1
	moveq	#5,d2
	moveq	#9,d3
	moveq	#4,d4
	lea	A3_HUD,a1
	bsr	text_draw
.x	movem.l	(sp)+,d0-d7/a0-a3
	rts

; ---------------------------------------------------------------------------
a3_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	; --- sprites
	bsr	spr_begin
	; the elf (blinks after a crash)
	move.w	a3_invuln,d0
	and.w	#4,d0
	bne.s	.noelf
	lea	sled1,a1
	move.w	framecnt,d0
	and.w	#8,d0
	beq.s	.e1
	lea	sled2,a1
.e1	move.w	framecnt,d0			; a breath cloud in the cold now and then
	and.w	#63,d0
	cmp.w	#12,d0
	bhs.s	.e0
	lea	sled1b,a1
	btst	#3,framecnt+1
	beq.s	.e0
	lea	sled2b,a1
.e0	tst.w	a3_throwanim
	beq.s	.e2
	lea	sled_throwr,a1
	tst.w	a3_dir
	bpl.s	.e2
	lea	sled_throwl,a1
.e2	move.w	a3_x,d0
	lsr.w	#4,d0
	move.w	a3_y,d1
	moveq	#0,d2
	bsr	spr_pair
.noelf	; falling presents (pair 1), top to bottom
	bsr	a3_sort_fall
	lea	a3_order,a2
.fp	move.l	(a2)+,d0
	beq.s	.fpe
	move.l	d0,a0
	move.w	(a0),d0
	subq.w	#1,d0
	lsl.w	#2,d0
	lea	present_imgs,a1
	move.l	(a1,d0.w),a1
	move.w	2(a0),d0
	move.w	4(a0),d1
	lsr.w	#4,d1
	moveq	#1,d2
	bsr	spr_pair
	bra.s	.fp
.fpe	; the Star, thrown presents and chimney smoke (pair 2)
	bsr	a3_pair2
	bsr	snow_draw
	bsr	spr_end
	; --- copper
	bsr	cb_begin
	lea	A3_SKY,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	skyband,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	lea	spr_palette,a1
	moveq	#16,d0
	moveq	#16,d1
	bsr	cb_palette
	lea	a3_skygrad,a1
	moveq	#0,d0
	moveq	#SKY_H,d1
	bsr	cb_gradient
	move.w	#SKY_H,d0
	bsr	cb_wait
	; the street: top line of the view in the ring
	move.l	a3_S,d0
	swap	d0
	add.w	#VIEW_H-1,d0
	ext.l	d0
	divu.w	#RING,d0
	swap	d0				; (S+VIEW_H-1) mod RING
	neg.w	d0
	add.w	#RING-1,d0
	mulu.w	#STRIDE,d0
	lea	A3_STREET,a1
	add.l	d0,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	; Rudolph's nose: the street lights up
	lea	act3pal,a1
	tst.w	a3_nose
	beq.s	.np
	lea	a3_pal,a2
	moveq	#11,d3
.nb	move.w	(a1)+,d2
	moveq	#3,d1
	bsr	col_add
	move.w	d2,(a2)+
	dbra	d3,.nb
	lea	a3_pal,a1
.np	moveq	#12,d0
	moveq	#0,d1
	bsr	cb_palette
	; the chasing lights on the houses (colours 12-14 take turns)
	move.w	framecnt,d0
	lsr.w	#3,d0
	ext.l	d0
	divu.w	#3,d0
	swap	d0
	lea	light_cols,a1
	moveq	#12,d3
.lc	move.w	d0,d1
	add.w	d1,d1
	move.w	(a1,d1.w),d2
	move.w	d0,-(sp)
	move.w	d3,d0
	bsr	cb_color
	move.w	(sp)+,d0
	addq.w	#1,d0
	cmp.w	#3,d0
	blo.s	.lw
	moveq	#0,d0
.lw	addq.w	#1,d3
	cmp.w	#15,d3
	blo.s	.lc
	move.w	framecnt,d0
	lsr.w	#2,d0
	and.w	#7,d0
	add.w	d0,d0
	lea	glow_tab,a1
	move.w	(a1,d0.w),d2
	moveq	#15,d0
	bsr	cb_color
	move.w	#SKY_H+VIEW_H,d0
	bsr	cb_wait
	lea	A3_HUD,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	hudband,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	bsr	cb_end
	bsr	frame_end
	; --- the sleigh in the sky band (before the beam gets there)
	bsr	a3_draw_sleigh
	movem.l	(sp)+,d0-d7/a0-a4
	rts

a3_draw_sleigh:
	movem.l	d0-d7/a0-a3,-(sp)
	; put the sky back where the sleigh was
	move.w	a3_osx,d0
	lsr.w	#4,d0				; first word
	move.w	#(SLEIGH_W+15)/16+1,d4		; words
	move.w	d0,d3
	add.w	d4,d3
	cmp.w	#20,d3
	bls.s	.wok
	sub.w	#20,d3
	sub.w	d3,d4
.wok	move.w	a3_sy,d1
	mulu.w	#STRIDE,d1
	add.w	d0,d0
	ext.l	d0
	add.l	d0,d1
	lea	skyband+32,a0
	add.l	d1,a0
	lea	A3_SKY,a1
	add.l	d1,a1
	move.w	d4,d0
	moveq	#SLEIGH_H*4,d1
	moveq	#PLROW,d2
	sub.w	d0,d2
	sub.w	d0,d2
	move.w	d2,d3
	bsr	blit_copy
	; the sleigh
	lea	bob_sleigh_r,a1
	tst.w	a3_sdir
	bpl.s	.r
	lea	bob_sleigh_l,a1
.r	move.w	a3_sx,d0
	move.w	a3_sy,d1
	lea	A3_SKY,a2
	bsr	bob_stamp
	move.w	a3_sx,a3_osx
	movem.l	(sp)+,d0-d7/a0-a3
	rts

; falling presents sorted by y -> a3_order (pointers, 0 ends)
a3_sort_fall:
	movem.l	d0-d3/a0-a3,-(sp)
	lea	a3_order,a1			; end of the list
	lea	a3_fall,a0
	moveq	#A3_MAXFALL-1,d3
.c	tst.w	(a0)
	beq.s	.n
	move.w	4(a0),d1
	move.l	a1,a2
.ins	cmp.l	#a3_order,a2
	beq.s	.put
	move.l	-4(a2),a3
	cmp.w	4(a3),d1
	bhs.s	.put
	move.l	a3,(a2)
	subq.l	#4,a2
	bra.s	.ins
.put	move.l	a0,(a2)
	addq.l	#4,a1
.n	addq.l	#8,a0
	dbra	d3,.c
	clr.l	(a1)
	movem.l	(sp)+,d0-d3/a0-a3
	rts

	section	act3data,data
house_imgs:	dc.l	blk_house0_l,blk_house0_r
		dc.l	blk_house1_l,blk_house1_r
		dc.l	blk_house2_l,blk_house2_r
present_imgs:	dc.l	present_red,present_green,present_blue,present_gold
obstacle_icons:	dc.l	ic_snowman,ic_ice,ic_cookies,ic_nose
win_tabs:	dc.l	win_house0_l,win_house0_r,win_house1_l,win_house1_r,win_house2_l,win_house2_r
; chimneys per house (left picture): count, x, top line, x, top line
chimneys:	dc.w	1,16,3,0,0
		dc.w	1,18,3,0,0
		dc.w	2,27,10,78,9
light_cols:	dc.w	$f33,$3d3,$fd3
a3_skygrad:	dc.w	$013,$014,$025,$026,$137
a3t_ready	dc.b	"STREET "
a3t_readyn	dc.b	"1 - CATCH SANTA STRONKIE!",0
a3t_away	dc.b	"OH NO! SANTA GOT AWAY!",0
a3t_clear	dc.b	"STREET DONE! WELL DONE!",0
a3t_wind	dc.b	"WHOOSH! A WIND GUST!",0
a3t_crash	dc.b	"OUCH! A SNOWMAN!",0
a3t_window	dc.b	"OOPS! A WINDOW!",0
a3t_window1	dc.b	"A WINDOW! AIM FOR DOOR OR CHIMNEY",0
a3t_wrong1	dc.b	"NO STOCKING HERE - NO PRESENT",0
a3t_left	dc.b	"<<< THROW NOW! (FIRE)",0
a3t_right	dc.b	"(FIRE) THROW NOW! >>>",0
a3t_wrong	dc.b	"WRONG HOUSE! NO STOCKING!",0
a3t_deliv	dc.b	"DELIVERED! MERRY CHRISTMAS!",0
a3t_hasone	dc.b	"THEY HAVE ONE ALREADY!",0
a3t_missed	dc.b	"MISSED A HOUSE!",0
a3t_empty	dc.b	"THE SACK IS EMPTY!",0
a3t_presents	dc.b	"  PRESENTS ",0
a3t_lives	dc.b	"  LIVES ",0
a3t_sack	dc.b	"SACK ",0
a3t_houses	dc.b	"  HOUSES ",0
a3t_santa	dc.b	"  SANTA ",0
a3t_cookie	dc.b	"MILK AND COOKIES! YUM!",0
a3t_cookie2	dc.b	"MILK AND COOKIES: AN EXTRA LIFE!",0
a3t_nose	dc.b	"RUDOLPH'S NOSE LIGHTS THE WAY!",0
	even

	section	act3bss,bss
a3_level	ds.w	1
a3_presents	ds.w	1
a3_needed	ds.w	1
a3_haswind	ds.w	1
a3_blocks	ds.l	1
a3_nblocks	ds.w	1
a3_gifthouses	ds.w	1
a3_total	ds.w	1
a3_house	ds.b	128
a3_S		ds.l	1
a3_speed	ds.w	1
a3_nextrow	ds.w	1
a3_checked	ds.w	1
a3_x		ds.w	1
a3_vx		ds.w	1
a3_y		ds.w	1
a3_dir		ds.w	1
a3_gifts	ds.w	1
a3_caught	ds.w	1
a3_dropped	ds.w	1
a3_delivered	ds.w	1
a3_invuln	ds.w	1
a3_throwanim	ds.w	1
a3_msgt		ds.w	1
a3_end		ds.w	1
a3_windt	ds.w	1
a3_wind		ds.w	1
a3_t		ds.w	1
a3_droptimer	ds.w	1
a3_dropint	ds.w	1
a3_sx		ds.w	1
a3_sy		ds.w	1
a3_osx		ds.w	1
a3_sdir		ds.w	1
a3_hintcur	ds.w	1
a3_fall		ds.w	A3_MAXFALL*4		; active/colour, x, y (1/16), vy
a3_throw	ds.w	A3_MAXTHROW*4		; dir, x, world line, drift
a3_order	ds.l	A3_MAXFALL+1
a3_nose		ds.w	1			; Rudolph's nose: frames left
a3_cookies	ds.w	1			; plates of cookies in this street
a3_taken	ds.b	64			; cookies / nose of a block taken
a3_puff		ds.w	A3_MAXPUFF*4		; age, x, world line, -
a3_p2		ds.w	(1+A3_MAXTHROW+A3_MAXPUFF)*4	; y, x, image (pair 2 list)
a3_pal		ds.w	12
