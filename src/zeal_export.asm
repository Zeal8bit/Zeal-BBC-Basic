; SAVE$ exports numbered ASCII source through the LIST body formatter.
        INCLUDE "zos_sys.asm"
        PUBLIC Z_SAVE_TEXT, Z_SAVE_CHAR, Z_SAVE_CLOSE, SAVE_CHANNEL
        EXTERN EXPRS, PAGE, ACCS, BUFFER, PBCDL, LISTBODY, LTRAP, WARM, EXTERR
        EXTERN SETTOP, LINNUM, Z_TEXT_SPACE, LEXAN2, TELL, CRLF
        EXTERN FILE_OPEN, FILE_CLOSE, OS_WRITE_BLOCK, SHOW_ERROR, SHOW_ERROR_NEG

Z_SAVE_TEXT:
        call SETTOP              ; reject a bad record terminator before truncating
        inc iy                   ; consume '$', then parse a filename expression
        call EXPRS
        xor a
        ld (de),a
        ld bc,ACCS
        ld h,O_WRONLY | O_CREAT | O_TRUNC
        call FILE_OPEN
        or a
        jp m,SHOW_ERROR_NEG
        ld (SAVE_CHANNEL),a
        ld hl,0
        ld (SAVE_PREVIOUS),hl
        exx
        ld bc,0
        exx
        ld hl,(PAGE)
SAVE_NEXT:
        ld a,(hl)
        or a
        jp z,SAVE_FINISH
        push hl
        call LTRAP
        pop hl
        push hl                 ; keep the record header for advancing
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld (SAVE_NUMBER),de
        push hl
        ld hl,(SAVE_PREVIOUS)
        or a
        sbc hl,de
        jp nc,SAVE_BAD_LINE      ; LOAD$ needs increasing, nonzero numbers
        ld (SAVE_PREVIOUS),de
        xor a
        ld (SAVE_LENGTH),a
        ex de,hl
        call PBCDL               ; compact, unpadded decimal line number
        pop hl
        ld a,(hl)
        cp 10
        jp z,SAVE_BAD_LINE       ; a number without a statement is not source
        ld ix,SAVE_LIST_OPTIONS
        call LISTBODY            ; includes the terminating LF
        pop hl
        push hl
        call SAVE_VERIFY

        ld a,(SAVE_LENGTH)
        ld c,a
        ld b,0
        inc bc                   ; count the LF, including for a 255-byte line
        ld de,ACCS
        ld a,(SAVE_CHANNEL)
        ld h,a
        xor a
        ld (SAVE_CHANNEL),a      ; transfer errors already close the channel
        call OS_WRITE_BLOCK
        ld a,h
        ld (SAVE_CHANNEL),a
        pop hl
        ld e,(hl)
        ld d,0
        add hl,de
        jr SAVE_NEXT

; Refuse a listing that would tokenize differently (e.g. a crunched line).
; HL is the original record header. The lexer uses the normal scratch buffer.
SAVE_VERIFY:
        ld a,(hl)
        sub 4
        push af
        inc hl
        inc hl
        inc hl
        push hl
        ld iy,ACCS
        call LINNUM
        call Z_TEXT_SPACE
        ld de,BUFFER
        ld c,1
        call LEXAN2
        pop hl
        pop af
        cp e
        jp nz,SAVE_BAD_LINE
        ld b,e
        ld de,BUFFER
SAVE_COMPARE:
        ld a,(de)
        cp (hl)
        jp nz,SAVE_BAD_LINE
        inc de
        inc hl
        djnz SAVE_COMPARE
        ret

SAVE_FINISH:
        call Z_SAVE_CLOSE
        jp nz,SHOW_ERROR
        jp WARM

; OUTCHR tail target with the input AF still on the stack.
; Keep the same register convention as screen OUTCHR, without screen wrapping.
Z_SAVE_CHAR:
        pop af
        cp 10
        jr z,SAVE_STORE
        cp 9
        jr z,SAVE_STORE
        cp 32
        jr c,SAVE_BAD_CHAR
        cp 127
        jr nc,SAVE_BAD_CHAR
SAVE_STORE:
        push hl
        push af
        ld hl,ACCS
        ld a,(SAVE_LENGTH)
        ld l,a
        pop af
        ld (hl),a
        cp 10
        jr z,SAVE_CHAR_DONE
        inc l
        jr z,SAVE_LONG_LINE
        ld a,l
        ld (SAVE_LENGTH),a
SAVE_CHAR_DONE:
        pop hl
        ret

SAVE_LONG_LINE:
        call SAVE_LOCATION
        ld a,255
        call EXTERR
        defm "Text source line too long"
        defb 0
SAVE_BAD_CHAR:
        call SAVE_LOCATION
        ld a,255
        call EXTERR
        defm "Bad text source character"
        defb 0

SAVE_BAD_LINE:
        call SAVE_LOCATION
        ld a,255
        call EXTERR
        defm "Cannot export text source"
        defb 0
SAVE_LOCATION:
        call Z_SAVE_CLOSE
        call TELL
        defm "Program line "
        defb 0
        ld hl,(SAVE_NUMBER)
        call PBCDL
        jp CRLF

; Called before BASIC reports errors or transfers control to ON ERROR.
; A failed close leaves ownership in the existing file table.
Z_SAVE_CLOSE:
        ld a,(SAVE_CHANNEL)
        or a
        ret z
        ld h,a
        xor a
        ld (SAVE_CHANNEL),a
        jp FILE_CLOSE

SAVE_PREVIOUS: defw 0
SAVE_NUMBER: defw 0
SAVE_CHANNEL: defb 0
SAVE_LENGTH: defb 0
SAVE_LIST_OPTIONS: defb 1         ; one space after the number, no indentation
