; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
;
; CP/M-5801 CCP: the CP/M 2.2 console command processor translated to
; the LH5801.
;
; Translated routine by routine from the Digital Research source
; CCP.ASM ("console command processor (CCP), ver 2.0", version 2.2
; February, 1980, Copyright (c) 1976-1980 Digital Research), released
; for reuse by its rights holder in 2022. The labels and the comments of
; the original are kept, so that each routine can be compared with it.
;
; Register mapping and translation rules: as in bdos.asm
; (A = A, HL = X, DE = Y, BC = U; an 8080 JC becomes BCR, JNC BCS).
; The BDOS keeps no register, as on the 8080.
;
; Differences from the original:
; - No serial number check (the "serialize" copy protection).
; - The stack has 32 levels of bytes instead of 16: LH5801 programs
;   loaded by the CCP start on this stack, like 8080 programs.
; - Transient programs are LH5801 code, loaded at 0100H and called
;   with SJP; they return with RTN or a jump to 0000H.

        .title  CP/M-5801 CCP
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

        .macro  lxih    n               ; X = n
        LDI     XH,#>(n)
        LDI     XL,#<(n)
        .endm

        .macro  lxid    n               ; Y = n
        LDI     YH,#>(n)
        LDI     YL,#<(n)
        .endm

        .macro  lxib    n               ; U = n
        LDI     UH,#>(n)
        LDI     UL,#<(n)
        .endm

        ; long conditional jumps: the LH5801 branches reach +-255 bytes
        .macro  jz      l
        BZR     .+5
        JMP     l
        .endm

        .macro  jnz     l
        BZS     .+5
        JMP     l
        .endm

        .macro  jc      l               ; 8080 carry (borrow): C clear
        BCS     .+5
        JMP     l
        .endm

        .macro  jnc     l               ; no borrow: C set
        BCR     .+5
        JMP     l
        .endm

;-------------------------------------------------------------------------

tran    =       0x0100
tranm   =       CCP             ; programs load below the CCP
ccploc  =       CCP

        .area   CCP (ABS)
        .org    CCP

;       ********************************************************
;       *       Base of CCP contains the following code/data   *
;       *       ccp:    jmp ccpstart    (start with command)   *
;       *               jmp ccpclear    (start, clear command) *
;       *       ccp+6   127             (max command length)   *
;       *       ccp+7   comlen          (command length = 00)  *
;       *       ccp+8   ' ... '         (16 blanks)            *
;       ********************************************************
;       * Normal entry is at ccp, where the command line given *
;       * at ccp+8 is executed automatically (normally a null  *
;       * command with comlen = 00).  An initializing program  *
;       * can be automatically loaded by storing the command   *
;       * at ccp+8, with the command length at ccp+7.  In this *
;       * case, the ccp executes the command before prompting  *
;       * the console for input.  Note that the command is exe-*
;       * cuted on both warm and cold starts.  When the command*
;       * line is initialized, a jump to "jmp ccpclear" dis-   *
;       * ables the automatic command execution.               *
;       ********************************************************

        JMP     ccpstart        ; start ccp with possible initial command
        JMP     ccpclear        ; clear the command buffer
maxlen: .db     127             ; max buffer length
comlen: .db     0               ; command length (filled in by dos)
;       (command executed initially if comlen non zero)
combuf:
        .ascii  "        "      ; 8 character fill
        .ascii  "        "      ; 8 character fill
        .ascii  "COPYRIGHT (C) 1979, DIGITAL RESEARCH  " ; 38
        .ds     128-(.-combuf)
;       total buffer length is 128 characters
comaddr: .db    <combuf, >combuf ; address of next to char to scan
staddr: .ds     2               ; starting address of current fillfcb request

diska   =       0x0004          ; disk address for current disk
bdos    =       0x0005          ; primary bdos entry point
buff    =       0x0080          ; default buffer
fcb     =       0x005C          ; default file control block

rcharf  =       1               ; read character function
pcharf  =       2               ; print character function
pbuff   =       9               ; print buffer function
rbuff   =       10              ; read buffer function
breakf  =       11              ; break key function
liftf   =       12              ; lift head function (no operation)
initf   =       13              ; initialize bdos function
self    =       14              ; select disk function
openf   =       15              ; open file function
closef  =       16              ; close file function
searf   =       17              ; search for file function
searnf  =       18              ; search for next file function
delf    =       19              ; delete file function
dreadf  =       20              ; disk read function
dwritf  =       21              ; disk write function
makef   =       22              ; file make function
renf    =       23              ; rename file function
logf    =       24              ; return login vector
cself   =       25              ; return currently selected drive number
dmaf    =       26              ; set dma address
userf   =       32              ; set user number

; special fcb flags
rofile  =       9               ; read only file
sysfile =       10              ; system file flag

; special characters
cr      =       13              ; carriage return
lf      =       10              ; line feed
la      =       0x5F            ; left arrow
eofile  =       0x1A            ; end of file

; utility procedures
printchar:
        STA     YL
        LDI     UL,#pcharf
        JMP     bdos

printbc:
        ; print character, but save b,c registers
        PSH     U
        SJP     printchar
        POP     U
        RTN

crlf:
        LDI     A,#cr
        SJP     printbc
        LDI     A,#lf
        BCH     printbc

blank:
        LDI     A,#0x20
        BCH     printbc

print:  ; print string starting at b,c until next 00 entry
        PSH     U
        SJP     crlf
        POP     X               ; now print the string
prin0:  LDA     (X)
        BZS     prin1           ; stop on 00
        INC     X               ; ready for next
        PSH     X
        SJP     printchar
        POP     X               ; character printed
        BCH     prin0           ; for another character
prin1:  RTN

initialize:
        LDI     UL,#initf
        JMP     bdos

select:
        STA     YL
        LDI     UL,#self
        JMP     bdos

bdos_inr:
        SJP     bdos
        STA     (dcnt)
        INC     A
        RTN

open:   ; open the file given by d,e
        LDI     UL,#openf
        BCH     bdos_inr

openc:  ; open comfcb
        LDI     A,#0
        STA     (comrec)        ; clear next record to read
        lxid    comfcb
        BCH     open

close:  ; close the file given by d,e
        LDI     UL,#closef
        BCH     bdos_inr

search: ; search for the file given by d,e
        LDI     UL,#searf
        BCH     bdos_inr

searchn:
        ; search for the next occurrence of the file given by d,e
        LDI     UL,#searnf
        BCH     bdos_inr

searchcom:
        ; search for comfcb file
        lxid    comfcb
        BCH     search

delete: ; delete the file given by d,e
        LDI     UL,#delf
        JMP     bdos

bdos_cond:
        SJP     bdos
        CPI     A,#0
        RTN

diskread:
        ; read the next record from the file given by d,e
        LDI     UL,#dreadf
        BCH     bdos_cond

diskreadc:
        ; read the comfcb file
        lxid    comfcb
        BCH     diskread

diskwrite:
        ; write the next record to the file given by d,e
        LDI     UL,#dwritf
        BCH     bdos_cond

make:   ; create the file given by d,e
        LDI     UL,#makef
        BCH     bdos_inr

renam:  ; rename the file given by d,e
        LDI     UL,#renf
        JMP     bdos

getuser:
        ; return current user code in a
        LDI     YL,#0xFF        ; drop through to setuser

setuser:
        LDI     UL,#userf
        JMP     bdos            ; sets user number

saveuser:
        ; save user#/disk# before possible ^c or transient
        SJP     getuser         ; code to a
        SHL                     ; rot left
        SHL
        SHL
        SHL
        lxih    cdisk
        ORA     (X)             ; 4b=user, 4b=disk
        STA     (diska)         ; stored away in memory for later
        RTN

setdiska:
        LDA     (cdisk)
        STA     (diska)         ; user/disk
        RTN

translate:
        ; translate character in register A to upper case
        CPI     A,#0x61
        BCR     trans1          ; return if below lower case a
        CPI     A,#0x7B
        BCS     trans1          ; return if above lower case z
        ANI     A,#0x5F         ; translated to upper case
trans1: RTN

readcom:
        ; read the next command into the command buffer
        ; check for submit file
        LDA     (submit)
        jz      nosub
        ; scanning a submit file
        ; change drives to open and read the file
        LDA     (cdisk)
        BZS     readsub0
        LDI     A,#0
        SJP     select
readsub0:
        ; have to open again in case xsub present
        lxid    subfcb
        SJP     open
        jz      nosub           ; skip if no sub
        LDA     (subrc)
        DEC     A               ; read last record(s) first
        STA     (subcr)         ; current record to read
        lxid    subfcb
        SJP     diskread        ; end of file if last record
        jnz     nosub
        ; disk read is ok, transfer to combuf
        lxid    comlen
        lxih    buff
        LDI     UH,#128
        SJP     move0
        ; line is transferred, close the file with a
        ; deleted record
        lxih    submod
        ANI     (X),#0          ; clear fwflag
        INC     X
        LDA     (X)
        DEC     A               ; one less record
        STA     (X)
        lxid    subfcb
        SJP     close
        BZS     nosub
        ; close went ok, return to original drive
        LDA     (cdisk)
        BZS     readsub1
        SJP     select
readsub1:
        ; print to the 00
        lxih    combuf
        SJP     prin0
        SJP     break_key
        BZS     noread
        SJP     del_sub
        JMP     ccp             ; break key depressed

nosub:  ; no submit file
        SJP     del_sub
        ; translate to upper case, store zero at end
        SJP     saveuser        ; user # save in case control c
        LDI     UL,#rbuff
        lxid    maxlen
        SJP     bdos
        SJP     setdiska        ; no control c, so restore diska
noread: ; enter here from submit file
        ; set the last character to zero for later scans
        lxih    comlen
        LDA     (X)
        STA     UH              ; length is in b
readcom0:
        INC     X
        LDA     UH              ; end of scan?
        BZS     readcom1
        LDA     (X)             ; get character and translate
        SJP     translate
        STA     (X)
        DEC     UH
        BCH     readcom0

readcom1:
        ; end of scan, h,l address end of command
        STA     (X)             ; store a zero
        lxih    combuf
        shld    comaddr         ; ready to scan to zero
        RTN

break_key:
        ; check for a character ready at the console
        LDI     UL,#breakf
        SJP     bdos
        CPI     A,#0
        BZS     break1
        LDI     UL,#rcharf
        SJP     bdos            ; character cleared
        CPI     A,#0
break1: RTN

cselect:
        ; get the currently selected drive number to reg-A
        LDI     UL,#cself
        JMP     bdos

setdmabuff:
        ; set default buffer dma address
        lxid    buff            ; (drop through)

setdma:
        ; set dma address to d,e
        LDI     UL,#dmaf
        JMP     bdos

del_sub:
        ; delete the submit file, and set submit flag to false
        LDA     (submit)
        BZS     delsub1         ; return if no sub file
        LDI     A,#0
        STA     (submit)        ; submit flag is set to false
        SJP     select          ; on drive a to erase file
        lxid    subfcb
        SJP     delete
        LDA     (cdisk)
        JMP     select          ; back to original drive
delsub1:
        RTN

comerr:
        ; error in command string starting at position
        ; 'staddr' and ending with first delimiter
        SJP     crlf            ; space to next line
        lhld    staddr          ; h,l address first to print
comerr0:
        ; print characters until blank or zero
        LDA     (X)
        CPI     A,#0x20
        BZS     comerr1         ; not blank
        CPI     A,#0
        BZS     comerr1         ; not zero, so print it
        PSH     X
        SJP     printchar
        POP     X
        INC     X
        BCH     comerr0         ; for another character
comerr1:
        ; print question mark,and delete sub file
        LDI     A,#'?
        SJP     printchar
        SJP     crlf
        SJP     del_sub
        JMP     ccp             ; restart with next command

; fcb scan and fill subroutine (entry is at fillfcb below)
; fill the comfcb, indexed by A (0 or 16)
; subroutines
delim:  ; look for a delimiter
        ; returns the character in A, Z set on a delimiter
        LDA     (Y)
        BZS     delim1          ; not the last element
        CPI     A,#0x20
        jc      comerr          ; non graphic
        BZS     delim1          ; treat blank as delimiter
        CPI     A,#'=
        BZS     delim1
        CPI     A,#la           ; left arrow
        BZS     delim1
        CPI     A,#'.
        BZS     delim1
        CPI     A,#':
        BZS     delim1
        CPI     A,#';
        BZS     delim1
        CPI     A,#'<
        BZS     delim1
        CPI     A,#'>
delim1: RTN                     ; delimiter not found if Z clear

deblank:
        ; deblank the input line
        LDA     (Y)
        BZS     debl1           ; treat end of line as blank
        CPI     A,#0x20
        BZR     debl1
        INC     Y
        BCH     deblank
debl1:  RTN

addh:   ; add a to h,l
        ADR     X
        RTN

fillfcb0:
        ; equivalent to fillfcb(0)
        LDI     A,#0

fillfcb:
        lxih    comfcb
        ADR     X
        PSH     X
        PSH     X               ; fcb rescanned at end
        LDI     A,#0
        STA     (sdisk)         ; clear selected disk (in case A:...)
        LDA     (comaddr)       ; command address in d,e
        STA     YL
        LDA     (comaddr+1)
        STA     YH
        SJP     deblank         ; to first non-blank character
        LDA     YL
        STA     (staddr)        ; in case of errors
        LDA     YH
        STA     (staddr+1)
        POP     X               ; d,e has command, h,l has fcb address
        ; look for preceding file name A: B: ...
        LDA     (Y)
        BZS     setcur0         ; use current disk if empty command
        SEC
        SBI     A,#'A-1
        STA     UH              ; disk name held in b if : follows
        INC     Y
        LDA     (Y)
        CPI     A,#':
        BZS     setdsk          ; set disk name if :

setcur: ; set current disk
        DEC     Y               ; back to first character of command
setcur0:
        LDA     (cdisk)
        STA     (X)
        BCH     setname

setdsk: ; set disk to name in register b
        LDA     UH
        STA     (sdisk)         ; mark as disk selected
        STA     (X)
        INC     Y               ; past the :

setname:
        ; set the file name field
        LDI     UH,#8           ; file name length (max)
setnam0:
        SJP     delim
        BZS     padname         ; not a delimiter
        INC     X
        CPI     A,#'*
        BZR     setnam1         ; must be ?'s
        LDI     A,#'?
        STA     (X)
        BCH     setnam2         ; to dec count

setnam1:
        STA     (X)             ; store character to fcb
        INC     Y
setnam2:
        DEC     UH              ; count down length
        BZR     setnam0

        ; end of name, truncate remainder
trname: SJP     delim
        BZS     setty           ; set type field if delimiter
        INC     Y
        BCH     trname

padname:
        ; A (the delimiter) is kept for setty
        INC     X
        ANI     (X),#0
        ORI     (X),#0x20
        DEC     UH
        BZR     padname

setty:  ; set the type field
        LDI     UH,#3
        CPI     A,#'.
        BZR     padty           ; skip the type field if no .
        INC     Y               ; past the ., to the file type field
setty0: ; set the field from the command buffer
        SJP     delim
        BZS     padty
        INC     X
        CPI     A,#'*
        BZR     setty1
        LDI     A,#'?           ; since * specified
        STA     (X)
        BCH     setty2

setty1: ; not a *, so copy to type field
        STA     (X)
        INC     Y
setty2: ; decrement count and go again
        DEC     UH
        BZR     setty0

        ; end of type field, truncate
trtyp:  ; truncate type field
        SJP     delim
        BZS     efill
        INC     Y
        BCH     trtyp

padty:  ; pad the type field with blanks
        INC     X
        ANI     (X),#0
        ORI     (X),#0x20
        DEC     UH
        BZR     padty

efill:  ; end of the filename/filetype fill, save command address
        ; fill the remaining fields for the fcb
        LDI     UH,#3
efill0: INC     X
        ANI     (X),#0
        DEC     UH
        BZR     efill0
        LDA     YL
        STA     (comaddr)       ; set new starting point
        LDA     YH
        STA     (comaddr+1)

        ; recover the start address of the fcb and count ?'s
        POP     X
        LDI     UH,#0           ; b=0, c=8+3
        LDI     UL,#11
scnq:   INC     X
        LDA     (X)
        CPI     A,#'?
        BZR     scnq0
        ; ? found, count it in b
        INC     UH
scnq0:  DEC     UL
        BZR     scnq

        ; number of ?'s in c, move to a and return with flags set
        LDA     UH
        RTN

intvec:
        ; intrinsic function names (all are four characters)
        .ascii  "DIR "
        .ascii  "ERA "
        .ascii  "TYPE"
        .ascii  "SAVE"
        .ascii  "REN "
        .ascii  "USER"
intlen  =       (.-intvec)/4    ; intrinsic function length

intrinsic:
        ; look for intrinsic functions (comfcb has been filled)
        lxih    intvec
        LDI     UL,#0           ; c counts intrinsics as scanned
intrin0:
        LDA     UL
        CPI     A,#intlen       ; done with scan?
        BCS     intrin4
        ; no, more to scan
        lxid    comfcb+1        ; beginning of name
        LDI     UH,#4           ; length of match is in b
intrin1:
        LDA     (Y)
        CPA     (X)             ; match?
        BZR     intrin2         ; skip if no match
        INC     Y
        INC     X
        DEC     UH
        BZR     intrin1         ; loop while matching

        ; complete match on name, check for blank in fcb
        LDA     (Y)
        CPI     A,#0x20
        BZR     intrin3         ; otherwise matched
        LDA     UL              ; with intrinsic number in a
intrin4:
        RTN

intrin2:
        ; mismatch, move to end of intrinsic
        INC     X
        DEC     UH
        BZR     intrin2

intrin3:
        ; try next intrinsic
        INC     UL              ; to next intrinsic number
        BCH     intrin0         ; for another round

ccpclear:
        ; clear the command buffer
        LDI     A,#0
        STA     (comlen)
        ; drop through to start ccp
ccpstart:
        ; enter here from boot loader
        LDI     S,#stack-1
        PSH     U               ; save initial disk number
        ; (high order 4bits=user code, low 4bits=disk#)
        LDA     UL
        SHR
        SHR
        SHR
        SHR                     ; user code
        STA     YL
        SJP     setuser         ; user code selected
        ; initialize for this user, get $ flag
        SJP     initialize      ; 0ffh in accum if $ file present
        STA     (submit)        ; submit flag set if $ file present
        POP     U               ; recall user code and disk number
        LDA     UL
        ANI     A,#0x0F         ; disk number in accumulator
        STA     (cdisk)         ; clears user code nibble
        SJP     select          ; proper disk is selected, now check sub files
        ; check for initial command
        LDA     (comlen)
        BZR     ccp0            ; assume typed already

ccp:
        ; enter here on each command or error condition
        LDI     S,#stack-1
        SJP     crlf            ; print d> prompt, where d is disk name
        SJP     cselect         ; get current disk number
        REC
        ADI     A,#'A
        SJP     printchar
        LDI     A,#'>
        SJP     printchar
        SJP     readcom         ; command buffer filled
ccp0:   ; (enter here from initialization with command full)
        lxid    buff
        SJP     setdma          ; default dma address at buff
        SJP     cselect
        STA     (cdisk)         ; current disk number saved
        SJP     fillfcb0        ; command fcb filled
        jnz     comerr          ; the name cannot be an ambiguous reference
        LDA     (sdisk)
        jnz     userfunc
        ; check for an intrinsic function
        SJP     intrinsic
        lxih    jmptab          ; index is in the accumulator
        SHL
        ADR     X               ; index in d,e
        LDA     (X)
        STA     YH
        INC     X
        LDA     (X)
        STA     YL
        LDX     Y
        STX     P
        ; pc changes to the proper intrinsic or user function
jmptab: ; high byte first
        .dw     direct          ; directory search
        .dw     erase           ; file erase
        .dw     type            ; type file
        .dw     save            ; save memory image
        .dw     rename          ; file rename
        .dw     user            ; user number
        .dw     userfunc        ; user-defined function

; utility subroutines for intrinsic handlers
readerr:
        ; print the read error message
        lxib    rdmsg
        JMP     print
rdmsg:  .ascii  "READ ERROR"
        .db     0

nofile:
        ; print no file message
        lxib    nofmsg
        JMP     print
nofmsg: .ascii  "NO FILE"
        .db     0

getnumber:
        ; read a number from the command line
        SJP     fillfcb0        ; should be number
        LDA     (sdisk)
        jnz     comerr          ; cannot be prefixed
        ; convert the byte value in comfcb to binary
        lxih    comfcb+1
        LDI     UH,#0           ; (b=0, c=11)
        LDI     UL,#11
        ; value accumulated in b, c counts name length to zero
conv0:  LDA     (X)
        CPI     A,#0x20
        BZS     conv1
        ; more to scan, convert char to binary and add
        INC     X
        SEC
        SBI     A,#'0
        CPI     A,#10
        jnc     comerr          ; valid?
        STA     YH              ; save value
        LDA     UH              ; mult by 10
        ANI     A,#0xE0
        jnz     comerr
        LDA     UH              ; recover value
        SHL
        SHL
        SHL                     ; *8
        REC
        ADC     UH
        BCS     converr
        REC
        ADC     UH              ; *8+*2 = *10
        BCS     converr
        REC
        ADC     YH              ; +digit
        BCS     converr
        STA     UH
        DEC     UL
        BZR     conv0           ; for another digit
        RTN
converr:
        JMP     comerr

conv1:  ; end of digits, check for all blanks
        LDA     (X)
        CPI     A,#0x20
        BZR     converr         ; blanks?
        INC     X
        DEC     UL
        BZR     conv1
        LDA     UH              ; recover value
        RTN

movename:
        ; move 3 characters from h,l to d,e addresses
        LDI     UH,#3
move0:  LDA     (X)
        STA     (Y)
        INC     X
        INC     Y
        DEC     UH
        BZR     move0
        RTN

addhcf: ; buff + a + c to h,l followed by fetch
        REC
        ADC     UL
        lxih    buff
        ADR     X
        LDA     (X)
        RTN

setdisk:
        ; change disks for this command, if requested
        LDI     A,#0
        STA     (comfcb)        ; clear disk name from fcb
        LDA     (sdisk)
        BZS     setdisk1        ; no action if not specified
        DEC     A
        lxih    cdisk
        CPA     (X)
        BZS     setdisk1        ; already selected
        JMP     select
setdisk1:
        RTN

resetdisk:
        ; return to original disk after command
        LDA     (sdisk)
        BZS     setdisk1        ; no action if not selected
        DEC     A
        lxih    cdisk
        CPA     (X)
        BZS     setdisk1        ; same disk
        LDA     (cdisk)
        JMP     select

; individual intrinsics follow
direct:
        ; directory search
        SJP     fillfcb0        ; comfcb gets file name
        SJP     setdisk         ; change disk drives if requested
        lxih    comfcb+1
        LDA     (X)             ; may be empty request
        CPI     A,#0x20
        BZR     dir1            ; skip fill of ??? if not blank
        ; set comfcb to all ??? for current disk
        LDI     UH,#11          ; length of fill ????????.???
dir0:   LDI     A,#'?
        STA     (X)
        INC     X
        DEC     UH
        BZR     dir0
        ; not a blank request, must be in comfcb
dir1:   LDI     YL,#0
        PSH     Y               ; E counts directory entries
        SJP     searchcom       ; first one has been found
        BZR     dir2
        SJP     nofile          ; not found message
        JMP     endir
dir2:   jz      endir
        ; found, but may be system file
        LDA     (dcnt)          ; get the location of the element
        SHL
        SHL
        SHL
        SHL
        SHL                     ; dcnt * 32
        ANI     A,#0x60
        STA     UL
        ; c contains base index into buff for dir entry
        LDI     A,#sysfile
        SJP     addhcf          ; value to A
        SHL
        BCR     dir2a
        JMP     dir6            ; skip if system file
dir2a:
        ; c holds index into buffer
        ; another fcb found, new line?
        POP     Y
        LDA     YL
        INC     YL
        PSH     Y
        ; e=0,1,2,3,...new line if mod 4 = 0
        ANI     A,#3
        PSH     A               ; and save the test
        CPI     A,#0
        BZR     dirhdr0         ; header on current line
        SJP     crlf
        PSH     U
        SJP     cselect
        POP     U
        ; current disk in A
        REC
        ADI     A,#'A
        SJP     printbc
        LDI     A,#':
        SJP     printbc
        BCH     dirhdr1         ; skip current line hdr
dirhdr0:
        SJP     blank           ; after last one
        LDI     A,#':
        SJP     printbc
dirhdr1:
        SJP     blank
        ; compute position of name in buffer
        LDI     UH,#1           ; start with first character of name
dir3:   LDA     UH
        SJP     addhcf          ; buff+a+c fetched
        ANI     A,#0x7F         ; mask flags
        ; may delete trailing blanks
        CPI     A,#0x20
        BZR     dir4            ; check for blank type
        POP     A
        PSH     A               ; may be 3rd item
        CPI     A,#3
        BZR     dirb            ; place blank at end if not
        LDI     A,#9
        SJP     addhcf          ; first char of type
        ANI     A,#0x7F
        CPI     A,#0x20
        BZS     dir5
        ; not a blank in the file type field
dirb:   LDI     A,#0x20         ; restore trailing filename chr
dir4:
        SJP     printbc         ; char printed
        INC     UH
        LDA     UH
        CPI     A,#12
        BCS     dir5
        ; check for break between names
        CPI     A,#9
        BZR     dir3            ; for another char
        ; print a blank between names
        SJP     blank
        BCH     dir3

dir5:   ; end of current entry
        POP     A               ; discard the directory counter (mod 4)
dir6:   SJP     break_key       ; check for interrupt at keyboard
        BZR     endir           ; abort directory search
        SJP     searchn
        JMP     dir2            ; for another entry
endir:  ; end of directory scan
        POP     Y               ; discard directory counter
        JMP     retcom

erase:
        SJP     fillfcb0        ; cannot be all ???'s
        CPI     A,#11
        BZR     erasefile
        ; erasing all of the disk
        lxib    ermsg
        SJP     print
        SJP     readcom
        lxih    comlen
        LDA     (X)
        DEC     A
        STA     (X)
        jnz     ccp             ; bad input
        INC     X
        LDA     (X)
        CPI     A,#'Y
        jnz     ccp
        ; ok, erase the entire diskette
        INC     X
        shld    comaddr         ; otherwise error at retcom
erasefile:
        SJP     setdisk
        lxid    comfcb
        SJP     delete
        INC     A               ; 255 returned if not found
        BZR     erase1
        SJP     nofile          ; no file message if so
erase1: JMP     retcom

ermsg:  .ascii  "ALL (Y/N)?"
        .db     0

type:
        SJP     fillfcb0
        jnz     comerr          ; don't allow ?'s in file name
        SJP     setdisk
        SJP     openc           ; open the file
        BZS     typerr          ; zero flag indicates not found
        ; file opened, read 'til eof
        SJP     crlf
        LDI     A,#255
        STA     (bptr)          ; read first buffer
type0:  ; loop on bptr
        LDA     (bptr)
        CPI     A,#128          ; end buffer
        BCR     type1           ; carry if 0,1,...,127
        ; read another buffer full
        SJP     diskreadc
        BZR     typeof          ; hard end of file
        LDI     A,#0
        STA     (bptr)          ; bptr = 0
type1:  ; read character at bptr and print
        LDA     (bptr)
        INC     A
        STA     (bptr)          ; bptr = bptr + 1
        DEC     A
        lxih    buff
        ADR     X               ; h,l addresses char
        LDA     (X)
        CPI     A,#eofile
        jz      retcom
        SJP     printchar
        SJP     break_key
        jnz     retcom          ; abort if break
        BCH     type0           ; for another character

typeof: ; end of file, check for errors
        DEC     A
        jz      retcom
        SJP     readerr
typerr: SJP     resetdisk
        JMP     comerr

save:
        SJP     getnumber       ; value to register a
        PSH     A               ; save it for later

        ; should be followed by a file to save the memory image
        SJP     fillfcb0
        jnz     comerr          ; cannot be ambiguous
        SJP     setdisk         ; may be a disk change
        lxid    comfcb
        PSH     Y
        SJP     delete          ; existing file removed
        POP     Y
        SJP     make            ; create a new file on disk
        jz      saverr          ; no directory space
        LDI     A,#0
        STA     (comrec)        ; clear next record field
        POP     A               ; #pages to write is in a, change to #sectors
        LDI     XH,#0
        SHL
        STA     XL
        BCR     save00
        LDI     XH,#1
save00: lxid    tran            ; h,l is sector count, d,e is load address
save0:  ; check for sector count zero
        LDA     XL
        BZR     save01
        LDA     XH
        BZS     save1           ; may be completed
save01: DEC     X               ; sector count = sector count - 1
        PSH     X               ; save it for next time around
        LDX     Y
        LDI     A,#128
        ADR     X
        PSH     X               ; next dma address saved
        SJP     setdma          ; current dma address set
        lxid    comfcb
        SJP     diskwrite
        POP     Y
        POP     X               ; dma address, sector count
        BZR     saverr          ; may be disk full case
        BCH     save0           ; for another sector

save1:  ; end of dump, close the file
        lxid    comfcb
        SJP     close
        INC     A               ; 255 becomes 00 if error
        BZR     retsave         ; for another command
saverr: ; must be full or read only disk
        lxib    fullmsg
        SJP     print
retsave:
        ; reset dma buffer
        SJP     setdmabuff
        JMP     retcom
fullmsg: .ascii "NO SPACE"
        .db     0

rename:
        ; rename a file on a specific disk
        SJP     fillfcb0
        jnz     comerr          ; must be unambiguous
        LDA     (sdisk)
        PSH     A               ; save for later compare
        SJP     setdisk         ; disk selected
        SJP     searchcom       ; is new name already there?
        jnz     renerr3
        ; file doesn't exist, move to second half of fcb
        lxih    comfcb
        lxid    comfcb+16
        LDI     UH,#16
        SJP     move0
        ; check for = or left arrow
        LDA     (comaddr)
        STA     YL
        LDA     (comaddr+1)
        STA     YH
        SJP     deblank
        CPI     A,#'=
        BZS     ren1            ; ok if =
        CPI     A,#la
        BZR     renerr2
ren1:   INC     Y
        LDA     YL
        STA     (comaddr)       ; past delimiter
        LDA     YH
        STA     (comaddr+1)
        ; proper delimiter found
        SJP     fillfcb0
        BZR     renerr2
        ; check for drive conflict
        POP     A
        STA     UH              ; previous drive number
        lxih    sdisk
        LDA     (X)
        BZS     ren2
        ; drive name was specified.  same one?
        CPA     UH
        BZR     ren1a
ren2:   LDA     UH
        STA     (X)             ; store the name in case drives switched
        LDI     A,#0
        STA     (comfcb)
        SJP     searchcom       ; is old file there?
        BZS     renerr1

        ; everything is ok, rename the file
        lxid    comfcb
        SJP     renam
        JMP     retcom

ren1a:  LDA     UH
        STA     (X)
renerr2:
        ; ambigous reference/name conflict
        SJP     resetdisk
        JMP     comerr
renerr1:
        ; no file on disk
        SJP     nofile
        JMP     retcom
renerr3:
        ; file already exists
        lxib    renmsg
        SJP     print
        JMP     retcom
renmsg: .ascii  "FILE EXISTS"
        .db     0

user:
        ; set user number
        SJP     getnumber       ; leaves the value in the accumulator
        CPI     A,#16
        jnc     comerr          ; must be between 0 and 15
        STA     YL              ; save for setuser call
        LDA     (comfcb+1)
        CPI     A,#0x20
        jz      comerr
        SJP     setuser         ; new user number set
        JMP     endcom

userfunc:
        ; load user function and set up for execution
        LDA     (comfcb+1)
        CPI     A,#0x20
        BZR     user0
        ; no file name, but may be disk switch
        LDA     (sdisk)
        jz      endcom          ; no disk name if 0
        DEC     A
        STA     (cdisk)
        SJP     setdiska        ; set user/disk
        SJP     select
        JMP     endcom
user0:  ; file name is present
        lxid    comfcb+9
        LDA     (Y)
        CPI     A,#0x20
        jnz     comerr          ; type ' '
        PSH     Y
        SJP     setdisk
        POP     Y
        lxih    comtype         ; .com
        SJP     movename        ; file type is set to .com
        SJP     openc
        jz      userer
        ; file opened properly, read it into memory
        lxih    tran            ; transient program base
load0:  PSH     X               ; save dma address
        PSH     X
        POP     Y
        SJP     setdma
        lxid    comfcb
        SJP     diskread
        BZR     load1
        ; sector loaded, set new dma address and compare
        POP     X
        LDI     A,#128
        ADR     X
        ; has the load overflowed? (tranm is on a page boundary)
        LDA     XH
        CPI     A,#>tranm
        BCR     load0           ; for another sector
        JMP     loaderr

load1:  POP     X
        DEC     A
        jnz     loaderr         ; end file is 1
        SJP     resetdisk       ; back to original disk
        SJP     fillfcb0
        lxih    sdisk
        PSH     X
        LDA     (X)
        STA     (comfcb)        ; drive number set
        LDI     A,#16
        SJP     fillfcb         ; move entire fcb to memory
        POP     X
        LDA     (X)
        STA     (comfcb+16)
        LDI     A,#0
        STA     (comrec)        ; record number set to zero
        lxid    fcb
        lxih    comfcb
        LDI     UH,#33
        SJP     move0
        ; move command line to buff
        lxih    combuf
bmove0: LDA     (X)
        BZS     bmove1
        CPI     A,#0x20
        BZS     bmove1
        INC     X
        BCH     bmove0          ; for another scan
        ; first blank position found
bmove1: LDI     UH,#0
        lxid    buff+1          ; ready for the move
bmove2: LDA     (X)
        STA     (Y)
        BZS     bmove3
        ; more to move
        INC     UH
        INC     X
        INC     Y
        BCH     bmove2
bmove3: ; b has character count
        LDA     UH
        STA     (buff)
        SJP     crlf
        ; now go to the loaded program
        SJP     setdmabuff      ; default dma
        SJP     saveuser        ; user code saved
        ; low memory diska contains user code
        SJP     tran            ; gone to the loaded program
        LDI     S,#stack-1      ; may come back here
        SJP     setdiska
        SJP     select
        JMP     ccp

userer: ; arrive here on command error
        SJP     resetdisk
        JMP     comerr

loaderr:
        ; cannot load the program
        lxib    loadmsg
        SJP     print
        JMP     retcom
loadmsg: .ascii "BAD LOAD"
        .db     0
comtype: .ascii "COM"           ; for com files

retcom: ; reset disk before end of command check
        SJP     resetdisk

endcom: ; end of intrinsic command
        SJP     fillfcb0        ; to check for garbage at end of line
        LDA     (comfcb+1)
        SEC
        SBI     A,#0x20
        lxih    sdisk
        ORA     (X)
        ; 0 in accumulator if no disk selected, and blank fcb
        jnz     comerr
        JMP     ccp

; data areas
        .ds     32              ; 32 byte stack
stack:

; 'submit' file control block
submit: .db     0               ; 00 if no submit file, ff if submitting
subfcb: .db     0
        .ascii  "$$$     "      ; file name is $$$
        .ascii  "SUB"
        .db     0,0             ; file type is sub
submod: .db     0               ; module number
subrc:  .ds     1               ; record count filed
        .ds     16              ; disk map
subcr:  .ds     1               ; current record to read

; command file control block
comfcb: .ds     32              ; fields filled in later
comrec: .ds     1               ; current record to read/write
dcnt:   .ds     1               ; disk directory count (used for error codes)
cdisk:  .ds     1               ; current disk
sdisk:  .ds     1               ; selected disk for current operation
                                ; none=0, a=1, b=2 ...
bptr:   .ds     1               ; buffer pointer
ccpend:                         ; must stay below BDOS
