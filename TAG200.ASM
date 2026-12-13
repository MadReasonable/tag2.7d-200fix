; TAG200.ASM - fixes Runtime error 200 in TAG 2.6d to TAG 2.7d2, in the
; utilities those versions came with, and in programs built with Borland's
; Turbo Pascal 7 CRT unit.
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
; with the busy count 4, for six ticks, and takes the most rounds of
; 65,536 passes in one tick, R.  TAG200 then writes the busy count
; 4 * (R * 65,536 / 55) / 4,096 = 64 * R / 55, rounded up, into TAG's
; MOV BX,4, so that TAG makes about 4,096 passes per millisecond: 1/16 of
; the most that TAG's division allows.  Delay() then runs at most 1 pass in
; 4,096 short, 0.25 ms per second.  This works because the time of one pass
; is almost in proportion to the busy count.  TAG200 only raises the busy
; count: if the new busy count is 4 or less, TAG200 writes nothing.
;
; The six ticks are also a wait.  dosemu2's JIT runs a program about 30%
; slower for the first 3 to 5 ticks after the program starts, whatever code
; the program runs.  If TAG's calibration ran in those ticks, Delay() would
; use a value that is too low, and would end about 30% early.  After six
; ticks of measuring, TAG's calibration runs at the speed that TAG keeps,
; and the most passes of the six ticks is a count at that speed too.
;
; TAG's other programs that are built with the same CRT unit stop the same
; way, and TAG200 fixes them the same way.  /tsr fixes every program that
; has TAG's calibration and TAG's busy loop.  /patch fixes the programs in
; its tables, which besides TAG.EXE are the utilities that TAG 2.6d to
; 2.7d2 came with; in all of them the tail goes in the protected-mode
; branch, which is there, with its flag 0 and only read, as in TAG.EXE.
;
; A program built with Borland's own Turbo Pascal 7 CRT unit stops the
; same way; CONV26D.EXE, the conversion program to 2.6d, is one.  Borland's
; calibration and delay loop are other code, and its delay loop has no inner
; loop and no busy count.  /tsr fixes such a program too: it writes, over
; Borland's delay loop in the program's memory, a far call to a loop in
; TAG200's resident part that has an inner loop, with a busy count that
; /tsr measures for it.  Borland's calibration and Delay() both call the
; delay loop, so both then run the slower loop, and Delay() stays accurate.
; /tsr measures that loop for six ticks too.  /patch fixes only CONV26D.EXE
; of these programs, and in another way: see "CONV26D.EXE" below.
;
; For /patch and /unpatch, a table lists, for each file, the calibration's
; offset in the file, where the tail is, and the addresses that the
; calibration uses; see "The builds" below.  /tsr has no table: it searches
; the starting program's memory for the calibration, from the code segment
; of Turbo Pascal's System unit, which is the caller of the INT 21h that
; TAG200 hooks, down to the program's start, and finds the busy loop from
; the calibration's call.
;
; Errorlevels: 0 done; 1 the command line is wrong; 2 nothing to do (the
; file is already in that state, or the TSR is already installed); 3 the
; file is not in /patch's tables; 4 a DOS error.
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

; /tsr measures a loop for MEASURE_TICKS ticks in a row and takes the most
; passes in one tick.  dosemu2's JIT runs a program slower for its first 3
; to 5 ticks, so six ticks end after that, and the program's calibration
; then runs at the speed that the program keeps.
MEASURE_TICKS   equ     6

; For a program built with Borland's CRT unit, /tsr measures P, the passes
; of its own delay loop per tick at the busy count FAR_BUSY, and writes the
; busy count FAR_BUSY * (P / 55) / TARGET_PPMS = P / FAR_DIV, rounded up,
; for about TARGET_PPMS passes per millisecond.  A pass also has a part
; that the busy count does not slow, so the program makes more passes than
; that; the target is 1/16 of the most that Borland's division allows.
FAR_BUSY        equ     16
FAR_DIV         equ     55 * TARGET_PPMS / FAR_BUSY

; The TSR's installation check: INT 21h with AX = CHECK_AX returns AL = FFh
; if TAG200 is resident.  DOS does not use function D2h, and returns AL = 0.
CHECK_AX        equ     0D200h

; Turbo Pascal's System unit saves 19 interrupt vectors when a program
; starts, with INT 21h function 35h in a loop whose INT 21h returns to
; offset 005Ah of System's code segment.  The first vector it saves is 00h.
SYS_SAVEINT_RET equ     005Ah

; /tsr searches the program's memory in chunks of CHUNK_PARAS paragraphs,
; each addressed from offset 0 of its own segment, so that a calibration
; that starts in the chunk's last byte still ends inside the segment.
CHUNK_PARAS     equ     400h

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
; first call of function 35h it searches for TAG's calibration and then for
; Borland's, from System's code segment down to the program's start: a
; program's code is below System's, and its data is above.  Where the
; calibration's bytes and the loop that it calls match TAG's, it sets the
; busy count; where they match Borland's, it writes the stub over the
; delay loop.  It writes nowhere else, so bytes that match only in part
; change nothing.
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
        mov     ah,51h                  ; get the program's PSP in BX
        pushf
        call    far [old21]
        add     bx,10h                  ; the program starts after its PSP
        mov     [low],bx

        ; TAG's CRT unit: set the busy count in TAG's busy loop.
        mov     al,[orig45]
        mov     dx,istag
        call    find
        jne     .stock
        sub     di,LOOP_LEN - 1         ; ES:DI = TAG's busy count
        push    es
        push    di
        sti                             ; the timer tick has to advance
        mov     bx,ticktag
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
        jmp     short .done

        ; Borland's CRT unit: write the stub, with the busy count for
        ; farloop, over Borland's delay loop in the program.
.stock: mov     al,[stockcal]
        mov     dx,isstock
        call    find
        jne     .done
        sub     di,STKLOOP_LEN          ; ES:DI = the program's delay loop
        push    es
        push    di
        sti                             ; the timer tick has to advance
        mov     bx,tickfar
        call    measure                 ; DX:AX = the passes per tick
        pop     di
        pop     es
        add     ax,FAR_DIV - 1          ; round up
        adc     dx,0
        mov     cx,FAR_DIV
        cmp     dx,cx
        mov     bx,0FFFFh               ; the largest busy count
        jae     .set
        div     cx                      ; AX = the passes per tick / FAR_DIV
        mov     bx,ax
        cmp     ax,1
        jbe     .done                   ; Borland's own loop is slow enough
.set:   mov     si,stub
        mov     cx,STUB_LEN
        push    di
        rep     movsb
        pop     di
        mov     [es:di+stub.busy-stub],bx       ; only in the program's copy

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

; Searches the starting program's memory, from System's code segment at
; [bp+4] down to the program's start, for the byte AL at which the routine
; at DX returns ZF = 1.  The routine gets the byte's address in ES:BX.
; Returns ZF = 1 and the ES:DI that the routine returned, or ZF = 0.
find:
        mov     [first],al
        mov     [verify],dx
        mov     ax,[bp+4]
        mov     [top],ax

        ; The next chunk down: ES = its segment, CX = its bytes, DI = its
        ; last byte.
.chunk:
        mov     ax,[top]
        sub     ax,[low]
        jbe     .none                   ; searched down to the program's start
        cmp     ax,CHUNK_PARAS
        jbe     .size
        mov     ax,CHUNK_PARAS
.size:  sub     [top],ax
        mov     es,[top]
        mov     cl,4
        shl     ax,cl
        mov     cx,ax
        mov     di,ax
        dec     di

        ; Scan the chunk downward for the byte.
.scan:  jcxz    .chunk
        std
        mov     al,[first]
        repne   scasb
        cld                             ; CLD keeps the flags
        jne     .chunk
        push    cx                      ; the bytes of the chunk still to scan
        push    di
        push    es
        lea     bx,[di+1]               ; ES:BX = the byte found
        call    [verify]
        je      .found
        pop     es
        pop     di
        pop     cx
        jmp     short .scan
.found: add     sp,6                    ; drop the scan's ES, DI and CX
        cmp     al,al                   ; ZF = 1
        ret
.none:  or      sp,sp                   ; ZF = 0
        ret

; ZF = 1 if ES:BX is TAG's calibration and its call reaches TAG's busy
; loop; ES:DI is then the byte after the busy loop.
istag:
        ; Compare the calibration with orig45, except the address of
        ; Seg0040, the call's displacement and the address of the passes
        ; per millisecond, which differ between programs.
        lea     di,[bx+3]
        mov     si,orig45+3
        mov     cx,ORIG_CALL - 3
        repe    cmpsb
        jne     .ret
        mov     ax,[es:di]              ; the call's displacement
        add     si,2
        add     di,2
        mov     cx,ORIG_DELAYCNT - (ORIG_CALL + 2)
        repe    cmpsb
        jne     .ret
        cmp     byte [es:bx+CAL_LEN-1],0CBh     ; retf
        jne     .ret
        lea     di,[bx+ORIG_CALL+2]
        call    target
        jne     .ret
        mov     si,busyloop
        mov     cx,LOOP_LEN
        repe    cmpsb
.ret:   ret

; ZF = 1 if ES:BX is Borland's calibration and its call reaches Borland's
; delay loop; ES:DI is then the byte after the delay loop.
isstock:
        cmp     word [es:bx],068Eh      ; mov es,[...], then the address of Seg0040
        jne     .ret
        lea     di,[bx+4]
        mov     si,stockcal.a
        mov     cx,STK_A_LEN
        repe    cmpsb
        jne     .ret
        mov     ax,[es:di]              ; the call's displacement
        add     di,2
        mov     cx,STK_B_LEN
        repe    cmpsb
        jne     .ret
        sub     di,STK_B_LEN            ; the byte after the call
        call    target
        jne     .ret
        mov     si,stockloop
        mov     cx,STKLOOP_LEN
        repe    cmpsb
.ret:   ret

; Points ES:DI at the code that a near call reaches: DI is the offset after
; the call and AX is its displacement.  DI is below 4100h, so a call
; forward stays in ES's 64 KB.  A call backward can reach below ES:0000:
; then target() moves ES down, by 1000h paragraphs or, if ES is lower than
; that, to segment 0.  Returns ZF = 0 if the call would reach below
; address 0, which no call does.
target:
        or      ax,ax
        jns     .fwd
        add     di,ax
        jc      .ok                     ; at or above ES:0000
        mov     dx,es
        cmp     dx,1000h
        jae     .down
        mov     cl,4
        shl     dx,cl                   ; ES's address, which fits in 16 bits
        add     di,dx
        jnc     .bad
        xor     dx,dx
        jmp     short .seg
.down:  sub     dx,1000h                ; 64 KB lower, with the same DI
.seg:   mov     es,dx
        jmp     short .ok
.fwd:   add     di,ax
.ok:    cmp     al,al                   ; ZF = 1
        ret
.bad:   or      sp,sp                   ; ZF = 0
        ret

; Returns in DX:AX the most passes of a loop in one timer tick, of
; MEASURE_TICKS ticks in a row.  BX is the routine that runs the loop for one tick and
; returns its passes in DX:AX: ticktag or tickfar.  The routine's address
; and the most passes so far are on the stack, because the loops use BX.
measure:
        push    bp
        push    bx                      ; [bp+4] = the routine
        xor     ax,ax
        push    ax
        push    ax
        mov     bp,sp                   ; [bp] = the most passes so far
        mov     ax,40h
        mov     es,ax
        mov     di,6Ch                  ; ES:DI = the BIOS tick count
        mov     al,[es:di]
.wait:  cmp     al,[es:di]              ; wait for the next tick
        je      .wait
        mov     si,MEASURE_TICKS
.tick:  call    [bp+4]                 ; DX:AX = the passes in this tick
        cmp     dx,[bp+2]
        jb      .next
        ja      .keep
        cmp     ax,[bp]
        jbe     .next
.keep:  mov     [bp],ax
        mov     [bp+2],dx
.next:  dec     si
        jne     .tick
        pop     ax
        pop     dx
        pop     bx
        pop     bp
        ret

; Runs busyloop, at TAG's busy count 4, until the tick count at ES:DI
; changes.  It counts the passes as TAG's calibration does: DX rounds of
; 65,536 passes, and CX down from 65,535 in the last round.
ticktag:
        mov     al,[es:di]              ; the tick count now
        xor     dx,dx
        mov     cx,0FFFFh
.round: call    busyloop
        jne     .end                    ; the tick count changed
        inc     dx
        jmp     short .round            ; CX = 0, which LOOPE takes as 65,536
.end:   not     cx                      ; CX = 65535 - CX
        xchg    ax,cx                   ; AX = the passes of the last round
        ret

; Runs farloop, at the busy count FAR_BUSY, until the tick count at ES:DI
; changes.  It counts the passes as Borland's calibration does: DX:AX down
; from -1.
tickfar:
        mov     bl,[es:di]              ; the tick count now
        mov     ax,0FFFFh
        cwd                             ; DX:AX = -1
        mov     cx,FAR_BUSY
        push    cs
        call    farloop                 ; a far routine
        not     ax
        not     dx                      ; DX:AX = the passes
        ret

; The delay loop that a program built with Borland's CRT unit runs once
; /tsr has written stub into it: Borland's delay loop, with CX passes of an
; inner loop in each pass.  It counts DX:AX down by one per pass, and
; returns when DX:AX passes 0 or the tick count at ES:DI is no longer BL.
farloop:
        sub     ax,1
        sbb     dx,0
        jc      .ret
        push    cx
.busy:  loop    .busy
        pop     cx
        cmp     bl,[es:di]
        je      farloop
.ret:   retf

; The 11 bytes that /tsr writes over Borland's 14-byte delay loop.  The
; busy count is in the program's copy, so a program keeps its busy count
; while another program that it started gets a new one.
stub:
        push    cx
        db      0B9h                    ; mov cx, the busy count
.busy:  dw      0                       ; the handler writes it for each program
        db      9Ah                    ; call far farloop
        dw      farloop
.seg:   dw      0                       ; TAG200's segment, which dotsr writes
        pop     cx
        ret
STUB_LEN        equ     $ - stub

; Borland's calibration, without the address of Seg0040 and the call's
; displacement, which differ between programs, and up to the opcode of the
; instruction that stores the passes per millisecond.  It counts DX:AX down
; from -28 for one tick, and divides the passes by 55.
stockcal:
        db      8Eh, 06h                ; mov es,[Seg0040]
.a:     mov     di,006Ch                ; ES:DI = the BIOS tick count
        mov     bl,[es:di]
.wait:  cmp     bl,[es:di]              ; wait for the next tick
        je      .wait
        mov     bl,[es:di]
        mov     ax,-28
        cwd
        db      0E8h                    ; call the delay loop
.b:     not     ax
        not     dx
        mov     cx,55
        div     cx                      ; overflows if DX >= 55
        db      0A3h                    ; mov [DelayCnt],ax
.end:
STK_A_LEN       equ     stockcal.b - stockcal.a
STK_B_LEN       equ     stockcal.end - stockcal.b

; Borland's delay loop.
stockloop:
        db      2Dh, 01h, 00h           ; sub ax,1, in the encoding Borland's unit has
        sbb     dx,0
        jc      .ret
        cmp     bl,[es:di]
        je      stockloop
.ret:   ret
STKLOOP_LEN     equ     $ - stockloop
%if STKLOOP_LEN != 14 || STUB_LEN > STKLOOP_LEN
%error the stub does not fit in Borland's delay loop
%endif

; A copy of TAG's busy loop, with TAG's busy count 4.  The handler compares
; it with TAG's busy loop, and ticktag() runs it.
busyloop:
        mov     bx,4
.inner: dec     bx
        jne     .inner
        cmp     al,[es:di]
        loope   busyloop
        ret
LOOP_LEN        equ     $ - busyloop

old21:          dd      0               ; the INT 21h vector before TAG200
top:            dw      0               ; the segment the search has come down to
low:            dw      0               ; the segment where the program starts
verify:         dw      0               ; find()'s routine
first:          db      0               ; find()'s byte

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

; TAG's utilities.  Each has its own data segment, so each has its own
; entry even where the CRT offsets are the same.  None has 8 bytes of
; padding, so in all of them the tail goes in the protected-mode branch.
bstr6d: build   0B8Bh, 04F0h, 0575h, branch8, 4A1Fh, 0D286h   ; TAGSTR.EXE of 2.6d
bmcf6d: build   0B8Bh, 04F0h, 0575h, branch8, 007Bh, 70E4h    ; MCONFIG.EXE of 2.6d
bnlidx: build   0BD1h, 0536h, 05BBh, branch8, 008Fh, 8B3Eh    ; NLINDEX.EXE of 2.6d
bstr6f: build   0B8Fh, 04F4h, 0579h, branch8, 4BCDh, 0D4C0h   ; TAGSTR.EXE of 2.6f
bmcf6f: build   0B8Fh, 04F4h, 0579h, branch8, 007Bh, 70E4h    ; MCONFIG.EXE of 2.6f
bcnv6f: build   0B8Fh, 04F4h, 0579h, branch8, 010Dh, 7434h    ; CONV26F.EXE
bstr:   build   0B8Fh, 04F4h, 0579h, branch8, 4F93h, 0BDBEh   ; TAGSTR.EXE of 2.7
bmcfg:  build   0EE1h, 0846h, 08CBh, branch8, 008Bh, 1CC6h    ; MCONFIG.EXE of 2.7
bfrip:  build   0B8Fh, 04F4h, 0579h, branch8, 007Bh, 39E0h    ; FINDRIP.EXE of 2.7
binst:  build   0EE1h, 0846h, 08CBh, branch8, 008Bh, 03E0h    ; INSTALL.EXE of 2.7
bcnv27: build   0BD5h, 053Ah, 05BFh, branch8, 007Bh, 2096h    ; CONV27.EXE
breb7b: build   0B8Fh, 04F4h, 0579h, branch8, 005Bh, 04C0h    ; REBUILD.EXE of the 2.7b update
breb7c: build   0BBBh, 0502h, 05A5h, branch8, 005Fh, 04CEh    ; REBUILD.EXE of the 2.7c update

; ---------------------------------------------------------------------------
; CONV26D.EXE, the conversion program to 2.6d.  It is built with Borland's
; CRT unit, not TAG's, so it has no entry in the builds: /patch replaces the
; division of Borland's calibration with code that stores 65,535, the
; largest value, as the passes per millisecond.  Only Delay() reads that
; value, and CONV26D.EXE never calls Delay().

C26D_CALOFS     equ     0E41h           ; the calibration's file offset
C26D_DIV_LEN    equ     9

; CONV26D.EXE's calibration and the 6 bytes after it.
c26dcal:
        mov     es,[00BAh]              ; Seg0040
        mov     di,006Ch                ; ES:DI = the BIOS tick count
        mov     bl,[es:di]
.wait:  cmp     bl,[es:di]              ; wait for the next tick
        je      .wait
        mov     bl,[es:di]
        mov     ax,-28
        cwd
        db      0E8h                    ; call the delay loop
        dw      023Ch
.div:   not     ax
        not     dx
        mov     cx,55
        div     cx                      ; overflows if DX >= 55
        mov     [03AAh],ax              ; the passes per millisecond
        push    ds
        push    cs
        pop     ds
        mov     dx,0138h
C26D_LEN        equ     $ - c26dcal
C26D_DIV        equ     c26dcal.div - c26dcal
%if C26D_LEN > CAL_LEN || C26D_DIV + C26D_DIV_LEN + 9 != C26D_LEN
%error CONV26D.EXE's calibration is not the length that dofile reads
%endif

; The division's bytes after /patch.
c26dfix:
        mov     ax,0FFFFh
        times C26D_DIV_LEN - 3 nop
%if $ - c26dfix != C26D_DIV_LEN
%error the patched division is not 9 bytes
%endif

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
        jmp     .c26d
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
        jmp     .finish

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
        jmp     .finish

        ; No entry of the file table matches: compare the file with
        ; CONV26D.EXE's calibration, with the original or the patched
        ; bytes at the division.
.c26d:
        mov     word [calofs],C26D_CALOFS
        mov     word [calofs+2],0
        mov     si,calofs
        mov     dx,buf45
        mov     cx,C26D_LEN
        mov     ah,3Fh
        call    fileio
        jc      .doserror
        jne     .nottag                 ; the file is too short
        mov     si,buf45
        mov     di,c26dcal
        mov     cx,C26D_DIV
        repe    cmpsb
        jne     .nottag
        mov     bl,STATE_ORIG
        mov     cx,C26D_DIV_LEN
        repe    cmpsb
        je      .c26drest
        mov     bl,STATE_PATCHED
        mov     si,buf45 + C26D_DIV
        mov     di,c26dfix
        mov     cx,C26D_DIV_LEN
        repe    cmpsb
        jne     .nottag
.c26drest:
        mov     si,buf45 + C26D_DIV + C26D_DIV_LEN
        mov     di,c26dcal + C26D_DIV + C26D_DIV_LEN
        mov     cx,C26D_LEN - (C26D_DIV + C26D_DIV_LEN)
        repe    cmpsb
        jne     .nottag

        mov     word [vername],namecnv6d
        mov     word [errop],msg_writing
        add     word [calofs],C26D_DIV  ; the division's file offset
        mov     si,calofs
        mov     cx,C26D_DIV_LEN
        cmp     byte [mode],MODE_UNPATCH
        je      .c26dunpatch
        cmp     bl,STATE_PATCHED
        mov     dx,msg_already_patched
        je      .nothing
        mov     dx,c26dfix
        call    write
        mov     dx,msg_patched
        jmp     short .finish
.c26dunpatch:
        cmp     bl,STATE_ORIG
        mov     dx,msg_already_orig
        je      .nothing
        mov     dx,c26dcal + C26D_DIV
        call    write
        mov     dx,msg_unpatched
        jmp     short .finish

.nottag:
        mov     dx,msg_nottag
        mov     al,3
        jmp     filemsg
.doserror:
        jmp     doserror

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
        mov     [R(stub.seg)],cs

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

; The file table: for each file, the calibration's file offset, its entry
; in the builds table, and the program's name and version.  2.7b and 2.7c
; have the calibration at the same offset, so one entry covers both.  After
; TAG.EXE come the utilities that TAG 2.6d to 2.7d2 came with, each named
; with the version of the archive it is from: 2.6e's archive and the 2.7d,
; 2.7d1 and 2.7d2 updates have none of their own.  CONV26D.EXE, the
; conversion program to 2.6d, is not here: it is built with Borland's CRT
; unit, and dofile compares it with c26dcal after this table.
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
        dd      1D1Bh
        dw      bstr6d, namestr6d
        dd      24DBh
        dw      bmcf6d, namemcf6d
        dd      6E51h
        dw      bnlidx, namenlidx
        dd      20FFh
        dw      bstr6f, namestr6f
        dd      26CFh
        dw      bmcf6f, namemcf6f
        dd      2ABFh
        dw      bcnv6f, namecnv6f
        dd      216Fh
        dw      bstr, namestr
        dd      0AFB1h
        dw      bmcfg, namemcfg
        dd      2BBFh
        dw      bfrip, namefrip
        dd      0BBA1h
        dw      binst, nameinst
        dd      4385h
        dw      bcnv27, namecnv27
        dd      2A0Fh
        dw      breb7b, namereb7b
        dd      2C0Bh
        dw      breb7c, namereb7c
files_end:

name26d:        db      'TAG 2.6d$'
name26e:        db      'TAG 2.6e$'
name26f:        db      'TAG 2.6f$'
name27:         db      'TAG 2.7$'
name27bc:       db      'TAG 2.7b or 2.7c$'
name27d:        db      'TAG 2.7d$'
name27d1:       db      'TAG 2.7d1$'
name27d2:       db      'TAG 2.7d2$'
namestr6d:      db      'TAGSTR 2.6d$'
namemcf6d:      db      'MCONFIG 2.6d$'
namenlidx:      db      'NLINDEX 2.6d$'
namestr6f:      db      'TAGSTR 2.6f$'
namemcf6f:      db      'MCONFIG 2.6f$'
namecnv6d:      db      'CONV26D$'
namecnv6f:      db      'CONV26F$'
namestr:        db      'TAGSTR 2.7$'
namemcfg:       db      'MCONFIG 2.7$'
namefrip:       db      'FINDRIP 2.7$'
nameinst:       db      'INSTALL 2.7$'
namecnv27:      db      'CONV27$'
namereb7b:      db      'REBUILD 2.7b$'
namereb7c:      db      'REBUILD 2.7c$'

opt_patch:      db      'PATCH', 0
opt_unpatch:    db      'UNPATCH', 0
opt_tsr:        db      'TSR', 0

msg_usage:
        db      'TAG200 fixes Runtime error 200 in TAG 2.6d to 2.7d2 and its utilities on fast CPUs.', 13, 10
        db      13, 10
        db      '  TAG200 /tsr               stays resident and fixes each program in memory when it starts', 13, 10
        db      '  TAG200 /patch TAG.EXE     writes the fix into TAG.EXE', 13, 10
        db      '  TAG200 /unpatch TAG.EXE   writes the original bytes back into TAG.EXE', 13, 10
        db      13, 10
        db      '/patch and /unpatch also take the utilities that TAG 2.6d to 2.7d2 came with,', 13, 10
        db      'such as TAGSTR.EXE, MCONFIG.EXE, INSTALL.EXE and REBUILD.EXE.', 13, 10
        db      '/tsr also fixes other programs built with Turbo Pascal 7', "'", 's CRT unit.', 13, 10, '$'
msg_tag:                db      ' ($'
msg_close:              db      ')$'
msg_patched:            db      ': patched.', 13, 10, '$'
msg_unpatched:          db      ': original bytes restored.', 13, 10, '$'
msg_already_patched:    db      ': already patched; nothing to do.', 13, 10, '$'
msg_already_orig:       db      ': already has the original bytes; nothing to do.', 13, 10, '$'
msg_nottag:             db      ' is not a file that TAG200 knows (TAG.EXE 2.6d to 2.7d2 and the utilities those versions came with): its bytes at the calibration and the tail do not match.', 13, 10, '$'
msg_doserror:           db      ': DOS error $'
msg_while:              db      ' while $'
msg_opening:            db      'opening the file.', 13, 10, '$'
msg_reading:            db      'reading the file.', 13, 10, '$'
msg_writing:            db      'writing the file.', 13, 10, '$'
msg_installed:          db      'TAG200 installed: it fixes TAG 2.6d to 2.7d2 and its utilities in memory each time they start.', 13, 10, '$'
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
