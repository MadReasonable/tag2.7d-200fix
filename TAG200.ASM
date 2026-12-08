; TAG200.ASM - fixes Runtime error 200 in TAG 2.6d to TAG 2.7d2.
;
; TAG's CRT unit measures the CPU when TAG starts: it counts how many passes
; of a busy loop fit in one 55 ms timer tick, and divides that count by 55
; to get the passes per millisecond that Delay() uses.  The division is a
; 16-bit DIV, so on a CPU that makes 55 * 65,536 or more passes per tick the
; quotient does not fit in AX, the CPU raises interrupt 0, and Turbo
; Pascal's run-time library stops TAG with Runtime error 200.
;
; The busy loop runs its inner loop BX times per pass, and loads BX from the
; immediate of a MOV BX,4.  A larger immediate, the busy count, makes each
; pass slower, so fewer passes fit in a tick.  TAG200 fixes TAG in one of
; three ways:
;
;   TAG200 /patch TAG.EXE     writes the patch into TAG.EXE
;   TAG200 /unpatch TAG.EXE   writes TAG's original bytes back
;   TAG200 /tsr               stays resident and sets the busy count in
;                             memory each time TAG starts
;
; /patch replaces TAG's calibration with one that raises the busy count
; itself until the count fits: if the count of 65,536-pass rounds in DX is
; 55 or more, the new calibration adds DX to the busy count and measures
; again.  TAG.EXE then runs on any CPU, because the calibration runs each
; time TAG starts.  The new calibration is 45 bytes, the same size as TAG's,
; and jumps to an 8-byte tail.  On a CPU slow enough for TAG's own
; calibration, the new one stores the same value TAG's does.
;
; The tail goes in one of two places in TAG's CRT code segment, where TAG
; never runs code:
;
;   - the zero bytes of padding at the end of the segment, in the builds
;     that have at least 8 of them: 2.6e, 2.7b, 2.7c, 2.7d, 2.7d1, 2.7d2;
;   - otherwise the first 8 bytes of a 35-byte branch that runs only if a
;     Borland Pascal program runs in protected mode, 616h bytes before the
;     calibration: 2.6d, 2.6f, 2.7.  TAG.EXE is a real-mode program, the
;     flag that selects the branch is 0 in TAG.EXE, and no code in TAG.EXE
;     changes it, so the JE before the branch always jumps over it.
;
; /tsr leaves TAG's calibration as it is and changes only the busy count.
; Before TAG's calibration runs, TAG200 runs its own copy of the busy loop
; with the busy count 4, for three ticks, and takes the most rounds of
; 65,536 passes in one tick, R.  TAG200 then writes the busy count
; 4 * (R * 65,536 / 55) / 4,096 = 64 * R / 55, rounded up, into TAG's
; MOV BX,4, so that TAG makes about 4,096 passes per millisecond: 1/16 of
; the most that TAG's division allows.  Delay() then runs at most 1 pass in
; 4,096 short, 0.25 ms per second.  This works because the time of one pass
; is almost in proportion to the busy count.  TAG200 only raises the busy
; count: if the new busy count is 4 or less, TAG200 writes nothing.
;
; A table lists, for each TAG build, where the calibration and the tail are
; and the addresses that the calibration uses; see "The builds" below.
; /patch and /unpatch use the calibration's offset in TAG.EXE.  /tsr uses
; the calibration's distance below the code segment of Turbo Pascal's
; System unit, which is the caller of the INT 21h that TAG200 hooks, and
; finds the busy loop from the calibration's call.
;
; Errorlevels: 0 done; 1 the command line is wrong; 2 nothing to do (the
; file is already in that state, or the TSR is already installed); 3 the
; file is not a TAG build in the table; 4 a DOS error.
;
; The program uses only 8086 instructions and DOS 2 functions.
; Assemble with NASM:  nasm -f bin -o TAG200.COM TAG200.ASM

        cpu     8086
        org     100h

; ---------------------------------------------------------------------------
; TAG's CRT code.  The templates below are assembled with the offsets and
; addresses of TAG 2.7b to 2.7d2; fill() writes each build's own values into
; the fields that differ.

CRT_LOOP        equ     06F0h           ; the busy loop: mov bx,4 / dec bx / jne / cmp / loope / ret
CRT_BUSYCOUNT   equ     CRT_LOOP + 1    ; the immediate of mov bx,4
CRT_CAL         equ     0DAAh           ; the calibration
CRT_TAIL        equ     1458h           ; the padding
DS_SEG0040      equ     161Dh           ; the word 0040h, the BIOS data segment
DS_DELAYCNT     equ     0E4F6h          ; the passes per millisecond that Delay() uses

CAL_LEN         equ     45
TAIL_LEN        equ     8

; /tsr's busy count is BUSY_MUL * R / 55, rounded up, where R is the rounds
; of 65,536 passes per tick at the busy count 4, so that TAG makes about
; TARGET_PPMS passes per millisecond.  From MAX_ROUNDS rounds on, the busy
; count does not fit in 16 bits, and /tsr writes 65,535.
TARGET_PPMS     equ     4096
BUSY_MUL        equ     4 * 65536 / TARGET_PPMS
MAX_ROUNDS      equ     56320
%if (BUSY_MUL * (MAX_ROUNDS - 1) + 54) / 55 > 0FFFFh || (BUSY_MUL * MAX_ROUNDS + 54) / 55 <= 0FFFFh
%error MAX_ROUNDS is not the first count of rounds whose busy count is over 65,535
%endif

; The TSR's installation check: INT 21h with AX = CHECK_AX returns AL = FFh
; if TAG200 is resident.  DOS does not use function D2h, and returns AL = 0.
CHECK_AX        equ     0D200h

; Turbo Pascal's System unit saves 19 interrupt vectors when a program
; starts, with INT 21h function 35h in a loop whose INT 21h returns to
; offset 005Ah of System's code segment.  The first vector it saves is 00h.
SYS_SAVEINT_RET equ     005Ah

; The resident part runs at offset 5Ch of the PSP, over the two FCBs and
; the command line, which DOS does not use after the program starts.
RES_ORG         equ     5Ch

; R() converts the address of a label in the resident part to the address
; of that label in the loaded .COM file, before the resident part moves.
%define R(label) ((label) - res_start + section.resident.start)

        section .text

start:  jmp     main

; ===========================================================================
; The resident part.  /tsr copies it to RES_ORG and keeps only it in memory.

        section resident follows=.text vstart=RES_ORG

res_start:

; The INT 21h handler.  It answers the installation check, and on System's
; first call of function 35h it looks for TAG's calibration at each build's
; distance below System's code segment.  Where the calibration's bytes and
; the busy loop that it calls match TAG's, it sets the busy count.
int21:
        cmp     ax,CHECK_AX
        je      .check
        cmp     ax,3500h                ; function 35h for vector 00h
        je      .getvec0
        jmp     far [cs:old21]

.check:
        mov     al,0FFh
        iret

.getvec0:
        push    bp
        mov     bp,sp
        cmp     word [bp+2],SYS_SAVEINT_RET     ; the caller's return offset
        jne     .notsys
        pushf
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    ds
        push    es
        cld
        push    cs
        pop     ds
        mov     si,sysdist

.build:
        ; Point ES:BX at the calibration, with BX at least 1000h so that the
        ; busy loop, up to 6BAh bytes lower, has the same segment.
        mov     dx,[si]
        mov     ax,dx
        add     ax,0Fh
        and     al,0F0h                 ; AX = the distance rounded up to a paragraph
        mov     bx,ax
        sub     bx,dx                   ; BX = what the rounding added
        add     bx,1000h
        mov     cl,4
        shr     ax,cl
        add     ax,100h                 ; the 1000h added to BX, in paragraphs
        mov     dx,[bp+4]               ; System's code segment
        sub     dx,ax
        mov     es,dx

        ; Compare the calibration with orig45, except the address of
        ; Seg0040, the call's displacement and the address of the passes
        ; per millisecond, which differ between builds.
        push    si
        lea     di,[bx+3]
        mov     si,orig45+3
        mov     cx,ORIG_CALL - 3
        repe    cmpsb
        jne     .next
        mov     ax,[es:di]              ; the call's displacement
        add     si,2
        add     di,2
        mov     cx,ORIG_DELAYCNT - (ORIG_CALL + 2)
        repe    cmpsb
        jne     .next
        cmp     byte [es:bx+CAL_LEN-1],0CBh     ; retf
        jne     .next

        ; Compare the code that the call reaches with busyloop.
        lea     di,[bx+ORIG_CALL+2]
        add     di,ax
        mov     si,busyloop
        mov     cx,LOOP_LEN
        repe    cmpsb
        je      .found

.next:
        pop     si
        add     si,2
        cmp     si,sysdist_end
        jb      .build
        jmp     short .done

.found:
        pop     si
        sub     di,LOOP_LEN - 1         ; ES:DI = TAG's busy count
        push    es
        push    di
        sti                             ; the timer tick has to advance
        call    measure                 ; DX = the rounds of 65,536 passes per tick
        pop     di
        pop     es
        mov     ax,0FFFFh               ; the largest busy count
        cmp     dx,MAX_ROUNDS
        jae     .write
        mov     ax,BUSY_MUL
        mul     dx
        add     ax,55 - 1               ; round up
        adc     dx,0
        mov     bx,55
        div     bx                      ; AX = BUSY_MUL * rounds / 55
        cmp     ax,4
        jbe     .done                   ; only raise TAG's busy count
.write: stosw

.done:
        pop     es
        pop     ds
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        popf
.notsys:
        pop     bp
        jmp     far [cs:old21]

; Returns in DX:AX the most passes of busyloop in one timer tick, of three
; ticks in a row.  It counts the passes as TAG's calibration does: DX
; rounds of 65,536 passes, and what is left of the last round.
measure:
        xor     ax,ax
        mov     [best],ax
        mov     [best+2],ax
        mov     ax,40h
        mov     es,ax
        mov     di,6Ch                  ; ES:DI = the BIOS tick count
        mov     al,[es:di]
.wait:  cmp     al,[es:di]              ; wait for the next tick
        je      .wait
        mov     si,3
.tick:  mov     al,[es:di]              ; the tick count now
        xor     dx,dx
        mov     cx,0FFFFh
.round: call    busyloop
        jne     .end                    ; the tick count changed
        inc     dx
        jmp     short .round            ; CX = 0, which LOOPE takes as 65,536
.end:   not     cx                      ; CX = 65535 - CX
        cmp     dx,[best+2]
        jb      .next
        ja      .keep
        cmp     cx,[best]
        jbe     .next
.keep:  mov     [best],cx
        mov     [best+2],dx
.next:  dec     si
        jne     .tick
        mov     ax,[best]
        mov     dx,[best+2]
        ret

; A copy of TAG's busy loop, with TAG's busy count 4.  The handler compares
; it with TAG's busy loop, and measure() runs it.
busyloop:
        mov     bx,4
.inner: dec     bx
        jne     .inner
        cmp     al,[es:di]
        loope   busyloop
        ret
LOOP_LEN        equ     $ - busyloop

old21:          dd      0               ; the INT 21h vector before TAG200
best:           dd      0               ; the most passes per tick so far

; TAG's calibration, assembled at CRT offset 0DAAh.  It counts in DX the
; rounds of 65,536 passes of the busy loop that fit in one timer tick, and
; in CX what is left of the last round, then stores (DX:(65535 - CX)) / 55.
; /unpatch writes it back into TAG.EXE, and /tsr compares TAG's calibration
; with it.
orig45:
.seg0040:
        mov     ax,[DS_SEG0040]
        mov     es,ax
        mov     di,006Ch                ; ES:DI = the BIOS tick count
        mov     al,[es:di]
        sti
.wait:  cmp     al,[es:di]              ; wait for the next tick
        je      .wait
        db      33h, 0D2h               ; xor dx,dx, in the encoding TAG has
        mov     al,[es:di]
        mov     cx,0FFFFh
.round: db      0E8h                    ; call CRT_LOOP
        dw      CRT_LOOP - (CRT_CAL + ($ + 2 - orig45))
        jne     .end                    ; the tick count changed
        inc     dx
        jmp     short .round            ; CX = 0, which LOOPE takes as 65,536
.end:   mov     ax,55
        xchg    ax,cx
        not     ax
        div     cx                      ; overflows if DX >= 55
.delaycnt:
        mov     [DS_DELAYCNT],ax
        retf
%if $ - orig45 != CAL_LEN
%error the original calibration is not 45 bytes
%endif

ORIG_SEG0040    equ     orig45.seg0040 + 1 - orig45
ORIG_CALL       equ     orig45.round + 1 - orig45
ORIG_DELAYCNT   equ     orig45.delaycnt + 1 - orig45

; For each build, System's code segment minus the calibration, in bytes.
sysdist:
        dw      132Fh                   ; 2.6d
        dw      133Bh                   ; 2.6e
        dw      136Bh                   ; 2.6f
        dw      1372h                   ; 2.7
        dw      1356h                   ; 2.7b, 2.7c, 2.7d, 2.7d1, 2.7d2
sysdist_end:

res_end:

; ===========================================================================
; The part that runs once.

        section main follows=resident

; ---------------------------------------------------------------------------
; The patch that /patch writes.

; The patched calibration, assembled at CRT offset 0DAAh.
pat45:
.start: mov     ax,[DS_SEG0040]         ; 0040h, so AH = 0
        mov     es,ax
        mov     di,006Ch                ; ES:DI = the BIOS tick count
        sti
.meas:  mov     al,[es:di]              ; the tick count now
        mov     cx,0FFFFh
        mov     dx,cx                   ; the next instruction makes DX 0
.round: inc     dx                      ; one more round of 65,536 passes
.call:  db      0E8h                    ; call CRT_LOOP: returns at CX = 0
        dw      CRT_LOOP - (CRT_CAL + ($ + 2 - pat45)) ; or when the tick changes
        je      .round                  ; CX = 0 and the tick count is unchanged
        sub     ah,1                    ; carry only if AH was 0: the first measurement
        jb      .meas                   ; discard it, and measure from this tick
        mov     bl,55                   ; CRT_LOOP returns with BX = 0, so BX = 55
        cmp     dx,bx
        jb      .fits                   ; DX < 55: the divide cannot overflow
.busy:  add     [cs:CRT_BUSYCOUNT],dx   ; make each pass slower
        jmp     short .start
.fits:  xchg    cx,ax                   ; AX = what is left of the last round
.jmp:   db      0E9h                    ; jmp CRT_TAIL
        dw      CRT_TAIL - (CRT_CAL + ($ + 2 - pat45))
%if $ - pat45 != CAL_LEN
%error the patched calibration is not 45 bytes
%endif

PAT_SEG0040     equ     1
PAT_CALL        equ     pat45.call + 1 - pat45
PAT_BUSYCOUNT   equ     pat45.busy + 3 - pat45  ; after the 2Eh prefix, the opcode and the ModR/M byte
PAT_JMP         equ     pat45.jmp + 1 - pat45

; The tail, assembled at CRT offset 1458h.
tail8:
        not     ax                      ; AX = 65535 - CX
        div     bx                      ; DX:AX / 55
.delaycnt:
        mov     [DS_DELAYCNT],ax
        retf
%if $ - tail8 != TAIL_LEN
%error the tail is not 8 bytes
%endif

TAIL_DELAYCNT   equ     tail8.delaycnt + 1 - tail8

; The tail's place before the patch: 8 zero bytes of padding, or the first
; 8 bytes of the protected-mode branch.
zero8:  times TAIL_LEN db 0
branch8:
        db      8Bh, 0D1h               ; mov dx,cx
        db      33h, 0C9h               ; xor cx,cx
        db      0D1h, 0E2h              ; shl dx,1
        db      0D1h, 0D1h              ; rcl cx,1

; Writes the values of the build that SI points to into the fields of
; orig45, pat45 and tail8.
fill:
        mov     ax,[si+B_SEG0040]
        mov     [R(orig45)+ORIG_SEG0040],ax
        mov     [pat45+PAT_SEG0040],ax
        mov     ax,[si+B_DELAYCNT]
        mov     [R(orig45)+ORIG_DELAYCNT],ax
        mov     [tail8+TAIL_DELAYCNT],ax
        mov     ax,[si+B_ORIGCALL]
        mov     [R(orig45)+ORIG_CALL],ax
        mov     ax,[si+B_PATCALL]
        mov     [pat45+PAT_CALL],ax
        mov     ax,[si+B_BUSYCOUNT]
        mov     [pat45+PAT_BUSYCOUNT],ax
        mov     ax,[si+B_JMP]
        mov     [pat45+PAT_JMP],ax
        ret

; ---------------------------------------------------------------------------
; The builds.  Each entry has, for one layout of TAG's CRT code:

B_TAILREL       equ     0               ; the tail minus the calibration, in bytes
B_ORIGTAIL      equ     2               ; zero8 or branch8
B_SEG0040       equ     4               ; the address of Seg0040 in TAG's data segment
B_DELAYCNT      equ     6               ; the address of the passes per millisecond
B_ORIGCALL      equ     8               ; the displacement of the original calibration's call
B_PATCALL       equ     10              ; the displacement of the patched calibration's call
B_BUSYCOUNT     equ     12              ; the CRT offset of the busy count
B_JMP           equ     14              ; the displacement of the patched calibration's jump to the tail
B_LEN           equ     16

; build cal, busycount, tail, origtail, seg0040, delaycnt
; cal, busycount and tail are CRT offsets.  The original call ends at the
; calibration + 1Ch, the patched call at + 15h, and the jump at + 2Dh; the
; busy loop starts 1 byte before the busy count.
%macro build 6
        dw      %3 - %1
        dw      %4
        dw      %5
        dw      %6
        dw      (%2 - 1) - (%1 + 1Ch)
        dw      (%2 - 1) - (%1 + 15h)
        dw      %2
        dw      %3 - (%1 + 2Dh)
%endmacro

b26d:   build   0BD1h, 0536h, 05BBh, branch8, 125Fh, 0F70Eh   ; 2.6d
b26e:   build   0BD5h, 053Ah, 1261h, zero8,   125Fh, 0F718h   ; 2.6e
b26f:   build   0BD5h, 053Ah, 05BFh, branch8, 1261h, 0FB3Ch   ; 2.6f
b27:    build   0D7Eh, 06E3h, 0768h, branch8, 1619h, 0F488h   ; 2.7
b27b:   build   0DAAh, 06F1h, 1458h, zero8,   161Dh, 0E4F6h   ; 2.7b, 2.7c, 2.7d, 2.7d1, 2.7d2

; ---------------------------------------------------------------------------
; Reads the option and the file name from the command line.

main:
        cld
        mov     si,81h                  ; the command line
        call    skipblanks
        lodsb
        cmp     al,'/'
        je      .option
        cmp     al,'-'
        jne     usage

        ; Read the option into optbuf in upper case.
.option:
        mov     di,optbuf
        mov     cx,optbuf_len
.optchar:
        lodsb
        call    isdelim
        je      .optend
        cmp     al,'a'
        jb      .store
        cmp     al,'z'
        ja      .store
        sub     al,'a' - 'A'
.store: stosb
        loop    .optchar
        jmp     usage                   ; longer than any option
.optend:
        dec     si                      ; SI = the delimiter
        xor     al,al
        stosb

        mov     di,opt_tsr
        call    optis
        je      dotsr
        mov     byte [mode],MODE_PATCH
        mov     di,opt_patch
        call    optis
        je      .filename
        mov     byte [mode],MODE_UNPATCH
        mov     di,opt_unpatch
        call    optis
        jne     usage

        ; Make the file name an ASCIIZ string in the command line.
.filename:
        call    skipblanks
        mov     [fname],si
.namechar:
        lodsb
        call    isdelim
        jne     .namechar
        mov     byte [si-1],0
        mov     si,[fname]
        cmp     byte [si],0
        je      usage
        jmp     dofile

; ---------------------------------------------------------------------------
; /patch and /unpatch.

MODE_PATCH      equ     0
MODE_UNPATCH    equ     1

; The bytes the file has, after classify: 0 original; 1 only the tail
; written, which TAG runs as the original; 3 patched.
STATE_ORIG      equ     0
STATE_TAIL      equ     1
STATE_PATCHED   equ     3

dofile:
        mov     word [vername],0

        mov     word [errop],msg_opening
        mov     ax,3D02h                ; open for reading and writing
        mov     dx,[fname]
        int     21h
        jc      doserror
        mov     [handle],ax

        mov     word [errop],msg_reading
        mov     ax,5700h                ; get the file's date and time
        mov     bx,[handle]
        int     21h
        jc      doserror
        mov     [ftime],cx
        mov     [fdate],dx

        ; Try each entry of the file table until the bytes at the
        ; calibration and at the tail match.
        mov     word [fileptr],files
.entry:
        mov     si,[fileptr]
        cmp     si,files_end
        jne     .read
        mov     dx,msg_nottag
        mov     al,3
        jmp     filemsg
.read:
        add     word [fileptr],F_LEN
        mov     ax,[si+F_CALOFS]
        mov     [calofs],ax
        mov     ax,[si+F_CALOFS+2]
        mov     [calofs+2],ax
        mov     si,[si+F_BUILD]
        mov     [curbuild],si
        call    fill
        mov     ax,[si+B_TAILREL]       ; the tail's file offset
        cwd
        add     ax,[calofs]
        adc     dx,[calofs+2]
        mov     [tailofs],ax
        mov     [tailofs+2],dx

        mov     si,calofs
        mov     dx,buf45
        mov     cx,CAL_LEN
        mov     ah,3Fh
        call    fileio
        jc      doserror
        jne     .entry                  ; the file is too short
        mov     si,tailofs
        mov     dx,buf8
        mov     cx,TAIL_LEN
        mov     ah,3Fh
        call    fileio
        jc      doserror
        jne     .entry
        call    classify
        jne     .entry

        mov     si,[fileptr]
        mov     ax,[si-F_LEN+F_NAME]
        mov     [vername],ax
        mov     word [errop],msg_writing
        cmp     byte [mode],MODE_UNPATCH
        je      .unpatch

        cmp     bl,STATE_PATCHED
        mov     dx,msg_already_patched
        je      .nothing
        ; The tail first, so that a file left between the two writes has
        ; the original calibration, and runs as TAG.EXE does.
        mov     si,tailofs
        mov     dx,tail8
        mov     cx,TAIL_LEN
        call    write
        mov     si,calofs
        mov     dx,pat45
        mov     cx,CAL_LEN
        call    write
        mov     dx,msg_patched
        jmp     short .finish

.unpatch:
        cmp     bl,STATE_ORIG
        mov     dx,msg_already_orig
        je      .nothing
        ; The calibration first, for the same reason as in /patch.
        mov     si,calofs
        mov     dx,R(orig45)
        mov     cx,CAL_LEN
        call    write
        mov     si,[curbuild]
        mov     dx,[si+B_ORIGTAIL]
        mov     si,tailofs
        mov     cx,TAIL_LEN
        call    write
        mov     dx,msg_unpatched

.finish:
        ; Set the date and time back, so that the file keeps TAG's release
        ; date; DOS would otherwise set them to now when it closes the file.
        push    dx
        mov     ax,5701h
        mov     bx,[handle]
        mov     cx,[ftime]
        mov     dx,[fdate]
        int     21h
        jc      doserror
        mov     ah,3Eh                  ; close
        mov     bx,[handle]
        int     21h
        jc      doserror
        pop     dx
        mov     al,0
        jmp     short filemsg

.nothing:
        mov     al,2
        ; fall through to filemsg

; Prints the file name, the TAG version if the file matched one, and the
; '$'-terminated message at DX, and exits with errorlevel AL.  DOS closes
; the file at exit.
filemsg:
        push    ax
        push    dx
        mov     si,[fname]
        call    printz
        cmp     word [vername],0
        je      .msg
        mov     dx,msg_tag
        call    print
        mov     dx,[vername]
        call    print
        mov     dx,msg_close
        call    print
.msg:   pop     dx
        call    print
        pop     ax
        jmp     exit

; Prints "<file>: DOS error <AX> while <errop>." and exits with errorlevel 4.
doserror:
        push    ax
        mov     si,[fname]
        call    printz
        mov     dx,msg_doserror
        call    print
        pop     ax
        call    printdec
        mov     dx,msg_while
        call    print
        mov     dx,[errop]
        call    print
        mov     al,4
        jmp     exit

; Writes CX bytes from DX at the file offset that SI points to.  Jumps to
; doserror if DOS reports an error or writes fewer bytes.
write:
        mov     ah,40h
        call    fileio
        jc      doserror
        je      .ok
        mov     ax,1Dh                  ; DOS's code for a write fault
        jmp     doserror
.ok:    ret

; Seeks to the 32-bit file offset that SI points to, then calls DOS
; function AH with CX bytes at DX.  Returns CF = 1 with the DOS error in
; AX, or CF = 0 and ZF = 1 if DOS read or wrote all CX bytes.
fileio:
        push    ax
        push    cx
        push    dx
        mov     dx,[si]
        mov     cx,[si+2]
        mov     bx,[handle]
        mov     ax,4200h
        int     21h
        pop     dx                      ; POP keeps the flags
        pop     cx
        jc      .seekerr
        pop     ax
        push    cx
        int     21h
        pop     cx
        jc      .ret
        cmp     ax,cx
        clc                             ; CMP sets CF if AX < CX: a short read is not an error
.ret:   ret
.seekerr:
        pop     bx                      ; drop AH, keep the error in AX
        ret

; Compares buf45 and buf8 with the original and patched bytes of the build
; that fill() last wrote into the templates.  Returns ZF = 1 and
; BL = STATE_ORIG, STATE_TAIL or STATE_PATCHED, or ZF = 0 if the bytes are
; none of those.
classify:
        mov     bl,STATE_ORIG
        mov     si,buf45
        mov     di,R(orig45)
        mov     cx,CAL_LEN
        repe    cmpsb
        je      .tail
        mov     bl,STATE_PATCHED - 1
        mov     si,buf45
        mov     di,pat45
        mov     cx,CAL_LEN
        repe    cmpsb
        jne     .ret
.tail:
        mov     si,[curbuild]
        mov     di,[si+B_ORIGTAIL]
        mov     si,buf8
        mov     cx,TAIL_LEN
        repe    cmpsb
        je      .valid
        inc     bl
        mov     si,buf8
        mov     di,tail8
        mov     cx,TAIL_LEN
        repe    cmpsb
        jne     .ret
.valid:
        cmp     bl,STATE_PATCHED - 1    ; a patched calibration with the tail's original bytes
        jne     .ok
        or      bl,bl                   ; ZF = 0: TAG would jump into the wrong code
        ret
.ok:    cmp     al,al                   ; ZF = 1
.ret:   ret

; ---------------------------------------------------------------------------
; /tsr.

dotsr:
        mov     ax,CHECK_AX
        int     21h
        cmp     al,0FFh
        jne     .install
        mov     dx,msg_resident
        mov     al,2
        jmp     short printexit

.install:
        mov     ax,3521h
        int     21h
        mov     [R(old21)],bx
        mov     [R(old21)+2],es

        mov     dx,msg_installed
        call    print

        ; Free the copy of the environment, which the TSR does not use.
        mov     es,[2Ch]
        mov     ah,49h
        int     21h
        mov     word [2Ch],0

        ; Move the resident part down to RES_ORG.  The move runs forward
        ; and the target is below the source, so it does not overwrite
        ; bytes before it copies them, and it ends below main.
        push    cs
        pop     es
        mov     si,section.resident.start
        mov     di,RES_ORG
        mov     cx,res_end - res_start
        rep     movsb

        mov     ax,2521h
        mov     dx,int21
        int     21h

        mov     dx,(RES_ORG + res_end - res_start + 15) / 16 ; paragraphs from the PSP's start
        mov     ax,3100h                ; stay resident, errorlevel 0
        int     21h

; ---------------------------------------------------------------------------
; The command line and output.

usage:
        mov     dx,msg_usage
        mov     al,1
printexit:
        push    ax
        call    print
        pop     ax
exit:
        mov     ah,4Ch
        int     21h

; Advances SI past spaces and tabs.
skipblanks:
        lodsb
        cmp     al,' '
        je      skipblanks
        cmp     al,9
        je      skipblanks
        dec     si
        ret

; ZF = 1 if AL ends a word on the command line: a space, a tab, or CR.
isdelim:
        cmp     al,' '
        je      .ret
        cmp     al,9
        je      .ret
        cmp     al,0Dh
.ret:   ret

; ZF = 1 if optbuf is the ASCIIZ string at DI.
optis:
        push    si
        mov     si,optbuf
.next:  lodsb
        scasb
        jne     .ret
        or      al,al
        jne     .next
.ret:   pop     si
        ret

; Prints the '$'-terminated string at DX.
print:
        mov     ah,9
        int     21h
        ret

; Prints the ASCIIZ string at SI.
printz:
        lodsb
        or      al,al
        je      .ret
        mov     dl,al
        mov     ah,2
        int     21h
        jmp     short printz
.ret:   ret

; Prints AX in decimal.
printdec:
        mov     bx,10
        xor     cx,cx
.div:   xor     dx,dx
        div     bx
        push    dx
        inc     cx
        or      ax,ax
        jne     .div
.digit: pop     dx
        add     dl,'0'
        mov     ah,2
        int     21h
        loop    .digit
        ret

; ---------------------------------------------------------------------------
; Data.

; The file table: for each TAG.EXE, the calibration's file offset, its
; entry in the builds table, and its version.  2.7b and 2.7c have the
; calibration at the same offset, so one entry covers both.
F_CALOFS        equ     0
F_BUILD         equ     4
F_NAME          equ     6
F_LEN           equ     8

files:
        dd      1DF31h
        dw      b26d, name26d
        dd      1E085h
        dw      b26e, name26e
        dd      1DC15h
        dw      b26f, name26f
        dd      1FDAEh
        dw      b27, name27
        dd      2034Ah
        dw      b27b, name27bc
        dd      204CAh
        dw      b27b, name27d
        dd      1F44Ah
        dw      b27b, name27d1
        dd      1F45Ah
        dw      b27b, name27d2
files_end:

name26d:        db      '2.6d$'
name26e:        db      '2.6e$'
name26f:        db      '2.6f$'
name27:         db      '2.7$'
name27bc:       db      '2.7b or 2.7c$'
name27d:        db      '2.7d$'
name27d1:       db      '2.7d1$'
name27d2:       db      '2.7d2$'

opt_patch:      db      'PATCH', 0
opt_unpatch:    db      'UNPATCH', 0
opt_tsr:        db      'TSR', 0

msg_usage:
        db      'TAG200 fixes Runtime error 200 in TAG 2.6d to 2.7d2 on fast CPUs.', 13, 10
        db      13, 10
        db      '  TAG200 /tsr               stays resident and fixes TAG in memory each time it starts', 13, 10
        db      '  TAG200 /patch TAG.EXE     writes the fix into TAG.EXE', 13, 10
        db      '  TAG200 /unpatch TAG.EXE   writes the original bytes back into TAG.EXE', 13, 10, '$'
msg_tag:                db      ' (TAG $'
msg_close:              db      ')$'
msg_patched:            db      ': patched.', 13, 10, '$'
msg_unpatched:          db      ': original bytes restored.', 13, 10, '$'
msg_already_patched:    db      ': already patched; nothing to do.', 13, 10, '$'
msg_already_orig:       db      ': already has the original bytes; nothing to do.', 13, 10, '$'
msg_nottag:             db      ' is not a TAG.EXE that TAG200 knows (2.6d to 2.7d2): its bytes at the calibration and the tail do not match.', 13, 10, '$'
msg_doserror:           db      ': DOS error $'
msg_while:              db      ' while $'
msg_opening:            db      'opening the file.', 13, 10, '$'
msg_reading:            db      'reading the file.', 13, 10, '$'
msg_writing:            db      'writing the file.', 13, 10, '$'
msg_installed:          db      'TAG200 installed: it patches TAG 2.6d to 2.7d2 in memory each time they start.', 13, 10, '$'
msg_resident:           db      'TAG200 is already installed.', 13, 10, '$'

; Variables.  They follow the file's last byte, where DOS gives a .COM
; program the rest of its 64 KB segment.  DOS does not clear that memory,
; so main sets each variable before using it; vername is the exception,
; and dofile clears it.

        absolute $
optbuf_len      equ     8
optbuf:         resb    optbuf_len + 1
mode:           resb    1
fname:          resw    1
errop:          resw    1
handle:         resw    1
ftime:          resw    1
fdate:          resw    1
fileptr:        resw    1
curbuild:       resw    1
vername:        resw    1
calofs:         resd    1
tailofs:        resd    1
buf45:          resb    CAL_LEN
buf8:           resb    TAIL_LEN
