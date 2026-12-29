"""Synthesises Cow Racing's farm sounds. Needs numpy and ffmpeg: python3 tools/make_audio.py"""
import pathlib, subprocess, tempfile, wave
import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(4)


def band(x, lo, hi):
    f = np.fft.rfft(x)
    k = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f * np.exp(-((np.clip(lo - k, 0, None) / (lo * .3 + 1)) ** 2) - (np.clip(k - hi, 0, None) / (hi * .3)) ** 2), len(x))


def add(track, sound, at, gain=1.0, wrap=False):
    i = int(at * SR)
    idx = np.arange(i, i + len(sound))
    if wrap:
        np.add.at(track, idx % len(track), sound * gain)
    else:
        keep = idx < len(track)
        track[idx[keep]] += sound[keep] * gain


def moo(dur=.85, base=150.0):
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    bend = np.interp(u, [0, .2, .6, 1], [.8, 1.25, 1.15, .62])
    f0 = base * bend * (1 + .02 * np.sin(TAU * 9 * t))
    phase = np.cumsum(f0) / SR
    # Lips closed on "m", open for "oo", then relax: move the vocal-tract resonances.
    opening = np.interp(u, [0, .08, .2, .8, 1], [0, .15, 1, .9, .3])
    f1, f2 = 230 + 270 * opening, 750 + 250 * opening
    out = np.zeros_like(t)
    for h in range(1, 28):
        f = f0 * h
        amp = (1 / (1 + ((f - f1) / 90) ** 2) + .5 * opening / (1 + ((f - f2) / 130) ** 2)
               + .1 * opening / (1 + ((f - 2300) / 300) ** 2) + .02 / h)
        out += amp * np.sin(TAU * phase * h)
    out += band(rng.normal(size=len(t)), 300, 1200) * .05 * opening
    growl = 1 - .35 * (.5 + .5 * np.sin(TAU * 38 * t)) # an annoyed rasp
    return out * growl * np.interp(u, [0, .05, .18, .75, 1], [0, .6, 1, .8, 0])


def note(freq=640, dur=.9):
    t = np.arange(int(dur * SR)) / SR
    return sum(np.sin(TAU * freq * h * t) / h ** 1.6 * np.exp(-t * (2 + h)) for h in range(1, 8)) * np.minimum(1, t * 200)


def save(name, x, peak):
    x = x / np.max(np.abs(x)) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setparams((1, 2, SR, 0, "NONE", ""))
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "4", str(OUT / name)], check=True)


TAU = 2 * np.pi
save("moo.ogg", moo(), .8)

t = np.arange(int(.7 * SR)) / SR
splash = band(rng.normal(size=len(t)), 350, 3500) * np.minimum(1, t * 90) * np.exp(-t * 7)
save("splash.ogg", splash + band(rng.normal(size=len(t)), 90, 320) * np.exp(-t * 14) * 1.5, .8)



def tune(notes, length, ring):
    out = np.zeros(int(length * SR))
    for at, f in notes:
        add(out, note(f, ring), at, .55)
    return out


save("victory.ogg", tune([(0, 523), (.16, 659), (.32, 784), (.52, 1047), (.84, 784), (1.0, 1047)], 2.4, 1.2), .8)
save("loser.ogg", tune([(0, 392), (.3, 370), (.6, 349), (.95, 262)], 2.4, 1.2), .8)
