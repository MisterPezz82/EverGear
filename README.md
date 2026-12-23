# EverGear 1.3

**Play Game Gear games straight from the Mega EverDrive Pro menu on your Mega Drive or Genesis.** Copy your own games onto the SD card, let a small script rename them, and open one from the menu. No 32X, no BIOS and no six AA batteries.

**[Download EverGear 1.3 for SD card](https://github.com/MisterPezz82/EverGear/releases/download/v1.3/EverGear-1.3.zip)** · [Setup & controls](docs/PLAY.md) · [Pezz's diary](docs/DIARY.md) · [Build guide](docs/BUILD.md) · [Credits](CREDITS.md)

The Mega Drive already contains most of a Master System, and the Master System is nearly a Game Gear. So this should have been easy. I'd like that sentence kept as evidence.

![Sonic rolling past palm trees in Green Hill, inside the dark EverGear bezel](docs/screens/sonic.png)

| Gunstar Heroes | Sylvan Tale |
|:--:|:--:|
| ![The heroes chase a flying machine at night](docs/screens/gunstar.png) | ![Sylvan Tale title screen over green leaves](docs/screens/sylvan.png) |
| **Coca-Cola Kid** | **Loading, with added Turbo** |
| ![A boy on a street with lamps and bushes](docs/screens/cola.png) | ![A smiling handheld above the EverGear logo. An egg rolls along the loading bar and the Turbo button switches on](docs/screens/loading.gif) |

[See the full gallery and how these were made](docs/GALLERY.md). The game pictures above are **simulation screenshots**: game pictures from the FPGA design run on a PC, placed in the EverGear bezel. The loading screen is the real launcher running in an emulator. [Photos from my actual telly](docs/GALLERY.md#photos-from-a-real-console) are kept separate and labelled. No games included.

## The big pink button

Some Game Gear games slow down when things get busy. **Press B while a game loads** and the button turns pink: **TURBO ON**. The Game Gear's processor then runs one and a half times as fast.

On my console it got rid of Sonic's slowdown. That's a 1991 hedgehog finally going as fast as the box said he would. It's off unless you ask, because some games may not enjoy it, and you choose again each time you load.

## New in 1.3: the sky's the right colour

Power Strike II fades its title sky from black to blue by changing one colour again and again while the picture is being drawn. EverGear kept one set of colours per picture, so it came out plain blue. Now it keeps up.

![The Power Strike II title with a plain blue background in 1.2, and dark at the top with blue bands below in 1.3](docs/screens/powerstrike2-before-after.png)

That's a single frame in simulation. The game swaps between two sets of bands every frame, which should blend into a smoother fade on a telly.

Out of 486 games checked, 19 change colours like this. EverGear follows one changing colour at a time, so games that change several at once are only partly fixed. One banner on Sonic Blast's title is still wrong.

## New since 1.1: where are you from?

Up to 1.1, EverGear told every game it was an overseas Game Gear. Someone in Japan loaded GG Aleste II on a Japanese Mega Drive and got Power Strike II. Fair complaint.

| Region: Japan | Region: Overseas |
|---|---|
| ![GG Aleste II title screen](docs/screens/aleste2-japan.png) | ![Power Strike II title screen](docs/screens/aleste2-overseas.png) |

That's the same game file twice, in simulation. **Auto** follows your Mega Drive. To choose for yourself, press **C** while a game loads, then **A**. Plenty of games never ask.

**1.3 is "working great" on my console.** Setting the region to Japan changed Power Strike II to GG Aleste II there, and the title sky fades from black to blue. Auto on a Japanese console has only been tested in simulation so far. If 1.3 gives you trouble, [1.1 is still here](https://github.com/MisterPezz82/EverGear/releases/tag/v1.1).

## From download to sofa

1. Back up your SD card, especially `MEGA/gamedata`.
2. Extract **EverGear-1.3.zip**. Merge its `MEGA` folder into the root of the SD card and keep the existing system files. You should end up with `MEGA/edapp/egg/app.md`, `mapper.rbf` and `config.txt` side by side.
3. Copy unzipped `.gg` games to a normal games folder. Drag that folder onto **Rename gg to egg.bat**. It goes through every subfolder too, tells you how many it found and asks before touching anything.
4. Open the **game** in the EverDrive menu. **B** is button 1, **C** is button 2, **Start** is Start. While it loads, press **B** for Turbo or **C** for more options, including the region.

You need EverDrive OS 4.08 or later and a console running at **60 Hz**. PAL 50 Hz is untested.

## Why on earth is it called .egg?

Because `.gg` was taken. The EverDrive's own firmware recognises `.gg` files and runs them itself in Master System mode, before it ever looks in `MEGA/edapp` for something like EverGear. On my console that gave a full-size picture in the wrong colours, and no sign of the thing I'd just installed.

An extension the firmware doesn't claim gets passed on to us. So: `.egg`. The file inside is exactly the same, and **Rename egg to gg.bat** puts every name back.

## What actually ran on the telly?

| On a real Mega Drive and Mega EverDrive Pro | Result reported |
|---|---|
| Sonic the Hedgehog | Scrolling and sound perfect from 0.4. Garbage built up during play until the game memory fix, then "so far so good" on 0.7. Turbo removed the slowdown on 0.9 |
| Micro Machines | "Seems perfect from a short play" on 0.7 |
| Gunstar Heroes | Wrong size guessed on 0.7. On 0.8 it picks 512 KB by itself |
| In-game saving | Worked on 0.8 |
| EverGear 1.0, never released | Sonic ran. Grey lines at the bottom ran too wide and dots flickered at the top left. "Everything else is brilliant" |
| EverGear 1.1 | Tested on my console before release. "We are good to go" |
| EverGear 1.3, this one | "Working great". Setting the region to Japan brings up GG Aleste II, and its title sky "looked great" |

That's a short list because it's an honest one. Everything else is simulation: six games run through the FPGA design on a PC, and the size check tried against 1,056 games. That's a size check, not a 1,056-game compatibility list. Check your saves before trusting a long playthrough.

[Report a problem](https://github.com/MisterPezz82/EverGear/issues) with the console model, region, firmware, game name and steps to reproduce. Please leave ROMs, saves and personal paths out of reports.

## A word about the AI slop

Still yes. Still loads. The code, FPGA logic, artwork, tests and this page were made with AI: Claude for most of EverGear, and ChatGPT and Codex for the EverBoy parts it grew out of. I supplied the idea, the console, the decisions and a series of increasingly wobbly videos of my television. Please judge it by what it does on yours, and have a look at the source.

The hard part was done long before I turned up. **Ben, who wrote the original Master System core for the Papilio, Sorgelig and the MiSTer contributors, Daniel Wallner and the T80 contributors, Jose Tejada and Krikzz** deserve the credit. [Full acknowledgements and licences](CREDITS.md).

Unofficial hobby project by **Pezz 82**. No affiliation with or endorsement by Sega, the hardware makers, game publishers or upstream projects. EverGear's own code is GPL-3.0-or-later, but seven upstream video files have no stated licence, so the finished mapper isn't GPL as a whole. [Details, and how to reach me if some of it is yours](CREDITS.md#the-video-chip). Game screenshots are excluded.
