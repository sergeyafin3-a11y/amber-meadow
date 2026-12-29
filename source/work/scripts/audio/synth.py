"""Small acoustic-style synthesis kit. Everything is computed here, no samples."""
import numpy as np, subprocess, os
from numba import njit
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
SR = 44100
OUT = os.path.expanduser('~/game/audio'); WAV = os.path.expanduser('~/work/out/audio')
def mtof(m): return 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)
def db(x): return 10 ** (x / 20)
def filt(x, kind, f, order=2):
    return sosfilt(butter(order, np.asarray(f) / (SR / 2), kind, output='sos'), x)

# ---------- plucked string (extended Karplus-Strong) ----------
@njit(cache=True)
def _ks(exc, n, N, ap, g, a):
    buf = np.zeros(N); out = np.zeros(n); lp = 0.0; x1 = 0.0; y1 = 0.0; p = 0
    for i in range(n):
        s = buf[p]
        lp = (1 - a) * s + a * lp            # string loss filter
        v = g * lp
        y = ap * v + x1 - ap * y1            # fractional delay all-pass
        x1 = v; y1 = y
        if i < exc.size: y0 = y + exc[i]
        else: y0 = y
        buf[p] = y0; p += 1
        if p == N: p = 0
        out[i] = y0
    return out

def pluck(midi, dur, vel=.7, rng=None, t60=6.0, hf=.6, bright=1.0, pos=.17, cents=0., release=.05):
    """t60: sustain at f0 ; hf: t60 at 3 kHz ; pos: plucking point on the string"""
    rng = rng or np.random.default_rng(0)
    f = float(mtof(midi)) * 2 ** (cents / 1200)
    t0 = t60 * (110 / f) ** .38; t3 = hf * (220 / f) ** .12
    H0 = 10 ** (-3 / (f * t0)); H3 = 10 ** (-3 / (f * t3)); r = min(H3 / H0, .9999)
    c0 = np.cos(2 * np.pi * f / SR); c3 = np.cos(2 * np.pi * max(3000, f * 2.5) / SR)
    mag = lambda a, c: (1 - a) / np.sqrt(1 - 2 * a * c + a * a)
    lo, hi = 0., .95
    for _ in range(40):
        a = (lo + hi) / 2
        if mag(a, c3) / mag(a, c0) > r: lo = a
        else: hi = a
    g = min(H0 / mag(a, c0), .99995)
    w = 2 * np.pi * f / SR
    pd = np.arctan2(a * np.sin(w), 1 - a * np.cos(w)) / w
    D = SR / f - pd; N = int(D - .3); fr = D - N
    ap = np.sin((1 - fr) * w / 2) / np.sin((1 + fr) * w / 2)
    n = int((dur + release) * SR)
    # finger pluck: soft asymmetric pulse + a little flesh/nail noise
    L = int(N * .9) + 8
    fc = bright * (1300 + 4300 * vel ** 1.4) * (1 + .15 * rng.standard_normal())
    e = np.zeros(L + int(.004 * SR)); e[2] = 1
    nz = rng.standard_normal(L) * np.hanning(L * 2)[L:] if L > 4 else np.zeros(L)
    e[2:2 + L] += .05 * nz
    e = filt(filt(e, 'low', min(fc, 9000), 1), 'low', min(fc * 1.7, 12000), 1)
    e = filt(e, 'low', 1.9 * f + 120, 1) * 2.1        # plucked string: harmonics fall ~1/n
    P = pos * (1 + .12 * rng.standard_normal()); k = max(1, int(P * N))
    e2 = np.zeros(e.size + k); e2[:e.size] += e; e2[k:] -= e
    y = _ks(e2 * 8, n, N, ap, g, a)
    y = filt(y, 'high', max(35, f * .5), 1)
    m = int(release * SR); y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return y * vel ** 1.15 * (200 / f) ** .6

def body_ir(seed=3, kind='nylon'):
    rng = np.random.default_rng(seed); n = int(.35 * SR); t = np.arange(n) / SR
    # (Hz, Q, gain at resonance relative to the direct sound). Low Q on purpose: a body colours, it must not sing its own notes
    modes = [(103, 7, 1.1), (212, 8, 1.2), (243, 8, .5), (315, 9, .55), (405, 10, .55), (520, 10, .45), (690, 11, .4),
             (880, 12, .35), (1150, 12, .35), (1500, 13, .3), (2100, 14, .3), (2900, 14, .3), (3900, 14, .25), (5200, 14, .2)]
    ir = np.zeros(n)
    for f, Q, a in modes: tau = Q / (np.pi * f); ir += a * 2 / (tau * SR) * np.sin(2 * np.pi * f * t) * np.exp(-t / tau) * rng.choice([-1, 1])
    ir[0] += 1
    return ir

# ---------- felt piano (modal) ----------
@njit(cache=True)
def _modes(n, fr, am, ph, d1, d2, mix, sr):
    out = np.zeros(n)
    for k in range(fr.size):
        w = 2 * np.pi * fr[k] / sr; c = 2 * np.cos(w); y1 = np.sin(ph[k] - w); y2 = np.sin(ph[k] - 2 * w)
        e1 = am[k] * (1 - mix); e2 = am[k] * mix; r1 = np.exp(-1 / (d1[k] * sr)); r2 = np.exp(-1 / (d2[k] * sr))
        for i in range(n):
            y = c * y1 - y2; y2 = y1; y1 = y
            out[i] += y * (e1 + e2); e1 *= r1; e2 *= r2
    return out

def piano(midi, dur, vel=.5, rng=None, release=.28, soft=1.0):
    rng = rng or np.random.default_rng(0); f = float(mtof(midi)); n = int((dur + release) * SR)
    B = 1.6e-4 * 2 ** ((midi - 48) / 14); K = int(min(28, 7500 / f)); k = np.arange(1, K + 1)
    fk = f * k * np.sqrt(1 + B * k * k)
    fc = (620 + 1500 * vel ** 1.5 + f * .9) / soft
    am = np.exp(-fk / fc) * np.abs(np.sin(np.pi * k * .118)) ** .8 / k ** .35
    am *= 1 + .18 * rng.standard_normal(K); am /= np.sqrt((am ** 2).sum())
    tau = 3.4 * (130 / f) ** .55 / (1 + (fk / 1250) ** 1.45 + .1 * k)
    out = np.zeros((2, n))
    for j, c in enumerate((-.7, .55)):                 # two strings, gentle beating
        c += .25 * rng.standard_normal()
        y = _modes(n, fk * 2 ** (c / 1200), am, rng.uniform(-.4, .4, K), tau * .45, tau * 1.7, .38, float(SR))
        out[j] += y; out[1 - j] += y * .72
    a = int((.004 + .007 * (1 - vel)) * SR); out[:, :a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    m = int(.07 * SR); th = filt(rng.standard_normal(m), 'band', [90, 520], 1) * np.exp(-np.arange(m) / SR / .013)
    out[:, :m] += th * .10 * (.5 + vel)                 # felt thump
    m = int(release * SR); out[:, -m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return out * vel ** 1.2 * .5

# ---------- bowed warm pad ----------
@njit(cache=True)
def _saws(ph0, f, fcut, sr, K):
    n = f.size; out = np.zeros(n); p = ph0
    for i in range(n):
        p += f[i] / sr; p -= np.floor(p); s = 0.0
        # additive, computed with Chebyshev recurrence
        th = 2 * np.pi * p; c = 2 * np.cos(th); a = 0.0; b = np.sin(th)
        for k in range(1, K + 1):
            fk = f[i] * k; x = fk / fcut
            s += b / k / (1 + x * x)
            a, b = b, c * b - a
        out[i] = s
    return out

def slow(n, rate, rng, smooth=True):
    m = max(4, int(n / SR * rate) + 4); p = rng.standard_normal(m)
    from scipy.interpolate import CubicSpline
    return CubicSpline(np.arange(m), p)(np.linspace(0, m - 3, n))

def bowed(midi, dur, vel=.5, rng=None, att=.9, rel=1.3, cut=1100):
    rng = rng or np.random.default_rng(0); n = int((dur + rel) * SR); t = np.arange(n) / SR; f = float(mtof(midi))
    out = np.zeros((2, n)); K = int(min(24, 5000 / f))
    for v in range(4):
        cents = [-7, -2.5, 3, 7.5][v] + 1.6 * slow(n, .7, rng)
        vib = 5 * np.sin(2 * np.pi * (4.7 + .3 * v) * t + rng.uniform(0, 6)) * np.clip((t - .5) / 1.2, 0, 1)
        y = _saws(rng.uniform(), f * 2 ** ((cents + vib) / 1200), cut * (1 + .25 * vel), float(SR), K)
        y *= 1 + .07 * slow(n, 1.5, rng); p = [.2, .4, .6, .8][v]
        out[0] += y * np.sqrt(1 - p); out[1] += y * np.sqrt(p)
    nz = filt(rng.standard_normal(n), 'band', [f * 1.5, min(f * 7, 6000)], 1) * .012
    e = np.minimum(1, t / att); e = np.sin(e * np.pi / 2) ** 2
    m = int(rel * SR); e[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return (out * .3 + nz) * e * vel

# ---------- breath lead (one continuous line, so legato is real) ----------
@njit(cache=True)
def _lead(f, amp, prof, expo, sr, lp):
    n = f.size; out = np.zeros(n); p = 0.0
    for i in range(n):
        p += f[i] / sr; p -= np.floor(p)
        A = amp[i]
        if A < 1e-5: continue
        th = 2 * np.pi * p; c = 2 * np.cos(th); a = 0.0; b = np.sin(th); s = 0.0
        for k in range(prof.size):
            fk = f[i] * (k + 1)
            if fk > 9000: break
            s += b * prof[k] * A ** (1 + expo * k) / (1 + (fk / lp) ** 2)
            a, b = b, c * b - a
        out[i] = s
    return out

def lead(notes, total, kind='flute', rng=None):
    """notes: (t, dur, midi, vel) sorted. Returns mono of `total` seconds (caller wraps)."""
    rng = rng or np.random.default_rng(1); n = int(total * SR); t = np.arange(n) / SR
    m = np.zeros(n); a = np.zeros(n); vibd = np.zeros(n)
    notes = sorted(notes); m[:] = notes[0][2]
    for i, (t0, d, p, v) in enumerate(notes):
        i0 = int(t0 * SR); nxt = notes[i + 1][0] if i + 1 < len(notes) else 1e9
        leg = nxt - (t0 + d) < .09
        i1 = int((nxt if leg else t0 + d) * SR); i1 = min(i1, n)
        m[i0:] = p; L = i1 - i0; x = np.arange(L) / SR; dd = L / SR
        shape = v * (.80 + .2 * np.sin(np.pi * np.clip(x / dd, 0, 1) ** .8))
        prev = i > 0 and t0 - (notes[i - 1][0] + notes[i - 1][1]) < .09
        if prev: shape *= 1 - .30 * np.exp(-((x - .012) / .02) ** 2)
        a[i0:i1] = shape
        vibd[i0:i1] = np.clip((x - .32) / .5, 0, 1) * (1 if dd > .55 else .25)
    k = {'flute': .016, 'harmonica': .013}[kind]
    from scipy.signal import lfilter
    def lp1(x, tau): c = np.exp(-1 / (tau * SR)); return lfilter([1 - c], [1, -c], x)
    m = lp1(lp1(np.r_[np.full(1000, m[0]), m], k), k * .7)[1000:]
    a = lp1(lp1(a, .028), .018); vibd = lp1(vibd, .06)
    rate = 4.9 + .35 * slow(n, .8, rng); ph = 2 * np.pi * np.cumsum(rate) / SR
    drift = 3 * slow(n, .5, rng)
    if kind == 'flute':
        cents = vibd * 13 * np.sin(ph) + drift - 22 * np.exp(-a * 14)
        amp = a * (1 + .10 * vibd * np.sin(ph - .6))
        prof = np.array([1, .42, .2, .085, .045, .02, .01])
        y = _lead(mtof(m + cents / 100), amp, prof, .35, float(SR), 3600.)
        nz = rng.standard_normal(n)
        br = filt(nz, 'band', [700, 3800], 1) * .026 + filt(nz, 'band', [2500, 7000], 1) * .010
        y += br * amp ** 1.3 * (1 + .3 * vibd * np.sin(ph))
    else:
        prof = np.array([1, .62, .74, .4, .34, .24, .2, .13, .1, .07, .05, .03])
        y = 0
        for c0 in (-2.6, 2.9):
            cents = vibd * 7 * np.sin(ph) + drift - 28 * np.exp(-a * 12) + c0
            amp = a * (1 + .17 * vibd * np.sin(ph - .4))
            y = y + .55 * _lead(mtof(m + cents / 100), amp, prof, .16, float(SR), 1700.)
        y += filt(rng.standard_normal(n), 'band', [900, 4200], 1) * .018 * a
        y = y + .5 * filt(y, 'band', [480, 900], 1)
    return y

# ---------- room ----------
def room_ir(rt=1.6, seed=5, pre=.014, hi=4500, dur=None):
    rng = np.random.default_rng(seed); n = int((dur or rt * 1.25) * SR); t = np.arange(n) / SR; out = np.zeros((2, n))
    bands = [(60, 250, 1.0), (250, 700, 1.0), (700, 1800, .85), (1800, 4200, .6), (4200, 9000, .33)]
    for ch in range(2):
        for lo, h, k in bands:
            x = filt(rng.standard_normal(n), 'band', [lo, h], 2)
            out[ch] += x * 10 ** (-3 * t / (rt * k)) / np.sqrt((h - lo)) * 30 * (1 if h < hi else .5)
        d = 1 - np.exp(-t / .012); out[ch] *= d
        for _ in range(9):
            i = int(rng.uniform(.006, .055) * SR); out[ch, i] += rng.choice([-1, 1]) * rng.uniform(.8, 2.2) * np.exp(-i / SR / .03)
    out = np.c_[np.zeros((2, int(pre * SR))), out]
    return out / np.sqrt((out ** 2).sum(1).mean())

def cconv(x, ir):                      # circular: loop tails wrap by construction
    n = x.shape[-1]; L = ir.shape[-1]
    if L > n: raise ValueError
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n); return y

def cfilt(x, kind, f, order=1):        # circular zero-phase-free EQ via frequency response
    from scipy.signal import sosfreqz
    n = x.shape[-1]; sos = butter(order, np.asarray(f) / (SR / 2), kind, output='sos')
    w = np.fft.rfftfreq(n) * 2 * np.pi; H = np.ones(w.size, complex); z = np.exp(-1j * w)
    for s in sos: H *= (s[0] + s[1] * z + s[2] * z * z) / (s[3] + s[4] * z + s[5] * z * z)
    return np.fft.irfft(np.fft.rfft(x, n) * H, n)

def shelf(x, f, gdb): return x + (db(gdb) - 1) * cfilt(x, 'high', f, 1)

class Loop:
    def __init__(s, seconds): s.n = int(round(seconds * SR)); s.bus = {}
    def add(s, name, sig, t, gain=1., pan=0.):
        b = s.bus.setdefault(name, np.zeros((2, s.n)))
        if sig.ndim == 1:
            th = (pan + 1) * np.pi / 4; sig = np.stack([sig * np.cos(th), sig * np.sin(th)])
        i = int(round(t * SR)) % s.n; L = sig.shape[1]; k = 0
        while k < L:
            m = min(L - k, s.n - i); b[:, i:i + m] += gain * sig[:, k:k + m]; k += m; i = 0

def lufs(x):
    from scipy.signal import lfilter
    x = np.atleast_2d(x)
    y = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], x)
    y = lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], y)
    B = int(.4 * SR); H = B // 4
    if y.shape[1] < B: return -.691 + 10 * np.log10((y ** 2).mean(1).sum() + 1e-12)
    c = np.cumsum(np.c_[np.zeros(y.shape[0]), y ** 2], 1); i = np.arange(0, y.shape[1] - B, H)
    p = ((c[:, i + B] - c[:, i]) / B).sum(0); l = -.691 + 10 * np.log10(p + 1e-12)
    p = p[l > -70]; g = -.691 + 10 * np.log10(p.mean()) - 10; q = p[-.691 + 10 * np.log10(p) > g]
    return -.691 + 10 * np.log10(q.mean())

def limit(x, ceil=db(-1.6)):
    """transparent circular look-ahead limiter"""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    pk = np.abs(np.atleast_2d(x)).max(0); g = np.minimum(1, ceil / np.maximum(pk, 1e-9)); w = int(.012 * SR) | 1
    g = uniform_filter1d(minimum_filter1d(g, w, mode='wrap'), w, mode='wrap'); return x * g

def save(name, x, q=4, ext='ogg'):
    import wave
    x = np.atleast_2d(x); p = f'{WAV}/{name}.wav'
    d = (np.clip(x.T, -1, 1) * 32767 + np.random.default_rng(0).uniform(-.5, .5, x.T.shape)).round().astype('<i2')
    with wave.open(p, 'wb') as w: w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', str(q), '-map_metadata', '-1', f'{OUT}/{name}.ogg'], check=True)
