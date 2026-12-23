# Building EverGear

[Home](../README.md) · [Source credits](../CREDITS.md)

You don't need any of this to play. It's for the curious and the brave.

## What's where

| Folder | Contents |
|---|---|
| `rtl` | The FPGA design. `top.sv` is the cartridge side, `gg_machine.sv` the handheld, `gg_frame.sv` packs each picture |
| `rtl/core` | Processor, video and sound from SMS_MiSTer, with small edits |
| `host` | The Mega Drive launcher in C and 68000 assembly |
| `fpga` | Quartus project for the Mega EverDrive Pro's EP4CE15 |
| `tools` | Build scripts, and the scripts that draw the bezel and loading screen |
| `sim` | Simulation and launcher tests |
| `sd` | The rename scripts |

## Upstream files

`rtl/core` is generated from one exact revision of SMS_MiSTer. To recreate it, from the root of this repository:

```sh
git clone https://github.com/MiSTer-devel/SMS_MiSTer vendor/SMS_MiSTer
git -C vendor/SMS_MiSTer checkout bb77fbd8deca57e384d276e0ddb0454ee0242d32
python3 tools/import.py
```

Each edit has to match exactly once, or the script stops.

## Build

Use Linux or WSL with Python 3.12+, Pillow and the GNU m68k tools. The FPGA build uses Quartus II 13.1 with Cyclone IV E support. `tools/fit.sh` expects the same isolated Quartus setup as [EverBoy](https://github.com/MisterPezz82/EverBoy/blob/main/docs/BUILD.md). With Quartus on your own path, open `fpga/mega-pro.qpf` instead. Run these from the root.

```sh
sudo apt-get install proot gcc-m68k-linux-gnu binutils-m68k-linux-gnu python3-pil
bash tools/host.sh
bash tools/fit.sh
```

You get `build/app.md` and `build/quartus-se/mega-pro.rbf`, which goes on the card as `mapper.rbf`. Check the timing report before trying a new mapper on real hardware. The two files belong together, so always copy both. `app.md` is a Mega Drive program, not a Markdown file.

## Test

With GHDL, Verilator and MAME installed:

```sh
bash tools/simwsl.sh 30
python3 sim/test_host.py
```

The first runs the whole handheld design and compares every pixel. It uses a small test program made for the purpose, so no game is needed. The second runs the real launcher in MAME against recorded pictures. Neither proves what a real console does.

## How it works

The FPGA runs the Game Gear and packs each finished 160 × 144 picture into Mega Drive tiles. The launcher runs from the console's work RAM and block-copies the whole picture every refresh, so a busy scene costs no more than a still one. Most of it goes while the display is off. The bottom of the picture follows just ahead of the beam.

- **Keeping step.** The handheld's clock runs very slightly fast, and `rtl/gg_sync.sv` holds it back to match the console, so pictures don't pile up or go missing.
- **Colours.** `tools/match.py` makes a table giving the closest of the Mega Drive's 512 colours for each of the Game Gear's 4,096. Greys stay grey.
- **Two palettes.** A Mega Drive tile can use one palette. When a Game Gear tile needs both, the second goes on top as a sprite, up to 48 tiles a picture. After that, the closest colour available is used.
- **Game size.** The EverDrive doesn't say how big a game is. `host/size.h` checks a list of known awkward games, then a Codemasters header, then blank memory, and otherwise assumes 512 KB. The [size list](game-sizes.csv) came from checking 1,056 games.
- **Fading colours.** Some games rewrite a colour as the screen is drawn. `rtl/gg_frame.sv` follows one of those per picture. Its pixels are left clear, and a layer behind them gives each line its own colour, up to 15 in all. While that's going on there's room for 30 overlay sprites instead of 48, so the 60 Hz timing doesn't change.
- **Region.** Games read it from bit 6 of port 0. The launcher sets that from your choice, or from the Mega Drive's own version register on Auto.
- **Game memory.** The chip refreshes itself only when it isn't selected, so `rtl/gg_rom.sv` reads each word in a short pulse and lets go.

## The numbers for 1.3

| | |
|---|---|
| Logic elements | 6,937 of 15,408 (45%) |
| M9K memory blocks | 56 of 56. It's full |
| Worst setup slack | 3.979 ns |
| Worst hold slack | 0.113 ns |
| Tool | Quartus II 13.1.4 |

The external pins have no timing constraints, so those figures cover the inside of the chip only.

1.3 is working on my console, and so are the Japan region setting and the GG Aleste II title sky. Everything below is simulation.

- **Fading colours:** 37 of 38 title pictures compared from Power Strike II and GG Aleste II match the original's colours exactly, and the other is 65 pixels out. In 1.2, 26 of the 38 were wrong. Space Harrier and Man Overboard! matched in the 26 pictures compared, OutRun was 87 pixels out, and Sonic Blast's top banner is still wrong.
- **Which games do it:** 489 released, revised and unlicensed games ran in MAME for 150 seconds each with buttons pressed blindly. Three didn't finish. Of the other 486, 19 steadily change colours down the picture. Anything that only happens later in a game would have been missed.
- **Everything else:** five games without such effects gave the same picture as 1.2 in all 80 compared.
- **Region (1.2):** one GG Aleste II file starts as GG Aleste II on Japan and Power Strike II on Overseas. Sylvan Tale writes the same save data in both regions. Loading a 1.1 save through the EverDrive hasn't been tested.
- **Turbo:** last run with real games on 1.0.
- **Launcher:** every test case passes in MAME, nine of them with a fade that starts and stops. It holds a new picture every refresh with block copies, and 119 in 120 with the slower 68000 copy. MAME doesn't prove block copy timing, and it doesn't draw the flickering dots I saw in 1.0.
- **Mixed files:** 1.2 and 1.3 files used together stop on red, tried both ways round.

Known gaps are in the [player's guide](PLAY.md#troubleshooting).
