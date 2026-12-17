"""Render the original chip score and arcade effects into mono PCM."""
from pathlib import Path
import wave

import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'game' / 'audio'
OUT.mkdir(parents=True,exist_ok=True)
RATE = 22050
TAU = 2*np.pi
RNG = np.random.default_rng(218)


def write(name, data):
    data = data - data.mean()
    pcm = np.int16(np.clip(data / max(.01, np.abs(data).max()), -1, 1) * 29800)
    with wave.open(str(OUT / (name+'.wav')), 'wb') as wav:
        wav.setparams((1, 2, RATE, 0, 'NONE', ''))
        wav.writeframes(pcm.astype('<i2').tobytes())


def times(duration):
    return np.arange(round(duration*RATE))/RATE


def pulse(phase, duty=.5):
    return (phase % 1 < duty).astype(float) - duty


def envelope(t, decay=2.0):
    return np.minimum(1, t*330)*np.minimum(1, (t[-1]-t)*110)*np.exp(-decay*t)


def tone(hz, end, duration, duty=.5):
    t = times(duration)
    phase = t*(hz + (end-hz)*.5*t/duration)
    return (.65*pulse(phase,duty) + .55*np.sin(phase*TAU))*envelope(t)


def fx():
    for name, sequence, duration in [
        ('select',[523,784],.045), ('tick',[523],.135), ('go',[1047,1319],.18),
        ('lap',[659,784,988,1319],.072), ('finish',[523,659,784,1047,784,1047,1319,1568],.12)
    ]:
        write(name, np.concatenate([tone(f,f,.99*duration,.25) for f in sequence]))
    write('boost',np.r_[tone(195,840,.18),tone(840,1670,.18,.25)])
    write('rescue',np.r_[tone(560,210,.28),tone(210,93,.17)])
    t = times(.22)
    pitch = 230 + 440*np.exp(-85*t) - 180*np.exp(-14*t)*np.sin(TAU*9*t)
    phase = np.cumsum(pitch)/RATE
    write('orange_hit', (np.sin(TAU*phase) + .28*pulse(phase*2,.35))*envelope(t,15))
    t = times(.5)
    noise = RNG.standard_normal(len(t))
    write('bump', (.35*noise+np.sin(TAU*(32*t-9*np.exp(-t*20))))*envelope(t,24))
    write('slide',(.4*noise+np.sin(TAU*(400*t-220*t*t+np.sin(49*t))))*envelope(t,6))
    t = times(1)
    # Integer numbers of cycles keep the continuously pitched motor seamless.
    write('motor',np.sin(TAU*53*t) + .5*pulse(t*106,.3)+.34*np.sin(TAU*159*t+.8*np.sin(TAU*5*t)))
    write('propeller', np.sin(TAU*67*t)+.35*np.sin(TAU*134*t)+.11*RNG.standard_normal(len(t)))


def song(name, tempo, roots, pattern, shift):
    beat = round(RATE * 60/tempo)
    bar = beat*4
    mix = np.zeros(len(roots)*bar)

    def note(start, key, seconds, volume, duty=.5, release=4, echo=False):
        t = times(seconds)
        hz = 440 * 2**((key-69)/12)
        phase = t*hz + .025*np.sin(TAU*5*t)
        chip = .56*pulse(phase,duty)+.48*np.sin(TAU*phase)
        voice = chip*envelope(t,release)*volume
        for delay,gain in ([(0,1),(beat*3//4,.21)] if echo else [(0,1)]):
            indices = (start + delay + np.arange(len(t))) % len(mix)
            mix[indices] += voice*gain

    for n,root in enumerate(roots):
        for i in range(16):
            where = bar*n + i*beat//4
            note_length = beat/RATE
            if i in (0,3,6,8,11,14):
                note(where,root+(12 if i in (6,14) else 0),note_length*.45,.44,.45,4)
            if i % 4 == 2:
                for key in (root+19,root+24):
                    note(where,key,note_length*.21,.13,.25)
            if i in (0,8,11) or (n % 4 == 3 and i == 14):
                t = times(.15)
                mix[where:where+len(t)] += np.sin(TAU*(48*t-3*np.exp(-t*38)))*envelope(t,22)*.6
            if i in (4,12) or (n % 4 == 3 and i == 15):
                t = times(.09)
                snare = RNG.standard_normal(len(t))*.27 + .28*np.sin(TAU*181*t)
                mix[where:where+len(t)] += snare*envelope(t,33)
            if i%2 == 0 or (n%2 and i == 15):
                t = times(.055)
                hat = np.diff(RNG.standard_normal(len(t)+1))
                mix[where:where+len(t)] += hat*envelope(t,69)*(.047 if i%4 else .023)
        for j, degree in enumerate(pattern[n % len(pattern)]):
            if degree is None:
                continue
            key = shift + degree + (12 if n % 8 == 7 and j > 4 else 0)
            duration = beat/RATE * (.73 if j < 7 and pattern[n%len(pattern)][j+1] is None else .4)
            note(bar*n+j*beat//2,key,duration,.32,.29,3,True)
    write(name,np.tanh(mix*1.2))


if __name__ == '__main__':
    fx()
    song('menu',132,[36,41,43,38],[
        [0,4,7,None,12,7,9,7],[5,None,4,5,9,None,12,9],
        [7,11,14,11,None,9,7,None],[2,5,9,None,7,None,2,None]],72)
    song('table',148,[40,36,43,38,40,36,33,38,36,38,35,40,36,38,40,38],[
        [7,None,10,12,None,7,5,3],[0,None,3,None,7,8,7,None],
        [3,7,10,None,14,None,12,10],[5,None,None,9,10,9,5,None],
        [7,7,None,12,10,7,None,5],[3,None,7,8,None,12,7,3],
        [5,None,3,2,0,None,3,None],[2,5,9,None,5,None,2,None]],64)
    song('bath',138,[38,43,36,41,38,43,46,45,43,36,41,38,43,36,38,45],[
        [0,3,5,7,None,5,None,3],[5,None,10,9,7,None,2,None],
        [10,None,7,5,2,None,5,7],[3,0,None,3,7,5,None,3],
        [7,9,12,None,10,None,9,7],[5,2,None,5,None,7,10,None],
        [8,None,5,3,None,0,3,None],[2,None,7,9,None,5,2,None]],65)
    song('toast',154,[38,41,43,45,38,36,43,45,38,41,43,45,34,36,38,45],[
        [0,7,None,5,3,None,0,3],[5,3,7,None,10,None,7,5],
        [5,12,None,10,9,5,None,7],[9,None,7,4,2,None,None,7],
        [12,7,None,12,10,7,5,3],[2,5,None,10,7,None,5,2],
        [5,None,9,10,12,9,None,5],[7,4,7,None,9,None,4,2]],62)
