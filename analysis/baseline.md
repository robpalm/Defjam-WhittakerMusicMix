# Whittaker Music-Mix — original disk and replay map

## Disk verification

DMS integrity passes xDMS `t`; decoded OFS/DOS0 ADF is 901,120 bytes, CRC32 aac0f814, boot checksum valid. Its root volume is Whittaker-Music-Mix and the directory contains no files. The bootblock starts a sector loader using the IO request supplied by AmigaDOS. Six read descriptors start at disk $172; each is length, destination, disk offset:

| Disk offset | Length | Historical RAM | Contents |
| --- | ---: | --- | --- |
| $00000 | $02c00 | $36000 | Boot region |
| $02c00 | $16000 | $20000 | Two 4-plane title pages and padding |
| $18c00 | $10000 | $40000 | Opening melody, init $40000 / tick $400ec |
| $84000 | $01000 | $31000 | HUNK header then main entry $31020 |
| $86c00 | $10000 | $20000 | Font, title, menu list/oval planes |
| $97400 | $43000 | $39000 | All seven music replay banks and 25 subsongs |

Original scrolltext is at disk $84934, 648 bytes before # terminator. Original copper template $3119c–$315c3; scroll buffers $7c000/$7d800, live copper $1f000. The original menu wait is PAL line 304; opening melody is ticked at PAL line 276. Mouse position is clamped to 0..384, 16 units per theme; list pointer offset increases by 440 bytes per theme. The two scroll plane pointers advance by 54 bytes per frame, wrapping after 64; glyphs are 32×32, inserted every 16 shifts of two pixels.

## Replay dispatch and verified repairs

| Themes | Init | Tick | Subsong |
| --- | --- | --- | --- |
| BMX Simulator 1–3 | $5d500 | $5d60a | 0–2 |
| Bubble Bobble 1–10 | $77000 | $77176 | 0–9 |
| Feud | $39708 | $39400 | 0 |
| Kickstart II 1–3 | $43e00 | $43f0a | 0–2 |
| Leviathan 1–2 | $39d00 | $39dda | 0–1 |
| Tetris 1–3 | $4e500 | $4e60e | 0–2 |
| Xenon 1–3 | $67b94 | $67c9e | 0–2 |

Theme 14 (zero-based) is selected on menu entry, although the highlighted list begins at zero, matching the original.

- At $39d0e, `MOVEA.L (d16,PC),A0` reads long $3a600 from $3a52e. Refined sets this field to music base +$1600.
- The Xenon bank's original initialized flag at $67f98 is FF. The previously initialized sample table contains historical absolute addresses. Clearing this flag makes the existing initializer scan its sample directory and derive all 19 sample pointers once in the new arena.
- At $7704a, the Bubble Bobble init reads a pointer at $77734. The original long is zero. Its init writes 64 bytes of procedural waveform, and the per-frame replay updates it. Refined provides private Chip RAM at arena+$13000. This scratch is outside both scroll planes and the music image.
- The Bubble Bobble init touches CIAA filter bit 1. Refined saves/restores that bit. All four Paula channels are acquired through audio.device; owned interrupt and modulation bits are saved/restored and DMA is stopped before arena reuse or release.

The seven archived audio banks are contiguous in the generated pack, preserving their self-relative instruction/data layout. Only copied live RAM is altered. The original DMS and archived bank files are not patched.

## Verification

- A500/KS1.3 512 KiB PAL: both opening screenshots matched original screenshots at all 716×540 pixels; static title/menu area 716×435 matched exactly.
- Separate test build `TestThemes equ 1` dispatches all 25 indices sequentially at 100-frame intervals, and then returns to DOS. A500 returned status 0 at 79.330 s. All 25 audio windows have RMS 0.0395–0.1773 in the normalized float recording.
- Production build, real Copperline mouse events: first click at 31 s selects theme 0; each subsequent 16-unit vertical move and click every 2 s selects the next. Last screen shows Xenon #3 at 82 s. Every one of the 25 windows contains nonzero audio (RMS 0.0404–0.1729).
- A1000/KS1.2 512 KiB PAL: test ADF boot, click both pages, 25-theme sweep, recording with RMS 0.0283–0.1749 per window, screenshot at 160 s confirms DOS 1.2 prompt after test exit.
- Production A500 right click at 38 s after a track change: returned status 0 at 38.207 s.
- Sampled windows of the original and Refined opening and default menu music have strong normalized correlations, but complete songs and exact audio phase were not compared.

Build test variant by copying src/ and assets/ to a temporary directory, changing TestThemes to 1 only in the temporary main.s, building with the same vasm/vlink flags and copying the verified whittaker.dat beside that executable. Do not distribute that test build as Refined.
