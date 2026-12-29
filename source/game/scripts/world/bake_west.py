#!/usr/bin/env python3
# Дорисовывает к готовой карте западную долину: python3 bake_west.py <папка с исходной картой world_base> <папка art/tex/world>
# Восточная часть (x > -150) остаётся точка в точку прежней, кроме новой дороги.
import numpy as np, sys, json, re, os
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
Image.MAX_IMAGE_PIXELS = None
base, out = sys.argv[1:3]; HERE = os.path.dirname(os.path.abspath(__file__))
OX, OZ, WX, WZ = -440, -240, 680, 440; PAD = 200 # новая область; старая начиналась с x=-240
rng = np.random.default_rng(4051)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
C = .5; nx, nz = int(WX / C), int(WZ / C)
X, Z = np.meshgrid(OX + (np.arange(nx) + .5) * C, OZ + (np.arange(nz) + .5) * C)
def noise(sig, seed, sx=1.0): a = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(X.shape), (sig / C, sig * sx / C)); return a / a.std()
src = open(HERE + '/../layout.gd').read()
def V(n): return np.array(eval('(' + re.search(r'const %s := Vector2\(([^)]*)\)' % n, src).group(1) + ')'), float)
def R4(n): return np.array(eval('(' + re.search(r'const %s := Rect2\(([^)]*)\)' % n, src).group(1) + ')'), float)
def pts(s): return np.array([[float(a), float(b)] for a, b in re.findall(r'Vector2\(([-\d.]+), ([-\d.]+)\)', s)])
def block(n): i = src.index('const ' + n); return src[i:min(k for k in (src.find('\n]', i), src.find(')]\n', i) + 1) if k > 0)] if n != 'ROADS2' else src[i:src.index('\n]', i)]
def smooth(P, step=.5):
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); r = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]; n = max(2, int(np.hypot(*(c - b)) / step))
        for t in np.arange(n) / n: r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(r + [P[-1]])
W = json.load(open(base + '/world.json')); props, obs = W['props'], W['obs']
MOVE_B = {(44.5, -56.5): (42.8, -58.4), (-26.6, 43.6): (-25.6, 41.1), (-45, 98.5): (-40.2, 88.6), (-47.4, 17.0): (-50.6, 19.8)} # лавочки на ровное место
for b in props['bench']:
    if (b[0], b[1]) in MOVE_B: b[0], b[1] = MOVE_B[(b[0], b[1])]
props['bench'] = [b for b in props['bench'] if (b[0], b[1]) != (-39.6, -30.6)]; W['obs'] = obs = [o for o in obs if (o[1], o[2]) != (-39.6, -30.6)]
for o in obs:
    if (o[1], o[2]) in MOVE_B: o[1], o[2] = MOVE_B[(o[1], o[2])]
roads = [smooth(pts(l)) for l in block('ROADS2').split('\n') if l.strip().startswith('[')]
rold = np.array(W['river']); riv2 = smooth(np.vstack([rold[rold[:, 0] > -150][0], pts(re.search(r'const RIVER2 := (.*)', src).group(1))]))
riv2 = riv2[riv2[:, 0] < rold[rold[:, 0] > -150][0][0] - .3]
river = np.vstack([riv2[::-1][::4], rold[rold[:, 0] > -150]]); rd = smooth(river, .5) if False else np.vstack([np.linspace(a, b, 5)[:-1] for a, b in zip(river[:-1], river[1:])])
LAKE, LR, ISL, PIER, BR, SCREE, GLADE = [V(n) for n in 'LAKE LAKE_R ISLET PIER BRIDGE2 SCREE GLADE'.split()]
HO = {k: V(k.upper()) for k in ('marta', 'tihon', 'asya', 'gordey')}; FOLD, HERBS = R4('FOLD'), R4('HERBS')
TR = [smooth(t) for t in [[(-354, 26), (-362, 34), (-369, 36)], [(-250, 24), (-256, 0), (-262, -19)], [(-292, 14), (-298, 20), (-304, 21.5)], [(-313, -32), (-317, -25), (-322, -25), (-331, -26.6)], [(-322, -56), (-345, -52), (-358, -28), (-352, -4), (-338, 6)], [(-318, 97), (-312, 88), (-306, 82)], [(-260, -12), (-255, -6)], [(-240, 30), (-245, 0), (-248, -30), (-268, -44), (-292, -54), (-318, -53)]]]
allp = np.stack([X.ravel(), Z.ravel()], -1)
def dist(P): return cKDTree(P).query(allp, workers=2)[0].reshape(X.shape)
def d_rect(x, z, w, h): return np.hypot(np.maximum(np.maximum(x - X, X - x - w), 0), np.maximum(np.maximum(z - Z, Z - z - h), 0))
d_road = np.minimum.reduce([dist(r) for r in roads]); d_trail = np.minimum.reduce([dist(t) for t in TR]); d_riv = dist(rd)
lw = noise(7, 5) * 1.3 + noise(2.5, 6) * .35 # изрезанный берег
isl = np.hypot((X - ISL[0]) / 1.2, Z - ISL[1]) + noise(3, 7) * .3
qx, qz = (X - LAKE[0]) / LR[0], (Z - LAKE[1]) / LR[1]; q = np.hypot(qx, qz)
d_lake = (q - 1) * (LR[0] * LR[1]) / np.maximum(1e-6, np.hypot(qx * LR[1], qz * LR[0]) / np.maximum(q, 1e-6)) + lw * ss(3, 9, np.hypot(X - PIER[0], Z - PIER[1] - 3)) # <0 вода
d_wat = np.minimum(d_lake, d_riv - 5.4) # до воды
WEST = pts(block('WEST')); from PIL import ImageDraw
m = Image.new('L', (nx, nz)); ImageDraw.Draw(m).polygon([((x - OX) / C, (z - OZ) / C) for x, z in WEST], fill=1); inside = np.array(m) > 0
walk = inside | ((X > -157) & (X < 157) & (Z > -137) & (Z < 117)); d_out = nd.distance_transform_edt(~walk) * C; d_in = nd.distance_transform_edt(walk) * C
t = ss(-148, -164, X) # 0 старое, 1 новое
# ---------- высота ----------
n22, n8, n4 = noise(18, 1), noise(7, 2), noise(3.5, 3)
flat = np.minimum.reduce([d_rect(h[0] - 5, h[1] - 5, 10, 13) for h in HO.values()] + [d_rect(-308, 0, 40, 8), d_rect(*FOLD) + 1, d_rect(*HERBS), np.maximum(np.hypot(X - GLADE[0], Z - GLADE[1]) - 9, 0) * .8])
H = (n22 * 1.1 + n8 * .3) * ss(0, 13, flat) + .5
def hill(x, z, h, a, b): return h * np.exp(-((X - x) / a) ** 2 - ((Z - z) / b) ** 2)
for h in [(-240, -34, 3.0, 6, 9), (-347, -58, 5, 14, 10), (-374, -20, 5, 10, 16), (-332, 22, 2.2, 9, 6), (-292, -30, 3.6, 9, 9), (-372, 66, 4, 12, 12), (-284, 108, 3.5, 16, 7)]: H += hill(*h) * ss(1, 9, flat)
H = mix(H, nd.gaussian_filter(H, 5 / C), ss(9, 2, np.minimum(d_road, d_trail + 1)))
rim = (30 * ss(0, 52, d_out) + 7 * ss(30, 110, d_out)) * (1 + np.clip(n22, -2, 2) * .14 + np.clip(n8, -2, 2) * .05) * ss(3, 26, np.minimum(d_riv, np.where(X > -232, 99, d_wat + 9))); rim = nd.gaussian_filter(rim, 5 / C) * ss(0, 6, d_out); H += rim
H *= ss(.5, 8, d_wat) * .92 + .08; H = np.where(d_wat < 7, H + .22 * ss(6, 2, d_wat), H)
H -= 1.75 * ss(5.9, 3.0, d_riv) * ss(-3, 3, d_lake); H -= 1.9 * ss(.6, -5.0, d_lake); H = np.where(isl < 13, np.maximum(H, -1.9 + 2.75 * ss(10.5, 5.2, isl) + .25 * ss(5, 0, isl)), H)
hb = np.frombuffer(np.array(Image.open(base + '/height.png')).tobytes(), np.float32).reshape(441, 481).copy()
bx, bz = np.meshgrid(-240 + np.arange(481), -240 + np.arange(441)) if False else np.meshgrid(np.arange(481) - 240, np.arange(441) + OZ) # южный въезд на мост вровень с настилом
bk = (1 - ss(3.0, 7.0, np.abs(bx - 30))) * (1 - ss(83.2, 89, bz)) * (bz > 80); hb = np.where(bk > 0, np.maximum(hb, mix(hb, .05, bk)), hb)
HB = np.hstack([np.repeat(hb[:, :1], PAD, 1), hb]) # узлы 1 м
hx, hz = np.arange(WX + 1) + OX, np.arange(WZ + 1) + OZ; GX, GZ = np.meshgrid(hx, hz)
HN = nd.map_coordinates(H, np.meshgrid((hz - OZ) / C - .5, (hx - OX) / C - .5, indexing='ij'), order=1, mode='nearest')
T1 = ss(-148, -164, GX); HG = HN * T1 + HB * (1 - T1); HG = np.where(T1 == 0, HB, np.round(HG * 128) / 128).astype(np.float32)
rs1 = cKDTree(roads[0]).query(np.stack([GX.ravel(), GZ.ravel()], -1), workers=2)[0].reshape(GX.shape) # дорога по старому лесу: сгладить кочки
wr = ss(5, 2, rs1) * ss(-166, -150, GX) * ss(-90, -98, GX); HG = (HG * (1 - wr) + nd.gaussian_filter(HG, 3) * wr).astype(np.float32); HG = np.where(wr > 0, np.round(HG * 128) / 128, HG).astype(np.float32)
wk = np.zeros(GX.shape, bool); im_ = Image.new('L', (WX + 1, WZ + 1)); ImageDraw.Draw(im_).polygon([(x - OX, z - OZ) for x, z in WEST], fill=1); wk = (np.array(im_) > 0) | ((GX >= -157) & (GX <= 157) & (GZ >= -137) & (GZ <= 117))
do, (iz, ix) = nd.distance_transform_edt(~wk, return_indices=True); vz, vx = GZ - (iz + OZ), GX - (ix + OX); south = nd.gaussian_filter(ss(.35, .75, vz / np.maximum(do, .01)), 3)
nn = lambda sig, seed: (lambda a: a / a.std())(nd.gaussian_filter(np.random.default_rng(seed).standard_normal(GX.shape), sig))
j1, j2, j3 = nn(7, 201), nn(2.2, 202), nn(20, 203); gor = ss(5, 17, cKDTree(rd).query(np.stack([GX.ravel(), GZ.ravel()], -1), workers=2)[0].reshape(GX.shape)); nor = 1 - ss(-100, -122, GZ) * ss(-170, -150, GX)
su, sd = do - 3.4 + np.clip(j1 * 1.1 + j2 * .35, -3, 3.2), do - 1.8 + np.clip(j1 * .8 + j2 * .3, -1.2, 3); am = np.clip(1 + j3 * .16, .7, 1.35)
up_ = (6.4 * ss(0, 1.8, su) + 1.2 * ss(2.2, 6, su) + 6.6 * ss(6.6, 8.8, su) + 1.5 * ss(10, 16, su) + 6 * ss(17 + j1 * 2, 20 + j1 * 2, su) + 4 * ss(26, 70, su)) * am
dn_ = -(4.6 * ss(0, 1.8, sd) + .8 * ss(2, 5, sd) + 5.4 * ss(5.4, 7.6, sd) + 1.2 * ss(8, 13, sd) + 6 * ss(14 + j1 * 1.5, 17 + j1 * 1.5, sd) + 3 * ss(20, 60, sd)) * am
ring = ss(0, 5, do) * gor * nor; HG = (HG * (1 - ring * .92) + (up_ * (1 - south) + dn_ * south) * gor * nor).astype(np.float32); HG = np.where((do > 0) & (ring > 0), np.round(HG * 128) / 128, HG).astype(np.float32)
Image.fromarray(np.frombuffer(HG.tobytes(), np.uint8).reshape(WZ + 1, WX + 1, 4), 'RGBA').save(out + '/height.png')
def hat(x, z): return float(nd.map_coordinates(HG, [[z - OZ], [x - OX]], order=1, mode='nearest')[0])
HF = nd.zoom(HG[:-1, :-1], 2, order=1); gz, gx = np.gradient(HF, C); slope = nd.gaussian_filter(np.hypot(gx, gz), 1)
# ---------- маски ----------
jag = noise(1.1, 31) * .3 + noise(.5, 32) * .16
w_road = ss(2.05, 1.2, d_road + jag) * ss(-.2, 1.2, d_riv - 5.4 + 9 * (np.abs(X - BR[0]) > 3)); w_trail = ss(1.1, .4, d_trail + jag * .8) * .8
plaza = np.maximum(ss(7, 4.5, np.hypot((X + 291) / 1.6, Z - 5) + jag * 2), ss(4.6, 3, np.hypot(X - PIER[0], Z - PIER[1] + 1) + jag))
yard = np.maximum.reduce([ss(6, 0, d_rect(h[0] - 5, h[1] - 2, 10, 9) + noise(3, 41) * 1.6) for h in HO.values()] + [ss(3, 0, d_rect(*FOLD) + jag * 2)])
worn = np.maximum.reduce([ss(3.4, .5, np.hypot(X - p[0], Z - p[1]) + noise(1.6, 43) * .7) for p in [h + (0, 4.6) for h in HO.values()] + [(-333, -27), (-345, -27), GLADE]])
w_gar = ss(.75, .25, d_rect(*HERBS) + jag * .7); w_bank = ss(1.7, .3, d_wat + jag * 1.3); w_bank = np.where(isl < 9, ss(7.4, 6.3, isl) * ss(5.0, 5.8, isl), w_bank)
islg = ss(6.0, 5.0, isl); w_rock = ss(.85, 1.35, slope); ringF = nd.zoom((do * nor)[:-1, :-1], 2, order=1); rkO = w_rock * ss(0, 2, ringF); dirt = np.maximum.reduce([w_road, w_trail, plaza * .85, worn * .75]) * (1 - ss(.6, -.4, d_wat))
g = noise(16, 61, 1.6) * .75 + noise(6, 62, 2) * .4
green = ss(-.6, .5, g + ss(34, 8, d_wat) * 1.5 - .7 * ss(40, 14, np.hypot(X - GLADE[0], Z - GLADE[1])) + ss(-20, 60, Z) * .5 - rim * .03 + .2); green = np.maximum(green, islg); green *= 1 - yard * .8
def c(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
def lay(col, h, w): return col * (1 - w[..., None]) + c(h) * w[..., None]
v1, v2, v3 = noise(11, 71, 2.2), noise(3.2, 72, 2.6), noise(26, 73, 1.4); rut = np.exp(-((d_road + jag * .4 - .72) / .2) ** 2) * ss(2.2, 1.2, d_road) * w_road
def road_paint(col): col = lay(col, 'c09a68', dirt); col = lay(col, 'd8b688', dirt * ss(-.2, 1.2, v2 + .3) * .8); col = lay(col, 'c0966a', worn * .5 * t); col = lay(col, '94683f', rut * .55); return lay(col, 'b9a058', np.exp(-(d_road / .3) ** 2) * ss(-.4, .8, v2) * .5 * (w_road > .5))
col = np.ones(X.shape + (3,)) * c('d6ad52'); col = lay(col, 'e2bf66', ss(.2, 1.4, v3)); col = lay(col, 'c9974a', ss(.3, 1.6, -v3) * .8)
col = lay(col, 'cf9550', ss(2, 14, rim) * .6); col = lay(col, 'd29a50', np.clip(H / 9, 0, 1) * .45)
col = lay(col, 'a3a04a', green * .9); col = lay(col, '87954a', green * ss(.1, 1.3, v1 + .2) * .8); col = lay(col, 'b9b45a', green * ss(.4, 1.6, -v1) * .7); col = lay(col, 'dfba66', yard * .8)
col = lay(col, 'b9934c', yard * ss(.2, 1.5, v1 * .6 + v2 * .7) * .6); col = lay(col, '99703c', ss(.5, 1.7, v2 * .8 + v1 * .5) * .42 * (1 - green)); col = lay(col, 'ecc873', ss(.8, 2, -v2 + v1 * .3) * .4 * (1 - green))
ob = lambda n, k: np.asarray(Image.open(base + '/' + n)).astype(float) / 255
def widen(a, f): return np.concatenate([np.repeat(a[:, :1], PAD * f, 1), a], 1)
colB = widen(ob('ground_color.png', 4), 4)[..., :3]; low = nd.zoom(t, 2, order=1)[..., None]
col = road_paint(col); col = lay(col, '8a5a36', w_gar * .95); col = lay(col, 'c9ac78', w_bank * .92); col = lay(col, '7d6a4c', ss(.2, -.8, d_wat) * (1 - ss(7, 6, isl))); col = lay(col, 'b9582f', w_rock * .9)
ao = np.maximum.reduce([ss(1.6, 0, d_rect(h[0] - 3, h[1] - 3, 6, 6)) for h in HO.values()]); col *= (1 - ao * .22)[..., None]; col *= (1 + np.clip(v2, -2, 2) * .025)[..., None]
up = lambda a: nd.zoom(a, (2, 2) + (1,) * (a.ndim - 2), order=1)
dU, wU = up(np.minimum(dirt, w_road)), up(ss(.2, 1.2, v2 + .3)); oldc = colB.copy(); oldc = oldc * (1 - dU[..., None]) + c('c09a68') * dU[..., None]; k_ = dU * up(ss(-.2, 1.2, v2 + .3) * .8); oldc = oldc * (1 - k_[..., None]) + c('d8b688') * k_[..., None]; k_ = up(rut * .55); oldc = oldc * (1 - k_[..., None]) + c('94683f') * k_[..., None]
tp = up(ss(2, 9, ringF) * .75 * (1 - rkO)); oldc = oldc * (1 - tp[..., None]) + c('c8874c') * tp[..., None]; rk2 = up(rkO * .9); oldc = oldc * (1 - rk2[..., None]) + c('b9582f') * rk2[..., None]; colF = np.clip(up(col), 0, 1) * low + oldc * (1 - low); Image.fromarray((np.clip(colF, 0, 1) * 255 + .5).astype(np.uint8)).save(out + '/ground_color.png')
straw = np.clip(1 - green * 1.15, 0, 1); wet = np.maximum(ss(.4, -.5, d_wat + jag * .5) * (1 - ss(7.2, 6.4, isl)), 0); dirt = dirt * (isl > 9); bare = np.clip(np.maximum.reduce([dirt, w_gar, w_bank * .8]), 0, 1)
def join(n, chs, oldfix): # новое слева, старое справа, дорога поверх старого
    o = widen(ob(n, 2), 2); f = np.stack(chs, -1); o = oldfix(o); r = f * t[..., None] + o * (1 - t[..., None]); Image.fromarray((np.clip(r, 0, 1) * 255 + .5).astype(np.uint8)).save(out + '/' + n); return r
def fx(o): o = o.copy(); o[..., 1] = np.maximum(o[..., 1], w_road); o[..., 2] = np.maximum(o[..., 2], rkO); return o
join('ground_ctl.png', (straw, bare, w_rock, wet), fx)
bld = np.minimum.reduce([d_rect(h[0] - 3.4, h[1] - 3.2, 6.8, 6.8) for h in HO.values()]); land = ss(1.6, 2.4, d_wat + jag); land = np.maximum(land, islg)
free = (1 - np.clip(bare * 1.25, 0, 1)) * (bld > .3) * land * (1 - w_rock) * ss(1.2, .8, slope)
short = free * np.clip(.84 + v2 * .1 - yard * .5, 0, 1); edge = ss(2.4, 3.0, d_road + jag) * ss(1.2, 1.8, d_trail); meadow = ss(38, 26, np.hypot(X - GLADE[0], Z - GLADE[1]))
tall = free * edge * np.clip(ss(-.4, 1.1, noise(5, 81, 1.5) + .4 * noise(1.5, 82)) * .8 + meadow * .6 + ss(5, 3, d_road) * .2 + ss(6, 3, d_wat) * .45, 0, 1) * (1 - yard) * (d_rect(*FOLD) > 0); tall *= np.hypot(X - GLADE[0], Z - GLADE[1]) > 5; tall *= np.hypot(X - ISL[0], Z - ISL[1]) > 2.6
fl = free * edge * ss(.35, 1.4, noise(4, 91, 1.3) + .35 * green + .5 * ss(12, 5, d_wat) + .75 * ss(5.2, 2.8, d_road) + meadow * .5 + .5 * islg) * (1 - yard * .7)
def fv(o): return o * (1 - ss(.15, .6, w_road)[..., None]) * np.where(d_road < 2.7, .45, 1)[..., None] if False else o * ((1 - ss(.1, .5, w_road)) * (1 - ss(.2, .8, rkO)))[..., None]
veg = join('ground_veg.png', [np.round(np.clip(k, 0, 1) * 15) / 15 for k in (short, tall, fl, short * 0)], fv)
vegt = sum(((nd.maximum_filter(veg[..., i], 3)[:880, :nx].reshape(55, 16, nx // 16, 16).max((1, 3)) > .06).astype(int) << i for i in range(4))).ravel().tolist()
kind = np.zeros(X.shape, np.uint8); kind[np.maximum(dirt * (worn < .6), plaza) > .45] = 1; kind[(d_wat < -.7) & (isl > 6.6)] = 2; kind = kind[1::2, 1::2]
kb = widen(np.array(Image.open(base + '/kind.png')), 1); kb = np.where((w_road[1::2, 1::2] > .45) & (kb == 0), 1, kb); Image.fromarray(np.where(t[1::2, 1::2] > .5, kind, kb).astype(np.uint8)).save(out + '/kind.png')
# ================= РАССТАНОВКА =================
at = lambda M_, x, z: M_[min(nz - 1, max(0, int((z - OZ) / C))), min(nx - 1, max(0, int((x - OX) / C)))]
drop = lambda x, z: x < -149 or (at(ringF, x, z) > 1 and at(slope, x, z) > .7) or (x < -94 and at(d_road, x, z) < 3.6) # старый лес за краем и на новой дороге
n0 = sum(len(v) for v in props.values()); props = {k: [a for a in v if not drop(a[0], a[1])] for k, v in props.items()}
obs = [o for o in obs if not (min(o[1], o[3]) < -146 if o[0] == 2 else drop(o[1], o[2]))]; print('убрано старого', n0 - sum(len(v) for v in props.values()))
new = {}; blk = []; fseg = []; cells = {}
def put(n, x, z, yaw=0., sc=1., tilt=0., dy=0.): new.setdefault(n, []).append([round(float(v), 3) for v in (x, z, yaw, sc, tilt, dy)])
def add(x, z, r): cells.setdefault((int(x // 6), int(z // 6)), []).append((x, z, r))
def circ(x, z, r, low=0, tag=''): obs.append([0, round(float(x), 2), round(float(z), 2), r, low, tag]); add(x, z, r)
def box(x, z, a, b, yaw=0., low=0, tag=''): obs.append([1, x, z, a, b, yaw, low, tag]); add(x, z, max(a, b))
def seg(a, b, r=.15, low=0, tag=''): obs.append([2, *[round(float(v), 2) for v in (*a, *b)], r, low, tag])
def fence(P, gaps=(), low=1, name='fence_rail', step=2.0):
    for a, b in zip(P[:-1], P[1:]):
        a = np.array(a, float); b = np.array(b, float); n = max(1, round(np.hypot(*(b - a)) / step)); d = (b - a) / n; ln = np.hypot(*d); run = None
        for i in range(n):
            p, q_ = a + d * i, a + d * (i + 1); m_ = (p + q_) / 2
            if any(np.hypot(m_[0] - g_[0], m_[1] - g_[1]) < g_[2] for g_ in gaps):
                if run is not None: put('fence_post', *p); seg(run, p, .15, low); fseg.append((run, p)); run = None
                continue
            put(name, *m_, -np.arctan2(d[1], d[0]), ln / step, np.arctan2(hat(*q_) - hat(*p), ln))
            if run is None: run = p
        if run is not None: seg(run, b, .15, low); fseg.append((run, b))
    put('fence_post', *P[-1])
def grp(L_):
    for g_ in L_:
        n, x, z, y, r = g_[:5]; put(n, x, z, y, g_[5] if len(g_) > 5 else 1)
        if r: circ(x, z, r, g_[6] if len(g_) > 6 else 0)
for i, (k, h) in enumerate(HO.items()): # домики с палисадниками
    x, z = h; put(['cottage_b', 'hut_fish', 'cottage_a', 'hut_log'][i], x, z); box(x, z + (.3 if i % 2 else 0), 3, 3.3 if i % 2 else 3)
    if k in ('asya', 'marta'): fence([(x - 5, z + 7), (x - 5, z - 2)]); fence([(x + 5, z - 2), (x + 5, z + 7)]); fence([(x - 5, z + 7), (x + 5, z + 7)], gaps=[(x, z + 7, 1.7)])
    if k in ('asya', 'marta'):
        for sx in (-3.2, 3.2): put('flower_bed', x + sx, z + 4.4)
        put('bush_flowers', x - 4.1, z - .5, 0, .9)
fx0, fz0, fw, fh = FOLD; fence([(fx0, fz0), (fx0 + fw, fz0), (fx0 + fw, fz0 + fh), (fx0, fz0 + fh), (fx0, fz0)], gaps=[(fx0 + fw, fz0 + fh / 2, 2.2)]); put('trough', fx0 + 4, fz0 + 2); box(fx0 + 4, fz0 + 2, 1.1, .4); grp([('hay_round', fx0 + 13, fz0 + 2.4, .2, .95), ('hay_loose', fx0 + 10.5, fz0 + 3.5, 1, 0), ('hay_fork', fx0 + 15.4, fz0 + 2.2, .3, .5)])
VL = [(-286.5, 8), (-300, 7), (-275, 11.2), (-308.6, 22.6), (-314.6, -22.5), (-268.6, -18), (PIER[0] - 2.6, PIER[1] - 1), (-243.8, 50), (-236.4, 70.4), (-357, 40)]
for x, z in VL: put('lantern_post', x, z); circ(x, z, .2)
put('bridge', *BR)
for sx in (-2.35, 2.35): seg((BR[0] + sx, BR[1] - 7.6), (BR[0] + sx, BR[1] + 7.6), .16)
grp([('well', -283, 11, 0, .95), ('board_sign', -297.5, 9.2, .2, .45), ('signpost', -245.6, 32, 0, .2), ('signpost', -302.4, -1.6, 0, .2), ('signpost', -97, 39.8, 0, .2), ('signpost', -248.4, 81, 0, .2)])
grp([('barrel', -286.6, 23.4, 0, .38), ('barrel', -286, 22.6, 0, .38), ('crate', -295.2, 22.8, .3, .45), ('baskets', -294.6, 24, -.2, .5), ('old_wheel', -276, 12.4, .4, .45), ('firewood', -309.6, 13.4, 1.57, 1.2), ('barrel', -299.6, 17.4, 0, .38), ('yarn_line', -270.6, -25, .25, 0), ('fish_rack', -311.4, 21.2, .5, .7), ('carving', -364.4, 36.6, .4, .5), ('milk_cans', -319.2, -26.2, .2, .5), ('hay_bale', -320, -36.6, .3, .6), ('hay_bale', -321.6, -37.4, -.4, .6), ('wheelbarrow', -262, -10.6, 2.2, .5), ('beehive', -251.5, -20, .3, .4), ('beehive', -249.4, -19.2, .1, .4), ('beehive', -253.6, -20.6, -.1, .4), ('wagon', -277, .6, 1.8, 1.6), ('hay_stack', -328.6, -38, 0, 1.4),
     ('firewood', -376.5, 27, 1.57, 1.2), ('log', -375.4, 35, .3, 0), ('stump', -364.2, 31.6, 0, .4, 1, 1), ('stump', -363, 28.4, 0, .4, .8, 1), ('plank_pile', -375, 22.4, .2, 1.3), ('bench', -270.6, 24.6, -2.5, .7), ('bench', -312, 86.2, 3.14, .7), ('bench', -325.0, -64.1, .4, .7), ('picnic', -305, 83.4, .3, 0), ('tent', -340, 82, .5, 2.4)])
seg((-376.8, 34.6), (-374, 35.4), .22, 1); put('tree_a', -326, -66.5, .4, 1.8); circ(-326, -66.5, .7)
for x, z in [(-254.5, -14.4), (-254.5, -4.6)]: put('hurdle', x, z) if False else None
spots = np.array([h + (0, 4.6) for h in HO.values()] + [PIER, GLADE, (-333, -27), (-283, 13), (-297.5, 11), (-334, 34.5), (-270, 26.4), (-312, 88), (-254, -2.6), (-326, -63), (-305, 85), BR - (0, 10), BR + (0, 10), SCREE, SCREE + (6, 0), SCREE - (6, 0)], float)
way = np.minimum(d_road, d_trail + .4); fs = np.vstack([np.linspace(a, b, max(2, int(np.hypot(*(np.array(b) - a)) / .5))) for a, b in fseg]); ftree = cKDTree(fs); st = cKDTree(spots)
clear = np.minimum.reduce([d_rect(h[0] - 6, h[1] - 6, 12, 15) for h in HO.values()] + [d_rect(-305, 0, 34, 24), d_rect(*FOLD), d_rect(*HERBS), np.maximum(np.hypot(X - GLADE[0], Z - GLADE[1]) - 17, 0), np.maximum(np.hypot(X - PIER[0], Z - PIER[1]) - 9, 0)])
def near(x, z, r, gap):
    for i in range(int(x // 6) - 1, int(x // 6) + 2):
        for j in range(int(z // 6) - 1, int(z // 6) + 2):
            if any(np.hypot(a - x, b - z) < d + r + gap for a, b, d in cells.get((i, j), ())): return True
    return False
def ok(x, z, r, gap, road=2.6, wat=2.2): return not (at(way, x, z) < road + r or at(d_wat, x, z) < wat or at(slope, x, z) > .85 or st.query((x, z))[0] < 2.6 + r or ftree.query((x, z))[0] < gap + r or near(x, z, r, gap))
ban = np.zeros(X.shape, bool); rb = way < 2.0
for k in range(1, int(7.5 / C)): ban[k:] |= rb[:-k] # высокое не закрывает дорогу от камеры
wood = noise(9, 101, 1.2) + ss(16, 4, d_in) * 1.5 * inside + ss(0, 8, d_out) * 1.8 + 1.1 * ss(24, 8, np.hypot((X + 366), (Z - 60) / 1.4)) + .9 * ss(20, 6, np.abs(Z - 104)); pines = noise(14, 102) + ss(-340, -372, X) * 1.2 + ss(4, 20, rim) * .4 - .2; birch = noise(8, 103) + .5
for t_ in range(34000):
    x, z = rng.uniform(-418, -149), rng.uniform(-132, 158); ins = at(inside, x, z); o_ = at(d_out, x, z)
    if o_ > 46 or (o_ == 0 and not ins) or (ins and (at(clear, x, z) < 3 or at(ban, x, z))) or (not ins and at(slope, x, z) > .7): continue
    if rng.random() > ss(.55, 1.7, at(wood, x, z)) * .95 + .02 or (o_ > 18 and rng.random() < .5): continue
    if at(isl, x, z) < 11 or not ok(x, z, .4, 2.5 if ins else 1.9, 2.6, 2.6): continue
    pn, bi = at(pines, x, z), at(birch, x, z); u = rng.random()
    n = 'pine' if pn > .9 + rng.normal(0, .3) else ('birch' if bi > 1.0 + rng.normal(0, .25) else ('tree_autumn' if u < .13 else ['tree_a', 'tree_b', 'tree_c'][int(rng.integers(3))]))
    put(n, x, z, rng.uniform(0, 6.28), rng.uniform(.8, 1.2)); add(x, z, .4)
    if o_ < 4: obs.append([0, round(x, 2), round(z, 2), .36, 0, ''])
for x0, z0, n0_, k0, r0 in [(-252, 24, 'birch', 5, 6), (-342, 34, 'birch', 7, 6), (-300, -34, 'birch', 7, 7), (-278, 88, 'birch', 6, 7), (-337, 70, 'tree_b', 3, 5), (-258, 72, 'tree_autumn', 3, 5), (-332, 16, 'tree_c', 3, 4), (-282, -22, 'tree_autumn', 3, 5), (-306, -28, 'tree_a', 2, 5)]:
    for t_ in range(k0 * 14):
        if k0 <= 0: break
        x, z = rng.normal(x0, r0 / 1.6), rng.normal(z0, r0 / 1.6)
        if at(ban, x, z) or not at(inside, x, z) or not ok(x, z, .35, 2.5): continue
        put(n0_, x, z, rng.uniform(0, 6.28), rng.uniform(.85, 1.2)); circ(x, z, .34); k0 -= 1
for n, x, z, y, s_ in [('tree_b', ISL[0] - 2.6, ISL[1] - 2.8, .4, 1.15), ('birch', ISL[0] + 3.2, ISL[1] - 2.2, 1, 1), ('bush_flowers', ISL[0] - 3.8, ISL[1] + .8, 0, .9), ('rock_b', ISL[0] + 4.6, ISL[1] + 1, 1, .8), ('bush_flowers', ISL[0] + 1.6, ISL[1] - 4, 0, .85)]: put(n, x, z, y, s_); circ(x, z, .4)
tn = noise(4, 111)
def scatter(names, tries, prob, r, low, sc, road=2.8, gap=2.5, blockit=True, wat=2.0):
    for t_ in range(tries):
        x, z = rng.uniform(-392, -150), rng.uniform(-92, 118)
        if at(d_out, x, z) > 6 or rng.random() > prob(x, z) or at(clear, x, z) < 1.5 or at(isl, x, z) < 9: continue
        if blockit and not ok(x, z, r, gap, road): continue
        if not blockit and (at(way, x, z) < road or at(d_wat, x, z) < wat or at(slope, x, z) > 1 or near(x, z, .3, .1)): continue
        put(names[int(rng.integers(len(names)))], x, z, rng.uniform(0, 6.28), rng.uniform(*sc))
        if blockit: circ(x, z, r, low)
scatter(['rock_a', 'rock_b', 'rock_c'], 3400, lambda x, z: .06 + .2 * ss(8, 3, at(d_wat, x, z)), .75, 0, (.6, 1.2)); scatter(['bush', 'bush', 'bush_flowers'], 4200, lambda x, z: .10 + .25 * ss(.2, 1.2, at(wood, x, z)), .6, 0, (.75, 1.25))
scatter(['stump', 'log'], 1100, lambda x, z: .04 + .1 * ss(.3, 1.2, at(wood, x, z)), 1.3, 1, (.8, 1)); scatter(['tall_grass'], 7000, lambda x, z: .10 + .3 * ss(.3, 1.3, at(tn, x, z)), .3, 0, (.9, 1.7), 2.3, 0, False); scatter(['flowers_a', 'flowers_b'], 4600, lambda x, z: .11 * at(green, x, z) + .05, .3, 0, (.8, 1.3), 2.3, 0, False)
for t_ in range(9000): # камыш у воды
    x, z = rng.uniform(-342, -148), rng.uniform(20, 86); d = at(d_wat, x, z)
    if -.5 < d < .75 and rng.random() < .4 and at(noise_r := tn, x, z) > -.5 and np.hypot(x - PIER[0], z - PIER[1]) > 6 and abs(x - BR[0]) > 4.5 and at(way, x, z) > 2.4 and np.hypot(x + 306, z - 82) > 5: put('reeds', x, z, rng.uniform(0, 6.28), rng.uniform(.8, 1.25))
for a in np.linspace(0, 6.28, 26):
    if rng.random() < .55 and not .9 < a < 2.2: put('reeds', ISL[0] + np.cos(a) * 8.0, ISL[1] + np.sin(a) * 6.8, a, rng.uniform(.8, 1.1))
# вода непроходима: река отрезками, берег озера ломаной, островок отдельно
rs = [p for p in rd[::6] if p[0] < -140]
for a, b in zip(rs[:-1], rs[1:]):
    if at(d_lake, *((a + b) / 2)) > -2 and (max(a[0], b[0]) < BR[0] - 6.6 or min(a[0], b[0]) > BR[0] + 6.6): seg(a, b, 4.6)
i0 = [i for i, a in enumerate(rd) if a[0] < BR[0] - 6.6][-1]; i1 = [i for i, a in enumerate(rd) if a[0] > BR[0] + 6.6][0]
seg(rd[i0 - 14], rd[i0], 4.6); seg(rd[i1], rd[i1 + 14], 4.6)
shore = []
for a in np.linspace(0, 2 * np.pi, 73):
    d_ = np.array([np.cos(a) * LR[0], np.sin(a) * LR[1]]); ks = np.linspace(.6, 1.3, 141); v_ = [at(d_lake, *(LAKE + d_ * k)) for k in ks]; k = ks[next((i for i, v in enumerate(v_) if v > 0), 60)]; shore.append(LAKE + d_ * (k - 4.2 / np.hypot(*d_)))
for a, b in zip(shore[:-1], shore[1:]):
    a, b = a.copy(), b.copy(); L_, R_ = PIER[0] - 5.4, PIER[0] + 5.4 # у причала вода расступается: проход на доски
    if max(a[1], b[1]) < LAKE[1] and max(a[0], b[0]) > L_ and min(a[0], b[0]) < R_:
        if min(a[0], b[0]) >= L_ and max(a[0], b[0]) <= R_: continue
        for q in (a, b):
            if L_ < q[0] < R_: q[0] = L_ if (a + b)[0] / 2 < PIER[0] else R_
    seg(a, b, 3.6, 0, 'lake')
for sx in (-1, 1): seg(PIER + (sx * 1.65, 2.2), PIER + (sx * 1.65, 11.2), .4, 1, 'lake')
seg(PIER + (-1.6, 11.3), PIER + (1.6, 11.3), .45, 1, 'lake')
obs2 = [o for o in obs if o[0] == 0 and at(d_road, o[1], o[2]) < 1.6 + o[3] and o[1] < -94]; print('на дороге', obs2[:8])
dg, sg = do * nor * gor, south; k_ = 0; lastp = []
cand = np.argwhere((do > 4.2) & (do < 5.6) & (nor > .9) & (gor > .95) & (south < .25)); cand = cand[np.random.default_rng(77).permutation(len(cand))]
for a, b in cand:
    x, z = GX[a, b], GZ[a, b]
    if abs(x) > 185 and x > 0 or z > 150: continue
    if any((x - u) ** 2 + (z - v) ** 2 < 121 for u, v in lastp): continue
    lastp.append((x, z)); put('cliff_' + 'abc'[k_ % 3], x, z, np.arctan2(-vx[a, b], -vz[a, b]) + rng.normal(0, .2), rng.uniform(.6, .85)); k_ += 1
print('глыб', k_)
for k, v in new.items(): props.setdefault(k, []).extend(v)
_t = lambda x, z: -156 < x < -136 and 49 < z < 56 # у завала деревья не заслоняют работу
props['birch'] = [a for a in props['birch'] if not _t(a[0], a[1])]; obs = [o for o in obs if not (_t(o[1], o[2]) and o[0] == 0)]
W.update(props=props, obs=obs, river=[[round(float(v), 2) for v in p] for p in river], lake=[*map(float, LAKE), *map(float, LR)], shore=[[round(float(v), 2) for v in p + (p - LAKE) / np.hypot(*(p - LAKE)) * 5.2] for p in shore], veg=vegt, vegw=nx // 16, lamps=W['lamps'] + VL)
json.dump(W, open(out + '/../../../data/world.json', 'w'), separators=(',', ':')); print({k: len(v) for k, v in new.items()}, 'obs', len(obs), HG.min(), HG.max(), 'veg', len(vegt), nx // 16)
prev = (np.clip(colF[::4, ::4], 0, 1) * 255).astype(np.uint8); wet_ = (d_wat[::2, ::2] < -.4) & (isl[::2, ::2] > 6.6) & (X[::2, ::2] < -150); prev[wet_] = (110, 150, 165); sh = np.clip(1 + (HF[::2, ::2] - np.roll(HF[::2, ::2], 1, 1)) * .5, .6, 1.3); im = Image.fromarray(np.clip(prev * sh[..., None], 0, 255).astype(np.uint8)); dr = ImageDraw.Draw(im)
for n, v in props.items():
    for a in v: x, z = a[0] - OX, a[1] - OZ; r = 1.4 if n in ('pine', 'birch', 'tree_a', 'tree_b', 'tree_c', 'tree_autumn') else .7; dr.ellipse((x - r, z - r, x + r, z + r), fill={'pine': (60, 85, 50), 'birch': (200, 190, 90)}.get(n, (110, 110, 50) if r > 1 else (150, 90, 60)))
dr.line([tuple(p - (OX, OZ)) for p in np.vstack([WEST, WEST[:1]])], fill=(255, 0, 0)); im.crop((0, 60, 400, 440)).resize((1200, 1140)).save('/tmp/n/west.png')
