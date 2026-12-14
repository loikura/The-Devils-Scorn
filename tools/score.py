"""Build the original quiet, looping ambiences used by Night Score. numpy + scipy."""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt

OUT = Path(__file__).resolve().parent.parent / 'assets' / 'sound'
OUT.mkdir(parents=True, exist_ok=True)
RATE, LENGTH = 16000, 24
N = RATE * LENGTH
T = np.arange(N) / RATE
TAU = 2 * np.pi
RNG = np.random.default_rng(5911)

def breath(low, high):
    raw = RNG.normal(size=N)
    shaped = sosfilt(butter(3, (low, high), fs=RATE, btype="band", output="sos"),
                     np.r_[raw[-RATE:], raw])[RATE:]
    return shaped / max(.00001, np.std(shaped))

def body(hz, wobble):
    tuned = round(hz * LENGTH) / LENGTH
    wavelet = np.sin(TAU * tuned * T + .38 * np.sin(wobble * TAU * T / LENGTH))
    return wavelet * (.62 + .28 * np.sin(TAU * T * (wobble+1) / LENGTH))

def note(mix, start, hz, duration, volume, attack=.036, partials=(1., 2.004, 3.11)):
    span = int(duration * RATE)
    t = T[:span]
    level = (1 - np.exp(-t / attack)) * np.exp(-t * 5 / duration)
    level *= np.clip((duration-t) * 20, 0, 1)
    shape = sum(np.sin(TAU * hz * t * p) / (1 + i * 2.8) for i, p in enumerate(partials))
    offset = int(start * RATE)
    mix[(np.arange(span)+offset) % N] += level * volume * shape

def render(title, base, wind, pitches, times):
    hum = body(base, 2) * .32 + body(base*1.498, 3) * .19 + body(base*2.002, 5) * .075
    air = breath(*wind) * (.093 + .048 * np.sin(T * TAU / 8.))
    mix = hum + air
    for k, (pitch, moment) in enumerate(zip(pitches, times)):
        tone = base * 2**(pitch/12)
        note(mix, moment, tone, 5.9, .27, .082)
        note(mix, moment+.354, tone, 7.4, .089, .18)
    if title in ('rail','mill','hill'):
        interval = {'rail':1.5, 'mill':1., 'hill':3.}[title]
        for beat in np.arange(0., LENGTH, interval):
            note(mix, beat+.181, 91., .45, .31, .005, (1.,1.67,3.53))
            if title != 'hill':
                note(mix, beat+.372, 135., .33, .19, .004)
        if title=='rail':
            for moment in (4.3, 17.75):
                note(mix, moment, 239., 4.66, .22, .35)
                note(mix, moment, 285., 3.97, .14, .51)
    elif title=='grave':
        for moment in (1.6, 15.2):
            note(mix, moment, 177., 8.7, .48, .014, (1.,1.016,2.43,3.78))
    elif title=='code':
        for n in range(48):
            if n % 7 in (0,1,4):
                note(mix, n/2+.049, 440.*(1+n%3/4), .42, .114, .011,(1.,))
    elif title=='dream':
        for i in range(6):
            note(mix, .273+i*4., 299.+33*(i%3), 3.6, .25, .024, (1.,2.,4.01))
    elif title=='mirror':
        mix = .66 * air
        for i in range(9):
            note(mix, 2.5*i, 74., .66, .37)
            note(mix, 2.5*i+.26, 61., .44, .32)
    rms = np.sqrt(np.mean(mix**2))
    mix = mix * min(.132/rms,.77/np.max(abs(mix)))
    with wave.open(str(OUT / (title+'.wav')), 'wb') as f:
        f.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        f.writeframes(np.round(mix * 32767).astype('<i2').tobytes())

render('grave', 87.31, (140,430), [19,15,14,12],[6.1,9.7,11.4,21.3])
render('rail', 73.42, (90,650), [12,19,18,15],[1.6,7.5,10.4,15.])
render('court', 98., (120,306), [19,20,14,24,23,19],[1.7,4.,6.8,11.3,14.2,19.9])
render('orbit', 65.41, (210,355), [24,31,36,38,31],[.8,4.98,11.2,16.,21.])
render('mill', 82.41, (92,529), [19,12,26,24,18],[2.,5.,9.,13.,20.])
render('curtain', 92.5, (110,376), [12,15,19,13,12,11],[.6,2.4,4.2,11.4,13.2,15.])
render('code', 110., (105,134), [7,14,12,7],[.3,6.3,12.3,18.3])
render('hill', 77.78, (81,368), [12,14,15,17,19,12],[2.,5.,8.,11.,14.,17.])
render('dream', 69.3, (222,473), [19,31,27,20,19],[1.1,3.9,10.7,13.65,19.23])
render('mirror', 55., (49,157), [], [])
