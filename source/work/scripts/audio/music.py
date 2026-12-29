"""Wild-ranch soundtrack: composition + rendering. usage: music.py title|morning|day|evening|race"""
import sys; sys.path.insert(0, '/root/work/scripts/audio')
from synth import *
MAJ = [0, 2, 4, 5, 7, 9, 11]
CH = {'I': (0, [0, 4, 7]), 'I9': (0, [0, 4, 7, 2]), 'I/3': (4, [0, 4, 7]), 'ii7': (2, [2, 5, 9, 0]), 'IV': (5, [5, 9, 0]), 'IVmaj7': (5, [5, 9, 0, 4]),
      'IV9': (5, [5, 9, 0, 7]), 'iv': (5, [5, 8, 0]), 'V': (7, [7, 11, 2]), 'V7': (7, [7, 11, 2, 5]), 'Vsus': (7, [7, 0, 2]), 'vi': (9, [9, 0, 4]), 'vi7': (9, [9, 0, 4, 7]),
      'iii7': (4, [4, 7, 11, 2])}
OPEN = [40, 45, 50, 55, 59, 64]
SH = {'D': {'I': 'xx0232', 'I9': 'xx0230', 'I/3': '2x0232', 'ii7': '022030', 'IV': '320033', 'IV9': '3x0203', 'IVmaj7': '3x0002', 'V': 'x02220', 'V7': 'x02020', 'Vsus': 'x02230', 'vi': 'x24432', 'vi7': 'x20202'},
      'G': {'I': '320033', 'I9': '3x0203', 'I/3': 'x20033', 'ii7': 'x02010', 'IV': 'x32010', 'IV9': 'x32030', 'IVmaj7': 'x32000', 'V': 'xx0232', 'V7': 'xx0212', 'Vsus': 'xx0233', 'vi': '022000', 'vi7': '022030', 'iii7': 'x20202'},
      'C': {'I': 'x32010', 'I9': 'x32030', 'I/3': '032010', 'ii7': 'xx0211', 'IV': 'xx3211', 'IV9': 'xx3213', 'IVmaj7': 'xx3210', 'V': '320003', 'V7': '320001', 'Vsus': '3x0013', 'vi': 'x02210', 'vi7': 'x02010', 'iii7': '022030'}}
# ---- the shared main theme, in scale degrees ( , = octave down  ' = octave up ) ----
A1 = "1:1.5 2:.5 3:1.5 5:.5 | 6:2 5:2 | 3:1.5 2:.5 1:1.5 6,:.5 | 2:3 r:1"
A2 = "1:1.5 2:.5 3:1.5 5:.5 | 6:1.5 1':.5 5:2 | 4:1.5 3:.5 2:1.5 7,:.5 | 1:3 r:1"
B1 = "6:1.5 7:.5 1':2 | 5:2 3:2 | 4:1.5 5:.5 6:1.5 4:.5 | 5:3 r:1"
B2 = "6:1.5 7:.5 1':1.5 6:.5 | 5:1.5 3:.5 1:2 | 2:1.5 3:.5 4:1.5 7,:.5 | 1:3 r:1"
cA1 = "I | IV I/3 | vi7 | Vsus V"; cA2 = "I | IV I/3 | ii7 V7 | I"
cB1 = "IV | I/3 | ii7 | Vsus V"; cB2 = "IV | vi7 | ii7 V7 | I"

class Song:
    def __init__(s, name, bpm, key, fam, capo, chords, beats=4, swing=.5, seed=1, rit=()):
        s.name, s.key, s.fam, s.capo, s.bpb, s.swing = name, key, fam, capo, beats, swing
        s.rng = np.random.default_rng(seed)
        bars = [b.split() for b in ' | '.join(chords).split('|')]; s.nb = len(bars)
        s.ch = []                                            # (beat, len, name)
        for i, b in enumerate(bars):
            for j, c in enumerate(b): s.ch.append((i * beats + j * beats / len(b), beats / len(b), c))
        N = s.nb * beats; q = np.ones(N * 4 + 1)             # quarter-beat grid for tempo
        x = np.arange(q.size) / 4
        for b, amt in rit:                                    # gentle relaxation into bar line b
            q *= 1 + amt * np.exp(-((x - b * beats + 1.2) / 1.1) ** 2)
        q *= 1 + .006 * np.interp(x, np.arange(0, N + 8, 4), s.rng.standard_normal(len(np.arange(0, N + 8, 4))))
        s.T = np.r_[0, np.cumsum(q[:-1])] * 60 / bpm / 4; s.gx = np.arange(s.T.size) / 4
        from scipy.fft import next_fast_len; s.T *= next_fast_len(int(s.T[-1] * SR), True) / SR / s.T[-1]   # FFT-friendly loop length
        s.N = N; s.L = Loop(s.T[-1]); s.dur = s.T[-1]; s.log = []; s.gain = {}
    def t(s, b):
        f = b % 1.
        if s.swing != .5 and b > 0:                           # swing eighths
            f = f / .5 * s.swing if f <= .5 else s.swing + (f - .5) / .5 * (1 - s.swing); b = np.floor(b) + f
        w, r = divmod(b, s.N); return w * s.dur + np.interp(r, s.gx, s.T)
    def chord_at(s, b): return next(c for c in s.ch if c[0] <= b + 1e-6 < c[0] + c[1])
    def melody(s, bar, txt, octv=0):
        out = []; b = bar * s.bpb
        for k, m in enumerate(txt.split('|')):
            tot = 0
            for tok in m.split():
                p, d = tok.split(':'); d = float(d); tot += d
                if p != 'r':
                    o = octv + p.count("'") - p.count(','); p = p.strip("',"); fl = p.count('b'); deg = int(p.strip('b')) - 1
                    out.append((b, d, s.key + 12 * o + MAJ[deg] - fl))
                b += d
            assert abs(tot - s.bpb) < 1e-6, (s.name, txt, k, tot)
        return out
    def vel(s, b, i, n, base):                                # phrase arc + metric accent + human variation
        arc = np.sin(np.pi * (i + .7) / (n + .4)); acc = .06 if b % s.bpb < .01 else (.0 if b % 1 < .01 else -.05)
        return float(np.clip(base * (.84 + .24 * arc) + acc * base * 1.2 + .035 * s.rng.standard_normal(), .08, 1))
    def play_keys(s, notes, base=.5, name='piano', harm=None, pan=0, jit=.009, legato=1.04):
        for i, (b, d, p) in enumerate(notes):
            v = s.vel(b, i, len(notes), base); t = s.t(b) + jit * s.rng.standard_normal() + .006
            s.L.add(name, piano(p, max(.25, (s.t(b + d) - s.t(b)) * legato), v, s.rng), t); s.log.append((b, d, p, 'mel'))
            if harm and d >= harm:                            # diatonic colour below on long notes
                pcs = [(s.key + c) % 12 for c in CH[s.chord_at(b)[2]][1]]
                h = next(x for x in range(p - 3, p - 10, -1) if x % 12 in pcs)
                s.L.add(name, piano(h, (s.t(b + d) - s.t(b)), v * .6, s.rng), t + .012); s.log.append((b, d, h, 'harm'))
    def play_gtr(s, notes, base=.6, name='gmel', ring=1.12, bright=1.0):
        for i, (b, d, p) in enumerate(notes):
            v = s.vel(b, i, len(notes), base); t = s.t(b) + .007 * s.rng.standard_normal()
            D = (s.t(b + d) - s.t(b)) * ring
            s.L.add(name, pluck(p, D, v, s.rng, bright=bright, pos=.2, cents=s.rng.normal(0, 1.2), release=.12), t); s.log.append((b, d, p, 'mel'))
            if d >= 1.5 and s.rng.random() < .5 and s.chord_at(b)[1] >= 1:      # soft double-stop
                pcs = [(s.key + c) % 12 for c in CH[s.chord_at(b)[2]][1]]; h = next(x for x in range(p - 3, p - 10, -1) if x % 12 in pcs)
                s.L.add(name, pluck(h, D, v * .5, s.rng, pos=.2, release=.12), t - .018); s.log.append((b, d, h, 'harm'))
    def play_lead(s, notes, base=.6, kind='flute', name=None, pan=.15, art=.94):
        name = name or kind; ev = []
        for i, (b, d, p) in enumerate(notes):
            nx = notes[i + 1][0] if i + 1 < len(notes) else 1e9; t0 = s.t(b) + .012 * s.rng.standard_normal() - .015
            gap = nx - (b + d) > .05; t1 = s.t(b + d * (art if gap else 1))
            ev.append([t0, t1 - t0, p, s.vel(b, i, len(notes), base)]); s.log.append((b, d, p, 'mel'))
        for a, c in zip(ev, ev[1:]):
            if c[0] - a[0] - a[1] < .12: a[1] = c[0] - a[0]
        t0 = ev[0][0] - .2; y = lead([(a - t0, d, p, v) for a, d, p, v in ev], ev[-1][0] + ev[-1][1] - t0 + .6, kind, s.rng)
        s.L.add(name, y, t0 % s.dur, pan=pan)
    # ---- fingerpicked / strummed accompaniment on six real strings ----
    def shape(s, c): return [(j, OPEN[j] + s.capo + int(f)) for j, f in enumerate(SH[s.fam][c]) if f != 'x']
    PAT = [[(0, 'b'), (.5, 't3'), (1, 't2'), (1.5, 't1')], [(0, 'b'), (1, 't2'), (1.5, 't3')], [(0, 'b1'), (.5, 't3'), (1, 'a'), (1.5, 't2')],
           [(0, 'b'), (.5, 't2'), (1, 't1'), (1.5, 't2')], [(0, 'b'), (.5, 'a'), (1, 't3'), (1.5, 't2')], [(0, 'b'), (.5, 't3'), (1, 't2')], [(0, 'b'), (1, 't12')]]
    P3 = [[(0, 'b'), (1, 't3'), (1.5, 't2'), (2, 't1')], [(0, 'b'), (1, 't23'), (2, 't1')], [(0, 'b'), (.5, 'a'), (1, 't3'), (2, 't2')]]
    def pick(s, bars, base=.45, dens=1., name='gtr', travis=False, weights=None):
        ev = []; last = None
        for bar in bars:
            hs = [(0, 3)] if s.bpb == 3 else [(0, 2), (2, 2)]
            for h, hl in hs:
                b0 = bar * s.bpb + h; c = s.chord_at(b0); st = s.shape(c[2]); same = h > 0 and c[0] < b0
                P = s.P3 if s.bpb == 3 else s.PAT; w = np.array(weights or [1] * len(P), float)
                if last is not None: w[last] *= .35
                k = s.rng.choice(len(P), p=w / w.sum()); last = k; tr = st[-3:]; alt = st[1] if len(st) > 4 else st[1]
                for (o, r) in P[k]:
                    if o not in (0, 1) and s.rng.random() > dens: continue
                    dic = {'b': [alt if same else st[0]], 'b1': [alt if same else st[0], tr[2]], 'a': [st[2] if same else alt], 't3': [tr[0]], 't2': [tr[1]], 't1': [tr[2]], 't12': [tr[1], tr[2]], 't23': [tr[0], tr[1]]}
                    for j, (sn, p) in enumerate(dic[r]):
                        v = base * ({'b': 1.05, 'a': .85}.get(r[0], .78)) * (1.06 if o == 0 and h == 0 else 1) * (1 + .09 * s.rng.standard_normal()) * (1 + .08 * np.sin(2 * np.pi * b0 / (8 * s.bpb)))
                        ev.append((b0 + o, sn, p, v, .012 * j))
        s._strings(ev, name)
    def strum(s, bars, pat, base=.4, name='gtr', spread=.011):
        ev = []
        for bar in bars:
            for o, dr, v0 in pat:
                b = bar * s.bpb + o; st = s.shape(s.chord_at(b)[2]); L = st if dr == 'D' else st[-4:][::-1]
                if dr == 'b': L = [st[0]]
                if dr == 'a': L = [st[1]]
                if dr == 'd': L = st[-4:]
                v = base * v0 * (1 + .1 * s.rng.standard_normal()); sp = spread * s.rng.uniform(.8, 1.4)
                for j, (sn, p) in enumerate(L): ev.append((b, sn, p, v * (.92 if j else 1) * s.rng.uniform(.88, 1.08), j * sp))
        s._strings(ev, name)
    def _strings(s, ev, name):
        ev.sort(); d0 = .0
        for i, (b, sn, p, v, off) in enumerate(ev):
            nxt = next((e[0] for e in ev[i + 1:] if e[1] == sn and e[0] > b + .01), None)
            c = s.chord_at(b); end = c[0] + c[1]              # open strings may ring, but die at the chord change
            nx = min(nxt if nxt else 1e9, end + (.25 if any(p == q for _, q in s.shape(s.chord_at((end) % s.N)[2])) else .02))
            if any(p == q for _, q in s.shape(s.chord_at(end % s.N)[2])) and nxt: nx = min(nxt, end + 2)
            D = min(3.6, max(.12, s.t(nx) - s.t(b))); d0 = .93 * d0 + .0035 * s.rng.standard_normal()
            s.L.add(name, pluck(p, D, v, s.rng, cents=s.rng.normal(0, 1.5), pos=.16, release=.07), s.t(b) + off + d0 + .005 * s.rng.standard_normal(), pan=(sn - 2.5) * .05)
            s.log.append((b, nx - b, p, name))
    def pads(s, bars, base=.4, lo=52, hi=71, name='pad', cut=1000, sub=False):
        cs = [c for c in s.ch if bars[0] * s.bpb <= c[0] < (bars[-1] + 1) * s.bpb]; m = []; prev = None
        for b, d, c in cs:                                    # merge equal chords, voice-lead smoothly
            if m and m[-1][2] == c: m[-1][1] += d
            else: m.append([b, d, c])
        held = {}
        for b, d, c in m:
            pcs = [(s.key + x) % 12 for x in (CH[c][1] if c != 'IVmaj7' else [9, 0, 4])]; pcs = [x for x in pcs if not (c == 'IVmaj7' and x == s.key % 12)] if c == 'IVmaj7' else pcs; cand = []
            import itertools
            opts = [[p for p in range(lo, hi + 1) if p % 12 == pc] for pc in pcs]
            for v in itertools.product(*opts):
                v = sorted(v)
                if len(v) > 1 and min(np.diff(v)) < 3 and not (min(np.diff(v)) == 2 and v[0] > 54): continue
                cost = sum(abs(x - y) for x, y in zip(v, prev)) if prev else abs(np.mean(v) - (lo + hi) / 2) * 3
                cand.append((cost + .4 * abs(np.mean(v) - (lo + hi) / 2) + .15 * (v[-1] - v[0]), v))
            v = min(cand)[1] if cand else sorted(o[0] for o in opts); prev = v
            for p in v:
                if p in held and abs(held[p][1] - b) < 1e-6: held[p][1] = b + d       # common tones are tied
                else:
                    if p in held: s._pad(p, held[p], base, name, cut)
                    held[p] = [b, b + d]
        for p, h in held.items(): s._pad(p, h, base, name, cut)
    def _pad(s, p, h, base, name, cut):
        s.L.add(name, bowed(p, max(.6, s.t(h[1]) - s.t(h[0]) + .1), base * (1.1 if p < 57 else .9), s.rng, att=.75, rel=1.0, cut=cut), s.t(h[0]) - .16); s.log.append((h[0], h[1] - h[0], p, 'pad'))
    def bass(s, bars, pat, base=.6, name='bass'):
        for bar in bars:
            for o, r, d in pat:
                b = bar * s.bpb + o; c = CH[s.chord_at(b)[2]]; p = s.key + c[0]
                while p > 45: p -= 12
                while p < 33: p += 12
                if r == '5':
                    f = (s.key + c[1][2 if c[0] == c[1][0] else 0]) % 12; q = [x for x in range(28, 48) if x % 12 == f]; p = min(q, key=lambda x: abs(x - p + 3))
                if r == 'w':                                  # walk to next root
                    n = CH[s.chord_at((b + d) % s.N)[2]][0] + s.key
                    while n > 45: n -= 12
                    while n < 33: n += 12
                    sc = [x for x in range(28, 50) if (x - s.key) % 12 in MAJ]; below = [x for x in sc if x < n]; above = [x for x in sc if x > n]
                    now = [(s.key + x) % 12 for x in c[1]]                      # approach by step, never a semitone off a sounding chord tone
                    ok = [q for q in (below[-1], above[0], below[-2], n - 5, n + 7, n) if 28 <= q <= 47 and all((q - x) % 12 not in (1, 11) for x in now)]
                    p = ok[0] if ok else p
                v = base * (1 + .08 * s.rng.standard_normal())
                y = pluck(p, max(.1, (s.t(b + d) - s.t(b)) * .93), v, s.rng, t60=2.6, hf=.16, bright=.42, pos=.28, release=.09)
                s.L.add(name, y, s.t(b) + .006 * s.rng.standard_normal()); s.log.append((b, d, p, 'bass'))
    def lh(s, bars, base=.32, style='roll', name='piano'):   # left hand / inner piano voices
        for bar in bars:
            cs = [c for c in s.ch if bar * s.bpb <= c[0] < (bar + 1) * s.bpb]
            for b, d, c in cs:
                r, pcs = CH[c]; root = s.key + r
                while root > 50: root -= 12
                while root < 38: root += 12
                up = sorted({x for x in range(root + 5, 66) if (x - s.key) % 12 in pcs}); fifth = [x for x in up if (x - root) >= 7][:1]; ten = [x for x in up if x - root > 11 and (x - root) % 12 not in (0,)][:2]
                if style == 'roll':
                    st = 1 if s.bpb == 3 else (.5 if d <= 2 else 1); seq = [root] + fifth + ten + ([fifth[0] + 12] if d > 2 and fifth and fifth[0] + 12 < 66 else [])
                    seq = seq[:int(d / st)] if s.bpb == 4 else seq[:3]
                elif style == 'low': st = 0; seq = [root] + fifth
                for i, p in enumerate(seq):
                    v = base * (1 if i == 0 else .72) * (1 + .1 * s.rng.standard_normal()); q = b + i * st
                    s.L.add(name, piano(p, s.t(b + d) - s.t(q) + .12, v, s.rng), s.t(q) + .010 * s.rng.standard_normal() + (.02 * i if not st else 0)); s.log.append((q, b + d - q, p, 'lh'))
    def comp(s, bars, pat, base=.3, name='piano'):
        for bar in bars:
            for o, d in pat:
                b = bar * s.bpb + o; c = s.chord_at(b)[2]; r, pcs = CH[c]; up = [x for x in range(56, 70) if (x - s.key) % 12 in pcs and (x - s.key) % 12 != r][:3]
                for p in up: s.L.add(name, piano(p, (s.t(b + d) - s.t(b)), base * (1 + .1 * s.rng.standard_normal()), s.rng), s.t(b) + .006 * s.rng.standard_normal()); s.log.append((b, d, p, 'comp'))
    def perc(s, kind, bars, pat, base=.5, pan=0.):
        r = s.rng
        for bar in bars:
            for o, v0 in pat:
                v = base * v0 * (1 + .14 * r.standard_normal()); b = bar * s.bpb + o
                if kind == 'shaker':
                    n = int(.11 * SR); x = np.arange(n) / SR; y = filt(r.standard_normal(n), 'band', [3200, 7200], 1) * np.sin(np.pi * np.minimum(1, x / .035) / 2) * np.exp(-np.maximum(0, x - .035) / .02) * .5
                elif kind == 'stomp':
                    n = int(.28 * SR); x = np.arange(n) / SR; y = np.sin(2 * np.pi * (58 * x + .9 * (1 - np.exp(-x / .02)))) * np.exp(-x / .07) + .12 * filt(r.standard_normal(n), 'low', 500, 1) * np.exp(-x / .02)
                elif kind == 'brush':
                    n = int(.2 * SR); x = np.arange(n) / SR; y = filt(r.standard_normal(n), 'band', [500, 4200], 1) * (1 - np.exp(-x / .004)) * np.exp(-x / .045) * .55
                elif kind in ('clip', 'clop'):
                    f = (740 if kind == 'clip' else 560) * (1 + .02 * r.standard_normal()); n = int(.12 * SR); x = np.arange(n) / SR
                    y = (np.sin(2 * np.pi * f * x) + .45 * np.sin(2 * np.pi * f * 1.83 * x)) * np.exp(-x / .016) * (1 - np.exp(-x / .0008)) + .2 * filt(r.standard_normal(n), 'band', [600, 2500], 1) * np.exp(-x / .006)
                elif kind == 'tamb':
                    n = int(.22 * SR); x = np.arange(n) / SR; y = sum(np.sin(2 * np.pi * f * x + r.uniform(0, 6)) for f in (4120, 5230, 6070, 6890, 7710)) * np.exp(-x / .05) * (1 - np.exp(-x / .003)) * .12
                s.L.add(kind, y * v, s.t(b) + .005 * r.standard_normal(), pan=pan)
    # ---- mix ----
    def mix(s, levels, rt=1.5, wet=None, target=-18., air=11000, tilt=5):
        wet = wet or {}; dry = np.zeros((2, s.L.n)); send = np.zeros((2, s.L.n)); b = body_ir()
        for k, x in s.L.bus.items():
            if k in ('gtr', 'gmel'): x = cconv(x, b); x = cfilt(x, 'high', 75 if k == 'gtr' else 120)
            if k == 'gtr' and 'bass' in s.L.bus: x = cfilt(x, 'high', 110)
            if k == 'pad': x = cfilt(x, 'high', 150)
            if k == 'piano': x = cfilt(x, 'high', 55)
            g = db(levels[k] - lufs(x)); s.gain[k] = g; x = x * g; dry += x; send += x * wet.get(k, .22)
        rev = cconv(send, room_ir(rt)); rev = cfilt(cfilt(rev, 'high', 180), 'low', 5200); y = shelf(shelf(dry + rev, 1800, tilt), 5000, tilt * .6)
        y = cfilt(cfilt(y, 'low', air), 'high', 32); y *= db(target - lufs(y)); s.y = y; pk = 20 * np.log10(abs(y).max()); y = limit(y); y *= db(min(0, target + .0 - lufs(y))); return y, pk
    def clashes(s):
        out = []; L = s.log
        for i in range(len(L)):
            for j in range(i + 1, len(L)):
                a, b = L[i], L[j]; ov = min(a[0] + a[1], b[0] + b[1]) - max(a[0], b[0]); iv = abs(a[2] - b[2])
                if ov >= .5 and (iv in (1, 13) or (iv == 25 and 'bass' in (a[3], b[3]))): out.append((round(max(a[0], b[0]) / s.bpb, 2), s.chord_at(max(a[0], b[0]) % s.N)[2], a[2], a[3], b[2], b[3], round(ov, 2)))
        return sorted(out)

R = lambda a, b: list(range(a, b))
def title():
    s = Song('mus_title', 72, 62, 'D', 0, ["I | IV9", cA1, cA2, cB1, cB2, "IV9 | I/3 Vsus"], seed=11, rit=[(10, .06), (18, .09), (20, .05)])
    s.pick(R(0, 20), .46, .9, weights=[2, 1, 1, 2, 1.5, 1.5, .5])
    s.play_gtr(s.melody(0, "r:2 5,:1 3:1 | 2:1.5 1:.5 5,:1 r:1"), .5)
    s.play_keys(s.melody(2, A1) + s.melody(6, A2), .56, harm=2)
    s.play_lead(s.melody(10, B1), .6); s.play_lead(s.melody(14, B2), .64)
    s.play_keys(s.melody(14, "r:4 | r:2 3:1 5:1 | r:4 | r:2 5:1 3:1"), .34)
    s.play_gtr(s.melody(18, "1:1.5 2:.5 3:1.5 5:.5 | 3:1.5 r:.5 2:1.5 r:.5"), .5)
    s.pads(R(8, 18), .4); s.lh(R(2, 18), .27, 'low'); s.bass(R(10, 18), [(0, 'r', 1.8), (2, 'r', 1.9)], .5)
    return s, dict(gtr=-21, gmel=-22, piano=-20, flute=-21, pad=-28.5, bass=-26), 1.7, dict(flute=.4, piano=.27, gmel=.28, pad=.3, bass=.04)
def morning():
    M1 = "r:2 5:1 6:1 | 1':3 r:1 | r:2 6:1 5:1 | 3:3 r:1 | r:1 2:1 3:1 5:1 | 6:2.5 5:.5 3:1 | 2:3.5 r:.5 | r:4"
    M2 = "r:2 5:1 6:1 | 1':2 2':1 3':1 | 2':1.5 1':.5 6:2 | 5:3 r:1 | r:1 6:1 5:1 3:1 | 2:2.5 1:.5 6,:1 | 1:3.5 r:.5 | r:4"
    s = Song('mus_morning', 76, 67, 'G', 0, ["I9 | IVmaj7 | I9 | IV9", "I | vi7 | IVmaj7 | I/3 | ii7 | IV9 | Vsus | V", "I | vi7 | IV9 | I/3 | IVmaj7 | ii7 | I9 | I", "IVmaj7 | I9", cA1, cA2, "IV9 | I/3 | IVmaj7 | Vsus"],
             seed=21, rit=[(12, .05), (20, .07), (30, .08), (34, .05)])
    s.pick(R(0, 34), .47, .92, weights=[2.5, 1, 1, 2.5, 2, 1, .3])
    s.play_lead(s.melody(4, M1), .52); s.play_lead(s.melody(12, M2), .56)
    s.play_gtr(s.melody(22, A1) + s.melody(26, A2), .56)
    s.play_keys(s.melody(22, "r:4 | r:3 1':1 | r:4 | r:1 5:1 2':1 5':1") + s.melody(26, "r:4 | r:3 5':1 | r:4 | r:1 3:1 5:1 1':1"), .3)
    s.play_lead(s.melody(30, "1:1.5 2:.5 3:1.5 5:.5 | 3:3 r:1 | r:4 | r:4"), .42)
    s.play_keys(s.melody(8, "r:4 | r:4 | r:2 5:1 2':1 | 5':2 r:2") + s.melody(18, "r:4 | r:2 5:1 3':1") , .28)
    s.pads(R(12, 20), .34); s.pads(R(24, 32), .34)
    return s, dict(gtr=-19.5, gmel=-20, piano=-27, flute=-21.5, pad=-31), 1.9, dict(flute=.45, piano=.45, gmel=.26, gtr=.2, pad=.35)
def day():
    D1 = "3:1 5:.5 6:1 5:.5 3:1 | 2:.5 3:.5 2:.5 1:1.5 r:1 | 6,:1 1:.5 2:1 1:.5 3:1 | 2:3 r:1"
    D2 = "3:1 5:.5 6:1 5:.5 1':1 | 6:.5 5:.5 3:.5 5:1.5 r:1 | 4:1 3:.5 2:1 1:.5 2:1 | 1:3 r:1"
    D2b = "3:1 5:.5 6:1 5:.5 1':1 | 6:.5 5:.5 3:.5 5:1.5 r:1 | 4:1 3:.5 2:1 3:.5 7,:1 | 1:3 r:1"
    E1 = "1':2 7:1 6:1 | 6:1.5 5:.5 4:2 | 3:1.5 4:.5 5:2 | 5:1 2:2 r:1"; E2 = "1':2 2':1 1':1 | 6:1.5 5:.5 4:1 6:1 | 5:1.5 4:.5 3:1 1:1 | 2:3 r:1"
    c1 = "I | IV | vi7 | V"; c2 = "I | vi7 | ii7 V7 | I"; e1 = "vi | IV | I | V"; e2 = "vi | IV | I/3 | Vsus V"
    s = Song('mus_day', 88, 57, 'G', 2, ["I | IV9 | I | Vsus", c1, c2, c1, c2, e1, e2, cA1, cA2, "IV9 | I/3 | ii7 | Vsus", "I | IV9 | ii7 | Vsus V"], swing=.54, seed=31, rit=[(12, .03), (28, .05), (36, .05), (44, .04)])
    s.pick(R(0, 44), .5, 1., weights=[2, .5, 2.5, 2, 2, .8, .4])
    s.play_keys(s.melody(4, D1, 1) + s.melody(8, D2, 1), .55, harm=3)
    s.play_lead(s.melody(12, D1, 1), .5, 'harmonica'); s.play_lead(s.melody(16, D2b, 1), .54, 'harmonica')
    s.comp(R(12, 20), [(1, .8), (2.5, .5)], .27)
    s.play_lead(s.melody(20, E1, 1), .56, 'flute'); s.play_lead(s.melody(24, E2, 1), .6, 'flute'); s.lh(R(20, 28), .32)
    s.play_keys(s.melody(28, A1, 1) + s.melody(32, A2, 1), .6, harm=1.5); s.play_lead(s.melody(32, "r:4 | r:2 3:1 1:1 | r:2 4:1.5 2:.5 | 3:3 r:1", 1), .4, 'harmonica')
    s.play_gtr(s.melody(36, "r:1 6:.5 5:.5 3:.5 5:1 r:.5 | r:1 5:.5 3:.5 2:.5 3:1 r:.5 | r:1 4:.5 3:.5 2:.5 1:.5 6,:1 | 2:2 r:2", 1), .58)
    s.play_keys(s.melody(40, "1:1.5 2:.5 3:1.5 5:.5 | 6:1 5:2 r:1 | r:4 | r:4", 1), .42)
    s.bass(R(4, 40), [(0, 'r', 1.7), (2, '5', 1.4), (3.5, 'w', .5)], .55); s.bass(R(40, 44), [(0, 'r', 3)], .5)
    s.pads(R(20, 36), .34)
    s.perc('shaker', R(12, 40), [(0, .5), (.5, .32), (1, .8), (1.5, .35), (2, .5), (2.5, .32), (3, .8), (3.5, .4)], .3, .25); s.perc('stomp', R(20, 36), [(0, 1), (2, .8)], .4)
    return s, dict(gtr=-20.5, gmel=-22.5, piano=-20.5, flute=-23, harmonica=-23.5, pad=-31, bass=-24, shaker=-41, stomp=-33), 1.3, dict(flute=.36, harmonica=.32, piano=.2, gmel=.22, gtr=.15, pad=.3, bass=.03, stomp=.05, shaker=.2)
def evening():
    W1 = "1:2 2:1 | 3:2 5:1 | 6:3 | 5:3 | 3:2 2:1 | 1:2 6,:1 | 2:3 | r:3"; W2 = "1:2 2:1 | 3:2 5:1 | 6:2 1':1 | 5:3 | 4:2 3:1 | 2:2 7,:1 | 1:3 | r:3"
    BB = "6:2 5:1 | 4:3 | 5:2 1:1 | 3:3 | 4:2 3:1 | 2:2 1:1 | 2:3 | r:3"
    w1 = "I | I/3 | IV | I/3 | vi7 | IVmaj7 | ii7 | V"; w2 = "I | I/3 | IV | vi7 | ii7 | V7 | I | I9"; b = "IVmaj7 | iv | I/3 | vi7 | ii7 | ii7 | Vsus | V"
    s = Song('mus_evening', 62, 65, 'C', 5, ["I9 | IVmaj7 | I9 | Vsus", w1, w2, b, w2], beats=3, seed=41, rit=[(4, .06), (12, .08), (20, .1), (28, .12), (36, .1)])
    s.lh(R(0, 36), .3); s.play_keys(s.melody(0, "r:2 3:1 | 5:2 r:1 | r:1 2:1 3:1 | 2:2 r:1"), .4)
    s.play_keys(s.melody(4, W1), .5, harm=3); s.play_keys(s.melody(12, W2), .54, harm=2)
    s.play_lead(s.melody(20, BB), .5, 'flute'); s.play_keys(s.melody(20, "r:3 | r:1 1:1 4:1 | r:3 | r:1 5:1 3':1 | r:3 | r:1 4:1 6:1 | r:1 5:1 1':1 | 7:2 r:1"), .32)
    s.play_keys(s.melody(28, W2), .5, harm=2); s.play_lead(s.melody(28, "r:3 | r:3 | 4:3 | 3:3 | r:3 | 4:3 | 3:3 | r:3"), .34, 'flute')
    s.pads(R(0, 36), .42, 50, 69, cut=850); s.bass(R(12, 36), [(0, 'r', 2.8)], .42)
    return s, dict(piano=-19, flute=-23.5, pad=-26, bass=-28), 2.3, dict(piano=.3, flute=.5, pad=.35, bass=.05)
def race():
    R1 = "1:.5 2:.25 2:.25 3:.5 5:.5 6:.5 5:.5 3:1 | 6:.5 6:.25 5:.25 6:.5 1':.5 5:1.5 r:.5 | 3:.5 5:.5 3:.5 2:.5 1:.5 2:.5 3:1 | 2:.5 3:.25 2:.25 1:.5 6,:.5 2:1.5 r:.5"
    R2 = "1:.5 2:.25 2:.25 3:.5 5:.5 6:.5 5:.5 3:1 | 6:.5 6:.25 5:.25 6:.5 1':.5 5:1.5 r:.5 | 4:.5 4:.25 3:.25 4:.5 6:.5 5:.5 4:.5 2:1 | 3:.5 2:.5 1:2 r:1"
    S1 = "5:1 1':1 1':.5 7:.5 6:.5 5:.5 | 6:1 4:1 4:.5 5:.5 6:1 | 5:1 3:1 3:.5 2:.5 1:.5 3:.5 | 2:2.5 r:.5 5:1"
    S2 = "5:1 1':1 1':.5 7:.5 6:.5 5:.5 | 6:1 1':1 1':.5 7:.5 6:1 | 5:.5 6:.5 5:.5 3:.5 4:.5 3:.5 2:.5 7,:.5 | 1:2.5 r:1.5"
    r1 = "I | IV I | vi | ii7 V"; r2 = "I | IV I | IV V7 | I"; s1 = "I | IV | I | V"; s2 = "I | IV | I V7 | I"
    s = Song('mus_race', 120, 62, 'C', 2, ["I | IV | I | ii7 V", r1, r2, s1, s2, cA1, cA2, r1, r2], swing=.53, seed=51, rit=[(36, .02)])
    s.strum(R(0, 36), [(0, 'b', 1.1), (1, 'd', .8), (1.5, 'U', .5), (2, 'a', 1.), (3, 'd', .85), (3.5, 'U', .5)], .42)
    s.play_gtr(s.melody(0, "r:4 | r:4 | 1:.5 2:.25 2:.25 3:.5 5:.5 3:1 r:1 | 2:.5 3:.25 2:.25 1:.5 6,:.5 2:1 r:1", 1), .6)
    s.play_gtr(s.melody(4, R1, 1) + s.melody(8, R2, 1), .66, bright=1.15)
    s.play_lead(s.melody(12, S1), .55, 'harmonica'); s.play_lead(s.melody(16, S2), .58, 'harmonica')
    s.play_lead(s.melody(20, A1, 1), .5, 'flute'); s.play_lead(s.melody(24, A2, 1), .54, 'flute')
    s.play_gtr(s.melody(20, "r:4 | r:3 5:.5 3:.5 | r:4 | r:1 2:.5 3:.25 2:.25 7,:1 5,:1") + s.melody(24, "r:4 | r:3 1:.5 3:.5 | r:4 | r:1 1:.5 2:.25 3:.25 5:1 3:1"), .5)
    s.play_lead(s.melody(28, R1), .5, 'harmonica'); s.play_lead(s.melody(32, R2), .54, 'harmonica'); s.play_gtr(s.melody(28, R1, 1) + s.melody(32, R2, 1), .6, bright=1.1)
    s.comp(R(12, 36), [(1, .4), (3, .4)], .32); s.bass(R(2, 36), [(0, 'r', 1.6), (2, '5', 1.6)], .6)
    g = [(0, 1), (.5, .5), (.75, .7), (1, .9), (1.5, .45), (1.75, .65), (2, 1), (2.5, .5), (2.75, .7), (3, .9), (3.5, .45), (3.75, .6)]
    s.perc('clip', R(0, 12) + R(28, 36), g[::2], .3, -.3); s.perc('clop', R(0, 12) + R(28, 36), g[1::2], .3, -.18)
    s.perc('stomp', R(4, 36), [(0, 1), (2, .85)], .5); s.perc('brush', R(4, 36), [(1, .8), (3, .9)], .4, .1)
    s.perc('shaker', R(12, 36), [(i / 2, [.8, .45][i % 2]) for i in range(8)], .3, .3); s.perc('tamb', R(16, 20) + R(28, 36), [(1, .7), (3, .8)], .3, .35)
    return s, dict(gtr=-22, gmel=-21, piano=-28, flute=-22.5, harmonica=-22.5, bass=-23.5, shaker=-41, stomp=-30, brush=-37, clip=-37, clop=-36, tamb=-43), 1.0, dict(flute=.28, harmonica=.24, gmel=.16, gtr=.12, bass=.02, stomp=.04, clip=.3, clop=.3)
if __name__ == '__main__':
    for nm in sys.argv[1:]:
        s, lev, rt, wet = globals()[nm](); c = s.clashes()
        print(s.name, 'bars', s.nb, 'sec', round(s.dur, 2), 'clashes', len(c)); [print('   ', x) for x in c[:24]]
        y, pk = s.mix(lev, rt, wet, tilt={'day': 2, 'race': 1, 'evening': 4.5, 'morning': 3, 'title': 3}[nm]); save(s.name, y, 4)
        print('   lufs', round(lufs(y), 2), 'pre-limit peak dB', round(pk, 1), 'peak', round(20 * np.log10(abs(y).max()), 2)); np.save(f'{WAV}/{s.name}.npy', y.astype('f4'))
