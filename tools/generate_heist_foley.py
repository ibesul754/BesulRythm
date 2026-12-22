"""Render short, noise-only card and latch foley. No oscillators or pitched samples."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
DEST = Path(__file__).resolve().parents[1] / 'assets/audio/sfx'


def render(name, milliseconds, peak, layers):
    rng = random.Random('Rook.' + name)
    out = [0.0] * round(RATE * milliseconds * .001)
    for start, attack, decay, low, high, weight in layers:
        slow = fast = 0.
        a, b = (1 - math.exp(-math.tau * hz / RATE) for hz in (low, high))
        for i in range(round(start * RATE / 1000), len(out)):
            t = i * 1000 / RATE - start
            noise = rng.uniform(-1, 1)
            slow += a * (noise - slow)
            fast += b * (noise - fast)
            env = min(1., max(0., t / attack)) * math.exp(-t / decay)
            out[i] += weight * (fast - slow) * env * min(1, (len(out)-i) / 140)
    gain = 32767 * peak / max(map(abs, out))
    with wave.open(str(DEST / ('heist_' + name + '.wav')), 'wb') as wav:
        wav.setparams((1, 2, RATE, 0, 'NONE', ''))
        wav.writeframes(struct.pack('<%dh' % len(out), *(round(x*gain) for x in out)))


# Each band-limited noise layer has a delay, attack, decay in ms, two cutoffs and gain.
render('tap', 39, .30, [(0,.12,2.2,1650,13600,1), (1.6,.35,6,420,3800,1.15), (6,1,6,4300,9800,.36)])
render('hold_tick', 52, .19, [(0,3,11,3500,9000,.7), (9,.3,5,950,5600,1), (19,.12,4,1000,7000,.8)])
render('release', 46, .32, [(0,.14,4,450,5000,1), (5,.07,2.4,2700,12000,1.2),(6,2,8,570,3100,.45)])
render('double', 57, .31, [(0,.12,5,950,6400,1), (13,.14,3,2100,11400,.76),(15,1,8,3500,12200,.4)])
render('slam', 145, .52, [(0,.8,34,42,150,15), (1,.1,8,280,4600,1), (2,5,24,2700,10000,.54),
                          (13,.5,3,1600,6700,.57), (22,1,4,1300,7200,.47), (30,1,6,1600,9700,.35)])
render('miss', 93, .24, [(0,.9,18,48,250,3), (1,.5,9,150,560,.65)])
