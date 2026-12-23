; DOS reads are done only before the title and before the menu. The
; complete music collection stays resident until exit.
DosOpen equ -30
DosClose equ -36
DosRead equ -42
DosSeek equ -66
ModeOldFile equ 1005
OpenPack:
        move.l ExecBase.w,a6
        lea DosName(pc),a1
        moveq #0,d0
        jsr OpenLibrary(a6)
        move.l d0,PackDos
        beq.s .bad
        move.l d0,a6
        lea PackName(pc),a0
        bsr.s TryName
        tst.l d0
        bne.s .open
        lea PackDirect(pc),a0
        bsr.s TryName
        tst.l d0
        bne.s .open
        lea PackProgramDir(pc),a0
        bsr.s TryName
        tst.l d0
        beq.s .bad
.open:
        move.l d0,PackFile
        move.l d0,d1
        move.l #PackHeader,d2
        moveq #8,d3
        jsr DosRead(a6)
        cmpi.l #8,d0
        bne.s .bad
        cmpi.l #'WHIT',PackHeader
        bne.s .bad
        cmpi.l #1,PackHeader+4
        bne.s .bad
        moveq #0,d0
        rts
.bad:
        moveq #-1,d0
        rts
TryName:
        move.l a0,d1
        move.l #ModeOldFile,d2
        jmp DosOpen(a6)
ReadPart:
        move.l a0,a4
        move.l PackDos,a6
        move.l PackFile,d1
        moveq #-1,d3
        jsr DosSeek(a6)
        tst.l d0
        bmi.s .bad
        move.l PackFile,d1
        move.l a4,d2
        move.l d7,d3
        jsr DosRead(a6)
        cmp.l d7,d0
        bne.s .bad
        moveq #0,d0
        rts
.bad:
        moveq #-1,d0
        rts
ClosePack:
        move.l PackDos,d0
        beq.s .done
        move.l d0,a6
        move.l PackFile,d1
        beq.s .lib
        jsr DosClose(a6)
        clr.l PackFile
.lib:
        move.l PackDos,a1
        move.l ExecBase.w,a6
        jsr CloseLibrary(a6)
        clr.l PackDos
.done:
        rts
DosName: dc.b "dos.library",0
PackName: dc.b "whittaker.dat",0
PackDirect: dc.b "RunProg:whittaker.dat",0
PackProgramDir: dc.b "PROGDIR:whittaker.dat",0
        even
