"""Grows hairstyles over the scanned head as strips of hair ("cards") and thin tubes.
blender -b --factory-startup -P hair.py -- <folder with the arrays from heads.py>
Writes hair_<style>_<pos|nrm|uv|col|idx>.bin, a _far set with fewer strips, and strands.png."""
import bpy, sys, json, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
d = sys.argv[-1]; A = lambda n, t='<f4', w=3: np.fromfile(f'{d}/{n}.bin', t).reshape(-1, w)
P = np.maximum(0, 0) + (A('mid_pos_man') + A('mid_pos_woman')) / 2; T = A('mid_idx', '<i4'); AX = -.03
bvh = BVHTree.FromPolygons([Vector(p) for p in P], [t[::-1].tolist() for t in T])
HL = np.array([[0, .030], [22, .033], [38, .050], [56, .082], [68, .098], [74, .140], [84, .138], [90, .092], [112, .090], [124, .130], [138, .185], [180, .205]]).T
ang = lambda p: np.degrees(np.arctan2(abs(p[0]), -(p[2] - AX)))
inside = lambda p: np.interp(ang(p), *HL) + p[1]
nz = lambda v: v / (np.linalg.norm(v) + 1e-9)
tri = P[T]; fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(fn, axis=1) / 2; C = tri.mean(1); fn /= (2 * area[:, None] + 1e-12); fn *= np.sign((fn * (C - np.array([0, -.09, -.04]))).sum(1))[:, None]
scalp = np.array([inside(c) > .002 and not (abs(c[0]) > .079 and c[1] < -.085 and c[2] > -.09 and c[2] < 0) for c in C])

def roots(n, rng, where=lambda p: True):
    ok = np.where(scalp)[0]; ok = ok[[where(C[i]) for i in ok]]; w = area[ok] / area[ok].sum(); f = rng.choice(ok, n, p=w); a = rng.random((n, 2)); s = np.sqrt(a[:, 0:1]); q = tri[f, 0] * (1 - s) + tri[f, 1] * s * (1 - a[:, 1:]) + tri[f, 2] * s * a[:, 1:]; return q, fn[f]

def out_of_head(p, gap):
    q, n, _, dist = bvh.find_nearest(Vector(p)); q = np.array(q); n = np.array(n); m = np.array([0, -.10, -.045]) if q[1] > -.17 else np.array([0, q[1] + .01, -.035]); n = n * (np.sign(n @ (q - m)) or 1)
    if q[1] < -.262: # below the neck: round it, over the shoulders
        r = np.array([p[0], 0, p[2] + .005]); l = np.linalg.norm(r); want = .070 + max(0, -.262 - p[1]) * .62; return (p + r / l * (want - l) if l < want else p), nz(r)
    s = (p - q) @ n
    return (q + n * gap if s < gap and dist < .05 else p), n

class Hair:
    def __init__(s): s.v = []; s.n = []; s.u = []; s.c = []; s.t = []; s.k = 0
    def ribbon(s, pts, nrm, w0, w1, col, rng, tip=1.0, far=1.0):
        m = len(pts); shade = rng.random(); flip = rng.random() < .5; at = s.k; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); L /= L[-1]
        for i in range(m):
            t = nz(pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]); side = nz(np.cross(t, nrm[i])); w = (w0 + (w1 - w0) * L[i]) * far / 2
            for e in (-1, 1): s.v.append(pts[i] + side * w * e); s.n.append(nz(nrm[i] + side * e * .35)); s.u.append(((col + (.03 + .94 * ((e + 1) / 2 if flip else (1 - e) / 2))) / 4, L[i] * tip)); s.c.append((shade, L[i], 0, 1)); s.k += 1
            if i: b = at + i * 2; s.t += [(b - 2, b - 1, b), (b - 1, b + 1, b)]
    def tube(s, pts, r0, r1, rng, sides=6):
        m = len(pts); shade = rng.random(); at = s.k; ref = np.array([1., 0, .2])
        for i in range(m):
            t = nz(pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]); a = nz(np.cross(t, ref)); b = np.cross(t, a); f = i / (m - 1); r = (r0 + (r1 - r0) * f) * (1 if i < m - 1 else .15)
            for j in range(sides + 1):
                o = a * np.cos(j / sides * 2 * np.pi) + b * np.sin(j / sides * 2 * np.pi); s.v.append(pts[i] + o * r); s.n.append(o); s.u.append(((.15 + .7 * j / sides) / 4, f * .7)); s.c.append((shade, .3 + .7 * f, 1, 1)); s.k += 1
                if i and j < sides: q = at + i * (sides + 1) + j; s.t += [(q - sides - 1, q, q - sides), (q - sides, q, q + 1)]
    def save(s, n):
        for k, a, t in (('pos', s.v, '<f4'), ('nrm', s.n, '<f4'), ('uv', s.u, '<f4'), ('col', s.c, '<f4'), ('idx', s.t, '<i4')): np.array(a).astype(t).tofile(f'{d}/hair_{n}_{k}.bin')

def grow(r, n, L, seg, comb, rng, lift=.35, grav=.0, stiff=.35, gap=.004, curl=0, wave=.03):
    tn = lambda v, n_: nz(v - n_ * (v @ n_)); g = nz(tn(comb(r), n) + n * lift + rng.normal(0, .10, 3)); p = r - n * .001; pts = [p]; nr = [n]; st = L / seg
    for i in range(seg):
        want = comb(p); q, n2 = out_of_head(p, 0); aim = nz(tn(want, n2) * (1 - grav) + np.array([0, -1, 0]) * grav + rng.normal(0, .05, 3)); g = nz(g * (1 - stiff) + aim * stiff); p = p + g * st; p, n2 = out_of_head(p, gap * min(1, (i + 1) / 2)); pts.append(p); nr.append(n2)
    pts = np.array(pts); nr = np.array(nr)
    if curl:
        k = 3; m = seg * k; x = np.linspace(0, seg, m + 1); pts = np.stack([np.interp(x, range(seg + 1), pts[:, a]) for a in range(3)], 1); nr = np.stack([np.interp(x, range(seg + 1), nr[:, a]) for a in range(3)], 1); ph = rng.random() * 7
        dirn = nz(pts[-1] - pts[0]); a = nz(np.cross(dirn, [.3, .1, 1])); b = np.cross(dirn, a); f = np.linspace(0, 1, m + 1); th = ph + f * L / wave * 2 * np.pi; am = curl * np.minimum(1, f * 4); pts = pts + (np.outer(np.cos(th) * am, a) + np.outer(np.sin(th) * am, b))
        pts = np.array([out_of_head(q, .002)[0] if i else q for i, q in enumerate(pts)])
    return pts, nr

W = np.array([0., -.004, .032]); down = np.array([0, -1., 0]); back = np.array([0, 0, 1.]); fwd = -back; X = np.array([1., 0, 0])
crown = lambda p: nz(p - W) + down * .15
forward = lambda p: nz(np.array([p[0] * 2, 0, -1.])) if p[1] > -.055 else down + fwd * .25
def part(at):
    return lambda p: (X * (1 if p[0] > at else -1) * 1.0 + down * .5 + back * .25) if p[1] > -.06 else down + back * .12
slick = lambda p: back + down * (.15 if p[1] > -.05 else .55)
top = lambda y: (lambda p: p[1] > y)
def cards(h, n, rng, L, seg, comb, w=(.013, .006), where=lambda p: True, cols=(0, 1, 1, 2), **k):
    q, m = roots(n, rng, where)
    for a, b in zip(q, m): l = (L(a) if callable(L) else L) * rng.uniform(.75, 1.12); p, nr = grow(a, b, l, seg, comb, rng, **k); h.ribbon(p, nr, w[0], w[1], int(rng.choice(cols)), rng, far=h.wide)
TIE = np.array([0, -.062, .083])
def tied(h, n, rng):
    to = lambda p: nz(TIE - p); q, m = roots(n, rng)
    for a, b in zip(q, m): L = np.linalg.norm(TIE - a) * 1.22; p, nr = grow(a, b, L, 9, to, rng, lift=.12, stiff=.6, gap=.0035 + rng.random() * .004); h.ribbon(p, nr, .014, .008, int(rng.choice((0, 0, 1))), rng, tip=.6, far=h.wide)
    a = np.linspace(0, 2 * np.pi, 13); h.tube(np.stack([np.cos(a) * .013, np.sin(a) * .013, np.zeros(13)], 1) + TIE + [0, 0, .006], .0045, .0045, rng)
def tail(h, n, L, rng, spread=.02, curl=0):
    for i in range(n):
        o = rng.normal(0, 1, 3) * [.007, .007, .003]; f = np.linspace(0, 1, 11)[:, None]; e = rng.normal(0, 1, 3) * spread * [1, .3, .7]; l = L * rng.uniform(.8, 1.05); p = TIE + o + [0, 0, .006] + f * [0, .008, 0] + np.array([0, 0, 1.]) * (.045 * np.sin(np.minimum(1, f * 2.2) * np.pi / 2) - .03 * f) + down * l * f ** 1.35 + e * f
        if curl: th = f[:, 0] * L / .035 * 6.28 + rng.random() * 7; p[:, 0] += np.cos(th) * curl * f[:, 0]; p[:, 2] += np.sin(th) * curl * f[:, 0]
        nr = np.tile(nz(o * [1, 1, 0] + [0, 0, .006]), (11, 1)); h.ribbon(p, nr, .016, .008, int(rng.choice((0, 1, 1))), rng, far=h.wide)
STY = {}
def style(f): STY[f.__name__] = f; return f
@style
def crop(h, k, r): cards(h, int(900 * k), r, .019, 3, crown, (.011, .005), lift=.55, stiff=.3, gap=.003)
@style
def short(h, k, r): cards(h, int(950 * k), r, lambda p: .040 if p[1] > -.06 else .026, 5, crown, (.012, .005), lift=.75, stiff=.33, gap=.004)
@style
def fade(h, k, r): cards(h, int(620 * k), r, .032, 4, forward, (.011, .004), top(-.052), lift=1.15, stiff=.22, gap=.004)
@style
def curlytop(h, k, r): cards(h, int(560 * k), r, .045, 4, crown, (.010, .007), top(-.055), cols=(3, 3, 1), lift=1.2, stiff=.2, gap=.005, curl=.0050, wave=.021)
@style
def sidepart(h, k, r): cards(h, int(850 * k), r, lambda p: .075 if p[1] > -.06 else .028, 7, part(-.030), (.014, .006), lift=.6, stiff=.34, gap=.005)
@style
def slickback(h, k, r): cards(h, int(850 * k), r, lambda p: .085 if p[1] > -.05 else .05, 8, slick, (.014, .006), lift=.55, stiff=.45, gap=.005)
@style
def mohawk(h, k, r): cards(h, int(420 * k), r, .062, 4, lambda p: nz(p - [0, -.09, -.03]) + back * .25, (.013, .003), lambda p: abs(p[0]) < .020 and (p[1] > -.10 or p[2] > .02), lift=3, stiff=.1, gap=.004)
@style
def bob(h, k, r): cards(h, int(900 * k), r, lambda p: .215 + p[1] * .55, 11, part(-.018), (.016, .010), grav=.35, lift=.4, stiff=.4, gap=.008)
@style
def long(h, k, r): cards(h, int(950 * k), r, lambda p: .40 + p[1] * .55, 15, part(0.), (.017, .008), grav=.45, lift=.4, stiff=.4, gap=.008)
@style
def longcurly(h, k, r): cards(h, int(820 * k), r, lambda p: .34 + p[1] * .45, 11, part(.012), (.013, .008), cols=(3, 3, 1), grav=.5, lift=.6, stiff=.36, gap=.012, curl=.0075, wave=.036)
@style
def afro(h, k, r): cards(h, int(1000 * k), r, .075, 4, lambda p: nz(p - [0, -.095, -.02]), (.013, .012), cols=(3, 3, 3, 1), lift=5, stiff=.05, gap=.005, curl=.005, wave=.018)
@style
def ponytail(h, k, r): tied(h, int(700 * k), r); tail(h, int(90 * k), .24, r)
@style
def bun(h, k, r):
    tied(h, int(700 * k), r); c = TIE + [0, .006, .026]
    for i in range(int(110 * k)):
        a = nz(r.normal(0, 1, 3)); b = nz(np.cross(a, r.normal(0, 1, 3))); t = np.linspace(0, 2.6, 8); R = .029 + r.random() * .004; p = np.array([(a * np.cos(x) + b * np.sin(x)) * R for x in t]); h.ribbon(p * [1, .92, .85] + c, p / R, .013, .009, int(r.choice((0, 0, 1))), r, tip=.7, far=h.wide)
@style
def braid(h, k, r):
    tied(h, int(700 * k), r); n = 60; f = np.linspace(0, 1, n)
    for s in range(3):
        a = f * 2 * np.pi * 5 + s * 2 * np.pi / 3; g = 1 - .45 * f; c = TIE + np.stack([np.zeros(n), .006 - .27 * f ** 1.2, .010 + .030 * np.sin(np.minimum(1, f * 4) * np.pi / 2) - .024 * f], 1); h.tube(c + np.stack([np.sin(a) * .0125 * g, np.zeros(n), np.sin(2 * a) * .0065 * g], 1), .0095, .0055, r, 7)
    q = TIE + [0, -.262, .016]
    for i in range(14): f_ = np.linspace(0, 1, 5)[:, None]; h.ribbon(q + f_ * (down * .045 + r.normal(0, .006, 3)), np.tile(nz(r.normal(0, 1, 3)), (5, 1)), .010, .004, 1, r, far=h.wide)
@style
def dreads(h, k, r):
    q, m = roots(int(130), r)
    for a, b in zip(q, m): p, _ = grow(a, b, (.24 + a[1] * .4) * r.uniform(.8, 1.1), 10, part(.01), r, lift=.30, grav=.62, stiff=.42, gap=.009); h.tube(p, .0052, .0036, r, 6 if h.wide == 1 else 4)
@style
def beard(h, k, r):
    line = lambda p: np.interp(ang(p), [0, 14, 20, 34, 60, 74, 82, 100], [-.158, -.160, -.176, -.186, -.172, -.140, -.140, -.30]); ok = np.array([ang(c) < 80 and c[1] < line(c) - .002 and c[1] > -.245 and not (abs(c[0]) < .030 and -.196 < c[1] < -.170) and c[2] < -.05 for c in C]); f = r.choice(np.where(ok)[0], int(900 * k), p=area[ok] / area[ok].sum())
    for i in f: a = r.dirichlet([1, 1, 1]) @ tri[i]; p, nr = grow(a, fn[i], (.030 if a[1] < -.195 else .016) * r.uniform(.7, 1.15), 4, lambda p: down + fwd * .25 + X * np.sign(p[0]) * .15, r, lift=.75, stiff=.3, gap=.002); h.ribbon(p, nr, .010, .004, int(r.choice((1, 1, 2, 3))), r, far=h.wide)
import os
only = os.environ.get('STYLES', '').split() or list(STY); info = {}   # STYLES: just these
for n in only:
    for far in (0, 1): h = Hair(); h.wide = 1.8 if far else 1; STY[n](h, .3 if far else 1, np.random.default_rng(5)); h.save(n + ('_far' if far else '')); info[n + ('_far' if far else '')] = [len(h.v), len(h.t)]
print('HAIR', info)
# strands: four strips side by side - thick, normal, wispy and curly. Red: how light each hair is, green: cover
w, hh = 1024, 1024; img = np.zeros((hh, w, 2), np.float32); rng = np.random.default_rng(3); y = np.arange(hh); xs = np.arange(w // 4)
for c, (num, curl, thick) in enumerate(((230, 2, 1.7), (120, 4, 1.35), (55, 7, 1.15), (105, 17, 1.35))):
    for i in range(num):
        x = rng.uniform(10, 246); end = hh * (rng.uniform(.55, 1.0) if c else rng.uniform(.72, 1.0)); ph = rng.random() * 7; fr = rng.uniform(1.5, 3) if curl < 10 else rng.uniform(5, 7); cx = np.clip(x + (x - 128) * -.22 * (y / hh) ** 2 + np.sin(y / hh * fr * 6.28 + ph) * curl * rng.uniform(.5, 1.2), 3, 252); wd = thick * np.clip((end - y) / (hh * .25), 0, 1) ** .6; cov = np.clip(wd[:, None] + .5 - np.abs(xs[None] - cx[:, None]), 0, 1); s = rng.uniform(.25, 1); o = img[:, c * 256:(c + 1) * 256]; o[..., 0] = o[..., 0] * (1 - cov) + s * cov; o[..., 1] = np.maximum(o[..., 1], cov)
a = np.ones((hh, w, 4), np.float32); a[..., 0] = np.where(img[..., 1] > 0, img[..., 0], .55); a[..., 1] = img[..., 1]; a[..., 2] = 0; im = bpy.data.images.new('s', w, hh); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(a[::-1].ravel()); im.filepath_raw = f'{d}/strands.png'; im.file_format = 'PNG'
if len(only) == len(STY): im.save()
