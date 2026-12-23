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
- **Region.** Games read it from bit 6 of port 0. The launcher sets that from your choice, or from the Mega Drive's own version register on Auto.
- **Game memory.** The chip refreshes itself only when it isn't selected, so `rtl/gg_rom.sv` reads each word in a short pulse and lets go.

## The numbers for 1.2

| | |
|---|---|
| Logic elements | 6,423 of 15,408 (42%) |
| M9K memory blocks | 56 of 56. It's full |
| Worst setup slack | 2.834 ns |
| Worst hold slack | 0.129 ns |
| Tool | Quartus II 13.1.4 |

The external pins have no timing constraints, so those figures cover the inside of the chip only.

Everything below is simulation. 1.2 hasn't run on a console yet.

- **Whole FPGA design:** the test program ran with the console's clock up to 200 parts per million out. No picture was lost and no pixel was wrong.
- **Region:** one GG Aleste II file starts as GG Aleste II on Japan and Power Strike II on Overseas.
- **Five other games:** they ran for 1,500 frames in both regions without losing a picture. On Overseas, all 180 pictures compared match 1.1. On Japan only Sonic differed, in 12 pictures. I had three of them checked, and they just lack the TM marks.
- **Saves:** Sylvan Tale writes the same save data in both regions. Loading a 1.1 save through the EverDrive hasn't been tested.
- **Turbo:** last run with real games on 1.0. That code hasn't changed since.
- **Launcher:** eighteen cases in MAME, three of them for the region. Every pixel of the bezel and picture is checked where it uses block copies. MAME doesn't prove block copy timing, and it doesn't draw the flickering dots I saw in 1.0.
- **Mixed files:** 1.1 and 1.2 files used together stop on red, tried both ways round.

Known gaps are in the [player's guide](PLAY.md#troubleshooting).
