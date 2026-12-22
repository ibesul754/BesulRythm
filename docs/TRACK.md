# The Midnight Mint

The MP3's tags identify **Price** by Shoji Meguro. The walking bass, bright offbeat attacks and two distinct peaks suggested a safecracking duet. The rhythm reference was **Persona 5: Dancing in Starlight**, especially the way a player can read simultaneous accents in peripheral vision. The original scene uses engraved banknote curves, a six-leaf vault shutter and two top-hatted magpies, Penny and Farthing. Their two arcs carry coins toward the side locks. Stars mark simultaneous strikes.

## Playback clock

- File duration from FFprobe is 109.583673 seconds. The gapless decode contains 4,831,008 stereo frames at 44,100 Hz, or 109.546666667 seconds. Godot plays the MP3 directly. The extra container time is not part of the beat grid.
- The quarter-note pulse is 92.00 BPM in 4/4. Each beat lasts 0.652173913 seconds. Beat zero is 0.060 seconds into the decoded stream, so the chart uses `offset_ms = -60`. The first audible pickup near 0.386 seconds is half a beat later.
- The score uses 40 bars and a final strike. 117 left, 113 right and 47 simultaneous targets make 277 judgments. The first response is at 1.371 seconds. The last chord at 104.405 seconds opens the vault for the decay. There are no taps over the silent end.
- Each phrase was written on a sixteenth-note grid with space for pickups and rests. Nearby detected attacks were used only within 22 ms of a written slot. Decimal beats preserve those small shifts. The quiet section opens out into single beats before the runs resume.

## Measurements

The offline audit decodes a mono copy at 16 kHz. It computes positive log spectral flux over 64 ms Hann windows every 5 ms, detects peaks at least 85 ms apart and adds 9 ms to account for the window's early response. It tests sixteenth-note alignment for quarter-note tempos from 80.00 to 169.99 BPM in 0.01 BPM steps. The strongest weighted phase concentration was 0.9338 at 92.00 BPM. The 531 peaks are sound transients, including subdivisions that the player need not hit.

The table gives seconds from the decoded start and mean RMS levels in dBFS. The loudest complete one-second interval was 58–59 seconds at −7.508 dBFS. The chart's `energy` values are art direction controls, separate from measured loudness.

```text
Chapter             Start       End     dBFS   Peaks   Notes  Chords
Casing              0.060    10.495  -10.295     54      20       1
Picklocks          10.495    20.930   -9.437     53      26       3
The tell           20.930    31.364   -9.447     56      26       3
Tumblers           31.364    41.799   -9.696     53      30       6
Alarm              41.799    52.234   -8.407     52      32       6
Lockdown           52.234    62.669   -8.101     43      35       9
In the vents       62.669    83.538   -9.872    106      46       6
Second key         83.538    93.973   -9.272     57      30       7
Break in           93.973   104.408   -8.929     55      32       6
Payday            104.408   109.547  -16.994      2       0       0
```

To repeat the measurements, run `python3 tools/analyze_custom_track.py` with FFmpeg, FFprobe, NumPy and SciPy available. This optional audit reads the MP3 and JSON without modifying either. The WAV generator uses only Python's standard library.
