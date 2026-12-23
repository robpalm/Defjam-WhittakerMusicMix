; Repair only verified dynamic state and pointer fields in the copied banks.
; All addresses below name offsets within the music image, never RAM targets.
PrepareReplayBanks:
        move.l ArenaBase,a0
        adda.l #MusicOffset,a0
        ; Leviathan: sample-directory pointer at original $3a52e.
        lea $1600(a0),a1
        move.l a1,$152e(a0)
        ; Last three themes were saved with the initialization flag already
        ; set and a table of absolute sample pointers. Run their original
        ; scanner once to rebuild all 19 pointers at the relocated address.
        move.l a0,a1
        adda.l #$2ef98,a1
        clr.b (a1)
        ; Bubble Bobble's procedural waveform pointer is null on disk.
        ; Provide private CHIP scratch rather than letting it write vectors.
        move.l ArenaBase,d0
        add.l #$13000,d0
        move.l a0,a1
        adda.l #$3e734,a1
        move.l d0,(a1)
        rts

; Recovered, position-independent Whittaker replay banks. The data pack
; retains their original self-relative code, scores and mutable samples. The
; dispatch offsets below are relative to the dynamically allocated arena.
SelectTheme:
        movem.l d0-d7/a0-a6,-(sp)
        cmpi.w #24,d0
        bhi.s .done
        move.w d0,SelectedTheme
        mulu #12,d0
        lea ThemeTable(pc),a1
        adda.l d0,a1
        bsr.s SilenceMusic
        move.l ArenaBase,a0
        adda.l #MusicOffset,a0
        move.l a0,a2
        adda.l (a1)+,a0
        adda.l (a1)+,a2
        move.l (a1),d0
        move.l a2,ActiveTick
        bsr.s CallInit
.done:
        movem.l (sp)+,d0-d7/a0-a6
        rts

CallInit:
        movem.l d0-d7/a0-a6,-(sp)
        jsr (a0)
        movem.l (sp)+,d0-d7/a0-a6
        rts
TickMusic:
        movem.l d0-d7/a0-a6,-(sp)
        move.l ActiveTick,d0
        beq.s .idle
        move.l d0,a0
        jsr (a0)
.idle:
        movem.l (sp)+,d0-d7/a0-a6
        rts
SilenceMusic:
        clr.l ActiveTick
        move.w #$000f,DMACON
        clr.w $dff0a8
        clr.w $dff0b8
        clr.w $dff0c8
        clr.w $dff0d8
        move.w #$0780,INTREQ
        move.w #$0780,INTREQ
        move.w #$00ff,ADKCON
        rts

ThemeTable:
        ; offsets from the original music image ($39000), then subsong ID
        dc.l $24500,$2460a,0
        dc.l $24500,$2460a,1
        dc.l $24500,$2460a,2
        dc.l $3e000,$3e176,0
        dc.l $3e000,$3e176,1
        dc.l $3e000,$3e176,2
        dc.l $3e000,$3e176,3
        dc.l $3e000,$3e176,4
        dc.l $3e000,$3e176,5
        dc.l $3e000,$3e176,6
        dc.l $3e000,$3e176,7
        dc.l $3e000,$3e176,8
        dc.l $3e000,$3e176,9
        dc.l $708,$400,0
        dc.l $ae00,$af0a,0
        dc.l $ae00,$af0a,1
        dc.l $ae00,$af0a,2
        dc.l $d00,$dda,0
        dc.l $d00,$dda,1
        dc.l $15500,$1560e,0
        dc.l $15500,$1560e,1
        dc.l $15500,$1560e,2
        dc.l $2eb94,$2ec9e,0
        dc.l $2eb94,$2ec9e,1
        dc.l $2eb94,$2ec9e,2
