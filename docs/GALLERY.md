# The even smaller screen on the big screen

[Home](../README.md) · [Diary](DIARY.md) · [Build guide](BUILD.md)

There are two kinds of picture here and they are not the same thing. Every one is labelled.

## EverGear 1.3

### The loading screen

The real 1.3 launcher running in MAME, with a test program instead of a game. Press B while it loads and Turbo comes on.

![The egg rolls along the loading bar and the Turbo button switches on](screens/loading.gif)

| Turbo off | Turbo on |
|---|---|
| ![TURBO OFF on a blue button](screens/loading-turbo-off.png) | ![TURBO ON on a pink button](screens/loading-turbo-on.png) |

### The region setting

| Auto | Japan | Overseas |
|---|---|---|
| ![Region on Auto, showing Overseas](screens/options-auto.png) | ![Region set to Japan](screens/options-japan.png) | ![Region set to Overseas](screens/options-overseas.png) |

## Game pictures, simulated

Six games were run through the whole FPGA design in Verilator on a PC, and these frames show the colours it sends to the Mega Drive. The GG Aleste II pair comes from 1.3. The rest were made with 1.0, and later versions set to Overseas gave the same pictures in every frame compared. A script then placed them in the bezel, added the black borders a television can show, and stretched them to the shape a 4:3 television gives them. They can't prove what a real console does.

| Sonic the Hedgehog | Sonic, title screen |
|---|---|
| ![Sonic rolling past palm trees](screens/sonic.png) | ![Sonic title screen](screens/title.png) |
| **Gunstar Heroes** | **Coca-Cola Kid** |
| ![Two heroes running below a flying machine](screens/gunstar.png) | ![A boy on a street with lamps and bushes](screens/cola.png) |
| **Sylvan Tale** | **Yu Yu Hakusho 2** |
| ![Sylvan Tale title](screens/sylvan.png) | ![Yu Yu Hakusho 2 title screen](screens/yuyu.png) |

One game file, two regions:

| Japan | Overseas |
|---|---|
| ![GG Aleste II title screen](screens/aleste2-japan.png) | ![Power Strike II title screen](screens/aleste2-overseas.png) |

The sky on that title, before and after the 1.3 fix. It's one frame, and the game swaps between two sets of bands every frame:

![Power Strike II in 1.2 with a plain blue background, and in 1.3 with a fade from black to blue](screens/powerstrike2-before-after.png)

The Game Gear can choose from 4,096 colours. The Mega Drive has 512. EverGear picks the closest one for each.

![The same Sonic frame in original and Mega Drive colours, side by side](screens/colours.png)

## Photos from a real console

All of these are my telly, with a Mega Drive, a Mega EverDrive Pro and no simulation.

![Sonic on a television in EverGear 1.0](screens/console-sonic-1.0.jpg)

This is 1.0, the one that never came out. The grey at the bottom is wider than the rest of the bezel, which is why 1.1 exists.

The next two are stills from videos of my LG OLED, which is why they lean. Both show the old bezel.

| 0.4, first proper run | 0.7 |
|---|---|
| ![Sonic running on a television inside an early EverGear bezel](screens/console-sonic-0.4.jpg) | ![A Gunstar Heroes scene on a television](screens/console-gunstar-0.7.jpg) |

Yes, there are coloured dots along the edge of the first one, and the sky has leaked down the left-hand side. That was the bug report.

Game imagery belongs to the respective rights holders. No game data is included.
