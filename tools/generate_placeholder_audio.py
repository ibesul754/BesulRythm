"""Run from the project root. Original 120 BPM arrangement, mono PCM16."""
import wave
import math
import struct

RATE = 32000
TAU = math.tau
seed = 58


def mix(track, beat, length, voice, gain=1, note=60):
    global seed
    start = round(beat * RATE / 2)
    freq = 440 * 2 ** ((note - 69) / 12)
    for i in range(min(round(length * RATE), len(track) - start)):
        t = i / RATE
        a = TAU * freq * t
        s, exp = math.sin, math.exp
        seed = (1664525 * seed + 1013904223) & 0xffffffff
        noise = seed / 2147483648 - 1
        if voice == 'kick':
            v = exp(-14*t) * s(325*t + 12*(1-exp(-58*t))) + .25*noise*exp(-300*t)
        elif voice == 'rim':
            v = exp(-29*t) * (.73*noise + s(1180*t+2*s(630*t))*.58)
        elif voice == 'hat':
            v = exp(-54*t) * (noise*.78 + .22*s(36000*t))
        elif voice == 'bass':
            v = (.78*s(a)+.28*s(2*a)+.1*s(3*a))*exp(-5*t)*min(1, t*200)
        elif voice == 'keys':
            v = s(a+.56*s(2*a)*exp(-22*t))*exp(-10*t)*min(1, t*550)
        elif voice == 'bell':
            v = (s(a)+.32*s(2.013*a)+.22*s(4.17*a)*exp(-22*t))*exp(-8*t)
        elif voice == 'bonk':
            v = (s(a+1.7*(1-exp(-120*t)))+.36*s(2.57*a))*exp(-25*t)+.27*noise*exp(-130*t)
        elif voice == 'slide':
            v = s(a*(1-.85*t)+.55*s(2*a*(1-.85*t)))*exp(-6*t)
        else:
            raise ValueError(voice)
        track[start+i] += gain*v*min(1, (length-t)*140)


def write(path, samples):
    with wave.open('assets/audio/'+path+'.wav', 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', ''))
        out.writeframes(b''.join(struct.pack('<h', round(30800*math.tanh(x))) for x in samples))


# Root, third, fifth, sixth/seventh. A contrasting bridge under the fast calls.
changes = [(41,57,60,62),(38,53,57,60),(43,58,62,65),(36,52,55,58)]
bridge = [(34,50,53,57),(36,52,55,58),(33,48,52,55),(38,53,57,60)]
hook = [[72,74,77,81,79], [77,74,72,69,72], [70,74,77,79,77], [76,72,67,69,72]]
song = [0.] * (52*RATE)
for bar in range(26):
    b = bar*4
    j = (bar-1) % 4
    root, *chord = (bridge if 13 <= bar < 17 else changes)[j]
    if bar in (0, 24, 25):
        root, *chord = changes[0]
    if bar == 0:
        for i, n in enumerate([65,69,72,77]):
            mix(song, i, .45, 'keys', .16, n)
        continue
    if bar == 25:
        for n in (41,53,60,65,69,77):
            mix(song, b, 1.1, 'bell', .19, n)
        mix(song, b, .5, 'kick', .55)
        break
    for i in range(8):
        mix(song, b+i*.5, .105, 'hat', .074 if i%2 else .038)
    for i in ([0,1.5,2,3.5] if bar%2 == 0 else [0,2,2.75]):
        mix(song, b+i, .27, 'kick', .53)
    for i in (1,3):
        mix(song, b+i, .18, 'rim', .24)
        mix(song, b+i+.025, .08, 'rim', .1)
    for i, n in zip([0,.75,1.5,2,3,3.5], [0,12,7,0,7,12]):
        mix(song, b+i, .31 if n==0 else .19, 'bass', .265, root+n)
    for i in (.5,1.75,2.5,3.75):
        for n in chord:
            mix(song, b+i, .18, 'keys', .079, n+12)
    if bar < 13 or 17 <= bar < 23:
        for i, n in zip([0,.75,1.5,2.5,3], hook[j]):
            mix(song, b+i, .29, 'bell', .081 if bar < 17 else .105, n)
    else:
        for i, n in enumerate(chord):
            mix(song, b+1+.5*i, .23, 'keys', .12, n+12)
    if bar in (8,12,16,20,23):
        for i in range(3):
            mix(song, b+3.25+i*.25, .11, 'rim', .1+.043*i)
write('music/stage_01', song)
write('music/menu', song[2*RATE:18*RATE])
effects = {
    'cue': [(0,'bonk',.79,74),(.055,'bonk',.32,86)],
    'perfect': [(0,'bonk',.86,65),(.025,'bell',.42,89),(.11,'bell',.24,96)],
    'good': [(0,'bonk',.78,65),(.04,'keys',.4,77)],
    'early': [(0,'bonk',.58,57),(.08,'bonk',.33,62)],
    'late': [(0,'bonk',.58,57),(.08,'bonk',.33,50)],
    'miss': [(0,'slide',.58,54),(.115,'slide',.26,48)],
    'metronome': [(0,'bonk',.75,90)],
    'cheer': [(i*.155,'bell',.36,n) for i,n in enumerate([65,69,72,77,81,84,89])]
}
for name, notes in effects.items():
    effect = [0.] * (RATE if name == 'cheer' else RATE//2)
    for at, instrument, volume, midi in notes:
        mix(effect, at, .42, instrument, volume, midi)
    write('sfx/'+name, effect)
