; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CP/M-5801 BDOS: the CP/M 2.2 BDOS translated to the LH5801.
;
; Translated routine by routine from the Digital Research source
; OS3BDOS.ASM ("Bdos Interface, Bdos, Version 2.2 Feb, 1980",
; Copyright (c) 1978, 1979, 1980 Digital Research), released for reuse
; by its rights holder in 2022. The labels and the comments of the
; original are kept, so that each routine can be compared with it.
;
; Register mapping: A = A, HL = X, DE = Y, BC = U
; (H = XH, L = XL, D = YH, E = YL, B = UH, C = UL).
;
; Translation rules:
; - After a subtraction or a comparison the LH5801 sets C when there is
;   NO borrow: an 8080 JC becomes BCR, JNC becomes BCS.
; - LDI and STA change no flag; LDA, POP A and 8-bit INC/DEC set Z.
;   16-bit INC/DEC and POP of a register change no flag.
; - ADI A,#i and SBI A,#i use the carry: REC/SEC before them.
; - The 16-bit words of the BDOS data (here and in the DPH/DPB/FCB) are
;   low byte first, as on the 8080. Code addresses (the function table,
;   the error vectors) are high byte first, as the CPU reads them.
;
; Calling convention (from a program): UL = function, Y = information
; address (8080 C and DE). Returns A = low byte of the result and
; X = the 16-bit result (8080 A/L and HL). Enter with SJP 0005H.

        .title  CP/M-5801 BDOS
        .include "cpm.inc"

;-------------------------------------------------------------------------
; 8080 idioms

        .macro  lhld    v               ; X = (v), changes A
        LDA     (v)
        STA     XL
        LDA     (v+1)
        STA     XH
        .endm

        .macro  shld    v               ; (v) = X, changes A
        LDA     XL
        STA     (v)
        LDA     XH
        STA     (v+1)
        .endm

        .macro  lded    v               ; Y = (v), changes A
        LDA     (v)
        STA     YL
        LDA     (v+1)
        STA     YH
        .endm

        .macro  lxih    n               ; X = n
        LDI     XH,#>(n)
        LDI     XL,#<(n)
        .endm

        .macro  xchg                    ; swap X and Y
        PSH     X
        LDX     Y
        POP     Y
        .endm

;-------------------------------------------------------------------------

ssize   =       24              ; 24 level stack

; low memory locations
reboot  =       0x0000          ; reboot system
ioloc   =       0x0003          ; i/o byte location

; bios access constants
bootf   =       BIOS+3*0        ; cold boot function
wbootf  =       BIOS+3*1        ; warm boot function
constf  =       BIOS+3*2        ; console status function
coninf  =       BIOS+3*3        ; console input function
conoutf =       BIOS+3*4        ; console output function
listf   =       BIOS+3*5        ; list output function
punchf  =       BIOS+3*6        ; punch output function
readerf =       BIOS+3*7        ; reader input function
homef   =       BIOS+3*8        ; disk home function
seldskf =       BIOS+3*9        ; select disk function
settrkf =       BIOS+3*10       ; set track function
setsecf =       BIOS+3*11       ; set sector function
setdmaf =       BIOS+3*12       ; set dma function
readf   =       BIOS+3*13       ; read disk function
writef  =       BIOS+3*14       ; write disk function
liststf =       BIOS+3*15       ; list status function
sectran =       BIOS+3*16       ; sector translate

; equates for non graphic characters
ctlc    =       0x03            ; control c
ctle    =       0x05            ; physical eol
ctlh    =       0x08            ; backspace
ctlp    =       0x10            ; prnt toggle
ctlr    =       0x12            ; repeat line
ctls    =       0x13            ; stop/start screen
ctlu    =       0x15            ; line delete
ctlx    =       0x18            ; =ctl-u
ctlz    =       0x1A            ; end of file
rubout  =       0x7F            ; char delete
tab     =       0x09            ; tab char
cr      =       0x0D            ; carriage return
lf      =       0x0A            ; line feed
ctl     =       0x5E            ; up arrow

        .area   BDOS (ABS)
        .org    BDOS

        .db     0,0,0,0,0,0     ; serial number

; enter here from the user's program with function number in UL,
; and information address in Y
        JMP     bdose           ; past parameter block

; error vectors (relative locations 0009 - 0010), high byte first
pererr: .dw     persub          ; permanent error subroutine
selerr: .dw     selsub          ; select error subroutine
roderr: .dw     rodsub          ; ro disk error subroutine
roferr: .dw     rofsub          ; ro file error subroutine

bdose:  ; arrive here from user programs
        LDA     YL              ; info = Y
        STA     (info)
        STA     (linfo)         ; linfo = low(info)
        LDA     YH
        STA     (info+1)
        LDI     A,#0            ; return value defaults to 0000
        STA     (aret)
        STA     (aret+1)
        LDX     S               ; save user's stack pointer
        shld    entsp
        LDI     S,#lstack-1     ; local stack setup
        LDI     A,#0
        STA     (fcbdsk)        ; fcbdsk,resel=false
        STA     (resel)
        lxih    goback          ; return here after all functions
        PSH     X               ; RTN goes to goback
        LDA     UL
        CPI     A,#nfuncs
        BCS     bdret           ; skip if invalid #
        SHL                     ; X = .functab(func)
        lxih    functab
        ADR     X
        LDA     (X)             ; X = functab(func)
        PSH     A
        INC     X
        LDA     (X)
        STA     XL
        POP     A
        STA     XH
        LDA     YL              ; possible output character to UL
        STA     UL
        STX     P               ; dispatched, info in Y
bdret:  RTN

; dispatch table for functions, high byte first
functab:
        .dw     wbootf, func1, func2, func3
        .dw     punchf, listf, func6, func7
        .dw     func8, func9, func10,func11
        .dw     func12,func13,func14,func15
        .dw     func16,func17,func18,func19
        .dw     func20,func21,func22,func23
        .dw     func24,func25,func26,func27
        .dw     func28,func29,func30,func31
        .dw     func32,func33,func34,func35
        .dw     func36,func37,func38,func39
        .dw     func40
nfuncs  =       (.-functab)/2

; error subroutines
persub: ; report permanent error
        lxih    permsg
        SJP     errflg          ; to report the error
        CPI     A,#ctlc
        BZR     per1
        JMP     reboot          ; reboot if response is ctlc
per1:   RTN                     ; and ignore the error

selsub: ; report select error
        lxih    selmsg
        BCH     wait_err        ; wait console before boot

rodsub: ; report write to read/only disk
        lxih    rodmsg
        BCH     wait_err

rofsub: ; report read/only file
        lxih    rofmsg          ; drop through to wait for console

wait_err:
        ; wait for response before boot
        SJP     errflg
        JMP     reboot

; error messages
dskmsg: .ascii  "Bdos Err On "
dskerr: .ascii  " : $"          ; filled in by errflg
permsg: .ascii  "Bad Sector$"
selmsg: .ascii  "Select$"
rofmsg: .ascii  "File "
rodmsg: .ascii  "R/O$"

errflg:
        ; report error to console, message address in X
        PSH     X
        SJP     crlf            ; stack mssg address, new line
        LDA     (curdsk)        ; current disk name
        REC
        ADI     A,#'A
        STA     (dskerr)
        LDI     UH,#>dskmsg     ; the error message
        LDI     UL,#<dskmsg
        SJP     print
        POP     U               ; error message tail
        SJP     print
        ; (drop through to conin)

;-------------------------------------------------------------------------
; console handlers

conin:
        ; read console character to A
        LDA     (kbchar)
        BZS     conin1
        ANI     (kbchar),#0     ; kbchar = 0, A kept
        RTN
conin1: JMP     coninf          ; get character externally

conech:
        ; read character with echo
        SJP     conin
        SJP     echoc
        BCR     conec1          ; not graphic: no echo
        PSH     A               ; character must be echoed before return
        STA     UL
        SJP     tabout
        POP     A
conec1: RTN                     ; with character in A

echoc:
        ; C set if the character is graphic, or cr, lf, tab or
        ; backspace (8080: carry set if not graphic)
        CPI     A,#cr
        BZS     echoc1
        CPI     A,#lf
        BZS     echoc1
        CPI     A,#tab
        BZS     echoc1
        CPI     A,#ctlh
        BZS     echoc1
        CPI     A,#0x20
echoc1: RTN

conbrk: ; check for character ready
        LDA     (kbchar)
        BZR     conb1           ; skip if active kbchar
        ; no active kbchar, check external break
        SJP     constf
        ANI     A,#1
        BZS     conb2           ; return if no char ready
        ; character ready, read it
        SJP     coninf          ; to A
        CPI     A,#ctls
        BZR     conb0           ; check stop screen function
        ; found ctls, read next character
        SJP     coninf          ; to A
        CPI     A,#ctlc
        BZR     conb3
        JMP     reboot          ; ctlc implies re-boot
conb3:  ; not a reboot, act as if nothing has happened
        LDI     A,#0
        CPI     A,#0            ; with zero in accumulator
conb2:  RTN
conb0:  ; character in accum, save it
        STA     (kbchar)
conb1:  ; return with true set in accumulator
        LDI     A,#1
        RTN

conout:
        ; compute character position/write console char from UL
        ; compcol = true if computing column position
        LDA     (compcol)
        BZR     compout
        ; write the character, then compute the column
        PSH     U
        SJP     conbrk          ; check for screen stop function
        POP     U               ; recall/save character
        PSH     U
        SJP     conoutf         ; externally, to console
        POP     U
        PSH     U
        ; may be copying to the list device
        LDA     (listcp)
        BZS     conou1
        SJP     listf           ; to printer, if so
conou1: POP     U               ; recall the character
compout:
        LDA     UL              ; recall the character
        lxih    column          ; A = char, X = .column
        CPI     A,#rubout
        BZS     conou2          ; no column change if nulls
        ADI     (X),#1          ; column = column + 1
        CPI     A,#0x20
        BCS     conou2          ; return if graphic
        ; not graphic, reset column position
        LDA     (X)             ; column = column - 1
        DEC     A
        STA     (X)
        BZS     conou2          ; return if at zero
        ; not at zero, may be backspace or end line
        LDA     UL              ; character back to A
        CPI     A,#ctlh
        BZR     notbacksp
        ; backspace character
        LDA     (X)             ; column = column - 1
        DEC     A
        STA     (X)
        RTN
notbacksp:
        ; not a backspace character, eol?
        CPI     A,#lf
        BZR     conou2          ; return if not
        ANI     (X),#0          ; end of line, column = 0
conou2: RTN

ctlout:
        ; send UL character with possible preceding up-arrow
        LDA     UL
        SJP     echoc
        BCS     tabout          ; skip if graphic, tab, cr, lf, or ctlh
        ; send preceding up arrow
        PSH     A
        LDI     UL,#ctl
        SJP     conout          ; up arrow
        POP     A
        ORI     A,#0x40         ; becomes graphic letter
        STA     UL              ; ready to print
        ; (drop through to tabout)

tabout:
        ; expand tabs to console
        LDA     UL
        CPI     A,#tab
        BZS     tab0
        JMP     conout          ; direct to conout if not
        ; tab encountered, move to next tab position
tab0:   LDI     UL,#0x20
        SJP     conout          ; another blank
        LDA     (column)
        ANI     A,#7            ; column mod 8 = 0 ?
        BZR     tab0            ; back for another if not
        RTN

backup:
        ; back-up one screen position
        SJP     pctlh
        LDI     UL,#0x20
        SJP     conoutf
        ; (drop through to pctlh)
pctlh:
        ; send ctlh to console without affecting column count
        LDI     UL,#ctlh
        JMP     conoutf

crlfp:
        ; print #, cr, lf for ctlx, ctlu, ctlr functions
        ; then move to strtcol (starting column)
        LDI     UL,#'#
        SJP     conout
        SJP     crlf
        ; column = 0, move to position strtcol
crlfp0: LDA     (column)
        CPA     (strtcol)
        BCS     crlfp1          ; stop when column reaches strtcol
        LDI     UL,#0x20
        SJP     conout          ; print blank
        BCH     crlfp0
crlfp1: RTN

crlf:
        ; carriage return line feed sequence
        LDI     UL,#cr
        SJP     conout
        LDI     UL,#lf
        JMP     conout

print:
        ; print message until M(U) = '$'
        LDA     (U)
        CPI     A,#'$
        BZS     print1          ; stop on $
        ; more to print
        INC     U
        PSH     U
        STA     UL              ; char to UL
        SJP     tabout          ; another character printed
        POP     U
        BCH     print
print1: RTN

read:   ; read to info address (max length, current length, buffer)
        LDA     (column)        ; save start for ctl-x, ctl-h
        STA     (strtcol)
        lhld    info
        LDA     (X)
        STA     UL
        INC     X
        PSH     X
        LDI     UH,#0
        ; UH = current buffer length,
        ; UL = maximum buffer length,
        ; X  = next to fill - 1
readnx: ; read next character, U, X active
        PSH     U
        PSH     X               ; blen, cmax, X saved
readn0: SJP     conin           ; next char in A
        ANI     A,#0x7F         ; mask parity bit
        POP     X
        POP     U               ; reactivate counters
        CPI     A,#cr
        BZS     readen1         ; end of line?
        CPI     A,#lf
        BZS     readen1         ; also end of line
        CPI     A,#ctlh
        BZR     noth            ; backspace?
        ; do we have any characters to back over?
        LDA     UH
        BZS     readnx
        ; characters remain in buffer, backup one
        DEC     UH              ; remove one character
        LDA     (column)        ; col > 0
        STA     (compcol)
        ; compcol > 0 marks repeat as length compute
        JMP     linelen         ; uses same code as repeat
readen1:
        JMP     readen
noth:
        ; not a backspace
        CPI     A,#rubout
        BZR     notrub          ; rubout char?
        ; rubout encountered, rubout if possible
        LDA     UH
        BZS     readnx          ; skip if len=0
        ; buffer has characters, resend last char
        LDA     (X)             ; A = last char
        DEC     UH
        DEC     X
        ; blen=blen-1, next to fill - 1 decremented
        JMP     rdech1          ; act like this is an echo
notrub:
        ; not a rubout character, check end line
        CPI     A,#ctle
        BZR     note            ; physical end line?
        ; yes, save active counters and force eol
        PSH     U
        PSH     X
        SJP     crlf
        LDI     A,#0            ; start position = 00
        STA     (strtcol)
        BCH     readn0          ; for another character
note:
        ; not end of line, list toggle?
        CPI     A,#ctlp
        BZR     notp            ; skip if not ctlp
        ; list toggle - change parity
        LDA     (listcp)
        EAI     #1              ; listcp = not listcp
        STA     (listcp)
        JMP     readnx          ; for another char
notp:
        ; not a ctlp, line delete?
        CPI     A,#ctlx
        BZR     notx
        POP     X               ; discard start position
        ; loop while column > strtcol
backx:  LDA     (strtcol)
        CPA     (column)
        BCR     backx1
        JMP     read            ; start again
backx1: LDA     (column)        ; column = column - 1
        DEC     A
        STA     (column)
        SJP     backup          ; one position
        BCH     backx
notx:
        ; not control-X, control-U?
        CPI     A,#ctlu
        BZR     notu            ; skip if not
        ; delete line (ctlu)
        SJP     crlfp           ; physical eol
        POP     X               ; discard starting position
        JMP     read            ; to start all over
notu:
        ; not line delete, repeat line?
        CPI     A,#ctlr
        BZR     notr
linelen:
        ; repeat line, or compute line len (ctlh)
        ; if compcol > 0
        PSH     U
        SJP     crlfp           ; save line length
        POP     U
        POP     X
        PSH     X
        PSH     U
        ; bcur, cmax active, beginning buff at X
rep0:   LDA     UH
        BZS     rep1            ; count len to 00
        INC     X
        LDA     (X)             ; next to print
        STA     UL
        DEC     UH
        PSH     U
        PSH     X               ; count length down
        SJP     ctlout          ; character echoed
        POP     X
        POP     U               ; recall remaining count
        BCH     rep0            ; for the next character
rep1:
        ; end of repeat, recall lengths
        ; original U still remains pushed
        PSH     X               ; save next to fill
        LDA     (compcol)       ; >0 if computing length
        BZR     rep2
        JMP     readn0          ; for another char if so
rep2:   ; column position computed for ctlh
        SEC
        SBC     (column)        ; diff > 0
        STA     (compcol)       ; count down below
        ; move back compcol-column spaces
backsp: ; move back one more space
        SJP     backup          ; one space
        LDA     (compcol)
        DEC     A
        STA     (compcol)
        BZR     backsp
        JMP     readn0          ; for next character
notr:
        ; not a ctlr, place into buffer
rdecho: INC     X
        STA     (X)             ; character filled to mem
        INC     UH              ; blen = blen + 1
rdech1:
        ; look for a random control character
        PSH     U
        PSH     X               ; active values saved
        STA     UL              ; ready to print
        SJP     ctlout          ; may be up-arrow C
        POP     X
        POP     U
        LDA     (X)             ; recall char
        CPI     A,#ctlc         ; set flags for reboot test
        BZR     notc0           ; skip if not a control c
        LDA     UH
        CPI     A,#1            ; control C, must be length 1
        BZR     notc
        JMP     reboot          ; reboot if blen = 1
        ; length not one, so skip reboot
notc0:  LDA     UH              ; move length to A
notc:
        ; not reboot, are we at end of buffer?
        CPA     UL
        BCS     readen
        JMP     readnx          ; go for another if not
readen:
        ; end of read operation, store blen
        POP     X
        LDA     UH
        STA     (X)             ; M(current len) = UH
        LDI     UL,#cr
        JMP     conout          ; return carriage

func1:
        ; return console character with echo
        SJP     conech
        JMP     sta_ret

func2   =       tabout
        ; write console character with tab expansion

func3:
        ; return reader character
        SJP     readerf
        JMP     sta_ret

; func4: equated to punchf (write punch character)
; func5: equated to listf (write list character)

func6:
        ; direct console i/o - read if 0ffh
        LDA     UL
        INC     A
        BZS     dirinp          ; 0ffh => 00h, means input mode
        INC     A
        BZR     func6o
        SJP     constf          ; 0feH in UL for status
        JMP     sta_ret
func6o: JMP     conoutf         ; direct output function
dirinp: SJP     constf          ; status check
        CPI     A,#0
        BZR     func6i
        JMP     retmon          ; skip, return 00 if not ready
func6i: SJP     coninf          ; character is ready, get it
        JMP     sta_ret

func7:
        ; return io byte
        LDA     (ioloc)
        JMP     sta_ret

func8:
        ; set i/o byte
        LDA     UL
        STA     (ioloc)
        RTN                     ; jmp goback

func9:
        ; write line until $ encountered
        LDX     Y               ; U = string address
        STX     U
        JMP     print           ; out to console

func10  =       read
        ; read a buffered console line

func11:
        ; check console status
        SJP     conbrk
        ; (drop through to sta_ret)
sta_ret:
        ; store the A register to aret
        STA     (aret)
func_ret:
        RTN                     ; jmp goback (pop stack for non cp/m functions)

setlret1:
        ; set lret = 1
        LDI     A,#1
        BCH     sta_ret

;-------------------------------------------------------------------------
; data areas of the console part

compcol: .db    0               ; true if computing column position
strtcol: .db    0               ; starting column position after read
column: .db     0               ; column position
listcp: .db     0               ; listing toggle
kbchar: .db     0               ; initial key char = 00
entsp:  .ds     2               ; entry stack pointer
        .ds     ssize*2         ; stack size
lstack:

; common values shared between bdosi and bdos
usrcode: .db    0               ; current user number
curdsk: .db     0               ; current disk number
info:   .ds     2               ; information address
aret:   .ds     2               ; address value to return
lret    =       aret            ; low(aret)

;*************************************************************************
; B a s i c    D i s k   O p e r a t i n g   S y s t e m
;*************************************************************************

dvers   =       0x22            ; version 2.2

; literal constants
true    =       0xFF            ; constant true
false   =       0x00            ; constant false
enddir  =       0xFFFF          ; end of directory

; fixed addresses in low memory
tfcb    =       0x005C          ; default fcb location
tbuff   =       0x0080          ; default buffer location

sel_error:
        ; report select error
        lxih    selerr

goerr:
        ; X = .errorhandler, call subroutine
        LDA     (X)             ; address of routine (high byte first)
        STA     YH
        INC     X
        LDA     (X)
        STA     YL
        LDX     Y
        STX     P               ; to subroutine

;-------------------------------------------------------------------------
; 16-bit helpers. They keep A (and change Z).

dad_d:  ; X = X + Y
        PSH     A
        LDA     YL
        ADR     X
        REC
        LDA     XH
        ADC     YH
        STA     XH
        POP     A
        RTN

dad_b:  ; X = X + U
        PSH     A
        LDA     UL
        ADR     X
        REC
        LDA     XH
        ADC     UH
        STA     XH
        POP     A
        RTN

dad_h:  ; X = X + X
        PSH     A
        LDA     XL
        SHL
        STA     XL
        LDA     XH
        ROL
        STA     XH
        POP     A
        RTN

;-------------------------------------------------------------------------
; local subroutines for bios interface

move:
        ; move data length of length UL from source Y to
        ; destination given by X
        INC     UL              ; in case it is zero
move0:  DEC     UL
        BZS     move1           ; more to move
        LIN     Y               ; one byte moved
        SIN     X
        BCH     move0
move1:  RTN

selectdisk:
        ; select the disk drive given by curdsk, and fill
        ; the base addresses curtrka - alloca, then fill
        ; the values of the disk parameter block
        LDA     (curdsk)        ; current disk# to UL
        STA     UL
        SJP     seldskf         ; X filled by call
        ; X = 0000 if error, otherwise disk headers
        LDA     XH
        BZR     seld1
        LDA     XL
        BZR     seld1
        RTN                     ; return with 0000 in X and z flag
seld1:  ; disk header block address in X
        LDA     (X)             ; Y = .tran
        STA     YL
        INC     X
        LDA     (X)
        STA     YH
        INC     X
        shld    cdrmaxa         ; .cdrmax
        INC     X
        INC     X
        shld    curtrka         ; X = .currec
        INC     X
        INC     X
        shld    curreca         ; X = .buffa
        INC     X
        INC     X
        ; Y still contains .tran
        LDA     YL              ; .tran vector
        STA     (tranv)
        LDA     YH
        STA     (tranv+1)
        STX     Y               ; Y = source for move, X = dest
        lxih    buffa
        LDI     UL,#addlist
        SJP     move            ; addlist filled
        ; now fill the disk parameter block
        lded    dpbaddr         ; Y is source
        lxih    sectpt          ; X is destination
        LDI     UL,#dpblist
        SJP     move            ; data filled
        ; now set single/double map mode
        LDA     (maxall+1)      ; largest allocation number
        BZR     seld2           ; 00 indicates < 255
        LDI     A,#true
        STA     (single)
        BCH     retselect
seld2:  ; high order of maxall not zero, use double dm
        LDI     A,#false
        STA     (single)
retselect:
        LDI     A,#true         ; select disk function ok
        CPI     A,#0
        RTN

home:
        ; move to home position, then offset to start of dir
        SJP     homef           ; move to track 00, sector 00 reference
        lhld    curtrka         ; curtrk = 0000
        ANI     (X),#0
        INC     X
        ANI     (X),#0
        lhld    curreca         ; currec = 0000
        ANI     (X),#0
        INC     X
        ANI     (X),#0
        LDI     A,#0
        RTN

rdbuff:
        ; read buffer and check condition
        SJP     readf           ; current drive, track, sector, dma
        BCH     diocomp         ; check for i/o errors

wrbuff:
        ; write buffer and check condition
        ; write type (wrtype) is in register UL
        ; wrtype = 0 => normal write operation
        ; wrtype = 1 => directory write operation
        ; wrtype = 2 => start of new block
        SJP     writef          ; current drive, track, sector, dma
diocomp: ; check for disk errors
        CPI     A,#0
        BZS     dio1
        lxih    pererr
        JMP     goerr
dio1:   RTN

seekdir:
        ; seek the record containing the current dir entry
        lhld    dcnt            ; directory counter to X
        LDI     UL,#dskshf
        SJP     hlrotr          ; value to X
        shld    arecord         ; ready for seek
        shld    drec
        ; (drop through to seek)

seek:
        ; seek the track given by arecord (actual record)
        ; U = arecord, Y = currec, X = curtrk
        LDA     (arecord)
        STA     UL
        LDA     (arecord+1)
        STA     UH
        lhld    curreca
        LDA     (X)
        STA     YL
        INC     X
        LDA     (X)
        STA     YH
        lhld    curtrka
        LDA     (X)
        PSH     A
        INC     X
        LDA     (X)
        STA     XH
        POP     A
        STA     XL
        ; loop while arecord < currec
seek0:  SEC
        LDA     UL
        SBC     YL
        LDA     UH
        SBC     YH
        BCS     seek1           ; skip if arecord >= currec
        ; currec = currec - sectpt
        SEC
        LDA     YL
        SBC     (sectpt)
        STA     YL
        LDA     YH
        SBC     (sectpt+1)
        STA     YH
        DEC     X               ; curtrk = curtrk - 1
        BCH     seek0           ; for another try
seek1:  ; look while arecord >= (t:=currec + sectpt)
        PSH     X
        REC                     ; X = currec + sectpt
        LDA     (sectpt)
        ADC     YL
        STA     XL
        LDA     (sectpt+1)
        ADC     YH
        STA     XH
        BCS     seek2           ; can be > FFFFH
        SEC
        LDA     UL
        SBC     XL
        LDA     UH
        SBC     XH
        BCR     seek2           ; skip if t > arecord
        STX     Y               ; currec = t
        POP     X               ; curtrk = curtrk + 1
        INC     X
        BCH     seek1           ; for another try
seek2:  POP     X
        ; arrive here with updated values in each register
        PSH     U
        PSH     Y
        PSH     X               ; to stack for later
        ; stack contains (lowest) U=arecord, Y=currec, X=curtrk
        STX     Y
        lhld    offset
        SJP     dad_d           ; X = curtrk+offset
        STX     U
        SJP     settrkf         ; track set up
        POP     Y               ; recall curtrk
        lhld    curtrka         ; curtrk updated
        LDA     YL
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
        ; now compute sector as arecord-currec
        POP     Y               ; recall currec
        lhld    curreca
        LDA     YL
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
        POP     U               ; U=arecord, Y=currec
        SEC
        LDA     UL
        SBC     YL
        STA     UL
        LDA     UH
        SBC     YH
        STA     UH
        lded    tranv           ; U=sector#, Y=.tran
        SJP     sectran         ; X = tran(sector)
        STX     U               ; U = tran(sector)
        JMP     setsecf         ; sector selected

; file control block (fcb) constants
empty   =       0xE5            ; empty directory entry
lstrec  =       127             ; last record# in extent
recsiz  =       128             ; record size
fcblen  =       32              ; file control block size
dirrec  =       recsiz/fcblen   ; directory elts / record
dskshf  =       2               ; log2(dirrec)
dskmsk  =       dirrec-1
fcbshf  =       5               ; log2(fcblen)

extnum  =       12              ; extent number field
maxext  =       31              ; largest extent number
ubytes  =       13              ; unfilled bytes field
modnum  =       14              ; data module number
maxmod  =       15              ; largest module number
fwfmsk  =       0x80            ; file write flag is high order modnum
namlen  =       15              ; name length
reccnt  =       15              ; record count field
dskmap  =       16              ; disk map field
lstfcb  =       fcblen-1
nxtrec  =       fcblen
ranrec  =       nxtrec+1        ; random record field (2 bytes)

; reserved file indicators
rofile  =       9               ; high order of first type char
invis   =       10              ; invisible file in dir command

; utility functions for file access

dm_position:
        ; compute disk map position for vrecord to A
        LDA     (blkshf)        ; shift count to UL
        STA     UL
        LDA     (vrecord)       ; current virtual record to A
dmpos0: SHR
        DEC     UL
        BZR     dmpos0
        ; A = shr(vrecord,blkshf) = vrecord/2**(sect/block)
        STA     UH              ; save it for later addition
        LDI     A,#8            ; 8-blkshf to accumulator
        SEC
        SBC     (blkshf)
        STA     UL              ; extent shift count in register UL
        LDA     (extval)        ; extent value ani extmsk
dmpos1: ; blkshf = 3,4,5,6,7, UL=5,4,3,2,1
        ; shift is 4,3,2,1,0
        DEC     UL
        BZS     dmpos2
        SHL
        BCH     dmpos1
dmpos2: ; arrive here with A = shl(ext and extmsk,7-blkshf)
        REC                     ; add the previous shr(vrecord,blkshf)
        ADC     UH
        RTN                     ; with dm_position in A

getdm:
        ; return disk map value from position given by U
        lhld    info            ; base address of file control block
        LDI     A,#dskmap       ; X =.diskmap
        ADR     X
        SJP     dad_b           ; index by a single byte value
        LDA     (single)        ; single byte/map entry?
        BZS     getdmd          ; get disk map single byte
        LDA     (X)             ; with X=00bb
        STA     XL
        LDI     XH,#0
        RTN
getdmd: SJP     dad_b           ; X=.fcb(dm+i*2)
        ; double precision value returned
        LDA     (X)
        PSH     A
        INC     X
        LDA     (X)
        STA     XH
        POP     A
        STA     XL
        RTN

index:
        ; compute disk block number from current fcb
        SJP     dm_position     ; 0...15 in register A
        STA     UL
        LDI     UH,#0
        SJP     getdm           ; value to X
        shld    arecord
        RTN

allocated:
        ; called following index to see if block allocated
        ; (Z set if arecord = 0000)
        LDA     (arecord)
        BZR     alloc1
        LDA     (arecord+1)
alloc1: RTN

atran:
        ; compute actual record address, assuming index called
        LDA     (blkshf)        ; shift count to UL
        STA     UL
        lhld    arecord
atran0: SJP     dad_h           ; shl(arecord,blkshf)
        DEC     UL
        BZR     atran0
        shld    arecord1        ; save shifted block #
        LDA     (vrecord)       ; masked value in A
        AND     (blkmsk)
        STA     (tmp1)
        LDA     XL              ; to X
        ORA     (tmp1)
        STA     XL
        shld    arecord         ; arecord=X or (vrecord and blkmsk)
        RTN

getexta:
        ; get current extent field address to X
        lhld    info            ; X=.fcb(extnum)
        LDI     A,#extnum
        ADR     X
        RTN

getfcba:
        ; compute reccnt and nxtrec addresses for get/setfcb
        lhld    info            ; Y=.fcb(reccnt)
        LDI     A,#reccnt
        ADR     X
        STX     Y
        LDI     A,#nxtrec-reccnt
        ADR     X               ; X=.fcb(nxtrec)
        RTN

getfcb:
        ; set variables from currently addressed fcb
        SJP     getfcba         ; addresses in Y, X
        LDA     (X)             ; vrecord=fcb(nxtrec)
        STA     (vrecord)
        LDA     (Y)             ; rcount=fcb(reccnt)
        STA     (rcount)
        SJP     getexta         ; X=.fcb(extnum)
        LDA     (extmsk)        ; extent mask to a
        AND     (X)             ; fcb(extnum) and extmsk
        STA     (extval)
        RTN

setfcb:
        ; place values back into current fcb
        SJP     getfcba         ; addresses to Y, X
        LDA     (seqio)
        CPI     A,#2
        BZR     setfcb1
        LDI     A,#0            ; check ranfill
setfcb1:
        STA     UL              ; =1 if sequential i/o
        LDA     (vrecord)       ; fcb(nxtrec)=vrecord+seqio
        REC
        ADC     UL
        STA     (X)
        LDA     (rcount)        ; fcb(reccnt)=rcount
        STA     (Y)
        RTN

hlrotr:
        ; X rotate right by amount UL
        INC     UL              ; in case zero
hlrotr0:
        DEC     UL
        BZS     hlrotr1         ; return when zero
        LDA     XH              ; high byte
        SHR
        STA     XH
        LDA     XL              ; low byte
        ROR
        STA     XL
        BCH     hlrotr0
hlrotr1:
        RTN

compute_cs:
        ; compute checksum for current directory buffer
        LDI     UL,#recsiz      ; size of directory buffer
        lhld    buffa           ; current directory buffer
        LDI     A,#0            ; clear checksum value
computecs0:
        REC                     ; cs=cs+buff(recsiz-UL)
        ADC     (X)
        INC     X
        DEC     UL
        BZR     computecs0
        RTN                     ; with checksum in A

hlrotl:
        ; rotate the mask in X by amount in UL
        INC     UL              ; may be zero
hlrotl0:
        DEC     UL
        BZS     hlrotl1         ; return if zero
        SJP     dad_h
        BCH     hlrotl0
hlrotl1:
        RTN

set_cdisk:
        ; set a "1" value in curdsk position of U
        PSH     U               ; save input parameter
        LDA     (curdsk)        ; ready parameter for shift
        STA     UL
        lxih    1               ; number to shift
        SJP     hlrotl          ; X = mask to integrate
        POP     U               ; original mask
        LDA     UL              ; X = mask or rol(1,curdsk)
        STA     (tmp1)
        LDA     XL
        ORA     (tmp1)
        STA     XL
        LDA     UH
        STA     (tmp1)
        LDA     XH
        ORA     (tmp1)
        STA     XH
        RTN

nowrite:
        ; return true if dir checksum difference occurred
        lhld    rodsk
        LDA     (curdsk)
        STA     UL
        SJP     hlrotr
        LDA     XL
        ANI     A,#1            ; non zero if nowrite
        RTN

set_ro:
        ; set current disk to read only
        LDA     (rodsk)
        STA     UL
        LDA     (rodsk+1)
        STA     UH
        SJP     set_cdisk       ; sets bit to 1
        shld    rodsk
        ; high water mark in directory goes to max
        lhld    dirmax          ; Y = directory max
        INC     X
        STX     Y
        lhld    cdrmaxa         ; X = .cdrmax
        LDA     YL              ; cdrmax = dirmax
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
        RTN

check_rodir:
        ; check current directory element for read/only status
        SJP     getdptra        ; address of element

check_rofile:
        ; check current buff(dptr) or fcb(0) for r/o status
        LDI     A,#rofile       ; offset to ro bit
        ADR     X
        LDA     (X)
        SHL
        BCR     chkro1          ; return if not set
        lxih    roferr
        JMP     goerr
chkro1: RTN

check_write:
        ; check for write protected disk
        SJP     nowrite
        BZS     chkro1          ; ok to write if not rodsk
        lxih    roderr
        JMP     goerr

getdptra:
        ; compute the address of a directory element at
        ; positon dptr in the buffer
        lhld    buffa
        LDA     (dptr)
addh:   ; X = X + A
        ADR     X
        RTN

getmodnum:
        ; compute the address of the module number
        ; bring module number to accumulator
        ; (high order bit is fwf (file write flag)
        lhld    info            ; X=.fcb(modnum)
        LDI     A,#modnum
        ADR     X
        LDA     (X)             ; A=fcb(modnum)
        RTN

clrmodnum:
        ; clear the module number field for user open/make
        SJP     getmodnum
        ANI     (X),#0          ; fcb(modnum)=0
        RTN

setfwf:
        SJP     getmodnum       ; X=.fcb(modnum), A=fcb(modnum)
        ; set fwf (file write flag) to "1"
        ORI     A,#fwfmsk       ; fcb(modnum)=fcb(modnum) or 80h
        STA     (X)
        ; also returns non zero in accumulator
        RTN

compcdr:
        ; return C reset (borrow) if cdrmax > dcnt
        lded    dcnt            ; Y = directory counter
        lhld    cdrmaxa         ; X=.cdrmax
        SEC
        LDA     YL              ; low(dcnt) - low(cdrmax)
        SBC     (X)
        INC     X               ; X = .cdrmax+1
        LDA     YH              ; hig(dcnt) - hig(cdrmax)
        SBC     (X)
        ; dcnt - cdrmax borrows (C reset) if cdrmax>dcnt
        RTN

setcdr:
        ; if not (cdrmax > dcnt) then cdrmax = dcnt+1
        SJP     compcdr
        BCR     setcdr1         ; return if cdrmax > dcnt
        ; otherwise, X = .cdrmax+1, Y = dcnt
        INC     Y
        LDA     YH
        STA     (X)
        DEC     X
        LDA     YL
        STA     (X)
setcdr1:
        RTN

subdh:
        ; compute X = Y - X (C reset on borrow)
        SEC
        LDA     YL
        SBC     XL
        STA     XL
        LDA     YH
        SBC     XH
        STA     XH
        RTN

newchecksum:
        LDI     UL,#true        ; drop through to compute new checksum
checksum:
        ; compute current checksum record and update the
        ; directory element if UL=true, or check for = if not
        ; drec < chksiz?
        lded    drec
        lhld    chksiz
        SJP     subdh           ; Y-X
        BCS     cksum1          ; skip checksum if past checksum vector size
        ; drec < chksiz, so continue
        PSH     U               ; save init flag
        SJP     compute_cs      ; check sum value to A
        STA     (tmp1)
        lded    checka          ; address of check sum vector
        lhld    drec            ; value of drec
        SJP     dad_d           ; X = .check(drec)
        POP     U               ; recall true=0ffh or false=00 to UL
        LDA     UL
        CPI     A,#true
        BZS     initial_cs
        ; not initializing, compare
        LDA     (tmp1)
        CPA     (X)             ; compute_cs=check(drec)?
        BZS     cksum1          ; no message if ok
        ; checksum error, are we beyond
        ; the end of the disk?
        SJP     compcdr
        BCS     cksum1          ; no message if so
        SJP     set_ro          ; read/only disk set
cksum1: RTN
initial_cs:
        ; initializing the checksum
        LDA     (tmp1)
        STA     (X)
        RTN

wrdir:
        ; write the current directory entry, set checksum
        SJP     newchecksum     ; initialize entry
        SJP     setdir          ; directory dma
        LDI     UL,#1           ; indicates a write directory operation
        SJP     wrbuff          ; write the buffer
        BCH     setdata         ; to data dma address

rd_dir:
        ; read a directory entry into the directory buffer
        SJP     setdir          ; directory dma
        SJP     rdbuff          ; directory record loaded
        ; (drop through to setdata)

setdata:
        ; set data dma address
        lxih    dmaad
        BCH     setdma          ; to complete the call

setdir:
        ; set directory dma address
        lxih    buffa

setdma:
        ; X=.dma address to set (i.e., buffa or dmaad)
        LDA     (X)             ; parameter ready
        STA     UL
        INC     X
        LDA     (X)
        STA     UH
        JMP     setdmaf

dir_to_user:
        ; copy the directory entry to the user buffer
        ; after call to search or searchn by user code
        lded    buffa           ; source is directory buffer
        lhld    dmaad           ; destination is user dma address
        LDI     UL,#recsiz      ; copy entire record
        JMP     move

end_of_dir:
        ; return zero flag if at end of directory, non zero
        ; if not at end (end of dir if dcnt = 0ffffh)
        LDA     (dcnt)          ; may be 0ffh
        CPA     (dcnt+1)        ; low(dcnt) = high(dcnt)?
        BZR     eod1            ; non zero returned if different
        ; high and low the same, = 0ffh?
        INC     A               ; 0ffh becomes 00 if so
eod1:   RTN

set_end_dir:
        ; set dcnt to the end of the directory
        LDI     A,#0xFF
        STA     (dcnt)
        STA     (dcnt+1)
        RTN

read_dir:
        ; read next directory entry, with UL=true if initializing
        lded    dirmax          ; in preparation for subtract
        lhld    dcnt            ; dcnt=dcnt+1
        INC     X
        shld    dcnt
        ; continue while dirmax >= dcnt (dirmax-dcnt no borrow)
        SJP     subdh           ; Y-X
        BCS     read_dir0
        ; yes, set dcnt to end of directory
        JMP     set_end_dir
read_dir0:
        ; not at end of directory, seek next element
        ; initialization flag is in UL
        LDA     (dcnt)          ; low(dcnt) and dskmsk
        ANI     A,#dskmsk
        LDI     UH,#fcbshf      ; to multiply by fcb size
read_dir1:
        SHL
        DEC     UH
        BZR     read_dir1
        ; A = (low(dcnt) and dskmsk) shl fcbshf
        STA     (dptr)          ; ready for next dir operation
        CPI     A,#0
        BZR     read_dir2       ; return if not a new record
        PSH     U               ; save initialization flag UL
        SJP     seekdir         ; seek proper record
        SJP     rd_dir          ; read the directory record
        POP     U               ; recall initialization flag
        JMP     checksum        ; checksum the directory elt
read_dir2:
        RTN

getallocbit:
        ; given allocation vector position U, return with byte
        ; containing U shifted so that the least significant
        ; bit is in the low order accumulator position. X is
        ; the address of the byte for possible replacement in
        ; memory upon return, and YH contains the number of shifts
        ; required to place the returned value back into position
        LDA     UL
        ANI     A,#7
        INC     A
        STA     YL
        STA     YH
        ; YH and YL both contain the number of bit positions to shift
        LDA     UL              ; UL shr 3 to tmp1
        SHR
        SHR
        SHR
        STA     (tmp1)
        LDA     UH              ; UH shl 5
        SHL
        SHL
        SHL
        SHL
        SHL
        ORA     (tmp1)          ; bbbccccc to UL
        STA     UL
        LDA     UH              ; U shr 3 to U
        SHR
        SHR
        SHR
        STA     UH
        lhld    alloca          ; base address of allocation vector
        SJP     dad_b
        LDA     (X)             ; byte to A, X = .alloc(U shr 3)
        ; now move the bit to the low order position of A
rotl:   SHL                     ; rlc
        BCR     rotl1
        ORI     A,#1
rotl1:  DEC     YL
        BZR     rotl
        RTN

setallocbit:
        ; U is the bit position of ALLOC to set or reset. The
        ; value of the bit is in register YL.
        PSH     Y
        SJP     getallocbit     ; shifted val A, count in YH
        ANI     A,#0xFE         ; mask low bit to zero (may be set)
        POP     U               ; low bit of UL is masked into A
        PSH     A
        LDA     UL
        STA     (tmp1)
        POP     A
        ORA     (tmp1)
        ; (drop through to rotr)
rotr:
        ; byte value from ALLOC is in register A, with shift count
        ; in register YH (to place bit back into position), and
        ; target ALLOC position in X, rotate and replace
        SHR                     ; rrc
        BCR     rotr1
        ORI     A,#0x80
rotr1:  DEC     YH
        BZR     rotr            ; back into position
        STA     (X)             ; back to ALLOC
        RTN

scandm:
        ; scan the disk map addressed by dptr for non-zero
        ; entries, the allocation vector entry corresponding
        ; to a non-zero entry is set to the value of UL (0,1)
        SJP     getdptra        ; X = buffa + dptr
        ; X addresses the beginning of the directory entry
        LDI     A,#dskmap       ; X now addresses the disk map
        ADR     X
        PSH     U               ; save the 0/1 bit to set
        LDI     UL,#fcblen-dskmap+1 ; size of single byte disk map + 1
scandm0:
        ; loop once for each disk map entry
        POP     Y               ; recall bit parity
        DEC     UL
        BZS     scandm4         ; all done scanning?
        ; no, get next entry for scan
        PSH     Y               ; replace bit parity
        LDA     (single)
        BZS     scandm1
        ; single byte scan operation
        PSH     U               ; save counter
        PSH     X               ; save map address
        LDA     (X)             ; U=block#
        STA     UL
        LDI     UH,#0
        BCH     scandm2
scandm1:
        ; double byte scan operation
        DEC     UL              ; count for double byte
        PSH     U               ; save counter
        LDA     (X)             ; U=block#
        STA     UL
        INC     X
        LDA     (X)
        STA     UH
        PSH     X               ; save map address
scandm2:
        ; arrive here with U=block#, YL=0/1
        LDA     UL
        BZR     scandm5
        LDA     UH
        BZS     scanm3          ; skip if = 0000
scandm5:
        lhld    maxall          ; check invalid index
        SEC
        LDA     XL              ; maxall - block#
        SBC     UL
        LDA     XH
        SBC     UH
        BCR     scanm3
        SJP     setallocbit     ; bit set to 0/1
scanm3:
        POP     X               ; to next bit position
        INC     X
        POP     U               ; recall counter
        BCH     scandm0         ; for another item
scandm4:
        RTN

initialize:
        ; initialize the current disk
        ; lret = false ;set to true if $ file exists
        ; compute the length of the allocation vector - 2
        lhld    maxall          ; perform maxall/8
        LDI     UL,#3
        ; number of bytes in alloc vector is (maxall/8)+1
        SJP     hlrotr          ; X = maxall/8+1
        INC     X
        STX     U               ; count down U til zero
        lhld    alloca          ; base of allocation vector
        ; fill the allocation vector with zeros
initial0:
        ANI     (X),#0          ; alloc(i)=0
        INC     X
        DEC     U               ; count length down
        LDA     UH
        BZR     initial0
        LDA     UL
        BZR     initial0
        ; set the reserved space for the directory
        lded    dirblk
        lhld    alloca          ; X=.alloc()
        LDA     YL              ; sets reserved directory blks
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
        ; allocation vector initialized, home disk
        SJP     home
        ; cdrmax = 3 (scans at least one directory record)
        lhld    cdrmaxa
        LDI     A,#3
        STA     (X)
        INC     X
        LDI     A,#0
        STA     (X)
        SJP     set_end_dir     ; dcnt = enddir
        ; read directory entries and check for allocated storage
initial2:
        LDI     UL,#true
        SJP     read_dir
        SJP     end_of_dir
        BZS     initial3        ; return if end of directory
        ; not end of directory, valid entry?
        SJP     getdptra        ; X = buffa + dptr
        LDA     (X)
        CPI     A,#empty
        BZS     initial2        ; go get another item
        ; not empty, user code the same?
        LDA     (usrcode)
        CPA     (X)
        BZR     pdollar
        ; same user code, check for '$' submit
        INC     X               ; first character
        LDA     (X)
        CPI     A,#'$           ; dollar file?
        BZR     pdollar
        ; dollar file found, mark in lret
        LDI     A,#0xFF         ; lret = 255
        STA     (lret)
pdollar:
        ; now scan the disk map for allocated blocks
        LDI     UL,#1           ; set to allocated
        SJP     scandm
        SJP     setcdr          ; set cdrmax to dcnt
        BCH     initial2        ; for another entry
initial3:
        RTN

copy_dirloc:
        ; copy directory location to lret following
        ; delete, rename, ... ops
        LDA     (dirloc)
        JMP     sta_ret

compext:
        ; compare extent# in A with that in UL, return nonzero
        ; if they do not match
        PSH     U               ; save UL's original value
        PSH     A
        LDA     (extmsk)        ; tmp1 has negated form of extent mask
        EAI     #0xFF
        STA     (tmp1)
        LDA     UL              ; low bits removed from UL
        AND     (tmp1)
        STA     UL
        POP     A               ; low bits removed from A
        AND     (tmp1)
        SEC
        SBC     UL
        ANI     A,#maxext       ; set flags
        POP     U               ; restore original values
        RTN

search:
        ; search for directory element of length UL at info
        LDI     A,#0xFF         ; changed if actually found
        STA     (dirloc)
        LDA     UL              ; searchl = UL
        STA     (searchl)
        lhld    info            ; searcha = info
        shld    searcha
        SJP     set_end_dir     ; dcnt = enddir
        SJP     home            ; to start at the beginning
        ; (drop through to searchn)

searchn:
        ; search for the next directory element, assuming
        ; a previous call on search which sets searcha and
        ; searchl
        LDI     UL,#false
        SJP     read_dir        ; read next dir element
        SJP     end_of_dir
        BZR     searchn1
        JMP     search_fin      ; skip to end if so
searchn1:
        ; not end of directory, scan for match
        lded    searcha         ; Y=beginning of user fcb
        LDA     (Y)             ; first character
        CPI     A,#empty        ; keep scanning if empty
        BZS     searchnext
        ; not empty, may be end of logical directory
        PSH     Y               ; save search address
        SJP     compcdr         ; past logical end?
        POP     Y               ; recall address
        BCR     searchnext
        JMP     search_fin      ; artificial stop
searchnext:
        SJP     getdptra        ; X = buffa+dptr
        LDA     (searchl)       ; length of search to UL
        STA     UL
        LDI     UH,#0           ; UH counts up, UL counts down
searchloop:
        LDA     UL
        BZS     endsearch
        LDA     (Y)
        CPI     A,#'?
        BZS     searchok        ; ? matches all
        ; scan next character if not ubytes
        LDA     UH
        CPI     A,#ubytes
        BZS     searchok
        ; not the ubytes field, extent field?
        CPI     A,#extnum       ; may be extent field
        BZS     searchext       ; skip to search extent
        LDA     (Y)             ; fcb character
        SEC
        SBC     (X)
        ANI     A,#0x7F         ; mask-out flags/extent modulus
        BZS     searchok        ; matched character
        JMP     searchn         ; skip if not matched
searchext:
        ; attempt an extent # match
        PSH     U               ; save counters
        LDA     (X)             ; directory character to UL
        STA     UL
        LDA     (Y)             ; fcb character
        SJP     compext         ; compare user/dir char
        POP     U               ; recall counters
        BZS     searchok
        JMP     searchn         ; skip if no match
searchok:
        ; current character matches
        INC     Y
        INC     X
        INC     UH
        DEC     UL
        BCH     searchloop
endsearch:
        ; entire name matches, return dir position
        LDA     (dcnt)
        ANI     A,#dskmsk
        STA     (lret)          ; lret = low(dcnt) and 11b
        LDA     (dirloc)
        SHL
        BCR     endsea1         ; dirloc=0ffh?
        ; yes, change it to 0 to mark as found
        LDI     A,#0
        STA     (dirloc)
endsea1:
        RTN
search_fin:
        ; end of directory, or empty name
        SJP     set_end_dir     ; may be artifical end
        LDI     A,#255
        JMP     sta_ret

delete:
        ; delete the currently addressed file
        SJP     check_write     ; write protected?
        LDI     UL,#extnum
        SJP     search          ; search through file type
delete0:
        ; loop while directory matches
        SJP     end_of_dir
        BZS     delete1         ; stop if end
        ; set each non zero disk map entry to 0
        ; in the allocation vector
        ; may be r/o file
        SJP     check_rodir     ; ro disk error if found
        SJP     getdptra        ; X=.buff(dptr)
        LDI     A,#empty
        STA     (X)
        LDI     UL,#0
        SJP     scandm          ; alloc elts set to 0
        SJP     wrdir           ; write the directory
        SJP     searchn         ; to next element
        BCH     delete0         ; for another record
delete1:
        RTN

get_block:
        ; given allocation vector position U, find the zero bit
        ; closest to this position by searching left and right.
        ; if found, set the bit to one and return the bit position
        ; in X. if not found (i.e., we pass 0 on the left, or
        ; maxall on the right), return 0000 in X
        LDA     UH              ; copy of starting position to Y
        STA     YH
        LDA     UL
        STA     YL
lefttst:
        LDA     UL
        BZR     lefttst1
        LDA     UH
        BZS     righttst        ; skip if left=0000
lefttst1:
        ; left not at position zero, bit zero?
        DEC     U
        PSH     Y
        PSH     U               ; left,right pushed
        SJP     getallocbit
        ROR
        BCR     retblock        ; return block number if zero
        ; bit is one, so try the right
        POP     U
        POP     Y               ; left, right restored
righttst:
        lhld    maxall          ; value of maximum allocation#
        SEC
        LDA     YL              ; right=maxall?
        SBC     XL
        LDA     YH
        SBC     XH
        BCS     retblock0       ; return block 0000 if so
        INC     Y
        PSH     U
        PSH     Y               ; left, right pushed
        LDA     YH              ; ready right for call
        STA     UH
        LDA     YL
        STA     UL
        SJP     getallocbit
        ROR
        BCR     retblock        ; return block number if zero
        POP     Y
        POP     U               ; restore left and right pointers
        BCH     lefttst         ; for another attempt
retblock:
        ROL                     ; bit back into position and set to 1
        INC     A
        ; YH contains the number of shifts required to reposition
        SJP     rotr            ; move bit back to position and store
        POP     X               ; X returned value, Y discarded
        POP     Y
        RTN
retblock0:
        ; cannot find an available bit, return 0000
        LDA     UL
        BZR     lefttst
        LDA     UH
        BZR     lefttst         ; also at beginning
        lxih    0
        RTN

copy_fcb:
        ; copy the entire file control block
        LDI     UL,#0           ; start at 0, to fcblen-1
        LDI     YL,#fcblen
        ; (drop through to copy_dir)

copy_dir:
        ; copy fcb information starting at UL for YL bytes
        ; into the currently addressed directory entry
        PSH     Y               ; save length for later
        LDI     UH,#0           ; double index to U
        lhld    info            ; X = source for data
        SJP     dad_b
        STX     Y               ; Y=.fcb(UL), source for copy
        SJP     getdptra        ; X=.buff(dptr), destination
        POP     U               ; Y=source, X=dest, UL=length
        SJP     move            ; data moved
seek_copy:
        ; enter from close to seek and copy current element
        SJP     seekdir         ; to the directory element
        JMP     wrdir           ; write the directory element

rename:
        ; rename the file described by the first half of
        ; the currently addressed file control block. the
        ; new name is contained in the last half of the
        ; currently addressed file conrol block. the file
        ; name and type are changed, but the reel number
        ; is ignored. the user number is identical
        SJP     check_write     ; may be write protected
        ; search up to the extent field
        LDI     UL,#extnum
        SJP     search
        ; copy position 0
        lhld    info            ; X=.fcb(0), A=fcb(0)
        LDA     (X)
        PSH     A
        LDI     A,#dskmap       ; X=.fcb(dskmap)
        ADR     X
        POP     A
        STA     (X)             ; fcb(dskmap)=fcb(0)
        ; assume the same disk drive for new named file
rename0:
        SJP     end_of_dir
        BZS     rename1         ; stop at end of dir
        ; not end of directory, rename next element
        SJP     check_rodir     ; may be read-only file
        LDI     UL,#dskmap
        LDI     YL,#extnum
        SJP     copy_dir
        ; element renamed, move to next
        SJP     searchn
        BCH     rename0
rename1:
        RTN

indicators:
        ; set file indicators for current fcb
        LDI     UL,#extnum
        SJP     search          ; through file type
indic0:
        SJP     end_of_dir
        BZS     rename1         ; stop at end of dir
        ; not end of directory, continue to change
        LDI     UL,#0           ; copy name
        LDI     YL,#extnum
        SJP     copy_dir
        SJP     searchn
        BCH     indic0

open:
        ; search for the directory entry, copy to fcb
        LDI     UL,#namlen
        SJP     search
        SJP     end_of_dir
        BZS     rename1         ; return with lret=255 if end
        ; not end of directory, copy fcb information
open_copy:
        ; (referenced below to copy fcb info)
        SJP     getexta         ; save extent#
        LDA     (X)
        PSH     A
        PSH     X
        SJP     getdptra        ; Y = .buff(dptr)
        STX     Y
        lhld    info            ; X=.fcb(0)
        LDI     UL,#nxtrec      ; length of move operation
        PSH     Y               ; save .buff(dptr)
        SJP     move            ; from .buff(dptr) to .fcb(0)
        ; note that entire fcb is copied, including indicators
        SJP     setfwf          ; sets file write flag
        POP     Y
        LDX     Y               ; X=.buff(dptr+extnum)
        LDI     A,#extnum
        ADR     X
        LDA     (X)             ; UL = directory extent number
        STA     UL
        LDX     Y               ; X=.buff(dptr+reccnt)
        LDI     A,#reccnt
        ADR     X
        LDA     (X)             ; UH holds directory record count
        STA     UH
        POP     X
        POP     A               ; restore extent number
        STA     (X)
        ; X = .user extent#, UH = dir rec cnt, UL = dir extent#
        ; if user ext < dir ext then user := 128 records
        ; if user ext = dir ext then user := dir records
        ; if user ext > dir ext then user := 0 records
        LDA     UL
        CPA     (X)
        BZS     open_rcnt0      ; if same, user gets dir reccnt
        BCR     open_rcnt1      ; user is larger
        LDI     A,#128          ; directory is larger
        BCH     open_rcnt
open_rcnt0:
        LDA     UH              ; ready dir reccnt
        BCH     open_rcnt
open_rcnt1:
        LDI     A,#0
open_rcnt: ; A has record count to fill
        PSH     A
        lhld    info
        LDI     A,#reccnt
        ADR     X
        POP     A
        STA     (X)
        RTN

mergezero:
        ; X = .fcb1(i), Y = .fcb2(i),
        ; if fcb1(i) = 0 then fcb1(i) := fcb2(i)
        LDA     (X)
        INC     X
        ORA     (X)
        DEC     X
        BZR     mergez1         ; return if = 0000
        LDA     (Y)             ; low byte copied
        STA     (X)
        INC     Y
        INC     X
        LDA     (Y)             ; back to input form
        STA     (X)
        DEC     Y
        DEC     X
mergez1:
        RTN

close:
        ; locate the directory element and re-write it
        LDI     A,#0
        STA     (lret)
        STA     (dcnt)
        STA     (dcnt+1)
        SJP     nowrite
        BZR     close9          ; skip close if r/o disk
        ; check file write flag - 0 indicates written
        SJP     getmodnum       ; fcb(modnum) in A
        ANI     A,#fwfmsk
        BZR     close9          ; return if bit remains set
        LDI     UL,#namlen
        SJP     search          ; locate file
        SJP     end_of_dir
        BZS     close9          ; return if not found
        ; merge the disk map at info with that at buff(dptr)
        LDI     UH,#0
        LDI     UL,#dskmap
        SJP     getdptra
        SJP     dad_b
        STX     Y               ; Y is .buff(dptr+16)
        lhld    info
        SJP     dad_b           ; Y=.buff(dptr+16), X=.fcb(16)
        LDI     UL,#fcblen-dskmap ; length of single byte dm
merge0: LDA     (single)
        BZS     merged          ; skip to double
        ; this is a single byte map
        ; if fcb(i) = 0 then fcb(i) = buff(i)
        ; if buff(i) = 0 then buff(i) = fcb(i)
        ; if fcb(i) <> buff(i) then error
        LDA     (X)
        BZR     fcbnz0
        LDA     (Y)             ; fcb(i) = 0
        STA     (X)             ; fcb(i) = buff(i)
        BCH     fcbnzero
fcbnz0: LDA     (Y)
fcbnzero:
        CPI     A,#0
        BZR     buffnzero
        ; buff(i) = 0
        LDA     (X)             ; buff(i)=fcb(i)
        STA     (Y)
buffnzero:
        CPA     (X)
        BZR     mergerr0        ; fcb(i) = buff(i)?
        BCH     dmset           ; if merge ok
merged:
        ; this is a double byte merge operation
        SJP     mergezero       ; buff = fcb if buff 0000
        xchg
        SJP     mergezero       ; fcb = buff if fcb 0000
        xchg
        ; they should be identical at this point
        LDA     (Y)
        CPA     (X)
        BZR     mergerr0        ; low same?
        INC     Y               ; to high byte
        INC     X
        LDA     (Y)
        CPA     (X)
        BZR     mergerr0        ; high same?
        ; merge operation ok for this pair
        DEC     UL              ; extra count for double byte
dmset:  INC     Y               ; to next byte position
        INC     X
        DEC     UL
        BZR     merge0          ; for more
        ; end of disk map merge, check record count
        ; Y = .buff(dptr)+32, X = .fcb(32)
        SJP     sub20x          ; X = .fcb(extnum)
        xchg
        SJP     sub20x          ; Y = .fcb(extnum), X = .buff(dptr+extnum)
        LDA     (Y)             ; current user extent number
        ; if fcb(ext) >= buff(fcb) then
        ; buff(ext) := fcb(ext), buff(rec) := fcb(rec)
        CPA     (X)
        BCR     endmerge
        ; fcb extent number >= dir extent number
        STA     (X)             ; buff(ext) = fcb(ext)
        ; update directory record count field
        LDI     A,#reccnt-extnum
        ADR     X               ; X=.buff(reccnt)
        ADR     Y               ; Y=.fcb(reccnt)
        LDA     (Y)             ; buff(reccnt)=fcb(reccnt)
        STA     (X)
endmerge:
        LDI     A,#true         ; mark as copied
        STA     (fcb_copied)
        JMP     seek_copy       ; ok to "wrdir" here - 1.4 compat
mergerr0:
        JMP     mergerr
close9: RTN

sub20x: ; X = X - (fcblen-extnum)
        SEC
        LDA     XL
        SBI     A,#fcblen-extnum
        STA     XL
        LDA     XH
        SBI     A,#0
        STA     XH
        RTN

mergerr:
        ; elements did not merge correctly
        LDA     (lret)          ; =255 non zero flag set
        DEC     A
        STA     (lret)
        RTN

make:
        ; create a new file by creating a directory entry
        ; then opening the file
        SJP     check_write     ; may be write protected
        lhld    info            ; save fcb address, look for e5
        PSH     X
        lxih    efcb            ; info = .empty
        shld    info
        LDI     UL,#1
        SJP     search          ; length 1 match on empty entry
        SJP     end_of_dir      ; zero flag set if no space
        BZS     make9
        POP     X               ; recall info address
        shld    info
        STX     Y               ; Y = info address
        ; clear the remainder of the fcb
        LDI     A,#namlen       ; X=.fcb(namlen)
        ADR     X
        LDI     UL,#fcblen-namlen ; number of bytes to fill
        LDI     A,#0            ; clear accumulator to 00 for fill
make0:  STA     (X)
        INC     X
        DEC     UL
        BZR     make0
        LDX     Y               ; X = .fcb(ubytes)
        LDI     A,#ubytes
        ADR     X
        LDI     A,#0            ; fcb(ubytes) = 0
        STA     (X)
        SJP     setcdr          ; may have extended the directory
        ; now copy entry to the directory
        SJP     copy_fcb
        ; and set the file write flag to "1"
        JMP     setfwf
make9:  ; return with error condition 255 if not found
        POP     X
        shld    info            ; in case we return here
        LDI     A,#0
        CPI     A,#0            ; zero flag
        RTN

open_reel:
        ; close the current extent, and open the next one
        ; if possible. RMF is true if in read mode
        LDI     A,#0            ; set true if actually copied
        STA     (fcb_copied)
        SJP     close           ; close current extent
        ; lret remains at enddir if we cannot open the next ext
        SJP     end_of_dir
        BZS     close9          ; return if end
        ; increment extent number
        lhld    info            ; X=.fcb(extnum)
        LDI     A,#extnum
        ADR     X
        LDA     (X)             ; fcb(extnum)=++1
        INC     A
        ANI     A,#maxext
        STA     (X)
        BZS     open_mod        ; move to next module if zero
        ; may be in the same extent group
        AND     (extmsk)
        ; if result is zero, then not in the same group
        AND     (fcb_copied)    ; produces a 00 if not written
        BZS     open_reel0      ; go to next physical extent
        ; result is non zero, so we must be in same logical ext
        BCH     open_reel1      ; to copy fcb information
open_mod:
        ; extent number overflow, go to next module
        LDI     A,#modnum-extnum ; X=.fcb(modnum)
        ADR     X
        LDA     (X)             ; fcb(modnum)=++1
        INC     A
        STA     (X)
        ; module number incremented, check for overflow
        ANI     A,#maxmod       ; mask high order bits
        BZS     open_r_err      ; cannot overflow to zero
        ; otherwise, ok to continue with new module
open_reel0:
        LDI     UL,#namlen
        SJP     search          ; next extent found?
        SJP     end_of_dir
        BZR     open_reel1
        ; end of file encountered
        LDA     (rmf)           ; 0ffh becomes 00 if read
        INC     A
        BZS     open_r_err      ; sets lret = 1
        ; try to extend the current file
        SJP     make
        ; cannot be end of directory
        SJP     end_of_dir
        BZS     open_r_err      ; with lret = 1
        BCH     open_reel2
open_reel1:
        ; not end of file, open
        SJP     open_copy
open_reel2:
        SJP     getfcb          ; set parameters
        LDI     A,#0            ; lret = 0
        JMP     sta_ret
open_r_err:
        ; cannot move to next extent of this file
        SJP     setlret1        ; lret = 1
        JMP     setfwf          ; ensure that it will not be closed

seqdiskread:
        ; sequential disk read operation
        LDI     A,#1
        STA     (seqio)
        ; drop through to diskread

diskread: ; (may enter from seqdiskread)
        LDI     A,#true         ; read mode flag = true (open_reel)
        STA     (rmf)
        ; read the next record from the current fcb
        SJP     getfcb          ; sets parameters for the read
        LDA     (vrecord)       ; vrecord-rcount
        CPA     (rcount)
        ; skip if rcount > vrecord
        BCR     recordok
        ; not enough records in the extent
        ; record count must be 128 to continue
        CPI     A,#128          ; vrecord = 128?
        BZR     diskeof         ; skip if vrecord<>128
        SJP     open_reel       ; go to next extent if so
        LDI     A,#0            ; vrecord=00
        STA     (vrecord)
        ; now check for open ok
        LDA     (lret)
        BZR     diskeof         ; stop at eof
recordok:
        ; arrive with fcb addressing a record to read
        SJP     index
        ; error 2 if reading unwritten data
        ; (returns 1 to be compatible with 1.4)
        SJP     allocated       ; arecord=0000?
        BZS     diskeof
        ; record has been allocated, read it
        SJP     atran           ; arecord now a disk address
        SJP     seek            ; to proper track,sector
        SJP     rdbuff          ; to dma address
        JMP     setfcb          ; replace parameter
diskeof:
        JMP     setlret1        ; lret = 1

seqdiskwrite:
        ; sequential disk write
        LDI     A,#1
        STA     (seqio)
        ; drop through to diskwrite

diskwrite: ; (may enter here from seqdiskwrite above)
        LDI     A,#false        ; read mode flag
        STA     (rmf)
        ; write record to currently selected file
        SJP     check_write     ; in case write protected
        lhld    info            ; X = .fcb(0)
        SJP     check_rofile    ; may be a read-only file
        SJP     getfcb          ; to set local parameters
        LDA     (vrecord)       ; vrecord-128
        CPI     A,#lstrec+1
        BCR     diskwr0
        ; vrecord = 128, cannot open next extent
        JMP     setlret1        ; lret=1
diskwr0:
        ; can write the next record, so continue
        SJP     index
        SJP     allocated
        BZS     diskwr4
        LDI     UL,#0           ; marked as normal write operation for wrbuff
        JMP     diskwr1
diskwr4:
        ; not allocated
        ; the argument to getblock is the starting
        ; position for the disk search, and should be
        ; the last allocated block for this file, or
        ; the value 0 if no space has been allocated
        SJP     dm_position
        STA     (dminx)         ; save for later
        LDI     UH,#0           ; may use block zero
        LDI     UL,#0
        CPI     A,#0
        BZS     nopblock        ; skip if no previous block
        ; previous block exists at A
        STA     UL
        DEC     U               ; previous block # in U
        SJP     getdm           ; previous block # to X
        STX     U               ; U=prev block#
nopblock:
        ; U = 0000, or previous block #
        SJP     get_block       ; block # to X
        ; arrive here with block# or zero
        LDA     XL
        BZR     blockok
        LDA     XH
        BZR     blockok
        ; cannot find a block to allocate
        LDI     A,#2            ; lret=2
        JMP     sta_ret
blockok:
        ; allocated block number is in X
        shld    arecord
        STX     Y               ; block number to Y
        lhld    info            ; X=.fcb(dskmap)
        LDI     A,#dskmap
        ADR     X
        LDA     (single)        ; set flags for single byte dm
        BZS     allocwd         ; skip if allocating word
        ; allocating a byte value
        LDA     (dminx)         ; recall dm index
        ADR     X
        LDA     YL              ; single byte alloc
        STA     (X)
        BCH     diskwru         ; to continue
allocwd:
        ; allocate a word value
        LDA     (dminx)         ; double(dminx)
        STA     UL
        LDI     UH,#0
        SJP     dad_b
        SJP     dad_b           ; X=.fcb(dminx*2)
        LDA     YL              ; double wd
        STA     (X)
        INC     X
        LDA     YH
        STA     (X)
diskwru:
        ; disk write to previously unallocated block
        LDI     UL,#2           ; marked as unallocated write
diskwr1:
        ; continue the write operation of no allocation error
        ; UL = 0 if normal write, 2 if to prev unalloc block
        LDA     (lret)
        BZS     diskwr1a
        RTN                     ; stop if non zero returned value
diskwr1a:
        PSH     U               ; save write flag
        SJP     atran           ; arecord set
        LDA     (seqio)
        CPI     A,#2
        BZR     diskwr11
        POP     U
        PSH     U
        LDA     UL
        CPI     A,#2
        BZR     diskwr11        ; old allocation
        PSH     X               ; arecord in X ret from atran
        lhld    buffa           ; zero buffa & fill
        LDI     A,#0
        LDI     YH,#recsiz
fill0:  STA     (X)
        INC     X
        DEC     YH
        BZR     fill0
        SJP     setdir
        lhld    arecord1
        LDI     UL,#2
fill1:  shld    arecord
        PSH     U
        SJP     seek
        POP     U
        SJP     wrbuff          ; write fill record
        lhld    arecord         ; restore last record
        LDI     UL,#0           ; change allocate flag
        LDA     (blkmsk)
        STA     UH
        LDA     XL
        AND     (blkmsk)
        CPA     UH
        INC     X
        BZR     fill1           ; cont until cluster is zeroed
        POP     X
        shld    arecord
        SJP     setdata
diskwr11:
        SJP     seek            ; to proper file position
        POP     U               ; restore/save write flag (UL=2 if new block)
        PSH     U
        SJP     wrbuff          ; written to disk
        POP     U               ; UL = 2 if a new block was allocated, 0 if not
        ; increment record count if rcount<=vrecord
        LDA     (vrecord)       ; vrecord-rcount
        CPA     (rcount)
        BCR     diskwr2
        ; rcount <= vrecord
        INC     A               ; rcount = vrecord+1
        STA     (rcount)
        DEC     A
        LDI     UL,#2           ; mark as record count incremented
diskwr2:
        ; A has vrecord, UL=2 if new block or new record#
        STA     (tmp2)
        LDA     UL
        CPI     A,#2
        BZR     noupdate
        SJP     getmodnum       ; X=.fcb(modnum), A=fcb(modnum)
        ; reset the file write flag to mark as written fcb
        ANI     A,#~fwfmsk&0xFF ; bit reset
        STA     (X)             ; fcb(modnum) = fcb(modnum) and 7fh
noupdate:
        ; check for end of extent, if found attempt to open
        ; next extent in preparation for next write
        LDA     (tmp2)
        CPI     A,#lstrec       ; vrecord=lstrec?
        BZR     diskwr3         ; skip if not
        ; may be random access write, if so we are done
        LDA     (seqio)
        CPI     A,#1
        BZR     diskwr3         ; skip next extent open op
        ; update current fcb before going to next extent
        SJP     setfcb
        SJP     open_reel       ; rmf=false
        ; vrecord remains at lstrec causing eof if
        ; no more directory space is available
        LDA     (lret)
        BZR     nospace
        ; space available, set vrecord=255
        DEC     A               ; goes to 00 next time
        STA     (vrecord)
nospace:
        LDI     A,#0            ; lret = 00 for returned value
        STA     (lret)
diskwr3:
        JMP     setfcb          ; replace parameters

rseek:
        ; random access seek operation, UL=0ffh if read mode
        ; fcb is assumed to address an active file control block
        ; (modnum has been set to 1100$0000b if previous bad seek)
        LDI     A,#0            ; marked as random access operation
        STA     (seqio)
rseek1:
        PSH     U               ; save r/w flag
        lded    info            ; Y will hold base of fcb
        LDX     Y               ; X=.fcb(ranrec)
        LDI     A,#ranrec
        ADR     X
        LDA     (X)             ; record number
        ANI     A,#0x7F
        STA     (tmp2)
        LDA     (X)             ; C=lsb of extent#
        SHL
        INC     X               ; A=ext#
        LDA     (X)
        ROL
        ANI     A,#0x1F
        STA     UL              ; UL holds extent number, record saved
        LDA     (X)             ; mod#
        SHR
        SHR
        SHR
        SHR
        STA     UH              ; UH holds module#, UL holds ext#
        ; check to insure that high byte of ran rec = 00
        INC     X               ; high byte (must be 00)
        LDA     (X)
        LDI     XL,#6           ; produce error 6, seek past physical eod
        BZS     rseek2
        JMP     seekerr
rseek2: ; otherwise, high byte = 0, tmp2 = sought record
        LDX     Y               ; X = .fcb(nxtrec)
        LDI     A,#nxtrec
        ADR     X
        LDA     (tmp2)          ; sought rec# stored away
        STA     (X)
        ; arrive here with UH=mod#, UL=ext#, Y=.fcb, rec stored
        ; the r/w flag is still stacked. compare fcb values
        LDX     Y
        LDI     A,#extnum
        ADR     X
        LDA     UL              ; A=seek ext#
        CPA     (X)
        BZR     ranclose        ; tests for = extents
        ; extents match, check mod#
        LDX     Y
        LDI     A,#modnum
        ADR     X
        LDA     UH              ; A=seek mod#
        ; could be overflow at eof, producing module#
        ; of 90H or 10H, so compare all but fwf
        SEC
        SBC     (X)
        ANI     A,#0x7F
        BZS     seekok          ; same?
ranclose:
        PSH     U
        PSH     Y               ; save seek mod#,ext#, .fcb
        SJP     close           ; current extent closed
        POP     Y
        POP     U               ; recall parameters and fill
        LDI     XL,#3           ; cannot close error #3
        LDA     (lret)
        INC     A
        BZS     badseek
        LDX     Y               ; fcb(extnum)=ext#
        LDI     A,#extnum
        ADR     X
        LDA     UL
        STA     (X)
        LDX     Y               ; fcb(modnum)=mod#
        LDI     A,#modnum
        ADR     X
        LDA     UH
        STA     (X)
        SJP     open            ; is the file present?
        LDA     (lret)
        INC     A
        BZR     seekok          ; open successful?
        ; cannot open the file, read mode?
        POP     U               ; r/w flag to UL (=0ffh if read)
        PSH     U               ; everyone expects this item stacked
        LDI     XL,#4           ; seek to unwritten extent #4
        LDA     UL              ; becomes 00 if read operation
        INC     A
        BZS     badseek         ; skip to error if read operation
        ; write operation, make new extent
        SJP     make
        LDI     XL,#5           ; cannot create new extent #5
        LDA     (lret)
        INC     A
        BZS     badseek         ; no dir space
        ; file make operation successful
seekok:
        POP     U               ; discard r/w flag
        LDI     A,#0            ; with zero set
        STA     (aret)
        CPI     A,#0
        RTN
badseek:
        ; fcb no longer contains a valid fcb, mark
        ; with 1100$000b in modnum field so that it
        ; appears as overflow with file write flag set
        PSH     X               ; save error flag
        SJP     getmodnum       ; X = .modnum
        LDI     A,#0xC0
        STA     (X)
        POP     X               ; and drop through
seekerr:
        POP     U               ; discard r/w flag
        LDA     XL              ; lret=#, nonzero
        STA     (lret)
        ; setfwf returns non-zero accumulator for err
        JMP     setfwf          ; flag set, so subsequent close ok

randiskread:
        ; random disk read operation
        LDI     UL,#true        ; marked as read operation
        SJP     rseek
        BZR     randis1
        JMP     diskread        ; if seek successful
randis1:
        RTN

randiskwrite:
        ; random disk write operation
        LDI     UL,#false       ; marked as write operation
        SJP     rseek
        BZR     randis1
        JMP     diskwrite       ; if seek successful

compute_rr:
        ; compute random record position for getfilesize/setrandom
        ; X = .buf(dptr) or .fcb(0), Y = reccnt or nxtrec
        xchg
        SJP     dad_d
        ; Y=.buf(dptr) or .fcb(0), X = .f(nxtrec/reccnt)
        LDA     (X)             ; U = 0000 0000 ?rrr rrrr
        STA     UL
        LDI     UH,#0
        LDX     Y
        LDI     A,#extnum
        ADR     X
        LDA     (X)             ; A=e000 0000
        ANI     A,#1
        BZS     comprr1
        LDI     A,#0x80
comprr1:
        REC
        ADC     UL
        STA     UL
        LDI     A,#0
        ADC     UH
        STA     UH
        ; U = 0000 000? errrr rrrr
        LDA     (X)
        SHR
        ANI     A,#0x0F
        REC
        ADC     UH
        STA     UH
        ; U = 000? eeee errrr rrrr
        LDX     Y
        LDI     A,#modnum
        ADR     X
        LDA     (X)             ; A=XXX? mmmm
        SHL
        SHL
        SHL
        SHL                     ; C=? A=mmmm 0000
        STA     (tmp1)
        LDI     A,#0
        ROL
        STA     (tmp2)          ; first carry-out
        LDA     (tmp1)
        REC
        ADC     UH
        STA     UH
        ; C=?, U = mmmm eeee errr rrrr
        LDI     A,#0            ; possible second carry
        ROL
        ORA     (tmp2)
        ANI     A,#1            ; A = 0000 000? possible carry-out
        RTN

getfilesize:
        ; compute logical file size for current fcb
        LDI     UL,#extnum
        SJP     search
        ; zero the receiving ranrec field
        lhld    info
        LDI     A,#ranrec
        ADR     X
        PSH     X               ; save position
        LDI     A,#0            ; =00 00 00
        STA     (X)
        INC     X
        STA     (X)
        INC     X
        STA     (X)
getsize:
        SJP     end_of_dir
        BZS     setsize
        ; current fcb addressed by dptr
        SJP     getdptra        ; ready for compute size
        LDI     YH,#0
        LDI     YL,#reccnt
        SJP     compute_rr
        ; A=0000 000? U = mmmm eeee errr rrrr
        ; compare with memory, larger?
        POP     X               ; recall, replace .fcb(ranrec)
        PSH     X
        STA     YL              ; save cy
        SEC
        LDA     UL              ; ls byte
        SBC     (X)
        INC     X
        LDA     UH              ; middle byte
        SBC     (X)
        INC     X
        LDA     YL              ; borrow if .fcb(ranrec) > directory
        SBC     (X)
        BCR     getnextsize     ; for another try
        ; fcb is less or equal, fill from directory
        LDA     YL
        STA     (X)
        DEC     X
        LDA     UH
        STA     (X)
        DEC     X
        LDA     UL
        STA     (X)
getnextsize:
        SJP     searchn
        BCH     getsize
setsize:
        POP     X               ; discard .fcb(ranrec)
        RTN

setrandom:
        ; set random record from the current file control block
        lhld    info            ; ready params for computesize
        LDI     YH,#0
        LDI     YL,#nxtrec
        SJP     compute_rr      ; Y=info, A=cy, U=mmmm eeee errr rrrr
        STA     (tmp2)
        LDX     Y               ; X = .fcb(ranrec)
        LDI     A,#ranrec
        ADR     X
        LDA     UL              ; to ranrec
        STA     (X)
        INC     X
        LDA     UH
        STA     (X)
        INC     X
        LDA     (tmp2)
        STA     (X)
        RTN

select:
        ; select disk info for subsequent input or output ops
        lhld    dlog
        LDA     (curdsk)
        STA     UL
        SJP     hlrotr
        PSH     X               ; save it for test below, send to seldsk
        STX     Y
        SJP     selectdisk
        POP     X               ; recall dlog vector
        BZR     select1
        SJP     sel_error       ; returns true if select ok
select1:
        ; is the disk logged in?
        LDA     XL
        SHR
        BCS     select2         ; return if bit is set
        ; disk not logged in, set bit and initialize
        lhld    dlog            ; call ready
        STX     U
        SJP     set_cdisk       ; dlog=set_cdisk(dlog)
        shld    dlog
        JMP     initialize
select2:
        RTN

curselect:
        LDA     (linfo)
        CPA     (curdsk)
        BZS     select2         ; skip if linfo=curdsk
        STA     (curdsk)        ; curdsk=info
        JMP     select

reselect:
        ; check current fcb to see if reselection necessary
        LDI     A,#true         ; mark possible reselect
        STA     (resel)
        lhld    info            ; drive select code
        LDA     (X)
        ANI     A,#0x1F         ; non zero is auto drive select
        DEC     A               ; drive code normalized to 0..30, or 255
        STA     (linfo)         ; save drive code
        CPI     A,#30
        BCS     noselect
        ; auto select function, save curdsk
        LDA     (curdsk)        ; olddsk=curdsk
        STA     (olddsk)
        LDA     (X)             ; save drive code
        STA     (fcbdsk)
        ANI     A,#0xE0         ; preserve hi bits
        STA     (X)
        SJP     curselect
noselect:
        ; set user code
        lhld    info
        LDA     (usrcode)       ; 0...31
        ORA     (X)
        STA     (X)
        RTN

;-------------------------------------------------------------------------
; individual function handlers

func12:
        ; return version number
        LDI     A,#dvers        ; lret = dvers (high = 00)
        JMP     sta_ret

func13:
        ; reset disk system - initialize to disk 0
        LDI     A,#0
        STA     (rodsk)
        STA     (rodsk+1)
        STA     (dlog)
        STA     (dlog+1)
        STA     (curdsk)        ; note that usrcode remains unchanged
        STA     (dmaad+1)       ; dmaad = tbuff
        LDI     A,#<tbuff
        STA     (dmaad)
        SJP     setdata         ; to data dma address
        JMP     select

func14  =       curselect
        ; select disk info

func15:
        ; open file
        SJP     clrmodnum       ; clear the module number
        SJP     reselect
        JMP     open

func16:
        ; close file
        SJP     reselect
        JMP     close

func17:
        ; search for first occurrence of a file
        LDI     UL,#0           ; length assuming '?' true
        LDX     Y               ; was lhld info
        LDA     (X)
        CPI     A,#'?           ; no reselect if ?
        BZS     qselect         ; skip reselect if so
        ; normal search
        SJP     getexta
        LDA     (X)
        CPI     A,#'?
        BZS     func17a
        SJP     clrmodnum       ; module number zeroed
func17a:
        SJP     reselect
        LDI     UL,#namlen
qselect:
        SJP     search
        JMP     dir_to_user     ; copy directory entry to user

func18:
        ; search for next occurrence of a file name
        lhld    searcha
        shld    info
        SJP     reselect
        SJP     searchn
        JMP     dir_to_user     ; copy directory entry to user

func19:
        ; delete a file
        SJP     reselect
        SJP     delete
        JMP     copy_dirloc

func20:
        ; read a file
        SJP     reselect
        JMP     seqdiskread

func21:
        ; write a file
        SJP     reselect
        JMP     seqdiskwrite

func22:
        ; make a file
        SJP     clrmodnum
        SJP     reselect
        JMP     make

func23:
        ; rename a file
        SJP     reselect
        SJP     rename
        JMP     copy_dirloc

func24:
        ; return the login vector
        lhld    dlog
        BCH     sthl_ret

func25:
        ; return selected disk number
        LDA     (curdsk)
        JMP     sta_ret

func26:
        ; set the subsequent dma address to info
        LDX     Y               ; was lhld info
        shld    dmaad           ; dmaad = info
        JMP     setdata         ; to data dma address

func27:
        ; return the login vector address
        lhld    alloca
        BCH     sthl_ret

func28  =       set_ro
        ; write protect current disk

func29:
        ; return r/o bit vector
        lhld    rodsk
        BCH     sthl_ret

func30:
        ; set file indicators
        SJP     reselect
        SJP     indicators
        JMP     copy_dirloc     ; lret=dirloc

func31:
        ; return address of disk parameter block
        lhld    dpbaddr
sthl_ret:
        shld    aret
        RTN                     ; jmp goback

func32:
        ; set user code
        LDA     (linfo)
        CPI     A,#0xFF
        BZR     setusrcode
        ; interrogate user code instead
        LDA     (usrcode)       ; lret=usrcode
        JMP     sta_ret
setusrcode:
        ANI     A,#0x1F
        STA     (usrcode)
        RTN                     ; jmp goback

func33:
        ; random disk read operation
        SJP     reselect
        JMP     randiskread     ; to perform the disk read

func34:
        ; random disk write operation
        SJP     reselect
        JMP     randiskwrite    ; to perform the disk write

func35:
        ; return file size (0-65536)
        SJP     reselect
        JMP     getfilesize

func36  =       setrandom
        ; set random record

func37:
        ; reset the drives whose bits are set in info
        lhld    info
        LDA     XL
        EAI     #0xFF
        STA     (tmp1)
        LDA     XH
        EAI     #0xFF
        STA     (tmp2)
        LDA     (dlog)
        AND     (tmp1)
        STA     (dlog)
        LDA     (dlog+1)
        AND     (tmp2)
        STA     (dlog+1)
        LDA     (rodsk)
        AND     (tmp1)
        STA     (rodsk)
        LDA     (rodsk+1)
        AND     (tmp2)
        STA     (rodsk+1)
        RTN

goback:
        ; arrive here at end of processing to return to user
        LDA     (resel)
        BZS     retmon
        ; reselection may have taken place
        lhld    info            ; fcb(0)=0
        ANI     (X),#0
        LDA     (fcbdsk)
        BZS     retmon
        ; restore disk number
        STA     (X)             ; fcb(0)=fcbdsk
        LDA     (olddsk)
        STA     (linfo)
        SJP     curselect

; return from the disk monitor
retmon:
        lhld    entsp           ; user stack restored
        STX     S
        lhld    aret            ; A = XL = low(aret), X = aret
        LDA     XL
        RTN

func38  =       func_ret
func39  =       func_ret

func40:
        ; random disk write with zero fill of unallocated block
        SJP     reselect
        LDI     A,#2
        STA     (seqio)
        LDI     UL,#false
        SJP     rseek1
        BZR     func40a
        JMP     diskwrite       ; if seek successful
func40a:
        RTN

;-------------------------------------------------------------------------
; data areas

; initialized data
efcb:   .db     empty           ; 0e5=available dir entry
rodsk:  .db     0,0             ; read only disk vector
dlog:   .db     0,0             ; logged-in disks
dmaad:  .db     <tbuff,>tbuff   ; initial dma address (low byte first)

; curtrka - alloca are set upon disk select
; (data must be adjacent, do not insert variables)
cdrmaxa: .ds    2               ; pointer to cur dir max value
curtrka: .ds    2               ; current track address
curreca: .ds    2               ; current record address
buffa:  .ds     2               ; pointer to directory dma address
dpbaddr: .ds    2               ; current disk parameter block address
checka: .ds     2               ; current checksum vector address
alloca: .ds     2               ; current allocation vector address
addlist =       .-buffa         ; address list size

; sectpt - offset obtained from disk parm block at dpbaddr
; (data must be adjacent, do not insert variables)
sectpt: .ds     2               ; sectors per track
blkshf: .ds     1               ; block shift factor
blkmsk: .ds     1               ; block mask
extmsk: .ds     1               ; extent mask
maxall: .ds     2               ; maximum allocation number
dirmax: .ds     2               ; largest directory number
dirblk: .ds     2               ; reserved allocation bits for directory
chksiz: .ds     2               ; size of checksum vector
offset: .ds     2               ; offset tracks at beginning
dpblist =       .-sectpt        ; size of area

; local variables
tranv:  .ds     2               ; address of translate vector
fcb_copied: .ds 1               ; set true if copy_fcb called
rmf:    .ds     1               ; read mode flag for open_reel
dirloc: .ds     1               ; directory flag in rename, etc.
seqio:  .ds     1               ; 1 if sequential i/o
linfo:  .ds     1               ; low(info)
dminx:  .ds     1               ; local for diskwrite
searchl: .ds    1               ; search length
searcha: .ds    2               ; search address
single: .ds     1               ; set true if single byte allocation map
resel:  .ds     1               ; reselection flag
olddsk: .ds     1               ; disk on entry to bdos
fcbdsk: .ds     1               ; disk named in fcb
rcount: .ds     1               ; record count in current fcb
extval: .ds     1               ; extent number and extmsk
vrecord: .ds    2               ; current virtual record
arecord: .ds    2               ; current actual record
arecord1: .ds   2               ; current actual block# * blkmsk
tmp1:   .ds     1               ; scratch of the translation
tmp2:   .ds     1

; local variables for directory access
dptr:   .ds     1               ; directory pointer 0,1,2,3
dcnt:   .ds     2               ; directory counter 0,1,...,dirmax
drec:   .ds     2               ; directory record 0,1,...,dirmax/4

bdosend:                        ; must stay below BIOS
