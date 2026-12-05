; ---------------------------------------------------------------------------
; act1.s - ACT 1: THE TOY WORKSHOP (recipe game)
; Three belts bring WOOD, PAINT and PARTS down. The elf grabs a part under a
; belt (fire) and puts it on the workbench (fire). Each toy needs one part
; of every belt (recipes in levels.s). Static screen, double buffered bobs.
; ---------------------------------------------------------------------------
A1_ITEMS	equ	6			; parts per belt at most
A1_TOP		equ	34			; parts appear here
A1_GRAB		equ	156			; from here a part can be grabbed
A1_BOTTOM	equ	180			; and here it falls into the hopper
A1_ELFY		equ	196			; elf sprite top (feet on the floor)
A1_BENCHX	equ	222			; elf x from here = at the workbench
A1_SCR0		equ	bigbuf
A1_SCR1		equ	bigbuf+SCRSIZE
A1_CLEAN	equ	bigbuf+SCRSIZE*2

	section	code,code

; d0 = level 0..4 -> d0 = R_CLEAR / R_RETRY / R_GAMEOVER / R_QUIT
act1_play:
	movem.l	d1-d7/a0-a6,-(sp)
	move.w	d0,a1_level
	lsl.w	#2,d0
	lea	act1_levels,a0
	move.l	(a0,d0.w),a0
	move.w	(a0)+,a1_speed
	move.w	(a0)+,a1_time
	move.w	(a0)+,a1_junk
	move.w	(a0)+,a1_hasbreak
	move.l	a0,a1_order			; first order
	; count the toys of the level
	moveq	#0,d1
.ct	move.b	(a0)+,d0
	cmp.b	#-2,d0
	beq.s	.cte
	tst.b	d0
	bmi.s	.ct
	addq.w	#1,d1
	bra.s	.ct
.cte	move.w	d1,a1_total
	clr.w	a1_made
	clr.w	a1_toyidx
	move.w	#1,a1_ordnum
	clr.w	a1_pile
	clr.w	a1_piletime
	move.w	#-1,a1_lastmin
	; screen
	lea	act1bg+32,a0
	lea	A1_CLEAN,a1
	move.w	#256,d1
	bsr	copy_screen
	lea	A1_CLEAN,a0
	lea	A1_SCR0,a1
	lea	A1_SCR1,a2
	bsr	bobs_setup
	; belt labels
	lea	a1t_wood,a0
	moveq	#4,d0
	moveq	#23,d1
	moveq	#2,d2
	moveq	#-1,d3
	bsr	text_all
	lea	a1t_paint,a0
	moveq	#11,d0
	bsr	text_all
	lea	a1t_parts,a0
	moveq	#19,d0
	bsr	text_all
	lea	a1t_bench,a0
	moveq	#30,d0
	moveq	#91,d1
	moveq	#12,d2
	bsr	text_all
	; state
	lea	a1_items,a0
	move.w	#3*A1_ITEMS*3-1,d0
.ci	clr.w	(a0)+
	dbra	d0,.ci
	move.w	#40,a1_elfx
	move.w	#1,a1_dir
	move.w	#-1,a1_carry
	clr.w	a1_jump
	clr.w	a1_anim
	clr.w	a1_tick
	clr.w	a1_msgt
	move.w	#-1,a1_broken
	clr.w	a1_breaktime
	clr.w	a1_popt
	clr.w	a1_hammer
	lea	a1_spark,a0
	moveq	#4*3-1,d0
.cs	clr.w	(a0)+
	dbra	d0,.cs
	clr.w	a1_frames
	move.w	#-1,a1_lasthint
	bsr	a1_new_target
	bsr	a1_draw_hud
	; snow in the window
	move.w	#206,d0
	move.w	#258,d1
	moveq	#30,d2
	moveq	#84,d3
	bsr	snow_init
	move.w	#2,wind
	moveq	#SONG_ACT1,d0
	bsr	play_song
	moveq	#0,d0
	bsr	wind_set
	clr.w	fade
	move.w	#16,fade_target
	bsr	flush_input
	; "ACT 1 - LEVEL n  GET READY!"
	lea	a1t_ready,a0
	move.w	a1_level,d0
	addq.w	#1,d0
	add.b	#'0',d0
	move.b	d0,a1t_readyn
	bsr	a1_message
	move.w	#100,d7
.rdy	bsr	a1_frame
	subq.w	#1,d7
	bne.s	.rdy
	bsr	flush_input

; ---------------------------------------------------------------------------
.loop	bsr	a1_frame
	addq.w	#1,a1_frames
	bsr	a1_xmas				; snow piles up, the clock goes on
	moveq	#1,d0
	bsr	game_keys
	cmp.w	#1,d0
	beq	.quit
	cmp.w	#2,d0
	beq	.clear
	bsr	a1_logic
	tst.w	d0
	beq.s	.loop
	cmp.w	#1,d0
	beq	.clear
	cmp.w	#2,d0
	beq	.timeup
	; 3: no lives left
	moveq	#R_GAMEOVER,d7
	bra	.out
.timeup	lea	a1t_timeup,a0
	bsr	a1_message
	moveq	#SFX_HURT,d0
	bsr	sfx_play
	bsr	lose_life
	moveq	#R_RETRY,d7
	tst.w	lives
	bne	.out
	moveq	#R_GAMEOVER,d7
	bra	.out
.clear	; time bonus
	moveq	#0,d0
	move.w	a1_time,d0
	mulu.w	#TIME_BONUS,d0
	bsr	add_score
	bsr	a1_draw_hud
	lea	a1t_clear,a0
	bsr	a1_message
	moveq	#SFX_LIFE,d0
	bsr	sfx_play
	moveq	#R_CLEAR,d7
	bra.s	.out
.quit	moveq	#R_QUIT,d7
	bra.s	.fade
.out	move.w	#130,d6
.w	bsr	a1_frame
	subq.w	#1,d6
	bne.s	.w
.fade	clr.w	fade_target
.f	bsr	a1_frame
	tst.w	fade
	bne.s	.f
	clr.w	dbuf_on
	move.w	d7,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

; ---------------------------------------------------------------------------
; one frame of logic: d0 = 0 go on, 1 level clear, 2 time up, 3 game over
; ---------------------------------------------------------------------------
a1_logic:
	movem.l	d1-d7/a0-a4,-(sp)
	; --- timer
	tst.w	a1_time
	beq.s	.notime
	addq.w	#1,a1_tick
	cmp.w	#50,a1_tick
	blo.s	.notime
	clr.w	a1_tick
	subq.w	#1,a1_time
	cmp.w	#10,a1_time
	bhi.s	.nt
	moveq	#SFX_TICK,d0
	bsr	sfx_play
.nt	bsr	a1_draw_hud
	tst.w	a1_time
	bne.s	.notime
	moveq	#2,d0
	bra	.x
.notime	; --- messages
	tst.w	a1_msgt
	beq.s	.nomsg
	subq.w	#1,a1_msgt
	bne.s	.nomsg
	move.w	#-1,a1_lasthint
	bsr	a1_draw_recipe
.nomsg	tst.w	a1_popt
	beq.s	.np
	subq.w	#1,a1_popt
.np	tst.w	a1_hammer
	beq.s	.nh
	subq.w	#1,a1_hammer
.nh	; --- broken machine (level 5)
	tst.w	a1_hasbreak
	beq.s	.nobr
	tst.w	a1_breaktime
	bne.s	.nobr
	cmp.w	#50*18,a1_frames
	blo.s	.nobr
	move.w	#1,a1_breaktime
	moveq	#3,d1
	bsr	rnd_range
	move.w	d0,a1_broken
	clr.w	a1_hits
	add.b	#'1',d0
	move.b	d0,a1t_brokenn
	lea	a1t_broken,a0
	bsr	a1_message
	move.w	#150,a1_msgt
	moveq	#SFX_WRONG,d0
	bsr	sfx_play
.nobr	; --- belts
	moveq	#0,d6				; belt
.belt	cmp.w	a1_broken,d6
	beq	.nextb
	lea	a1_items,a2
	move.w	d6,d0
	mulu.w	#A1_ITEMS*6,d0
	add.w	d0,a2
	moveq	#A1_ITEMS-1,d7
	moveq	#0,d5				; 1 = room at the top
	move.w	#1000,d4			; highest part
.it	tst.w	(a2)
	beq.s	.inext
	move.w	a1_speed,d0
	add.w	d0,2(a2)			; y (fixed point 1/16)
	move.w	2(a2),d0
	lsr.w	#4,d0
	cmp.w	d4,d0
	bhs.s	.ih
	move.w	d0,d4
.ih	cmp.w	#A1_BOTTOM,d0
	blo.s	.inext
	clr.w	(a2)				; fell into the hopper
.inext	addq.l	#6,a2
	dbra	d7,.it
	; a new part at the top?
	cmp.w	#A1_TOP+BELT_GAP,d4
	blo.s	.nextb
	lea	a1_items,a2
	move.w	d6,d0
	mulu.w	#A1_ITEMS*6,d0
	add.w	d0,a2
	moveq	#A1_ITEMS-1,d7
.free	tst.w	(a2)
	beq.s	.spawn
	addq.l	#6,a2
	dbra	d7,.free
	bra.s	.nextb
.spawn	bsr	a1_pick_part			; d0 = part for belt d6
	move.w	#1,(a2)
	move.w	#A1_TOP<<4,2(a2)
	move.w	d0,4(a2)
.nextb	addq.w	#1,d6
	cmp.w	#3,d6
	blo	.belt
	; --- the elf
	move.w	joy,d1
	tst.w	a1_hammer
	bne.s	.nomove
	btst	#J_LEFT,d1
	beq.s	.e1
	subq.w	#ELF_SPEED,a1_elfx
	move.w	#-1,a1_dir
	addq.w	#1,a1_anim
.e1	btst	#J_RIGHT,d1
	beq.s	.e2
	addq.w	#ELF_SPEED,a1_elfx
	move.w	#1,a1_dir
	addq.w	#1,a1_anim
.e2	move.w	a1_elfx,d0
	cmp.w	#4,d0
	bge.s	.e3
	move.w	#4,a1_elfx
.e3	cmp.w	#300,d0
	ble.s	.e4
	move.w	#300,a1_elfx
.e4	and.w	#(1<<J_LEFT)|(1<<J_RIGHT),d1
	bne.s	.nomove
	clr.w	a1_anim
.nomove	; jump (up)
	tst.w	a1_jump
	bne.s	.jmp
	btst	#J_UP,joynew+1
	beq.s	.nj
	move.w	#16,a1_jump
	bra.s	.nj
.jmp	subq.w	#1,a1_jump
.nj	; --- fire
	btst	#J_FIRE,joynew+1
	beq	.nofire
	; under a belt?
	bsr	a1_belt_under			; d0 = belt or -1
	tst.w	d0
	bmi	.notbelt
	cmp.w	a1_broken,d0
	bne.s	.grab
	; repair the broken belt
	move.w	#8,a1_hammer
	moveq	#SFX_HAMMER,d0
	bsr	sfx_play
	addq.w	#1,a1_hits
	cmp.w	#REPAIR_HITS,a1_hits
	blo	.nofire
	move.w	#-1,a1_broken
	lea	a1t_fixed,a0
	bsr	a1_message
	moveq	#SFX_CORRECT,d0
	bsr	sfx_play
	moveq	#50,d0
	bsr	add_score
	bsr	a1_draw_hud
	bra	.nofire
.grab	tst.w	a1_carry
	bpl	.drop				; carrying: throw it away
	; the lowest part in the grab zone of belt d0
	lea	a1_items,a2
	mulu.w	#A1_ITEMS*6,d0
	add.w	d0,a2
	moveq	#A1_ITEMS-1,d7
	sub.l	a3,a3
	moveq	#0,d4
.gz	tst.w	(a2)
	beq.s	.gn
	move.w	2(a2),d0
	lsr.w	#4,d0
	cmp.w	#A1_GRAB,d0
	blo.s	.gn
	cmp.w	d4,d0
	blo.s	.gn
	move.w	d0,d4
	move.l	a2,a3
.gn	addq.l	#6,a2
	dbra	d7,.gz
	move.l	a3,d0
	beq	.nofire
	clr.w	(a3)
	move.w	4(a3),a1_carry
	moveq	#SFX_PICKUP,d0
	bsr	sfx_play
	bra	.nofire
.notbelt
	tst.w	a1_carry
	bmi	.nofire
	move.w	a1_elfx,d0
	cmp.w	#A1_BENCHX,d0
	blo	.drop
	; --- put the part on the bench
	move.w	a1_carry,d0
	move.w	d0,d5
	move.w	#-1,a1_carry
	cmp.w	#P_COAL,d0
	beq	.wrong
	ext.l	d0
	divu.w	#3,d0				; slot = belt of the part
	move.w	d0,d1
	lea	a1_slots,a0
	tst.b	(a0,d1.w)
	bne	.wrong				; already there
	lea	toy_recipes,a1
	move.w	a1_target,d2
	mulu.w	#3,d2
	add.w	d1,d2
	moveq	#0,d3
	move.b	(a1,d2.w),d3
	cmp.w	d3,d5
	bne	.wrong
	move.b	#1,(a0,d1.w)
	moveq	#PART_POINTS,d0
	bsr	add_score
	moveq	#SFX_DROP,d0
	bsr	sfx_play
	move.w	d1,d0
	bsr	a1_draw_slot
	; complete?
	lea	a1_slots,a0
	tst.b	(a0)
	beq	.hud
	tst.b	1(a0)
	beq	.hud
	tst.b	2(a0)
	beq	.hud
	; --- a toy is done!
	move.l	#TOY_POINTS,d0
	bsr	add_score
	moveq	#SFX_CORRECT,d0
	bsr	sfx_play
	addq.w	#1,a1_made
	move.w	a1_target,a1_poptoy
	move.w	#60,a1_popt
	move.w	#16,a1_jump
	move.w	#264,d0
	moveq	#96,d1
	bsr	a1_add_spark
	move.w	#290,d0
	moveq	#110,d1
	bsr	a1_add_spark
	move.w	#236,d0
	moveq	#112,d1
	bsr	a1_add_spark
	lea	a1t_done,a0
	move.w	a1_target,d0
	bsr	a1_toyname_msg
	; next toy / order / level
	addq.w	#1,a1_toyidx
	move.l	a1_order,a0
	move.w	a1_toyidx,d0
	tst.b	(a0,d0.w)
	bpl.s	.sameord
	; this order is complete
	lea	1(a0,d0.w),a0
	cmp.b	#-2,(a0)
	beq	.lvlclr
	move.l	a0,a1_order
	clr.w	a1_toyidx
	addq.w	#1,a1_ordnum
	lea	a1t_ordok,a0
	bsr	a1_message
.sameord
	bsr	a1_new_target
	bra.s	.hud
.wrong	moveq	#SFX_WRONG,d0
	bsr	sfx_play
	cmp.w	#FORGIVE_LEVELS,a1_level
	bhs.s	.wrong2
	lea	a1t_oops,a0			; the first levels: only a warning
	bsr	a1_message
	bra	.hud
.wrong2	lea	a1t_wrong,a0
	bsr	a1_message
	tst.w	a1_time
	beq.s	.wlife
	sub.w	#WRONG_TIME,a1_time
	bgt.s	.hud
	move.w	#1,a1_time
	bra.s	.hud
.wlife	bsr	lose_life
	bsr	a1_draw_hud
	tst.w	lives
	bne.s	.hud
	moveq	#3,d0
	bra.s	.x
.drop	move.w	#-1,a1_carry
	moveq	#SFX_DROP,d0
	bsr	sfx_play
.hud	bsr	a1_draw_hud
.nofire	bsr	a1_hint
	; sparkles
	lea	a1_spark,a0
	moveq	#3,d1
.sp	tst.w	4(a0)
	beq.s	.sn
	subq.w	#1,4(a0)
	subq.w	#1,2(a0)
.sn	addq.l	#6,a0
	dbra	d1,.sp
	moveq	#0,d0
	bra.s	.x
.lvlclr	moveq	#1,d0
.x	movem.l	(sp)+,d1-d7/a0-a4
	rts

; remember the carried part before it is cleared (used by .notbelt)
; (a1_carry is copied to a1_lastpart there)

; part for belt d6 -> d0
a1_pick_part:
	movem.l	d1-d3/a0,-(sp)
	move.w	a1_junk,d1
	beq.s	.nojunk
	move.w	d1,d3
	moveq	#100,d1
	bsr	rnd_range
	cmp.w	d3,d0
	bhs.s	.nojunk
	moveq	#P_COAL,d0
	bra.s	.x
.nojunk	; the part the bench needs from this belt, half of the time
	lea	a1_slots,a0
	tst.b	(a0,d6.w)
	bne.s	.rand
	moveq	#2,d1
	bsr	rnd_range
	tst.w	d0
	bne.s	.rand
	lea	toy_recipes,a0
	move.w	a1_target,d0
	mulu.w	#3,d0
	add.w	d6,d0
	moveq	#0,d1
	move.b	(a0,d0.w),d1
	move.w	d1,d0
	bra.s	.x
.rand	moveq	#3,d1
	bsr	rnd_range
	move.w	d6,d1
	mulu.w	#3,d1
	add.w	d1,d0
.x	movem.l	(sp)+,d1-d3/a0
	rts

; d0 = belt under the elf, or -1
a1_belt_under:
	movem.l	d1-d2/a0,-(sp)
	move.w	a1_elfx,d1
	addq.w	#8,d1				; centre of the elf
	lea	belt_x,a0
	moveq	#0,d0
.l	move.w	(a0)+,d2
	subq.w	#6,d2
	cmp.w	d2,d1
	blt.s	.n
	add.w	#28,d2
	cmp.w	d2,d1
	bgt.s	.n
	bra.s	.x
.n	addq.w	#1,d0
	cmp.w	#3,d0
	blo.s	.l
	moveq	#-1,d0
.x	movem.l	(sp)+,d1-d2/a0
	rts

; a new target toy: the next one of the order; empty bench
a1_new_target:
	movem.l	d0-d2/a0,-(sp)
	move.l	a1_order,a0
	move.w	a1_toyidx,d0
	moveq	#0,d1
	move.b	(a0,d0.w),d1
	move.w	d1,a1_target
	clr.b	a1_slots
	clr.b	a1_slots+1
	clr.b	a1_slots+2
	bsr	a1_draw_bench
	bsr	a1_draw_recipe
	movem.l	(sp)+,d0-d2/a0
	rts

; copy a part of the original Act 1 picture back: d0 = x (16s), d1 = y, d2 = words, d3 = lines
a1_restore:
	movem.l	d0-d7/a0-a1,-(sp)
	move.w	d1,d6
	mulu.w	#STRIDE,d6
	move.w	d0,d7
	lsr.w	#3,d7
	ext.l	d7
	add.l	d7,d6
	lea	act1bg+32,a0
	add.l	d6,a0
	lea	A1_CLEAN,a1
	add.l	d6,a1
	movem.w	d0-d3,-(sp)
	move.w	d2,d0
	move.w	d3,d1
	lsl.w	#2,d1
	moveq	#PLROW,d2
	sub.w	d0,d2
	sub.w	d0,d2
	move.w	d2,d3
	bsr	blit_copy
	bsr	blit_wait
	movem.w	(sp)+,d0-d3
	bsr	clean_rect
	movem.l	(sp)+,d0-d7/a0-a1
	rts

; the bench panel: MAKE: toy, the 3 parts it needs
a1_draw_bench:
	movem.l	d0-d7/a0-a2,-(sp)
	move.w	#224,d0
	moveq	#100,d1
	moveq	#6,d2
	moveq	#48,d3
	bsr	a1_restore
	; toy name
	move.w	a1_target,d0
	bsr	a1_toyname
	moveq	#29,d0
	moveq	#104,d1
	moveq	#12,d2
	moveq	#-1,d3
	bsr	text_all
	; the toy picture at the right
	move.w	a1_target,d0
	lsl.w	#2,d0
	lea	toy_bobs,a0
	move.l	(a0,d0.w),a1
	move.w	#294,d0
	moveq	#102,d1
	bsr	bob_stamp_all
	; parts
	moveq	#0,d4
.p	lea	toy_recipes,a0
	move.w	a1_target,d0
	mulu.w	#3,d0
	add.w	d4,d0
	moveq	#0,d1
	move.b	(a0,d0.w),d1
	lsl.w	#2,d1
	lea	part_bobs,a0
	move.l	(a0,d1.w),a1
	move.w	d4,d0
	mulu.w	#24,d0
	add.w	#238,d0
	moveq	#118,d1
	bsr	bob_stamp_all
	move.w	d4,d0
	bsr	a1_draw_slot
	addq.w	#1,d4
	cmp.w	#3,d4
	blo.s	.p
	movem.l	(sp)+,d0-d7/a0-a2
	rts

; the mark under slot d0: "?" missing, "+" on the bench
a1_draw_slot:
	movem.l	d0-d3/a0,-(sp)
	lea	a1t_q,a0
	moveq	#7,d2
	lea	a1_slots,a1
	tst.b	(a1,d0.w)
	beq.s	.m
	lea	a1t_ok,a0
	moveq	#9,d2
.m	mulu.w	#3,d0
	add.w	#30,d0
	move.w	#137,d1
	moveq	#3,d3
	bsr	text_all
	movem.l	(sp)+,d0-d3/a0
	rts

; the recipe bar: ORDER n: 2x TEDDY 1x TRAIN / TEDDY = BLOCK+YELLOW+BUTTONS
a1_draw_recipe:
	movem.l	d0-d7/a0-a3,-(sp)
	moveq	#0,d0
	moveq	#0,d1
	moveq	#20,d2
	moveq	#10,d3
	bsr	a1_restore
	; build line 1
	lea	linebuf,a1
	lea	a1t_order,a2
.c1	move.b	(a2)+,(a1)+
	bne.s	.c1
	subq.l	#1,a1
	move.w	a1_ordnum,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#':',(a1)+
	; count each toy type in the order
	moveq	#0,d6				; toy type
.ty	move.l	a1_order,a0
	moveq	#0,d5
.cnt	move.b	(a0)+,d0
	bmi.s	.cd
	cmp.b	d6,d0
	bne.s	.cnt
	addq.w	#1,d5
	bra.s	.cnt
.cd	tst.w	d5
	beq.s	.tn
	move.b	#' ',(a1)+
	add.b	#'0',d5
	move.b	d5,(a1)+
	move.b	#'X',(a1)+
	move.w	d6,d0
	bsr	a1_toyname
.c2	move.b	(a0)+,(a1)+
	bne.s	.c2
	subq.l	#1,a1
.tn	addq.w	#1,d6
	cmp.w	#TOY_COUNT,d6
	blo.s	.ty
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#1,d0
	moveq	#2,d1
	moveq	#12,d2
	moveq	#-1,d3
	bsr	text_all
	; line 2: the recipe of the toy to make now
	tst.w	a1_msgt
	bne	.x
	moveq	#0,d0
	moveq	#10,d1
	moveq	#20,d2
	moveq	#9,d3
	bsr	a1_restore
	lea	linebuf,a1
	move.w	a1_target,d0
	bsr	a1_toyname
.c3	move.b	(a0)+,(a1)+
	bne.s	.c3
	subq.l	#1,a1
	move.b	#' ',(a1)+
	move.b	#'=',(a1)+
	move.b	#' ',(a1)+
	moveq	#0,d4
.pn	lea	toy_recipes,a0
	move.w	a1_target,d0
	mulu.w	#3,d0
	add.w	d4,d0
	moveq	#0,d0
	move.w	a1_target,d0
	mulu.w	#3,d0
	add.w	d4,d0
	move.b	(a0,d0.w),d0
	and.w	#$ff,d0
	bsr	a1_partname
.c4	move.b	(a0)+,(a1)+
	bne.s	.c4
	subq.l	#1,a1
	cmp.w	#2,d4
	beq.s	.pe
	move.b	#'+',(a1)+
.pe	addq.w	#1,d4
	cmp.w	#3,d4
	blo.s	.pn
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#1,d0
	moveq	#11,d1
	moveq	#2,d2
	moveq	#-1,d3
	bsr	text_all
.x	movem.l	(sp)+,d0-d7/a0-a3
	rts

; show a message in the second line of the recipe bar for a while
a1_message:
	movem.l	d0-d3/a0,-(sp)
	move.l	a0,-(sp)
	moveq	#0,d0
	moveq	#10,d1
	moveq	#20,d2
	moveq	#9,d3
	bsr	a1_restore
	move.l	(sp)+,a0
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#11,d1
	moveq	#15,d2
	moveq	#-1,d3
	bsr	text_all
	move.w	#100,a1_msgt
	movem.l	(sp)+,d0-d3/a0
	rts

; "TEDDY DONE!" style message: a0 = text after the name, d0 = toy
a1_toyname_msg:
	movem.l	d0/a0-a2,-(sp)
	move.l	a0,a2
	lea	msgbuf,a1
	bsr	a1_toyname
.c	move.b	(a0)+,(a1)+
	bne.s	.c
	subq.l	#1,a1
.d	move.b	(a2)+,(a1)+
	bne.s	.d
	lea	msgbuf,a0
	bsr	a1_message
	movem.l	(sp)+,d0/a0-a2
	rts

; d0 = toy -> a0 = name
a1_toyname:
	lea	toy_names,a0
	bra.s	nth_string
; d0 = part -> a0 = name
a1_partname:
	lea	part_names,a0
; a0 = strings, d0 = index -> a0
nth_string:
	move.w	d0,-(sp)
.l	subq.w	#1,d0
	bmi.s	.x
.s	tst.b	(a0)+
	bne.s	.s
	bra.s	.l
.x	move.w	(sp)+,d0
	rts

; HUD: SCORE / TOYS / LIVES  and  LEVEL / TIME
a1_draw_hud:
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
	lea	a1t_toys,a2
.c3	move.b	(a2)+,(a1)+
	bne.s	.c3
	subq.l	#1,a1
	moveq	#0,d0
	move.w	a1_made,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	#'/',(a1)+
	moveq	#0,d0
	move.w	a1_total,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	lea	t_lives,a2
.c4	move.b	(a2)+,(a1)+
	bne.s	.c4
	subq.l	#1,a1
	moveq	#0,d0
	move.w	lives,d0
	moveq	#1,d1
	bsr	num_str
	move.b	(a0),(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#1,d0
	move.w	#230,d1
	moveq	#2,d2
	moveq	#0,d3
	bsr	text_all
	; line 2
	lea	linebuf,a1
	lea	a1t_level,a2
.c5	move.b	(a2)+,(a1)+
	bne.s	.c5
	subq.l	#1,a1
	move.w	a1_level,d0
	add.b	#'1',d0
	move.b	d0,(a1)+
	lea	a1t_time,a2
.c6	move.b	(a2)+,(a1)+
	bne.s	.c6
	subq.l	#1,a1
	tst.w	a1_time
	bne.s	.tm
	move.b	#'-',(a1)+
	move.b	#'-',(a1)+
	bra.s	.te
.tm	moveq	#0,d0
	move.w	a1_time,d0
	moveq	#2,d1
	bsr	num_str
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
.te	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	bsr	eve_str				; the Christmas Eve clock
	lea	a1t_dev,a2
	tst.w	devmode
	bne.s	.c7
	lea	a1t_nodev,a2
.c7	move.b	(a2)+,(a1)+
	bne.s	.c7
	lea	linebuf,a0
	moveq	#1,d0
	move.w	#242,d1
	moveq	#12,d2
	moveq	#0,d3
	bsr	text_all
	movem.l	(sp)+,d0-d7/a0-a3
	rts

; a sparkle at d0,d1 (lasts 24 frames, rises)
a1_add_spark:
	movem.l	d2/a0,-(sp)
	lea	a1_spark,a0
	moveq	#3,d2
.l	tst.w	4(a0)
	beq.s	.f
	addq.l	#6,a0
	dbra	d2,.l
	bra.s	.x
.f	move.w	d0,(a0)
	move.w	d1,2(a0)
	move.w	#24,4(a0)
.x	movem.l	(sp)+,d2/a0
	rts


; ---------------------------------------------------------------------------
; guidance: what should the player do now?  d0 = 0 grab from belt d1 (part d2),
; 1 bring part d2 to the bench, 2 throw part away, 3 repair belt d1
a1_state:
	movem.l	d3/a0,-(sp)
	move.w	a1_broken,d1
	bmi.s	.nb
	moveq	#3,d0
	bra.s	.x
.nb	move.w	a1_carry,d2
	bmi.s	.grab
	moveq	#2,d0
	cmp.w	#P_COAL,d2
	beq.s	.x
	moveq	#0,d1
	move.w	d2,d1
	divu.w	#3,d1				; slot of this part
	lea	a1_slots,a0
	tst.b	(a0,d1.w)
	bne.s	.x
	lea	toy_recipes,a0
	move.w	a1_target,d3
	mulu.w	#3,d3
	add.w	d1,d3
	moveq	#0,d0
	move.b	(a0,d3.w),d0
	cmp.w	d0,d2
	sne	d0
	ext.w	d0
	neg.w	d0				; 0 = needed, 1 = not
	addq.w	#1,d0				; 1 = bring, 2 = throw away
	bra.s	.x
.grab	; the first part still missing on the bench
	lea	a1_slots,a0
	moveq	#0,d1
.s	tst.b	(a0,d1.w)
	beq.s	.f
	addq.w	#1,d1
	cmp.w	#3,d1
	blo.s	.s
	moveq	#0,d1
.f	lea	toy_recipes,a0
	move.w	a1_target,d3
	mulu.w	#3,d3
	add.w	d1,d3
	moveq	#0,d2
	move.b	(a0,d3.w),d2
	moveq	#0,d0
.x	movem.l	(sp)+,d3/a0
	rts

; where the guiding Star floats: d0 = x, d1 = y, or d0 = -1
a1_guide_pos:
	movem.l	d2-d3/a0,-(sp)
	cmp.w	#A1_GUIDE_LEVELS,a1_level
	bhs.s	.none
	bsr	a1_state
	move.w	d0,d3
	lea	belt_x,a0
	cmp.w	#1,d0
	beq.s	.bench
	cmp.w	#2,d0
	beq.s	.elf
	add.w	d1,d1				; grab / repair: over the belt
	move.w	(a0,d1.w),d0
	move.w	#132,d1
	cmp.w	#3,d3
	bne.s	.bob
	moveq	#40,d1
	bra.s	.bob
.bench	move.w	#262,d0
	moveq	#80,d1
	bra.s	.bob
.elf	move.w	a1_elfx,d0
	move.w	#A1_ELFY-44,d1
.bob	move.w	framecnt,d2
	lsl.w	#3,d2
	and.w	#510,d2
	lea	sintab,a0
	move.w	(a0,d2.w),d2
	asr.w	#4,d2
	add.w	d2,d1
	bra.s	.x
.none	moveq	#-1,d0
.x	movem.l	(sp)+,d2-d3/a0
	rts

; the hint line (second line of the bar) in the first levels
a1_hint:
	movem.l	d0-d7/a0-a3,-(sp)
	cmp.w	#A1_GUIDE_LEVELS,a1_level
	bhs	.x
	tst.w	a1_msgt
	bne	.x
	bsr	a1_state
	move.w	d0,d7
	lsl.w	#8,d7
	or.b	d2,d7
	cmp.w	a1_lasthint,d7
	beq	.x
	move.w	d7,a1_lasthint
	lea	linebuf,a1
	move.w	d1,d6				; belt
	move.w	d2,d5				; part
	lsl.w	#2,d0
	lea	hint_texts,a2
	move.l	(a2,d0.w),a2			; "GRAB THE ",0 then the rest
	bsr	.cat
	cmp.w	#$200,d7
	bhs.s	.done				; (throw away / repair: no names)
	move.w	d5,d0
	bsr	a1_partname
	move.l	a0,a3
	exg	a2,a3
	bsr	.cat
	exg	a2,a3
	bsr	.cat				; " FROM THE " / " ON THE BENCH (FIRE)"
	cmp.w	#$100,d7
	bhs.s	.done
	move.w	d6,d0
	lea	belt_names,a0
	bsr	nth_string
	move.l	a0,a3
	exg	a2,a3
	bsr	.cat
	exg	a2,a3
.tail	bsr	.cat
.done	clr.b	(a1)
	moveq	#0,d0
	moveq	#10,d1
	moveq	#20,d2
	moveq	#9,d3
	bsr	a1_restore
	lea	linebuf,a0
	bsr	strlen
	neg.w	d0
	add.w	#40,d0
	asr.w	#1,d0
	moveq	#11,d1
	moveq	#2,d2
	moveq	#-1,d3
	bsr	text_all
.x	movem.l	(sp)+,d0-d7/a0-a3
	rts
.cat	move.b	(a2)+,(a1)+
	bne.s	.cat
	subq.l	#1,a1
	rts

; ---------------------------------------------------------------------------
; draw everything and show the frame
; ---------------------------------------------------------------------------
a1_frame:
	movem.l	d0-d7/a0-a4,-(sp)
	bsr	bobs_restore
	; parts on the belts
	moveq	#0,d6
.b	lea	a1_items,a2
	move.w	d6,d0
	mulu.w	#A1_ITEMS*6,d0
	add.w	d0,a2
	lea	belt_x,a3
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a3,d0.w),d5
	moveq	#A1_ITEMS-1,d7
.i	tst.w	(a2)
	beq.s	.in
	move.w	4(a2),d0
	lsl.w	#2,d0
	lea	part_bobs,a3
	move.l	(a3,d0.w),a1
	move.w	d5,d0
	move.w	2(a2),d1
	lsr.w	#4,d1
	bsr	bob_draw
.in	addq.l	#6,a2
	dbra	d7,.i
	addq.w	#1,d6
	cmp.w	#3,d6
	blo.s	.b
	; smoke on a broken belt
	move.w	a1_broken,d0
	bmi.s	.nbk
	add.w	d0,d0
	lea	belt_x,a3
	move.w	(a3,d0.w),d0
	move.w	framecnt,d1
	and.w	#16,d1
	lsr.w	#3,d1
	sub.w	d1,d0
	moveq	#34,d1
	lea	bob_puff,a1
	bsr	bob_draw
.nbk	; the carried part above the elf
	move.w	a1_carry,d0
	bmi.s	.nc
	move.w	d0,a1_lastpart
	lsl.w	#2,d0
	lea	part_bobs,a3
	move.l	(a3,d0.w),a1
	move.w	a1_elfx,d0
	move.w	#A1_ELFY-15,d1
	sub.w	a1_jumpy,d1
	bsr	bob_draw
.nc	; a finished toy pops up over the bench
	tst.w	a1_popt
	beq.s	.npop
	move.w	a1_poptoy,d0
	lsl.w	#2,d0
	lea	toy_bobs,a3
	move.l	(a3,d0.w),a1
	move.w	#264,d0
	move.w	a1_popt,d1
	lsr.w	#2,d1
	add.w	#66,d1
	bsr	bob_draw
.npop	; sparkles
	lea	a1_spark,a2
	moveq	#3,d7
.sp	tst.w	4(a2)
	beq.s	.sn
	move.w	(a2),d0
	move.w	2(a2),d1
	lea	bob_sparkle,a1
	bsr	bob_draw
.sn	addq.l	#6,a2
	dbra	d7,.sp
	; --- sprites: the elf
	bsr	spr_begin
	move.w	a1_jump,d0			; jump height: a little arc
	beq.s	.nj
	move.w	d0,d1
	neg.w	d1
	add.w	#16,d1
	mulu.w	d0,d1
	lsr.w	#3,d1
	move.w	d1,a1_jumpy
	bra.s	.jy
.nj	clr.w	a1_jumpy
.jy	bsr	a1_elf_frame			; a1 = image
	move.w	a1_elfx,d0
	move.w	#A1_ELFY,d1
	sub.w	a1_jumpy,d1
	moveq	#0,d2
	bsr	spr_pair
	; the Star shows the way (first levels)
	bsr	a1_guide_pos
	tst.w	d0
	bmi.s	.corner
	lea	star1,a1
	btst	#3,framecnt+1
	beq.s	.st1
	lea	star2,a1
.st1	moveq	#1,d2
	bsr	spr_pair
	bra.s	.nostar
.corner	move.w	#294,d0				; the Star watches from the corner
	moveq	#24,d1
	moveq	#2,d2
	bsr	star_corner
.nostar	bsr	snow_draw
	bsr	spr_end
	; --- copper
	bsr	cb_begin
	move.l	scr_back,a1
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
	; the garland of lights (lines 20-23): colours 7, 9 and 12 chase
	moveq	#20,d0
	bsr	cb_wait
	move.w	framecnt,d0
	lsr.w	#3,d0
	ext.l	d0
	divu.w	#3,d0
	swap	d0
	lea	light_cols,a1
	lea	a1_lightidx,a2
	moveq	#2,d3
.gl	move.w	d0,d1
	add.w	d1,d1
	move.w	(a1,d1.w),d2
	move.w	d0,-(sp)
	move.w	(a2)+,d0
	bsr	cb_color
	move.w	(sp)+,d0
	addq.w	#1,d0
	cmp.w	#3,d0
	blo.s	.gw
	moveq	#0,d0
.gw	dbra	d3,.gl
	moveq	#24,d0
	bsr	cb_wait
	lea	act1bg,a1
	moveq	#7,d0
	move.w	7*2(a1),d2
	bsr	cb_color
	moveq	#9,d0
	move.w	9*2(a1),d2
	bsr	cb_color
	moveq	#12,d0
	move.w	12*2(a1),d2
	bsr	cb_color
	bsr	cb_end
	bsr	frame_end
	movem.l	(sp)+,d0-d7/a0-a4
	rts

; the Christmas touches of Act 1 (every frame): snow piles up on the window
; sills and the workbench, the HUD clock follows the Christmas Eve clock
a1_xmas:
	movem.l	d0-d7/a0-a2,-(sp)
	bsr	eve_minutes
	cmp.w	a1_lastmin,d0
	beq.s	.c
	move.w	d0,a1_lastmin
	bsr	a1_draw_hud
.c	addq.w	#1,a1_piletime
	cmp.w	#PILE_STEP,a1_piletime
	blo	.x
	clr.w	a1_piletime
	cmp.w	#PILE_MAX,a1_pile
	bhs	.x
	addq.w	#1,a1_pile
	lea	a1_sills,a2
.s	move.w	(a2)+,d4			; x0
	bmi.s	.x
	move.w	(a2)+,d5			; x1
	move.w	(a2)+,d6			; base line
	move.w	(a2)+,d3			; -1 = grows up, 1 = grows down (bench edge)
	move.w	a1_pile,d7
	muls.w	d7,d3
	add.w	d3,d6				; the new layer's line
	add.w	d7,d4				; narrower as it grows
	add.w	d7,d4
	sub.w	d7,d5
	sub.w	d7,d5
	move.l	scr_clean,a1
	bsr	a1_snowline
	move.l	scr_front,a1
	bsr	a1_snowline
	move.l	scr_back,a1
	bsr	a1_snowline
	bra.s	.s
.x	movem.l	(sp)+,d0-d7/a0-a2
	rts

; a white line in screen a1: x d4..d5, line d6 (colour 2: plane 1 only)
a1_snowline:
	movem.l	d0-d3/a0,-(sp)
	move.w	d4,d0
.p	move.w	d6,d1
	mulu.w	#STRIDE,d1
	move.w	d0,d2
	lsr.w	#3,d2
	add.w	d2,d1
	lea	(a1,d1.l),a0
	move.w	d0,d3
	not.w	d3
	and.w	#7,d3
	bclr	d3,(a0)				; plane 0
	bset	d3,PLROW(a0)			; plane 1
	bclr	d3,PLROW*2(a0)			; plane 2
	bclr	d3,PLROW*3(a0)			; plane 3
	addq.w	#1,d0
	cmp.w	d5,d0
	ble.s	.p
	movem.l	(sp)+,d0-d3/a0
	rts

; the elf's picture -> a1
a1_elf_frame:
	movem.l	d0-d1/a0,-(sp)
	tst.w	a1_hammer
	beq.s	.nh
	lea	elf_throw2_r,a1
	cmp.w	#4,a1_hammer
	bhs.s	.dir
	lea	elf_throw1_r,a1
	bra.s	.dir
.nh	tst.w	a1_jump
	beq.s	.nj
	lea	elf_jump1_r,a1
	bra.s	.dir
.nj	move.w	a1_anim,d0
	lsr.w	#3,d0
	and.w	#3,d0
	tst.w	a1_anim
	bne.s	.walk
	moveq	#-1,d0
.walk	add.w	d0,d0
	add.w	d0,d0
	lea	elf_walkframes,a0
	tst.w	a1_carry
	bmi.s	.f
	lea	elf_carryframes,a0
.f	move.l	4(a0,d0.w),a1
.dir	tst.w	a1_dir
	bpl.s	.x
	; the _l picture follows the _r one
	move.w	(a1),d0
	lsl.w	#3,d0
	addq.w	#2,d0
	add.w	d0,a1
.x	movem.l	(sp)+,d0-d1/a0
	rts

	section	act1data,data
belt_x:		dc.w	40,104,168
part_bobs:	dc.l	part_block,part_wheel,part_stick,part_paint_red,part_paint_blue
		dc.l	part_paint_yellow,part_spring,part_gear,part_buttons,part_coal
toy_bobs:	dc.l	toy_teddy,toy_train,toy_doll,toy_robot,toy_ball,toy_sleigh
elf_walkframes:	dc.l	elf_stand_r,elf_walk1_r,elf_walk2_r,elf_walk3_r,elf_walk2_r
elf_carryframes:dc.l	elf_carry_r,elf_carry1_r,elf_carry_r,elf_carry2_r,elf_carry_r
glow_tab:	dc.w	$f92,$fa3,$fb4,$fc5,$fd6,$fc5,$fb4,$fa3
a1_lightidx:	dc.w	7,9,12
; snow piles: x0, x1, line the snow sits on, direction (window sill, window bar, workbench)
a1_sills:	dc.w	209,258,82,-1,  209,258,51,-1,  226,317,149,1,  -1
a1t_wood	dc.b	"WOOD",0
a1t_paint	dc.b	"PAINT",0
a1t_parts	dc.b	"PARTS",0
a1t_bench	dc.b	"BENCH",0
a1t_ready	dc.b	"ACT 1 - LEVEL "
a1t_readyn	dc.b	"1  GET READY!",0
a1t_timeup	dc.b	"TIME UP!",0
a1t_clear	dc.b	"LEVEL CLEAR! TIME BONUS!",0
a1t_broken	dc.b	"OH NO! BELT "
a1t_brokenn	dc.b	"1 IS BROKEN! HIT IT!",0
a1t_fixed	dc.b	"FIXED! GOOD JOB!",0
a1t_done	dc.b	" DONE! +100",0
a1t_ordok	dc.b	"ORDER COMPLETE! NEXT ORDER!",0
a1t_wrong	dc.b	"WRONG PART!",0
a1t_oops	dc.b	"OOPS! NOT THAT ONE - LOOK AT THE BENCH",0
hint_texts:	dc.l	ht_grab,ht_bring,ht_throw,ht_fix
ht_grab		dc.b	"GRAB THE ",0," FROM THE ",0," BELT",0
ht_bring	dc.b	"PUT THE ",0," ON THE BENCH (FIRE)",0,0
ht_throw	dc.b	"NOT NEEDED! FIRE = THROW IT AWAY",0
ht_fix		dc.b	"BROKEN BELT! STAND UNDER IT, HIT FIRE",0
belt_names	dc.b	"WOOD",0,"PAINT",0,"PARTS",0
a1t_q		dc.b	"?",0
a1t_ok		dc.b	"+",0
a1t_order	dc.b	"ORDER ",0
a1t_toys	dc.b	"   TOYS ",0
a1t_level	dc.b	"LEVEL 1-",0
a1t_time	dc.b	"    TIME ",0
a1t_dev		dc.b	"  DEV",0
a1t_nodev	dc.b	"     ",0
	even

	section	act1bss,bss
a1_level	ds.w	1
a1_speed	ds.w	1
a1_time		ds.w	1
a1_junk		ds.w	1
a1_hasbreak	ds.w	1
a1_order	ds.l	1
a1_ordnum	ds.w	1
a1_toyidx	ds.w	1
a1_total	ds.w	1
a1_made		ds.w	1
a1_target	ds.w	1
a1_slots	ds.b	4
a1_items	ds.w	3*A1_ITEMS*3
a1_elfx		ds.w	1
a1_dir		ds.w	1
a1_anim		ds.w	1
a1_carry	ds.w	1
a1_lastpart	ds.w	1
a1_jump		ds.w	1
a1_jumpy	ds.w	1
a1_tick		ds.w	1
a1_msgt		ds.w	1
a1_broken	ds.w	1
a1_breaktime	ds.w	1
a1_hits		ds.w	1
a1_hammer	ds.w	1
a1_popt		ds.w	1
a1_poptoy	ds.w	1
a1_frames	ds.w	1
a1_pile		ds.w	1
a1_piletime	ds.w	1
a1_lastmin	ds.w	1
a1_lasthint	ds.w	1
a1_spark	ds.w	4*3
msgbuf		ds.b	48
