; Menu geometry and original cylindrical Blitter scroller.
InitMenu:
        move.l ArenaBase,d0
        add.l #$d000,d0
        lea MenuTitlePointers,a0
        moveq #3,d1
.title:
        bsr.w SetCopperPointer
        addq.l #8,a0
        add.l #$af0,d0
        dbra d1,.title
        move.l ArenaBase,d0
        add.l #$8aec,d0
        lea MenuOvalPointerA,a0
        bsr.w SetCopperPointer
        add.l #$2800,d0
        lea MenuOvalPointerB,a0
        bsr.w SetCopperPointer
        move.l ArenaBase,a0
        adda.l #ScrollAOffset,a0
        move.w #$3000/4-1,d0
.clear:
        clr.l (a0)+
        dbra d0,.clear
        clr.w MenuPosition
        move.w #-1,SelectedTheme
        clr.w ScrollTick
        clr.w ScrollRow
        clr.w GlyphRow
        move.l #ScrollText,ScrollCursor
        lea MenuRasterRows,a0
        moveq #0,d0
        moveq #31,d1
.rasters:
        move.b d0,(a0)
        adda.w #24,a0
        addq.b #1,d0
        dbra d1,.rasters
        bsr.w UpdateMenuSelection
        bsr.w UpdateScrollPointers
        bsr.w CopyMenuCopper
        bsr.w InstallCopper
        move.l GraphicsBase,a6
        jsr WaitBlit(a6)
        clr.w BLTCON1
        move.l #$ffffffff,BLTAFWM
        rts

CopyMenuCopper:
        lea MenuCopper,a0
        move.l CopperBase,a1
        move.w #(MenuCopperEnd-MenuCopper)/4-1,d0
.copy:
        move.l (a0)+,(a1)+
        dbra d0,.copy
        rts

; JOY0DAT vertical counter wraps modulo 256. Sixteen mickeys per theme.
PollMouse:
        moveq #0,d0
        move.b $dff00a,d0
        move.b d0,d1
        sub.b MouseY,d0
        move.b d1,MouseY
        ext.w d0
        add.w d0,MenuPosition
        bpl.s .positive
        clr.w MenuPosition
.positive:
        cmpi.w #$180,MenuPosition
        bls.s UpdateMenuSelection
        move.w #$180,MenuPosition
UpdateMenuSelection:
        moveq #0,d0
        move.w MenuPosition,d0
        lsr.w #4,d0
        mulu #440,d0
        add.l ArenaBase,d0
        add.l #$4a84,d0
        lea MenuSelectionPointer,a0
        bsr.w SetCopperPointer
        rts

UpdateScrollPointers:
        moveq #0,d0
        move.w ScrollRow,d0
        mulu #54,d0
        add.l ArenaBase,d0
        add.l #ScrollAOffset,d0
        lea MenuScrollPointers,a0
        bsr.w SetCopperPointer
        add.l #$1800,d0
        addq.l #8,a0
        bsr.w SetCopperPointer
        rts

TickScroller:
        move.l GraphicsBase,a6
        jsr WaitBlit(a6)
        addq.w #1,ScrollRow
        andi.w #63,ScrollRow
        bsr.w UpdateScrollPointers
        addq.w #1,ScrollTick
        cmpi.w #16,ScrollTick
        bne.s .shift
        clr.w ScrollTick
        bsr.w InsertScrollGlyph
.shift:
        move.w #$e9f0,BLTCON0
        clr.w BLTCON1
        move.l #$ffffffff,BLTAFWM
        move.l ArenaBase,d0
        add.l #ScrollAOffset,d0
        move.l d0,BLTDPTH
        addq.l #2,d0
        move.l d0,BLTAPTH
        clr.w BLTAMOD
        clr.w BLTDMOD
        move.w #$181b,BLTSIZE
        jsr WaitBlit(a6)
        move.l ArenaBase,d0
        add.l #ScrollBOffset,d0
        move.l d0,BLTDPTH
        addq.l #2,d0
        move.l d0,BLTAPTH
        move.w #$181b,BLTSIZE
        jsr WaitBlit(a6)
        move.w #$09f0,BLTCON0
        rts

InsertScrollGlyph:
        ; Erase the insertion column in both 96-row circular buffers.
        move.w #$0900,BLTCON0
        move.w #$32,BLTAMOD
        move.w #$32,BLTDMOD
        move.l ArenaBase,d0
        add.l #ScrollAOffset+50,d0
        move.l d0,BLTDPTH
        move.w #$1802,BLTSIZE
        jsr WaitBlit(a6)
        move.l ArenaBase,d0
        add.l #ScrollBOffset+50,d0
        move.l d0,BLTDPTH
        move.w #$1802,BLTSIZE
        jsr WaitBlit(a6)
        move.w #$09f0,BLTCON0
        addq.w #6,GlyphRow
        cmpi.w #66,GlyphRow
        blo.s .rowOK
        clr.w GlyphRow
.rowOK:
        moveq #32,d7
        move.l ScrollCursor,a0
        cmpa.l #ScrollTextEnd,a0
        bhs.s .store
        move.b (a0)+,d7
        cmpa.l #ScrollTextEnd,a0
        blo.s .store
        lea ScrollText,a0
.store:
        move.l a0,ScrollCursor
        cmpi.b #32,d7
        blo.s .blank
        cmpi.b #95,d7
        bls.s .valid
.blank:
        moveq #32,d7
.valid:
        sub.w #32,d7
        move.w d7,d1
        lsr.w #3,d1
        mulu #$500,d1
        andi.l #7,d7
        lsl.l #2,d7
        add.l d1,d7
        add.l ArenaBase,d7
        moveq #0,d6
        move.w GlyphRow,d6
        mulu #54,d6
        ; Copy 32 rows of the two-plane font into the rotating buffer.
        move.l d7,BLTAPTH
        move.l ArenaBase,d0
        add.l #ScrollAOffset+50,d0
        add.l d6,d0
        move.l d0,BLTDPTH
        move.w #36,BLTAMOD
        move.w #50,BLTDMOD
        move.w #$0802,BLTSIZE
        jsr WaitBlit(a6)
        add.l #$2800,d7
        move.l d7,BLTAPTH
        move.l ArenaBase,d0
        add.l #ScrollBOffset+50,d0
        add.l d6,d0
        move.l d0,BLTDPTH
        move.w #$0802,BLTSIZE
        jsr WaitBlit(a6)
        ; Mirror the overlapping 32-row region, preserving the original wrap.
        move.l ArenaBase,d0
        add.l #ScrollAOffset+50,d0
        move.l d0,d4
        move.l d0,d5
        add.l #64*54,d5
        cmpi.w #31,GlyphRow
        bhi.s .upper
        exg d4,d5
.upper:
        move.w #50,BLTAMOD
        move.w #50,BLTDMOD
        move.l d5,BLTAPTH
        move.l d4,BLTDPTH
        move.w #$0802,BLTSIZE
        jsr WaitBlit(a6)
        add.l #$1800,d4
        add.l #$1800,d5
        move.l d5,BLTAPTH
        move.l d4,BLTDPTH
        move.w #$0802,BLTSIZE
        jsr WaitBlit(a6)
        rts

        section WhittakerData,data
ScrollText: incbin "assets/scrolltext.txt"
ScrollTextEnd:
        even
        section WhittakerCode,code
