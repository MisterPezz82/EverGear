# Credit where it's due

EverGear is a port built on other people's work. If I ever imply that I sat down one evening and designed a Game Gear, please send me back to this page.

## The handheld

- **Ben ([ben0109](https://github.com/ben0109/Papilio-Master-System))** wrote the original Sega Master System for the Papilio FPGA board in 2011. The video chip in EverGear still has a good deal of his work in it.
- **[MiSTer-devel/SMS_MiSTer](https://github.com/MiSTer-devel/SMS_MiSTer/tree/bb77fbd8deca57e384d276e0ddb0454ee0242d32)** is where our copy comes from. **Sorgelig** ported Ben's core to MiSTer. Thank you also to **GreyRogue** for adding Game Gear support, and to **Fabricio Breve, theflynn49, gyurco, Keith Conger, birdybro, Shane Lynch, trbocode, Yimmers** and the [whole contributor list](https://github.com/MiSTer-devel/SMS_MiSTer/graphs/contributors).
- **Daniel Wallner**, MikeJ, Sorgelig and the T80 contributors for the Z80 processor.
- **Jose Tejada (jotego)** for [JT89](https://github.com/jotego/jt89), the sound chip.

## The cartridge

- **Krikzz**, creator of the EverDrive, for the hardware, the [SE mapper example](https://github.com/krikzz/mega-ed-pub/tree/80708bec1c89813458ec02b6b364363addb8269d/fpga/fpga_pro/SE) the board connections come from, and [EDAPP](https://github.com/krikzz/mega-ed-pub/tree/master/edapp), which lets the menu open a game with somebody else's peculiar add-on.
- **[EverBoy](https://github.com/MisterPezz82/EverBoy)**, my Game Boy one, for the start-up code, sound output and general recklessness.
- **Evan Amos** for a public-domain Game Gear photograph used as a reference for the bezel. The bezel and loading screen are drawn from scratch by scripts in `tools`, with no Sega logos.
- Thanks to the people behind **Verilator, GHDL, MAME, GCC, binutils, Pillow** and [Raetro's FPGA tool environment](https://github.com/raetro/sdk-docker-fpga).

## The bit with my name on it

**MisterPezz82 / Pezz 82** set the direction, made the decisions, tested on a real console and reported the failures. **Anthropic's Claude** wrote most of EverGear's integration, FPGA logic, launcher, art scripts, tests and documentation, with **OpenAI's ChatGPT and Codex** behind the EverBoy parts it reuses. The upstream developers didn't sign off on this experiment. Please bring EverGear bugs here, not to them.

## Sources and terms

| Part | Files | Terms |
|---|---|---|
| EverGear's own code | `host`, `sim`, `tools`, `rtl/gg_*.sv`, `rtl/everboy_audio.sv` | [GPL-3.0-or-later](licences/GPL-3.0.txt) |
| Board interface | `rtl/top.sv`, `fpga/mega-pro.qsf`, from Krikzz's example | MIT for his part, GPL-3.0-or-later for ours |
| Sound chip | `rtl/core/jt89*.v` | GPL-3.0-or-later |
| Processor | `rtl/core/T80*.vhd` | T80's own permissive licence, in each file |
| Video chip | `rtl/core/vdp*.vhd`, `rtl/core/video.vhd` | **No licence stated upstream.** See below |

### The video chip

These seven files come from SMS_MiSTer, and most of them began in Ben's Papilio project. Neither project states a licence for them, and nobody has given EverGear specific permission to use them. They're here with credit and thanks, and they remain their authors' work. **EverGear's GPL doesn't cover them, so it doesn't cover the finished `mapper.rbf` as a whole either.** Please check with the authors before reusing them.

**Wrote some of this and would rather it wasn't here?** Please [open an issue](https://github.com/MisterPezz82/EverGear/issues). I'll take the files, and the downloads built from them, down. If you're happy for it to stay, telling me which licence you'd like would be a great help.

### Changes and notices

Changes to upstream files are made by [`tools/import.py`](tools/import.py), which lists every one. The full notices are in [NOTICES.txt](NOTICES.txt) and in the SD package. The EverDrive OS and Quartus are not included.

Game imagery in the gallery belongs to its rights holders and is excluded from the software licence. The [game size list](docs/game-sizes.csv) holds names, checksums and sizes only. No games, saves or BIOS files are distributed. Product names are used to say what works with what.
