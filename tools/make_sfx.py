# Makes the game's sound effects (all synthesized, so there are no licences to worry about).
# Run: python3 tools/make_sfx.py  -> writes assets/sfx/*.wav
import numpy as np
from scipy import signal
import wave, os

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a, d, s=0.0, r=0.0, sl=0.0):
    """attack, decay to sustain level, hold, release (seconds) over n samples"""
    out = np.zeros(n)
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    A = max(A, 1)
    out[:A] = np.linspace(0, 1, A) ** 0.7 if A < n else np.linspace(0, 1, n)
    i = A
    if i < n:
        k = min(D, n - i)
        out[i:i + k] = 1 + (sl - 1) * (1 - np.exp(-5 * np.arange(k) / max(D, 1)))
        i += k
    if i < n:
        out[i:] = sl
    if R > 0:
        k = min(R, n)
        out[n - k:] *= np.linspace(1, 0, k) ** 1.5
    return out


def expdec(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def sweep(f0, f1, d, curve=1.0):
    t = t_(d)
    k = (t / d) ** curve
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR), f


def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, x)


def lp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "low")
    return signal.lfilter(b, a, x)


def hp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "high")
    return signal.lfilter(b, a, x)


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def bell(f, d, tau=0.35, ratio=3.5, idx=2.0):
    t = t_(d)
    m = np.sin(2 * np.pi * f * ratio * t) * idx * np.exp(-t / (tau * 0.5))
    # soft attack (no click) and a smooth tail so the note never stops suddenly
    att = np.clip(t / 0.003, 0, 1)
    return np.sin(2 * np.pi * f * t + m) * np.exp(-t / tau) * att * (1 - (t / d) ** 3)


def pad(x, d):
    n = int(SR * d)
    return np.concatenate([x, np.zeros(max(0, n - len(x)))])[:max(n, len(x))]


def mix(*parts):
    n = max(len(p[1]) + int(p[0] * SR) for p in parts)
    out = np.zeros(n)
    for start, x in parts:
        i = int(start * SR)
        out[i:i + len(x)] += x
    return out


def reverb(x, wet=0.18, size=1.0):
    # small Schroeder room so sounds don't feel dry and harsh
    out = np.concatenate([x, np.zeros(int(SR * 0.6 * size))])
    y = np.zeros_like(out)
    for dl, g in [(1557, 0.84), (1617, 0.83), (1491, 0.82), (1422, 0.81)]:
        d = int(dl * size)
        a = np.zeros(d + 1); a[0] = 1; a[d] = -g * 0.5
        y += signal.lfilter([1.0], a, out)
    y /= 4
    for dl in [225, 556]:
        d = int(dl * size)
        b = np.zeros(d + 1); b[0] = -0.5; b[d] = 1
        a = np.zeros(d + 1); a[0] = 1; a[d] = -0.5
        y = signal.lfilter(b, a, y)
    y = lp(y, 6000)
    return out * (1 - wet) + y * wet


def fade_out(x, d=0.02):
    k = min(len(x), int(SR * d))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def save(name, x, peak=0.89):
    x = x - np.mean(x[: min(len(x), 2000)]) * 0  # keep DC as is (filters remove it)
    x = hp(x, 40)
    x = np.tanh(x / np.max(np.abs(x)) * 1.2) / np.tanh(1.2)
    x = fade_out(x * peak, 0.015)
    # even out loudness so no sound jumps out (each name can sit a little higher or lower)
    target = {"click": -18, "coin": -15, "eat": -15, "lose": -15, "win": -14, "roar": -12}.get(name, -14)
    r = 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)
    x = x * min(1.0, 10 ** ((target - r) / 20))
    # trim trailing silence
    idx = np.where(np.abs(x) > 0.002)[0]
    if len(idx):
        x = x[: min(len(x), idx[-1] + int(SR * 0.03))]
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(name, f"{len(x)/SR:.2f}s")


# ---------------------------------------------------------------- the sounds

def s_bite():
    # a quick snap of the jaws: crunchy click, a crisp crack and a little thump
    d = 0.22
    n = int(SR * d)
    crunch = bp(noise(d), 1800, 6000) * expdec(n, 0.025)
    crunch2 = pad(bp(noise(0.12), 900, 3500) * expdec(int(SR * 0.12), 0.02), d)
    thump, _ = sweep(180, 70, 0.12, 0.6)
    thump = pad(thump * expdec(len(thump), 0.035), d)
    click = pad(hp(noise(0.006), 3000) * np.linspace(1, 0, int(SR * 0.006)), d)
    x = mix((0, crunch * 0.6), (0.035, crunch2 * 0.55), (0, thump * 0.9), (0, click * 0.7))
    return reverb(x, 0.1, 0.6)


def s_eat():
    # a happy "nom": a bubbly pop that bends up, then a tiny sparkle
    pop, _ = sweep(320, 820, 0.09, 0.5)
    pop = pop * env(len(pop), 0.004, 0.08, 0, 0.02)
    pop2, _ = sweep(420, 980, 0.07, 0.5)
    pop2 = pop2 * env(len(pop2), 0.003, 0.06, 0, 0.02)
    sp = bell(1760, 0.25, 0.08, 2.0, 1.2) * 0.25
    x = mix((0, lp(pop, 3000) * 0.9), (0.075, lp(pop2, 3500) * 0.7), (0.11, sp))
    return reverb(x, 0.15, 0.7)


def s_hurt():
    # cartoon "oof": a soft thud and a short bendy cry down
    d = 0.32
    t = t_(d)
    f = 520 * np.exp(-t * 3.2) + 160
    vib = 1 + 0.04 * np.sin(2 * np.pi * 28 * t)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    voice = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * env(len(t), 0.01, 0.25, 0.0, 0.05)
    voice = lp(voice, 2200)
    thud, _ = sweep(140, 50, 0.15, 0.5)
    thud = thud * expdec(len(thud), 0.05)
    hit = bp(noise(0.05), 300, 1500) * expdec(int(SR * 0.05), 0.012)
    x = mix((0, voice * 0.7), (0, thud * 0.9), (0, hit * 0.5))
    return reverb(x, 0.12, 0.7)


def s_jump():
    # a springy "boing" upwards
    d = 0.3
    t = t_(d)
    f = 210 + 520 * (1 - np.exp(-t * 14))
    wob = 1 + 0.06 * np.sin(2 * np.pi * 18 * t) * np.exp(-t * 6)
    ph = 2 * np.pi * np.cumsum(f * wob) / SR
    x = (np.sin(ph) + 0.25 * np.sin(2 * ph)) * env(len(t), 0.005, 0.25, 0.0, 0.05)
    x = lp(x, 3000)
    air = hp(noise(0.12), 2500) * expdec(int(SR * 0.12), 0.03) * 0.15
    return reverb(mix((0, x * 0.8), (0, air)), 0.1, 0.6)


def s_coin():
    # bright two-note pickup chime
    a = bell(1318.5, 0.5, 0.14, 2.0, 1.0)
    b = bell(1975.5, 0.5, 0.3, 2.0, 1.0)
    return reverb(mix((0, a * 0.6), (0.07, b * 0.7)), 0.2, 0.8)


def s_orb():
    # a soft magical "whum" with a rising shimmer
    d = 0.55
    t = t_(d)
    base = np.sin(2 * np.pi * 440 * t + 2 * np.sin(2 * np.pi * 220 * t) * np.exp(-t * 4)) * env(len(t), 0.02, 0.5, 0, 0.1)
    sh = np.zeros(len(t))
    for i, f in enumerate([880, 1108.7, 1318.5, 1760]):
        sh += pad(bell(f, 0.4, 0.15, 2.0, 0.8), d)[: len(t)] * 0.3 * (i + 1) / 4 if i == 0 else 0
    notes = mix(*[(0.05 * i, bell(f, 0.35, 0.14, 2.0, 0.8) * 0.28) for i, f in enumerate([880, 1108.7, 1318.5, 1760])])
    return reverb(mix((0, base * 0.5), (0, notes)), 0.25, 1.0)


def s_ding():
    # card or unlock: a clear bell
    a = bell(1046.5, 1.4, 0.45, 3.5, 1.6)
    b = bell(1568, 1.3, 0.4, 3.5, 1.2) * 0.5
    return reverb(mix((0, a * 0.7), (0, b)), 0.25, 1.0)


def s_levelup():
    # rising four-note arpeggio with a shimmer on top
    notes = [523.25, 659.25, 783.99, 1046.5]
    parts = []
    for i, f in enumerate(notes):
        t = t_(0.5)
        tone = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) + 0.12 * np.sin(2 * np.pi * 3 * f * t))
        tone *= env(len(t), 0.005, 0.45, 0, 0.1)
        parts.append((i * 0.075, tone * 0.45))
        parts.append((i * 0.075, bell(f * 2, 0.5, 0.25, 2.0, 0.8) * 0.18))
    sh = hp(noise(0.6), 6000) * env(int(SR * 0.6), 0.2, 0.4, 0, 0.1) * 0.05
    parts.append((0.15, sh))
    return reverb(mix(*parts), 0.28, 1.1)


def s_chest():
    # wooden lid creaks open, then treasure sparkles
    d = 0.35
    t = t_(d)
    f = 180 + 90 * np.sin(2 * np.pi * 3 * t)
    creak = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) * (0.5 + 0.5 * np.sin(2 * np.pi * 40 * t))
    creak = bp(creak, 400, 2500) * env(len(t), 0.03, 0.3, 0, 0.05) * 0.35
    knock = bp(noise(0.06), 150, 800) * expdec(int(SR * 0.06), 0.015)
    sparkle = mix(*[(0.03 * i + rng.uniform(0, 0.02), bell(f2, 0.45, 0.2, 2.0, 1.0) * 0.22) for i, f2 in enumerate([1568, 1975.5, 2349.3, 2637, 3136])])
    return reverb(mix((0, knock * 0.8), (0.02, creak), (0.3, sparkle)), 0.25, 1.0)


def s_click():
    # soft wooden UI tap
    d = 0.06
    n = int(SR * d)
    tone = np.sin(2 * np.pi * 1450 * t_(d)) * expdec(n, 0.012)
    tick = bp(noise(d), 2000, 7000) * expdec(n, 0.004)
    return mix((0, tone * 0.6), (0, tick * 0.5))


def s_skill():
    # a whoosh with a magic sparkle
    d = 0.45
    n = int(SR * d)
    nz = noise(d)
    t = t_(d)
    fc = 500 + 3500 * np.sin(np.pi * t / d)
    out = np.zeros(n)
    # sweep a band-pass through the noise in small blocks
    blk = 512
    for i in range(0, n, blk):
        f = float(fc[min(i, n - 1)])
        seg = bp(nz[max(0, i - 2048):i + blk], max(100, f * 0.6), min(18000, f * 1.6))
        out[i:i + blk] = seg[-len(out[i:i + blk]):]
    out *= np.sin(np.pi * t / d) ** 1.5
    sp = mix(*[(0.12 + 0.04 * i, bell(f, 0.3, 0.12, 2.0, 0.8) * 0.15) for i, f in enumerate([1318.5, 1760, 2093])])
    return reverb(mix((0, out * 0.7), (0, sp)), 0.2, 0.9)


def s_roar():
    # a big boss growl
    d = 1.1
    t = t_(d)
    f = 95 + 25 * np.sin(2 * np.pi * 1.3 * t) - 20 * t
    trem = 0.7 + 0.3 * np.sin(2 * np.pi * 23 * t + 3 * np.sin(2 * np.pi * 2 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    growl = signal.sawtooth(ph) * trem
    growl = lp(growl, 1400) + 0.6 * bp(noise(d) * trem, 200, 1800)
    growl *= env(len(t), 0.06, 0.4, 0.75, 0.35, 0.75)
    sub = np.sin(ph * 0.5) * env(len(t), 0.05, 0.6, 0.5, 0.3, 0.5) * 0.5
    return reverb(mix((0, growl * 0.7), (0, sub)), 0.3, 1.3)


def brass(f, d):
    t = t_(d)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    x = signal.sawtooth(ph) * 0.6 + signal.square(ph) * 0.2 + np.sin(ph) * 0.4
    e = env(len(t), 0.03, 0.2, 0.7, 0.12, 0.7)
    # brighter at the start, like a real horn
    return lp(x, 2600) * e


def s_win():
    # short fanfare: da-da-da-daaa
    seq = [(0, 523.25, 0.14), (0.15, 523.25, 0.14), (0.3, 523.25, 0.14), (0.45, 659.25, 0.18), (0.65, 783.99, 0.6)]
    parts = [(st, brass(f, d) * 0.5) for st, f, d in seq]
    parts += [(0.65, brass(523.25, 0.6) * 0.25), (0.65, brass(659.25, 0.6) * 0.2)]
    parts += [(0.65, bell(2093, 0.8, 0.3, 2.0, 0.6) * 0.15)]
    return reverb(mix(*parts), 0.25, 1.2)


def s_lose():
    # gentle sad slide down: wah-wah-waaah
    parts = []
    for i, (f, d) in enumerate([(392, 0.3), (370, 0.3), (349.2, 0.3)]):
        parts.append((i * 0.32, brass(f, d) * 0.45))
    t = t_(0.9)
    f = 330 * (1 - 0.12 * (t / 0.9))
    wob = 1 + 0.02 * np.sin(2 * np.pi * 6 * t)
    ph = 2 * np.pi * np.cumsum(f * wob) / SR
    last = lp(signal.sawtooth(ph) * 0.6 + np.sin(ph) * 0.4, 1800) * env(len(t), 0.03, 0.3, 0.7, 0.4, 0.7)
    parts.append((0.96, last * 0.45))
    return reverb(mix(*parts), 0.22, 1.1)


if __name__ == "__main__":
    for nm, fn in [("bite", s_bite), ("eat", s_eat), ("hurt", s_hurt), ("jump", s_jump), ("coin", s_coin), ("orb", s_orb),
                   ("ding", s_ding), ("levelup", s_levelup), ("chest", s_chest), ("click", s_click), ("skill", s_skill),
                   ("roar", s_roar), ("win", s_win), ("lose", s_lose)]:
        save(nm, fn())
