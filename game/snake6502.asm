
;  S N A K E  for the 6502   
;
;  W A S D  steer (caps ok)   B  turbo on/off (orange corners)
;  any key  start

define NORMAL   $05
define TURBO    $02

; palette: 0 blk 2 red 5 green 6 blue 7 yellow 9 brown
;          a lt-red b dk-grey d lt-green e lt-blue
define FLOOR_A  $00        ; checkerboard floor
define FLOOR_B  $0b
define C_WALL   $06        ; frame alternates $06 / $0e
define C_BODY   $05
define C_BODY2  $0d        ; striped body
define C_HEAD   $07
define C_APPLE  $02        ; apple pulses $02 <-> $0a
define C_SCORE  $07
define C_TITLE  $07
define C_BLINK  $07
define C_LOSE   $0a
define C_WIN    $0d

define RND      $fe
define KEY      $ff

define HLO      $10
define HHI      $11
define DIR      $12
define HX       $13
define TI       $14
define GROW     $15
define ALO      $16
define AHI      $17
define TLO      $18
define THI      $19
define ATE      $1a
define SCORE    $1b
define COLOR    $1c
define SPD      $1d
define TMP      $1e
define LET      $20
define ROWN     $21
define BITS     $22
define BCOL     $23
define CNT      $24

define BLO      $1000      ; ring buffer of body positions
define BHI      $1100

start:
  ldx #$ff
  txs
  jsr clearScreen
  jsr titleScreen
  jsr clearScreen
  jsr drawBorder
  jsr initSnake
  jsr placeApple
loop:
  jsr readKey
  jsr step
  jsr delay
  jmp loop

; checkerboard floor.  colour depends on bit5 xor bit0 of lo byte
floorOf:                   ; A = lo byte  ->  A = floor colour
  sta TMP
  lsr
  lsr
  lsr
  lsr
  lsr
  eor TMP
  and #1
  beq fo1
  lda #FLOOR_B
  rts
fo1:
  lda #FLOOR_A
  rts

clearScreen:
  ldx #0
clr1:
  txa
  jsr floorOf
  sta $0200,x
  sta $0300,x
  sta $0400,x
  sta $0500,x
  inx
  bne clr1
  rts

titleScreen:
  jsr drawTitle
  jsr drawDeco
  lda #0
  sta KEY
  sta CNT
  lda #C_BLINK
  sta BCOL
tw1:
  lda KEY
  bne tw9
  inc CNT
  bne tw1
  lda BCOL                 ; blink the "press a key" bar
  eor #C_BLINK
  sta BCOL
  ldx #15
tw2:
  sta $0508,x
  dex
  bpl tw2
  jmp tw1
tw9:
  lda #0
  sta KEY
  rts

drawTitle:                 ; 5x5 pixel font, 5 letters
  lda #0
  sta LET
dt1:
  lda #0
  sta ROWN
dt2:
  lda LET
  asl
  asl
  clc
  adc LET
  adc ROWN
  tax
  lda font,x
  sta BITS
  lda LET
  asl
  clc
  adc LET
  asl                      ; LET*6
  sta TMP
  lda ROWN
  asl
  asl
  asl
  asl
  asl                      ; ROWN*32
  clc
  adc TMP
  clc
  adc #1
  tay
  ldx #5
dt3:
  asl BITS
  bcc dt4
  lda #C_TITLE
  sta $0300,y
dt4:
  iny
  dex
  bne dt3
  inc ROWN
  lda ROWN
  cmp #5
  bne dt2
  inc LET
  lda LET
  cmp #5
  bne dt1
  rts

drawDeco:                  ; little snake chasing an apple
  ldx #11
dd1:
  txa
  and #1
  beq dd2
  lda #C_BODY2
  jmp dd3
dd2:
  lda #C_BODY
dd3:
  sta $0406,x
  dex
  bpl dd1
  lda #C_HEAD
  sta $0412
  lda #C_APPLE
  sta $0417
  rts

drawBorder:
  ldx #0
db1:
  txa
  and #1
  asl
  asl
  asl
  eor #C_WALL              ; $06 / $0e stripes
  sta $0200,x
  sta $05e0,x
  inx
  cpx #32
  bne db1
  lda #$20
  sta TLO
  lda #$02
  sta THI
  ldx #30
db2:
  txa
  and #1
  asl
  asl
  asl
  eor #C_WALL
  ldy #0
  sta (TLO),y
  ldy #31
  sta (TLO),y
  lda TLO
  clc
  adc #32
  sta TLO
  bcc db3
  inc THI
db3:
  dex
  bne db2
  rts

initSnake:
  ldx #2
is1:
  lda initLo,x
  sta BLO,x
  lda #$04
  sta BHI,x
  dex
  bpl is1
  lda #0
  sta TI
  sta GROW
  sta SCORE
  lda #2
  sta HX
  lda #$10
  sta HLO
  lda #$04
  sta HHI
  lda #NORMAL
  sta SPD
  lda #$64
  sta DIR
  lda #C_BODY2
  sta $040e
  lda #C_BODY
  sta $040f
  lda #C_HEAD
  sta $0410
  rts

placeApple:
pa1:
  lda RND
  sta ALO
  lda RND
  and #3
  clc
  adc #2
  sta AHI
  ldy #0
  lda (ALO),y
  cmp #FLOOR_A
  beq pa2
  cmp #FLOOR_B
  bne pa1                  ; not empty floor -> roll again
pa2:
  lda #C_APPLE
  sta (ALO),y
  rts

plotScore:                 ; one yellow pixel per apple, in the frame
  lda SCORE
  cmp #31
  bcs ps2
  tax
  lda #C_SCORE
  sta $0200,x
  rts
ps2:
  cmp #61
  bcs ps3
  sec
  sbc #30
  tax
  lda #C_SCORE
  sta $05e0,x
ps3:
  rts

readKey:
  lda KEY
  beq rkX                  ; nothing pressed
  ora #$20                 ; accept CAPITALS too
  ldx DIR
  cmp #$62
  beq rkB
  cmp #$77
  beq rkW
  cmp #$73
  beq rkS
  cmp #$61
  beq rkA
  cmp #$64
  beq rkD
  rts                      ; not ours: leave it in $FF
rkB:                       ; B = turbo on/off (orange corners = on)
  ldx #0
  stx KEY
  lda SPD
  cmp #NORMAL
  beq rkFast
  lda #NORMAL
  sta SPD
  lda #$06
  sta $05e0
  lda #$0e
  sta $05ff
  rts
rkFast:
  lda #TURBO
  sta SPD
  lda #$08
  sta $05e0
  sta $05ff
  rts
rkW:
  cpx #$73                 ; no U-turns
  beq rkC
  sta DIR
  jmp rkC
rkS:
  cpx #$77
  beq rkC
  sta DIR
  jmp rkC
rkA:
  cpx #$64
  beq rkC
  sta DIR
  jmp rkC
rkD:
  cpx #$61
  beq rkC
  sta DIR
rkC:
  ldx #0
  stx KEY                  ; consume
rkX:
  rts

step:
  lda HLO
  sta TLO
  lda HHI
  sta THI
  lda DIR
  cmp #$77
  beq mvUp
  cmp #$73
  beq mvDown
  cmp #$61
  beq mvLeft
  inc TLO
  bne mvDone
  inc THI
  jmp mvDone
mvLeft:
  lda TLO
  bne ml1
  dec THI
ml1:
  dec TLO
  jmp mvDone
mvUp:
  lda TLO
  sec
  sbc #32
  sta TLO
  bcs mvDone
  dec THI
  jmp mvDone
mvDown:
  lda TLO
  clc
  adc #32
  sta TLO
  bcc mvDone
  inc THI
mvDone:
  ldy #0
  sty ATE
  lda (TLO),y
  cmp #FLOOR_A
  beq mvFree
  cmp #FLOOR_B
  beq mvFree
  cmp #C_APPLE
  beq mvEat
  cmp #$0a                 ; apple, other pulse phase
  bne mvDead
mvEat:
  inc ATE
  inc SCORE
  lda SCORE
  cmp #80
  beq mvWin
  lda GROW
  clc
  adc #3
  sta GROW
mvFree:
  lda HX                   ; striped body
  and #1
  beq mf1
  lda #C_BODY2
  jmp mf2
mf1:
  lda #C_BODY
mf2:
  sta (HLO),y
  lda TLO
  sta HLO
  lda THI
  sta HHI
  lda #C_HEAD
  sta (HLO),y
  inc HX
  ldx HX
  lda HLO
  sta BLO,x
  lda HHI
  sta BHI,x
  lda GROW
  beq mvTail
  dec GROW
  jmp mvAfter
mvTail:
  ldx TI
  lda BLO,x
  sta TLO
  lda BHI,x
  sta THI
  lda TLO
  jsr floorOf              ; restore the checkerboard
  sta (TLO),y
  inc TI
mvAfter:
  lda ATE
  beq mvPulse
  jsr plotScore
  jsr placeApple
  rts
mvPulse:
  lda (ALO),y
  eor #$08                 ; $02 <-> $0a
  sta (ALO),y
  rts
mvDead:
  lda #C_LOSE
  jmp sweep
mvWin:
  lda #C_WIN

sweep:                     ; wipe the screen with colour A, restart
  sta COLOR
  lda #0
  sta TLO
  lda #2
  sta THI
  ldy #0
sw1:
  lda COLOR
  sta (TLO),y
  ldx #$18
sw2:
  dex
  bne sw2
  inc TLO
  bne sw1
  inc THI
  lda THI
  cmp #6
  bne sw1
  jmp start

delay:
  ldy SPD
dl1:
  jsr readKey              ; keep listening while we wait
  ldx #0
dl2:
  dex
  bne dl2
  dey
  bne dl1
  rts

initLo:
  dcb $0e,$0f,$10
font:                      ; S N A K E, 5 rows each, bits 7..3
  dcb $78,$80,$70,$08,$f0
  dcb $88,$c8,$a8,$98,$88
  dcb $70,$88,$f8,$88,$88
  dcb $88,$90,$e0,$90,$88
  dcb $f8,$80,$f0,$80,$f8
