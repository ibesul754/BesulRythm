# Beat Parade! customization guide

Open `project.godot` with Godot 4.4+ and press F5 after importing. Tested with standard Godot 4.7.2. All art, audio and chart changes below take effect after reimporting and restarting the game.

## Stage index

The twelve paths in `project.godot` under `[parade]` set poster order. To change one slot, replace its path or edit that JSON. Except for the custom JSON filename below, every row uses `beatmaps/stage_NN.json` and `scenes/stages/stage_NN.tscn` with the same two-digit number. Themes live in `resources/themes/`, characters in `resources/characters/` and songs in `assets/audio/music/`.

| NN | Title | BPM | Song | Theme | Character files in array order | SFX prefix or named effects |
| --- | --- | ---: | --- | --- | --- | --- |
| 01 | Mochi Mambo! | 120 | stage_01.wav | default_theme.tres | Kinako.tres, Momo.tres | none |
| 02 | Tea Time Tide | 88 | stage_02_tea.wav | tea.tres | Miso.tres, Pip.tres | tea_ |
| 03 | Disco Flip! | 112 | stage_03_disco.wav | disco.tres | Inky.tres, Sunny.tres | disco_ |
| 04 | Robo-Sweep! | 128 | stage_04_robo.wav | robo.tres | Speck.tres, Zip.tres | robo_ |
| 05 | Skyline Courier! | 142 | stage_05_skyline.wav | skyline.tres | Gus.tres, Dash.tres | skyline_ |
| 06 | Encore Express! | 150 | stage_06_encore.wav | encore.tres | Cymbal.tres, Maestro.tres | encore_ |
| 07 | Twin-Drum Citadel! | 156 | stage_07_citadel.wav | citadel.tres | Raika.tres, Den.tres | taiko_left, taiko_right, slam |
| 08 | Prism Riot! | 138 | stage_08_prism.wav | prism.tres | Prism.tres, Delta.tres | laser_charge, laser_zap, dash, graze |
| 09 | Monolith Zero! | 162 | stage_09_monolith.wav | monolith.tres | Monolith.tres, Delta.tres | laser_charge, laser_zap, dash, graze |
| 10 | Brushstroke Waltz! | 118 | stage_10_waltz.wav | waltz.tres | Koi.tres, Reed.tres | ink_pop, slider_hum, graze |
| 11 | Ink Circle Rush! | 152 | stage_11_inkrush.wav | inkrush.tres | Crane.tres, Reed.tres | ink_pop, slider_hum, graze |
| 12 | HEIST GROOVE! | 92 | custom_track.mp3 | heist.tres | Rook.tres, Ace.tres | heist_tap, heist_hold_tick, heist_release, heist_double, heist_slam, heist_miss |

Each chart supplies its own `title`, `mood`, `hint`, `scene_path`, `theme_path`, `characters`, `audio_path`, `sfx` and events. Keep each `id` unique. Change it when replacing a chart if you want a fresh record. The lobby uses `resources/themes/parade.tres` and the first chart's `menu_path` and `menu_bpm`. The supplied loop is `assets/audio/music/menu.wav`.

## Character PNGs

1. Drop a transparent PNG in the actor's folder. For example, use `assets/sprites/Miso/hit.png` to replace the cat's perfect pose. Folder names match the resource filenames without `.tres`.
2. Use any subset of `idle.png`, `anticipation.png`, `hit.png`, `good.png`, `miss.png` and `celebrate.png`. Unassigned poses use that actor's procedural rig. Momo, Miso, Inky, Zip, Dash and Maestro react to the player. Other roles react to the call.
3. Open the character resource in the Inspector. Direct Texture2D slots override folder lookup. Clear **Sprite Folder** to disable lookup. Set **Portrait** to replace the menu and train portrait separately. Otherwise a supplied idle texture or the procedural face is used. Leave the original **Rig** setting for the fallback. Clear a direct slot before deleting a referenced file to avoid a broken resource.
4. Stage 1 PNGs use a bottom-center origin and include the mallet. Start around 320 × 450 pixels. Stages 2–6 use a center origin at the head. Draw the full character facing as shown, with a head roughly 200 px wide. Use **Anchor Offset** to move the body down, **Sprite Scale** to resize and **Tint** to recolor. Animated scene props use their own slots. The current pose keeps beat motion.

## Themes and props

Duplicate a theme, then set the new `theme_path`. Edit colors, font, animation strength, camera punch, wind-up and recovery, or prompt text in the Inspector. The lobby's Logo slot accepts a 706 × 307 graphic. Set Background Texture, Midground and Foreground to transparent 1280 × 720 layers. Leave bleed around the edges for motion. For the new stages, the foreground overlays the actors. For Stage 1 it replaces the deck behind them.

Stage 1 uses the Mortar and Mallet slots. In the other themes, add texture keys to **Props** for `pot` and `cup` (tea), `pancake` (disco), `broom` (robot), `letter` (skyline) or `baton` (encore). Transparent art hides a procedural prop. **Buttons** can replace a whole button face by its ID, including `play`, `cal`, `settings`, `pause`, `resume`, `assist`, `retry`, `select` and `title`. **Feedback** accepts `perfect`, `good`, `early`, `late` and `miss`.

## Swap music or SFX

1. Copy an Ogg Vorbis file into `assets/audio/music/`. Set `audio_path` to a path such as `res://assets/audio/music/chase.ogg`. Use a constant BPM, specify `beats_per_bar` and leave room for the final reaction before audio ends.
2. Set `offset_ms` independently from user calibration. A positive value advances the chart. For beat zero 250 ms into the file use −250. The Conductor uses the playback position plus time since the last mix, minus output latency, plus both offsets. `lookahead_ms` schedules cues while `prompt_lead_beats` controls the visual handoff.
3. Swap paths under `sfx`. For 07–12, named effects live under `assets/audio/sfx/` with a `.wav` extension. For 01–06, each prefix above combines with `cue.wav`, `perfect.wav`, `good.wav`, `early.wav`, `late.wav`, `miss.wav` and, for Stages 2–6, `charge.wav` and `release.wav`. For example, the robot windup is `assets/audio/sfx/robo_charge.wav`. All share `assets/audio/sfx/metronome.wav` and `assets/audio/sfx/cheer.wav` unless overridden. Use short PCM16 WAVs with no leading silence. Disable compression and looping in Import, then reimport for precise cue padding.
4. To regenerate **all bundled WAVs**, run `python3 tools/generate_placeholder_audio.py` from the root. This overwrites the bundled paths. Back up custom audio first. Python is unnecessary for playback.
5. For exported builds include all resources and add `beatmaps/*.json` to Godot's non-resource export filter.

## Chart events

Time is measured in beats from zero. List events in beat order. Each plain call is one sound and one visual action. Add a separate answering event two beats later. The optional count-in consists of consecutive whole beats starting from zero.

```json
[
  {"beat": 0, "type": "count"},
  {"beat": 1, "type": "count"},
  {"beat": 2, "type": "call"},
  {"beat": 4, "type": "single"},
  {"beat": 6, "type": "call"},
  {"beat": 6.5, "type": "call", "pitch": 1.26},
  {"beat": 8, "type": "double", "spacing": 0.5},
  {"beat": 10, "type": "call", "sound": "charge"},
  {"beat": 11.5, "type": "call", "sound": "release"},
  {"beat": 12, "type": "hold_start"},
  {"beat": 13.5, "type": "hold_end"},
  {"beat": 14, "type": "call"},
  {"beat": 14.5, "type": "call"},
  {"beat": 15, "type": "call"},
  {"beat": 16, "type": "burst", "count": 3, "spacing": 0.5, "big": true}
]
```

- `call` and `single` also accept the original `cue` and `hit` names. `pitch` is a playback ratio.
- `double` gives two taps. `burst` defaults to three. Spacing defaults to half a beat. Every subdivision receives a separate judgment. Avoid overlapping inputs.
- A press and a release form one hold. Write both endpoints as above or use `{"beat":12,"type":"hold","duration":1.5}`. Duration is in beats. Keep holding the same key, mouse button or finger. Releasing early consumes the end judgment. Missing the start cannot award release credit.
- `windows_ms` gives increasing half-widths, defaulting to 45, 95 and 135 ms. `window_scale` multiplies these per event. Perfect earns 1, Good 0.75, Early/Late 0.4 and Miss 0. Each stray tap adds a miss to the denominator. Negative errors are early. `big` accents the last hit of a group.

## Arcade charts

The hub groups slots by the chart's `mode`. Slots 01–06 use `echo`, 07 uses `drums` and 12 uses `vault` on the first tab. The second tab uses `arena` and the third uses `flow`. Keep the supplied eight, two and two card layout when replacing stages. Duplicate a chart from the same mode, keep the corresponding scene, edit its fields, and put the new chart path in the intended slot. The Stage 12 chart is named `beatmaps/stage_12_custom.json`.

A chart's `characters` array determines which resources own its two actors or motifs. New assets in 07–12 use centered poses with **Sprite Scale**, **Anchor Offset** and **Tint**. Use the first slot's **Portrait** for new custom card art. The citadel uses the `drum` theme prop. In the arenas, the first character's idle texture replaces the rotating emblem and the second controls the diamond. In the ink stages the first character replaces the koi or cranes and the second's idle texture replaces the seal. Rook and Ace supply the thief and glove. The heist prop keys are `dial`, `tap`, `hold_start`, `hold_end`, `double` and `chord`. The three touch controls use the `tap`, `hold` and `double` button slots. Use transparent external art so the HUD stays visible. Turn off the appropriate procedural scenery by assigning **Background Texture**. You can also overlay **Midground** and **Foreground**. The default fonts are Lilita One for paper, Anton for geometry and heist lettering and Kaisei Tokumin for brush lettering.

### Two hands

Use **Z / A / Left** and **X / D / Right** or tap opposite halves of a touch screen. Each filled target requires one new press per hand. For `drums`, write a hollow call and its filled response. Group calls into the first half of each four-beat bar and answer in the second half. Rests have no events.

```json
[
  {"type":"call","hand":"left","beat":4},
  {"type":"call","hand":"right","beat":4.5},
  {"type":"call","hand":"chord","beat":5},
  {"type":"left","beat":6},
  {"type":"right","beat":6.5},
  {"type":"chord","beat":7,"big":true}
]
```

`sync_ms` sets the maximum spread between hands. At the default 40 ms the less accurate hand determines Perfect or Good. A lone hand, a larger spread, or borderline timing gives Half (0.5, combo broken). Missing both scores zero. A wrong hand on a single strike is a miss. Set the `left`, `right` and `chord` sound paths separately.

### HEIST GROOVE!

The `vault` chart runs on a single angled lane. Use quarter-beat multiples for sixteenths. Leave a gap between the final endpoint and the next event.

```json
[
  {"beat": 2, "type": "tap"},
  {"beat": 3, "type": "hold", "duration": 1.5},
  {"beat": 5, "type": "double", "spacing": 0.5},
  {"beat": 6, "type": "chord", "big": true}
]
```

The keyboard accepts Space, Z, X or either horizontal arrow for stars, holds and both chevron taps. Press Z + X or both arrows within `sync_ms` for slams. Tap the corresponding on-screen control and lift HOLD at the tail. Press DOUBLE twice. Touch TAP and DOUBLE simultaneously for a slam, or use both mouse buttons on TAP.

Set `approach` in beats, `kick_beats` for background accents and `phases` to ordered objects with `beat`, `name` and `energy` from 0 to 1. Each Perfect or Good advances the clean chain. From `fever_combo` (12) onward the take doubles. Other ratings break fever. Accuracy stays unmultiplied and the best take is saved separately. Use `sfx_db` for the stage trim, or M to mute. Regenerate the six noise effects with `python3 tools/generate_heist_foley.py`. See [the audio audit](docs/TRACK.md).

### Dodge & Pulse

Duplicate 08 or 09. Keep `boss` boolean, `phases` an ascending list of beat numbers starting at zero, `shield` a positive integer, `speed` in pixels per second, `dash_beats` the invulnerable dash length and `cooldown` in beats. Defaults are 365 px/s, 0.46 beats and two beats. Optional `grace_beats` sets immunity after damage, default 2.3. Attack widths are pixels. Origins, wall gap centers and opening sizes use fractions of the 1170 × 534 playfield. Angles and total turns are degrees. A burst's `rays` is an integer from 2 to 64.

```json
[
  {"type":"hazard","shape":"laser","beat":8,"warn":1.75,"duration":0.8,"width":32,"x":0.5,"y":0.5,"angle":90},
  {"type":"hazard","shape":"wall","beat":12,"warn":2,"duration":4,"width":48,"side":"left","gap":0.4,"opening":0.35},
  {"type":"hazard","shape":"ring","beat":16,"warn":1.5,"duration":4,"width":22,"x":0.5,"y":0.5},
  {"type":"hazard","shape":"saw","beat":22,"warn":2,"duration":6,"width":29,"x":0.5,"y":0.5,"angle":0,"turn":215},
  {"type":"hazard","shape":"burst","beat":30,"warn":1.6,"duration":4,"width":24,"x":0,"y":0,"rays":20}
]
```

`warn` is the number of beats before activation. `duration` is live time in beats. Walls enter from `left`, `right`, `top` or `bottom`. Simultaneous attacks are valid. A close pass within 17 pixels of danger earns one graze per attack. Rating is cleared attacks minus damage, with 0.12 per graze recovering at most half the damage, divided by total attacks. At zero shields, the run ends immediately. Sound keys include `cue`, `zap`, `graze`, `dash` and `miss`.

### Tap & Flow

Duplicate 10 or 11. Use `landscape` of `river` or `coast`, an `approach` time in beats, a `radius` in pixels and `sync_ms` for pairs. Coordinates are normalized from 0 to 1 inside the drawing area, from (84, 134) to (1196, 645) at design resolution. Two path points make a line, three a quadratic Bézier and four a cubic. The moving seal and judgment share the same curve.

```json
[
  {"type":"circle","beat":4,"x":0.2,"y":0.35},
  {"type":"slider","beat":6,"duration":2.5,"path":[[0.18,0.5],[0.36,0],[0.64,1],[0.82,0.45]]},
  {"type":"twin","beat":10,"x":0.3,"y":0.45,"x2":0.7,"y2":0.45}
]
```

Keep each slider free of overlapping targets. The initial aim must be inside the seal. Follow within 1.35 radii while holding. Tracking tolerates a brief 85 ms interruption and allows releasing in the final 75 ms near the moving seal. A linked pair accepts two opposite keys or mouse buttons over either seal. Two distinct fingers must cover opposite seals. Use `perfect`, `chord` and `hum` to replace the brush, pair strike and slider sounds.

## Progress and verification

All twelve posters are unlocked. Best accuracy, grade and a normalized score out of 100,000 (the take for Stage 12) are stored by stage ID in `user://settings.cfg` alongside volume, calibration and Cue Assist. A lower score leaves the record intact. SUPERB! starts at 90% and OK at 70%. Rebranding changes Godot's default user-data directory from Mochi Mambo! to BEAT PARADE! so existing players should calibrate once in the new app.

Run these commands in the project root. The last loop uses a POSIX shell. Each real-time run takes roughly a minute (two for the custom track) and uses a temporary settings file.

```sh
godot --headless --import
godot --headless --quit
godot --headless --script tests/run.gd
godot --headless --script tests/anthology.gd
godot --headless --script tests/controls.gd
godot --headless --script tests/arcade.gd
godot --headless --script tests/heist.gd
for stage in 1 2 3 4 5 6 7 8 9 10 11 12; do
  godot --headless --script tests/playthrough.gd -- "$stage" || exit 1
done
```
