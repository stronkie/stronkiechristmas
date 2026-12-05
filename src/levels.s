; ===========================================================================
;  SANTA STRONKIE - ELF RESCUE      LEVEL DATA  (edit freely, then rebuild)
;  Tunables like lives, timers and points are in src/config.i
; ===========================================================================

	section	levels,data

; ---------------------------------------------------------------------------
; ACT 1 - TOY WORKSHOP
; Parts (belt 1 = WOOD, belt 2 = PAINT, belt 3 = PARTS) and the toys.
; ---------------------------------------------------------------------------
P_BLOCK		equ	0
P_WHEEL		equ	1
P_STICK		equ	2
P_RED		equ	3
P_BLUE		equ	4
P_YELLOW	equ	5
P_SPRING	equ	6
P_GEAR		equ	7
P_BUTTONS	equ	8
P_COAL		equ	9		; junk part (from level 3)

T_TEDDY		equ	0
T_TRAIN		equ	1
T_DOLL		equ	2
T_ROBOT		equ	3
T_BALL		equ	4
T_SLEIGH	equ	5

; recipes: wood part, paint, part  (one line per toy, in toy order)
toy_recipes:
	dc.b	P_BLOCK,P_YELLOW,P_BUTTONS	; TEDDY
	dc.b	P_WHEEL,P_RED,P_GEAR		; TRAIN
	dc.b	P_STICK,P_BLUE,P_BUTTONS	; DOLL
	dc.b	P_BLOCK,P_BLUE,P_GEAR		; ROBOT
	dc.b	P_WHEEL,P_YELLOW,P_SPRING	; BALL
	dc.b	P_STICK,P_RED,P_SPRING		; SLEIGH
	even

; one entry per level:
;   dc.w belt speed (16 = 1 pixel per frame), timer in seconds (0 = none),
;        junk chance (0..100 %), broken machine (0/1)
;   dc.b the orders: toys of one order, -1 ends the order, -2 ends the level
act1_levels:
	dc.l	a1_l1,a1_l2,a1_l3,a1_l4,a1_l5

a1_l1:	dc.w	16,0,0,0			; 3 toys, 1 order, slow belts
	dc.b	T_TEDDY,T_TEDDY,T_TRAIN,-1
	dc.b	-2
	even
a1_l2:	dc.w	18,0,0,0			; 5 toys, 2 orders
	dc.b	T_DOLL,T_DOLL,T_BALL,-1
	dc.b	T_TRAIN,T_TEDDY,-1
	dc.b	-2
	even
a1_l3:	dc.w	24,0,20,0			; 7 toys, faster belts + wrong parts
	dc.b	T_ROBOT,T_ROBOT,T_TEDDY,-1
	dc.b	T_TRAIN,T_TRAIN,T_BALL,T_BALL,-1
	dc.b	-2
	even
a1_l4:	dc.w	26,90,20,0			; 9 toys, 90 second timer
	dc.b	T_SLEIGH,T_SLEIGH,T_SLEIGH,-1
	dc.b	T_DOLL,T_DOLL,T_ROBOT,-1
	dc.b	T_TEDDY,T_TEDDY,T_BALL,-1
	dc.b	-2
	even
a1_l5:	dc.w	28,75,25,1			; 12 toys, 75 seconds + broken machine
	dc.b	T_TEDDY,T_TEDDY,T_TRAIN,T_TRAIN,-1
	dc.b	T_DOLL,T_DOLL,T_ROBOT,T_ROBOT,-1
	dc.b	T_BALL,T_BALL,T_SLEIGH,T_SLEIGH,-1
	dc.b	-2
	even

toy_names:
	dc.b	"TEDDY",0,"TRAIN",0,"DOLL",0,"ROBOT",0,"BALL",0,"SLEIGH",0
part_names:
	dc.b	"BLOCK",0,"WHEEL",0,"STICK",0,"RED PAINT",0,"BLUE PAINT",0,"YELLOW PAINT",0
	dc.b	"SPRING",0,"GEAR",0,"BUTTONS",0,"COAL",0
	even

; ---------------------------------------------------------------------------
; ACT 2 - NAUGHTY OR NICE
; One record per child:
;   dc.b answer (NICE/NAUGHTY), age
;   dc.b "NAME",0                       (max 16 letters)
;   dc.b "CLUE 1",0,"CLUE 2",0,"CLUE 3",0   (max 18 letters each)
;   dc.b "LETTER LINE 1",0,"LETTER LINE 2",0 (max 18 letters each)
;   dc.b "BOOK 1",0,"BOOK 2",0,"BOOK 3",0   (Big Book record, max 11 each)
; The rule in the Big Book: 2+ good deeds = NICE, 2+ bad deeds = NAUGHTY,
; otherwise the letter decides. A FORGED letter is always NAUGHTY.
; ---------------------------------------------------------------------------
NAUGHTY		equ	0
NICE		equ	1

act2_days:
	dc.l	day1_kids,day2_kids
day1_kids:
	dc.l	k01,k02,k03,k04,k05,k06,k07,k08,k09,k10
day2_kids:
	dc.l	k11,k12,k13,k14,k15,k16,k17,k18,k19,k20

k01:	dc.b	NICE,7,"TIMMY TINSEL",0
	dc.b	"SHARED HIS TOYS",0,"HELPED GRANDMA",0,"FED THE CAT",0
	dc.b	"A SLED PLEASE. OR",0,"TWO! LOVE, TIMMY",0
	dc.b	"ALWAYS",0,"KIND TO",0,"EVERYONE",0
	even
k02:	dc.b	NAUGHTY,9,"BERTHA BLITZ",0
	dc.b	"BROKE A WINDOW",0,"PULLED A CATS TAIL",0,"ATE HER VEGGIES",0
	dc.b	"A PONY. OR A ROBOT",0,"PONY. OR BOTH. NOW",0
	dc.b	"THREE",0,"WINDOWS",0,"THIS YEAR",0
	even
k03:	dc.b	NICE,6,"OSCAR OAK",0
	dc.b	"CLEANED HIS ROOM",0,"TOLD A FIB",0,"DID HIS HOMEWORK",0
	dc.b	"A TRAIN THAT GOES",0,"CHOO CHOO. THANKS",0
	dc.b	"ONE FIB,",0,"MOSTLY",0,"GOOD",0
	even
k04:	dc.b	NICE,8,"LILY LANTERN",0
	dc.b	"HID THE REMOTE",0,"SHARED COOKIES",0,"SINGS IN THE BATH",0
	dc.b	"I AM SORRY ABOUT",0,"THE REMOTE, SANTA",0
	dc.b	"MIXED.",0,"READ THE",0,"LETTER!",0
	even
k05:	dc.b	NAUGHTY,10,"MAX MITTENS",0
	dc.b	"SNOWBALLED TEACHER",0,"NEVER TOOK A BATH",0,"LIKES HOCKEY",0
	dc.b	"I WAS AN ANGEL",0,"ALL YEAR LONG!",0
	dc.b	"LETTER IS",0,"A BIG FAT",0,"FIB!",0
	even
k06:	dc.b	NAUGHTY,5,"ROSA RIBBON",0
	dc.b	"WATERED THE PLANTS",0,"PAINTED THE DOG",0,"LIKES PUZZLES",0
	dc.b	"GIMME A ROBOT OR",0,"I SCREAM ALL DAY!",0
	dc.b	"MIXED.",0,"READ THE",0,"LETTER!",0
	even
k07:	dc.b	NICE,7,"FINN FROST",0
	dc.b	"WALKED THE DOG",0,"MADE MUM A TEA",0,"BIT HIS SISTER",0
	dc.b	"A BALL FOR ME AND",0,"MY SISTER PLEASE",0
	dc.b	"SAID SORRY",0,"TO HIS",0,"SISTER",0
	even
k08:	dc.b	NAUGHTY,9,"GRETA GUMDROP",0
	dc.b	"CHEATED AT GAMES",0,"STOLE A COOKIE",0,"SAID THANK YOU",0
	dc.b	"DEAR SANTA I WANT",0,"EVERYTHING. GRETA",0
	dc.b	"CHEATS AT",0,"EVERY",0,"GAME",0
	even
k09:	dc.b	NICE,6,"PIM PEPPERMINT",0
	dc.b	"LOVES TRAINS",0,"HELPED A FRIEND",0,"LOST HIS MITTENS",0
	dc.b	"FOR MY SICK FRIEND",0,"A TEDDY PLEASE",0
	dc.b	"MIXED.",0,"READ THE",0,"LETTER!",0
	even
k10:	dc.b	NICE,8,"NOAH NUTMEG",0
	dc.b	"SHARED HIS LUNCH",0,"SHOVELED THE SNOW",0,"READ TO GRANDPA",0
	dc.b	"SANTA, I LEFT YOU",0,"3 COOKIES. NOAH",0
	dc.b	"A REAL",0,"LITTLE",0,"HELPER",0
	even
; --- day 2: trick cases (lies, forged letters, twins) ---
k11:	dc.b	NICE,7,"EMMA ELFIN",0
	dc.b	"HELPED HER DAD",0,"TORE A BOOK",0,"LIKES SNOW",0
	dc.b	"SORRY FOR THE BOOK",0,"I GLUED IT BACK!",0
	dc.b	"TWINS! EMMA",0,"AGE 7 AND",0,"EMMA AGE 9",0
	even
k12:	dc.b	NAUGHTY,9,"EMMA ELFIN",0
	dc.b	"TEASED HER TWIN",0,"CLEANED UP",0,"LIKES CAKE",0
	dc.b	"GIVE ME MY SISTERS",0,"PRESENTS TOO!",0
	dc.b	"TWINS! THE",0,"OLDER ONE",0,"TEASES",0
	even
k13:	dc.b	NAUGHTY,10,"KEVIN COCOA",0
	dc.b	"GOOD SCHOOL GRADES",0,"HELPED A NEIGHBOUR",0,"FED THE BIRDS",0
	dc.b	"KEVIN IS GREAT!",0,"SIGNED: HIS MOM",0
	dc.b	"FORGED!",0,"MOM DID",0,"NOT SIGN",0
	even
k14:	dc.b	NICE,6,"SOPHIE SPRINKLE",0
	dc.b	"BROKE A VASE",0,"TOLD THE TRUTH",0,"SAID SORRY",0
	dc.b	"A DOLL PLEASE AND",0,"A NEW VASE FOR MUM",0
	dc.b	"HONEST",0,"GIRL",0,"",0
	even
k15:	dc.b	NAUGHTY,8,"LEO LICORICE",0
	dc.b	"PUSHED IN LINE",0,"DREW ON THE WALLS",0,"MADE HIS BED",0
	dc.b	"A DRUM KIT, TWO",0,"TRUMPETS, NO SOCKS",0
	dc.b	"WALLS ARE",0,"STILL",0,"PURPLE",0
	even
k16:	dc.b	NAUGHTY,7,"MIA MARZIPAN",0
	dc.b	"SHARED CRAYONS",0,"HUGGED GRANDMA",0,"SNEEZED ON CAKE",0
	dc.b	"MIA WAS PERFECT.",0,"SIGNED: DAD",0
	dc.b	"FORGED!",0,"DAD WAS",0,"AWAY",0
	even
k17:	dc.b	NICE,9,"TOM TOFFEE",0
	dc.b	"BALL IN A WINDOW",0,"SAVED A KITTEN",0,"PLAYS THE DRUMS",0
	dc.b	"A NEW BALL PLEASE",0,"I WILL PLAY SAFE",0
	dc.b	"MIXED.",0,"READ THE",0,"LETTER!",0
	even
k18:	dc.b	NAUGHTY,5,"ZOE ZIMT",0
	dc.b	"BIT THE POSTMAN",0,"HID DADS KEYS",0,"SANG NICELY",0
	dc.b	"I LOVE YOU SANTA!",0,"XOXO ZOE",0
	dc.b	"CUTE, BUT",0,"THE RULE",0,"IS THE RULE",0
	even
k19:	dc.b	NICE,8,"BEN BISCUIT",0
	dc.b	"WASHED THE CAR",0,"SHARED HIS SLED",0,"FIBBED ONCE",0
	dc.b	"A ROBOT THAT DOES",0,"MY HOMEWORK. BEN",0
	dc.b	"GOOD BOY",0,"",0,"",0
	even
k20:	dc.b	NAUGHTY,10,"IDA ICICLE",0
	dc.b	"SNUCK OUT AT NIGHT",0,"ATE ALL THE CANDY",0,"LIED TO TEACHER",0
	dc.b	"I WAS SUPER GOOD",0,"ALL YEAR! IDA",0
	dc.b	"THAT IS",0,"NOT TRUE",0,"AT ALL",0
	even

; good (+) / bad (-) / neutral (0) of each clue, used only by the
; inspector's hint when you press UP twice. Same order as the records.
clue_kinds:
	dc.b	1,1,1,  -1,-1,1,  1,-1,1,  -1,1,0,  -1,-1,0
	dc.b	1,-1,0,  1,1,-1,  -1,-1,1,  0,1,-1,  1,1,1
	dc.b	1,-1,0,  -1,1,0,  1,1,1,  -1,1,1,  -1,-1,1
	dc.b	1,1,0,  -1,1,0,  -1,-1,1,  1,1,-1,  -1,-1,-1
	even

; ---------------------------------------------------------------------------
; ACT 3 - GIFT CHASE (the street scrolls from the top to the bottom)
; A street is a list of blocks (96 lines each), from the start upwards:
;   dc.b left, right, obstacle, obstacle column
;   left/right: H_A, H_B, H_C = houses (+GIFT = this house wants a present),
;               YARD1, YARD2 = garden with trees
;   obstacle: 0 = none, SNOWMAN, ICE (level 3 has them), column 7..12,
;             COOKIES (column 6 or 13: the pavement), NOSE (column 7..12)
;   -1 ends the street
; per street: dc.w presents Santa drops, houses that must get a present,
;             wind gusts (0/1)
; ---------------------------------------------------------------------------
H_A		equ	0
H_B		equ	1
H_C		equ	2
YARD1		equ	3
YARD2		equ	4
GIFT		equ	$80
SNOWMAN		equ	1
ICE		equ	2
COOKIES		equ	3		; milk and cookies (on the pavement: column 6 or 13)
NOSE		equ	4		; Rudolph's red nose (on the road)

act3_streets:
	dc.l	street1,street2,street3

street1:dc.w	15,8,0				; 10 gift houses, 15 presents, slow
	dc.b	YARD1,YARD2,0,0
	dc.b	H_A+GIFT,H_B,0,0
	dc.b	H_C,H_A+GIFT,COOKIES,6
	dc.b	YARD2,H_B+GIFT,0,0
	dc.b	H_B+GIFT,YARD1,0,0
	dc.b	H_A,H_C,NOSE,9
	dc.b	H_C+GIFT,H_A+GIFT,0,0
	dc.b	YARD1,H_B,0,0
	dc.b	H_B,H_C+GIFT,COOKIES,13
	dc.b	H_A+GIFT,YARD2,0,0
	dc.b	YARD2,H_A,COOKIES,6
	dc.b	H_C+GIFT,H_B+GIFT,0,0
	dc.b	YARD1,YARD2,0,0
	dc.b	-1
	even
street2:dc.w	20,12,1				; 15 gift houses, wind gusts
	dc.b	YARD1,YARD2,0,0
	dc.b	H_B+GIFT,H_A,0,0
	dc.b	H_A,H_C+GIFT,COOKIES,13
	dc.b	H_C+GIFT,H_B+GIFT,0,0
	dc.b	YARD2,H_A,0,0
	dc.b	H_A+GIFT,YARD1,0,0
	dc.b	H_B,H_C+GIFT,NOSE,8
	dc.b	H_C+GIFT,H_A+GIFT,0,0
	dc.b	YARD1,H_B,COOKIES,6
	dc.b	H_A+GIFT,H_C,0,0
	dc.b	H_B+GIFT,H_B+GIFT,0,0
	dc.b	H_C,YARD2,COOKIES,13
	dc.b	YARD1,H_A+GIFT,0,0
	dc.b	H_A+GIFT,H_C+GIFT,0,0
	dc.b	H_B,YARD1,0,0
	dc.b	YARD2,YARD1,0,0
	dc.b	-1
	even
street3:dc.w	26,16,1				; 20 gift houses, snowmen + ice
	dc.b	YARD1,YARD2,0,0
	dc.b	H_A+GIFT,H_B+GIFT,0,0
	dc.b	H_C,H_A,SNOWMAN,9
	dc.b	H_B+GIFT,H_C+GIFT,0,0
	dc.b	YARD2,H_A+GIFT,ICE,8
	dc.b	H_C+GIFT,YARD1,COOKIES,13
	dc.b	H_A,H_B+GIFT,SNOWMAN,11
	dc.b	H_B+GIFT,H_C,0,0
	dc.b	H_C+GIFT,H_A+GIFT,ICE,10
	dc.b	YARD1,H_B,0,0
	dc.b	H_A+GIFT,H_C+GIFT,SNOWMAN,8
	dc.b	H_B,YARD2,NOSE,10
	dc.b	H_C+GIFT,H_A,ICE,9
	dc.b	H_A+GIFT,H_B+GIFT,COOKIES,6
	dc.b	YARD2,H_C+GIFT,SNOWMAN,10
	dc.b	H_B+GIFT,H_A,COOKIES,13
	dc.b	H_C,H_B+GIFT,ICE,11
	dc.b	H_A+GIFT,YARD1,SNOWMAN,9
	dc.b	H_B+GIFT,H_C+GIFT,0,0
	dc.b	YARD1,YARD2,0,0
	dc.b	-1
	even

; ---------------------------------------------------------------------------
; PASSWORDS (5 letters) - the start of each part of the game
; stage numbers: see STAGE_ in main.s
; ---------------------------------------------------------------------------
passwords:
	dc.b	"HOLLY",STAGE_A1L2
	dc.b	"TOYSS",STAGE_A1L3
	dc.b	"BELLS",STAGE_A1L4
	dc.b	"TIMER",STAGE_A1L5
	dc.b	"LISTS",STAGE_A2
	dc.b	"STAMP",STAGE_A2D2
	dc.b	"SLEDS",STAGE_A3
	dc.b	"GUSTY",STAGE_A3L2
	dc.b	"FROST",STAGE_A3L3
	dc.b	0
	even
