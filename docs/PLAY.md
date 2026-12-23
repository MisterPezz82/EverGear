# Playing EverGear 1.3

[Home](../README.md) · [Download the SD package](https://github.com/MisterPezz82/EverGear/releases/download/v1.3/EverGear-1.3.zip)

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

**Upgrading?** Replace `app.md` and `mapper.rbf` together. One old and one new stops on a red screen. Your games and `MEGA/gamedata` stay where they are.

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
| A on the options screen | Region: Auto, Japan or Overseas |
| Hold A as the loading screen fades | Slower picture copying. Only for a corrupt picture |

## The loading screen

| Turbo off | Turbo on |
|:--:|:--:|
| ![The loading screen with a blue TURBO OFF button](screens/loading-turbo-off.png) | ![The loading screen with a pink TURBO ON button](screens/loading-turbo-on.png) |

You get about two seconds. Press **B** to switch Turbo, or do nothing and the game starts by itself.

Press **C** and it waits for you instead. **Left** and **Right** change the game size, **C** changes the cartridge type, **A** changes the region, **B** still switches Turbo and **Start** plays. Most games never need this. Nothing is remembered, so choose again next time you load.

**Turbo** runs the Game Gear's processor one and a half times as fast, as MiSTer's Z80 Speed option does. It helps games that slow down when they're busy, and it removed Sonic's slowdown on my console. Some games may misbehave, so it's off unless you ask.

## Region

| Auto | Japan | Overseas |
|:--:|:--:|:--:|
| ![Options screen with the region on Auto, showing Overseas](screens/options-auto.png) | ![Options screen with the region set to Japan](screens/options-japan.png) | ![Options screen with the region set to Overseas](screens/options-overseas.png) |

Some games change their title or language depending on where the Game Gear was sold. GG Aleste II becomes Power Strike II overseas. Plenty of games never check.

- **Auto** is the default. A Japanese Mega Drive gives you Japan and any other gives you Overseas. The options screen shows which it picked.
- **Japan** and **Overseas** override it. Press **C** while the game loads, **A** until it says what you want, then **Start**. It goes back to Auto next time you load.

Choosing Japan works on my console. Auto on a Japanese console has only been tested by making the simulator pretend to be one, so if you have the real thing, please tell me.

## Saves

Use the game's own save feature. There are no save states. Saving worked in console testing on 0.8. The save code hasn't changed since 1.1, but loading a 1.1 save in 1.3 hasn't been tested, so back up `MEGA/gamedata` first. Before trusting a long game, save, load another game, turn the console off and check your save came back. Games that keep saves on an EEPROM chip are not supported.

## Troubleshooting

| Symptom | Try this |
|---|---|
| Full-size picture, wrong colours, no EverGear loading screen | The file is still `.gg`, so the EverDrive ran it itself. Rename it to `.egg` |
| File not recognised | Check for OS 4.08 or later, and for an accidental `MEGA/MEGA` folder |
| Garbled graphics in one game | Press C while it loads and try another size. Please report the game and the size that worked |
| Wrong title or language | Press C while it loads, then A to change the region. Not every game has more than one |
| Solid red | `app.md` and `mapper.rbf` don't match. Copy both again |
| Solid magenta | The settings weren't accepted, or the launcher crashed. Try again, then report it |
| Black, no picture | The launcher is running but no pictures are arriving. Try another game |

Not supported: Master System games in `.gg` clothing, the link cable and EEPROM saves.

Some games change colours partway down the screen. EverGear follows one changing colour at a time, which is new in 1.3. It works on my console for the GG Aleste II title. The other games have only been tried in simulation, or not at all. James Pond 3, Man Overboard!, Championship Hockey, NBA Jam and Sonic Blast's title screen change several at once, so parts of the picture can still be the wrong colour. Jurassic Park's change isn't followed at all.

To uninstall, run **Rename egg to gg.bat** on your games and delete `MEGA/edapp/egg`.
