"""All sound effects and ambient loops, synthesised. usage: sfx.py [names]"""
import sys, zlib; sys.path.insert(0, '/root/work/scripts/audio')
from synth import *
from scipy.signal import lfilter
def T(d): return np.arange(int(d * SR)) / SR
def ns(r, d): return r.standard_normal(int(d * SR))
def bp(x, lo, hi, o=1): return filt(x, 'band', [lo, hi], o)
def lp(x, f, o=1): return filt(x, 'low', f, o)
def ad(t, a, d): return (1 - np.exp(-t / a)) * np.exp(-t / d)
def put(y, x, at, g=1.):
    i = int(at * SR); n = i + x.size
    if n > y.size: y = np.r_[y, np.zeros(n - y.size)]
    k = min(int(.012 * SR), x.size // 5); x = x * np.r_[np.ones(x.size - k), np.linspace(1, 0, k)]     # nothing ever ends on a step
    y[i:n] += g * x; return y
def reson(x, fs, q):                                       # parallel formants: (hz, bandwidth, gain)
    y = np.zeros(x.size)
    for f, bw, g in fs:
        R = np.exp(-np.pi * bw / SR); w = 2 * np.pi * f / SR
        y += g * lfilter([(1 - R) * np.sqrt(1 - 2 * R * np.cos(2 * w) + R * R)], [1, -2 * R * np.cos(w), R * R], x)
    return y
def modal(r, fs, d, jit=.015):
    t = T(d); y = np.zeros(t.size)
    for f, tau, g in fs: y += g * np.sin(2 * np.pi * f * (1 + jit * r.standard_normal()) * t + r.uniform(0, .5)) * np.exp(-t / tau)
    return y * (1 - np.exp(-t / .0006))
def grains(r, d, n, lo, hi, tau, env=None):                # crackle: grit, chewing, leaves
    y = np.zeros(int((d + .06) * SR)); at = np.sort(r.uniform(0, d, n))
    for a in at:
        f = np.exp(r.uniform(np.log(lo), np.log(hi))); L = tau * r.uniform(.5, 1.6); t = T(L * 6)
        g = (env(a / d) if env else 1) * r.lognormal(-.5, .6); y = put(y, g * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * np.exp(-t / L) * (1 - np.exp(-t / .0004)), a)[:y.size]
    return y
def thud(f0, f1, tau, d, k=.02): t = T(d); return np.sin(2 * np.pi * (f1 * t + (f0 - f1) * k * (1 - np.exp(-t / k)))) * ad(t, .0018, tau)
def voice(f0, K=60, tilt=1.1, r=None, jitter=.0):          # glottal source, band-limited
    n = f0.size
    if r is not None and jitter: f0 = f0 * (1 + jitter * lp(r.standard_normal(n), 90) * 12)
    ph = 2 * np.pi * np.cumsum(f0) / SR; y = np.zeros(n)
    for k in range(1, K + 1):
        m = np.clip((9500 - k * f0) / 1500, 0, 1)
        if m.max() == 0: break
        y += m * np.sin(k * ph + .3 * k) / k ** tilt
    return y, ph
def curve(t, pts):
    from scipy.interpolate import PchipInterpolator
    a = np.array(pts, float); return PchipInterpolator(a[:, 0], a[:, 1])(np.clip(t, a[0, 0], a[-1, 0]))
S = {}
def snd(*names, level=-20., q=4):
    def w(fn):
        for i, n in enumerate(names): S[n] = (fn, i, level, q)
        return fn
    return w
# ---- horse ----
@snd('hoof_grass_1', 'hoof_grass_2', 'hoof_grass_3', level=-23)
def hoof_grass(r, i):
    f = [1, .92, 1.07][i]; y = thud(150 * f, 68 * f, .040, .3); t = T(.3)
    y = y + .5 * lp(ns(r, .3), 420, 2) * ad(t, .003, .03) * 2 + .55 * bp(ns(r, .3), 900, 3600) * ad(t, .010, .036)
    y = put(y, .16 * grains(r, .10, 16, 1500, 4500, .0016), .015); return put(y, .35 * thud(120 * f, 60, .03, .2), .028 + .006 * i)
@snd('hoof_dirt_1', 'hoof_dirt_2', 'hoof_dirt_3', level=-21)
def hoof_dirt(r, i):
    f = [1, 1.08, .93][i]; y = thud(190 * f, 78 * f, .034, .28); t = T(.28)
    y = y + 1.15 * modal(r, [(365 * f, .015, 1), (640 * f, .012, .8), (1020 * f, .008, .5)], .28, .03) + .55 * lp(ns(r, .28), 1500, 1) * ad(t, .001, .016)
    y = put(y, .14 * grains(r, .09, 18, 900, 3800, .0018), .012); return put(y, .4 * hoof_part(r, f), .026 + .007 * i)
def hoof_part(r, f): return thud(160 * f, 85 * f, .022, .15) + .9 * modal(r, [(420 * f, .011, 1), (790 * f, .008, .7)], .15, .03)
@snd('hoof_wood_1', 'hoof_wood_2', level=-21)
def hoof_wood(r, i):
    f = [1, .9][i]; y = modal(r, [(118 * f, .045, .6), (196 * f, .040, .8), (331 * f, .034, .9), (548 * f, .026, 1.), (905 * f, .016, .7), (1490 * f, .008, .35)], .45, .02)
    y += .3 * lp(ns(r, .45), 2200) * ad(T(.45), .0006, .006); return put(y, .33 * modal(r, [(210 * f, .03, 1), (580 * f, .018, .7), (1010 * f, .009, .4)], .3), .031)
@snd('step_grass_1', 'step_grass_2', 'step_grass_3', level=-29)
def step_grass(r, i):
    t = T(.26); a = .045 + .01 * i
    e = np.exp(-((t - a) / .026) ** 2) + .55 * np.exp(-((t - a - .075) / .03) ** 2)
    y = bp(ns(r, .26), 900, 3800) * e * .6 + .35 * thud(120, 75, .025, .26); return put(y, .22 * grains(r, .15, 26, 1200, 4800, .0014, lambda u: np.sin(np.pi * u)), .02)
@snd('snort_1', 'snort_2', level=-21)
def snort(r, i):
    d = [.75, .95][i]; t = T(d); fl = curve(t, [(0, 27), (.3, 22), (d, 15)]); ph = np.cumsum(fl * (1 + .22 * slow(t.size, 14, r))) / SR * 2 * np.pi
    flap = (.5 + .5 * np.sin(ph + .5 * lp(ns(r, d), 8) * 8)) ** 1.4 * np.exp(.18 * slow(t.size, 20, r)); dep = curve(t, [(0, .05), (.16, .25), (.3, .72), (d, .8)])
    e = curve(t, [(0, 0), (.035, 1), (.16, .9), (.34, .42), (d - .2, .10), (d, 0)]) * (1 - dep + dep * flap)
    x = ns(r, d); y = reson(x, [(430, 160, 1.3), (980, 260, 1.), (1750, 420, .6), (2900, 800, .33)], 1) * e
    buzz, _ = voice(fl * 0 + 70 + 12 * flap, 30, 1.3, r, .02); y += .20 * np.abs(y).max() * reson(buzz, [(240, 90, 1), (430, 140, .8)], 1) * e * 1.2 / (.05 + np.abs(reson(buzz, [(240, 90, 1), (430, 140, .8)], 1)).max())
    return lp(y, 4200)
@snd('neigh_soft', level=-20)
def neigh(r, i):
    d = 1.75; t = T(d); env = curve(t, [(0, 0), (.05, .45), (.16, 1), (.55, .95), (.95, .62), (1.3, .34), (1.62, .10), (d, 0)])
    vr = curve(t, [(0, 9), (.4, 11.5), (1.2, 9.5), (d, 7.5)]); vp = 2 * np.pi * np.cumsum(vr) / SR + .6 * lp(ns(r, d), 4) * 14
    dep = curve(t, [(0, .0), (.18, .02), (.5, .075), (1.2, .085), (d, .05)])
    f0 = curve(t, [(0, 430), (.13, 760), (.32, 880), (.6, 800), (.95, 610), (1.3, 440), (d, 300)]) * (1 + dep * np.sin(vp))
    src, ph = voice(f0, 22, .75, r, .010); am = 1 - curve(t, [(0, .05), (.3, .3), (.8, .62), (d, .8)]) * (.5 - .5 * np.sin(vp + .7))
    g0 = f0 * curve(t, [(0, 2.0), (.3, 2.42), (d, 2.55)]); side, _ = voice(g0, 4, 1.2, r, .01)    # horses are biphonic: a second, unrelated pitch
    sub = np.sin(ph / 2) * curve(t, [(0, 0), (.8, .1), (1.2, .55), (d, .8)])
    air = ns(r, d) * (.35 + .65 * np.clip(np.sin(ph), 0, 1)); x = src + .30 * side * curve(t, [(0, 0), (.15, 1), (.9, .6), (1.3, 0), (d, 0)]) + sub + .55 * air
    y = reson(x, [(620, 260, 1.), (1080, 300, .95), (1720, 380, .6), (2650, 520, .42), (3600, 800, .2)], 1) * env * am
    y = put(y, .10 * snort(r, 0) / 1., 1.35); return lp(filt(y, 'high', 220), 4600)
@snd('chew', level=-25)
def chew(r, i):
    y = np.zeros(int(1.5 * SR))
    for k, a in enumerate((0.0, .46, .95)):
        a += .02 * r.standard_normal() * (k > 0); g = [1, .85, .7][k]; c = grains(r, .17, 60, 500, 3000, .0028, lambda u: np.sin(np.pi * u ** .7) + .1); t = T(.25)
        c = put(c, .9 * lp(ns(r, .25), 700, 2) * np.exp(-((t - .08) / .045) ** 2), 0); c = put(c, .35 * thud(210, 120, .03, .15), .15); y = put(y, g * c, max(0, a))
    return lp(y, 3200)
@snd('brush_stroke', level=-29)
def brush(r, i):
    d = .52; t = T(d); e = curve(t, [(0, 0), (.09, .8), (.25, 1), (.40, .55), (d, 0)]); tex = np.clip(1 + .8 * bp(ns(r, d), 60, 240) * 6, 0, 3)
    c = curve(t, [(0, .4), (.25, 1), (d, .5)]); n = ns(r, d); return (bp(n, 900, 2600) * (1.2 - .5 * c) + bp(n, 2200, 5200) * .55 * c) * e * tex
@snd('pat', level=-23)
def pat(r, i):
    def one(g, f): t = T(.2); return g * (thud(210 * f, 105 * f, .028, .2) + .9 * lp(ns(r, .2), 1100, 2) * ad(t, .001, .018) * 2 + .22 * bp(ns(r, .2), 1200, 3000) * ad(t, .001, .009))
    return put(one(1, 1), one(.75, 1.06), .21)
# ---- farm ----
def bubbles(r, d, n, lo, hi, env=None):
    y = np.zeros(int((d + .12) * SR))
    for a in r.uniform(0, d, n):
        f = np.exp(r.uniform(np.log(lo), np.log(hi))); L = 9 / f * r.uniform(.8, 1.8) + .003; t = T(L * 5); g = (env(a / d) if env else 1) * r.lognormal(-.7, .7) * (lo / f) ** .3
        x = np.sin(2 * np.pi * f * (t + r.uniform(1, 6) * t * t)) * np.exp(-t / L) * (1 - np.exp(-t / .001)); y = put(y, g * x, a)[:y.size]
    return y
@snd('water_pour', level=-26)
def pour(r, i):
    d = 1.6; t = T(d + .12); e = curve(t, [(0, 0), (.12, .8), (.4, 1), (1.15, .9), (1.5, .2), (d + .12, 0)])
    return (bubbles(r, d, 260, 420, 2100) * .9 + bp(ns(r, d + .12), 500, 3200)[:t.size] * .22 * (1 + .3 * slow(t.size, 9, r))) * e
@snd('dig', level=-23)
def dig(r, i):
    t = T(.2); y = bp(ns(r, .2), 700, 3000) * curve(t, [(0, 0), (.05, .5), (.11, 1), (.2, 0)]) * .55 * np.clip(1 + 5 * bp(ns(r, .2), 50, 200), 0, 3)
    y = put(y, thud(170, 80, .035, .25), .10); y = put(y, .5 * grains(r, .22, 60, 350, 2400, .003, lambda u: 1 - .7 * u), .11)
    return put(y, .38 * (grains(r, .28, 70, 250, 1800, .004, lambda u: np.sin(np.pi * u) ** .6)[:int(.3 * SR)] + 0) + 0, .36)
@snd('plant', level=-24)
def plant(r, i):
    y = .7 * thud(160, 90, .03, .22); y = put(y, .4 * grains(r, .12, 30, 400, 2200, .003), .0); y = put(y, .6 * thud(190, 105, .025, .2), .17)
    t = T(.16); return put(y, .28 * np.sin(2 * np.pi * (420 * t + 900 * t * t)) * ad(t, .004, .035), .19)
@snd('harvest_pop', level=-22)
def pop(r, i):
    y = .35 * bp(grains(r, .09, 40, 1200, 4200, .0015), 900, 5000); t = T(.2); f = 330 + 520 * (1 - np.exp(-t / .03))
    y = put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * ad(t, .003, .032), .055); return put(y, .3 * np.sin(2 * np.pi * 1318.5 * t) * ad(t, .003, .05), .095)
def bell(f, d, g=1., br=1., r=None):
    t = T(d); y = 0
    for m, a, k in ((1, 1, 1), (2.0, .32, .55), (2.76, .22 * br, .36), (4.07, .10 * br, .22), (5.4, .06 * br, .14)): y = y + a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / (d * .24 * k))
    return g * y * (1 - np.exp(-t / .0015))
@snd('coin', level=-25)
def coin(r, i): return lp(put(put(bell(1174.7, .5, .7, 1.2), bell(1760, .7, .8, 1.), .075), .15 * bell(2637, .35, 1, .8), .078), 6000)
# ---- interface ----
@snd('ui_tap', level=-29)
def tap(r, i): return modal(r, [(620, .013, 1), (1240, .007, .4), (2050, .004, .15)], .1, 0) + .1 * lp(ns(r, .1), 2500) * ad(T(.1), .0005, .003)
def kal(m, d=.8, g=1.):
    f = float(mtof(m)); t = T(d); return g * (np.sin(2 * np.pi * f * t) * np.exp(-t / .22) + .18 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t / .12) + .12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / .02)) * (1 - np.exp(-t / .0015))
@snd('ui_open', level=-28)
def uopen(r, i): t = T(.2); y = .25 * bp(ns(r, .2), 600, 2600) * np.exp(-((t - .06) / .035) ** 2); y = put(y, kal(74, .5, .55), .03); return put(y, kal(81, .6, .5), .10)
@snd('page_turn', level=-29)
def page(r, i):
    d = .42; t = T(d); n = ns(r, d); a = np.exp(-((t - .12) / .06) ** 2); b = np.exp(-((t - .27) / .035) ** 2)
    y = bp(n, 700, 2200) * a + .8 * bp(n, 1600, 5000) * (a * .5 + b); y *= np.clip(1 + 4 * bp(ns(r, d), 40, 160), 0, 3); return put(y, .3 * grains(r, .14, 24, 1500, 4500, .001), .2)
@snd('build_hammer', level=-21)
def hammer(r, i):
    y = np.zeros(10)
    for k, a in enumerate((0, .29, .56)):
        f = 1 + .035 * k; h = modal(r, [(172 * f, .035, 1), (298 * f, .028, .9), (505 * f, .02, .7), (870 * f, .012, .45), (2350 * f, .016, .10), (3420 * f, .012, .05)], .4, .01) + .35 * lp(ns(r, .4), 2600) * ad(T(.4), .0005, .006)
        y = put(y, h * [.8, .9, 1][k], a)
    return y
# ---- others ----
@snd('bark_1', 'bark_2', level=-21)
def bark(r, i):
    def one(p, d, g):
        t = T(d); f0 = curve(t, [(0, 330 * p), (.035, 610 * p), (.08, 560 * p), (d, 260 * p)]); s, ph = voice(f0, 24, .8, r, .02); e = curve(t, [(0, 0), (.012, .8), (.05, 1), (.11, .5), (d, 0)])
        op = curve(t, [(0, .6), (.05, 1), (d, .55)]); x = s + .8 * ns(r, d) * (.4 + .6 * np.clip(np.sin(ph), 0, 1)) + .5 * np.sin(ph / 2)
        a = reson(x, [(720, 220, 1.2), (1250, 260, 1.), (2500, 500, .45), (3500, 700, .2)], 1); b = reson(x, [(430, 160, 1.2), (900, 220, .7), (2300, 500, .2)], 1)
        return g * (a * op + b * (1 - op)) * e
    y = one(1., .19, 1) if i == 0 else put(one(.95, .17, .8), one(1.08, .19, 1), .24)
    y = lp(y, 4200); rv = room_ir(.35, 9)[0][:int(.4 * SR)]; return np.r_[y, np.zeros(int(.25 * SR))] + .10 * fftconvolve(y, rv)[:y.size + int(.25 * SR)] / 5
@snd('splash', level=-23)
def splash(r, i):
    d = .95; t = T(d); y = bp(ns(r, d), 350, 2800) * ad(t, .012, .13) + .4 * bp(ns(r, d), 1500, 5500) * ad(t, .03, .10); y += .5 * thud(180, 80, .05, d)
    return put(y, .5 * bubbles(r, .7, 85, 380, 2000, lambda u: (1 - u) ** 1.2 + .05), .06)
@snd('jump_whoosh', level=-27)
def whoosh(r, i):
    d = .55; t = T(d); n = ns(r, d); c = np.exp(-((t - .22) / .11) ** 2); return (lp(n, 500, 2) * 2. * (1 - .4 * c) + bp(n, 500, 1700, 2) * 1.2 * c + .3 * bp(n, 1500, 3800) * c ** 2) * np.sin(np.pi * np.clip(t / d, 0, 1) ** .8) ** 2
@snd('land_thump', level=-20)
def land(r, i):
    y = thud(150, 55, .07, .45) + .5 * lp(ns(r, .45), 600, 2) * ad(T(.45), .002, .03) * 2; y = put(y, .55 * thud(170, 70, .045, .3), .055); return put(y, .16 * grains(r, .2, 40, 600, 3000, .002, lambda u: 1 - u), .02)
def wet(y, rt=1.2, g=.25, tail=.9, seed=5):
    ir = room_ir(rt, seed).mean(0) * 1.4; z = np.r_[y, np.zeros(int(tail * SR))]; w = fftconvolve(y, ir)[:z.size]; w = np.r_[w, np.zeros(z.size - w.size)]; return z + g * filt(w, 'high', 250) 
@snd('heart', level=-24)
def heart(r, i):
    y = np.zeros(10)
    for k, (m, a, g) in enumerate([(66, 0, .8), (69, .09, .8), (74, .18, .95), (78, .30, .75), (81, .44, .5)]): y = put(y, kal(m, 1.1, g) + .2 * g * bell(float(mtof(m + 12)), 1.1, 1, .3), a)
    pd = bowed(62, .7, .5, r, .25, .8, 700)[0] + bowed(69, .7, .4, r, .25, .8, 700)[0]; y = put(y, .5 * pd, 0); return wet(lp(y, 5200), 1.4, .22)
@snd('quest_done', level=-20)
def quest(r, i):
    y = np.zeros(10)
    for k, m in enumerate([50, 57, 62, 66]): y = put(y, pluck(m, 1.8, .55, r, release=.3), .014 * k)
    for m, a, v in [(74, .16, .55), (76, .36, .5), (78, .48, .6), (81, .72, .68)]: y = put(y, pluck(m, 1.35, v, r, release=.3), a, 1.1)
    for k, m in enumerate([50, 57, 62, 66, 69, 74]): y = put(y, pluck(m, 1.5, .5, r, release=.5), .74 + .018 * k, .8)
    return wet(fftconvolve(y, body_ir())[:y.size], 1.1, .16, .7)
@snd('race_bell', level=-23)
def rbell(r, i):
    y = np.zeros(10)
    for k, a in enumerate((0, .19, .38, .57)):
        t = T(1.5); f = 830 * (1 + .001 * k); h = sum(g * np.sin(2 * np.pi * f * m * t + r.uniform(0, 6)) * np.exp(-t / tau) for m, g, tau in ((.5, .25, .5), (1, 1, .38), (1.003, .5, .3), (2.0, .45, .24), (2.98, .22, .15), (4.2, .10, .08)))
        y = put(y, h * (1 - np.exp(-t / .0012)) * [.8, .85, .9, 1][k], a)
    return wet(lp(y, 4500), 1., .12, .5)
@snd('crowd_cheer_soft', level=-24)
def crowd(r, i):
    d = 3.; y = np.zeros(int(d * SR)); V = {'e': [(560, 120, 1), (1750, 200, .5), (2500, 300, .3)], 'a': [(780, 140, 1), (1250, 180, .7), (2600, 300, .25)], 'o': [(460, 110, 1), (860, 150, .6), (2400, 300, .12)]}
    for k in range(46):
        L = r.uniform(.7, 1.9); a = abs(r.normal(.12, .28)); a = min(a, d - L - .05); t = T(L); m = r.random() < .5; f = r.uniform(125, 210) if m else r.uniform(230, 370)
        f0 = f * curve(t, [(0, .85), (L * .22, 1.18 + .1 * r.random()), (L * .6, 1.08), (L, .8)]) * (1 + .012 * np.sin(2 * np.pi * r.uniform(4.5, 6) * t)); s, _ = voice(f0, 28, 1.1, r, .008); s += .25 * ns(r, L)
        w1, w2 = ('e', 'a') if r.random() < .6 else ('a', 'o'); sc = 1 if m else 1.15; mx = np.clip(t / (L * .35), 0, 1)
        g = reson(s, [(q * sc, b, c) for q, b, c in V[w1]], 1) * (1 - mx) + reson(s, [(q * sc, b, c) for q, b, c in V[w2]], 1) * mx
        y = put(y, r.uniform(.4, 1) * g * curve(t, [(0, 0), (.07, .8), (L * .3, 1), (L * .65, .6), (L, 0)]), a)[:int(d * SR)]
    y /= np.abs(y).max(); c = np.zeros(int(d * SR))
    for k in range(20):
        p = r.uniform(.17, .26); a = r.uniform(.1, .5); q = r.uniform(900, 1700)
        while a < d - .5: tt = T(.05); c = put(c, r.uniform(.4, 1) * bp(ns(r, .05), q * .7, q * 1.5) * ad(tt, .0006, .007), a)[:c.size]; a += p * (1 + .07 * r.standard_normal())
    t = T(d); y = y + .35 * c / np.abs(c).max() * curve(t, [(0, 0), (.4, .8), (1.6, 1), (d - .5, .5), (d, 0)]); z = wet(lp(y, 3400), .9, .22, .3); m = int(.8 * SR); z[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2; return z
# ---------------- ambient loops (all processing circular => seamless) ----------------
def pnoise(n, shape, r):                                    # periodic noise with a given spectrum
    f = np.fft.rfftfreq(n, 1 / SR); A = shape(np.maximum(f, 1)); x = np.fft.irfft(A * np.exp(1j * r.uniform(0, 2 * np.pi, f.size)), n); return x / x.std()
def pslow(n, k, r): f = np.fft.rfftfreq(n) * n; return (lambda x: x / x.std())(np.fft.irfft(np.exp(-(f / k) ** 2) * (f > 0) * np.exp(1j * r.uniform(0, 6.28, f.size)), n))
def wind(n, r, c=420):
    a = pnoise(n, lambda f: 1 / (1 + (f / c) ** 2) * (f / 90) / (1 + f / 90), r); b = pnoise(n, lambda f: (f / 900) / (1 + (f / 1500) ** 2.4), r); m = np.exp(.38 * pslow(n, 5, r)); return a * m + .16 * b * m ** 1.8
def chirp(r, f0, f1, d, bow=0., am=0., h=.06):
    t = T(d); u = t / d; f = f0 + (f1 - f0) * u + bow * np.sin(np.pi * u); p = 2 * np.pi * np.cumsum(f) / SR; e = np.sin(np.pi * u) ** .8
    return (np.sin(p) + h * np.sin(2 * p)) * e * (1 + am * np.sin(2 * np.pi * 38 * t))
def song(r, kind):
    y = np.zeros(10); a = 0
    if kind == 'finch':
        n = r.integers(7, 10); f = r.uniform(3900, 4300)
        for k in range(n): y = put(y, chirp(r, f * 1.12, f * .9, .055, 0, 0), a, .5 + .5 * k / n); a += .098 - .002 * k; f *= .972
        y = put(y, chirp(r, 2700, 3700, .10), a + .02); y = put(y, chirp(r, 3600, 2500, .13), a + .14)
    elif kind == 'tit':
        f = r.uniform(3300, 3700)
        for k in range(r.integers(3, 5)): y = put(y, chirp(r, f * 1.24, f * 1.2, .09), a); y = put(y, chirp(r, f, f * .97, .12), a + .13, .9); a += .34
    elif kind == 'black':
        f = r.uniform(1700, 2100)
        for k in range(r.integers(4, 7)): g = f * r.choice([1, 1.125, 1.25, 1.33, 1.5, .89]); d = r.uniform(.10, .26); y = put(y, chirp(r, g, g * r.uniform(.92, 1.12), d, r.uniform(-120, 160), 0, .04), a, r.uniform(.6, 1)); a += d + r.uniform(.02, .09)
        for k in range(4): y = put(y, chirp(r, r.uniform(3800, 5200), r.uniform(3300, 4600), .04), a + .05 + k * .055, .16)
    elif kind == 'dove':
        for a, d, f, g in ((0, .28, 470, .6), (.36, .62, 520, 1), (1.12, .36, 465, .7)): y = put(y, chirp(r, f * .96, f * .95, d, 22, .12, .10), a, g)
    elif kind == 'chip':
        for k in range(r.integers(2, 5)): y = put(y, chirp(r, r.uniform(3500, 4100), r.uniform(2800, 3300), .045, 500), a, r.uniform(.5, 1)); a += r.uniform(.16, .34)
    return y
def amb_day():
    n = 28 * SR * 1; r = np.random.default_rng(101); L = Loop(28.); L.n = n
    for ch in range(2): L.bus.setdefault('wind', np.zeros((2, n)))[ch] = wind(n, r, 520) * .0036
    ev = [(.8, 'black', .030, -.5), (3.6, 'chip', .010, .6), (5.2, 'tit', .013, .75), (7.6, 'black', .026, -.5), (9.9, 'finch', .010, .2), (12.3, 'dove', .013, -.8), (13.6, 'chip', .008, .1), (15.5, 'black', .030, -.45),
          (17.8, 'tit', .010, .8), (19.4, 'finch', .012, .25), (21.8, 'chip', .010, -.2), (23.3, 'black', .020, -.55), (25.4, 'dove', .010, -.8), (26.6, 'chip', .006, .7)]
    for a, k, g, p in ev: L.add('birds', song(r, k), a, g, p)
    b = L.bus['birds']; y = L.bus['wind'] + .75 * b + cconv(b, room_ir(1.8, 7, .03)) * .30 / 1.2; return cfilt(y, 'low', 7000)
def amb_evening():
    n = 30 * SR; r = np.random.default_rng(202); L = Loop(30.); L.n = n; L.bus['wind'] = np.stack([wind(n, r, 330) for _ in range(2)]) * .0040
    for f, nch, np_, g, p, gap in ((4150, 46, 3, .0085, -.6, 0), (4480, 57, 2, .0055, .55, 1), (3890, 38, 4, .0042, .1, 1), (4700, 63, 3, .0022, -.2, 0)):
        for k in range(nch):
            if gap and (k * 7) % 19 < 4: continue
            a = (k + .06 * r.standard_normal()) * 30 / nch; y = np.zeros(10); v = r.uniform(.75, 1)
            for j in range(np_): y = put(y, chirp(r, f * 1.012, f * .985, .019, 0, 0, .02), j * .034, .7 + .1 * j)
            L.add('cr', y, a, g * v, p)
    t = np.arange(n) / SR; tr = np.sin(2 * np.pi * 2610 * t) * (.5 + .5 * np.sin(2 * np.pi * 44 * t)) ** 1.5 * np.clip(.55 + .4 * pslow(n, 6, r), 0, 1.3)   # integer cycles in 30 s
    L.add('cr', tr, 0, .0016, .3); o = np.zeros(10)
    for a, d, f, g in ((0, .22, 392, .5), (.42, .75, 400, 1)): o = put(o, chirp(r, f, f * .95, d, 10, 0, .05), a, g)
    L.add('owl', o, 11.4, .006, -.7); L.add('owl', o, 24.9, .0035, -.75)
    b = L.bus['cr']; w = L.bus['owl']; return cfilt(L.bus['wind'] + b + cconv(b, room_ir(1.2, 7, .02)) * .22 + .5 * w + cconv(w, room_ir(2.4, 8, .04)) * .5, 'low', 6500)
def amb_river():
    n = 26 * SR; r = np.random.default_rng(303); L = Loop(26.); L.n = n
    a = pnoise(n, lambda f: (f / 250) / (1 + (f / 420) ** 2), r) * (1 + .16 * pslow(n, 40, r)); b = pnoise(n, lambda f: (f / 1200) ** 1.5 / (1 + (f / 1300) ** 3.4), r) * (1 + .22 * pslow(n, 90, r))
    y = a * .026 + b * .0055
    for lo, hi, m, g in ((330, 900, 620, .034), (700, 1900, 1100, .026)):
        s = bubbles(r, 26, m, lo, hi); L.add('b', s, 0, g)
    return cfilt(cfilt(y + L.bus['b'].sum(0) / np.sqrt(2) * 1.0, 'low', 3600), 'high', 150)[None]
def finish(y, level):
    y = filt(y, 'high', 45, 1); k = np.abs(y) > np.abs(y).max() * 10 ** (-52 / 20); a, b = k.argmax(), y.size - k[::-1].argmax(); y = y[max(0, a - int(.001 * SR)):min(y.size, b + int(.012 * SR))].copy()
    m = min(int(.03 * SR), y.size // 4); y[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2; j = int(.0008 * SR); y[:j] *= np.linspace(0, 1, j)
    w = int(.05 * SR); K = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], y); e = np.sqrt(np.convolve(K ** 2, np.ones(w) / w)).max()      # loudest 50 ms, K-shelf
    y *= db(level + 5) / e; pk = np.abs(y).max(); lim = db(-3)
    if pk > lim: y = np.where(np.abs(y) > lim * .7, np.sign(y) * (lim * .7 + lim * .3 * np.tanh((np.abs(y) - lim * .7) / (lim * .3))), y)
    return y
if __name__ == '__main__':
    want = sys.argv[1:]
    for n, (fn, i, lev, q) in S.items():
        if want and not any(n.startswith(w) for w in want): continue
        y = finish(fn(np.random.default_rng(zlib.crc32(n.encode())), i), lev); save(n, y, q); np.save(f'{WAV}/{n}.npy', y.astype('f4'))
    for n, fn, lev in (('amb_day', amb_day, -30), ('amb_evening', amb_evening, -31), ('amb_river', amb_river, -28)):
        if want and n not in want: continue
        y = fn(); y = y * db(lev - lufs(y)); save(n, y, 4); np.save(f'{WAV}/{n}.npy', y.astype('f4'))
