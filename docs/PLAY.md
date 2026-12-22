# Playing EverGear 1.1

[Home](../README.md) · [Download the SD package](https://github.com/MisterPezz82/EverGear/releases/download/v1.1/EverGear-1.1.zip)

## First run

1. You need a Mega Drive or Genesis running at **60 Hz**, a **Mega EverDrive Pro** and a controller. PAL 50 Hz is untested, and EverGear's timing is built around 60. [Krikzz documents EDAPP support from OS 4.08](https://github.com/krikzz/mega-ed-pub/tree/master/edapp).
2. Back up the card, especially `MEGA/gamedata`. Extract the ZIP and merge its `MEGA` folder into the root of the card. If your file manager wants to replace the whole folder, copy just `egg` into the existing `MEGA/edapp`. Leave `gb`, `gbc` and any other applications alone.
3. Put your own unzipped games in a normal folder outside `MEGA`, then rename them as below.

```text
SD card/
├── MEGA/
│   └── edapp/
│       └── egg/
│           ├── app.md
│           ├── config.txt
│           └── mapper.rbf
└── Game Gear/
    ├── My Blue Hedgehog.egg
    └── RPGs/
        └── My Long One.egg
```

4. Eject safely, insert the card with the power off and open the game from the EverDrive menu. Open the game, not `app.md`.

**Upgrading?** Replace `app.md` and `mapper.rbf` together. One old and one new stops on a red screen.

## Turning .gg into .egg

The EverDrive runs `.gg` files itself in Master System mode, so EverGear uses its own extension. Two Windows scripts do the work.

- **Rename gg to egg.bat** gets your games ready. **Rename egg to gg.bat** undoes it.
- Drag a games folder onto the script, or put the script in the folder and double-click it.
- It searches **every subfolder**, tells you how many it found and changes nothing until you type Y.
- It renames, it doesn't copy. If the new name already exists, that file is left alone and listed.
- A `MEGA` folder at the top is skipped, so running it from the root of an SD card is fine.
- If you want the originals kept as `.gg`, copy them somewhere else first.

On a Mac or Linux, any bulk renamer will do. Only the extension changes.

Decide on names before you start saving. I haven't tested whether a renamed game still finds its old save.

## Pad

| Mega Drive | Effect |
|---|---|
| D-pad | Move |
| B / C | Button 1 / Button 2 |
| Start | Start |
| B while a game loads | Turbo on or off |
| C while a game loads | More options |
| Hold A as the loading screen fades | Slower picture copying. Only for a corrupt picture |

## The loading screen

| Turbo off | Turbo on |
|:--:|:--:|
| ![The loading screen with a blue TURBO OFF button](screens/loading-turbo-off.png) | ![The loading screen with a pink TURBO ON button](screens/loading-turbo-on.png) |

You get about two seconds. Press **B** to switch Turbo, or do nothing and the game starts by itself.

Press **C** and it waits for you instead. **Left** and **Right** change the game size, **C** changes the cartridge type, **B** still switches Turbo and **Start** plays. Most games never need this. Nothing is remembered, so choose again next time you load.

**Turbo** runs the Game Gear's processor one and a half times as fast, as MiSTer's Z80 Speed option does. It helps games that slow down when they're busy, and it removed Sonic's slowdown on my console. Some games may misbehave, so it's off unless you ask.

## Saves

Use the game's own save feature. There are no save states. Saving worked in console testing on 0.8. Before trusting a long game, save, load another game, turn the console off and check your save came back. Games that keep saves on an EEPROM chip are not supported.

## Troubleshooting

| Symptom | Try this |
|---|---|
| Full-size picture, wrong colours, no EverGear loading screen | The file is still `.gg`, so the EverDrive ran it itself. Rename it to `.egg` |
| File not recognised | Check for OS 4.08 or later, and for an accidental `MEGA/MEGA` folder |
| Garbled graphics in one game | Press C while it loads and try another size. Please report the game and the size that worked |
| Solid red | `app.md` and `mapper.rbf` don't match. Copy both again |
| Solid magenta | The settings weren't accepted, or the launcher crashed. Try again, then report it |
| Black, no picture | The launcher is running but no pictures are arriving. Try another game |

Not supported: Master System games in `.gg` clothing, the link cable and EEPROM saves. Games that change colours partway down the screen may show the wrong ones.

To uninstall, run **Rename egg to gg.bat** on your games and delete `MEGA/edapp/egg`.
