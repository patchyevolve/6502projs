
;  S N A K E  for the 6502   
;  W A S D  steer (caps ok)   B  turbo on/off (orange corners)
;  any key  start
;  P = autopilot on/off (cyan corners at the top = on)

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
  jsr autopilot            ; <== hook 1 (autopilot module)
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
  jsr apPoll               ; <== hook 2 (autopilot module)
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


;  AUTOPILOT MODULE  (separate from the manual game code)

;  P  toggles autopilot (cyan pixels in the top corners = ON)
;  W A S D  while it drives -> you take over (autopilot off)
;  B  turbo still works.

;  How it works: the frame interior (30x30) is covered by one
;  Hamiltonian cycle, so following it can never trap the snake.
;  On top of that it takes SHORTCUTS across the cycle toward the
;  apple whenever that can't cut into its own tail.  It "steers"
;  by writing W/A/S/D into $FF - the manual code stays untouched
;  and simply reads those keys as if you had pressed them.
;  Hooks needed in the game (2 lines):
;    in loop:  jsr autopilot      (before jsr readKey)
;    in delay: jsr apPoll         (before jsr readKey)

define AP_ON    $30
define AP_REV   $31        ; 1 = ride the cycle backwards
define AP_PX    $32
define AP_PY    $33
define AP_CIL   $34        ; cycle index of a cell
define AP_CIH   $35
define AP_HIL   $36        ; cycle index of head
define AP_HIH   $37
define AP_DAL   $38        ; distance head->apple along cycle
define AP_DAH   $39
define AP_DTL   $3a        ; distance head->tail
define AP_DTH   $3b
define AP_DL    $3c        ; distance head->candidate
define AP_DH    $3d
define AP_BDL   $3e        ; best candidate so far
define AP_BDH   $3f
define AP_BKEY  $40
define AP_CKEY  $41
define AP_NLO   $42
define AP_NHI   $43
define AP_SL    $44
define AP_SH    $45
define AP_LX    $46
define AP_FKEY  $47

autopilot:                 ; hook 1: once per move, before readKey
  lda AP_ON
  beq apRet
  lda KEY
  beq apFresh
  jsr readKey              ; let a pending B / steering key through
apFresh:
  lda TI                   ; brand-new game? re-align + redraw lamp
  bne apRun
  lda HX
  cmp #2
  bne apRun
  jsr apOrient
  jsr apIndicator
apRun:
  lda HLO
  ldx HHI
  jsr apIdxPtr
  lda AP_CIL
  sta AP_HIL
  lda AP_CIH
  sta AP_HIH
  lda ALO
  ldx AHI
  jsr apDist
  lda AP_DL
  sta AP_DAL
  lda AP_DH
  sta AP_DAH
  ldy TI
  lda BLO,y
  ldx BHI,y
  jsr apDist
  lda AP_DL
  sta AP_DTL
  lda AP_DH
  sta AP_DTH
  lda #0
  sta AP_BDL
  sta AP_BDH
  sta AP_BKEY
  sta AP_FKEY
  ldx #3
apLoop:
  stx AP_LX
  lda apKeys,x
  sta AP_CKEY
  jsr apTry
  ldx AP_LX
  dex
  bpl apLoop
  lda AP_BKEY
  bne apGo
  lda AP_FKEY              ; no safe shortcut/cycle step: any free cell
  beq apRet
apGo:
  sta KEY
apRet:
  rts

apPoll:                    ; hook 2: runs while the game waits (cheap)
  lda KEY
  beq apPRet
  cmp #$50                 ; 'P'
  beq apTog
  cmp #$70                 ; 'p'
  beq apTog
  ldx AP_ON
  beq apPRet
  ora #$20                 ; W A S D (any case) = manual takeover
  cmp #$77
  beq apDisable
  cmp #$73
  beq apDisable
  cmp #$61
  beq apDisable
  cmp #$64
  beq apDisable
apPRet:
  rts
apTog:
  tya
  pha                      ; apOrient uses Y, the game's delay needs it
  lda #0
  sta KEY
  lda AP_ON
  eor #1
  sta AP_ON
  beq apOff
  jsr apOrient
apOff:
  jsr apIndicator
  pla
  tay
  rts
apDisable:
  lda #0
  sta AP_ON
  jmp apIndicator

; try the neighbour in direction AP_CKEY
apTry:
  lda HLO
  sta AP_NLO
  lda HHI
  sta AP_NHI
  lda AP_CKEY
  cmp #$77
  beq atUp
  cmp #$73
  beq atDn
  cmp #$61
  beq atLf
  inc AP_NLO
  bne atGo
  inc AP_NHI
  jmp atGo
atLf:
  lda AP_NLO
  bne at1
  dec AP_NHI
at1:
  dec AP_NLO
  jmp atGo
atUp:
  lda AP_NLO
  sec
  sbc #32
  sta AP_NLO
  bcs atGo
  dec AP_NHI
  jmp atGo
atDn:
  lda AP_NLO
  clc
  adc #32
  sta AP_NLO
  bcc atGo
  inc AP_NHI
atGo:
  ldy #0
  lda (AP_NLO),y
  cmp #FLOOR_A
  beq atFree
  cmp #FLOOR_B
  beq atFree
  cmp #C_APPLE
  beq atFree
  cmp #$0a
  beq atFree
  rts                      ; wall / body
atFree:
  lda AP_FKEY
  bne at2
  lda AP_CKEY
  sta AP_FKEY
at2:
  lda AP_NLO
  ldx AP_NHI
  jsr apDist
  lda AP_DL                ; next cell on the cycle: always fine
  cmp #1
  bne atShort
  lda AP_DH
  beq atAccept
atShort:
  lda AP_DAL               ; don't jump past the apple
  cmp AP_DL
  lda AP_DAH
  sbc AP_DH
  bcc atRej
  lda AP_DL                ; keep a gap to the tail
  clc
  adc GROW
  sta AP_SL
  lda AP_DH
  adc #0
  sta AP_SH
  lda AP_SL
  clc
  adc #6
  sta AP_SL
  bcc at3
  inc AP_SH
at3:
  lda AP_DTL
  cmp AP_SL
  lda AP_DTH
  sbc AP_SH
  bcc atRej
atAccept:
  lda AP_DL                ; keep the biggest safe skip
  cmp AP_BDL
  lda AP_DH
  sbc AP_BDH
  bcc atRej
  lda AP_DL
  sta AP_BDL
  lda AP_DH
  sta AP_BDH
  lda AP_CKEY
  sta AP_BKEY
atRej:
  rts

; pick orientation so the body lies BEHIND the head on the cycle
apOrient:
  lda #0
  sta AP_REV
  lda HLO
  ldx HHI
  jsr apIdxPtr
  lda AP_CIL
  sta AP_HIL
  lda AP_CIH
  sta AP_HIH
  ldy HX
  dey
  lda BLO,y                ; the "neck"
  ldx BHI,y
  jsr apDist
  lda AP_DL
  cmp #1
  bne aoDone
  lda AP_DH
  bne aoDone
  lda #1                   ; neck is AHEAD on the cycle -> go backwards
  sta AP_REV
aoDone:
  rts

; corner lamps: cyan = autopilot on
apIndicator:
  lda AP_ON
  beq aiOff
  lda #$03
  sta $0200
  sta $021f
  rts
aiOff:
  lda #$06
  sta $0200
  lda #$0e
  sta $021f
  rts

; A=lo X=hi (screen pointer) -> AP_DL/DH = (cycleIdx - headIdx) mod 900
apDist:
  jsr apIdxPtr
  sec
  lda AP_CIL
  sbc AP_HIL
  sta AP_DL
  lda AP_CIH
  sbc AP_HIH
  sta AP_DH
  bcs apdOk
  clc
  lda AP_DL
  adc #$84
  sta AP_DL
  lda AP_DH
  adc #$03
  sta AP_DH
apdOk:
  rts

; A=lo X=hi -> x,y -> cycle index in AP_CIL/CIH
apIdxPtr:
  sta AP_SL
  and #31
  sta AP_PX
  lda AP_SL
  lsr
  lsr
  lsr
  lsr
  lsr
  sta AP_SL
  txa
  sec
  sbc #2
  asl
  asl
  asl
  clc
  adc AP_SL
  sta AP_PY
  lda AP_PY
  cmp #1
  bne ci1
  lda AP_PX                ; top row:  idx = x-1
  sec
  sbc #1
  sta AP_CIL
  lda #0
  sta AP_CIH
  jmp ciRev
ci1:
  lda AP_PX
  cmp #1
  bne ci2
  lda #$85                 ; return lane: idx = 901-y
  sec
  sbc AP_PY
  sta AP_CIL
  lda #$03
  sbc #0
  sta AP_CIH
  jmp ciRev
ci2:
  ldx AP_PY
  lda rowLo,x              ; rows 2..30 snake left/right
  sta AP_CIL
  lda rowHi,x
  sta AP_CIH
  txa
  and #1
  bne ciOdd
  lda #30
  sec
  sbc AP_PX
  jmp ciAdd
ciOdd:
  lda AP_PX
  sec
  sbc #2
ciAdd:
  clc
  adc AP_CIL
  sta AP_CIL
  bcc ciRev
  inc AP_CIH
ciRev:
  lda AP_REV
  beq ciDone
  lda AP_CIL
  ora AP_CIH
  beq ciDone
  sec
  lda #$84
  sbc AP_CIL
  sta AP_CIL
  lda #$03
  sbc AP_CIH
  sta AP_CIH
ciDone:
  rts

apKeys:
  dcb $77,$73,$61,$64
rowLo:
  dcb $00,$00,$1e,$3b,$58,$75,$92,$af,$cc,$e9,$06,$23,$40,$5d,$7a,$97,$b4,$d1,$ee,$0b,$28,$45,$62,$7f,$9c,$b9,$d6,$f3,$10,$2d,$4a,$00
rowHi:
  dcb $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$01,$01,$01,$01,$01,$01,$01,$02,$02,$02,$02,$02,$02,$02,$02,$02,$03,$03,$03,$00
