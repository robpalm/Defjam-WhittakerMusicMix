# Whittaker Music-Mix

**Defjam & The Young Ones · Il Scuro & Fenzie · 1988**

A restoration of the 25-theme Amiga music collection released at the Vortex 42 Computer Meeting in Arvika.

![Refined music menu](assets/preview/refined-a500.png)

## Historical Background

The original scroll credits Il Scuro of Defjam and me (Fenzie of The Young Ones) and states that we made the production during the Easter holiday of 1988. [Demozoo](https://demozoo.org/productions/208802/) records its release on 14 May 1988 at the Vortex 42 Computer Meeting. All scores are credited in the original text to David Whittaker.

The original was unusual for a music disk of its time: all 25 selectable themes were resident in memory once the music menu opened, allowing rapid switching without disk reads or runtime unpacking.

## Original and Refined

- **Original:** unchanged `original/DEFJAM-WhittakerMus.dms` (303,578 bytes), a DMS archive of the original custom-loader disk.
- **Refined:** relocatable and commented Motorola 68000 assembler for the presentation, mouse menu, scroller and resource management, with the original replay banks retained as position-independent compatibility assets.
- The Refined executable is `build/Defjam-WhittakerMusicMix-2026`, accompanied by `whittaker.dat`. The bootable ADF contains both.

## The Original Production

Two illustrated title pages present the collaboration and the music mix. A melody plays throughout both screens. Left click advances the pages. The menu displays a four-plane metallic heading, a blue oval containing a movable list of 25 themes, and a two-plane cylindrical scrolltext built with Copper register changes and Blitter shifts.

Move the mouse vertically to highlight a theme; left click selects it. Right click returns to AmigaDOS (added in Refined); the original port 2 fire exit is also retained.

## Technical Challenges

The bootblock loads six raw disk regions into predetermined Chip RAM addresses. The disk has a valid OFS volume and boot checksum, but no ordinary files: the loader reads sectors through trackdisk.device. The payload is uncompressed; DMS is the archive container, not a runtime packer.

Seven music replay entry pairs cover the 25 menu entries. Most of the replay code is already PC-relative, but three special cases required correction for safe relocation:

- Leviathan's original sample-directory pointer must be rebased to the actual loaded music image.
- Xenon's bank contains an initialized flag and absolute sample pointers from a previous run. Refined clears the flag so the original initializer rebuilds its sample table.
- Bubble Bobble's procedural waveform buffer pointer is zero in the archived image. Refined allocates dedicated Chip RAM scratch rather than allowing a write into low system memory.

See [analysis/baseline.md](analysis/baseline.md) for addresses, verified hashes and test results.

## Refined Implementation

- Graphics.library and audio.device are acquired dynamically. The OS view, display DMA, audio IRQ/modulation state and filter selection are restored after exit.
- A single dynamically allocated Chip RAM arena is reused for the title pages and then the main menu and music banks, allowing operation with 512 KiB Chip RAM.
- The initial resource pack is read using AmigaDOS. The system view and Blitter ownership are restored temporarily during the transition from splash to menu so disk I/O can finish reliably.
- All 25 music themes remain resident once the menu appears. Selecting another track does not touch the disk.
- The Copper pointers are patched as full 32-bit addresses, including their high words when a buffer crosses a 64 KiB boundary.
- The original menu and cylindrical scrolltext are reconstructed in source; the original Whittaker replay code, score data and samples are retained in the seven separate banks, with explicit dispatch and relocation repairs in `src/replay.s`. No claim is made that each third-party replay has been fully re-authored as source.
- Mouse selection uses the original 16-counter-step spacing and 25 entries; an explicit right-click exit complements the original port 2 fire.

## Recovered Assets

[First title](assets/preview/splash-1.png) · [Second title](assets/preview/splash-2.png) · [Menu heading](assets/preview/menu-title.png) · [Font](assets/preview/scroll-font.png) · [Theme list](assets/preview/theme-list.png)

The two title pages each use four 320×256 bitplanes. The menu has four-plane lettering, a three-plane oval/text arrangement and a two-plane scroll buffer. The scroller changes its row pointers through a 64-line cycle and shifts two pixels per update.

## Music

All themes are credited to **David Whittaker** in the original scrolltext. The original theme order is retained:

| Game | Themes |
| --- | ---: |
| BMX Simulator | 3 |
| Bubble Bobble | 10 |
| Feud | 1 |
| Kickstart II (original menu spelling) | 3 |
| Leviathan | 2 |
| Tetris | 3 |
| Xenon | 3 |
| **Total** | **25** |

The separate opening melody plays while viewing either title page. The source bank layout and entry points are documented in [assets/audio/README.md](assets/audio/README.md). [Example playback](assets/preview/music-excerpt.wav).

## Build & Run

The common VS Code configuration applies. Configure `amiga.baseDir` and the installed tools/emulators as for the other restorations.

- **Cmd+Shift+B** builds the executable and prepares `build/whittaker.dat` from the checked-in assets.
- **Amiga: ADF Refined** creates a bootable disk and verifies the resource pack copied to it.
- **Amiga: ADF Original** uses xDMS to decode the unchanged original archive into a verified ADF.
- Choose **CL 1.3** for direct execution, or its ADF variant. For manual A1000 Copperline testing, swap from Kickstart disk to the demo ADF at the Workbench disk prompt.

Refined builds without access to the private template repository or original DMS. ADF packaging uses copperline-ctl and xdftool.

## Compatibility & Validation

| Configuration | Result |
| --- | --- |
| A500, Kickstart 1.3, PAL, 512 KiB Chip | Both title pages, main menu, all 25 themes by automated replay dispatch and actual mouse selection; right-click exit status 0 |
| A1000, Kickstart 1.2, PAL, 512 KiB Chip | Bootable Refined ADF, all 25 themes with recorded audio, and return to AmigaDOS 1.2 |
| Later Kickstarts or physical hardware | Not yet tested |

Both title screens match the original A500 screenshots pixel for pixel. The static upper menu (716×435 capture region) also matches exactly. The scrolltext moves independently of the song selection. Amplitude measurements verify that every one of the 25 themes produces nonzero audio on both models. This verifies initial playback and switching, not every complete musical loop.

## Original Scrolltext

The original editable build text is [assets/scrolltext.txt](assets/scrolltext.txt). See the [formatted original scrolltext](docs/original-scrolltext.txt) for the full reading edition.

The text credits the two authors and David Whittaker, recalls development during the Easter holiday of 1988, and encourages other demoscene groups to make music collections.

## Preservation & Checksums

Original DMS SHA-256: `adf49e9ee49ee22d9377c1d8fb6bbfadd30d2705fb4c14185a4de1c01f9352b6`.

Decoded original ADF SHA-256: `6fa86ba39a138fe930ccc495fcb27d2ae5e0ba73ab72895506f7024428378b99`.

The original remains unchanged. Original scores, graphics and other historical material remain credited to their creators; this restoration does not assert a new licence to the recorded or composed music.

## Original Credits

- **Code / production:** Il Scuro (Defjam) and Mr Magoo / Fenzie (Robert Palmqvist) of The Young Ones, as credited in the original scrolltext.
- **Scores:** David Whittaker.
- **Scroll:** Defjam, as stated in the original text.
- Individual graphics credits are not established in the scrolltext.
- Thanks to the original demoscene contributors and those who preserved the disk.
