# BEAT PARADE! from an Android phone

Use Godot Android to play or edit the project. Import project.godot in the extracted project folder and press Play. The GitHub build uses the saved files on GitHub, so changes made only on your phone will stay on your phone.

## Update 4 · Xbox 1.4

The second tab uses the left stick or D-pad to steer the diamond. A, RB or RT dashes. Press Y in any arena to toggle a frame rate and song-time readout. Use the active TV or soundbar and calibrate again after the update.

The small gold arrow shows where your next dash will go. A press in the last 80 ms of recharge queues one dash. If a pad disconnects or the app is hidden during play, reconnect, release all controls and press Menu to resume. The WebView draws at a fixed 1920×1080. Open Pause to adjust timing or practice speed. Use LB/RB to switch between four categories, X to filter and Y for a surprise stage.

Install the update over the existing copy first. If a new certificate is requested, use the one included with this build in the Xbox portal. Removing the old app can erase saves. If WebView2 shows a black screen or performs worse, fully quit the game, hold LB before launching it, and release LB when the logo appears to try the system compositor.

## Get the Xbox package

[Download the signed Update 4 ZIP](https://github.com/ibesul754/BesulRythm/releases/download/xbox-update-4/Beat-Parade-Xbox.zip) and extract it on your phone. You can also build a fresh package with GitHub Actions.

1. In Chrome, sign into GitHub and visit https://github.com/ibesul754/BesulRythm/actions/workflows/xbox.yml
2. Open a successful Xbox Dev Mode run and download Beat-Parade-Xbox under Artifacts. If needed, enable Desktop site in Chrome. For a fresh build choose Run workflow, main, Run workflow.
3. Extract the ZIP with Files by Google. Keep BeatParade.appx intact. The .cer is the public app certificate. A fresh runner creates a new development signing key for every build. Keep the files from one run together. Changing signing keys may require a reinstall that can erase local saves.

## Install using your phone

1. Connect the phone to the same private network as the Xbox. In Xbox Dev Home enable Device Portal under Remote Access Settings and set its login.
2. In Chrome open the HTTPS address shown in Dev Home, usually https://XBOX_IP:11443 with your console's local IP. Verify the address and sign in. Turn on Desktop site if the upload buttons are hidden.
3. Choose My games & apps > Add, pick BeatParade.appx, then add the required x64 or neutral dependency packages from the extracted Dependencies folder. Supply BeatParade.cer only if the portal has a certificate field. Do not install it on Android.
4. Start deployment. After a successful install, highlight BEAT PARADE! in Dev Home and press View > App details > App type > Game if available. Relaunch the game. Use A to confirm and B to go back. Calibrate Audio with ten A presses before playing.
5. If deployment fails, keep the portal error code and the name of any missing framework. Xbox OS, WebView2 and WebGL 2 support must be tested on your console.
