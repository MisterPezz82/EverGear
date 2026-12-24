# How I was outsmarted by a file extension

*Pezz 82's EverGear development diary · [Back to the project](../README.md)*

## It's basically already in there

The Mega Drive has a Z80 in it. So does the Game Gear. The Mega Drive can even play Master System games, and a Game Gear is a Master System that went on a diet and started drinking batteries. I asked whether we could just use the Z80 that was already sitting there.

We could, if I didn't mind 64 colours. The real Z80 only runs that sort of code in Master System mode, and that mode brings Master System colours with it. The Game Gear picks from 4,096.

So the Game Gear lives in the cartridge instead, in the FPGA. The Mega Drive collects each finished picture and puts it on the telly. It contains a perfectly good Z80 which we are politely ignoring.

## Sixty

I had one rule. Sixty pictures a second first, then we'd sort out the colours.

EverBoy sends only the bits of the picture that changed, which is clever, right up to the moment everything changes. EverGear sends the lot, every time, using the Mega Drive's own block copy. It costs the same whether Sonic is running or tapping his foot at me.

The price is time. Copying goes much faster while the console isn't drawing, so the finished picture has to be a bit shorter than the screen. Hence the black at the top and bottom, and the bezel. It's load-bearing.

## The first hardware test, which wasn't

I copied it to the card, launched a game and got a full-size picture in the wrong colours. No loading screen and no bezel. I reported this as a fault in EverGear.

EverGear wasn't running. The EverDrive knows what a `.gg` file is, so it had run the game itself in Master System mode without mentioning us to anyone. We looked at how the firmware chooses, and it checks its own list of file types before it looks for add-ons.

So we changed the extension to one nobody else wanted. That's why your games are eggs. It's also why there is now an egg rolling along the loading bar. I'd like to say it was planned.

## First light

0.4 worked. Sonic ran, scrolled and sounded perfect. There were dots along the bottom, dashes along the top, and the sky had leaked into the border.

![Sonic on my television, slightly wonky](screens/console-sonic-0.4.jpg)

Colours were being changed while the television was still drawing. The dots were us, caught in the act. 0.5 moved the job and cured the bottom. The top held out a bit longer.

## Leave it alone for a bit and it forgets who it is

Then Sonic started collecting garbage. Different places every time. And if I paused for a while, I came back to a game that had completely lost the plot.

That turned out to be a wonderful clue. The game sits in a type of memory that has to refresh itself, and it can only do that when nobody is asking it for anything. We'd been holding its attention for the entire game. Pausing just gave it longer to forget.

Now we ask, take the answer and let go. From 0.7, Sonic was "so far so good". That's my highest technical grade.

## Gunstar, sort of, Heroes

Gunstar Heroes had bits of scenery and sprites that belonged to some other game. Everything else looked fine.

The EverDrive doesn't tell us how big a game is. We were guessing, and guessing big, because most games don't care. Gunstar cares. It asks for pages past the end of its own cartridge and expects to land back at the start. We told it the cartridge was twice as big, and it wandered off into the half that did not exist. I set 512 by hand and it was instantly cured.

So we checked 1,056 games. EverGear now recognises the awkward ones, and Gunstar sorts itself out. The version before got more than a thousand of them wrong when there were leftovers in memory. It just so happens that hardly any of them minded.

## The bezel

I asked for it to look like the real thing. One attempt came back silver. I described it as far too bright and not the correct shape, which I accept is also how people describe me in photographs.

The new bezel is dark and taller, with plain black above and below it. In a dark room the edges of my telly more or less vanish.

![Gunstar Heroes in the EverGear bezel, simulated](screens/gunstar.png)

## Turbo

Sonic slowed down when things got busy. That isn't a bug. That's what the Game Gear did, and we had faithfully recreated it. MiSTer's core has a faster processor setting, so we borrowed the idea.

In 0.9 it was hidden behind a button you had to hold at the right moment. I tried it and Sonic's slowdown was gone. After that it became an enormous pink button on the loading screen, which is about how subtle I'd like all software to be.

![Turbo on](screens/loading-turbo-on.png)

## Why this is called 1.1

1.0 was finished. I had the number and everything. Then I ran it on the console.

The last few grey lines of the bezel ran straight off the console's picture and into the borders of my telly, like a shelf cut by someone who measured once. Our mock-up didn't draw those borders, so on the PC it looked perfect. There was also a short row of coloured dots flickering at the top left, because the dots never really leave. They just wait.

![Sonic on a real television in EverGear 1.0, with the grey strip at the bottom wider than the bezel above it](screens/console-sonic-1.0.jpg)

That's my actual telly, and that's the shelf.

My full report on the rest of it was "everything else is brilliant". So 1.0 never made it out of the house, and you get 1.1.

Then I tried 1.1 on the console. My full technical report was "we are good to go". So here it is.

## Wrong country

The day EverGear came out, somebody in Japan tried it on a Japanese Mega Drive. They loaded GG Aleste II, and it introduced itself as Power Strike II.

Games can ask the Game Gear where it was sold. We'd been answering "overseas" every single time without checking. I hadn't noticed, because I am overseas.

So 1.2 has a region setting. Leave it on Auto and it follows the console. It went out on simulation alone, which is either confidence or the start of another chapter.

## The sky was the wrong colour

With the region sorted, Power Strike II had a lovely title screen in completely the wrong colour. The sky was plain blue. It's meant to fade up from black.

The game does it by changing one colour over and over while the picture is still being drawn. EverGear was taking one set of colours per picture, so it got whatever the paint pot held at the end. Every version had done it. It took another player and me looking properly at one title screen to notice.

1.3 follows that one colour down the screen. We went through 486 games and 19 do something similar. A few change several colours at once, because of course they do, and those are only partly fixed.

My console verdict on 1.3 was "working great". That's now officially higher than "so far so good". I set the region to Japan and it changed the name to "Astal or whatever it's called". It's called GG Aleste II. I'm very much the target audience. The sky "looked great", though.

## Sonic goes cream

Then somebody posted a photo of Sonic Blast's title, with Sonic and Knuckles in a tasteful cream. I'd called this "partly fixed" in 1.3. It was not a good part.

That title swaps nearly all its colours twice on the way down the screen. So now EverGear follows up to three sets in one picture, and six other games came along for the ride. James Pond 3 had been playing in the dark.

1.4 had all of that, and on my console the fix seemed to work. The bottom of the bezel also flickered, even in games that never needed fixing. So 1.4 joins 1.0 on the list of versions you'll never meet.

The launcher switches the display off just below the bezel. To know when, it asks the Mega Drive which line the telly is on. Ask at the exact moment the number changes and you can get nonsense back. In my video it believed the nonsense about once in every fifty pictures. Now it asks twice.

I also asked for a way to turn the bezel off. After everything we went through to get it.

1.5 has only been tried in simulation as I write this. You know how that goes.

## Four megabytes of hedgehog

Next I tried Sonic Pocket Adventure, a fan game. It's 4 MB. For scale, Sonic's first Game Gear outing was a quarter of one.

EverGear's list of sizes stopped at 1 MB. The FPGA side could count to four all along. The menu just never offered it. So 1.6 is mostly two extra numbers, which is the best kind of new version.

## Who did what?

I asked Claude to build most of this, on top of what ChatGPT and Codex had helped me build for EverBoy. That covers the code, FPGA logic, tests, drawings and the first draft of this diary. I tested on the real console, sent the videos, made the decisions and said "no" to a bezel.

None of it starts without the people who wrote the hardware we borrowed. Please [go and see who they are](../CREDITS.md).

**Pezz 82**
