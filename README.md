# Beat Parade!

Twelve playable stages in three cabinets, built in typed GDScript. The songs, effects, fonts and artwork are included. All stages are unlocked.

![Beat Parade title parade](docs/title.png)

**Xbox controller and Dev Mode** — [Controller map, Web export and Windows signing guide](XBOX_DEV_MODE.md). Open the project normally for desktop gamepad play.

**No Windows PC?** Use the [Android to Xbox instructions](ANDROID_XBOX.md) to download the GitHub Actions package and sideload from your phone.

## Start playing

Open `project.godot` in standard Godot 4.7.2, wait for the first import, then press **F5**. From the command line, run `godot --headless --import` once in this directory, then `godot`. No Python installation is needed to play.

Choose **Calibrate Audio** and tap ten clicks if you're using a new audio device. **Play** opens the arcade. Click a tab, press **1–3**, or switch with **Q / E** or **Tab**. Pick a card with the arrows and **Enter**, click it, or tap it. **Esc** pauses and **R** restarts.

### 1 · Call & Response

![Eight sleeves including the custom track](docs/select.png)

In the first six stages let the plain cue dots pass. Answer two beats later when a face meets the white ring. Press **Space**, **Enter**, **Z**, **X**, the left mouse button or the touchscreen. Press **A** to toggle Cue Assist. For a hold, press on **H**, keep the same key, button or finger down through the bar, then release when the hollow end reaches the ring.

| Stage | BPM | Your part |
| --- | ---: | --- |
| 01 Mochi Mambo! | 120 | Answer the rabbits' mallet strokes |
| 02 Tea Time Tide | 88 | Sip on beats and offbeats |
| 03 Disco Flip! | 112 | Flip pancakes with quick pairs |
| 04 Robo-Sweep! | 128 | Wind the key, then release to sweep |
| 05 Skyline Courier! | 142 | Catch singles, pairs and triple deliveries |
| 06 Encore Express! | 150 | Conduct a swing remix of taps, holds and bursts |
| 07 Twin-Drum Citadel! | 156 | Listen to hollow notes, play the filled ones and strike gold with both hands |
| 12 HEIST GROOVE! | 92 | Hit stars, charge ribbons, flip chevrons and slam the vault |

For **07**, play left with **Z / A / ←** and right with **X / D / →**. Strike both within 40 ms for chords. Touch either half or use two fingers together. A mouse can play a single lane by position. Use two keys or touch for slams.

### 2 · Dodge & Pulse

![Dodge posters](docs/dodge.png)

Move the diamond with **WASD** or the arrows. Dash with **Space / Shift**, or drag on the left half and tap on the right. A gold ring refills in two beats. Gold warnings mark the next attack. Cross crimson during a dash, or skim just outside it for a graze.

| Stage | BPM | Your part |
| --- | ---: | --- |
| 08 Prism Riot! | 138 | Thread wall gaps, dodge lasers and dash through expanding rings |
| 09 Monolith Zero! | 162 | Survive four phases of crossfire, saws and radial volleys |

### 3 · Tap & Flow

![Brush posters](docs/flow.png)

Aim with the mouse. Tap **Z / X**, click or touch as the outer ring closes. Hold and follow the seal along an ink trail through its end. For linked red pairs, aim at either seal and press **Z + X** or both mouse buttons together. On touch, land one finger on each seal.

| Stage | BPM | Your part |
| --- | ---: | --- |
| 10 Brushstroke Waltz! | 118 | Trace arcs and long river strokes in 3/4 |
| 11 Ink Circle Rush! | 152 | Jump between triples, S curves and twin stamps |

## Custom track

![Heist Groove](docs/heist.png)

**HEIST GROOVE!** is the last card of the first tab. Watch the stationary frame at the left. Press **Z**, **X**, either horizontal arrow or **Space** on a star. Hold the same key from the lightning bolt to the release arrow. Hit each linked chevron separately. Strike **Z + X** or **Left + Right** together on a slam.

On screen, use **TAP**, keep **HOLD** down through the ribbon, or hit **DOUBLE** twice in rhythm. For a slam, touch **TAP + DOUBLE** together or press both mouse buttons over TAP. Twelve consecutive STEAL! or SLICK! ratings turn on double scoring. Toggle the quiet foley with **M** or the SFX button.

See the [music analysis](docs/TRACK.md) and [customization and testing guide](CUSTOMIZING.md). The uploaded track belongs to its respective rights holders. Check your distribution rights before sharing builds containing it.

The included fonts are licensed under the SIL Open Font License. See [Lilita One](assets/fonts/OFL.txt), [Anton](assets/fonts/anton-OFL.txt) and [Kaisei Tokumin](assets/fonts/kaiseitokumin-OFL.txt).
