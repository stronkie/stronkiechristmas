; ---------------------------------------------------------------------------
; screens.s - title, story scenes, text pages (password, high scores, help,
;             pause, game over, win, demo end), in-game keys
; ---------------------------------------------------------------------------

	section	code,code

; ===========================================================================
; palette twinkle: copies 16 colours a1 -> twinkpal, brightens the "lights"
; (a2 = dc.w count, index, index...) in a slow wave (a0 is kept: copper pointer)
; ===========================================================================
twinkle_pal:
	movem.l	d0-d4/a1-a3,-(sp)
	lea	twinkpal,a3
	moveq	#15,d0
.c	move.w	(a1)+,(a3)+
	dbra	d0,.c
	lea	twinkpal,a3
	move.w	(a2)+,d3
	beq.s	.x
	subq.w	#1,d3
	moveq	#0,d4
.l	move.w	(a2)+,d0
	add.w	d0,d0
	move.w	framecnt,d1
	lsr.w	#2,d1
	add.w	d4,d1
	and.w	#15,d1
	move.b	twtab(pc,d1.w),d1		; -3..+3
	ext.w	d1
	move.w	(a3,d0.w),d2
	bsr	col_add
	move.w	d2,(a3,d0.w)
	addq.w	#5,d4
	dbra	d3,.l
.x	movem.l	(sp)+,d0-d4/a1-a3
	rts
twtab	dc.b	0,1,2,3,3,2,1,0,0,-1,-2,-3,-3,-2,-1,0

; d2 = colour, d1 = amount (-15..15) added to r,g,b (clamped)
col_add:
	movem.l	d0/d3,-(sp)
	moveq	#0,d3
	move.w	d2,d0
	lsr.w	#8,d0
	bsr.s	.cl
	lsl.w	#8,d0
	or.w	d0,d3
	move.w	d2,d0
	lsr.w	#4,d0
	bsr.s	.cl
	lsl.w	#4,d0
	or.w	d0,d3
	move.w	d2,d0
	bsr.s	.cl
	or.w	d0,d3
	move.w	d3,d2
	movem.l	(sp)+,d0/d3
	rts
.cl	and.w	#$f,d0
	add.w	d1,d0
	bpl.s	.p
	moveq	#0,d0
.p	cmp.w	#15,d0
	ble.s	.q
	moveq	#15,d0
.q	rts

; clear lines d1..d1+d2-1 of the text page
tp_clear_rows:
	movem.l	d0-d3/a1,-(sp)
	lea	tp_bitmap,a1
	mulu.w	#80,d1
	add.l	d1,a1
	move.w	d2,d1
	add.w	d1,d1
	bsr	clear_plane
	movem.l	(sp)+,d0-d3/a1
	rts

; ===========================================================================
; TEXT PAGES (2 planes: 0 sky, 1 white, 2 gold, 3 red) with snow
; ===========================================================================
tp_open:
	movem.l	d0-d3/a1,-(sp)
	lea	tp_bitmap,a1
	move.w	#512,d1
	bsr	clear_plane
	moveq	#0,d0
	move.w	#320,d1
	moveq	#0,d2
	move.w	#256,d3
	bsr	snow_init
	clr.w	wind
	clr.w	fade
	move.w	#16,fade_target
	clr.w	dbuf_on
	clr.w	tp_star
	bsr	flush_input
	movem.l	(sp)+,d0-d3/a1
	rts

tp_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	spr_begin
	tst.w	tp_star
	beq.s	.ns
	move.w	framecnt,d0
	lsr.w	#3,d0
	and.w	#1,d0
	lea	star1,a1
	beq.s	.s1
	lea	star2,a1
.s1	move.w	tp_starx,d0
	move.w	tp_stary,d1
	moveq	#0,d2
	bsr	spr_pair
.ns	bsr	snow_draw
	bsr	spr_end
	bsr	cb_begin
	lea	tp_bitmap,a1
	moveq	#2,d0
	moveq	#80,d1
	bsr	cb_planes
	lea	tp_pal,a1
	moveq	#4,d0
	moveq	#0,d1
	bsr	cb_palette
	lea	spr_palette,a1
	moveq	#16,d0
	moveq	#16,d1
	bsr	cb_palette
	lea	tp_grad,a1
	moveq	#0,d0
	move.w	#256,d1
	bsr	cb_gradient
	bsr	cb_end
	bsr	frame_end
	movem.l	(sp)+,d0-d7/a0-a4
	rts

; a0 = text, d0 = column, d1 = y, d2 = colour (1..3)
tp_print:
	movem.l	d3-d4/a1,-(sp)
	moveq	#0,d3
	moveq	#2,d4
	lea	tp_bitmap,a1
	bsr	text_draw
	movem.l	(sp)+,d3-d4/a1
	rts

; centred: a0 = text, d1 = y, d2 = colour
tp_center:
	movem.l	d0,-(sp)
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	bsr	tp_print
	movem.l	(sp)+,d0
	rts

; big centred: a0 = text, d1 = y, d2 = colour
tp_bigcenter:
	movem.l	d0/d4/a1,-(sp)
	bsr	strlen
	add.w	d0,d0
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#2,d4
	lea	tp_bitmap,a1
	bsr	text_big
	movem.l	(sp)+,d0/d4/a1
	rts

; run text page frames until fire / space / return; d0 = 0, or -1 for ESC
tp_wait:
.l	bsr	tp_frame
	bsr	get_key
	cmp.w	#K_ESC,d0
	beq.s	.esc
	cmp.w	#K_RETURN,d0
	beq.s	.ok
	cmp.w	#K_M,d0
	bne.s	.nm
	bsr	mt_toggle
.nm	btst	#J_FIRE,joynew+1
	beq.s	.l
.ok	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

; fade the current page out (text page)
tp_fadeout:
	clr.w	fade_target
.l	bsr	tp_frame
	tst.w	fade
	bne.s	.l
	rts

; ===========================================================================
; TITLE SCREEN
; returns d0 = 0 and d1 = start stage, or d0 = -1 (quit to Workbench)
; ===========================================================================
title_screen:
	moveq	#SONG_TITLE,d0
	tst.w	xmas_day			; on Christmas Eve / Day: a special song
	beq.s	.ts
	moveq	#SONG_ACT1,d0
	bsr	xmas_greeting
.ts	bsr	play_song
	moveq	#0,d0
	bsr	wind_set
.again	; band: copy the picture with the logo, then the menu text
	lea	titleband+32,a0
	lea	bigbuf,a1
	move.w	#BAND_H,d1
	bsr	copy_screen
	bsr	title_text
	moveq	#0,d0
	move.w	#320,d1
	moveq	#0,d2
	move.w	#256,d3
	bsr	snow_init
	clr.w	wind
	clr.w	fade
	move.w	#16,fade_target
	clr.w	dbuf_on
	bsr	flush_input
	clr.w	title_idle
.loop	bsr	title_frame
	addq.w	#1,title_idle
	cmp.w	#50*25,title_idle		; after 25 s the high scores, then the calendar
	blo.s	.k
	eor.w	#1,title_attract
	beq.s	.cal
	bsr	hs_show
	bra	.again
.cal	move.w	cal_best,d0			; the doors opened so far
	move.w	d0,d1
	bsr	cal_show
	moveq	#SONG_TITLE,d0
	tst.w	xmas_day
	beq.s	.ts2
	moveq	#SONG_ACT1,d0
.ts2	bsr	play_song
	bra	.again
.k	bsr	get_key
	tst.w	d0
	bmi	.joy
	clr.w	title_idle
	cmp.w	#K_ESC,d0
	beq	.quit
	cmp.w	#K_M,d0
	bne.s	.k1
	bsr	mt_toggle
	bra	.loop
.k1	cmp.w	#K_F1,d0
	bne.s	.k2
	moveq	#0,d0
	bsr	help_page
	bra	.again
.k2	cmp.w	#K_D,d0				; CTRL + ALT + D: developer mode
	bne.s	.k3
	lea	keymap,a0
	tst.b	K_CTRL(a0)
	beq	.loop
	tst.b	K_LALT(a0)
	bne.s	.dev
	tst.b	K_RALT(a0)
	beq	.loop
.dev	eor.w	#1,devmode
	moveq	#SFX_SPARKLE,d0
	bsr	sfx_play
	bsr	title_text
	bra	.loop
.k3	cmp.w	#K_RETURN,d0
	beq	.choose
	tst.w	devmode				; dev: 1/2/3 = start Act 1/2/3
	beq	.joy
	moveq	#STAGE_A1L1,d1
	cmp.w	#K_1,d0
	beq	.go
	moveq	#STAGE_A2,d1
	cmp.w	#K_2,d0
	beq	.go
	moveq	#STAGE_A3,d1
	cmp.w	#K_3,d0
	beq	.go
.joy	move.w	joynew,d0
	beq	.loop
	clr.w	title_idle
	btst	#J_UP,d0
	beq.s	.j1
	subq.w	#1,title_sel
	bpl.s	.jm
	move.w	#3,title_sel
	bra.s	.jm
.j1	btst	#J_DOWN,d0
	beq.s	.j2
	addq.w	#1,title_sel
	cmp.w	#4,title_sel
	blo.s	.jm
	clr.w	title_sel
.jm	moveq	#SFX_SELECT,d0
	bsr	sfx_play
	bsr	title_text
	bra	.loop
.j2	btst	#J_FIRE,joynew+1
	beq	.loop
.choose	move.w	title_sel,d0
	bne.s	.c1
	moveq	#STAGE_INTRO,d1			; START GAME
.go	move.w	d1,-(sp)
	moveq	#SFX_JINGLE,d0
	bsr	sfx_play
	clr.w	fade_target
.fo	bsr	title_frame
	tst.w	fade
	bne.s	.fo
	move.w	(sp)+,d1
	moveq	#0,d0
	rts
.c1	cmp.w	#1,d0
	bne.s	.c2
	ifne	DEMO
	bra	.loop				; no passwords in the demo
	endc
	bsr	password_entry			; PASSWORD
	tst.w	d0
	bmi	.again
	move.w	d0,d1
	bra.s	.go
.c2	cmp.w	#2,d0
	bne.s	.c3
	bsr	hs_show				; HIGH SCORES
	bra	.again
.c3	moveq	#0,d0				; HELP
	bsr	help_page
	bra	.again
.quit	clr.w	fade_target
.fq	bsr	title_frame
	tst.w	fade
	bne.s	.fq
	moveq	#-1,d0
	rts

; Christmas Eve / Christmas Day: a greeting in the title picture (once)
xmas_greeting:
	movem.l	d0-d4/a0-a1,-(sp)
	tst.w	xg_done
	bne.s	.x
	move.w	#1,xg_done
	lea	xg_text1,a0
	cmp.w	#25,xmas_day
	beq.s	.t
	lea	xg_text2,a0
.t	bsr	strlen
	add.w	d0,d0
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	move.w	#PIC_H-20,d1			; a dark shadow first
	moveq	#0,d2
	moveq	#4,d4
	lea	titlepic+32,a1
	bsr	text_big
	subq.w	#2,d1
	moveq	#1,d2
	bsr	text_big
.x	movem.l	(sp)+,d0-d4/a0-a1
	rts

title_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	spr_begin
	bsr	snow_draw
	bsr	spr_end
	bsr	cb_begin
	lea	titlepic+32,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	titlepic,a1
	lea	pic8_lights,a2
	bsr	twinkle_pal
	lea	twinkpal,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	lea	spr_palette,a1
	moveq	#16,d0
	moveq	#16,d1
	bsr	cb_palette
	move.w	#PIC_H,d0
	bsr	cb_wait
	lea	bigbuf,a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	lea	titleband,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	bsr	cb_end
	bsr	frame_end
	movem.l	(sp)+,d0-d7/a0-a4
	rts

title_text:
	movem.l	d0-d7/a0-a2,-(sp)
	lea	title_items,a2
	moveq	#0,d6				; item
	moveq	#5,d1
.it	lea	sel_mark_off,a0
	moveq	#1,d2
	cmp.w	title_sel,d6
	bne.s	.n
	lea	sel_mark_on,a0
	moveq	#2,d2
.n	moveq	#1,d0
	moveq	#0,d3
	moveq	#4,d4
	lea	bigbuf,a1
	bsr	text_draw
	move.l	(a2)+,a0
	moveq	#3,d0
	bsr	text_draw
	add.w	#11,d1
	addq.w	#1,d6
	cmp.w	#4,d6
	bne.s	.it
	; version / demo / dev
	lea	ver_text,a0
	moveq	#1,d0
	moveq	#52,d1
	moveq	#5,d2
	bsr	text_draw
	ifne	DEMO
	lea	demo_text,a0
	moveq	#7,d0
	moveq	#52,d1
	moveq	#3,d2
	bsr	text_draw
	endc
	lea	dev_off,a0
	tst.w	devmode
	beq.s	.d
	lea	dev_on,a0
.d	moveq	#14,d0
	moveq	#52,d1
	moveq	#3,d2
	bsr	text_draw
	lea	credit_text,a0
	moveq	#1,d0
	moveq	#69,d1
	moveq	#2,d2
	bsr	text_draw
	movem.l	(sp)+,d0-d7/a0-a2
	rts

; start song d0 unless it is already playing
play_song:
	cmp.w	cur_song,d0
	bne.s	.go
	tst.w	mt_playing
	bne.s	.x
.go	move.w	d0,cur_song
	bsr	mt_start
.x	rts

; ===========================================================================
; STORY SCENE d0 = 1..8: the picture at the top, the text scrolls up below
; returns d0 = 0 (Z set) or -1 (ESC)
; ===========================================================================
story_show:
	movem.l	d1-d7/a0-a4,-(sp)
	move.w	d0,st_scene
	subq.w	#1,d0
	lsl.w	#2,d0
	lea	story_pics,a0
	move.l	(a0,d0.w),st_pic
	lea	story_lights,a0
	move.l	(a0,d0.w),st_lights
	lea	story_texts,a0
	move.l	(a0,d0.w),a2
	lsr.w	#1,d0
	lea	story_songs,a0
	move.w	(a0,d0.w),d0			; every scene its own carol
	bsr	play_song
	; the sleigh scenes: sleigh bells instead of the wind
	moveq	#0,d0
	bsr	wind_set
	clr.w	wind_bells
	cmp.w	#6,st_scene
	beq.s	.bl
	cmp.w	#8,st_scene
	bne.s	.wd
.bl	move.w	#1,wind_bells
.wd	moveq	#WIND_VOLUME,d0
	tst.w	wind_bells
	beq.s	.wv
	moveq	#BELLS_VOLUME,d0
.wv	bsr	wind_set
	cmp.w	#6,st_scene			; Santa laughs as he flies away
	bne.s	.nho
	moveq	#SFX_HOHO,d0
	bsr	sfx_play
.nho
	; render the text
	lea	story_bm,a1
	move.w	#640,d1
	bsr	clear_plane
	move.w	#BAND_H,d1			; first text line (after a blank band)
.ln	move.l	a2,a0
	; length of this line (up to 10 or 0)
	moveq	#0,d5
.len	move.b	(a2)+,d0
	beq.s	.eol
	cmp.b	#10,d0
	beq.s	.eol
	addq.w	#1,d5
	bra.s	.len
.eol	move.b	-1(a2),d6			; 0 = last line
	clr.b	-1(a2)
	move.w	d5,d0
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#1,d2
	moveq	#0,d3
	moveq	#1,d4
	lea	story_bm,a1
	bsr	text_draw
	move.b	d6,-1(a2)			; put the separator back
	add.w	#10,d1
	tst.b	d6
	bne.s	.ln
	move.w	d1,st_end			; scroll until the last line has gone up
	clr.w	st_pos
	clr.w	st_done
	; snow over the picture (Christmas morning: only outside the window)
	moveq	#0,d0
	move.w	#320,d1
	moveq	#0,d2
	move.w	#PIC_H,d3
	cmp.w	#9,st_scene
	bne.s	.sn
	move.w	#130,d0
	move.w	#206,d1
	moveq	#20,d2
	moveq	#80,d3
.sn	bsr	snow_init
	move.w	#3,wind
	clr.w	fade
	move.w	#16,fade_target
	clr.w	dbuf_on
	bsr	flush_input
	clr.w	st_tick
.loop	bsr	story_frame
	bsr	get_key
	cmp.w	#K_ESC,d0
	beq	.esc
	cmp.w	#K_M,d0
	bne.s	.nm
	bsr	mt_toggle
.nm	cmp.w	#K_RETURN,d0
	beq.s	.end
	tst.w	st_done
	bne.s	.wait
	; scroll: 1 line every 3 frames, fast while fire is held
	btst	#J_FIRE,joy+1
	beq.s	.slow
	addq.w	#4,st_pos
	bra.s	.chk
.slow	addq.w	#1,st_tick
	cmp.w	#2,st_tick
	blo.s	.chk
	clr.w	st_tick
	addq.w	#1,st_pos
.chk	move.w	st_end,d0
	cmp.w	st_pos,d0
	bhi	.loop
	move.w	d0,st_pos
	move.w	#1,st_done
	clr.w	st_tick
	bsr	flush_input
	bra	.loop
.wait	addq.w	#1,st_tick
	cmp.w	#50*4,st_tick
	bhs.s	.end
	btst	#J_FIRE,joynew+1
	beq	.loop
.end	clr.w	fade_target
.fo	bsr	story_frame
	tst.w	fade
	bne.s	.fo
	moveq	#0,d0
	bra.s	.x
.esc	clr.w	fade_target
.fe	bsr	story_frame
	tst.w	fade
	bne.s	.fe
	moveq	#-1,d0
.x	movem.l	(sp)+,d1-d7/a0-a4
	tst.w	d0
	rts

story_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	spr_begin
	; the Star guides the elf in the first three scenes
	cmp.w	#3,st_scene
	bhi.s	.nostar
	move.w	framecnt,d0
	add.w	d0,d0
	and.w	#510,d0
	lea	sintab,a0
	move.w	(a0,d0.w),d3			; -64..64
	move.w	d3,d0
	asr.w	#1,d0
	add.w	#150,d0
	move.w	framecnt,d1
	lsl.w	#2,d1
	and.w	#510,d1
	move.w	(a0,d1.w),d1
	asr.w	#3,d1
	add.w	#24,d1
	cmp.w	#2,st_scene
	bne.s	.s2
	sub.w	#80,d0				; scene 2: at the window
	add.w	#20,d1
.s2	move.w	framecnt,d2
	lsr.w	#3,d2
	and.w	#1,d2
	lea	star1,a1
	beq.s	.s1
	lea	star2,a1
.s1	moveq	#0,d2
	bsr	spr_pair
.nostar	; sparkles here and there in the picture
	move.w	framecnt,d0
	and.w	#15,d0
	bne.s	.keep
	move.w	#300,d1
	bsr	rnd_range
	move.w	d0,st_spx
	move.w	#PIC_H-16,d1
	bsr	rnd_range
	move.w	d0,st_spy
.keep	move.w	framecnt,d0
	and.w	#15,d0
	cmp.w	#9,d0
	bhs.s	.nsp
	move.w	st_spx,d0
	move.w	st_spy,d1
	lea	sparkle,a1
	moveq	#1,d2
	bsr	spr_pair
.nsp	bsr	snow_draw
	bsr	spr_end
	; copper
	bsr	cb_begin
	move.l	st_pic,a1
	lea	32(a1),a1
	moveq	#4,d0
	move.w	#STRIDE,d1
	bsr	cb_planes
	move.l	st_pic,a1
	move.l	st_lights,a2
	bsr	twinkle_pal
	lea	twinkpal,a1
	moveq	#16,d0
	moveq	#0,d1
	bsr	cb_palette
	lea	spr_palette,a1
	moveq	#16,d0
	moveq	#16,d1
	bsr	cb_palette
	move.w	#PIC_H,d0
	bsr	cb_wait
	move.w	st_pos,d0
	mulu.w	#40,d0
	lea	story_bm,a1
	add.l	d0,a1
	moveq	#1,d0
	moveq	#40,d1
	bsr	cb_planes
	moveq	#0,d0
	move.w	#$112,d2
	bsr	cb_color
	; text colour: fades in at the bottom and out at the top of the band
	lea	st_fadecols,a2
	move.w	#PIC_H,d4
	moveq	#5,d5
.ft	move.w	d4,d0
	bsr	cb_wait
	moveq	#1,d0
	move.w	(a2)+,d2
	bsr	cb_color
	addq.w	#2,d4
	dbra	d5,.ft
	move.w	#256-12,d4
	moveq	#5,d5
.fb	move.w	d4,d0
	bsr	cb_wait
	moveq	#1,d0
	move.w	-(a2),d2
	bsr	cb_color
	addq.w	#2,d4
	dbra	d5,.fb
	bsr	cb_end
	bsr	frame_end
	movem.l	(sp)+,d0-d7/a0-a4
	rts

; ===========================================================================
; PASSWORDS
; ===========================================================================
; password of stage d0 -> a0 (5 letters) or a0 = 0
stage_password:
	lea	passwords,a0
.l	tst.b	(a0)
	beq.s	.none
	cmp.b	5(a0),d0
	beq.s	.x
	addq.l	#6,a0
	bra.s	.l
.none	sub.l	a0,a0
.x	rts

; after a cleared stage: show the password of the next one
password_screen:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	stage,d0
	bsr	stage_password
	move.l	a0,d0
	beq	.x
	move.l	a0,a3
	bsr	tp_open
	lea	pw_t1,a0
	moveq	#40,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lea	pw_t2,a0
	moveq	#90,d1
	moveq	#1,d2
	bsr	tp_center
	lea	pwbuf,a0
	move.b	(a3),(a0)
	move.b	1(a3),1(a0)
	move.b	2(a3),2(a0)
	move.b	3(a3),3(a0)
	move.b	4(a3),4(a0)
	clr.b	5(a0)
	move.w	#110,d1
	moveq	#3,d2
	bsr	tp_bigcenter
	lea	pw_t3,a0
	move.w	#150,d1
	moveq	#1,d2
	bsr	tp_center
	bsr	stage_name
	move.w	#162,d1
	moveq	#2,d2
	bsr	tp_center
	bsr	score_line
	move.w	#190,d1
	moveq	#1,d2
	bsr	tp_center
	lea	press_fire,a0
	move.w	#225,d1
	moveq	#2,d2
	bsr	tp_center
	move.w	#1,tp_star
	move.w	#152,tp_starx
	move.w	#4,tp_stary
	moveq	#SFX_SPARKLE,d0
	bsr	sfx_play
	bsr	tp_wait
	bsr	tp_fadeout
.x	movem.l	(sp)+,d0-d7/a0-a4
	rts

; a0 = name of the stage in "stage"
stage_name:
	move.w	stage,d0
	lsl.w	#2,d0
	lea	stage_names,a0
	move.l	(a0,d0.w),a0
	rts

; a0 = "SCORE 001234   LIVES 3"
score_line:
	movem.l	d0-d1/a1-a2,-(sp)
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
	lea	t_lives,a2
.c3	move.b	(a2)+,(a1)+
	bne.s	.c3
	subq.l	#1,a1
	moveq	#0,d0
	move.w	lives,d0
	moveq	#1,d1
	bsr	num_str
.c4	move.b	(a0)+,(a1)+
	bne.s	.c4
	lea	linebuf,a0
	movem.l	(sp)+,d0-d1/a1-a2
	rts

; enter a password: d0 = stage, or -1
password_entry:
	movem.l	d1-d7/a0-a4,-(sp)
	bsr	tp_open
	lea	pwbuf,a0
	move.l	#'AAAA',(a0)
	move.b	#'A',4(a0)
	clr.b	5(a0)
	moveq	#5,d0
	bsr	letters_entry
	tst.w	d0
	bmi.s	.no
	; look it up
	lea	passwords,a0
.l	tst.b	(a0)
	beq.s	.wrong
	lea	pwbuf,a1
	moveq	#4,d1
	move.l	a0,a2
.c	cmpm.b	(a1)+,(a2)+
	bne.s	.nx
	dbra	d1,.c
	moveq	#0,d0
	move.b	5(a0),d0
	move.w	d0,-(sp)
	moveq	#SFX_CORRECT,d0
	bsr	sfx_play
	bsr	tp_fadeout
	move.w	(sp)+,d0
	bra.s	.x
.nx	addq.l	#6,a0
	bra.s	.l
.wrong	moveq	#SFX_WRONG,d0
	bsr	sfx_play
	lea	pw_wrong,a0
	move.w	#200,d1
	moveq	#3,d2
	bsr	tp_center
	moveq	#50,d0
.w	bsr	tp_frame
	subq.w	#1,d0
	bne.s	.w
.no	bsr	tp_fadeout
	moveq	#-1,d0
.x	movem.l	(sp)+,d1-d7/a0-a4
	rts

; edit d0 letters in pwbuf (joystick or keyboard). d0 = 0 ok, -1 = ESC
letters_entry:
	movem.l	d1-d7/a0-a4,-(sp)
	move.w	d0,le_count
	clr.w	le_pos
	lea	pw_enter,a0
	cmp.w	#3,le_count
	bne.s	.t
	lea	hs_enter,a0
.t	moveq	#40,d1
	moveq	#2,d2
	bsr	tp_center
	lea	le_help1,a0
	move.w	#180,d1
	moveq	#1,d2
	bsr	tp_center
	lea	le_help2,a0
	move.w	#192,d1
	moveq	#1,d2
	bsr	tp_center
	bsr	flush_input
.redraw	; letters (big) with the cursor under the current one
	moveq	#100,d1
	moveq	#30,d2
	bsr	tp_clear_rows
	lea	pwbuf,a0
	move.w	#100,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	; cursor line
	lea	linebuf,a1
	moveq	#19,d0
.cl	move.b	#' ',(a1)+
	dbra	d0,.cl
	clr.b	(a1)
	lea	linebuf,a1
	move.w	le_pos,d0
	add.w	d0,d0
	move.b	#'^',(a1,d0.w)
	move.b	#'^',1(a1,d0.w)
	move.w	le_count,d0
	add.w	d0,d0
	clr.b	(a1,d0.w)
	; draw it centred like the big letters (each letter 2 columns)
	move.w	le_count,d0
	add.w	d0,d0
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	lea	linebuf,a0
	moveq	#120,d1
	moveq	#3,d2
	bsr	tp_print
.loop	bsr	tp_frame
	bsr	get_key
	tst.w	d0
	bmi.s	.joy
	cmp.w	#K_ESC,d0
	beq	.esc
	cmp.w	#K_RETURN,d0
	beq	.ok
	cmp.w	#K_BS,d0
	beq	.left
	cmp.w	#$40,d0
	bhs	.joy
	lea	rawkeys,a0
	move.b	(a0,d0.w),d1
	beq	.joy
	lea	pwbuf,a0
	move.w	le_pos,d0
	move.b	d1,(a0,d0.w)
	moveq	#SFX_SELECT,d0
	bsr	sfx_play
	bra	.right
.joy	move.w	joynew,d0
	beq	.loop
	lea	pwbuf,a0
	move.w	le_pos,d1
	btst	#J_UP,d0
	beq.s	.j1
	addq.b	#1,(a0,d1.w)
	cmp.b	#'Z',(a0,d1.w)
	bls.s	.jr
	move.b	#'A',(a0,d1.w)
	bra.s	.jr
.j1	btst	#J_DOWN,d0
	beq.s	.j2
	subq.b	#1,(a0,d1.w)
	cmp.b	#'A',(a0,d1.w)
	bhs.s	.jr
	move.b	#'Z',(a0,d1.w)
.jr	moveq	#SFX_SELECT,d0
	bsr	sfx_play
	bra	.redraw
.j2	btst	#J_LEFT,d0
	bne.s	.left
	btst	#J_RIGHT,d0
	bne.s	.right
	btst	#J_FIRE,d0
	beq	.loop
	move.w	le_pos,d0
	addq.w	#1,d0
	cmp.w	le_count,d0
	bhs.s	.ok
.right	move.w	le_pos,d0
	addq.w	#1,d0
	cmp.w	le_count,d0
	bhs	.redraw
	move.w	d0,le_pos
	bra	.redraw
.left	tst.w	le_pos
	beq	.redraw
	subq.w	#1,le_pos
	bra	.redraw
.ok	moveq	#0,d0
	bra.s	.x
.esc	moveq	#-1,d0
.x	movem.l	(sp)+,d1-d7/a0-a4
	rts

; ===========================================================================
; HIGH SCORES (in RAM only)
; ===========================================================================
hs_init:
	lea	hs_default,a0
	lea	hs_table,a1
	moveq	#HISCORE_COUNT*2-1,d0
.c	move.l	(a0)+,(a1)+
	dbra	d0,.c
	rts

hs_show:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	tp_open
	lea	hs_title,a0
	moveq	#16,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lea	hs_table,a3
	moveq	#56,d6
	moveq	#0,d7
.l	lea	linebuf,a1
	move.l	d7,d0
	addq.l	#1,d0
	moveq	#1,d1
	bsr	num_str
	move.b	(a0),(a1)+
	move.b	#'.',(a1)+
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.b	4(a3),(a1)+
	move.b	5(a3),(a1)+
	move.b	6(a3),(a1)+
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.l	(a3),d0
	moveq	#6,d1
	bsr	num_str
.c	move.b	(a0)+,(a1)+
	bne.s	.c
	lea	linebuf,a0
	move.w	d6,d1
	moveq	#1,d2
	tst.w	d7
	bne.s	.p
	moveq	#2,d2
.p	bsr	tp_center
	add.w	#16,d6
	addq.l	#8,a3
	addq.w	#1,d7
	cmp.w	#HISCORE_COUNT,d7
	bne.s	.l
	lea	press_fire,a0
	move.w	#230,d1
	moveq	#3,d2
	bsr	tp_center
	move.w	#1,tp_star
	move.w	#20,tp_starx
	move.w	#12,tp_stary
	move.w	#50*10,hs_timer
.w	bsr	tp_frame
	subq.w	#1,hs_timer
	beq.s	.out
	bsr	get_key
	tst.w	d0
	bpl.s	.out
	btst	#J_FIRE,joynew+1
	beq.s	.w
.out	bsr	tp_fadeout
	movem.l	(sp)+,d0-d7/a0-a4
	rts

; after a game: enter the table if the score is high enough
hs_check:
	movem.l	d0-d7/a0-a4,-(sp)
	tst.w	devmode
	bne	.x
	move.l	score,d0
	lea	hs_table+(HISCORE_COUNT-1)*8,a0
	cmp.l	(a0),d0
	bls	.show
	; find the place
	lea	hs_table,a0
	moveq	#0,d7
.f	cmp.l	(a0),d0
	bhi.s	.got
	addq.l	#8,a0
	addq.w	#1,d7
	bra.s	.f
.got	; move the lower ones down
	lea	hs_table+(HISCORE_COUNT-1)*8,a1
.mv	cmp.l	a0,a1
	bls.s	.ins
	move.l	-8(a1),(a1)
	move.l	-4(a1),4(a1)
	subq.l	#8,a1
	bra.s	.mv
.ins	move.l	a0,a3
	move.l	d0,(a3)
	moveq	#SONG_WIN,d0
	bsr	play_song
	bsr	tp_open
	lea	hs_new,a0
	moveq	#16,d1
	moveq	#3,d2
	bsr	tp_bigcenter
	lea	pwbuf,a0
	move.w	#'AA',(a0)
	move.b	#'A',2(a0)
	clr.b	3(a0)
	moveq	#3,d0
	bsr	letters_entry
	lea	pwbuf,a0
	move.b	(a0)+,4(a3)
	move.b	(a0)+,5(a3)
	move.b	(a0)+,6(a3)
	bsr	tp_fadeout
.show	bsr	hs_show
.x	movem.l	(sp)+,d0-d7/a0-a4
	rts

; ===========================================================================
; HELP (d0 = 0 title, 1..3 = act), PAUSE, GAME OVER, WIN, DEMO END
; ===========================================================================
help_page:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	d0,d7
	bsr	tp_open
	lea	help_title,a0
	moveq	#8,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lsl.w	#2,d7
	lea	help_texts,a0
	move.l	(a0,d7.w),a0
	moveq	#2,d0
	moveq	#36,d1
	moveq	#1,d2
	bsr	tp_print
	lea	help_keys,a0
	moveq	#2,d0
	move.w	#204,d1
	moveq	#2,d2
	bsr	tp_print
	bsr	tp_wait
	bsr	tp_fadeout
	movem.l	(sp)+,d0-d7/a0-a4
	rts

pause_page:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	tp_open
	move.w	#16,fade
	lea	pause_t1,a0
	moveq	#90,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lea	pause_t2,a0
	move.w	#130,d1
	moveq	#1,d2
	bsr	tp_center
	move.w	mt_master,-(sp)
	move.w	#MUSIC_VOLUME/4,mt_master
.l	bsr	tp_frame
	bsr	get_key
	cmp.w	#K_P,d0
	beq.s	.out
	btst	#J_FIRE,joynew+1
	beq.s	.l
.out	move.w	(sp)+,mt_master
	bsr	flush_input
	movem.l	(sp)+,d0-d7/a0-a4
	rts

gameover_screen:
	moveq	#SONG_GAMEOVER,d0
	bsr	play_song
	moveq	#0,d0
	bsr	wind_set
	bsr	tp_open
	lea	go_t1,a0
	moveq	#80,d1
	moveq	#3,d2
	bsr	tp_bigcenter
	lea	go_t2,a0
	move.w	#120,d1
	moveq	#1,d2
	bsr	tp_center
	bsr	score_line
	move.w	#150,d1
	moveq	#2,d2
	bsr	tp_center
	lea	press_fire,a0
	move.w	#220,d1
	moveq	#1,d2
	bsr	tp_center
	bsr	tp_wait
	bsr	tp_fadeout
	rts

win_screen:
	moveq	#SONG_WIN,d0
	bsr	play_song
	bsr	tp_open
	lea	win_t1,a0
	moveq	#40,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lea	win_t2,a0
	moveq	#70,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lea	win_t3,a0
	moveq	#110,d1
	moveq	#1,d2
	bsr	tp_print
	; the Christmas Eve bonus
	lea	linebuf,a1
	lea	win_t4,a0
.wb	move.b	(a0)+,(a1)+
	bne.s	.wb
	subq.l	#1,a1
	move.l	eve_won,d0
	moveq	#5,d1
	bsr	num_str_sp
.wc	move.b	(a0)+,(a1)+
	bne.s	.wc
	lea	linebuf,a0
	move.w	#182,d1
	moveq	#2,d2
	bsr	tp_center
	bsr	score_line
	move.w	#200,d1
	moveq	#3,d2
	bsr	tp_center
	move.w	#1,tp_star
	move.w	#152,tp_starx
	move.w	#10,tp_stary
	bsr	tp_wait
	bsr	tp_fadeout
	rts

demo_end_screen:
	bsr	tp_open
	lea	demo_t1,a0
	moveq	#12,d1
	moveq	#2,d2
	bsr	tp_bigcenter
	lea	demo_t2,a0
	moveq	#2,d0
	moveq	#44,d1
	moveq	#1,d2
	bsr	tp_print
	bsr	tp_wait
	bsr	tp_fadeout
	rts

; ===========================================================================
; keys during the acts: P pause, F1 help, M music, ESC quit, N skip (dev)
; d0 = 0 (go on), 1 (quit to title), 2 (skip level, dev mode)
; d0 in: act number for the help page
; ===========================================================================
game_keys:
	movem.l	d1-d7/a0-a4,-(sp)
	move.w	d0,gk_act
	bsr	eve_tick			; the Christmas Eve clock runs while playing
	bsr	get_key
	tst.w	d0
	bmi	.none
	cmp.w	#K_ESC,d0
	beq	.quit
	cmp.w	#K_M,d0
	bne.s	.k1
	bsr	mt_toggle
	bra	.none
.k1	cmp.w	#K_N,d0
	bne.s	.k2
	tst.w	devmode
	beq	.none
	moveq	#2,d0
	bra	.x
.k2	cmp.w	#K_P,d0
	bne.s	.k3
	bsr	save_screen_state
	bsr	pause_page
	bsr	load_screen_state
	bra	.none
.k3	cmp.w	#K_F1,d0
	bne.s	.none
	bsr	save_screen_state
	move.w	gk_act,d0
	bsr	help_page
	bsr	load_screen_state
.none	moveq	#0,d0
	bra.s	.x
.quit	moveq	#1,d0
.x	movem.l	(sp)+,d1-d7/a0-a4
	rts

; the text pages change the snow and double buffering: keep them
save_screen_state:
	movem.w	snow_x0,d0-d3
	movem.w	d0-d3,gk_snow
	move.w	dbuf_on,gk_dbuf
	move.w	wind,gk_wind
	rts
load_screen_state:
	movem.w	gk_snow,d0-d3
	bsr	snow_init
	move.w	gk_dbuf,dbuf_on
	move.w	gk_wind,wind
	move.w	#16,fade
	move.w	#16,fade_target
	bsr	flush_input
	rts

; ===========================================================================
; data
; ===========================================================================
	section	scrdata,data
tp_pal:		dc.w	$113,$fff,$fd3,$e33
tp_grad:	dc.w	$013,$013,$014,$014,$015,$015,$025,$026,$026,$127,$127,$128
		dc.w	$138,$138,$139,$239,$23a,$24a,$24a,$34b,$34b,$35b,$45c,$45c
		dc.w	$46c,$56c,$56d,$67d,$67d,$78d,$89e,$9ae
st_fadecols:	dc.w	$112,$334,$667,$99a,$ccd,$fff
sintab:		; 256 words, -64..64
		dc.w	0,2,3,5,6,8,9,11,12,14,16,17,19,20,22,23
		dc.w	24,26,27,29,30,32,33,34,36,37,38,39,41,42,43,44
		dc.w	45,46,47,48,49,50,51,52,53,54,55,56,56,57,58,59
		dc.w	59,60,60,61,61,62,62,62,63,63,63,64,64,64,64,64
		dc.w	64,64,64,64,64,64,63,63,63,62,62,62,61,61,60,60
		dc.w	59,59,58,57,56,56,55,54,53,52,51,50,49,48,47,46
		dc.w	45,44,43,42,41,39,38,37,36,34,33,32,30,29,27,26
		dc.w	24,23,22,20,19,17,16,14,12,11,9,8,6,5,3,2
		dc.w	0,-2,-3,-5,-6,-8,-9,-11,-12,-14,-16,-17,-19,-20,-22,-23
		dc.w	-24,-26,-27,-29,-30,-32,-33,-34,-36,-37,-38,-39,-41,-42,-43,-44
		dc.w	-45,-46,-47,-48,-49,-50,-51,-52,-53,-54,-55,-56,-56,-57,-58,-59
		dc.w	-59,-60,-60,-61,-61,-62,-62,-62,-63,-63,-63,-64,-64,-64,-64,-64
		dc.w	-64,-64,-64,-64,-64,-64,-63,-63,-63,-62,-62,-62,-61,-61,-60,-60
		dc.w	-59,-59,-58,-57,-56,-56,-55,-54,-53,-52,-51,-50,-49,-48,-47,-46
		dc.w	-45,-44,-43,-42,-41,-39,-38,-37,-36,-34,-33,-32,-30,-29,-27,-26
		dc.w	-24,-23,-22,-20,-19,-17,-16,-14,-12,-11,-9,-8,-6,-5,-3,-2

story_pics:	dc.l	pic1,pic2,pic3,pic4,pic5,pic6,pic7,pic8,pic9
story_lights:	dc.l	pic1_lights,pic2_lights,pic3_lights,pic4_lights
		dc.l	pic5_lights,pic6_lights,pic7_lights,pic8_lights,pic9_lights
story_texts:	dc.l	st1,st2,st3,st4,st5,st6,st7,st8,st9
story_songs:	dc.w	SONG_STORY,SONG_STORY,SONG_STORY,SONG_HOUSETOP,SONG_WENCES
		dc.w	SONG_FAITHFUL,SONG_FAITHFUL,SONG_WIN,SONG_STORY

title_items:	dc.l	ti1,ti2,ti3,ti4
stage_names:	dc.l	sn0,sn1,sn2,sn3,sn4,sn5,sn6,sn7,sn8,sn9,sn10,sn11
help_texts:	dc.l	help0,help1,help2,help3

hs_default:	dc.l	10000
		dc.b	"MRK",0
		dc.l	8000
		dc.b	"ELF",0
		dc.l	6000
		dc.b	"STR",0
		dc.l	5000
		dc.b	"SNT",0
		dc.l	4000
		dc.b	"RUD",0
		dc.l	3000
		dc.b	"JIN",0
		dc.l	2000
		dc.b	"BEL",0
		dc.l	1000
		dc.b	"XMS",0

; raw key code -> letter (0 = none)
rawkeys:	dc.b	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
		dc.b	"QWERTYUIOP",0,0,0,0,0,0
		dc.b	"ASDFGHJKL",0,0,0,0,0,0,0
		dc.b	0,"ZXCVBNM",0,0,0,0,0,0,0,0

xg_text1	dc.b	"MERRY CHRISTMAS!",0
xg_text2	dc.b	"IT IS CHRISTMAS EVE!",0
ti1		dc.b	"START GAME",0
ti2		dc.b	"PASSWORD",0
ti3		dc.b	"HIGH SCORES",0
ti4		dc.b	"HELP  (F1)",0
sel_mark_on	dc.b	">",0
sel_mark_off	dc.b	" ",0
ver_text	VERSION_STR
		dc.b	0
demo_text	dc.b	"DEMO",0
dev_on		dc.b	"DEV",0
dev_off		dc.b	"   ",0
credit_text	dc.b	"CREATED BY MARK STRONKS, STRONKIE SOFT",0
press_fire	dc.b	"PRESS FIRE",0
pw_t1		dc.b	"WELL DONE!",0
pw_t2		dc.b	"YOUR PASSWORD IS",0
pw_t3		dc.b	"IT STARTS THE GAME AT",0
pw_enter	dc.b	"ENTER THE PASSWORD",0
pw_wrong	dc.b	"SORRY, WRONG PASSWORD!",0
hs_enter	dc.b	"ENTER YOUR NAME",0
le_help1	dc.b	"UP/DOWN = LETTER  LEFT/RIGHT = MOVE",0
le_help2	dc.b	"OR TYPE IT. FIRE/RETURN = OK",0
hs_title	dc.b	"HIGH SCORES",0
hs_new		dc.b	"NEW HIGH SCORE!",0
t_score		dc.b	"SCORE ",0
t_lives		dc.b	"   LIVES ",0
help_title	dc.b	"HOW TO PLAY",0
pause_t1	dc.b	"PAUSED",0
pause_t2	dc.b	"PRESS P OR FIRE TO PLAY ON",0
go_t1		dc.b	"GAME OVER",0
go_t2		dc.b	"CHRISTMAS IS NOT SAVED... YET!",0
win_t1		dc.b	"WE DID IT!",0
win_t2		dc.b	"MERRY CHRISTMAS!",0
win_t4		dc.b	"BEFORE MIDNIGHT BONUS:",0
win_t3		dc.b	"THE TOYS ARE MADE, THE LIST IS",10
		dc.b	"CHECKED AND EVERY PRESENT IS",10
		dc.b	"DELIVERED. SANTA STRONKIE AND THE",10
		dc.b	"LITTLE ELF FLY HOME TOGETHER.",10,10
		dc.b	"  THANK YOU FOR PLAYING!",0
demo_t1		dc.b	"END OF THE DEMO",0
demo_t2		dc.b	"THANK YOU FOR PLAYING THE DEMO OF",10
		dc.b	"SANTA STRONKIE - ELF RESCUE!",10,10
		dc.b	"THE FULL GAME HAS:",10
		dc.b	" - ALL 5 TOY WORKSHOP LEVELS, WITH",10
		dc.b	"   TIMERS AND A BROKEN MACHINE",10
		dc.b	" - 2 DAYS AT THE NAUGHTY OR NICE",10
		dc.b	"   DESK, 20 CHILDREN, TRICK CASES",10
		dc.b	" - 3 STREETS OF GIFT CHASE WITH",10
		dc.b	"   WIND, ICE AND SNOWMEN",10
		dc.b	" - PASSWORDS AND THE HAPPY ENDING",10,10
		dc.b	"GET IT ON STRONKIE.ITCH.IO",10,10
		dc.b	"CREATED BY MARK STRONKS,",10
		dc.b	"STRONKIE SOFT",0
help_keys	dc.b	"P=PAUSE  M=MUSIC  F1=HELP  ESC=QUIT",10
		dc.b	"JOYSTICK PORT 2 OR CURSOR KEYS+SPACE",10,10
		dc.b	"           PRESS FIRE",0
help0		dc.b	"MAKE THE TOYS, CHECK THE LIST AND",10
		dc.b	"CHASE SANTA STRONKIE TO DELIVER",10
		dc.b	"THE LOST PRESENTS!",10,10
		dc.b	"ACT 1: GRAB THE RIGHT PARTS FROM",10
		dc.b	"  THE BELTS, BRING THEM TO THE BENCH",10
		dc.b	"ACT 2: STAMP EVERY CHILD NAUGHTY",10
		dc.b	"  OR NICE",10
		dc.b	"ACT 3: CATCH PRESENTS AND THROW",10
		dc.b	"  THEM TO THE HOUSES",10,10
		dc.b	"YOU GET A PASSWORD AFTER EVERY",10
		dc.b	"LEVEL. EXTRA LIFE EVERY 10000.",0
help1		dc.b	"ACT 1 - THE TOY WORKSHOP",10,10
		dc.b	"GOAL: MAKE ALL THE TOYS OF THE ORDER.",10
		dc.b	"EVERY TOY = 1 WOOD + 1 PAINT + 1 PART.",10
		dc.b	"THE BENCH (RIGHT) SHOWS WHAT YOU NEED.",10,10
		dc.b	"1. WALK UNDER A BELT (LEFT/RIGHT)",10
		dc.b	"2. FIRE WHEN THE PART IS AT THE BOTTOM",10
		dc.b	"3. WALK TO THE BENCH, PRESS FIRE",10
		dc.b	"4. DO THIS FOR ALL 3 PARTS = 1 TOY!",10,10
		dc.b	"THE STAR SHOWS YOU WHERE TO GO.",10
		dc.b	"WRONG PART? FIRE AWAY FROM THE BENCH",10
		dc.b	"THROWS IT AWAY. NO COAL ON THE BENCH!",10
		dc.b	"UP = JUMP",0
help2		dc.b	"ACT 2 - NAUGHTY OR NICE",10,10
		dc.b	"GOAL: STAMP EVERY CHILD RIGHT.",10
		dc.b	"READ THE 3 CLUES ON THE FILE:",10
		dc.b	" 2 OR MORE GOOD DEEDS  = NICE",10
		dc.b	" 2 OR MORE BAD DEEDS   = NAUGHTY",10
		dc.b	" MIXED = THE LETTER DECIDES",10
		dc.b	"   (KIND LETTER NICE, RUDE NAUGHTY)",10
		dc.b	" A FORGED LETTER = NAUGHTY",10,10
		dc.b	"LEFT  = STAMP NAUGHTY",10
		dc.b	"RIGHT = STAMP NICE",10
		dc.b	"UP    = BIG BOOK (RULES / RECORD)",10
		dc.b	"DOWN  = NEXT FILE",0
help3		dc.b	"ACT 3 - THE GIFT CHASE",10,10
		dc.b	"GOAL: GIVE PRESENTS TO THE HOUSES",10
		dc.b	"WITH A RED STOCKING AND CATCH SANTA!",10,10
		dc.b	"LEFT/RIGHT = STEER THE SLED",10
		dc.b	"UP / DOWN  = FASTER / SLOWER",10
		dc.b	"FIRE       = THROW A PRESENT",10,10
		dc.b	"CATCH THE PRESENTS SANTA DROPS.",10
		dc.b	"THROW WHEN YOU ARE LEVEL WITH THE",10
		dc.b	"DOOR OR THE ROOF OF A STOCKING HOUSE",10
		dc.b	"(THE SCREEN SAYS THROW NOW!).",10
		dc.b	"THE PRESENT FLIES TO THAT HOUSE.",10
		dc.b	"MIND THE SNOWMEN AND THE ICE.",10
		dc.b	"GRAB MILK + COOKIES AND RUDOLPH'S",10
		dc.b	"RED NOSE (NO BROKEN WINDOWS)!",0

sn0		dc.b	"THE BEGINNING",0
sn1		dc.b	"ACT 1 - LEVEL 1",0
sn2		dc.b	"ACT 1 - LEVEL 2",0
sn3		dc.b	"ACT 1 - LEVEL 3",0
sn4		dc.b	"ACT 1 - LEVEL 4",0
sn5		dc.b	"ACT 1 - LEVEL 5",0
sn6		dc.b	"ACT 2 - DAY 1",0
sn7		dc.b	"ACT 2 - DAY 2",0
sn8		dc.b	"ACT 3 - STREET 1",0
sn9		dc.b	"ACT 3 - STREET 2",0
sn10		dc.b	"ACT 3 - STREET 3",0
sn11		dc.b	"THE END",0

; --- the story (one line per text line, max 38 letters) ---
st1	dc.b	"CHRISTMAS EVE AT THE NORTH POLE.",10,10
	dc.b	"IN CHRISTMAS TOWN THE SNOW IS",10
	dc.b	"FALLING AND THE WIND IS BLOWING.",10,10
	dc.b	"HIGH ABOVE THE ROOFTOPS, A MAGICAL",10
	dc.b	"SPARKLING STAR COMES DOWN",10
	dc.b	"FROM THE SKY...",0
st2	dc.b	"...TO A LITTLE ELF, FAST ASLEEP.",10,10
	dc.b	"TWINKLE, TWINKLE!",10
	dc.b	"THE STAR WAKES HIM UP.",10,10
	dc.b	"STAR: WAKE UP, LITTLE ELF!",10
	dc.b	"THE TOYS ARE NOT MADE YET!",0
st3	dc.b	"THE STAR GUIDES THE LITTLE ELF",10
	dc.b	"THROUGH THE SNOW AND THE WIND...",10,10
	dc.b	"RUN, LITTLE ELF, RUN!",10,10
	dc.b	"...ALL THE WAY TO",10
	dc.b	"SANTA'S TOY WORKSHOP!",0
st4	dc.b	"ACT 1 - THE TOY WORKSHOP",10,10
	dc.b	"READ THE ORDER AT THE TOP.",10
	dc.b	"EVERY TOY NEEDS ONE WOOD PART,",10
	dc.b	"ONE PAINT AND ONE PART.",10,10
	dc.b	"GRAB THEM FROM THE BELTS WITH FIRE",10
	dc.b	"AND BRING THEM TO THE WORKBENCH.",10
	dc.b	"THE BENCH SHOWS WHAT YOU NEED.",10,10
	dc.b	"NO COAL! WRONG PARTS COST A LIFE.",0
st5	dc.b	"ACT 2 - NAUGHTY OR NICE",10,10
	dc.b	"THE TOYS ARE DONE! NOW THE LIST",10
	dc.b	"MUST BE CHECKED... TWICE.",10,10
	dc.b	"2+ GOOD DEEDS = NICE",10
	dc.b	"2+ BAD DEEDS = NAUGHTY",10
	dc.b	"OTHERWISE THE LETTER DECIDES.",10
	dc.b	"A FORGED LETTER IS NAUGHTY.",10,10
	dc.b	"LEFT = NAUGHTY    RIGHT = NICE",10
	dc.b	"UP = BIG BOOK     DOWN = NEXT",10,10
	dc.b	"GLORY TO THE LIST!",0
st6	dc.b	"HO HO HO!",10,10
	dc.b	"SANTA STRONKIE FLIES AWAY FROM",10
	dc.b	"THE NORTH POLE TO DELIVER",10
	dc.b	"THE GIFTS...",10,10
	dc.b	"BUT OH NO! THE LITTLE ELF SEES",10
	dc.b	"THE GIFTS FALLING OUT",10
	dc.b	"OF THE SLEIGH!",0
st7	dc.b	"ACT 3 - THE GIFT CHASE",10,10
	dc.b	"CHASE SANTA STRONKIE ON YOUR SLED!",10,10
	dc.b	"CATCH THE FALLING PRESENTS AND",10
	dc.b	"THROW THEM TO THE HOUSES",10
	dc.b	"WITH A STOCKING.",10,10
	dc.b	"AIM FOR THE DOOR OR THE CHIMNEY,",10
	dc.b	"NOT THE WINDOWS!",10,10
	dc.b	"FIRE = THROW   UP = FASTER",0
st8	dc.b	"AT LAST THE LITTLE ELF CATCHES UP",10
	dc.b	"WITH SANTA STRONKIE...",10,10
	dc.b	"...AND HOPS ON THE SLEIGH!",10,10
	dc.b	"WE DID IT!",10,10
	dc.b	"TOGETHER THEY FLY BACK",10
	dc.b	"TO THE NORTH POLE, JUST BEFORE",10
	dc.b	"THE CLOCK STRIKES MIDNIGHT.",0
st9	dc.b	"CHRISTMAS MORNING.",10,10
	dc.b	"THE FIRE IS STILL GLOWING, THE",10
	dc.b	"PRESENTS ARE OPEN AND THE LITTLE",10
	dc.b	"ELF IS FAST ASLEEP UNDER THE TREE.",10,10
	dc.b	"SLEEP WELL, LITTLE ELF.",10
	dc.b	"YOU SAVED CHRISTMAS!",10,10,10
	dc.b	"MERRY CHRISTMAS",10
	dc.b	"FROM STRONKIE SOFT",10,10,10
	dc.b	"SANTA STRONKIE - ELF RESCUE",10,10
	dc.b	"GAME, CODE, GRAPHICS AND DESIGN",10
	dc.b	"MARK STRONKS",10,10
	dc.b	"PICTURES",10
	dc.b	"MARK STRONKS",10,10
	dc.b	"MUSIC",10
	dc.b	"CLASSIC CHRISTMAS CAROLS:",10
	dc.b	"JINGLE BELLS, SILENT NIGHT,",10
	dc.b	"WE WISH YOU A MERRY CHRISTMAS,",10
	dc.b	"DECK THE HALLS, GOD REST YE",10
	dc.b	"MERRY GENTLEMEN, JOY TO THE WORLD,",10
	dc.b	"O CHRISTMAS TREE, UP ON THE",10
	dc.b	"HOUSETOP, GOOD KING WENCESLAS,",10
	dc.b	"O COME ALL YE FAITHFUL",10,10
	dc.b	"BOOT INTRO MUSIC",10
	dc.b	"ANIMAL / SAC",10,10
	dc.b	"A STRONKIE SOFT GAME (C) 2026",10,10,10
	dc.b	"THANK YOU FOR PLAYING!",0
	even

	section	scrbss,bss
twinkpal	ds.w	16
title_sel	ds.w	1
title_idle	ds.w	1
title_attract	ds.w	1
wind_bells	ds.w	1
xg_done		ds.w	1
cur_song	ds.w	1
tp_star		ds.w	1
tp_starx	ds.w	1
tp_stary	ds.w	1
st_scene	ds.w	1
st_pic		ds.l	1
st_lights	ds.l	1
st_pos		ds.w	1
st_end		ds.w	1
st_done		ds.w	1
st_tick		ds.w	1
st_spx		ds.w	1
st_spy		ds.w	1
pwbuf		ds.b	8
linebuf		ds.b	48
le_count	ds.w	1
le_pos		ds.w	1
hs_table	ds.b	HISCORE_COUNT*8
hs_timer	ds.w	1
gk_act		ds.w	1
gk_snow		ds.w	4
gk_dbuf		ds.w	1
gk_wind		ds.w	1
