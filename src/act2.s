; ---------------------------------------------------------------------------
; act2.s - ACT 2: NAUGHTY OR NICE ("papers please")
; Top: picture 5 (the inspector at his desk). Below: the desk with the Big
; Book (left), the child's file (centre) and the two stamps (right).
; LEFT = NAUGHTY, RIGHT = NICE, UP = Big Book page, DOWN = next file.
; ---------------------------------------------------------------------------
A2_DESK		equ	bigbuf			; the desk bitmap (144 lines)
DESK_H		equ	256-DESK_TOP

	section	code,code

; d0 = day 0/1 -> d0 = R_CLEAR / R_RETRY / R_GAMEOVER / R_QUIT
act2_play:
	movem.l	d1-d7/a0-a6,-(sp)
	move.w	d0,a2_day
	lsl.w	#2,d0
	lea	act2_days,a0
	move.l	(a0,d0.w),a2_kids
	move.w	#CHILD_TIME1,a2_secs
	tst.w	a2_day
	beq.s	.t1
	move.w	#CHILD_TIME2,a2_secs
.t1	move.w	#CHILDREN_COUNT,a2_count
	move.w	#PASS_CORRECT,a2_pass
	ifne	DEMO
	move.w	#5,a2_count
	move.w	#3,a2_pass
	endc
	; desk
	lea	act2desk+32,a0
	lea	A2_DESK,a1
	move.w	#DESK_H,d1
	bsr	copy_screen
	clr.w	dbuf_on
	clr.w	a2_kid
	clr.w	a2_right
	clr.w	a2_wrong
	clr.w	a2_book
	clr.w	a2_flash
	clr.w	a2_elfanim
	; stamp labels
	lea	a2t_left,a0
	moveq	#34,d0
	moveq	#51,d1
	moveq	#2,d2
	moveq	#-1,d3
	bsr	a2_text
	lea	a2t_right,a0
	moveq	#34,d0
	moveq	#111,d1
	bsr	a2_text
	; snow behind the window
	move.w	#214,d0
	move.w	#316,d1
	moveq	#4,d2
	moveq	#100,d3
	bsr	snow_init
	move.w	#4,wind
	moveq	#SONG_ACT2,d0
	bsr	play_song
	moveq	#0,d0
	bsr	wind_set
	clr.w	fade
	move.w	#16,fade_target
	bsr	flush_input
	lea	a2s_start,a0
	bsr	a2_say

.next	; ---- a new child
	move.w	a2_kid,d0
	cmp.w	a2_count,d0
	bhs	.dayend
	lsl.w	#2,d0
	move.l	a2_kids,a0
	move.l	(a0,d0.w),a2_rec
	bsr	a2_parse
	move.w	a2_secs,a2_time
	clr.w	a2_tick
	clr.w	a2_state
	clr.w	a2_book
	clr.w	a2_hinted
	bsr	a2_draw_file
	bsr	a2_draw_book
	bsr	a2_draw_status
	moveq	#SFX_PAPER,d0
	bsr	sfx_play
	move.w	#1,a2_state
	tst.w	a2_kid
	beq.s	.loop
	lea	a2s_hmm,a0
	bsr	a2_say

.loop	bsr	a2_frame
	moveq	#2,d0
	bsr	game_keys
	cmp.w	#1,d0
	beq	.quit
	cmp.w	#2,d0
	beq	.clear
	move.w	joynew,d1
	btst	#J_UP,d1
	beq.s	.nup
	eor.w	#1,a2_book
	bsr	a2_draw_book
	moveq	#SFX_PAPER,d0
	bsr	sfx_play
.nup	cmp.w	#1,a2_state
	bne	.stamped
	; --- deciding
	addq.w	#1,a2_tick
	cmp.w	#50,a2_tick
	blo.s	.ntick
	clr.w	a2_tick
	subq.w	#1,a2_time
	cmp.w	#5,a2_time
	bhi.s	.nt
	moveq	#SFX_TICK,d0
	bsr	sfx_play
.nt	bsr	a2_draw_status
	tst.w	a2_time
	bne.s	.ntick
	; too slow
	lea	a2s_slow,a0
	bsr	a2_say
	moveq	#SFX_WRONG,d0
	bsr	sfx_play
	addq.w	#1,a2_wrong
	move.w	#2,a2_state
	move.w	#150,a2_wait
	bsr	a2_draw_status
	bra	.loop
.ntick	bsr	a2_hint
	moveq	#NAUGHTY,d2
	btst	#J_LEFT,d1
	bne.s	.stamp
	moveq	#NICE,d2
	btst	#J_RIGHT,d1
	bne.s	.stamp
	bra	.loop
.stamp	; --- the stamp comes down
	move.w	d2,a2_choice
	move.w	#2,a2_state
	move.w	#200,a2_wait
	move.w	#12,a2_flash
	move.w	#16,a2_elfanim
	moveq	#SFX_STAMP,d0
	bsr	sfx_play
	bsr	a2_draw_stamp
	move.l	a2_rec,a0
	moveq	#0,d0
	move.b	(a0),d0				; the right answer
	cmp.w	a2_choice,d0
	bne.s	.bad
	addq.w	#1,a2_right
	moveq	#0,d0
	move.w	a2_time,d0
	mulu.w	#SPEED_BONUS,d0
	add.l	#STAMP_POINTS,d0
	bsr	add_score
	moveq	#SFX_CORRECT,d0
	bsr	sfx_play
	move.w	framecnt,d0
	and.w	#3,d0
	lsl.w	#2,d0
	lea	a2s_good,a0
	move.l	(a0,d0.w),a0
	bsr	a2_say
	bra.s	.sd
.bad	addq.w	#1,a2_wrong
	moveq	#SFX_WRONG,d0
	bsr	sfx_play
	lea	a2s_wasnice,a0
	move.l	a2_rec,a1
	tst.b	(a1)
	bne.s	.wn
	lea	a2s_wasnaughty,a0
.wn	bsr	a2_say
.sd	bsr	a2_draw_status
	bra	.loop
.stamped
	; waiting for DOWN (or fire / a few seconds)
	subq.w	#1,a2_wait
	beq.s	.go
	btst	#J_DOWN,d1
	bne.s	.go
	btst	#J_FIRE,d1
	beq	.loop
.go	cmp.w	#MAX_MISTAKES,a2_wrong
	bhs.s	.fail
	addq.w	#1,a2_kid
	bra	.next

.dayend	move.w	a2_right,d0
	cmp.w	a2_pass,d0
	bhs.s	.clear
.fail	lea	a2s_fail,a0
	bsr	a2_say
	moveq	#SFX_HURT,d0
	bsr	sfx_play
	bsr	lose_life
	moveq	#R_RETRY,d7
	tst.w	lives
	bne.s	.out
	moveq	#R_GAMEOVER,d7
	bra.s	.out
.clear	lea	a2s_clear,a0
	bsr	a2_say
	moveq	#SFX_LIFE,d0
	bsr	sfx_play
	moveq	#R_CLEAR,d7
	bra.s	.out
.quit	moveq	#R_QUIT,d7
	bra.s	.fade
.out	move.w	#150,d6
.w	bsr	a2_frame
	subq.w	#1,d6
	bne.s	.w
.fade	clr.w	fade_target
.f	bsr	a2_frame
	tst.w	fade
	bne.s	.f
	move.w	d7,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

; ---------------------------------------------------------------------------
; the record a2_rec -> pointers to its strings
a2_parse:
	movem.l	d0/a0-a1,-(sp)
	move.l	a2_rec,a0
	addq.l	#2,a0				; answer, age
	lea	a2_strs,a1
	moveq	#8,d0				; name, 3 clues, 2 letter lines, 3 book lines
.l	move.l	a0,(a1)+
.s	tst.b	(a0)+
	bne.s	.s
	dbra	d0,.l
	movem.l	(sp)+,d0/a0-a1
	rts

; text on the desk: a0, d0 col, d1 y (desk lines), d2 colour, d3 background
a2_text:
	movem.l	d4/a1,-(sp)
	moveq	#4,d4
	lea	A2_DESK,a1
	bsr	text_draw
	movem.l	(sp)+,d4/a1
	rts

; copy a part of the desk picture back: d0 = x (16s), d1 = y, d2 = words, d3 = lines
a2_restore:
	movem.l	d0-d7/a0-a1,-(sp)
	move.w	d1,d6
	mulu.w	#STRIDE,d6
	lsr.w	#3,d0
	ext.l	d0
	add.l	d0,d6
	lea	act2desk+32,a0
	add.l	d6,a0
	lea	A2_DESK,a1
	add.l	d6,a1
	move.w	d2,d0
	move.w	d3,d1
	lsl.w	#2,d1
	moveq	#PLROW,d2
	sub.w	d0,d2
	sub.w	d0,d2
	move.w	d2,d3
	bsr	blit_copy
	bsr	blit_wait
	movem.l	(sp)+,d0-d7/a0-a1
	rts

a2_draw_file:
	movem.l	d0-d7/a0-a3,-(sp)
	moveq	#96,d0
	moveq	#14,d1
	moveq	#10,d2
	move.w	#116,d3
	bsr	a2_restore
	; FILE #nn
	lea	linebuf,a1
	lea	a2t_file,a2
.c	move.b	(a2)+,(a1)+
	bne.s	.c
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a2_kid,d0
	addq.w	#1,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#14,d0
	moveq	#17,d1
	moveq	#1,d2
	moveq	#-1,d3
	bsr	a2_text
	; name
	move.l	a2_strs,a0
	moveq	#13,d0
	moveq	#30,d1
	moveq	#13,d2
	bsr	a2_text
	; age
	lea	linebuf,a1
	lea	a2t_age,a2
.c2	move.b	(a2)+,(a1)+
	bne.s	.c2
	subq.l	#1,a1
	move.l	a2_rec,a0
	moveq	#0,d0
	move.b	1(a0),d0
	moveq	#2,d1
	bsr	num_str_sp
.c3	move.b	(a0)+,(a1)+
	bne.s	.c3
	lea	linebuf,a0
	moveq	#13,d0
	moveq	#40,d1
	moveq	#1,d2
	bsr	a2_text
	; clues
	moveq	#0,d5
	moveq	#52,d6
.cl	lea	a2_strs+4,a2
	move.w	d5,d0
	lsl.w	#2,d0
	move.l	(a2,d0.w),a0
	lea	linebuf,a1
	move.b	#'-',(a1)+
.c4	move.b	(a0)+,(a1)+
	bne.s	.c4
	lea	linebuf,a0
	moveq	#13,d0
	move.w	d6,d1
	moveq	#1,d2
	bsr	a2_text
	add.w	#10,d6
	addq.w	#1,d5
	cmp.w	#3,d5
	blo.s	.cl
	; letter
	lea	a2t_letter,a0
	moveq	#13,d0
	moveq	#86,d1
	moveq	#8,d2
	bsr	a2_text
	move.l	a2_strs+16,a0
	moveq	#13,d0
	moveq	#96,d1
	moveq	#13,d2
	bsr	a2_text
	move.l	a2_strs+20,a0
	moveq	#13,d0
	moveq	#106,d1
	bsr	a2_text
	movem.l	(sp)+,d0-d7/a0-a3
	rts

; the big stamp on the file
a2_draw_stamp:
	movem.l	d0-d4/a0-a1,-(sp)
	lea	a2t_bignaughty,a0
	moveq	#8,d2
	moveq	#14,d0
	tst.w	a2_choice
	beq.s	.n
	lea	a2t_bignice,a0
	moveq	#9,d2
	moveq	#17,d0
.n	moveq	#113,d1
	moveq	#4,d4
	lea	A2_DESK,a1
	bsr	text_big
	movem.l	(sp)+,d0-d4/a0-a1
	rts

; the Big Book: the rules, or (UP) this child's record
a2_draw_book:
	movem.l	d0-d7/a0-a3,-(sp)
	moveq	#0,d0
	moveq	#18,d1
	moveq	#6,d2
	moveq	#112,d3
	bsr	a2_restore
	moveq	#-1,d3
	tst.w	a2_book
	bne.s	.rec
	lea	a2_rules,a2
	moveq	#22,d6
.r	move.b	(a2)+,d2			; colour
	beq.s	.x
	ext.w	d2
	move.l	a2,a0
	moveq	#1,d0
	move.w	d6,d1
	bsr	a2_text
.s	tst.b	(a2)+
	bne.s	.s
	add.w	#9,d6
	bra.s	.r
.rec	lea	a2t_record,a0
	moveq	#1,d0
	moveq	#22,d1
	moveq	#8,d2
	bsr	a2_text
	; the name, cut to 11 letters
	move.l	a2_strs,a0
	lea	linebuf,a1
	moveq	#10,d0
.c	move.b	(a0)+,(a1)+
	dbeq	d0,.c
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#1,d0
	moveq	#36,d1
	moveq	#1,d2
	bsr	a2_text
	lea	a2_strs+24,a2
	moveq	#52,d6
	moveq	#2,d5
.bl	move.l	(a2)+,a0
	moveq	#1,d0
	move.w	d6,d1
	moveq	#13,d2
	bsr	a2_text
	add.w	#10,d6
	dbra	d5,.bl
	lea	a2t_uprules,a0
	moveq	#1,d0
	moveq	#103,d1
	moveq	#12,d2
	bsr	a2_text
.x	movem.l	(sp)+,d0-d7/a0-a3
	rts

; DAY 1  KID 01/10  OK 00  WRONG 0/3  TIME 20
a2_draw_status:
	movem.l	d0-d7/a0-a3,-(sp)
	lea	linebuf,a1
	lea	a2t_day,a2
.c1	move.b	(a2)+,(a1)+
	bne.s	.c1
	subq.l	#1,a1
	move.w	a2_day,d0
	add.b	#'1',d0
	move.b	d0,(a1)+
	lea	a2t_kid,a2
.c2	move.b	(a2)+,(a1)+
	bne.s	.c2
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a2_kid,d0
	addq.w	#1,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	#'/',(a1)+
	moveq	#0,d0
	move.w	a2_count,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	lea	a2t_ok,a2
.c3	move.b	(a2)+,(a1)+
	bne.s	.c3
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a2_right,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	lea	a2t_wrongs,a2
.c4	move.b	(a2)+,(a1)+
	bne.s	.c4
	subq.l	#1,a1
	move.w	a2_wrong,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#'/',(a1)+
	move.b	#'0'+MAX_MISTAKES,(a1)+
	lea	a2t_time,a2
.c5	move.b	(a2)+,(a1)+
	bne.s	.c5
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a2_time,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#0,d0
	moveq	#2,d1
	moveq	#11,d2
	moveq	#7,d3
	bsr	a2_text
	movem.l	(sp)+,d0-d7/a0-a3
	rts

; the inspector says a0 (one line at the bottom of the desk)
a2_say:
	movem.l	d0-d3/a0,-(sp)
	move.l	a0,-(sp)
	moveq	#0,d0
	move.w	#131,d1
	moveq	#20,d2
	moveq	#12,d3
	bsr	a2_restore
	move.l	(sp)+,a0
	moveq	#3,d0
	move.w	#133,d1
	moveq	#2,d2
	moveq	#-1,d3
	bsr	a2_text
	movem.l	(sp)+,d0-d3/a0
	rts


; after 5 seconds the inspector gives a hint (day 1: what the deeds say,
; day 2: check the Big Book)
a2_hint:
	movem.l	d0-d3/a0,-(sp)
	tst.w	a2_hinted
	bne.s	.x
	move.w	a2_secs,d0
	sub.w	a2_time,d0
	cmp.w	#5,d0
	blo.s	.x
	move.w	#1,a2_hinted
	lea	a2s_hbook,a0
	tst.w	a2_day
	bne.s	.say
	lea	clue_kinds,a0
	move.w	a2_kid,d0
	mulu.w	#3,d0
	add.w	d0,a0
	moveq	#0,d1				; good
	moveq	#0,d2				; bad
	moveq	#2,d3
.c	tst.b	(a0)
	beq.s	.n
	bmi.s	.b
	addq.w	#1,d1
	bra.s	.n
.b	addq.w	#1,d2
.n	addq.l	#1,a0
	dbra	d3,.c
	lea	a2s_hnice,a0
	cmp.w	#2,d1
	bhs.s	.say
	lea	a2s_hnaughty,a0
	cmp.w	#2,d2
	bhs.s	.say
	lea	a2s_hletter,a0
.say	bsr	a2_say
.x	movem.l	(sp)+,d0-d3/a0
	rts

; ---------------------------------------------------------------------------
a2_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	spr_begin
	; the little elf helper next to the speech line
	lea	elf_stand_r,a1
	tst.w	a2_elfanim
	beq.s	.e
	subq.w	#1,a2_elfanim
	lea	elf_jump1_r,a1
.e	moveq	#2,d0
	move.w	#DESK_TOP+118,d1
	moveq	#0,d2
	bsr	spr_pair
	move.w	#298,d0				; the Star watches from the corner
	moveq	#4,d1
	moveq	#1,d2
	bsr	star_corner
	bsr	snow_draw
	bsr	spr_end
	bsr	cb_begin
	lea	pic5+32,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	pic5,a1
	lea	pic5_lights,a2
	bsr	twinkle_pal
	lea	twinkpal,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	lea	spr_palette,a1
	moveq	#16,d0
	moveq	#16,d1
	bsr	cb_palette
	move.w	#DESK_TOP,d0
	bsr	cb_wait
	lea	A2_DESK,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	act2desk,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	; the chosen stamp flashes
	tst.w	a2_flash
	beq.s	.nf
	subq.w	#1,a2_flash
	moveq	#8,d0
	move.w	#$f88,d2
	tst.w	a2_choice
	beq.s	.fl
	moveq	#9,d0
	move.w	#$8f8,d2
.fl	bsr	cb_color
.nf	bsr	cb_end
	bsr	frame_end
	movem.l	(sp)+,d0-d7/a0-a4
	rts

	section	act2data,data
a2s_good:	dc.l	a2s_g1,a2s_g2,a2s_g3,a2s_g4
a2s_start	dc.b	"INSPECTOR: COUNT GOOD AND BAD DEEDS!",0
a2s_hnice	dc.b	"HINT: 2+ GOOD DEEDS - THAT IS NICE!",0
a2s_hnaughty	dc.b	"HINT: 2+ BAD DEEDS - THAT IS NAUGHTY!",0
a2s_hletter	dc.b	"HINT: MIXED - SO READ THE LETTER!",0
a2s_hbook	dc.b	"HINT: PRESS UP AND READ THE RECORD!",0
a2s_hmm		dc.b	"INSPECTOR: HMM...",0
a2s_slow	dc.b	"INSPECTOR: TOO SLOW! NEXT!",0
a2s_g1		dc.b	"INSPECTOR: GLORY TO THE LIST!",0
a2s_g2		dc.b	"INSPECTOR: CORRECT. WELL DONE.",0
a2s_g3		dc.b	"INSPECTOR: THE LIST THANKS YOU!",0
a2s_g4		dc.b	"INSPECTOR: HO HO... GOOD WORK!",0
a2s_wasnice	dc.b	"WRONG! THAT ONE WAS NICE.",0
a2s_wasnaughty	dc.b	"WRONG! THAT ONE WAS NAUGHTY.",0
a2s_fail	dc.b	"INSPECTOR: TOO MANY MISTAKES. AGAIN!",0
a2s_clear	dc.b	"INSPECTOR: THE LIST IS DONE! GLORY!",0
a2t_left	dc.b	"<BAD",0
a2t_right	dc.b	"NICE>",0
a2t_file	dc.b	"FILE #",0
a2t_age		dc.b	"AGE ",0
a2t_letter	dc.b	"LETTER:",0
a2t_record	dc.b	"RECORD:",0
a2t_uprules	dc.b	"UP = RULES",0
a2t_bignaughty	dc.b	"NAUGHTY",0
a2t_bignice	dc.b	"NICE!",0
a2t_day		dc.b	"DAY",0
a2t_kid		dc.b	" KID ",0
a2t_ok		dc.b	" RIGHT ",0
a2t_wrongs	dc.b	" WRONG ",0
a2t_time	dc.b	" T ",0
; the rules page: colour, text
a2_rules:	dc.b	8,"THE RULES",0
		dc.b	1,"2+ GOOD:",0
		dc.b	9," NICE",0
		dc.b	1,"2+ BAD:",0
		dc.b	8," NAUGHTY",0
		dc.b	1,"ELSE THE",0
		dc.b	1,"LETTER.",0
		dc.b	1,"FORGED:",0
		dc.b	8," NAUGHTY",0
		dc.b	12,"UP=RECORD",0
	dc.b	0
	even

	section	act2bss,bss
a2_day		ds.w	1
a2_kids		ds.l	1
a2_secs		ds.w	1
a2_count	ds.w	1
a2_pass		ds.w	1
a2_kid		ds.w	1
a2_rec		ds.l	1
a2_strs		ds.l	9
a2_time		ds.w	1
a2_tick		ds.w	1
a2_state	ds.w	1
a2_wait		ds.w	1
a2_choice	ds.w	1
a2_right	ds.w	1
a2_wrong	ds.w	1
a2_book		ds.w	1
a2_flash	ds.w	1
a2_elfanim	ds.w	1
a2_hinted	ds.w	1
