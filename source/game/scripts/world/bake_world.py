#!/usr/bin/env python3
# Рисует карту мира по scripts/layout.gd: высоты, цвет, маски, расстановку. Запуск: python3 bake_world.py <папка art/tex/world>
import numpy as np, sys, json, re, os
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
out = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__))
OX, OZ, WX, WZ = -240, -240, 480, 440        # область рельефа, метры
rng = np.random.default_rng(2026)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
C = .5; nx, nz = int(WX / C), int(WZ / C)
X, Z = np.meshgrid(OX + (np.arange(nx) + .5) * C, OZ + (np.arange(nz) + .5) * C)
def noise(sig, seed, sx=1.0): # метры
    a = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(X.shape), (sig / C, sig * sx / C)); return a / a.std()
# ---------- карта из layout.gd ----------
src = open(HERE + '/../layout.gd').read()
def vec(n): return np.array(eval(re.search(r'const %s := Vector2\(([^)]*)\)' % n, src).group(1).join('()')), float)
def rect(n): return np.array(eval('(' + re.search(r'const %s := Rect2\(([^)]*)\)' % n, src).group(1) + ')'), float)
def pts(s): return np.array([[float(a), float(b)] for a, b in re.findall(r'Vector2\(([-\d.]+), ([-\d.]+)\)', s)])
ROADS = [pts(l) for l in src[src.index('const ROADS'):src.index('const RIVER ')].split('\n') if l.strip().startswith('[')]
RIVER = pts(src[src.index('const RIVER '):src.index('const RIVER_W')]); HOUSES = pts(re.search(r'const HOUSES := (.*)', src).group(1))
L = {k: vec(k) for k in 'START HOUSE BARN BARN2 PADDOCK_GATE WELL SCARECROW BOARD GATE DOGHOUSE SQUARE BAKERY HORSE_YARD LEVA MEADOW FAIR TRACK_R CANYON LOOKOUT BRIDGE'.split()}
PAD, GAR, ORCH = rect('PADDOCK'), rect('GARDEN'), rect('ORCHARD')
FENCE_AT = [(106, 17), (126, 14), (130, 2)]
def smooth(P, step=.5): # Catmull-Rom
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); r = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]; n = max(2, int(np.hypot(*(c - b)) / step))
        for t in np.arange(n) / n: r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(r + [P[-1]])
roads = [smooth(r) for r in ROADS]; river = smooth(RIVER)
TRAILS = [ # тропинки к красивым местам и для прогулок верхом
    [(-3, -47), (12, -45), (26, -48), (40, -54), (58, -44), (80, -40), (100, -37)],
    [(-3, -36), (-18, -40), (-31, -33), (-41, -31)],
    [(-86, -58), (-62, -76), (-36, -78), (-13, -73)],
    [(29, 57), (45, 58), (61, 52), (78, 48), (90, 40), (93, 28), (97, 15)],
    [(31, 89), (12, 97), (-16, 94), (-42, 97)], [(-33, 28.5), (-30, 36), (-27, 42)],
    [(-41, -31), (-58, -34), (-88, -42)], [(34, 100), (56, 99), (80, 94)]]
trails = [smooth(t) for t in TRAILS]
allp = np.stack([X.ravel(), Z.ravel()], -1)
def dist(P): return cKDTree(P).query(allp, workers=2)[0].reshape(X.shape)
d_road = np.minimum.reduce([dist(r) for r in roads]); d_trail = np.minimum.reduce([dist(t) for t in trails]); d_riv = dist(river)
def d_rect(x, z, w, h, soft=0): # расстояние до прямоугольника (внутри 0)
    return np.hypot(np.maximum(np.maximum(x - X, X - x - w), 0), np.maximum(np.maximum(z - Z, Z - z - h), 0))
e = np.hypot((X - L['FAIR'][0]) / L['TRACK_R'][0], (Z - L['FAIR'][1]) / L['TRACK_R'][1])
th = np.linspace(0, 2 * np.pi, 800); track = np.stack([L['FAIR'][0] + np.sin(th) * L['TRACK_R'][0], L['FAIR'][1] + np.cos(th) * L['TRACK_R'][1]], -1); d_track = dist(track)
POND = np.array([-28., 53.]); d_pond = np.hypot((X - POND[0]) / 1.25, Z - POND[1]) + noise(4, 5) * .35
# ---------- высота ----------
n22, n8, n4 = noise(18, 1), noise(7, 2), noise(3.5, 3)
H = n22 * .9 + n8 * .22
flat = np.minimum.reduce([d_rect(-28, -26, 73, 52), d_rect(78, -12, 58, 40), np.maximum(e - 1.32, 0) * 24, d_rect(*ORCH) + 2, d_rect(97, 24, 34, 10) + 1])
H *= ss(0, 14, flat); H *= mix(1, .55, ss(8, 2, d_road))
def hill(x, z, h, a, b): return h * np.exp(-((X - x) / a) ** 2 - ((Z - z) / b) ** 2)
HILLS = [(40, -60, 10, 17, 13), (-43, -36, 7, 12, 10), (62, -12, 2.6, 13, 13), (-22, -88, 5, 10, 8), (6, 99, 4, 14, 8), (78, 97, 6, 16, 9), (-62, 98, 8, 20, 10), (-112, -14, 6, 12, 18), (64, 36, 2.4, 9, 6), (-112, 80, 7, 14, 9)]
for h in HILLS: H += hill(*h) * ss(1, 9, flat)
rimn = 1 + np.clip(n22, -2, 2) * .13; valley = ss(9, 34, d_riv)
RIM = (ss(-122, -236, X) * 36 + ss(140, 238, X) * 32 + ss(106, 196, Z) * 28) * rimn * valley; H += RIM
zc = -114 + np.interp(X[0], np.arange(-240, 241, 1), nd.gaussian_filter1d(np.random.default_rng(9).standard_normal(481), 6) * 14) - 13 * np.exp(-((X[0] + 5) / 9.5) ** 4)
s = zc[None, :] - Z + n4 * .5; amp = mix(.45, 1, ss(150, 110, np.abs(X)))
cliff = (9.5 * ss(0, 2.2, s) + 1.8 * ss(2.5, 8, s) + 10 * ss(8.5, 11, s) + 2 * ss(12, 17, s) + 7 * ss(19 + n8 * 2, 23 + n8 * 2, s) + 6 * ss(30, 90, s)) * amp * (1 + n22 * .06)
H = H * ss(4, -10, s) + cliff
bankf = ss(12, 6.0, d_riv); H = H * (1 - bankf)
H = np.where(d_riv < 14, H - 1.75 * ss(5.9, 3.0, d_riv), H)
H *= ss(6, 12, d_pond) * .9 + .1; H -= 1.35 * ss(7.4, 4.8, d_pond)
hx, hz = np.arange(WX + 1) + OX, np.arange(WZ + 1) + OZ # узлы сетки 1 м
HG = nd.map_coordinates(H, np.meshgrid((hz - OZ) / C - .5, (hx - OX) / C - .5, indexing='ij'), order=1, mode='nearest').astype(np.float32)
HG = np.round(HG * 128) / 128 # шаг 8 мм: втрое легче файл
Image.fromarray(np.frombuffer(HG.astype(np.float32).tobytes(), np.uint8).reshape(WZ + 1, WX + 1, 4), 'RGBA').save(out + '/height.png')
def hat(x, z): return float(nd.map_coordinates(HG, [[z - OZ], [x - OX]], order=1, mode='nearest')[0])
gz, gx = np.gradient(H, C); slope = np.hypot(gx, gz)
# ---------- маски ----------
jag = noise(1.1, 31) * .3 + noise(.5, 32) * .16
w_road = ss(2.15, 1.25, d_road + jag); w_trail = ss(1.1, .4, d_trail + jag * .8) * .8
plaza = ss(9.5, 7.0, np.hypot((X - 99) / 1.15, Z - 11.5) + jag * 2) * (1 - .9 * ss(.75, 1.25, noise(1.7, 44)) * ss(3.0, 4.2, d_road))
yardv = np.maximum.reduce([ss(8, 1, d_rect(105, -5, 24, 17) + jag * 3) * .8, ss(3, 0, d_rect(85, 2, 10, 5) + jag * 2)])
yard = np.maximum.reduce([ss(8, 0, d_rect(-19, -11, 60, 21) + noise(3, 41) * 1.8), ss(5, 0, d_rect(-3, 10, 6, 14) + noise(3, 42))])
worn = np.maximum.reduce([ss(4.5, .5, np.hypot(X - p[0], Z - p[1]) + noise(1.6, 43) * .7) for p in [(-15, -7.5), (9, -9), (0, -1), (-2, -5), (3.5, 19), (14, 3), (0, 21), (27, -13)]] + [ss(1.6, .5, d_rect(PAD[0] + 1.2, PAD[1] + 1, .3, PAD[3] - 2) + jag)])
w_track = ss(4.9, 4.45, d_track + jag * .5); w_gate = ss(4.5, 3.4, np.abs(X - 105) + jag) * ss(-47, -45, Z) * ss(-36, -40, Z)
w_gar = ss(.75, .25, d_rect(*GAR) + jag * .7)
w_bank = np.maximum(ss(6.9, 5.6, d_riv + jag * 1.4), ss(8.0, 6.9, d_pond + jag)); w_rock = np.clip(ss(.75, 1.25, slope) + ss(-2, 1, s) * ss(8, 12, H), 0, 1) * ss(6, 0, zc[None, :] - 4 - Z * 0 + 0 * Z - (Z - 2) + 0) if False else ss(.8, 1.3, slope) * (s > -3)
w_scree = ss(-9, 0, s + jag * 5)
can = ss(13, 4, np.hypot(X + 5, (Z + 114) / 1.2) + n4)
dirt = np.maximum.reduce([w_road, w_trail, plaza * .9, w_gate, w_track, worn * .75, yardv * .8])
wheat = ss(1.0, 0, d_rect(52, -27, 21, 28) + noise(2, 51) * .7) * (1 - ss(2.4, 1.6, np.hypot(X - 62, (Z + 12)))) * (d_trail > 2)
sunf = ss(1.5, 0, d_rect(39, 88, 26, 7.5) + jag) * (d_trail > 2.4) * (d_road > 3)
# зелень и золото: большие спокойные пятна
g = noise(16, 61, 1.6) * .75 + noise(6, 62, 2) * .4
green = ss(-.35, .55, g + ss(26, 8, d_riv) * 1.1 + ss(18, 9, d_pond) * 1.3 + .35 * ss(30, 0, np.maximum(e - 1.1, 0) * 24) - 1.0 * ss(20, 0, d_rect(-24, -22, 66, 40)) - .5 * ss(40, 20, np.hypot(X - L['MEADOW'][0], Z - L['MEADOW'][1])) - RIM * .035 + .25)
green = np.maximum(green, ss(.2, 1.4, noise(5, 63, 1.8) - 1.0 + ss(22, 12, d_riv)) * .8); green = np.maximum(green, (e < .86) * .75)
green *= (1 - yard * .93) * (1 - ss(-14, -4, s))
PUD = [(1.0, 6.2, 1.15, .6), (-1.1, 15.5, .8, .45), (12.6, 32.0, 1.2, .55), (41.0, 31.9, 1.1, .5), (-24.5, 30.4, 1.2, .55), (68.5, 21.2, 1.1, .5), (102.6, -6.0, .75, 1.1), (29.6, 49.0, .7, 1.1), (98.6, 14.6, 1.3, .6), (-95.4, 16.0, .7, 1.1), (6.2, 2.2, .9, .5)] # x, z, полуоси
w_pud = np.zeros(X.shape)
for x_, z_, a_, b_ in PUD: w_pud = np.maximum(w_pud, ss(1.25, .85, np.hypot((X - x_) / a_, (Z - z_) / b_) + noise(.5, 32) * .1))
# ---------- цвет (sRGB) ----------
def c(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
def lay(col, h, w): return col * (1 - w[..., None]) + (c(h) if isinstance(h, str) else h) * w[..., None]
v1, v2, v3 = noise(11, 71, 2.2), noise(3.2, 72, 2.6), noise(26, 73, 1.4)
col = np.ones(X.shape + (3,)) * c('d6ad52')
col = lay(col, 'e2bf66', ss(.2, 1.4, v3)); col = lay(col, 'c9974a', ss(.3, 1.6, -v3) * .8)     # светлое сено, рыжая трава
col = lay(col, 'cf9550', ss(2, 14, RIM) * .75); col = lay(col, 'd29a50', np.clip(H / 9, 0, 1) * (s < -6) * .5)
col = lay(col, 'a3a04a', green * .9); col = lay(col, '87954a', green * ss(.1, 1.3, v1 + .2) * .8); col = lay(col, 'b9b45a', green * ss(.4, 1.6, -v1) * .7)
col = lay(col, 'dfba66', yard * .9); col = lay(col, 'b9934c', yard * ss(.2, 1.5, v1 * .6 + v2 * .7) * .7); col = lay(col, 'eed086', yard * ss(.3, 1.5, -v2 * .8 - v1 * .4) * .7)
col = lay(col, '99703c', ss(.5, 1.7, v2 * .8 + v1 * .5) * .42 * (1 - green)); col = lay(col, 'ecc873', ss(.8, 2, -v2 + v1 * .3) * .4 * (1 - green)) # темные и светлые мазки
col = lay(col, 'dcb050', wheat); col = lay(col, 'a88a44', sunf * .8)
col = lay(col, 'c09a68', dirt); col = lay(col, 'd8b688', dirt * ss(-.2, 1.2, v2 + .3) * .8); col = lay(col, 'c0966a', worn * .5)
rut = np.exp(-((d_road + jag * .4 - .72) / .2) ** 2) * ss(2.2, 1.2, d_road); col = lay(col, '94683f', rut * .55); col = lay(col, 'b9a058', np.exp(-(d_road / .3) ** 2) * ss(-.4, .8, v2) * .5)
col = lay(col, 'c4966a', w_track); col = lay(col, 'dba977', w_track * ss(0, 1.3, np.sin(d_track * 4.2 + n4 * .5) + v2 * .4) * .5); col = lay(col, 'cdb084', plaza * .75); col = lay(col, 'a98a63', plaza * ss(.3, 1.5, v2 + noise(1.2, 74) * .5) * .6)
col = lay(col, 'a47449', np.exp(-((np.abs(d_track) - 1.5 - n4 * .25) / .28) ** 2) * w_track * .45); col = lay(col, 'e6cfa4', np.exp(-((d_track - 4.25) / .14) ** 2) * .8 * w_track)
col = lay(col, '8a5a36', w_gar * .95); col = lay(col, 'c2a572', w_bank * .9); col = lay(col, '7d6a4c', np.maximum(ss(5.3, 4.4, d_riv), ss(6.6, 5.6, d_pond)))
col = lay(col, 'c98355', w_scree * .8); col = lay(col, 'c26a42', can * .5); col = lay(col, 'b9582f', w_rock)
col = lay(col, 'c77a48', ss(12, 16, H) * (s > 0) * (1 - w_rock) * .8)
col = lay(col, '8a6240', np.clip(nd.gaussian_filter(w_pud, 1.0) * 1.3, 0, 1) * .8); col = lay(col, '9fb4bd', w_pud * .92); col = lay(col, 'd9e2dc', w_pud * ss(.3, 1.2, noise(.7, 45, 3)) * .7) # лужи с небом
ao = np.maximum.reduce([ss(1.6, 0, d_rect(*r)) for r in [(-18.5, -16, 7, 6), (4, -20.5, 10, 9), (86.5, -3, 7, 6), (112, -.5, 8, 5)] + [(h[0] - 3, h[1] - 3, 6, 6) for h in HOUSES]])
col *= (1 - ao * .22)[..., None]; col *= (1 + np.clip(v2, -2, 2) * .025)[..., None]
col = np.clip(nd.zoom(col, (2, 2, 1), order=1), 0, 1); Image.fromarray((col * 255 + .5).astype(np.uint8)).save(out + '/ground_color.png')
# управление шейдером: R солома (1) или трава (0), G голая земля, B скала, A влажно
straw = np.clip(1 - green * 1.15, 0, 1); wet = np.maximum.reduce([ss(5.6, 4.8, d_riv + jag * .5), ss(6.9, 6.2, d_pond), w_pud * .5])
bare = np.clip(np.maximum.reduce([dirt, w_gar, w_bank * .8, w_scree * .6]), 0, 1)
def save(n, *ch): Image.fromarray((np.clip(np.stack(ch, -1), 0, 1) * 255 + .5).astype(np.uint8)).save(out + '/' + n)
save('ground_ctl.png', straw, bare, w_rock, wet)
# растительность: R короткая, G высокая, B цветы, A пшеница
bld = np.minimum.reduce([d_rect(*r) for r in [(-18.7, -16.2, 7.4, 7.6), (3.8, -20.7, 10.4, 10), (22.8, -22.7, 8.4, 8), (86.3, -3.2, 7.4, 7), (111.8, -.7, 8.4, 6)] + [(h[0] - 3.4, h[1] - 3.2, 6.8, 6.8) for h in HOUSES]])
free = (1 - np.clip(bare * 1.25, 0, 1)) * (bld > .3) * ss(7.0, 7.8, d_riv + jag) * ss(8, 9, d_pond) * (1 - w_rock) * ss(1.2, .8, slope)
short = free * np.clip(.82 + v2 * .1 - yard * .62 - wheat - sunf * .5, 0, 1) + (d_road > 1.3) * (d_road < 2.6) * .25 * free
road_edge = ss(2.4, 3.0, d_road + jag) * ss(1.2, 1.8, d_trail)
meadow = ss(40, 30, np.hypot(X - L['MEADOW'][0], Z - L['MEADOW'][1]))
tall = free * road_edge * np.clip(ss(-.5, 1.1, noise(5, 81, 1.5) + .4 * noise(1.5, 82)) * .85 + meadow * .55 + ss(5, 3, d_road) * .22 + ss(11, 8, d_riv) * .4, 0, 1) * (1 - yard) * (1 - ss(6, 1, flat) * .8) * (1 - wheat) * (d_rect(*ORCH) > 0)
for p, r in [((-85, -58), 5), ((-20, -60), 2.5), ((-60, 44), 2.5), ((62, 40), 2.5), ((23, 61), 2.5), ((-104, 14), 2.5), ((-52, 20), 6)]: tall *= np.hypot(X - p[0], Z - p[1]) > r
fl = free * road_edge * ss(.55, 1.5, noise(4, 91, 1.3) + .35 * green + .4 * ss(14, 8, d_riv) + .75 * ss(5.2, 2.8, d_road)) * (1 - yard) * (1 - wheat) * (1 - sunf)
save('ground_veg.png', *[np.round(np.clip(m, 0, 1) * 15) / 15 for m in (short, tall, fl, wheat)])
vegt = sum(((nd.maximum_filter(m, 3)[:880, :960].reshape(55, 16, 60, 16).max((1, 3)) > .06) << i for i, m in enumerate((short, tall, fl, wheat)))).ravel().tolist() # какие слои травы есть в плитке 8 м
kind = np.zeros(X.shape, np.uint8); kind[np.maximum.reduce([w_road, w_track, plaza, w_gate, yardv, w_trail, can]) > .45] = 1; kind[(d_riv < 4.6) | (d_pond < 6.2)] = 2
Image.fromarray(kind[1::2, 1::2]).save(out + '/kind.png')
# ================= РАССТАНОВКА =================
props = {}; obs = []; blk = [] # blk: (x, z, r) крупные непроходимые
def put(n, x, z, yaw=0., sc=1., tilt=0., dy=0.): props.setdefault(n, []).append([round(float(v), 3) for v in (x, z, yaw, sc, tilt, dy)])
def circ(x, z, r, low=0, tag=''): obs.append([0, x, z, r, low, tag]); blk.append((x, z, r))
def box(x, z, hx_, hz_, yaw=0., low=0, tag=''): obs.append([1, x, z, hx_, hz_, yaw, low, tag])
def seg(a, b, r=.15, low=0, tag=''): obs.append([2, *[round(float(v), 2) for v in (*a, *b)], r, low, tag])
fseg = []
def fence(P, low=1, gaps=(), name='fence_rail', step=2.0, tag=''): # забор по ломаной; gaps: (x, z, полуширина)
    for a, b in zip(P[:-1], P[1:]):
        a = np.array(a, float); b = np.array(b, float); n = max(1, round(np.hypot(*(b - a)) / step)); d = (b - a) / n; ln = np.hypot(*d); run = None
        for i in range(n):
            p, q = a + d * i, a + d * (i + 1); m = (p + q) / 2
            if any(np.hypot(m[0] - g[0], m[1] - g[1]) < g[2] for g in gaps):
                if run is not None: put('fence_post', *p, 0); seg(run, p, .15, low, tag); fseg.append((run, p)); run = None
                continue
            put(name, *m, -np.arctan2(d[1], d[0]), ln / step, np.arctan2(hat(*q) - hat(*p), ln))
            if run is None: run = p
        if run is not None: seg(run, b, .15, low, tag); fseg.append((run, b))
    put('fence_post', *P[-1], 0)
spots = [L['HOUSE'] + (0, 5.2), L['BARN'] + (0, 7), L['BOARD'] + (0, 1), L['BAKERY'] + (2.6, 6.2), L['HORSE_YARD'] + (-3, 7), L['LEVA'], L['FAIR'] + (4, 35), L['FAIR'] + (0, 33), L['START'], (23, 61), (-60, 44), (-20, -60), (62, 40), (-104, 14), (-74, -44), (3.6, 1), (-20, -5.5)] + FENCE_AT
for k in range(6): spots.append((ORCH[0] + 5 + k % 3 * 11, ORCH[1] + 8.2 + k // 3 * 15))
spots = np.array(spots, float)
at = lambda M_, x, z: M_[min(nz - 1, max(0, int((z - OZ) / C))), min(nx - 1, max(0, int((x - OX) / C)))]
way = np.minimum(d_road, d_trail + .4)
# --- здания ---
def build(n, x, z, hx_, hz_, dz=0.): put(n, x, z); box(x, z + dz, hx_, hz_); blk.append((x, z, max(hx_, hz_)))
build('house', *L['HOUSE'], 3.5, 3.0); build('barn', *L['BARN'], 5, 4.5); build('bakery', *L['BAKERY'], 3.5, 3); build('stable_yard', *L['HORSE_YARD'], 4, 2.5)
for i, h in enumerate(HOUSES): build('cottage_' + 'abc'[i], *h, 3, 3)
build('windmill', 40, -63, 2.4, 2.4); build('grandstand', 93.4, -56.2, 5, 1.6); build('grandstand', 116.6, -56.2, 5, 1.6); put('bridge', *L['BRIDGE'])
for sx in (-2.35, 2.35): seg((30 + sx, 66.4), (30 + sx, 81.6), .16)
# --- ранчо ---
fence([(-27, -25), (-27, 23), (45, 23), (45, -25)], gaps=[(0, 23, 2.4), (-27, -1, 2.4), (45, 17, 2.4)]); fence([(-27, -25), (45, -25)], gaps=[(-3, -25, 2.4), (18, -25, 2.4)])
put('gate_arch', 0, 23); circ(-2.35, 23, .2); circ(2.35, 23, .2)
put('well', *L['WELL']); circ(*L['WELL'], .95); put('board_sign', *L['BOARD']); circ(*L['BOARD'], .45)
put('wagon', 1.2, -14.2, -.5); box(1.2, -14.2, 1.0, 1.7, -.5); blk.append((1.2, -14.2, 1.9))
for x, z in [(17.0, -14.2), (18.7, -14.0), (17.9, -15.4)]: put('hay_round', x, z, rng.uniform(-.2, .2))
put('hay_round', 17.9, -14.2, .1, 1, 0, 1.3); box(17.9, -14.6, 1.9, 1.5); blk.append((17.9, -14.6, 2.1))
for x, z, y in [(15.6, -11.8, .3), (14.9, -12.7, -.5)]: put('hay_bale', x, z, y); circ(x, z, .55)
put('hay_stack', 38, -9.5, .4); circ(38, -10, 1.4); put('trough', 20, -5.4, 0); box(20, -5.4, 1.1, .4); put('trough', 7.2, 4.2, 1.57); box(7.2, 4.2, .4, 1.1)
for n, x, z, y, r in [('barrel', 3.2, -10.8, 0, .38), ('barrel', 2.6, -11.4, 0, .38), ('crate', 15.0, -10.6, .4, .45), ('bucket', -.6, -4.4, 0, 0), ('wheelbarrow', -16.9, 7.0, 2.2, .5), ('barrel', -19.1, -9.4, 0, .38), ('bench', -11.0, -9.2, 0, .5), ('mailbox', 3.6, 24.6, 0, .15), ('hay_loose', 6.5, -10.2, 0, 0), ('hay_loose', 12.3, -9.9, 1, 0), ('hay_loose', 8.9, 3, 2, 0), ('hay_loose', 24, 3, .5, 0), ('hay_loose', 33, 8, 1.5, 0), ('hay_loose', 19, -11.8, 1.5, 0), ('bucket', 6.1, 5.6, 0, 0), ('laundry_line', -22.5, -14.5, 1.2, 0), ('beehive', -24.5, 18.5, .3, .4), ('beehive', -22.9, 19.6, -.2, .4), ('stump', 6.2, -21.6, 0, .4), ('log', 2.4, -22.4, .3, 0)]:
    put(n, x, z, y); 
    if r: circ(x, z, r)
fence([(-16.6, 7.6), (-16.6, 17.6), (-3.2, 17.6)], gaps=[]); fence([(-3.2, 17.6), (-3.2, 13.0)])
# --- деревня ---
yf = [(104, 17.4), (106, 17), (116, 16.2), (126, 14), (130, 9), (130, 2), (130, 1), (137.6, 1), (137.6, -9), (110, -9)]
fence(yf[:2] + [], gaps=[(106, 17, 1.2)]); fence([(107, 16.9), (116, 16.2), (125, 14.2)]); fence([(127, 12.8), (130, 9), (130, 3)]); fence([(130, 1), (137.6, 1), (137.6, -9), (110, -9)])
put('well', 105.0, 5.0); circ(105, 5, .95); put('tree_a', 107.8, .9, 1, 1.25); circ(107.8, .9, .5)
for x, z, y in [(97.2, 18.9, 3.14), (91.6, 17.4, 1.9), (108.6, 13.4, 3.14), (94.9, 5.6, 0)]: put('bench', x, z, y); box(x, z, .85, .3, y); blk.append((x, z, .9))
put('stall', 86.2, 9.0, .5); box(86.2, 9, 1.5, 1.0, .5); blk.append((86.2, 9, 1.7)); put('stall', 110.2, 18.9, 0) if False else None
for x, z in [(93.2, 12.9), (108.0, 7.4), (87.9, 12.6), (113.8, 12.4), (97.5, 7.2), (103.3, 20.6), (119.5, 9), (100.8, 5.5), (110.6, -3.5)]: put(['hay_loose', 'tall_grass'][int(x) % 2], x, z, x)
for n, x, z, y, r in [('crate', 95.0, 2.2, .2, .45), ('crate', 95.2, 3.2, .5, .45), ('barrel', 85.8, 3.4, 0, .38), ('barrel', 120.9, 4.2, 0, .38), ('hay_bale', 121.9, -4.4, .2, .6), ('hay_bale', 122.8, -5.3, 1.1, .6), ('hay_round', 133.9, -7.3, .3, 1), ('trough', 127.4, -6.6, 0, .8), ('wagon', 113.5, -6.2, 1.9, 1.6), ('signpost', 79.2, 17.8, 0, .2), ('signpost', 3.4, 27.8, 0, .2), ('signpost', 26.0, 36.5, 0, .2), ('signpost', 101.5, -31.5, 0, .2), ('mailbox', 85.6, 30.8, 0, .15), ('mailbox', 107.7, 34.8, 0, .15), ('laundry_line', 118.5, 27.5, .2, 0), ('beehive', 129.5, 27.5, -.3, .4), ('wheelbarrow', 100.0, 29.3, .8, .5), ('plank_pile', 121.6, -1.0, 1.57, 0)]:
    put(n, x, z, y)
    if r: circ(x, z, r)
for i, h in enumerate(HOUSES): # палисадники
    x, z = h; fence([(x - 5, z + 7.4), (x - 5, z - 2)]); fence([(x + 5, z - 2), (x + 5, z + 7.4)]); fence([(x - 5, z + 7.4), (x + 5, z + 7.4)], gaps=[(x, z + 7.4, 1.6)])
    for sx in (-3.2, 3.2): put('flower_bed', x + sx, z + 4.6, 0)
    put('bush_flowers', x - 4.1, z - .5, 0, .9)
for x, z in [(87.9, 3.7), (92.5, 3.6)]: put('flower_bed', x, z)
VL = [(84.4, 11.6), (95.4, 8.4), (103.2, 15.2), (110.5, 6.6), (102.8, -4), (122.6, 6.4), (98.8, 26)]
for x, z in VL: put('lantern_post', x, z); circ(x, z, .2)
# --- ипподром ---
def el(a, o): return np.array([L['FAIR'][0] + np.sin(a) * (L['TRACK_R'][0] + o), L['FAIR'][1] + np.cos(a) * (L['TRACK_R'][1] + o)])
for o in (-5.3, 5.3):
    A = np.linspace(-np.pi, np.pi, 2000); Pth = np.array([el(a, o) for a in A]); cum = np.r_[0, np.cumsum(np.hypot(*np.diff(Pth, axis=0).T))]; n = round(cum[-1] / 2); idx = np.searchsorted(cum, np.linspace(0, cum[-1], n + 1)).clip(0, 1999)
    for i in range(n):
        p, q = Pth[idx[i]], Pth[idx[i + 1]]; am = A[(idx[i] + idx[i + 1]) // 2]; m = (p + q) / 2; d = q - p; gate = o > 0 and abs(am) < .125
        if not gate: put('barrier', *m, -np.arctan2(d[1], d[0]), np.hypot(*d) / 2)
        seg(p, q, .2, 0, 'race_gate' if gate else ('fair_rail' if o > 0 else 'race_in'))
put('race_arch', 105, -53.4); circ(99.95, -53.4, .7); circ(110.05, -53.4, .7); put('finish_line', 105, -46, 0, 1, 0, .035)
for x, z in [(118, -36.5), (92, -36.8)]: put('stall', x, z, 0 if x > 100 else .1); box(x, z, 1.5, 1.0); blk.append((x, z, 1.8))
for x, z, y in [(112.6, -37.0, 0), (97.3, -37.4, 0)]: put('bench', x, z, y); box(x, z, .85, .3)
for x, z in [(99.3, -39.4), (111, -39.4), (88, -57), (122, -57)]: put('lantern_post', x, z); circ(x, z, .2); VL.append((x, z))
for x, z in [(99.5, -61), (111.5, -62), (90, -76), (122, -76), (101, -80)]: put('hay_round', x, z, rng.uniform(0, 3)); circ(x, z, .9)
# --- сад ---
apples = []
for k in range(6): p = (ORCH[0] + 5 + k % 3 * 11, ORCH[1] + 7 + k // 3 * 15); circ(*p, .38); apples.append(p); put('hay_loose', p[0] + 1.2, p[1] + .9, k) if k % 2 else None
fence([(-84, 4), (-50, 4), (-50, 17)], gaps=[(-67, 4, 2.4)]); fence([(-84, 4), (-84, 30)], gaps=[(-84, 17, 2.4)])
for x, z in [(-73.5, 18.4), (-63, 9.2), (-72.8, 19.3)]: put('crate', x, z, x); circ(x, z, .45)
put('beehive', -81.5, 7, .3); circ(-81.5, 7, .4); put('beehive', -81.8, 9, .2); circ(-81.8, 9, .4); put('wheelbarrow', -54.2, 15.5, 1); circ(-54.2, 15.5, .5); put('bench', -47.4, 17.0, -1.57); circ(-47.4, 17, .6)
# --- красивые места ---
for x, z, y in [(-39.6, -30.6, 0), (-26.6, 43.6, 0), (57.5, 55.6, 0), (30.6, 104.6, 3.14), (-45, 98.5, 3.14), (-8.5, -113, .6), (44.5, -56.5, .3)]: put('bench', x, z, y); box(x, z, .85, .3, y); blk.append((x, z, .9))
put('tree_a', -43, -37, .4, 1.9); circ(-43, -37, .75) # одинокое дерево
for n, x, z, y, r in [('crate', 59.4, 55.8, .3, .45), ('barrel', 55.6, 55.2, 0, .38), ('beehive', 40, 97.5, 0, .4), ('beehive', 42, 98.3, .3, .4), ('beehive', 38, 98.6, -.2, .4), ('wagon', 50.4, -29.8, .5, 1.6), ('hay_round', 47.5, -27.5, .2, .95), ('hay_round', 76.5, -9.5, 1.2, .95), ('hay_round', 78.3, -2.0, .1, .95), ('hay_round', 55, 13, .6, .95), ('hay_round', 63, 17.5, 2, .95), ('hay_round', -36, -4, 1, .95), ('hay_round', -41, 1.5, .2, .95), ('hay_stack', 50, 6, 0, 1.4), ('wagon', -2, -117.5, 2.2, 1.6), ('hay_round', 8, 48, .4, .95), ('hay_round', 14, 43, 1.7, .95)]:
    put(n, x, z, y); circ(x, z, r)
fence([(77, -33), (97, -33), (97, -13), (77, -13), (77, -33)], gaps=[(97, -22, 2.2), (77, -20, 2.2)]) # выпас
fence([(-47, 8), (-32, 8), (-32, -8)], gaps=[(-39, 8, 2)]); put('trough', 84, -26, .2); box(84, -26, 1.1, .4, .2)
fence([(12, 36.5), (22, 37.2)]); fence([(40, 35), (50, 33.5)]); fence([(-46, 30), (-34, 32.5)]); fence([(-94, 20), (-92.5, 8)]); fence([(-91, -20), (-88, -30)]); fence([(0, -30), (0, -42)]); fence([(61, 21), (70, 17)])
# прыжки: бревна поперек троп и рядом с дорогами
def jump(x, z, yaw, w=1.5): put('log', x, z, yaw, 1); d = np.array([np.cos(yaw), -np.sin(yaw)]); seg(np.array([x, z]) - d * w, np.array([x, z]) + d * w, .22, 1); jumps.append((x, z))
jumps = []
clear_v = np.minimum.reduce([d_rect(-27, -25, 72, 48), d_rect(78, -12, 60, 32), np.maximum(e - 1.24, 0) * 24, d_rect(52, -27, 21, 28)])
for t in trails:
    n = len(t)
    for f in ((.3, .7) if n > 90 else (.5,)):
        i = int(n * f); p = t[i]; d = t[min(n - 1, i + 2)] - t[i - 2]; 
        if min(np.hypot(*(spots - p).T)) > 4 and at(d_road, *p) > 5: jump(*p, np.arctan2(d[0], d[1]) if False else -np.arctan2(d[0], -d[1]))
for x, z, y in [(14, 27.4, .3), (45, 35.5, .1), (-25, 34.6, .1), (-83, 41, .4), (-100.5, 22, 1.4), (-95, -18, 1.3), (33.5, 48, 1.5), (-7.5, -60, 1.2), (.5, -88, 1.7), (72, 23.6, .5), (95.5, -26, 1.5)]: jump(x, z, y)
for x, z in [(97, -54), (110, -54), (116, -41), (100, -64), (108, -68), (122, -65), (92, -66), (112, -79), (99.5, -41), (107, -34)]: put('hay_loose' if int(x) % 3 else 'tall_grass', x, z, x)
# --- уголки: осмысленные группы там, где бывает игрок ---
vr = np.random.default_rng(77)
def grp(L_): # (имя, x, z, поворот, радиус преграды[, размер[, низкое]])
    for g_ in L_:
        n, x, z, y, r = g_[:5]; put(n, x, z, y, g_[5] if len(g_) > 5 else 1)
        if r: circ(x, z, r, g_[6] if len(g_) > 6 else 0)
PS = []
def posy(x, z, k=4, r=1.0): PS.append((x, z, k, r)) # полянка цветов: рисуется в карту травы, лишних предметов нет
def shrub(x, z, s_=1.0, k=3, n='bush_flowers'): grp([(n, x, z, vr.uniform(0, 6), .55 * s_, s_)]); posy(x, z + .7, k, 1.2)
def logs(x, z, y): put('firewood', x, z, y); box(x, z, 1.45, .42, y); q_ = np.array([np.cos(y) * 2.2 + np.sin(y) * .45, -np.sin(y) * 2.2 + np.cos(y) * .45]); circ(x + q_[0], z + q_[1], .4); blk.append((x, z, 1.5))
# ранчо: дрова у дома, дерево с пикником, сенной угол, цветы у ворот и вдоль дорожки
logs(-8.4, -11.6, 0); grp([('milk_cans', -4.0, -4.0, .3, .5), ('baskets', -17.6, 3.9, .4, .5), ('old_wheel', -20.6, -3.4, .5, .5), ('tree_autumn', -5.4, -8.9, 1.2, .42, 1.05), ('picnic', -8.3, 2.3, .25, 0), ('stump', -4.3, 3.0, 0, .4, .85, 1)]); posy(-5.9, 1.9, 5, 1.6); posy(-5.4, -8.2, 5, 1.4)
grp([('hay_round', 10.6, 13.4, .1, .95), ('hay_round', 12.4, 13.0, -.15, .95), ('hay_fork', 8.2, 14.6, .3, 1.0), ('hay_bale', 13.4, 15.6, .5, .6), ('hay_bale', 12.3, 16.3, -.3, .6), ('old_wheel', 9.9, 14.9, -.2, .45), ('hay_loose', 10.8, 15.9, 1, 0), ('barrel', 14.0, 11.2, 0, .38), ('crate', 14.2, 10.2, .3, .45)]); put('hay_round', 11.5, 13.1, .05, 1, 0, 1.3)
grp([('baskets', 3.7, 9.2, -.3, .5), ('flower_bed', -5.4, 21.8, 0, .7), ('flower_bed', 5.9, 21.8, 0, .7)]); shrub(3.6, 7.0, .85, 3); shrub(-3.0, 9.8, .8, 3); shrub(13.3, 6.9, .8); shrub(13.2, -1.0, .75); posy(3.4, 12.4, 4); posy(-2.9, 19.6, 4); posy(3.2, 15.4, 3)
grp([('tree_b', -22.6, 4.2, .4, .42, 1.0), ('hay_bale', -21.0, 9.8, .3, .6), ('hay_bale', -21.9, 10.9, -.4, .6), ('rock_c', -24.6, 2.0, 1, .5, .7), ('wheelbarrow', -20.4, 12.4, 2.4, .5)]); posy(-22.6, 4.9, 5, 1.5); shrub(-25.4, 21.0); shrub(-25.3, -22.6); shrub(-7.6, -22.8); shrub(-25.4, -4.6, .85)
for i in range(9): put('sunflower_3', -15.6 + i * 1.32 + vr.normal(0, .1), 18.7 + vr.normal(0, .12), vr.normal(0, .4), vr.uniform(.85, 1.1))
grp([('hay_fork', 30.0, 9.4, .8, 1.0), ('rock_a', 38.6, 1.5, .5, .5, .7)]); posy(36, 9.5, 4); posy(21, 9.8, 4); shrub(5.2, 25.4, .9, 4); shrub(-3.9, 29.6, 1, 4); grp([('old_wheel', 7.4, 25.0, -.3, .45), ('rock_b', -5.8, 31.2, 2, .6, .6)])
for x, z in [(2.7, 4.2), (-2.6, 7.4), (2.6, -1.4), (-3.0, -8.4), (-12.4, .6), (9.8, 6.2), (-14, 5.6), (4.0, 13.8), (18.4, -9.0), (-18.6, -1.6)]: posy(x, z, 5, 1.3)
for x, z in [(-12.9, .2), (9.4, 6.9), (-2.8, 8.0)]: put('rock_c', x, z, x, .45)
# развилки
for x, z, y in [(-53.8, 30.4, .4), (-89.6, 39.8, -.2), (33.0, 58.6, .3), (-6.8, -46.0, 0)]: grp([('signpost', x, z, y, .2)]); posy(x, z + .5, 4, 1.1); grp([('rock_c', x + 1.5, z - .4, x, .5, .6)])
grp([('bench', 32.2, 37.2, 0, .8), ('barrel', 34.0, 37.2, 0, .38)]); shrub(35.8, 37.2, .9, 4); shrub(20.6, 27.4, 1, 4); posy(24.5, 28.0, 5, 1.6)
# деревня
grp([('wagon', 96.8, 3.2, 1.25, 1.5), ('pumpkin_3', 98.8, 5.1, 0, 0, 1.2), ('pumpkin_3', 98.0, 5.7, 2, 0, 1.0), ('baskets', 88.9, 8.4, .2, .5), ('milk_cans', 87.0, 5.4, .2, .5), ('flower_bed', 100.6, 18.6, 0, .7), ('flower_bed', 98.9, 18.9, 0, 0), ('baskets', 108.5, 5.7, -.4, .5), ('firewood', 118.2, 13.2, .05, 0), ('hay_fork', 122.6, 10.6, 1, 1.0), ('old_wheel', 109.6, 4.6, .2, .45), ('barrel', 92.0, 19.6, 0, .38), ('crate', 92.9, 20.0, .5, .45)]); box(118.2, 13.2, 1.45, .42, .05); posy(94.5, 19.2, 6, 1.6); posy(105, 6.6, 5, 1.5); posy(108.6, 14.4, 4)
shrub(84.2, 17.9, .95, 4); shrub(81.6, 9.6, .95, 4); shrub(89.6, 15.6, .75, 3); shrub(113.4, 18.8, .8, 3); shrub(98.6, -6.0, .9, 4); shrub(107.4, -7.2, .9, 3); posy(103.9, 9.4, 4, .9); grp([('milk_cans', 128.0, -3.0, 0, .5), ('hay_fork', 134.4, 3.6, 0, 1)])
grp([('flower_bed', 96.9, 8.4, 0, .7), ('hay_bale', 93.4, 16.2, .4, .6), ('pumpkin_3', 94.3, 16.7, 1, 0, 1.1), ('barrel', 104.6, 7.6, 0, .38), ('baskets', 101.6, 17.6, .2, .5)]); posy(93.6, 17.2, 4, 1.2); posy(102, 18.2, 5, 1.4)
# Лёва и сад
grp([('picnic', -49.4, 21.3, -.2, 0), ('baskets', -54.4, 18.9, .3, .5), ('baskets', -50.3, 17.6, -.5, .5), ('crate', -53.3, 17.4, .3, .45), ('hay_bale', -48.6, 19.0, .2, .6), ('baskets', -66.2, 12.6, .3, .5), ('baskets', -77.0, 13.0, 0, .5), ('baskets', -58.8, 24.6, .9, .5), ('barrel', -70.0, 7.4, 0, .38), ('wagon', -62.0, 20.0, 1.9, 1.6), ('old_wheel', -82.3, 14.0, .3, .45)]); posy(-52, 17.0, 5, 1.6); posy(-47.4, 18.6, 4); posy(-61, 22, 4); shrub(-47.0, 21.0, .9, 4)
# луг
grp([('log', -78.6, -54.2, .35, 0), ('stump', -91.6, -53.0, 0, .4, 1, 1), ('rock_b', -93.4, -55.0, 1, .7, .9), ('rock_a', -92.2, -56.3, 0, .5, .8), ('birch', -95.0, -52.4, 2, .34, 1.05), ('birch', -76.0, -51.6, 1, .34, 1), ('rock_c', -74.6, -53.2, 0, .5, .8)]); seg((-80.0, -53.7), (-77.2, -54.7), .22, 1); shrub(-90.2, -50.4, 1, 4); shrub(-79.6, -50.6, .9, 4)
for x, z in [(-88, -61), (-82, -62), (-92, -66), (-77, -66), (-86, -70), (-98, -72), (-72, -73), (-90, -78), (-80, -80), (-84, -65.5)]: posy(x, z, 6, 2.2); put('tall_grass', x + 1.6, z - .8, x, 1.3)
# берег у моста
grp([('rock_b', 25.6, 65.4, .4, .7, .85), ('rock_a', 24.4, 66.2, 1, .5, .8), ('barrel', 34.4, 64.8, 0, .38), ('crate', 35.3, 65.3, .4, .45), ('rock_c', 35.8, 83.6, 1, .6, .9), ('rock_a', 25.4, 83.6, 2, .5, .9), ('baskets', 34.9, 63.7, 0, .45)]); shrub(25.2, 63.2, .95, 5); shrub(36.6, 63.6, .85, 4); shrub(25.0, 85.4, 1, 5); shrub(35.4, 85.6, 1, 5); posy(27.0, 60.6, 5, 1.3); posy(32.6, 61.6, 5, 1.3); posy(28, 86.5, 4); posy(33.4, 87, 4)
for x, z in [(26.9, 64.4), (33.3, 84.4)]: put('lantern_post', x, z); circ(x, z, .2); VL.append((x, z))
# ипподром: трибуны полны, флажки, шатры, зрители вдоль дорожки, стрелки на поворотах
for x in (93.4, 116.6):
    for k, dx in [(0, -2.3), (0, 2.2), (1, .1), (2, -2.5), (2, 2.4)]: put(['crowd_a', 'crowd_b'][(k + int(dx > 0)) % 2], x + dx, -56.2 + 1.05 - k * .68 + .1, 0, 1, 0, .38 + k * .42)
def stand(a, o, n, yaw=None, s_=1.0, r=0): p_ = el(a, o); put(n, *p_, (np.arctan2(*(L['FAIR'] - p_)) if o > 0 else np.arctan2(*(p_ - L['FAIR']))) if yaw is None else yaw, s_); (circ(*np.round(p_, 2), r) if r else None); return p_
for i, a in enumerate([.62, .8, 1.25, 1.42, 1.75, 2.35, 2.62, 2.8, 3.05, -3.0, -2.72, -2.5, -1.85, -1.4, -1.22, -.75, -.55]): stand(a, 7.3 + (i % 3) * .35, ['crowd_a', 'crowd_b'][i % 2], None, 1, 0)
for a in (-.36, .36, -.62, .62): p_ = stand(a, -7.6, ['crowd_a', 'crowd_b'][a > 0], 0)
for a in (-.95, .95, 2.75, -2.75, 3.14): stand(a, -7.6 if abs(a) < 1 else 8.8, 'flags', 0, 1.15)
for a in (2.2, 2.95): stand(a, 6.7, 'turn_sign', np.pi)
for a in (-1.12, .2 - 1.0): stand(a, -7.0, 'turn_sign', 0)
p_ = stand(1.12, 6.9, 'turn_sign', np.pi / 2 - .3); p_ = stand(-2.1, 6.7, 'turn_sign', -np.pi / 2)
for x, z, s_ in [(83.5, -66.5, 1.1), (127, -68, 1.1), (105, -68.5, 1.35), (82.5, -37.6, 1), (128.6, -37.4, 1), (94, -104.4, 1.1), (117, -104.8, 1.1)]: put('tent', x, z, vr.uniform(-.2, .2), s_); circ(x, z, 2.5 * s_); blk.append((x, z, 2.6 * s_))
for x, z in [(99.0, -54.6), (111.0, -54.6), (100.2, -51.9), (109.8, -51.9), (88, -52.6), (122, -52.6)]: put('bush_flowers', x, z, x, .7); posy(x, z + .5, 3, .9)
grp([('stall', 87.2, -35.6, .15, 0), ('stall', 123.4, -35.4, -.15, 0), ('baskets', 95.0, -36.0, 0, .5), ('hay_bale', 114.8, -35.6, .3, .6), ('hay_bale', 115.6, -36.5, -.2, .6), ('milk_cans', 121.0, -35.0, 0, .5)]); box(87.2, -35.6, 1.5, 1, .15); box(123.4, -35.4, 1.5, 1, -.15); shrub(97.4, -33.4, .8, 4); shrub(110.6, -31.4, .9, 4)
# вдоль дорог: группы через каждые ~9 м, то слева, то справа
rs_ = cKDTree(np.array(spots)); nobs = 0
for ri, rd_ in enumerate(roads):
    i = 24; side = 1
    while i < len(rd_) - 20:
        p = rd_[i]; d = rd_[i + 3] - rd_[i - 3]; d /= np.hypot(*d); nn = np.array([-d[1], d[0]]) * side; q = p + nn * vr.uniform(3.6, 4.4); i += int(vr.uniform(13, 21)); side = -side
        if at(clear_v, *q) < 1 or at(d_riv, *q) < 8 or rs_.query(q)[0] < 3.2 or at(d_trail, *q) < 2.5 or at(slope, *q) > .7 or min(np.hypot(b[0] - q[0], b[1] - q[1]) - b[2] for b in blk) < 2.0: continue
        if min(np.hypot(j_[0] - q[0], j_[1] - q[1]) for j_ in jumps) < 3.5 or (len(fseg) and min(np.linalg.norm(np.array(a_) + (np.array(b_) - a_) * np.clip(((q - a_) @ (np.array(b_) - a_)) / max(1e-6, (np.array(b_) - a_) @ (np.array(b_) - a_)), 0, 1) - q) for a_, b_ in fseg) < 1.8): continue
        k = int(vr.integers(7)); t_ = d * vr.uniform(1.0, 1.4); nobs += 1
        if k in (0, 1): shrub(*q, vr.uniform(.8, 1.05), 4); put('rock_c', *(q + t_), k, .5)
        elif k == 2: grp([('rock_b', *q, vr.uniform(0, 6), .6, .7)]); put('tall_grass', *(q + t_), 0, 1.3); put('tall_grass', *(q - t_ * .8), 2, 1.1); posy(*(q + t_ * .5), 3)
        elif k == 3: grp([('stump', *q, vr.uniform(0, 6), .4, 1, 1)]); posy(*q, 5, 1.4)
        elif k == 4: y_ = -np.arctan2(d[1], d[0]); put('fence_broken', *q, y_); posy(*q, 5, 1.3); put('tall_grass', *(q + t_), 1, 1.2)
        elif k == 5: posy(*q, 7, 1.7); put('bush', *(q + nn * 1.4), 1, .8); circ(*np.round(q + nn * 1.4, 2), .45)
        else: grp([('old_wheel', *q, np.arctan2(*(-nn)), .45)]); put('tall_grass', *(q + t_), 3, 1.2); posy(*(q - t_), 3)
print('групп у дорог', nobs)
# --- лес и рощи ---
ban = np.zeros(X.shape, bool)
rd = (way < 2.0)
for k in range(1, int(7.5 / C)): ban[k:] |= rd[:-k]          # высокое не закрывает дорогу от камеры
spm = np.zeros(X.shape, bool)
for p in spots: spm |= (np.abs(X - p[0]) < 2.6) & (Z > p[1] - 3) & (Z < p[1] + 8)
clear = np.minimum.reduce([d_rect(-27, -25, 72, 48), d_rect(78, -12, 60, 32), np.maximum(e - 1.24, 0) * 24, d_rect(*ORCH), d_rect(52, -27, 21, 28), d_rect(39, 86, 28, 12), d_rect(77, -33, 20, 20), np.maximum(np.hypot(X - L['MEADOW'][0], Z - L['MEADOW'][1]) - 27, 0), np.maximum(np.hypot(X + 5, Z + 112) - 9, 0)])
wood = noise(9, 101, 1.2) + ss(-108, -128, X) * 1.6 + ss(134, 146, X) * 1.8 + ss(103, 112, Z) * 1.8 + ss(-96, -106, Z) * .7
HX = [(h[0], h[1]) for h in HILLS[:2]]
pines = noise(14, 102) + ss(-80, -108, Z) * 1.3 + ss(4, 20, RIM) * .3; birch = noise(8, 103) + .4
tree = cKDTree(np.array([[1e6, 1e6]])); placed = []; bp = np.array(blk); fs = [np.linspace(a, b, max(2, int(np.hypot(*(b - a)) / .5))) for a, b in [(np.array(a, float), np.array(b, float)) for a, b in fseg]]; ftree = cKDTree(np.vstack(fs)); jt = cKDTree(np.array(jumps))
cellg = {}
def near(x, z, r, gap): # свободно ли вокруг (проход не уже gap)
    for i in range(int(x // 6) - 1, int(x // 6) + 2):
        for j in range(int(z // 6) - 1, int(z // 6) + 2):
            for q in cellg.get((i, j), ()):
                if np.hypot(q[0] - x, q[1] - z) < q[2] + r + gap: return True
    return False
def add(x, z, r): cellg.setdefault((int(x // 6), int(z // 6)), []).append((x, z, r))
for b in blk: add(*b)
inside = lambda x, z, m=0: -157 + m < x < 157 - m and -137 + m < z < 117 - m
def ok(x, z, r, gap, road=2.6):
    if at(way, x, z) < road + r or at(d_riv, x, z) < 7.2 or at(d_pond, x, z) < 8.6 or at(slope, x, z) > .8 or np.hypot(*(spots - (x, z)).T).min() < 2.6 + r or at(d_track, x, z) < 7.5: return False
    if ftree.query((x, z))[0] < gap + r or jt.query((x, z))[0] < 3.5 + r or near(x, z, r, gap): return False
    return True
far = []
cnt = 0
for t in range(26000):
    x, z = rng.uniform(-196, 196), rng.uniform(-150, 156); w = at(wood, x, z); ins = inside(x, z)
    if ins and (at(clear, x, z) < 3 or at(ban, x, z) or at(spm, x, z)): continue
    if s[int((z - OZ) / C), int((x - OX) / C)] > -3 and at(slope, x, z) > .5: continue
    if rng.random() > ss(.55, 1.7, w) * .95 + .03: continue
    if not ins and rng.random() < .45: continue
    if not ok(x, z, .4, 2.5 if ins else 1.9): continue
    pn, bi = at(pines, x, z), at(birch, x, z); u = rng.random()
    n = 'pine' if pn > .9 + rng.normal(0, .3) else ('birch' if bi > 1.0 + rng.normal(0, .25) else ('tree_autumn' if u < .16 else ['tree_a', 'tree_b', 'tree_c'][int(rng.integers(3))]))
    put(n, x, z, rng.uniform(0, 6.28), rng.uniform(.8, 1.2)); add(x, z, .4); cnt += 1
    if ins or (-162 < x < 162 and -142 < z < 122): obs.append([0, round(x, 2), round(z, 2), .36, 0, ''])
for x0, z0, n0, k0, r0 in [(-22, 44, 'birch', 7, 6), (47, 50, 'birch', 8, 7), (52, -64, 'birch', 9, 9), (28, -66, 'pine', 4, 7), (-52, -28, 'birch', 5, 7), (-37, 60, 'tree_b', 2, 4), (70, 47, 'tree_autumn', 3, 6), (20, 104, 'birch', 6, 6), (68, -52, 'birch', 7, 8), (-112, -8, 'pine', 7, 9), (12, -34, 'tree_autumn', 3, 6), (-34, -14, 'tree_c', 3, 5), (50, 42, 'bush', 5, 8), (-23.5, -20.5, 'tree_b', 2, 2.4), (20.5, -29, 'tree_autumn', 2, 3), (-33, 17, 'tree_a', 2, 3), (36, -29.5, 'tree_c', 2, 3)]: # рощи
    for t in range(k0 * 12):
        if k0 <= 0: break
        x, z = rng.normal(x0, r0 / 1.6), rng.normal(z0, r0 / 1.6)
        if at(ban, x, z) or at(spm, x, z) or not ok(x, z, .35, 2.5) or at(d_rect(-27, -25, 72, 48), x, z) < 1 and not (x < -19 and z < -17): continue
        put(n0, x, z, rng.uniform(0, 6.28), rng.uniform(.85, 1.2)); circ(round(x, 2), round(z, 2), .34); add(x, z, .34); k0 -= 1
tn = noise(4, 111)
def scatter(names, tries, prob, r, low, sc, road=2.8, gap=2.5, block=True, yaw=True):
    for t in range(tries):
        x, z = rng.uniform(-160, 160), rng.uniform(-118, 124)
        if rng.random() > prob(x, z) or at(clear, x, z) < 1.5: continue
        if block and not ok(x, z, r, gap, road): continue
        if not block and (at(way, x, z) < road or at(d_riv, x, z) < 7 or at(d_pond, x, z) < 8.4 or at(slope, x, z) > 1 or near(x, z, .3, .1)): continue
        put(names[int(rng.integers(len(names)))], x, z, rng.uniform(0, 6.28) if yaw else 0, rng.uniform(*sc))
        if block: circ(round(x, 2), round(z, 2), r, low); add(x, z, r)
scatter(['rock_a', 'rock_b', 'rock_c'], 3000, lambda x, z: .045 + .5 * ss(-95, -108, z), .75, 0, (.6, 1.2))
scatter(['bush', 'bush', 'bush_flowers'], 5000, lambda x, z: .09 + .25 * ss(.2, 1.2, at(wood, x, z)), .6, 0, (.75, 1.25))
scatter(['stump', 'log'], 1500, lambda x, z: .04 + .1 * ss(.3, 1.2, at(wood, x, z)), 1.3, 1, (.8, 1))
scatter(['tall_grass'], 9000, lambda x, z: .10 + .3 * ss(.3, 1.3, at(tn, x, z)), .3, 0, (.9, 1.7), 2.3, 0, False)
scatter(['flowers_a', 'flowers_b'], 5000, lambda x, z: .10 * at(green, x, z) + .03, .3, 0, (.8, 1.3), 2.3, 0, False)
for p in river[::1]: # камыш у воды
    for sgn in (-1, 1):
        if rng.random() < .33 and abs(p[0] - 30) > 4.5 and abs(p[0]) < 190:
            q = p + (rng.normal(0, .8), sgn * rng.uniform(4.9, 6.0))
            if 4.9 < at(d_riv, *q) < 6.3: put('reeds', *q, rng.uniform(0, 6.28), rng.uniform(.8, 1.25))
for a in np.linspace(0, 6.28, 40):
    if rng.random() < .6 and not (4.2 < a < 5.2): put('reeds', POND[0] + np.cos(a) * 1.25 * 6.9, POND[1] + np.sin(a) * 6.9, a, rng.uniform(.8, 1.2))
for i in range(34): put('sunflower_3', *(0, 0)) if False else None
SF = []
for zz in np.arange(88.3, 95.6, 1.05):
    for xx in np.arange(39.5, 65, .85):
        x, z = xx + rng.normal(0, .12), zz + rng.normal(0, .12)
        if at(way, x, z) > 2.2: SF.append((x, z)); put('sunflower_3', x, z, rng.normal(0, .5), rng.uniform(.9, 1.25))
# скалы
xx = -150.
while xx < 150:
    zz = zc[int((xx - OX) / C)]
    if abs(xx + 5) > 12: put('cliff_' + 'abc'[int(rng.integers(3))], xx, zz - 1.6 + rng.uniform(-1, 1), rng.normal(0, .25), rng.uniform(.8, 1.15))
    xx += rng.uniform(9, 16)
for x, z, y in [(-19, -119, .5), (9.5, -120, -.5)]: put('cliff_a', x, z, y, .8)
# полянки из уголков: в карту травы
for x_, z_, k_, r_ in PS:
    q_ = np.hypot(X - x_, (Z - z_) / .75) + jag * .8; w_ = ss(r_ + .5, r_ * .45, q_) * (w_road < .3) * (w_track < .2)
    fl = np.maximum(fl, w_ * min(1, .45 + k_ * .12)); short = np.maximum(short, w_ * .8)
save('ground_veg.png', *[np.round(np.clip(m, 0, 1) * 15) / 15 for m in (short, tall, fl, wheat)])
vegt = sum(((nd.maximum_filter(m, 3)[:880, :960].reshape(55, 16, 60, 16).max((1, 3)) > .06) << i for i, m in enumerate((short, tall, fl, wheat)))).ravel().tolist()
cl = [(x_, zc[int((x_ - OX) / C)] + .4) for x_ in np.arange(-160, 160.1, 2.5)]
for a, b in zip(cl[:-1], cl[1:]): seg(a, b, .9)
# вода непроходима
rs = river[::6]
for a, b in zip(rs[:-1], rs[1:]):
    if max(a[0], b[0]) < 23.2 or min(a[0], b[0]) > 36.8: seg(a, b, 4.6)
i0 = [i for i, a in enumerate(river) if a[0] < 23.2][-1]; i1 = [i for i, a in enumerate(river) if a[0] > 36.8][0]
seg(river[i0 - 14], river[i0], 4.6); seg(river[i1], river[i1 + 14], 4.6)
for k in range(-1, 2): circ(POND[0] + k * 2.4, POND[1], 5.9)
for o in obs: # предмет на дороге
    if o[0] == 0 and at(d_road, o[1], o[2]) < 1.7 + o[3]: print('НА ДОРОГЕ', o[1:4])
# --- проверка: лошадь (0.62) доходит от ворот до всех точек ---
Gs = .5; gx_, gz_ = np.meshgrid(np.arange(-157, 157, Gs), np.arange(-137, 117, Gs)); fr = np.ones(gx_.shape, bool); fj = fr.copy(); RAD = .66
for o in obs:
    if o[-1] in ('race_in', 'race_gate'): continue
    if o[0] == 0: d = np.hypot(gx_ - o[1], gz_ - o[2]) if False else None
    if o[0] == 0: x0, z0, rr = o[1], o[2], o[3] + RAD; lo = (x0 - rr, z0 - rr); hi = (x0 + rr, z0 + rr)
    elif o[0] == 1: rr = np.hypot(o[3], o[4]) + RAD; lo = (o[1] - rr, o[2] - rr); hi = (o[1] + rr, o[2] + rr)
    else: rr = o[5] + RAD; lo = (min(o[1], o[3]) - rr, min(o[2], o[4]) - rr); hi = (max(o[1], o[3]) + rr, max(o[2], o[4]) + rr)
    i0_, i1_ = [int(np.clip((v + 157) / Gs + k, 0, fr.shape[1])) for v, k in ((lo[0], 0), (hi[0], 2))]; j0, j1 = [int(np.clip((v + 137) / Gs + k, 0, fr.shape[0])) for v, k in ((lo[1], 0), (hi[1], 2))]
    x_, z_ = gx_[j0:j1, i0_:i1_], gz_[j0:j1, i0_:i1_]
    if o[0] == 0: h = np.hypot(x_ - o[1], z_ - o[2]) < rr
    elif o[0] == 1:
        c_, s_ = np.cos(o[5]), np.sin(o[5]); dx, dz = x_ - o[1], z_ - o[2]; qx, qz = dx * c_ - dz * s_, dx * s_ + dz * c_; h = np.hypot(np.maximum(abs(qx) - o[3], 0), np.maximum(abs(qz) - o[4], 0)) < RAD
    else:
        a = np.array(o[1:3]); ab = np.array(o[3:5]) - a; t = np.clip(((x_ - a[0]) * ab[0] + (z_ - a[1]) * ab[1]) / max(1e-6, ab @ ab), 0, 1); h = np.hypot(x_ - a[0] - t * ab[0], z_ - a[1] - t * ab[1]) < rr
    fr[j0:j1, i0_:i1_] &= ~h
    if not o[-2]: fj[j0:j1, i0_:i1_] &= ~h
lab, nl = nd.label(fr); g0 = lab[int((19 + 137) / Gs), int((157) / Gs)]
for p in spots:
    j, i = int((p[1] + 137) / Gs), int((p[0] + 157) / Gs); w_ = lab[max(0, j - 2):j + 3, max(0, i - 2):i + 3]
    if not (w_ == g0).any(): print('НЕ ДОЙТИ', p)
sz = np.bincount(lab.ravel()); print('свободных областей', [(int(k), int(v), [round(float(np.mean(q)), 1) for q in (gx_[lab == k], gz_[lab == k])]) for k, v in enumerate(sz) if k and k != g0 and v > 12][:14])
json.dump({'props': props, 'obs': obs, 'river': [[round(float(v), 2) for v in p] for p in river[::4]], 'pond': [*POND, 1.25], 'trails': [[list(map(float, p)) for p in t] for t in TRAILS], 'apples': apples, 'veg': vegt, 'lamps': VL}, open(out + '/../../../data/world.json', 'w'), separators=(',', ':'))
print({k: len(v) for k, v in props.items()}, 'obs', len(obs), 'height', HG.min(), HG.max())
