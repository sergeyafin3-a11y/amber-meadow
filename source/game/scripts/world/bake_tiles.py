#!/usr/bin/env python3
# Рисует повторяющиеся текстуры мазков для земли. Запуск: python3 bake_tiles.py <папка art/tex/world>
import numpy as np, sys
from PIL import Image
from scipy import ndimage as nd
out = sys.argv[1]; ONLY = sys.argv[2:]; rng = np.random.default_rng(7)
def noise(n, sx, sy=None, seed=0):
    r = np.random.default_rng(seed).standard_normal((n, n))
    a = nd.gaussian_filter(r, (sy or sx, sx), mode='wrap'); a -= a.mean(); return a / a.std()
def stroke(n, cx, cy, ang, L, W, bend, taper=1.0):
    """квадратичная дуга: возвращает индексы, расстояние до оси / полуширину, положение вдоль 0..1"""
    d = np.array([np.cos(ang), np.sin(ang)]); q = np.array([-d[1], d[0]])
    p0 = -d * L / 2; p2 = d * L / 2; p1 = q * bend * L
    t = np.linspace(0, 1, 9)[:, None]; P = (1 - t) ** 2 * p0 + 2 * t * (1 - t) * p1 + t ** 2 * p2
    lo = np.floor(P.min(0) - W - 1).astype(int); hi = np.ceil(P.max(0) + W + 1).astype(int)
    X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
    best = np.full(X.shape, 1e9); at = np.zeros(X.shape); sd = np.zeros(X.shape)
    for i in range(8):
        a = P[i]; b = P[i + 1]; ab = b - a; l2 = (ab ** 2).sum()
        u = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / l2, 0, 1)
        dx = X - a[0] - u * ab[0]; dy = Y - a[1] - u * ab[1]; dd = np.hypot(dx, dy)
        m = dd < best; best[m] = dd[m]; at[m] = (i + u[m]) / 8; sd[m] = (dx * -ab[1] + dy * ab[0])[m]
    w = W * (np.sin(np.pi * np.clip(at, .02, .98)) ** (.55 * taper))
    ix = (X + int(cx)) % n; iy = (Y + int(cy)) % n
    return ix, iy, best, w, at, np.sign(sd) * best, X, Y

# --- 1. мазки кистью: RG смещение к центру мазка, B случайная яркость, A щетина и край ---
N = 1024; M = 5.0; px = N / M
R = np.full((N, N), .5); G = R.copy(); B = R.copy(); A = R.copy()
br = noise(N, 26, 1.1, 3) * .5 + noise(N, 9, .8, 4) * .5
for k in range(2300):
    L = rng.uniform(.5, 1.25) * px; W = rng.uniform(.05, .11) * px
    cx, cy = rng.uniform(0, N, 2); ang = rng.normal(0, .22); bend = rng.normal(0, .08)
    ix, iy, d, w, at, sd, X, Y = stroke(N, cx, cy, ang, L, W, bend, .5)
    rough = br[iy, ix] * 2.2
    m = d + rough < w
    v = rng.beta(2.2, 2.2)
    R[iy[m], ix[m]] = np.clip(-X[m] / px / 1.6 + .5, 0, 1); G[iy[m], ix[m]] = np.clip(-Y[m] / px / 1.6 + .5, 0, 1)
    B[iy[m], ix[m]] = v
    e = np.clip((w[m] - d[m]) / (px * .02), 0, 1)
    A[iy[m], ix[m]] = np.clip(.5 + br[iy, ix][m] * .13 + (sd[m] / (w[m] + 1)) * -.16 - (1 - e) * .22, 0, 1)
im = (np.stack([R, G, B, A], -1) * 255 + .5).astype(np.uint8); Image.fromarray(im, 'RGBA').save(out + '/strokes.png')

# --- 2. соломины и травинки: R свет соломин, G тень под ними, B пучки травы, A земля: камешки и царапины ---
M = 4.0; px = N / M
S = np.zeros((N, N)); D = np.zeros((N, N)); T = np.zeros((N, N)); E = np.full((N, N), .5)
clump = noise(N, 55, 22, 11); wave = noise(N, 60, 30, 12)
def put(arr, ix, iy, d, w, v, mode='over'):
    a = np.clip(w - d + .5, 0, 1); cur = arr[iy, ix]
    arr[iy, ix] = cur * (1 - a) + v * a if mode == 'over' else np.maximum(cur, v * a)
n = 0
while n < 9000:
    cx, cy = rng.uniform(0, N, 2); c = clump[int(cy), int(cx)]
    if rng.random() > .25 + .55 * (c > -.2) + .2 * (c > .7): continue
    n += 1
    L = rng.uniform(.12, .42) * px; W = rng.uniform(1.2, 3.0)
    ang = wave[int(cy), int(cx)] * .42 + rng.normal(0, .3) + (np.pi if rng.random() < .5 else 0); bend = rng.normal(0, .16)
    v = np.clip(rng.normal(.55 + .12 * c, .2), .15, 1)
    ix, iy, d, w, at, sd, X, Y = stroke(N, cx, cy, ang, L, W, bend)
    put(D, (ix + 1) % N, (iy + 3) % N, d, w * 1.3, .9); put(S, ix, iy, d, w * 1.5, 0); put(D, ix, iy, d, w, 0); put(S, ix, iy, d, w, v)
clump2 = noise(N, 34, 24, 21); n = 0
while n < 1500:
    cx, cy = rng.uniform(0, N, 2); c = clump2[int(cy), int(cx)]
    if rng.random() > .3 + .4 * (c > -.1) + .3 * (c > .8): continue
    n += 1; v0 = np.clip(rng.normal(.55, .16), .2, 1)
    for j in range(rng.integers(4, 8)): # пучок веером вверх (к -Z)
        a = -np.pi / 2 + rng.normal(0, .6); L = rng.uniform(.07, .2) * px
        ix, iy, d, w, at, sd, X, Y = stroke(N, cx + np.cos(a) * L / 2 + rng.normal(0, 4), cy + np.sin(a) * L / 2, a, L, rng.uniform(1.6, 3.2), rng.normal(0, .14))
        put(T, (ix + 1) % N, (iy + 2) % N, d, w * 1.4, 0); put(T, ix, iy, d, w, np.clip(v0 + rng.normal(0, .12), .2, 1))
E += noise(N, 40, 6, 31) * .05 + noise(N, 12, 2.2, 32) * .05
for k in range(520): # длинные царапины и мазки грязи
    ix, iy, d, w, at, sd, X, Y = stroke(N, *rng.uniform(0, N, 2), rng.normal(0, .25), rng.uniform(.15, .7) * px, rng.uniform(1.5, 7), rng.normal(0, .06))
    put(E, ix, iy, d, w, np.clip(.5 + rng.normal(0, .13), 0, 1))
for k in range(230): # камешки
    r = rng.uniform(2, 6.5); cx, cy = rng.uniform(0, N, 2)
    ix, iy, d, w, at, sd, X, Y = stroke(N, cx + 1, cy + r * .6, 0, r * 1.6, r, 0, .3); put(E, ix, iy, d, w, .16)
    ix, iy, d, w, at, sd, X, Y = stroke(N, cx, cy, 0, r * 1.6, r, 0, .3); put(E, ix, iy, d, w, rng.uniform(.66, .95))
im = (np.stack([S, D, T, np.clip(E, 0, 1)], -1) * 255 + .5).astype(np.uint8); Image.fromarray(im, 'RGBA').save(out + '/straw.png')

# --- 3. облака: L свет, A плотность; по кругу вокруг горизонта ---
W, Hh = 2048, 512; Lc = np.full((Hh, W), .5); Ac = np.zeros((Hh, W)); rough = noise(1024, 5, 4, 41)[:Hh]; rough = np.concatenate([rough, rough[:, ::-1]], 1); rough2 = np.concatenate([noise(1024, 14, 10, 42)[:Hh]] * 2, 1)
def puff(cx, cy, r, k):
    y0, y1 = max(0, int(cy - r * 1.3)), min(Hh, int(cy + r * 1.3)); xs = np.arange(int(cx - r * 1.4), int(cx + r * 1.4)); ys = np.arange(y0, y1)
    if len(ys) == 0: return
    XX, YY = np.meshgrid(xs, ys); ix = XX % W; dx, dy = (XX - cx) / r, (YY - cy) / r
    d = np.hypot(dx, dy) + rough[YY, ix] * .055 + rough2[YY, ix] * .07; a = np.clip((1 - d) * r * .16, 0, 1)
    lit = np.clip(.52 + (-dx * .42 - dy * .62) * .75 + rough[YY, ix] * .035 + rough2[YY, ix] * .05, 0, 1) * k + (1 - k) * .42
    lit = np.where(lit > .5, .5 + (lit - .5) * 1.2, lit)
    Lc[YY, ix] = Lc[YY, ix] * (1 - a) + np.clip(lit, 0, 1) * a; Ac[YY, ix] = np.maximum(Ac[YY, ix], a)
for cx, base, wd, ht in [(120, 452, 150, 190), (420, 470, 110, 90), (700, 440, 230, 270), (1010, 468, 120, 100), (1240, 455, 190, 210), (1560, 470, 130, 80), (1800, 448, 200, 240), (330, 250, 90, 34), (980, 200, 120, 40), (1480, 230, 110, 36), (1980, 190, 80, 26)]:
    ps = []; L0, A0 = Lc.copy(), Ac.copy(); Lc[:] = .5; Ac[:] = 0
    for k in range(int(26 + wd * ht / 700)):
        u = rng.normal(0, .42); u = np.clip(u, -1, 1); top = ht * (1 - abs(u) ** 1.5) ; v = rng.beta(1.3, 1.2) * top
        ps.append((cx + u * wd, base - v - 8, rng.uniform(.13, .24) * ht * (1 - .45 * v / max(ht, 1)) + 9))
    for p in sorted(ps, key=lambda p: p[1]): puff(*p, .55 + .45 * min(1, (base - p[1]) / (ht * .55)))
    yy = np.arange(Hh)[:, None]; Ac *= 1 - np.clip((yy - base + 6 + rough2 * 4) / 26, 0, 1)
    Lc[:] = L0 * (1 - Ac) + Lc * Ac; Ac[:] = np.maximum(A0, Ac)
Lc = nd.gaussian_filter(Lc, .8, mode='wrap'); Ac = nd.gaussian_filter(Ac, .8, mode='wrap')
Image.fromarray((np.stack([Lc, Ac, np.zeros_like(Lc)], -1) * 255 + .5).astype(np.uint8)).save(out + '/clouds.png')
