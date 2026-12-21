# Mochi Mambo!

Kinako (gold) plays two beats. Repeat that rhythm with Momo (white) two beats later. On the practice strip, let the red calls pass and tap when the mint faces reach the white ring.

## Run

Use the standard Godot 4 build (4.4+ for typed dictionaries, tested on 4.7.2). Import `project.godot`, wait for the asset scan and press **F5**. From a fresh checkout you can also run these in the project directory.

```sh
godot --headless --import
godot
```

- Tap with **Space**, **Enter**, **Z**, **X**, left click or touch. The menu supports arrows and Enter.
- **Esc** pauses or resumes, **R** restarts and **A** toggles Cue Assist. You can also use the on-screen buttons.
- **Calibrate Audio** takes ten taps by default. Tap to the sound. The game saves the negative median error in `user://settings.cfg`. Settings provides 5 ms adjustments and independent music and effects levels.

## Replace the rabbits

1. Drop transparent PNGs into `assets/sprites/Kinako/` (caller) or `assets/sprites/Momo/` (player). Use any subset of `idle.png`, `anticipation.png`, `hit.png`, `good.png`, `miss.png` and `celebrate.png`. Wait for import and restart the scene. Each absent pose uses the procedural rig.
2. For direct control, open the matching file in `resources/characters/`. Drag textures onto individual pose slots. Explicit textures take priority over the folder. Clear **Sprite Folder** to disable automatic lookup. Avoid leaving broken external references in a resource. A broken dependency causes the whole resource to fall back to defaults.
3. Draw facing inward as shown on screen, including the held mallet. The mortar is separate. Start with a roughly 320 × 450 canvas, feet at bottom center. **Sprite Scale**, **Anchor Offset** (pixels, positive down/right) and **Tint** affect PNG art. Squash and wind-up still apply. Perfect uses hit, partial hits use good.
4. For another cast, duplicate the resources, set display names and folders, then edit the chart's `characters` array in caller, player order.

## Replace the stage

1. Duplicate `resources/themes/default_theme.tres` and set `theme_path` in the chart. Select the resource in Godot to edit its exported properties. The palette, feedback colors, font and decorative motion are all there.
2. Background Texture, Midground and Foreground replace sky, hills and deck respectively. Use 1280 × 720 art with transparency where needed. All three sit behind the actors. Allow a little bleed at the edges for beat movement. A null slot draws its original layer. A transparent PNG hides it.
3. Logo uses 600 × 306. Mortar and mallet use 186 × 163 and 238 × 130. The right-hand props mirror automatically. Sparkle, Panel, Cue Token and Hit Token accept textures too. To replace complete button faces, add image entries in the Buttons dictionary using IDs such as `play`, `settings`, `cal`, `pause`, `resume`, `retry`, `assist`, `title` or `back`. Feedback accepts `perfect`, `good`, `early`, `late`, `miss`.
4. Adjust Beat Pulse, Camera Shake, Windup Beats, impact recovery, hitstop, prompt text, assist spacing and combo accents in the same resource. Hitstop holds the impact pose while music and judgment continue.

## Add music and a chart

1. Copy an Ogg Vorbis song into `assets/audio/music/` and let Godot import it. Duplicate `beatmaps/stage_01.json` as `beatmaps/beatmap.json`. Set a new `id`, `title`, `audio_path` (e.g. `res://assets/audio/music/my_song.ogg`), `bpm`, `beats_per_bar` and `offset_ms`. Use a constant tempo. The title screen uses `menu_path` and `menu_bpm`, preferably a whole-bar loop.
2. Replace `events` with a beat-sorted array. Beat zero is the start of the chart. Optional count events occupy consecutive whole beats from zero. Each cue plays once. Each hit expects one tap. Place each answering hit two beats after its cue to keep the supplied game's rule. Fractional beats work directly. Leave space at the end of the audio for the last timing window and reaction.

```json
[
  {"beat": 0, "type": "count"},
  {"beat": 1, "type": "count"},
  {"beat": 2, "type": "cue", "pattern": "pair"},
  {"beat": 2.5, "type": "cue", "pitch": 1.12},
  {"beat": 4, "type": "hit", "window_scale": 1.0},
  {"beat": 4.5, "type": "hit", "big": true}
]
```

3. In `project.godot`, change `stage_path` under `[mambo]` to `"res://beatmaps/beatmap.json"`. Restart. For exports, include all resources and add `beatmaps/*.json` to the non-resource export filter.
4. Change paths under `sfx` for new sounds. Use short PCM16 WAVs with no leading silence. In Import set Compress Mode to Disabled, Loop Mode to Disabled, then Reimport. This keeps sample padding available for precise cue scheduling in exported builds. `pitch` is a playback ratio and `pattern` is a descriptive label. `calibration_bpm` sets the click rate and `calibration_taps` accepts 8–12.
5. Run `python3 tools/generate_placeholder_audio.py` from the project root only to restore the original WAVs. It overwrites the shipped WAV paths. Python is unnecessary for playback.

## Timing and scoring

- Song time uses the audio playback head, time since the last mix, output latency and the two signed offsets. A positive `offset_ms` advances the chart. For beat zero 250 ms into the recording use **−250**. Keep player calibration separate. `lookahead_ms` controls sound scheduling, and `prompt_lead_beats` controls the visual handoff.
- Set `windows_ms` to three increasing positive half-widths. The defaults are **45 / 95 / 135**. A note's `window_scale` multiplies all three. The closest eligible unplayed hit wins. Negative timing errors mean early. Each accepted tap gets a dot on the results bar. The colored bands indicate the base windows.
- Perfect, Good and Early/Late earn 1, 0.75 and 0.4 points. An expired note scores zero. A stray tap breaks the combo and adds a miss to the denominator. Accuracy is points divided by expected hits plus strays. SUPERB! starts at 90%, OK at 70%.
- A missing song gets a silent audio clock. A missing SFX uses its bundled file if available. Malformed charts fall back to the default chart or a practice pattern. Inspect Godot's output for warnings.

## Verify

After import, run the startup check and fast unit suite. The optional real-time integration test uses a separate user-data directory on Linux because it saves a simulated calibration.

```sh
godot --headless --quit
godot --headless --script tests/run.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/playthrough.gd
```

The included Lilita One typeface is by Juan Montoreano. See `assets/fonts/OFL.txt` for the SIL Open Font License.
