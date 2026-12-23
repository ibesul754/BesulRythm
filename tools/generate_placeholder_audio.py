"""Regenerate the original songs, menu loop and effects as mono PCM16."""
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

# Beat Parade arrangements. Render each voice once per pitch, then sequence
# on an absolute sample grid so fractional beat lengths never accumulate drift.
cache = {}


def instrument(name, midi, seconds):
    global seed
    key = name, midi, seconds
    if key in cache:
        return cache[key]
    voice = []
    hz = 440 * 2 ** ((midi - 69) / 12)
    previous = 0
    for i in range(round(seconds*RATE)):
        t = i/RATE
        a = TAU*hz*t
        s, e = math.sin, math.exp
        seed = (1664525*seed+1013904223) & 0xffffffff
        noise = seed/2147483648-1
        high = noise-previous
        previous = noise
        if name == 'taiko':
            z = a+7*(1-e(-33*t))
            v = e(-7*t)*(.92*s(z)+.42*s(1.53*z)+.2*s(2.68*z)+.49*noise*e(-90*t))
        elif name == 'piano':
            v = (s(a)+.45*s(2.002*a)*e(-6*t)+.24*s(3.006*a)*e(-7*t)+.18*s(1.003*a))*e(-3.6*t)
        elif name == 'flute':
            v = (s(a+.26*s(33*t))+.13*s(2*a)+.035*noise)*min(t*28,1)*e(-1.1*t)*min(1,(seconds-t)*13)
        elif name == 'grit':
            v = math.tanh(2*s(a+1.6*s(2*a)*e(-9*t))+.6*s(3.01*a))*e(-5*t)
        elif name == 'siren':
            v = s(a*(1+2.5*t))*e(-4*t)
        elif name == 'zap':
            v = s(53*(1-e(-86*t))+a*.25)*e(-17*t)+.3*high*e(-14*t)
        elif name == 'swish':
            v = (.6*noise+.32*s(a*(1+4*t)))*math.sin(math.pi*t/seconds)**2
        elif name == 'rhodes':
            v = (s(a+.66*e(-9*t)*s(2*a))+.18*s(1.003*a))*e(-2.65*t)*(.85+.15*s(28*t))
        elif name in ('glass','wood','bars'):
            decay = {'glass':4,'wood':32,'bars':11}[name]
            v = e(-decay*t)*(s(a)+.45*e(-18*t)*s(3.96*a)+.22*e(-30*t)*s(5.4*a))
        elif name == 'brush':
            v = (.48*high+.27*noise)*e(-11*t)+.22*e(-28*t)*s(a)
        elif name == 'pop':
            v = .7*noise*e(-23*t)+e(-18*t)*s(a+3*(1-e(-50*t)))
        elif name == 'hat':
            v = high*e(-40*t)
        elif name == 'kick':
            v = s(304*t+14*(1-e(-64*t)))*e(-12*t)+.28*noise*e(-275*t)
        elif name == 'slap':
            v = e(-6*t)*(s(a+.86*e(-16*t)*s(3*a))+.28*s(2*a)+.34*noise*e(-150*t))
        elif name == 'chip':
            v = (.84*s(a)+.24*s(3*a)+.11*s(5*a))*e(-7*t)
        elif name == 'brass':
            a += .29*s(32*t)+1.2*e(-65*t)
            v = .66*(s(a)+.63*s(2*a)+.41*s(3*a)+.22*s(4.01*a))*min(1,t*64)*e(-2.4*t)
        elif name == 'lead':
            v = (.58*s(a+.23*s(31*t))+.41*s(a*1.006)+.29*s(2*a)+.14*s(3*a))*e(-3*t)
        elif name == 'rush':
            v = (s(a*(.52+1.8*t))+.37*high)*e(-10*t)
        elif name == 'wind':
            v = (.8*s(a*(1+t))+.4*noise)*e(-14*(t%.048))*e(-5*t)
        else:
            v = (s(a*(1-.87*t))+.24*s(2*a*(1-.87*t)))*e(-5*t)
        voice.append(v*min(1,t*900,(seconds-t)*90))
    cache[key] = voice
    return voice


def arrange(num, tag, tempo, bars, roots, tune, solo, cue, impact):
    period = 60/tempo
    track = [0.] * round(bars*4*period*RATE)

    def play(beat, patch, note, level, length=.25):
        start = round(beat*period*RATE)
        voice = instrument(patch,note,length)
        for i in range(min(len(voice),len(track)-start)):
            track[start+i] += level*voice[i]

    for bar in range(bars):
        b = 4*bar
        phase = (bar-1)%8
        root = roots[phase]
        bass = abs(root)
        third = 3 if root < 0 else 4
        harmony = (bass+12+third,bass+19,bass+22 if root<0 else bass+23,bass+26)
        if bar == 0:
            for k in range(4):
                play(k, solo, tune[k], .12)
            continue
        if bar == bars-1:
            for n in [0,12,16,19,24,31]:
                play(b,solo,abs(roots[0])+n,.16,1.32)
            play(b,'kick',36,.57)
            continue
        bridge = bars//2 <= bar < bars//2+4
        chorus = bar >= bars-9
        if num == 2:
            for at in [0,2.62]:
                for j,n in enumerate(harmony):
                    play(b+at+j*.023,'rhodes',n,.116,1.47)
                play(b+at,'rhodes',bass,.27,1.18)
            for at in (0,2.55):
                play(b+at,'kick',36,.29)
            for at in (1,3):
                play(b+at,'brush',55,.15,.32)
            rhythm = [0,.58,1.55,2,3.56]
        else:
            kicks = {3:[0,1,2,3],4:[0,1.75,2.5],5:[0,.75,2,2.5,3.5],6:[0,1.66,2,3]}[num]
            for at in kicks:
                play(b+at,'kick',36,.52)
            for at in (1,3):
                play(b+at,'wood' if num==4 else 'pop',83 if num==4 else 54,.33)
            for at in range(8):
                off = (.6667 if num==6 else .5) if at%2 else 0
                play(b+at//2+off,'wood' if num==4 else 'hat',92-at%2*7,.091 if off else .044,.105)
            groove = {3:[0,.75,1.5,1.75,2,2.75,3.5],4:[0,.5,1.5,2,3,3.5],
                      5:[0,.5,1,1.5,2,2.5,3,3.5],6:[0,1,2,2.6667,3]}[num]
            for j,at in enumerate(groove):
                interval = ([0,7,12,7,0,7,12,7] if num!=6 else [0,third,7,10,12])[j]
                play(b+at,'chip' if num==4 else 'slap',bass+interval,.26,.23)
            stabs = {3:[.5,1.75,2.5,3.75],4:[1.25,3.25],5:[0,2],6:[.6667,1.6667,3]}[num]
            for at in stabs:
                for n in harmony[:3]:
                    play(b+at,'lead' if num==5 else ('bars' if num==4 else 'brass'),n,.082,.59 if num==5 else .139)
            rhythm = {3:[.25,.75,1.5,2.75,3.5],4:[0,.5,.75,1.5,2,3.25],
                      5:[0,.5,1,1.5,2,2.5,3,3.5],6:[0,.6667,1,2,2.6667,3.6667]}[num]
        if bridge:
            rhythm = rhythm[::2]
        for k,at in enumerate(rhythm):
            n = tune[(k+(phase%4)*4)%len(tune)]
            if chorus and k%3 == 0:
                n += 12
            play(b+at,solo,n,.129 if not chorus else .16,.38 if num==2 else .21)
            if num in (2,5):
                play(b+at+.75,solo,n,.034,.19)
        if num != 2 and (phase==7 or bar==bars-2):
            for j in range(6):
                play(b+3+j/6,'pop' if num!=4 else 'wood',57+j,.09+j*.036,.085)
    write('music/stage_%02d_%s'%(num,tag),track)
    for kind in ['cue','perfect','good','early','late','miss','charge','release']:
        track = [0.] * round(.48*RATE)
        pitch = [0,0,85,67,76,81,72][num]
        if kind=='miss':
            play(0,'fall',pitch-15,.47,.39)
            play(.08,impact,pitch-24,.28)
        elif kind=='charge':
            play(0,'wind',pitch-12,.48,.43)
        elif kind=='release':
            play(0,'rush',pitch-3,.52,.29)
            play(.08,impact,pitch+4,.43)
        elif kind=='cue':
            play(0,cue,pitch,.69,.32)
        else:
            shift = {'perfect':0,'good':-5,'early':-10,'late':-15}[kind]
            play(0,impact,pitch+shift,.62,.32)
            if kind=='perfect':
                play(.079,'glass' if num in (2,5) else solo,pitch+7,.32,.35)
            elif kind in ('early','late'):
                play(.1,'wood',pitch+shift,.31)
        write('sfx/'+tag+'_'+kind,track)


arrange(2,'tea',88,20,[41,-38,-43,36,41,-45,-43,36],
        [76,79,81,84,81,79,76,72,74,77,81,79,76,74,72,67],'glass','glass','bars')
arrange(3,'disco',112,24,[39,-36,-41,46,39,-36,44,46],
        [70,72,75,79,77,75,72,67,68,72,75,77,74,70,65,67],'brass','slap','pop')
arrange(4,'robo',128,28,[36,43,-45,41,36,-38,43,43],
        [72,79,84,79,71,74,79,83,81,76,72,69,77,81,79,74],'bars','wood','chip')
arrange(5,'skyline',142,30,[38,-45,-47,43,38,45,43,45],
        [74,78,81,86,85,81,78,76,71,74,78,81,79,74,71,69],'lead','rush','glass')
arrange(6,'encore',150,34,[41,-38,-43,36,41,46,-43,36],
        [77,81,84,86,84,81,77,74,70,74,77,79,76,72,70,67],'brass','brass','slap')

# Arcade suite. Each row is a phrase with a distinct rhythmic accent pattern.
def arcade(tag, bpm, bars, roots, phrases, melody, meter=4):
    beat = 60/bpm
    pcm = [0.] * round(bars*meter*beat*RATE)

    def note(at, voice, midi, gain, duration=.27):
        first = round(at*beat*RATE)
        samples = instrument(voice,midi,duration)
        for j in range(min(len(samples),len(pcm)-first)):
            pcm[first+j] += gain*samples[j]

    for bar in range(bars):
        at = bar*meter
        chord = roots[bar%len(roots)]
        base = abs(chord)
        third = 3 if chord<0 else 4
        part = bar*4//bars
        if bar==bars-1:
            for gap in (0,7,12,19,24):
                note(at,'piano',abs(roots[0])+gap,.16,1.38)
            note(at,melody,abs(roots[0])+24,.17,.98)
            if meter==4:
                note(at,'taiko',35,.63,.93)
            break
        if 'citadel' in tag:
            for k in ([0,1.5,2,3.5] if bar%2 else [0,.75,2.5,3]):
                note(at+k,'taiko',36 if k==0 else 43,.51,.47)
            for k in (1,3):
                note(at+k,'wood',78,.28)
            if bar%4==3:
                for j in range(4):
                    note(at+3+j/4,'taiko',50+2*j,.19+j*.04)
            note(at,'chip',base,.31,.65)
        else:
            boss = 'monolith' in tag
            breakdown = part==2 and bar%8<3
            kicks = ([0,.75,1.75,2.5,3.25] if bar%2 else [0,.5,1.5,2.75]) if boss else [0,1,2,3]
            for k in kicks[:1] if breakdown else kicks:
                note(at+k,'kick',36,.64)
            for k in (1,3):
                note(at+k,'pop',49 if boss else 57,.34)
                note(at+k+.034,'brush',60,.12)
            for j in range(8):
                note(at+j*.5,'hat',90,.082 if j%2 else .034,.085)
                if j%2==0 or not breakdown:
                    note(at+j*.5,'grit' if boss else 'slap',base+[0,12,0,7,0,7,12,7][j],.21,.21)
            if bar%8==7:
                for j in range(8):
                    note(at+3+j/8,'pop',52+j,.06+.026*j,.071)
            for k in [.5,1.75,3.5]:
                for gap in (12,12+third,19):
                    note(at+k,'brass',base+gap,.083,.135)
        phrase = phrases[(bar+part)%len(phrases)]
        for j,(step,pitch) in enumerate(phrase):
            if part==2 and bar%4==0 and j%2:
                continue
            n = pitch+(12 if part==3 and bar%4==2 else 0)
            length = .42 if meter==3 else .19
            note(at+step,melody,n,.145,length)
            note(at+step+.75,melody,n,.035,length)
            if part==3:
                note(at+step,'lead',n-12,.084,.24)
        if bar%8==6 and meter==4:
            note(at+2,'swish',65,.085,.67)
    write('music/'+tag,pcm)


arcade('stage_07_citadel',156,32,[-38,34,36,-38],[
    [(0,74),(.75,77),(1.5,81),(3,84)],[(.5,81),(1,77),(2,74),(2.5,72),(3,69)],
    [(0,72),(.5,74),(1.5,79),(2,81),(3.5,84)],[(0,86),(1.5,81),(2,77),(2.75,74)]],'flute')
arcade('stage_08_prism',138,30,[-41,37,44,39],[
    [(.5,77),(1.5,80),(2.25,84),(3.5,87)],[(0,85),(.75,84),(1.75,80),(3,77)],
    [(.5,75),(1,80),(1.5,84),(2.5,87),(3,84)],[(0,82),(1.5,79),(2,75),(3.5,72)]],'chip')
arcade('stage_09_monolith',162,36,[-35,36,-35,-42,43,-40,36,-42],[
    [(0,59),(.75,66),(1.5,71),(2.75,72)],[(0,72),(.5,71),(2,67),(2.5,66),(3.75,60)],
    [(.25,59),(.75,62),(1.75,66),(3,71)],[(0,78),(1,71),(1.5,72),(2,66),(3.25,62)]],'grit')

# Preserve the timbre of the arcade foley bank when songs are added or removed.
seed = 2569614618
cache.clear()
for file, sounds in {
    'taiko_left':[('taiko',46,.73)], 'taiko_right':[('taiko',55,.64),('wood',83,.35)],
    'slam':[('taiko',35,.79),('taiko',47,.49),('brush',60,.28)],
    'laser_charge':[('siren',66,.32)], 'laser_zap':[('zap',68,.47)],
    'dash':[('swish',48,.51)],'graze':[('glass',88,.29),('glass',95,.24)],
}.items():
    span = (.22 if file=='dash' else .46)
    data = [0.]*round(span*RATE)
    for patch,n,v in sounds:
        for i,sample in enumerate(instrument(patch,n,span)):
            data[i] += v*sample
    write('sfx/'+file,data)

# Separate entry point for editing the custom stage without rendering the other songs.
import generate_heist_foley

# Update 4. Separate orchestrations share an instrument cache and a mono master.
RATE = 24000
seed = 58
cache.clear()
def score(tag,bpm,voice,roots,lead,kicks,rhythm):
    pulse = 60/bpm
    song = [0.]*round(132*pulse*RATE)
    def add(b,key,n,g,d=.23):
        i=round(b*pulse*RATE)
        for j,z in enumerate(instrument(key,n,d)):
            if i+j>=len(song): break
            song[i+j]+=g*z
    for bar in range(33):
        b=4*bar
        root=roots[bar%8]
        r=abs(root)
        intervals=[0,3 if root<0 else 4,7,10 if root<0 else 9,12,15 if root<0 else 16,19]
        if bar==32:
            for sem in [0,7,12,19,24]: add(b,voice,r+sem,.16,1.22)
            add(b,'taiko',37,.48,.94)
            break
        drop=bar>=24
        rest=16<=bar<19
        if not rest:
            for beat in kicks: add(b+beat,'kick',38,.54)
            for i in [1,3]:
                add(b+i,'pop',51,.23,.17)
                add(b+i+.015,'brush',60,.13,.16)
            for i in range(8):
                swing=.12 if 'brass' in tag and i%2 else 0
                add(b+i/2+swing,'hat',70,.067 if i%2 else .029,.09)
        for i,k in enumerate(rhythm if not rest else [0,2]):
            add(b+k,'grit' if voice in ['grit','chip','rush'] else 'slap',r+[0,12,7,0,12,7][i],.27,.26)
        for j in ([0,1.5,3] if bar%2 else [.5,2.5]):
            for k in [1,2,4]: add(b+j,'brass' if 'brass' in tag else 'rhodes',r+12+intervals[k],.072,.26)
        phrase=lead[(bar+(1 if bar>=8 else 0))%len(lead)]
        for j,(sub,degree) in enumerate(phrase):
            if rest and j%2: continue
            m=r+24+intervals[degree]
            add(b+sub,voice,m,.156,.33 if j==0 else .19)
            if bar>=8: add(b+sub+.75,voice,m,.043,.17)
            if drop: add(b+sub,'lead',m-12,.086,.21)
        if 'iron' in tag or 'bell' in tag:
            for sub in [0,2.5,3.5]: add(b+sub,'taiko',42 if sub==0 else 49,.23,.39)
        if bar%8==7:
            for i in range(6): add(b+3+i/6,'pop',46+i,.083+i*.028,.093)
            add(b+2.5,'swish',53,.18,.51)
    write('music/'+tag,song)

score('stage_10_iron',140,'grit',[-38,34,-38,36,-38,41,36,-33],
      [[(0,0),(.75,2),(1.5,4),(3,1)],[(.5,2),(1,4),(2,3),(2.5,2),(3.5,0)],[(0,4),(1.5,5),(2,4),(3,2)]],[0,.75,2,2.5],[0,.5,1.5,2,3])
score('stage_11_brass',158,'brass',[-36,-41,34,39,-36,44,38,43],
      [[(0,0),(.63,1),(1,2),(2.63,3),(3,2)],[(0,5),(1.63,4),(2,2),(3.63,0)],[(.63,3),(1,2),(2.63,1),(3,0)]],[0,1.63,2.63],[0,1,2,3])
score('stage_13_sushi',134,'bars',[41,36,-38,-33,34,41,-43,36],
      [[(.5,2),(1,3),(1.5,4),(2.5,2),(3,0)],[(0,1),(.75,2),(2,4),(2.5,3),(3.5,2)],[(0,0),(1,4),(2.5,2),(3,4)]],[0,1.5,2,3.5],[0,1.5,2.5,3])
score('stage_14_bell',154,'flute',[-40,43,38,-45,-40,36,38,-40],
      [[(0,0),(.5,2),(1,4),(2.5,3),(3,2)],[(0,4),(1,2),(1.5,1),(3,0)],[(0,2),(.5,4),(1.5,5),(2,4),(3,2)]],[0,2,3],[0,1,2.5,3.5])
score('stage_15_vector',142,'lead',[-37,33,40,35,-37,40,35,42],
      [[(.5,1),(1.5,2),(2,4),(2.75,3)],[(0,4),(.75,2),(1.5,0),(3.5,1)]],[0,1,2,3],[.5,1.5,2.5,3.5])
score('stage_16_lattice',156,'chip',[-42,-42,38,-37,35,38,40,-37],
      [[(0,0),(.5,2),(.75,4),(1.5,5),(2.25,4),(3,1)],[(0,4),(.75,5),(1.5,2),(2,4),(3.25,0)]],[0,.75,1.5,2.5,3.25],[0,.75,1.5,2.25,3,3.5])
score('stage_17_eclipse',168,'rush',[-36,37,-36,34,32,-41,37,43],
      [[(0,2),(1.5,1),(2,0),(3.5,2)],[(0,0),(.5,2),(1,4),(2.5,3),(3,2)],[(.5,4),(1,2),(2,1),(2.5,0)]],[0,1.5,2,2.75,3.5],[0,.5,1.5,2.5,3.5])

for name,patch,n in [('parry','wood',89),('counter','swish',63),('clash','taiko',40),('fake','wind',54),('board','wood',65),('knife','hat',83),('bronze','glass',76),('gong','taiko',47)]:
    dur=.13 if name in ['parry','knife','board'] else .36
    data=instrument(patch,n,dur)
    def metallic(t):
        return sum(math.sin(i*t*TAU) for i in (1171,2165,3791))*math.exp(-24*t)*.12
    write('sfx/'+name,[z*.48+(metallic(i/RATE) if name in ['parry','clash','counter'] else 0) for i,z in enumerate(data)])

# Filtered transients, no oscillators in soundtrack foley.
for tag,depth,tail,level in [('snap',.55,49,.34),('rim',.82,35,.49),('petal',.91,29,.23),('block',.74,65,.41)]:
    for kind,factor in [('tap',1),('double',1.25),('hold_tick',.38),('release',.83),('chord',1.65),('miss',.72),('cue',.81)]:
        pcm=[]
        low=slow=last=0
        for i in range(round(RATE*.18)):
            t=i/RATE
            seed=(1664525*seed+1013904223)&0xffffffff
            noise=seed/2147483648-1
            low+= (noise-low)*(1-depth)
            slow+=(noise-slow)*.06
            transient=low-slow+.45*(noise-last)*math.exp(-210*t)
            last=noise
            z=slow*3 if kind=='miss' else transient+slow*(2.6 if kind=='chord' else .52)
            env=math.exp(-tail*t)
            if kind in ('double','chord') and t>.022: env+=.65*math.exp(-tail*(t-.022))
            pcm.append(z*env*level*factor*min(1,i/6))
        write('sfx/'+tag+'_'+kind,pcm)
