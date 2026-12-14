"""Deterministic, original Boat Wave score and foley. No samples or network."""
from pathlib import Path
import numpy as np
import soundfile as sf

out = Path(__file__).resolve().parents[1] / 'game' / 'sound'
out.mkdir(exist_ok=True)
sr = 24000
rng = np.random.default_rng(35628)
pi = np.pi


def time(duration):
    return np.arange(round(duration*sr))/sr


def noise(t, center, width):
    hz = np.fft.rfftfreq(t.size, 1/sr)
    spec = np.fft.rfft(rng.standard_normal(t.size))
    n = np.fft.irfft(spec * np.exp(-.5*((hz-center)/width)**2), n=t.size)
    return n/n.std()


def tone(t, hz):
    return np.sin(2*pi*hz*t)


def emit(name, data, peak=.72):
    data = data - data.mean()
    data *= peak / max(.001, np.max(np.abs(data)))
    with sf.SoundFile(out/(name+'.ogg'), 'w', sr, channels=1 if data.ndim==1 else data.shape[1], subtype='VORBIS') as stream:
        for start in range(0,len(data),4096):
            stream.write(data[start:start+4096])
    print('Encoded',name)


def soft_edge(t, dur=.02):
    return np.minimum(1., t/dur)*np.minimum(1., (t[-1]-t)/dur)


def sea():
    t = time(19)
    rumble = noise(t, 120, 85)
    swell = .47 + .23*tone(t, 3/19)+.09*tone(t, 7/19)+.12*tone(t, 5/19)
    foam = noise(t, 1800, 1130) + noise(t, 3900, 1900)*.3
    emit('ocean', (rumble*.42+foam*(.13+.86*swell**2))*(.25+swell))
    emit('wind', noise(t,265,180)*(.42+.5*swell)+noise(t,810,79)*swell**4)
    rain = noise(t, 3300, 2400)*.13
    for _ in range(6800):
        p = rng.integers(0,len(rain)-1200)
        x = time(.05)
        hz = rng.uniform(550,4800)
        rain[p:p+len(x)] += tone(x,hz*(1+6*x))*np.exp(-x*155)*rng.uniform(.01,.63)
    emit('rain', rain)
    t = time(6)
    emit('thunder', (noise(t,79,54)+noise(t,310,190)*np.exp(-t*2))*(.5+tone(t,1.9)**4)*np.exp(-t*.8)*soft_edge(t,.06))
    t = time(4)
    emit('motor', (.69*tone(t,46)+.36*tone(t,92)+.16*tone(t,138)+
          .19*tone(t,184)+.19*noise(t,170,110))*(.62+.24*tone(t,23)+.08*tone(t,2.25)))
    t = time(1.35)
    emit('horn', (tone(t,192)+.73*tone(t,242)+tone(t,384)*.23+.18*tone(t,576))*soft_edge(t,.19))
    emit('slam', (noise(t,102,69)*1.6*np.exp(-t*6)+.5*noise(t,1520,1130)*np.exp(-t*2.95))*soft_edge(t,.03))
    t = time(.18)
    emit('click', (.6*tone(t,724)+.27*tone(t,509)+.19*noise(t,827,480))*np.exp(-29*t)*soft_edge(t,.007))
    t = time(.86)
    emit('bite', (tone(t,697)+.44*tone(t,1394))*np.exp(-t*6)*soft_edge(t,.015)+
         tone(t,932)*np.where(t>.16,np.exp(-7*(t-.16)),0)*soft_edge(t,.091))
    t = time(5.5)
    emit('whale', (tone(t,156+12*t+1.7*tone(t,.34))+.46*tone(t,312+24*t))*np.sin(t*pi/5.5)**2)
    t = time(16)
    pulses = np.zeros(len(t))
    for pos in [1.,1.25,1.5,2.,2.65,3.3,4.1,4.35,4.6]:
        x = time(.13 if pos not in [2.,2.65,3.3] else .46)
        idx = int(pos*sr)
        pulses[idx:idx+len(x)] += tone(x,593)*soft_edge(x,.014)
    emit('signal', .08*noise(t,1150,480)+pulses*.4+tone(t,87)*.18*tone(t,.125))


def piece(name, bpm, chords, style):
    beat = 60./bpm
    duration = beat*4*len(chords)*2
    song = np.zeros(len(time(duration)))
    def add(data, start):
        i = round(start*sr)%len(song)
        n = min(len(data), len(song)-i)
        song[i:i+n] += data[:n]
        song[:len(data)-n] += data[n:]
    def key(midi, start, length, strength, kind):
        x = time(length*beat)
        hz = 440.*2**((midi-69)/12)
        if kind=='pad':
            a = (.53*tone(x,hz)+.33*tone(x,hz*.996)+.28*tone(x,hz*1.005)+.12*tone(x,hz*2.004))
            a *= np.sin(pi*x/x[-1])**1.6
        elif kind=='guitar':
            a = np.zeros_like(x)
            for h in range(1,9):
                a += tone(x,hz*(h+h*h*.00015))*np.exp(-x*(1.45+h*.67))*(1/h)**.75
            a *= soft_edge(x,.009)
        else:
            a = tone(x,hz)+tone(x,hz*1.003)*.29+(.43*tone(x,hz*2.001)+.17*tone(x,3.003*hz))*np.exp(-3.6*x)
            a *= soft_edge(x,.028)*np.exp(-x*2.05)
        add(a*strength, start*beat)
    for i,chord in enumerate(chords*2):
        bar = 4*i
        key(chord[0]-12,bar,5,.226,'pad')
        for j,n in enumerate(chord[1:]):
            key(n,bar-.37,5.85,.084 if style!='pad' else .2,'pad')
        if style=='guitar':
            for j,idx in enumerate([0,2,3,1,4,3,2,1]):
                key(chord[idx],bar+j*.5+.027*(j%2),4,.35 if j%3==0 else .24,'guitar')
        elif style=='lofi':
            for j,n in enumerate(chord):
                key(n,bar+.024*j,4,.21,'keys')
                key(n,bar+2.64+.009*j,2,.098,'keys')
            x = time(.34)
            for hit in [0,1.72,2.52]:
                add(tone(x,49+68*np.exp(-x*26))*np.exp(-x*14)*.49*soft_edge(x,.008),(bar+hit)*beat)
            for hit in [1.03,3.03]:
                add(noise(x,1900,1580)*np.exp(-x*35)*.088*soft_edge(x,.004),(bar+hit)*beat)
            for j in range(8):
                add(noise(x,6700,1100)*np.exp(-x*74)*.04*soft_edge(x,.002),(bar+j*.5+.046*(j%2))*beat)
        elif style=='keys':
            for j,n in enumerate(chord[:4]):
                key(n,bar+.16*j,4.2,.23,'keys')
        for j,at in enumerate([[.03,1.46,2.01],[.5,2.61],[.05,.79,2.42],[1.]][i%4]):
            idx = [4,3,2,3,4,2][(i*2+j)%6]
            key(chord[idx]+(12 if i%8>=4 else 0),bar+at,4.5,.214 if style!='pad' else .13,
                'guitar' if style=='guitar' else 'keys')
    stereo = []
    for side in (-1,1):
        channel = song.copy()
        for delay,gain in [(0.103,.107),(.267,.13),(.446,.07),(.866,.055),(1.37,.038)]:
            channel += np.roll(song,int(sr*(delay+side*.012)))*gain
        stereo.append(channel)
    emit(name,np.stack(stereo,-1))


def glass_sounds():
    # Separate generator so the existing score and foley stay reproducible.
    original_state = rng.bit_generator.state
    rng.bit_generator.state = np.random.default_rng(740).bit_generator.state
    try:
        t = time(.58)
        glide = np.sin(pi*t/.58)**.84
        blade = noise(t, 930, 680)*.37 + noise(t, 290, 110)*.62
        motor = .09*tone(t, 91) + .07*tone(t, 182)
        flip = np.exp(-np.abs(t-.54)*89.)*noise(t, 372, 168)
        emit('sweep', ((blade+motor)*glide+flip*.57)*soft_edge(t,.012))
        t = time(.21)
        click = noise(t, 1640, 960) + .48*tone(t, 760)
        snap = click*np.exp(-t*48.) + .72*np.roll(click, int(.036*sr))*np.exp(-np.abs(t-.036)*92.)
        emit('latch', (snap+.23*tone(t, 202)*np.exp(-t*19.))*soft_edge(t,.003))
    finally:
        rng.bit_generator.state = original_state


if __name__=='__main__':
    glass_sounds()
    sea()
    progression = [[41,53,57,60,64],[43,55,59,62,69],[40,52,55,59,62],[45,52,57,60,67],
                   [38,53,57,60,65],[43,53,57,62,67],[36,52,55,60,64],[36,50,55,59,62]]
    for i,(name,bpm,style) in enumerate([('lofi',81,'lofi'),('piano',68,'keys'),('guitar',89,'guitar'),('score',62,'pad')]):
        seq = progression[i*2:]+progression[:i*2]
        piece(name,bpm,[[n+[0,2,7,-3][i] for n in ch] for ch in seq],style)
    print('Baked',len(list(out.glob('*.ogg'))),'original audio assets.')
