# Mochi Mambo!

A one-button rhythm game built with Godot 4 and typed GDScript. Kinako pounds out a rhythm with a wooden mallet. Help Momo repeat it two beats later.

![Momo lands a perfect hit while Kinako watches](docs/gameplay.png)

## Play

Download or clone this repository. Import `project.godot` in Godot 4.4 or newer, wait for the assets to import, then press **F5**. The 52-second track and sound effects are included.

Watch the strip at the bottom of the screen. Let the red calls pass, then tap when each mint face reaches the white ring.

| Action | Controls |
| --- | --- |
| Strike | Space, Enter, Z, X, left click or touch |
| Pause or resume | Esc |
| Restart | R |
| Toggle Cue Assist | A |

If your taps consistently land early or late, choose **Calibrate Audio** on the title screen and tap along with the clicks.

## Customize and test

See [CUSTOMIZING.md](CUSTOMIZING.md) for character art, themes, Ogg music, JSON beatmaps, timing windows and the automated playthrough.

Run the startup and unit checks from the project root with Godot on your PATH.

```sh
godot --headless --import
godot --headless --quit
godot --headless --script tests/run.gd
```

The bundled Lilita One typeface is by Juan Montoreano and is distributed under the [SIL Open Font License](assets/fonts/OFL.txt).
