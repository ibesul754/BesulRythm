# BesulRythm on Xbox Dev Mode

This is a Windows build kit for a personal sideload. Godot 4.7.2 exports a single-threaded WebGL 2 game. A small x64 WinUI 2 UWP host loads it from the package through WebView2. All gameplay stays in GDScript. The C# in `xbox_uwp/` only runs the Windows host.

**Verification boundary** — The project, game data pack, controller simulation, XML, PowerShell preflight and desktop Compatibility renderer were checked on Linux. GitHub Actions runs the Windows SDK build. Check playback and frame rate on your physical console. WebView2 availability, WebGL 2 acceleration, audio startup and latency depend on the console OS. Keep the original music licensed for your intended use.

## Update 5 rendering and audio

The Web preset packages two browser adapters. GDScript still owns the game, controller mapping, drawing commands and judgment. PaperSurface sends one display list to Canvas 2D per frame. The transparent WebGL canvas handles Godot input. The display canvas stays at 1920×1080. It caches static motifs and preserves vector detail. The game targets 60 FPS. Actual performance depends on the console and WebView runtime. Web Audio schedules decoded music and effects on the audio device clock. The original Godot rendering and mixer paths remain active on Android and desktop.

If the app is hidden or the active controller disconnects, play pauses. Release all controls on reconnect, then press Menu. All five arenas keep the dash direction and recharge status visible. The optional chart property `dash_buffer_ms` defaults to 80 for gamepad input. Set it to 0 to require a fully recharged dash.

For diagnostics press Y in any arena to show FPS and song time. On a cold launch hold LB to use the system compositor instead of requesting software compositing. This is useful if the WebView2 runtime has display issues. Calibrate again after changing audio or video setup.

The signed [Xbox 1.5 package](https://github.com/ibesul754/BesulRythm/releases/download/xbox-update-5/BesulRythm-Xbox.zip) can be installed [directly from a phone](ANDROID_XBOX.md). This app uses a new package identity and a new WebView origin. Older app saves stay with the older app. No PC is needed for the published build.

The host reports both sticks and both triggers in a single packet. At the neutral position, each stick suppresses drift below 25%. Return the stick to center between flicks. Select language, prompt lock and optional pitch correction in Settings. Web and mobile default to pitch correction off. Enabling it on Web switches to Godot's streaming mixer and costs more CPU. The three-beat resume countdown leaves the track paused until the count ends.

## 1. Prepare Windows

1. Extract the complete project to a short local path such as `C:\Games\BesulRythm`. Keep the hidden `.gdignore` in `xbox_uwp`.
2. Install **standard Godot 4.7.2** and matching export templates through **Editor → Manage Export Templates**. The standard editor is enough for the game.
3. Install **Visual Studio 2022** with the Universal Windows Platform development tools, C# UWP project support, .NET Native toolchain, MSBuild, and Windows 11 SDK **10.0.26100.0** including signing tools. In newer VS Installer versions, check the UWP components under **Windows application development**. Allow NuGet restore from nuget.org. Install the Evergreen WebView2 Runtime on the PC if needed.
4. Open **Developer PowerShell for VS 2022** at the project root. Use a Windows user account with access to its own certificate store. If Windows has marked the downloaded script as blocked, review it and unblock that file in Properties.

## 2. Export and sign

Run the following, adjusting the path to the Godot console executable.

```powershell
cd C:\Games\BesulRythm
$godot = 'C:\Tools\Godot_v4.7.2-stable_win64_console.exe'
.\xbox_uwp\build_and_sign.ps1 -ValidateOnly
.\xbox_uwp\build_and_sign.ps1 -Godot $godot
```

For a manual export, open **Project → Export → Xbox Web → Export Project**, turn off debug and save as `xbox_uwp/www/index.html`. Alternatively run these commands from the same directory.

```powershell
& $godot --headless --path . --import
& $godot --headless --path . --export-release "Xbox Web" xbox_uwp/www/index.html
.\xbox_uwp\build_and_sign.ps1
```

Godot reads the **root** `export_presets.cfg`. The copy under `xbox_uwp/` is a backup. Keep all the generated files together, including worklet scripts. The single-thread preset needs no COOP/COEP headers. Keep `beatmaps/*.json` in its include filter. Test via Godot's Web preview or a local HTTP server, since a direct file URL blocks normal browser loading.

The script restores NuGet packages and compiles the host with MSBuild. It uses MakeAppx on the compiled payload with the resolved manifest and resource index, then SignTool with SHA-256. An unsigned HTML folder cannot launch as a UWP app. Check these outputs under `xbox_uwp\dist\`.

| Output | Use |
| --- | --- |
| `BesulRythm.appx` | Signed x64 application |
| `BesulRythm.cer` | Public test signing certificate |
| `Dependencies\x64\` | Framework packages emitted by MSBuild, including applicable .NET Native, VCLibs and WinUI dependencies |

The default development identity is `BesulRythm.Dev` with publisher `CN=BesulRythm Dev`. The script reuses its non-exportable test key in `Cert:\CurrentUser\My`. To select an existing signing identity, match the manifest publisher exactly and pass `-Thumbprint <hex>`. Keep private keys off the console and out of source control. Increment the manifest version for upgrades, for example `1.0.1.0`. Keep the same name, publisher and signing key to preserve saves.

## 3. Sideload on Xbox

1. Activate **Xbox Developer Mode**, switch to it and update the console. In **Dev Home → Remote Access Settings** enable Xbox Device Portal and configure its credentials. Connect the PC and Xbox to the same trusted LAN.
2. Open the address displayed by Dev Home, usually `https://<XBOX_IP>:11443`. Check the IP before accepting a local portal certificate prompt. That HTTPS certificate is separate from the app's signing certificate.
3. In **My games & apps → Add** (or **Deploy apps**), select `BesulRythm.appx`. Supply `BesulRythm.cer` in the signing certificate field if offered. Some Dev Mode builds only show package and dependency selectors. Use the dependency step for the required **x64** and neutral framework packages from `dist\Dependencies`. Never put a certificate into the dependency list.
4. Select **Start** or **Deploy**. For a missing framework error, match the name, version and architecture in the deployment log. If the portal rejects a test signature and offers no certificate workflow, deploy through Visual Studio's **Remote Machine** target with the console's Dev Home pairing PIN.
5. In **Dev Home**, highlight **BesulRythm**, press **View → App details**, set **App type → Game** if offered, then fully close and relaunch. This requests the higher resource budget. If WebView2 fails in Game mode, try **App** for comparison and check the OS and runtime first.
6. Press **A** on Play. In Stage Select, **LB/RB** switch categories. **HEIST GROOVE!** opens the fourth tab. **SABER SLASH!** is the fifth tab. Confirm the controller, sound, and save restoration after relaunch before relying on this build.

## 4. Controller and TV setup

| Screen or stages | Xbox controls |
| --- | --- |
| Menus, pause and results | D-pad or left stick moves focus. **A** selects, **B** goes back. In Settings choose a minus or plus with left/right and press A. |
| Stage Select | **LB / RB** changes category. **A** opens the focused card. **X** cycles filters. **Y** chooses a random match. **LT** toggles FULL/SHORT for songs with an edit, **RT** stars a card, **Menu** cycles speed and **View** toggles No Fail. |
| All stages | **Menu (Start)** pauses or resumes. **B** also pauses outside Saber Slash, where it slices right. **View** restarts during play, pause or results. |
| 1–6, 13 · Call & Response | **A / RT** or **X / LT** answers. For a sustain, keep the same control down until the release mark. **Y** toggles Cue Assist. |
| 7, 14 · Two hands | **X / LT / LB** left, **A / RT / RB** right. **X+A**, **LT+RT** or **LB+RB** within 40 ms for gold slams. |
| 8–9, 15–17 · Dodge & Pulse | Left stick for variable speed or D-pad for eight directions. **A / RT / RB** dashes along movement or the last heading. |
| 10, 11, 19 · Beat Brawl! | **A / LT** parry, **X / RB / RT** counter. **A+X** or **LT+RT** clashes. In Chase hold **RT** for sustains. |
| 12, 18, 20, 21 · Soundtracks | **A** taps, **RT** holds, **X / RB** twice for doubles, **LT+RT** or **LB+RB** for chords. Y toggles Price foley. |
| 22–25 · Saber Slash | Left stick or D-pad for the left hand, right stick or Y up, A down, X left, B right for the right. LT+RT for twins. LB/RB for walls. |
| Pause | **Up / Down** chooses the control. **Left / Right** adjusts timing, sound level or speed. **A** confirms. |

- **Calibration** — Enable the TV's low-latency picture mode. Select **Calibrate Audio** and press **A** with ten clicks. The median correction applies across all stages. Settings adjusts it in 5 ms increments within ±500 ms. Recalibrate after changing HDMI, TV or soundbar routing. The conductor reads Web Audio playback time on Xbox and mixer playback position plus time since mix on native targets. It applies output latency and both offsets. A browser cannot measure downstream display and soundbar processing.
- **Display** — The 1280×720 logical layout scales to a 16:9 display. A 5% safe area leaves 96 horizontal and 54 vertical pixels per edge at 1080p. Change `parade/tv_margin` in `project.godot`. Controller use activates the inset on desktop too. Pointer coordinates stay aligned.
- **Resources** — The Web preset's data pack is about 92 MiB before the WebAssembly engine. Songs load on selection and the game releases the previous stage's song. WebView2, the WebAssembly heap, decoded audio and GPU buffers add memory beyond the pack. Measure memory and frame pacing in Device Portal on stages 9, 11, 12, 17 and 20. Test both fresh launch and repeated retries.
- **Host** — The package uses the local origin `https://besulrythm.example/`, mapped to `www`. It uses the first Windows.Gaming.Input gamepad and sends both triggers in one reading. The browser gamepad path is suppressed while the bridge is active. No server is required on the PC. If the WebGL 2 context or audio is unavailable, test the same files in Edge, confirm WebView2 on the target OS and check the portal logs. A Windows desktop EXE cannot be sideloaded onto Xbox.

## PC alternative and references

For a Windows-only build add a **Windows Desktop** x86_64 preset in Godot, export the EXE with its PCK or embed it, then optionally use the MSIX Packaging Tool for Windows PCs. Keep this separate from the Xbox wrapper.

- [Microsoft WinUI 2 UWP WebView2 guide](https://learn.microsoft.com/microsoft-edge/webview2/get-started/winui2)
- [Microsoft's Xbox WebView2 host sample](https://github.com/microsoft/Media-App-Samples-for-XBOX/tree/main/WebView2/cs/JavaScriptVideoSample)
- [Xbox Device Portal](https://learn.microsoft.com/windows/uwp/xbox-apps/device-portal-xbox)
- [Godot Web exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
