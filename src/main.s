        include "src/hardware.i"
        section WhittakerCode,code
        xdef Start,MenuLoop,SelectTheme
; One dynamically allocated Chip RAM arena serves the two title screens
; and then all 25 themes. No fixed historical load address is used.
SplashBytes     equ $14000
MenuBytes       equ $10000
ScrollAOffset   equ $10000
ScrollBOffset   equ $11800
MusicOffset     equ $14000
MusicBytes      equ $43000
CopperOffset    equ $57000
ArenaBytes      equ $57500
PackSplash      equ 8
PackMenu        equ PackSplash+$24000
PackMusic       equ PackMenu+MenuBytes
TestThemes      equ 0           ; temporary verification builds only

Start:
        movem.l d2-d7/a2-a6,-(sp)
        move.l ExecBase.w,a6
        lea GraphicsName(pc),a1
        moveq #0,d0
        jsr OpenLibrary(a6)
        move.l d0,GraphicsBase
        beq.w NoGraphics
        move.l #ArenaBytes,d0
        move.l #MEMF_CHIP_CLEAR,d1
        jsr AllocMem(a6)
        move.l d0,ArenaBase
        beq.w FailBeforeDisplay
        addi.l #CopperOffset,d0
        move.l d0,CopperBase
        bsr.w OpenPack
        tst.l d0
        bne.w FailBeforeDisplay
        move.l #PackSplash,d2
        move.l ArenaBase,a0
        move.l #$24000,d7
        bsr.w ReadPart
        tst.l d0
        bne.w FailBeforeDisplay
        bsr.w ReservePaula
        tst.l d0
        bne.w FailBeforeDisplay
        bsr.w TakePaulaRegisters
        move.b CIAA_PRA,SavedFilter

        move.l GraphicsBase,a6
        jsr OwnBlitter(a6)
        jsr WaitBlit(a6)
        move.w DMACONR,d0
        andi.w #$03e0,d0
        move.w d0,SavedDisplayDMA
        move.l GfxView(a6),SavedView
        move.l GfxLOF(a6),SavedLOF
        suba.l a1,a1
        jsr LoadView(a6)
        jsr WaitTOF(a6)
        jsr WaitTOF(a6)
        move.w #$01e0,DMACON
        clr.w SplashPage
        bsr.w DisplaySplash
        move.l ArenaBase,a0
        adda.l #MusicOffset,a0
        moveq #0,d0
        bsr.w CallInit
        add.l #$ec,a0
        ; CallInit preserves A0; replay tick is at offset $ec.
        move.l a0,ActiveTick

SplashLoop:
        bsr.w WaitSplashFrame
        bsr.w TickMusic
        bsr.w ExitRequested
        tst.b d0
        bne.w ExitClean
        btst #6,CIAA_PRA
        bne.s SplashLoop
        tst.w SplashPage
        bne.s LoadMenu
        move.w #1,SplashPage
        bsr.w DisplaySplash
.release:
        bsr.w WaitSplashFrame
        bsr.w TickMusic
        btst #6,CIAA_PRA
        beq.s .release
        bra.s SplashLoop

LoadMenu:
        ; Stop every DMA path into the staging arena before overwriting it.
        bsr.w SilenceMusic
        move.l GraphicsBase,a6
        jsr WaitBlit(a6)
        move.w #$0180,DMACON
        move.l SavedLOF,GfxLOF(a6)
        move.l SavedView,a1
        jsr LoadView(a6)
        move.l GfxCopInit(a6),COP1LC
        move.l GfxCopInit(a6),COP2LC
        clr.w COPJMP1
        move.w SavedDisplayDMA,d0
        ori.w #$8000,d0
        move.w d0,DMACON
        jsr WaitTOF(a6)
        jsr WaitTOF(a6)
        jsr DisownBlitter(a6)
        move.l #PackMenu,d2
        move.l ArenaBase,a0
        move.l #MenuBytes,d7
        bsr.w ReadPart
        tst.l d0
        bne.w FailedMenuRead
        move.l #PackMusic,d2
        move.l ArenaBase,a0
        adda.l #MusicOffset,a0
        move.l #MusicBytes,d7
        bsr.w ReadPart
        tst.l d0
        bne.w FailedMenuRead
        bsr.w ClosePack
        bsr.w PrepareReplayBanks
        move.l GraphicsBase,a6
        jsr OwnBlitter(a6)
        jsr WaitBlit(a6)
        suba.l a1,a1
        jsr LoadView(a6)
        jsr WaitTOF(a6)
        jsr WaitTOF(a6)
        move.w #$01e0,DMACON
        bsr.w InitMenu
        ; The original starts theme index 14, while the list starts at 0.
        moveq #14,d0
        bsr.w SelectTheme
        move.b $dff00a,MouseY
        move.b #1,MouseHeld
        ifne TestThemes
        clr.w TestFrame
        clr.w TestIndex
        endc

MenuLoop:
        bsr.w WaitMenuFrame
        bsr.w PollMouse
        bsr.w CopyMenuCopper
        bsr.w TickMusic
        bsr.w TickScroller
        bsr.w ExitRequested
        tst.b d0
        bne.w ExitClean
        btst #6,CIAA_PRA
        bne.s .release
        tst.b MouseHeld
        bne.s .next
        move.b #1,MouseHeld
        move.w MenuPosition,d0
        lsr.w #4,d0
        cmp.w SelectedTheme,d0
        beq.s .next
        bsr.w SelectTheme
        bra.s .next
.release:
        clr.b MouseHeld
.next:
        ifne TestThemes
        addq.w #1,TestFrame
        cmpi.w #100,TestFrame
        bne.s .testDone
        clr.w TestFrame
        move.w TestIndex,d0
        cmpi.w #25,d0
        bhs.w ExitClean
        lsl.w #4,d0
        move.w d0,MenuPosition
        bsr.w UpdateMenuSelection
        move.w TestIndex,d0
        bsr.w SelectTheme
        addq.w #1,TestIndex
.testDone:
        endc
        bra.w MenuLoop

FailedMenuRead:
        move.l GraphicsBase,a6
        jsr OwnBlitter(a6)
        moveq #20,d7
        bra.s RestoreDisplay
ExitClean:
        moveq #0,d7
RestoreDisplay:
        bsr.w SilenceMusic
        move.l GraphicsBase,a6
        jsr WaitBlit(a6)
        move.w #$01e0,DMACON
        move.l SavedLOF,GfxLOF(a6)
        move.l SavedView,a1
        jsr LoadView(a6)
        move.l GfxCopInit(a6),COP1LC
        move.l GfxCopInit(a6),COP2LC
        clr.w COPJMP1
        move.w #$03e0,DMACON
        move.w SavedDisplayDMA,d0
        ori.w #$8000,d0
        move.w d0,DMACON
        jsr WaitTOF(a6)
        jsr WaitTOF(a6)
        jsr DisownBlitter(a6)
        btst #1,SavedFilter
        beq.s .filterOff
        bset #1,CIAA_PRA
        bra.s .filterDone
.filterOff:
        bclr #1,CIAA_PRA
.filterDone:
        bsr.w RestorePaulaRegisters
        bsr.w ReleasePaula
        bra.s FreeResources
FailBeforeDisplay:
        moveq #20,d7
FreeResources:
        bsr.w ClosePack
        move.l ArenaBase,d0
        beq.s CloseGraphics
        move.l d0,a1
        move.l #ArenaBytes,d0
        move.l ExecBase.w,a6
        jsr FreeMem(a6)
CloseGraphics:
        move.l ExecBase.w,a6
        move.l GraphicsBase,a1
        jsr CloseLibrary(a6)
        move.l d7,d0
        bra.s ReturnDOS
NoGraphics:
        moveq #20,d0
ReturnDOS:
        movem.l (sp)+,d2-d7/a2-a6
        rts

ExitRequested:
        moveq #0,d0
        btst #7,CIAA_PRA              ; original port 2 fire
        beq.s .yes
        btst #2,$dff016               ; additional right mouse exit
        bne.s .done
.yes:
        moveq #1,d0
.done:
        rts
WaitSplashFrame:
        moveq #$14,d0
        bra.s WaitFrameAt
WaitMenuFrame:
        moveq #$30,d0
; Raster line 276 or 304, respectively; leave the previous line first.
WaitFrameAt:
.leave:
        cmp.b VHPOSR,d0
        beq.s .leave
.wait:
        cmp.b VHPOSR,d0
        bne.s .wait
        btst #0,VPOSR+1
        beq.s .wait
        rts

; A0 points to the first register/value pair, D0 is new pointer.
SetCopperPointer:
        move.w d0,6(a0)
        swap d0
        move.w d0,2(a0)
        swap d0
        rts

InstallCopper:
        move.w #$01e0,DMACON
        move.l GraphicsBase,a6
        move.l CopperBase,d0
        move.l d0,GfxLOF(a6)
        move.l d0,COP1LC
        clr.w COPJMP1
        move.w #$83c0,DMACON
        rts

DisplaySplash:
        move.l ArenaBase,d0
        tst.w SplashPage
        beq.s .first
        add.l #$a000,d0
.first:
        lea SplashPointers,a0
        moveq #3,d1
.ptr:
        bsr.s SetCopperPointer
        addq.l #8,a0
        add.l #$2800,d0
        dbra d1,.ptr
        lea SplashCopper,a0
        move.l CopperBase,a1
        move.w #(SplashCopperEnd-SplashCopper)/4-1,d0
.copy:
        move.l (a0)+,(a1)+
        dbra d0,.copy
        bra.s InstallCopper

GraphicsName: dc.b "graphics.library",0
        even
        include "src/resources.s"
        section WhittakerCode,code
        include "src/menu.s"
        include "src/replay.s"
        include "src/audio-device.s"
        include "src/copper.s"

        section WhittakerState,bss
GraphicsBase: ds.l 1
ArenaBase: ds.l 1
CopperBase: ds.l 1
SavedView: ds.l 1
SavedLOF: ds.l 1
SavedDisplayDMA: ds.w 1
SavedFilter: ds.b 1
MouseY: ds.b 1
MouseHeld: ds.b 1
        even
SplashPage: ds.w 1
MenuPosition: ds.w 1
SelectedTheme: ds.w 1
ScrollTick: ds.w 1
ScrollRow: ds.w 1
GlyphRow: ds.w 1
ScrollCursor: ds.l 1
ActiveTick: ds.l 1
PackDos: ds.l 1
PackFile: ds.l 1
PackHeader: ds.b 8
AudioPort: ds.b 34
AudioIO: ds.b 68
SavedPaulaIRQ: ds.w 1
SavedModulation: ds.w 1
        ifne TestThemes
TestFrame: ds.w 1
TestIndex: ds.w 1
        endc
