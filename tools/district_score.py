"""Seven loopable ambiences for the new districts. No samples or game RNG."""
from pathlib import Path
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "assets" / "sound"
RATE, SECONDS = 16000, 24
COUNT = RATE * SECONDS
TAU = 2 * np.pi
TIME = np.arange(COUNT) / RATE


def tone(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def note(out, start, midi, length, gain, attack=.047, partials=(1., 2.002, 3.015)):
    t = TIME[:round(length * RATE)]
    envelope = -np.expm1(-t / attack) * np.exp(-5.5 * t / length)
    envelope *= np.minimum(1., (length - t) * 25)
    body = sum(np.sin(TAU * tone(midi) * ratio * t) / (1 + i * 2.2)
               for i, ratio in enumerate(partials))
    # Ring into the next measure even when the note crosses the loop seam.
    out[(np.arange(len(t)) + round(start * RATE)) % COUNT] += gain * body * envelope


def breathe(base, band):
    # Periodic room tone. Integral numbers of cycles avoid a pop at wrap.
    rng = np.random.default_rng(2031 + base)
    f = np.fft.rfftfreq(COUNT, 1 / RATE)
    air = np.fft.irfft(np.fft.rfft(rng.standard_normal(COUNT)) *
                       np.exp(-((f - band) / (band * .43)) ** 2))
    out = air * (.037 + .012 * np.sin(TAU * TIME / 8)) / air.std()
    for i, (step, amplitude) in enumerate([(0, .145), (7, .098), (12, .046)]):
        cycles = round(tone(base + step) * SECONDS)
        phase = TAU * TIME / SECONDS
        out += amplitude * (.74 + .21 * np.sin((i + 2) * phase)) * np.sin(
            cycles * phase + .46 * np.sin((i + 3) * phase))
    return out


def compose(name, base, band, melody):
    out = breathe(base, band)
    for at, step in melody:
        note(out, at, base + step, 6.2, .17, .13)
        note(out, at + .489, base + step, 5.4, .062, .22)
    if name == "belfry":
        # A wooden escapement. A missing beat before each toll.
        for beat in range(24):
            if beat % 12 != 11:
                note(out, beat + .188, 51 + 3 * (beat % 2), .145, .075, .002, (1., 1.75))
        for at in (0., 12.):
            note(out, at, base + 12, 10., .306, .018, (1., 1.013, 2.43, 3.68, 4.1))
    elif name == "circus":
        # A distant calliope in 3/4 with the last bar dropping away.
        for bar, degree in enumerate([0, 7, 3, -2, 0, 7, 3]):
            at = bar * 3.
            note(out, at, base + degree, 1.78, .214)
            for beat in (1, 2):
                note(out, at + beat, base + degree + 19, .91, .115, .068, (1., 1.005, 3.))
    elif name == "library":
        for at in (2.8, 9.4, 17.05, 23.28):
            for i in range(6):
                note(out, at + i * .052, base + 28 + i, .182, .021, .012, (1., 2.43, 3.08))
    elif name == "tavern":
        for bar, degree in enumerate([0, 5, 7, 3, 0, 5, 7, -2]):
            for beat, interval in enumerate([0, 7, 12, 15]):
                note(out, bar * 3 + beat * .49, base + degree + interval, 2.32,
                     .118 if beat else .165, .012, (1., 2., 3., 4.))
    elif name == "camp":
        for beat in range(12):
            for offset, power in [(0., .239), (.875, .103), (1., .141)]:
                note(out, beat * 2 + offset, base - 4, .79, power, .005, (1., 1.64, 2.19))
    elif name == "waxworks":
        for i in range(6):
            at = 1.75 + i * 4
            note(out, at, base + 20, 7.1, .159, .264, (1., 1.008))
            note(out, at + .65, base + 19, 6.4, .095, .289, (1., 1.003))
    elif name == "mint":
        for i in range(8):
            note(out, i * 3, base, .84, .229, .009, (1., 1.49, 2.2))
            for j, delay in enumerate((.38, .65, .81, .923)):
                note(out, i * 3 + delay, base + 36 + (i % 3) * 2, .92, .078 / (j + 1),
                     .003, (1., 1.16, 2.43))
    out *= min(.123 / np.sqrt(np.mean(out ** 2)), .73 / np.max(np.abs(out)))
    with wave.open(str(ROOT / f"{name}.wav"), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(np.round(out * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True, parents=True)
    compose("belfry", 38, 318, [(3., 19), (6., 17), (7., 15), (15., 19), (18., 14)])
    compose("circus", 41, 223, [(.1, 24), (4., 20), (7., 15), (13., 19), (17., 15), (19., 14)])
    compose("library", 36, 496, [(1., 24), (7., 26), (11., 19), (16., 15), (20., 14)])
    compose("tavern", 38, 217, [(.2, 19), (2., 22), (4., 24), (10., 22), (14., 19), (19., 17)])
    compose("camp", 40, 369, [(1.4, 12), (5., 19), (9., 15), (13., 14), (19., 12)])
    compose("waxworks", 35, 257, [(3., 12), (7.6, 15), (14., 14), (22., 8)])
    compose("mint", 37, 157, [(2., 12), (5., 19), (11., 24), (14., 20), (19., 15)])
