# HEIST GROOVE! • Price

The source MP3 is credited to Shoji Meguro. The public chart uses the original decoded recording with no time stretching or re-encoding.

## Timing

The first percussive attack crosses a mono absolute amplitude of 0.01 at 0.385510 s. Godot's independent left-channel decode crosses it at 0.385601 s. This is a pickup, half a beat after an implied silent count at 0.059418 s. The chart starts its clock at the audible attack with `offset_ms = -385.51`. Its first scored tap is at 1.75 beats, about 1.527 s into the file. A bar accent after the pickup lies at a half-integer chart beat.

A spectral-flux autocorrelation peak near 652 ms and a bar repeat near 2.609 s indicate 92 BPM in 4/4. A weighted scan of sixteenth positions at 0.01 BPM resolution independently selects 92.00. A least-squares fit of eight recurring drum attacks spanning beats 32–160 estimates **91.998496 BPM** for this decode. The chart uses that fitted value. The difference from 92 BPM is less than two milliseconds over the song. The playable changes come mainly from recharting the phrases and removing the old per-note timing shifts.

There are 203 gestures with 232 judgments. Each of the 20 double pairs has two strikes and each of the nine holds has a press and release. The 14 slams need both hands within 40 ms. Every endpoint lands on the measured sixteenth grid. The last slam is at 104.409 s. The remaining tail is unscored.

## Arrangement

The first audible attack already has bass energy. Bass Line marks the first full groove change. Laser Grid brings brighter high percussion, The Pick pulls back and Break In starts the big chorus. The loudest whole second, 58–59 s at −7.508 dBFS, is in Red Alert. Lay Low is the quieter bridge. Getaway and Last Job build to the final hit.

Measurements use mono RMS levels in dBFS. Peaks are detected attacks and notes count gesture starts. Chapter names and the visual energy values in the JSON are design choices.

```text
Container 109.583673 s | Decoded 109.546666667 s | 44100 Hz
First attack 0.385510 s | 8 markers | fitted tempo 91.998496 BPM
531 peaks | 92.00 BPM | sixteenth concentration 0.9338
232 endpoints on the measured sixteenth grid
Loudest full second 58 s at -7.508 dBFS
Chapter             Start       End     dBFS   Peaks   Notes  Chords
COLD OPEN           0.386    10.494  -10.158     53      14       0
BASS LINE          10.494    20.929   -9.437     53      20       1
LASER GRID         20.929    31.364   -9.447     56      22       1
THE PICK           31.364    41.799   -9.696     53      20       1
BREAK IN           41.799    52.234   -8.407     52      22       2
RED ALERT          52.234    62.669   -8.101     43      22       2
LAY LOW            62.669    83.539   -9.872    106      34       2
GETAWAY            83.539    93.974   -9.272     57      22       2
LAST JOB           93.974   104.409   -8.928     55      26       2
CLEAN EXIT        104.409   109.547  -17.007      2       1       1
```

Run `python3 tools/analyze_custom_track.py` with FFmpeg, FFprobe, NumPy and SciPy to repeat the audit. The foley generator uses only Python's standard library. The six effects are filtered noise bursts with a further −7 dB trim in the game. The SFX switch affects this stage alone.
