# BesulRythm · Update 5

Open `project.godot` in Godot 4.7.2 and let the assets import. F5 runs the arcade.

## Stage index

Poster order comes from `parade/stages` in `project.godot`. Slot NN uses `beatmaps/stage_NN.json` and `scenes/stages/stage_NN.tscn`. Keep the suffix in `beatmaps/stage_12_custom.json`. The paths below are relative to `assets/audio/music/`, `resources/themes/` and `resources/characters/` respectively.

### CALL & RESPONSE

| Slot | Stage | BPM | Song | Theme | Characters |
|---|---|---:|---|---|---|
| 01 | Mochi Mambo! | 120 | `stage_01.wav` | default_theme.tres | Kinako.tres, Momo.tres |
| 02 | Tea Time Tide | 88 | `stage_02_tea.wav` | tea.tres | Miso.tres, Pip.tres |
| 03 | Disco Flip! | 112 | `stage_03_disco.wav` | disco.tres | Inky.tres, Sunny.tres |
| 04 | Robo-Sweep! | 128 | `stage_04_robo.wav` | robo.tres | Speck.tres, Zip.tres |
| 05 | Skyline Courier! | 142 | `stage_05_skyline.wav` | skyline.tres | Gus.tres, Dash.tres |
| 06 | Encore Express! | 150 | `stage_06_encore.wav` | encore.tres | Cymbal.tres, Maestro.tres |
| 07 | Twin-Drum Citadel! | 156 | `stage_07_citadel.wav` | citadel.tres | Raika.tres, Den.tres |
| 13 | Sushi Shuffle! | 134 | `stage_13_sushi.wav` | sushi.tres | Nori.tres, Tako.tres |
| 14 | Thunder Bell! | 154 | `stage_14_bell.wav` | bell.tres | Rin.tres, Ponta.tres |

### DODGE & PULSE

| Slot | Stage | BPM | Song | Theme | Characters |
|---|---|---:|---|---|---|
| 08 | Prism Riot! | 138 | `stage_08_prism.wav` | prism.tres | Prism.tres, Delta.tres |
| 09 | Monolith Zero! | 162 | `stage_09_monolith.wav` | monolith.tres | Monolith.tres, Delta.tres |
| 15 | Vector Surge! | 142 | `stage_15_vector.wav` | vector.tres | Vector.tres, Kite.tres |
| 16 | Kinetic Lattice! | 156 | `stage_16_lattice.wav` | lattice.tres | Lattice.tres, Kite.tres |
| 17 | Eclipse Core! | 168 | `stage_17_eclipse.wav` | eclipse.tres | Eclipse.tres, Kite.tres |

### BEAT BRAWL!

| Slot | Stage | BPM | Song | Theme | Characters |
|---|---|---:|---|---|---|
| 10 | Iron Tempo! | 140 | `stage_10_iron.wav` | iron.tres | Shutter.tres, Tanto.tres |
| 11 | Brass Tyrant! | 158 | `stage_11_brass.wav` | brass.tres | Boiler.tres, Rivet.tres |

### ICONIC SOUNDTRACKS

| Slot | Stage | BPM | Song | Theme | Characters |
|---|---|---:|---|---|---|
| 12 | HEIST GROOVE! (Price) | 91.998496 | `custom_track.mp3` | heist.tres | Rook.tres, Ace.tres |
| 18 | Specialist | 115 | `p4_specialist.mp3` | specialist.tres | Slide.tres, Disco.tres |
| 19 | Chase | 112 | `jojo_chase.mp3` | chase.tres | Vandal.tres, Bolt.tres |
| 20 | Memories of You | 112 | `p3_memories_of_you.mp3` | memory.tres | Skiff.tres, Moon.tres |
| 21 | Super Mario Theme | 100.1647 | `super_mario_theme.mp3` | toy.tres | Pogo.tres, Bud.tres |

### SABER SLASH!

| Slot | Track | BPM | Music file | Theme | Scene style |
| --- | --- | --- | --- | --- | --- |
| 22 | Trigger Happy Havoc | 128 | `dr1_trigger_happy_havoc.mp3` | verdict.tres | verdict |
| 23 | OSHIOKI Fly Helicopter | 128 → 130 | `dr2_oshioki_fly_helicopter.mp3` | rotor.tres | rotor |
| 24 | Stranger Than Heaven | 97 | `stranger_than_heaven.mp3` | street.tres | street |
| 25 | The Whims of Fate | 122 | `p5_whims_of_fate.mp3` | velvet.tres | velvet |

These four charts use `LeftBlade.tres` and `RightBlade.tres`. Use the first portrait to replace the poster illustration. Each chart supplies its own `title`, `mood`, `hint`, `scene_path`, `theme_path`, `characters`, `audio_path`, `sfx` and events. Keep each `id` unique. Change it when replacing a chart if you want a fresh record. The lobby uses `resources/themes/parade.tres` and the first chart's `menu_path` and `menu_bpm`. The supplied loop is `assets/audio/music/menu.wav`.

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
3. Swap paths under `sfx`. For 07–21, named effects live under `assets/audio/sfx/` with a `.wav` extension. For 01–06, each themed prefix combines with `cue.wav`, `perfect.wav`, `good.wav`, `early.wav`, `late.wav`, `miss.wav` and, for Stages 2–6, `charge.wav` and `release.wav`. For example, the robot windup is `assets/audio/sfx/robo_charge.wav`. All share `assets/audio/sfx/metronome.wav` and `assets/audio/sfx/cheer.wav` unless overridden. Use short PCM16 WAVs with no leading silence. Disable compression and looping in Import, then reimport for precise cue padding.
4. To regenerate the older procedural WAVs, run `python3 tools/generate_placeholder_audio.py` from the root. This overwrites the bundled paths. Back up custom audio first. Python is unnecessary for playback.
5. For exported builds include all resources and add `beatmaps/*.json,locales/*.json` to Godot's non-resource export filter.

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

Set `mode` to `echo` or `drums` for the first mode, `arena` for the second, `brawl` for duels, `vault` for a soundtrack lane or `saber` for directional slicing. Set `iconic` to true for a duel in the soundtrack category. The `style` selects artwork within a shared scene. Keep `difficulty` as NORMAL, HARD or BOSS. A Normal-Hard mood can match either difficulty filter.

The first CharacterConfig supplies the lead motif. The second supplies the partner, adversary or controllable character. In the newer stages use centered PNGs. The `portrait` property independently replaces the sleeve illustration.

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

A `diamond` uses normalized `x` and `y` plus the same warning, duration and width fields as a ring. The collision surface shrinks along the four diagonals. Set `dash_buffer_ms` to change the gamepad grace period at the end of cooldown.

### Beat Brawl!

Start from `beatmaps/stage_10.json`. Set `shield`, `boss_hp`, `finisher_bonus`, `approach` and `sync_ms`. Keep attacks sorted and leave enough space between playable endpoints. Telegraph each attack one beat in advance. A feint is a visual and sound decoy. Ignore it. A phase change changes the round without consuming a button.

```json
[
  {"beat":0,"type":"phase_change","phase":1},
  {"beat":1,"type":"telegraph","action":"parry"},
  {"beat":2,"type":"parry"},
  {"beat":3,"type":"feint"},
  {"beat":4,"type":"telegraph","action":"counter"},
  {"beat":5,"type":"counter"},
  {"beat":7,"type":"telegraph","action":"clash"},
  {"beat":8,"type":"clash","big":true,"finisher":true}
]
```

A parry deals 1 damage, a counter 3 and a clash 9. An incomplete chord or miss loses a shield. Early and late hits deal reduced damage. Only the final clash can finish the fight, adding the configured bonus. A successful strike needs to reduce HP to zero. Use small health values for short test charts. Chase also uses `double` for two counters and `hold` with a duration in beats. Use `parry`, `counter`, `clash`, `cue`, `feint` and `miss` in `sfx` to replace the sound design.

### Soundtrack files and timing

The nine source MP3 filenames are in the soundtrack and slicing tables above. Memories of You is the supplied instrumental AAC converted to stereo 192 kbps MP3. When replacing it, measure the new gapless decode. The toy stage uses `call` events on the first four beats of each eight-beat phrase. For a two-note answer, include both call attacks. The other lane maps use `tap`, `double`, `hold` and `chord` as in Stage 12. Set `sfx_db` to a nonpositive trim. The custom foley banks live under `assets/audio/sfx/` with prefixes `heist_`, `snap_`, `rim_`, `petal_` and `block_`.

See [the section and level audit](docs/SOUNDTRACKS.md) and [Price timing notes](docs/TRACK.md). Run `python3 tools/audit_soundtracks.py` with FFmpeg, NumPy and SciPy to repeat the measurements. The reported first attack and the beat-zero alignment may differ when a song opens with a pickup. Use negative `offset_ms` for a downbeat after the start of the file. Keep Xbox music as MP3 or PCM16 WAV with import compression disabled so the Web Audio clock handles it.

### Authoring directional slices

Copy `beatmaps/stage_22.json` and register the path in the stage list. Keep `mode` as `saber`. Use one of the four styles in the table and a matching scene. Set `approach` in beats, then list chapter markers in `phases` with increasing `beat`, a `name` and `energy` from 0 to 1. The event clock uses absolute source beats.

```json
[
  {"beat": 4, "type": "slice", "hand": 0, "lane": 1, "direction": "up"},
  {"beat": 6, "type": "arc", "hand": 1, "lane": 3, "direction": "right", "duration": 1.5, "end_direction": "down"},
  {"beat": 9, "type": "wall", "direction": "left"},
  {"beat": 12, "type": "twin", "left": "down", "right": "up", "big": true}
]
```

- Lanes 0 and 1 belong to hand 0, lanes 2 and 3 to hand 1. Directions are `up`, `down`, `left` or `right`. Each arc scores both its start and its endpoint. Keep subsequent notes clear of the arc.
- A wall arrow names the safe direction. A twin allows 40 real milliseconds between hands. Trigger pairs bypass direction only on twins. The speed multiplier never tightens real-time judgment windows.
- Use WASD and arrows, or Q/E and Z/X as quick left/right strikes. Flick each stick from neutral or use D-pad and Y/A/X/B in up/down/left/right order. Use LB/RB to dodge. On touch, begin on the corresponding screen half and swipe toward the arrow. Swipe both sides for twins.
- Adjust `sfx_db` and the `sfx` paths for the short mono foley in `assets/audio/sfx/{slice,split,wind,tick}.wav`. A tempo change uses `tempo_map` with ascending `{"beat":0,"second":0.132}` anchors. The first second should match negative offset in seconds. Section 23 uses dedicated transition anchors. Track 24 places its opening hits on individual transients before the band enters.

### Full, short and previews

Use `short_start_sec`, `short_end_sec` and `preview_sec` as source-file seconds, independent of speed. For example, Stage 22 starts at 7.719 and ends at 82.719. Keep the edit 60–80 seconds and within the recording. The conductor seeks into the same source, preserves beat numbers, reserves 1.35 seconds for approach, filters out partial pairs and sustains, and fades over the last two seconds. Verify the cut still contains the finisher on duels. All nine soundtrack files have edits, including the 78.68 s helicopter track. A preview starts after a short focus delay and fades out in about seven seconds.

### Typography and language

Switch in Settings. The English source strings map to uppercase keys in `locales/ar.json`. Add each new title, phase, button and callout there. Keep Arabic in logical reading order. Godot TextServer and WebView2 shape it at render time. Keep button codes such as LT intact.

Use `assets/fonts/arabic_display.ttf` (Changa ExtraBold) for the logo, headers, stage titles and large callouts. Use `assets/fonts/arabic_ui.ttf` (Cairo Bold) for smaller labels. If one is missing, the other fills both roles. Without either, the game requests a bold Arabic-capable system sans font, preferring Noto Kufi Arabic and Noto Sans Arabic. Include both files for predictable offline results.

## Progress and verification

Pause for the per-stage timing trim (−150 to +150 ms), volume, mute, hit timing readout or speed. Select 0.75×, 0.85×, 1×, 1.15×, 1.25× or 1.5×. The optional Music bus pitch shift scales by the reciprocal speed. It defaults on for desktop and off for Web and mobile. Toggle Beat Tick in Settings or Pause. Resume counts three beats before audio restarts. A clear at 1.15× or above throughout earns TURBO. Changing to 0.75× or 0.85× makes the whole run unranked, even after switching back. Restart at 1× for a ranked attempt. Settings includes an input prompt lock. AUTO ignores small stick motion and debounces device changes for 1.15 seconds. In the hub use X or F to cycle filters and Y or R for a surprise within your filtered category.

On the card bar use C/LT to switch edits, V/Menu for speed, S/RT to star and N/View for unranked No Fail. Favorites are filtered within each category. Short scores use the chart ID plus `:short`. The original ID holds the full record.

`user://settings.cfg` keeps shared sound options, stage trims, input preferences, filter and best results by chart ID. Slots 10 and 11 have new IDs. Old results from those slots are removed on migration. Other records are retained.

```sh
godot --headless --import
godot --headless --quit
for test in run controls anthology arcade heist xbox update4 update5; do
  godot --headless --script tests/$test.gd || exit 1
done
godot --headless --max-fps 100 --script tests/playthrough.gd -- 10
```

The last test plays the selected chart in real time. Change 10 to a slot from 1 through 25.
