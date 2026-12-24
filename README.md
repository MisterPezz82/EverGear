# EverGear 1.6

**Play Game Gear games straight from the Mega EverDrive Pro menu on your Mega Drive or Genesis.** Copy your own games onto the SD card, let a small script rename them, and open one from the menu. No 32X, no BIOS and no six AA batteries.

**[Download EverGear 1.6 for SD card](https://github.com/MisterPezz82/EverGear/releases/download/v1.6/EverGear-1.6.zip)** · [Setup & controls](docs/PLAY.md) · [Pezz's diary](docs/DIARY.md) · [Build guide](docs/BUILD.md) · [Credits](CREDITS.md)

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

## New in 1.6: room for a very big Sonic

EverGear used to stop at 1 MB, which sounded like plenty for a Game Gear. Then I tried Sonic Pocket Adventure, a fan game that weighs in at 4 MB, and there was no room for it.

1.6 takes games up to 4 MB and recognises that one by itself. For any other game over 1 MB, press **C** while it loads, then **Left** or **Right** to pick 2048 or 4096. In simulation Sonic Pocket Adventure now reaches its title and menu, where 1 MB gave a blank screen. The game isn't included.

**What's been tested:** 1.6 has only run in simulation so far. That can't show whether the EverDrive loads a file this big for EverGear. If 1.6 gives you trouble, [1.3 is still here](https://github.com/MisterPezz82/EverGear/releases/tag/v1.3).

## New in 1.5: seven games get their colours back

Some games swap a whole set of colours partway down the screen. Sonic Blast's title uses one set for the logo, another for Sonic and Knuckles and a third for the bottom. 1.3 could only follow one changing colour, so Sonic and Knuckles could come out cream.

1.5 follows up to three sets in one picture. Here are the seven games we found it fixes, with the original's colours on the left:

**Sonic Blast.** The title screen.

![Sonic Blast: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-sonic-blast.png)

**G Sonic.** The same game with the region set to Japan.

![G Sonic: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-g-sonic.png)

**James Pond 3.** Most of the scenery was black.

![James Pond 3: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-james-pond-3.png)

**Man Overboard!.** The top half was too dark.

![Man Overboard!: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-man-overboard.png)

**Sonic Triple Trouble.** Wrong whenever the water line is on screen.

![Sonic Triple Trouble: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-triple-trouble.png)

**Sonic & Tails 2.** The same, at the water line.

![Sonic & Tails 2: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-sonic-tails-2.png)

**NBA Jam.** Text on the initials screen.

![NBA Jam: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-nba-jam.png)

**F1 World Championship Edition.** The highlighted menu line.

![F1 World Championship Edition: Game Gear colours, EverGear 1.3 and EverGear 1.5 side by side](docs/screens/fix-f1.png)

These are simulation pictures, not photos. [How they were made](docs/GALLERY.md#the-15-colour-fixes). A few pixels still differ. We found the games by checking 486 in an emulator that pressed buttons blindly for the first few minutes, so later levels could hold more.

## Also new: bezel off

If you'd rather have just the game, press **C** while it loads, then **Up**. The bezel goes and leaves black around the picture. It comes back next time you load.

| Bezel on | Bezel off |
|:--:|:--:|
| ![Sonic inside the EverGear bezel](docs/screens/sonic.png) | ![The same Sonic picture with black around it](docs/screens/sonic-bezel-off.png) |

**What's been tested:** the colour fix came first in 1.4, which never came out. On my console it "seems to work" on Sonic Blast, but the bottom of the bezel flickered. 1.5 is meant to cure that. The flicker fix and the bezel switch have only run in simulation so far.

## New in 1.3: the sky's the right colour

Power Strike II fades its title sky from black to blue by changing one colour again and again while the picture is being drawn. EverGear kept one set of colours per picture, so it came out plain blue. Now it keeps up.

![The Power Strike II title with a plain blue background in 1.2, and dark at the top with blue bands below in 1.3](docs/screens/powerstrike2-before-after.png)

That's a single frame in simulation. The game swaps between two sets of bands every frame, which should blend into a smoother fade on a telly.

Out of 486 games checked, 19 steadily change colours down the picture. 1.3 followed one changing colour at a time, and 1.5 handles whole sets.

## New since 1.1: where are you from?

Up to 1.1, EverGear told every game it was an overseas Game Gear. Someone in Japan loaded GG Aleste II on a Japanese Mega Drive and got Power Strike II. Fair complaint.

| Region: Japan | Region: Overseas |
|---|---|
| ![GG Aleste II title screen](docs/screens/aleste2-japan.png) | ![Power Strike II title screen](docs/screens/aleste2-overseas.png) |

That's the same game file twice, in simulation. **Auto** follows your Mega Drive. To choose for yourself, press **C** while a game loads, then **A**. Plenty of games never ask.

**1.3 is "working great" on my console.** Setting the region to Japan changed Power Strike II to GG Aleste II there, and the title sky fades from black to blue. Auto on a Japanese console has only been tested in simulation so far.

## From download to sofa

1. Back up your SD card, especially `MEGA/gamedata`.
2. Extract **EverGear-1.6.zip**. Merge its `MEGA` folder into the root of the SD card and keep the existing system files. You should end up with `MEGA/edapp/egg/app.md`, `mapper.rbf` and `config.txt` side by side.
3. Copy unzipped `.gg` games to a normal games folder. Drag that folder onto **Rename gg to egg.bat**. It goes through every subfolder too, tells you how many it found and asks before touching anything.
4. Open the **game** in the EverDrive menu. **B** is button 1, **C** is button 2, **Start** is Start. While it loads, press **B** for Turbo or **C** for more options, including the region and the bezel.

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
| EverGear 1.4, never released | Sonic Blast's colour fix "seems to work". The bottom of the bezel flickered, in Sonic the Hedgehog too |
| EverGear 1.6, this one | Not tried yet. Simulation only |
| EverGear 1.3 | "Working great". Setting the region to Japan brings up GG Aleste II, and its title sky "looked great" |

That's a short list because it's an honest one. Everything else is simulation: six games run through the FPGA design on a PC, and the size check tried against 1,056 games. That's a size check, not a 1,056-game compatibility list. Check your saves before trusting a long playthrough.

[Report a problem](https://github.com/MisterPezz82/EverGear/issues) with the console model, region, firmware, game name and steps to reproduce. Please leave ROMs, saves and personal paths out of reports.

## A word about the AI slop

Still yes. Still loads. The code, FPGA logic, artwork, tests and this page were made with AI: Claude for most of EverGear, and ChatGPT and Codex for the EverBoy parts it grew out of. I supplied the idea, the console, the decisions and a series of increasingly wobbly videos of my television. Please judge it by what it does on yours, and have a look at the source.

The hard part was done long before I turned up. **Ben, who wrote the original Master System core for the Papilio, Sorgelig and the MiSTer contributors, Daniel Wallner and the T80 contributors, Jose Tejada and Krikzz** deserve the credit. [Full acknowledgements and licences](CREDITS.md).

Unofficial hobby project by **Pezz 82**. No affiliation with or endorsement by Sega, the hardware makers, game publishers or upstream projects. EverGear's own code is GPL-3.0-or-later, but seven upstream video files have no stated licence, so the finished mapper isn't GPL as a whole. [Details, and how to reach me if some of it is yours](CREDITS.md#the-video-chip). Game screenshots are excluded.
