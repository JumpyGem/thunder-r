"""The motorbikes and the quad. blender -b -P bikes.py -- "<model>" <out.glb> [picture folder]
A rider's hands are 0.24 m either side, 0.775 up and 0.48 ahead of the seat point in scripts/milsmith.gd; the feet are level with it and the saddle is 0.42 above it."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wagon import *
from coach import spline
import forge
arg = sys.argv[sys.argv.index("--") + 1:]; M = arg[0]; setup()
V = Vector

def loft(st, m, part="hull", n=28, k=5, e=2.4, x=0.0, mirror=False, smooth=55):
    """A smooth solid through slices along the bike. Each slice: (how far forward, height, half width, up, down[, squareness])."""
    st = [tuple(s) + ((e,) if len(s) < 6 else ()) for s in st]; d = [0]; bm = bmesh.new(); rows = []
    for a, b in zip(st, st[1:]): d.append(d[-1] + math.dist(a[:3], b[:3]) + 1e-4)
    fs = [spline(d, [s[i] for s in st]) for i in range(6)]
    for j in range((len(st) - 1) * k + 1):
        i, r = divmod(j, k); t = d[-1] if i >= len(st) - 1 else d[i] + (d[i + 1] - d[i]) * r / k; y, z, w, up, dn, q = (f(t) for f in fs); row = []
        for a in range(n): c, s = cos(2 * pi * a / n), sin(2 * pi * a / n); row.append(bm.verts.new((x + w * math.copysign(abs(c) ** (2 / q), c), y, z + (up if s > 0 else dn) * math.copysign(abs(s) ** (2 / q), s))))
        rows.append(row)
    for A, B in zip(rows, rows[1:]):
        for a in range(n): bm.faces.new((A[a], A[(a + 1) % n], B[(a + 1) % n], B[a]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); forge._done(bm, m, part, (0, 0, 0), (0, 0, 0), mirror, smooth)

def ahead(objs, x, z):
    """How far forward the bodywork reaches at a point, seen from the front."""
    from mathutils.bvhtree import BVHTree
    best = None
    for o in objs:
        h = BVHTree.FromPolygons([v.co[:] for v in o.data.vertices], [f.vertices[:] for f in o.data.polygons]).ray_cast(V((x, 4, z)), V((0, -1, 0)))[0]
        if h and (best is None or h.y > best): best = h.y
    return best if best is not None else 0
def shellp(q, X, holes=(), m="paint", t=.006, r=.03, mirror=True, off=0.0, bev=.0025, net=10):
    """A thin curved side panel, drawn from the side. X(y, z) is how far out it stands."""
    us = [p[0] for p in q]; vs = [p[1] for p in q]; g = lambda a, b: [a + (b - a) * i / net for i in range(1, net)]
    return plate(steps(q, r, .05), [steps(h, .015, .05) for h in holes], t=t, bev=bev, f=lambda u, v, w: (X(u, v) + off + w, u, v), cuts=[('u', g(min(us), max(us))), ('v', g(min(vs), max(vs)))], m=m, r=0, mirror=mirror, smooth=50)

def fender(c, r, a0, a1, w, m="paint", drop=.03, t=.004, k=26):
    """A mudguard with a rounded back, following the tyre from one angle to another (0 is ahead, 90 the top)."""
    rows = []; c = c[-2:]
    for i in range(k + 1):
        f = i / k; a = radians(a0 + (a1 - a0) * f); s = .45 + .55 * min(1, sin(pi * min(max(f, .001), .999)) * 2.4); rows.append([(w * s * sin(b), c[0] + (r - drop * (1 - cos(b)) * 1.6) * cos(a), c[1] + (r - drop * (1 - cos(b)) * 1.6) * sin(a)) for b in [radians(-85 + 170 * j / 12) for j in range(13)]])
    sheet(rows, t=t, m=m)

def coil(a, b, R0, r, turns, m, mirror=False):
    a, b = V(a), V(b); d = (b - a); q = d.normalized(); u = q.orthogonal().normalized(); v = q.cross(u); n = turns * 14
    tube([a + d * i / n + (u * cos(2 * pi * i / 14) + v * sin(2 * pi * i / 14)) * R0 for i in range(n + 1)], r, m, mirror=mirror, n=2, bend=.001)
def shock(a, b, spring="caliper", R0=.030, mirror=False, body="gloss"):
    a, b = V(a), V(b); rod(a, a.lerp(b, .55), R0 * .62, body, n=16, mirror=mirror); rod(a.lerp(b, .5), b, R0 * .36, "bright", n=12, mirror=mirror); coil(a.lerp(b, .16), a.lerp(b, .86), R0, R0 * .20, 7, spring, mirror)
    for t in (.14, .88): p = a.lerp(b, t); rod(p, p.lerp(b, .035), R0 * 1.25, body, n=18, mirror=mirror)

def bolt(p, s=1, r=.008, m="steel"): lathe([(0, r), (s * r * .9, r), (s * r * 1.1, r * .8), (s * r * 1.1, 0)], p, m, n=6, smooth=20)
def chain(a, ra, b, rb, x, m="steel"):
    """Front sprocket at a, back sprocket at b (each y, z), and the links between."""
    a, b = V(a), V(b); d = b - a; ang = math.atan2(d.y, d.x); k = math.asin((rb - ra) / d.length); P = []
    P += [a + V((cos(t), sin(t))) * ra for t in [ang + pi / 2 + k + (pi - 2 * k) * i / 12 for i in range(13)]]; P += [b + V((cos(t), sin(t))) * rb for t in [ang - pi / 2 - k + (pi + 2 * k) * i / 30 for i in range(31)]]
    L = [0]; Q = P + [P[0]]
    for p, q in zip(Q, Q[1:]): L.append(L[-1] + (q - p).length)
    n = int(L[-1] / .016); i = 0
    for j in range(n):
        t = L[-1] * j / n
        while L[i + 1] < t: i += 1
        q = Q[i].lerp(Q[i + 1], (t - L[i]) / max(L[i + 1] - L[i], 1e-6)); e = Q[i + 1] - Q[i]; box((.013 if j % 2 else .008, .015, .010), (x, q.x, q.y), m, rot=(math.degrees(math.atan2(e.y, e.x)), 0, 0), bev=0)
def sprocket(part, at, r, x, m="steel", teeth=40):
    q = [(r * (1.0 if i % 2 else .94) * cos(pi * i / teeth), r * (1.0 if i % 2 else .94) * sin(pi * i / teeth), 0) for i in range(teeth * 2)]; hs = [[(r * .64 * cos(a) + r * .16 * cos(b), r * .64 * sin(a) + r * .16 * sin(b), 0) for b in [2 * pi * j / 12 for j in range(12)]] for a in [2 * pi * i / 6 for i in range(6)]]
    plate(q, hs, t=.005, bev=.001, f=lambda u, v, w: (at[0] + x + w, at[1] + u, at[2] + v), m=m, part=part, r=0)
def disc(part, at, r, x, m="bright"):
    rr = lambda R0, n=48, cx=0, cy=0: [(cx + R0 * cos(2 * pi * i / n), cy + R0 * sin(2 * pi * i / n), 0) for i in range(n)]; hs = [rr(r * .70, 48)] + [rr(r * .030, 6, r * (.80 + .055 * (i % 3)) * cos(2 * pi * i / 30), r * (.80 + .055 * (i % 3)) * sin(2 * pi * i / 30)) for i in range(30)]
    plate(rr(r), hs, t=.005, bev=.0008, f=lambda u, v, w: (at[0] + x + w, at[1] + u, at[2] + v), m=m, part=part, r=0, seg=1)
    for i in range(6): a = 2 * pi * i / 6; box((.005, r * .46, .016), (at[0] + x, at[1] + r * .52 * cos(a), at[2] + r * .52 * sin(a)), "gloss", part, rot=(math.degrees(a), 0, 0), bev=.001)

def chip(size, at, R0, out, a, b, m, part, yaw=0, bev=0):
    """A block on a tyre. a: round the wheel, b: tilt over the shoulder, both in degrees; R0: radius of the shoulder's middle, out: from there to the surface."""
    M_ = Matrix.Translation(at) @ Matrix.Rotation(radians(a - 90), 4, 'X') @ Matrix.Translation((0, 0, R0)) @ Matrix.Rotation(radians(b), 4, 'Y') @ Matrix.Translation((0, 0, out)) @ Matrix.Rotation(radians(yaw), 4, 'Z'); n0 = len(parts.get(part, [])); box(size, (0, 0, 0), m, part, bev=bev, seg=1)
    for o in parts[part][n0:]: o.data.transform(M_)
def tyre(part, at, r, w, rr, tread="road"):
    """Round shouldered, as a bike's has to be to lean over."""
    h = w / 2; c = r - h * .92 if tread != "fat" else r - .05; pr = [(-h * .52, rr), (-h * .66, rr + .010), (-h * .97, rr + (c - rr) * .55)]
    pr += [(-h * cos(a), c + (r - c) * sin(a)) for a in [radians(-4 + 94 * i / 9) for i in range(10)]]; pr += [(-x, q) for x, q in pr[-2::-1]]; lathe(pr, at, "rubber", part, n=72, smooth=60)
    O = h if tread != "fat" else r - c
    if tread == "road": # rain grooves
        for i in range(26):
            for e in (-1, 1): chip((h * .34, .006, .004), at, c, r - c - .0016 - h * .015, 360 * i / 26 + e * 4, e * (22 if i % 2 else 46), "under", part, e * 18)
    elif tread == "knob":
        for i in range(34):
            a = 360 * i / 34
            for b in ((-24, 24) if i % 2 else (0,)): chip((h * .60, .030, .020), at, c, r - c + .003, a, b, "rubber", part, 0, .003)
            for e in (-1, 1): chip((h * .48, .026, .018), at, c, h * .96, a + 5, e * 58, "rubber", part, 0, .003)
    elif tread == "cruise":
        for x in (-20, 0, 20): b = radians(x); lathe([(h * sin(b) - .003, c + (r - c) * cos(b) + .0006), (h * sin(b) + .003, c + (r - c) * cos(b) + .0006)], at, "under", part, n=72)
        for i in range(44):
            for e in (-1, 1): chip((h * .34, .005, .004), at, c, h * .95, 360 * i / 44 + e * 2, e * 48, "under", part, e * 16)

def bikewheel(part, at, r, w, rr, kind="cast", n=5, m="gloss", tread="road", hub=.045, hw=None):
    hw = hw or w * .36; tyre(part, at, r, w, rr, tread); h = w * .30
    lathe([(-h - .010, rr + .006), (-h - .010, rr - .004), (-h, rr - .014), (-h * .5, rr - .026), (h * .5, rr - .026), (h, rr - .014), (h + .010, rr - .004), (h + .010, rr + .006)], at, m, part, n=64)
    lathe([(-hw - .016, 0), (-hw - .016, hub * .55), (-hw, hub), (hw, hub), (hw + .016, hub * .55), (hw + .016, 0)], at, m if kind != "wire" else "bright", part, n=28); lathe([(-hw - .05, 0), (-hw - .05, .010), (hw + .05, .010), (hw + .05, 0)], at, "steel", part, n=12)
    if kind == "cast":
        for i in range(n):
            a = 2 * pi * i / n + pi / 2
            for e in (-1, 1): c, s = cos(a), sin(a); q = [(hub * .7, e * .004 - .010), (rr - .02, e * .036 - .009), (rr - .02, e * .036 + .009), (hub * .7, e * .004 + .012)]; plate([(p * c - o * s, p * s + o * c, .001) for p, o in q], t=w * .22, bev=.005, f=lambda u, v, t_: (at[0] + t_, at[1] + u, at[2] + v), m=m, part=part, r=.001)
    elif kind == "wire":
        for i in range(n):
            a = 2 * pi * i / n; s = 1 if i % 2 else -1; b = a + (.32 if i % 4 < 2 else -.32); rod((at[0] + s * hw * .92, at[1] + hub * cos(b), at[2] + hub * sin(b)), (at[0] + s * h * .12, at[1] + (rr - .024) * cos(a), at[2] + (rr - .024) * sin(a)), .0021, "bright", part, n=5); p = V((at[0] + s * h * .1, at[1] + (rr - .030) * cos(a), at[2] + (rr - .030) * sin(a))); rod(p, p - V((0, cos(a), sin(a))) * .016, .0036, "steel", part, n=5)
    elif kind == "disc":
        lathe([(-h, rr - .012), (-h * .3, rr - .030), (.004, rr * .75), (.012, rr * .4), (h * .9, hub)], at, m, part, n=48); lathe([(h, rr - .012), (h * .5, rr - .030), (.012, rr * .75), (.020, rr * .4), (h * .9 + .008, hub)], at, m, part, n=48); [bolt((at[0] + .032, at[1] + rr * .42 * cos(a), at[2] + rr * .42 * sin(a)), 1, .008, "bright") for a in [2 * pi * i / 5 for i in range(5)]]

def bars(p, stem, m="gloss", rise=0.0, lever=True, clip=False, mir=None, mz=.17, mx=.34, mm="plastic", pull=.0):
    """Handlebars that end in the rider's hands. stem: where they are clamped (y, z)."""
    gy, gz = .48 - p[2], p[1] + .775; ax = V((1, -.15, 0)).normalized(); g0, g1 = V((.24, gy - .015, gz)) - ax * .095, V((.24, gy - .015, gz)) + ax * .10
    if clip: rod(V((.105, stem[0], stem[1])), g0, .015, m, n=14, mirror=True)
    else: tube([(0, stem[0], stem[1]), (.055, stem[0], stem[1]), (.125, stem[0] - .01 + pull, max(gz, stem[1]) + rise), g0 - ax * .012, g0 + ax * .01], .0125, m, mirror=True, bend=.05, n=4)
    lathe([(0, .012), (.002, .021), (.010, .022), (.012, .0175)] + [x for i in range(9) for x in ((.016 + i * .018, .0165), (.020 + i * .018, .0182), (.028 + i * .018, .0182), (.031 + i * .018, .0165))] + [(.185, .0175), (.187, .020), (.196, .020), (.200, .012), (.200, 0)], g0, "rubber", n=18, mirror=True, rot=(0, 0, math.degrees(math.atan2(ax.y, ax.x))))
    c = g0 - ax * .030; box((.048, .036, .042), c, "plastic", rot=(0, 0, -8.5), bev=.009, seg=3, mirror=True); box((.010, .007, .010), c + V((0, -.020, .008)), "caliper", bev=.002, mirror=True); box((.012, .006, .008), c + V((0, -.020, -.008)), "amber", bev=.002, mirror=True)
    if lever:
        a = c + V((.012, .030, 0)); tube([a, a + V((.03, .038, -.004)), a + V((.10, .040, -.008)), a + V((.175, .028, -.012))], .0055, "bright", mirror=True, bend=.03, n=3); lathe([(-.006, 0), (-.006, .0085), (.006, .0085), (.006, 0)], a + V((.176, .028, -.012)), "bright", n=10, mirror=True); box((.036, .040, .030), a + V((-.012, .012, .002)), "gloss", bev=.008, mirror=True); lathe([(-.014, .019), (.014, .019), (.016, .015), (.016, 0)], a + V((-.012, .020, .030)), "gloss", axis='z', n=18, mirror=True)
        tube([a + V((-.02, .03, 0)), a + V((-.06, .08, -.02)), (.05, stem[0] + .09, stem[1] - .06), (.04, stem[0] + .02, stem[1] - .22)], .0045, "rubber", mirror=True, bend=.06, n=2)
    if mir: # round or shaped mirrors on stalks
        b = c + V((.0, .02, .015)); t = V((mx, gy + .05, gz + mz)); tube([b, b.lerp(t, .45) + V((.02, .02, .0)), t], .0062, "gloss" if mm != "bright" else "bright", mirror=True, bend=.05, n=3); mirror_(t + V((.02, 0, .01)), mir, mm)
def mirror_(t, kind, m):
    n0 = len(parts["hull"])
    if kind == "round": lathe([(.024, 0), (.022, .022), (.010, .046), (0, .050), (-.004, .049)], t, m, axis='y', n=28, mirror=True); lathe([(-.004, .047), (-.005, 0)], t, "bright", axis='y', n=28, mirror=True)
    else: box((.125, .030, .070), t, m, bev=.018, seg=4, mirror=True, rot=(0, 0, 8)); box((.108, .003, .054), t + V((0, -.0150, 0)), "bright", bev=.001, mirror=True, rot=(0, 0, 8))
    for o in parts["hull"][n0:]:
        if o.data.materials[0].name == "bright": o["inside"] = 1
def fork(at, top, x, r1, r2, split=.45, up="leather", low="gloss", boot=False, usd=True):
    a, b = V((x, at[1], at[2])), V((x, *top)); c = a.lerp(b, split); d = (b - a).normalized()
    if usd: rod(a.lerp(b, .06), c, r2, "bright", n=18, mirror=True); rod(c, b + d * .01, r1, up, n=20, mirror=True); rod(c - d * .010, c + d * .018, r1 * 1.12, "gloss", n=20, mirror=True); loft_foot(a, d, r1, low)
    else: rod(a - d * .02, c, r1, low, n=20, mirror=True); rod(c, b, r2, "bright", n=18, mirror=True); rod(c - d * .012, c + d * .016, r1 * 1.12, "rubber", n=20, mirror=True); loft_foot(a, d, r1, low)
    if boot: [rod(c + d * i * .018, c + d * (i * .018 + .010), r1 * (1.22 - .02 * i), "rubber", n=16, mirror=True) for i in range(8)]
    lathe([(0, r1), (.008, r1), (.012, r1 * .6), (.012, 0)], b + d * .008, "bright", axis='z', n=18, mirror=True)
def loft_foot(a, d, r, m): box((r * 1.7, r * 2.3, r * 3.0), a + d * r * .9, m, bev=r * .6, seg=3, mirror=True); lathe([(-r * .95, 0), (-r * .95, .012), (r * .95, .012), (r * .95, 0)], a, "bright", n=6, mirror=True, smooth=20)
def yoke(y, z, x, rake, m="gloss", w=.055, t=.030): box((x * 2 + w * 1.1, w, t), (0, y, z), m, rot=(rake, 0, 0), bev=.012, seg=3); lathe([(0, .020), (.012, .020), (.015, .014), (.015, 0)], (0, y - t * .1, z + t * .45), "bright", axis='z', n=6, smooth=20)
def caliper(at, r, ang, x, m="caliper", s=1.0): a = radians(ang); box((.045, .055 * s, .105 * s), (x, at[1] + r * cos(a), at[2] + r * sin(a)), m, rot=(ang, 0, 0), bev=.012, seg=3); [bolt((x + math.copysign(.022, x), at[1] + r * cos(a + k), at[2] + r * sin(a + k)), math.copysign(1, x), .0055, "bright") for k in (-.22, .22)]
def peg(x, y, z, m="gloss", rub="rubber", l=.085): rod((x, y, z), (x + math.copysign(l, x), y, z), .010, m, n=12); rod((x + math.copysign(l * .18, x), y, z), (x + math.copysign(l * .96, x), y, z), .0145, rub, n=10)
def tag(y, z, rot=0, m="plate"): box((.20, .006, .15), (0, y, z), m, rot=(rot, 0, 0), bev=.002); box((.21, .006, .16), (0, y + .005, z), "plastic", rot=(rot, 0, 0), bev=.002)
def flasher(p, m="gloss", s=1): x, y, z = p; rod((x - .035, y, z), (x, y, z), .006, "rubber", n=8, mirror=True); box((.052, .024, .026), (x + .016, y, z), m, bev=.009, seg=3, mirror=True); box((.044, .006, .020), (x + .016, y + s * .012, z), "amber", bev=.002, mirror=True)
def headlamp(c, r, deep=.07, m="bright", ring_=True, ax='y'): lathe([(-deep - .03, 0), (-deep - .02, r * .45), (-deep * .5, r * .88), (0, r), (.006, r * 1.04), (.012, r * 1.02), (.013, r * .93)], c, m, axis='y', n=40, rot=(0, 0, 0)); lathe([(.004, r * .94), (-.02, r * .6), (-.03, 0)], c, "bright", axis='y', n=36); lathe([(-.022, .020), (.0, .018), (.004, 0)], c, "lamp", axis='y', n=20); lathe([(.008, r * .94), (.016, r * .5), (.019, 0)], c, "lens", "glass", axis='y', n=36)
def cover(x, y, z, r, d, m="rim", bolts=6, inner=True, axis=1): # a round engine cover with its screws
    s = math.copysign(1, x); lathe([(0, r), (s * d * .55, r * .985), (s * d * .92, r * .86), (s * d, r * .74), (s * d, 0)], (x, y, z), m, n=44)
    if inner: lathe([(s * d, r * .52), (s * (d + .004), r * .50), (s * (d + .004), r * .06), (s * d, 0)], (x, y, z), "steel" if m != "bright" else "bright", n=36)
    for i in range(bolts): a = 2 * pi * i / bolts + .3; bolt((x + s * d * .35, y + r * .96 * cos(a), z + r * .96 * sin(a)), s, .007, "bright")
def fins(c, w, l, h, n, tilt, m="rim", r=.018): # an air cooled cylinder. c: the middle of its foot
    A = Matrix.Translation(c) @ Matrix.Rotation(radians(tilt), 4, 'X')
    def b(size, at, m_, bev=.003, seg=1): box(size, (0, 0, 0), m_, "_f", bev=bev, seg=seg); [(o.data.transform(A @ Matrix.Translation(at)), parts["hull"].append(o)) for o in parts.pop("_f")]
    b((w * .78, l * .78, h), (0, 0, h / 2), m, .02, 3)
    for i in range(n): b((w, l, .0055), (0, 0, h * (i + .5) / n), "bright" if m == "bright" else m, .002)
    return A, b
def can(a, b, r, m="steel", tip="gloss", mirror=False): # a silencer
    a, b = V(a), V(b); d = b - a; rod(a, b, r, m, n=32, mirror=mirror); rod(a - d * .06, a + d * .02, r * .72, "bright", n=24, mirror=mirror); rod(b - d * .05, b + d * .02, r * 1.05, tip, n=32, mirror=mirror); rod(b + d * .015, b + d * .024, r * .62, "under", n=20, mirror=mirror); [rod(a + d * t, a + d * (t + .03), r * 1.04, "bright", n=32, mirror=mirror) for t in (.05, .55)]
def tank(st, cap, m="paint", **k):
    loft(st, m, n=40, k=8, **k); lathe([(-.012, .036), (.004, .036), (.008, .031), (.008, .020), (.013, .018), (.013, 0)], cap, "bright", axis='z', n=28)

# ------------------------------------------------------------------ sports bikes
def sport(p, full):
    F, R = (0, .76, .33), (0, -.68, .33); wm = "leather" if full else "gloss"
    for part, at, w in (("w0", F, .12), ("w2", R, .185)): bikewheel(part, at, .33, w, .225, "cast", 5 if full else 6, wm)
    [disc("w0", F, .160, x) for x in (-.072, .072)]; disc("w2", R, .112, .082); sprocket("w2", R, .108, -.092)
    top = (.425, 1.03 if not full else 1.01); fork(F, top, .105, .027, .021, up="leather" if full else "gloss"); yoke(.445, top[1] - .03, .105, 27); yoke(.52, .83, .105, 27); [caliper(F, .125, 152, x, "caliper" if full else "steel") for x in (-.105, .105)]; caliper(R, .085, 118, .105, "steel", .8)
    fender(F, .345, 38, 150, .068, "paint"); [ext([(.75, .37, .01), (.80, .37, .01), (.72, .60, .02), (.66, .60, .02)], .066, .080, "plastic", mirror=True)]
    # frame, swingarm, engine
    ext([(.47, .97, .02), (.36, .99, .03), (-.02, .74, .05), (-.20, .52, .03), (-.18, .40, .03), (-.08, .40, .03), (.02, .60, .06), (.38, .82, .03), (.50, .85, .02)], .112, .148, "rim" if not full else "steel", mirror=True, bev=.010); lathe([(-.09, .040), (.09, .040)], (0, .46, .92), "rim", axis='z', n=24, rot=(27, 0, 0))
    ext([(-.09, .50, .02), (-.30, .49, .04), (-.72, .37, .02), (-.73, .29, .02), (-.60, .30, .03), (-.09, .37, .02)], .118, .142, "rim", mirror=True, bev=.008, holes=[[(-.22, .455, .01), (-.44, .41, .01), (-.44, .37, .01), (-.22, .40, .01)]]); box((.25, .07, .10), (0, -.20, .44), "rim", bev=.02); lathe([(.142, .017), (.158, .017), (.158, 0)], (0, -.68, .33), "bright", n=6, mirror=True, smooth=20)
    chain((-.10, .45), .040, (-.68, .33), .108, -.092, "steel"); ext([(-.14, .515, .01), (-.52, .475, .02), (-.52, .462, .02), (-.14, .50, .01)], -.108, -.072, "plastic"); shock((0, -.30, .76), (0, -.20, .44), "caliper", .036)
    box((.26, .40, .22), (0, .02, .42), "steel", bev=.05, seg=4); box((.30, .19, .25), (0, .17, .60), "steel", rot=(-24, 0, 0), bev=.02, seg=2); box((.31, .20, .07), (0, .23, .735), "gloss", rot=(-24, 0, 0), bev=.02, seg=3); [box((.312, .194, .006), (0, .125 + i * .013, .52 + i * .029), "rim", rot=(-24, 0, 0), bev=.001) for i in range(5)]
    cover(.13, .04, .44, .098, .045); cover(-.13, .10, .43, .080, .040); cover(-.13, -.10, .45, .055, .020, "plastic", 4, False); cover(.13, -.12, .50, .05, .02, bolts=4, inner=False)
    box((.36, .045, .26), (0, .37, .60), "plastic", rot=(-14, 0, 0), bev=.008); [box((.33, .004, .005), (0, .396 - i * .0032 + .0 * i, .50 + i * .013), "steel", rot=(-14, 0, 0), bev=0) for i in range(16)]
    for x in (-.115, -.040, .040, .115): tube([(x, .27, .67), (x, .345, .60), (x, .335, .36), (x * .6 + .02, .22, .235), (.045 + x * .25, .02, .225)], .019, "bright" if not full else "steel", bend=.07, n=5)
    tube([(.045, .03, .225), (.06, -.12, .23), (.150, -.24, .29), (.165, -.32, .36)], .030, "steel", bend=.07, n=6); can((.168, -.32, .365), (.185, -.72 if not full else -.66, .52), .052, "steel" if not full else "gloss", "gloss" if not full else "bright")
    for s in (-1, 1): ext([(-.02, .52, .02), (-.18, .56, .02), (-.17, .40, .02), (-.08, p[1] - .02, .02)], s * .150, s * .160, "gloss"); peg(s * .16, -.10, p[1]); ext([(-.42, .80, .02), (-.36, .79, .02), (-.44, .52, .02), (-.50, .52, .02)], s * .120, s * .130, "gloss"); peg(s * .13, -.47, .535, l=.075)
    tube([(.165, -.04, .40), (.20, .06, .40), (.235, .06, .40)], .007, "bright", bend=.02); tube([(-.165, -.05, .40), (-.20, .08, .39), (-.235, .08, .39)], .007, "bright", bend=.02); tube([(-.13, -.02, .32), (-.20, -.16, .25), (-.21, -.30, .22)], .011, "gloss", bend=.03) # brake, gears, stand
    z0 = p[1] + .42 # ------- saddle height
    if not full: # the naked one: everything on show
        tank([(.40, .93, .04, .03, .04), (.34, .95, .115, .085, .08), (.20, .96, .152, .115, .11), (.04, .91, .148, .115, .10), (-.08, .85, .115, .07, .07), (-.13, .82, .09, .03, .04)], (0, .20, 1.070), e=2.6)
        shellp([(.24, .955, .02), (.44, .955, .02), (.545, .845, .012), (.43, .645, .012), (.375, .665, .03), (.36, .80, .06), (.16, .875, .03)], lambda u, v: .170 + .05 * (u - .2) - .25 * max(0, v - .88), m="paint", net=16); shellp([(.40, .90, .01), (.485, .845, .01), (.425, .735, .01), (.405, .82, .03), (.30, .885, .01)], lambda u, v: .1745 + .05 * (u - .2) - .25 * max(0, v - .88), m="gloss", t=.004)
        loft([(-.06, z0 - .055, .08, .035, .03), (-.14, z0 - .05, .125, .048, .05), (-.28, z0 - .045, .140, .045, .05), (-.40, z0 - .035, .118, .050, .04), (-.46, z0 + .02, .105, .05, .05), (-.60, z0 + .055, .105, .050, .05), (-.74, z0 + .080, .070, .035, .04), (-.78, z0 + .085, .04, .02, .03)], "seat", e=3.0, n=32)
        shellp([(-.10, .77, .03), (-.34, .78, .05), (-.84, .955, .02), (-.86, .915, .02), (-.46, .73, .06), (-.14, .67, .04)], lambda u, v: .128 - .10 * max(0, -.38 - u), t=.010); loft([(-.66, .915, .085, .02, .035), (-.80, .945, .065, .02, .03), (-.88, .955, .04, .015, .02)], "paint")
        loft([(.50, .985, .10, .07, .10), (.58, .97, .108, .085, .105), (.64, .955, .098, .075, .095), (.665, .950, .088, .065, .085)], "paint", e=2.7); loft([(.655, .952, .086, .062, .082), (.672, .950, .080, .056, .076)], "gloss", e=2.7); headlamp((0, .672, .955), .058, .05); loft([(.670, .900, .045, .012, .012), (.680, .900, .042, .010, .010)], "lamp", e=4)
        sheet([[(x * (1 - i * .10), .655 - i * .045 - abs(x) * .35, 1.035 + i * .030) for x in (-.095, -.07, -.035, 0, .035, .07, .095)] for i in range(5)], t=.004, m="gloss")
        box((.15, .03, .075), (0, .485, 1.115), "gloss", rot=(-35, 0, 0), bev=.012, seg=3); box((.125, .004, .052), (0, .468, 1.125), "plastic", rot=(-35, 0, 0), bev=.002)
        bars(p, (.415, 1.105), "gloss", rise=-.0, mir="shape", mz=.12); tube([(.09, .50, 1.00), (.14, .56, .97)], .007, "gloss", mirror=True); [flasher((.145, .55, .90)), flasher((.115, -.90, .86), s=-1)]
    else: # the racer: full bodywork
        sm = lambda x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, x)))
        X = lambda u, v: .216 - .55 * max(0, abs(v - .66) - .10) ** 1.7 - .42 * max(0, u - .40) ** 1.35 - .05 * max(0, .1 - u) - .030 * sm(((.60 + .55 * (u - .30)) - v) / .045) + .014 * sm(((.40 + .30 * (u - .1)) - v) / .05)
        side = [(.80, .90, .03), (.62, 1.00, .03), (.40, 1.02, .03), (.24, .90, .04), (.10, .74, .05), (.00, .58, .05), (-.12, .40, .06), (-.24, .31, .03), (-.22, .245, .03), (.32, .225, .06), (.50, .30, .05), (.46, .46, .06), (.52, .60, .05), (.70, .74, .04), (.88, .82, .03)]
        vent = [(.42, .62, .02), (.30, .70, .02), (.16, .60, .03), (.24, .47, .03), (.36, .48, .02)]; shellp(side, X, [vent], net=34); shellp(grown(vent, .02), lambda u, v: X(u, v) - .022, m="under"); [shellp([(.40 - i * .06, .635 - i * .018, .004), (.385 - i * .06, .645 - i * .018, .004), (.31 - i * .045, .480 + i * .004, .004), (.325 - i * .045, .475 + i * .004, .004)], lambda u, v: X(u, v) - .010, m="plastic", t=.012, r=.003) for i in range(3)]
        shellp([(.56, .985, .01), (.40, .995, .02), (.27, .905, .02), (.34, .885, .02), (.44, .93, .02), (.66, .905, .01)], X, m="plate", off=.004, t=.003); shellp([(.44, .300, .02), (.28, .262, .01), (-.16, .275, .01), (-.10, .345, .01), (.26, .345, .02), (.42, .38, .02)], X, m="gloss", off=.004, t=.003)
        loft([(.50, .28, .05, .02, .04), (.44, .28, .13, .04, .06), (.20, .27, .165, .05, .065), (-.10, .28, .145, .05, .05), (-.22, .30, .09, .03, .03)], "gloss", e=3.2)
        n0 = {k: len(v) for k, v in parts.items()}
        loft([(.955, .855, .020, .012, .012), (.94, .860, .070, .035, .025), (.89, .880, .120, .062, .050), (.80, .910, .158, .090, .075), (.68, .950, .186, .100, .10), (.56, .980, .196, .085, .10)], "paint", e=2.5, k=7, n=36); loft([(.565, .980, .188, .078, .10), (.555, .980, .184, .074, .10)], "plastic", e=2.5)
        front = Skin(.20, .97, .12, y1=.5, lean=lambda z: max(0, z - .80) * .9 + .0)
        nose = parts["hull"][-2:] # the lights follow the nose
        for s in (-1, 1):
            lo = [(.024, .872), (.055, .866), (.090, .874), (.122, .892)]; hi = [(.026, .892), (.062, .900), (.098, .914), (.128, .922)]
            for k_, m_, o_ in ((0, "gloss", .003), (.18, "lamp", .008)): sheet([[(s * x, ahead(nose, s * x, z) + o_, z) for x, z in [(a_[0] + (b_[0] - a_[0]) * t, a_[1] + (b_[1] - a_[1]) * t) for a_, b_ in zip(lo, hi)]] for t in [k_ + (1 - 2 * k_) * i / 4 for i in range(5)]], t=.004, m=m_)
        ext([(.985, .845, .004), (.945, .885, .01), (.93, .840, .01)], -.030, .030, "under", bev=.004)
        sheet([[(x * (1 - i * .075), .775 - i * .050 - (x / .14) ** 2 * .085, 1.000 + i * .037 - i * i * .0018 - (x / .14) ** 2 * .030) for x in [-.150 + .025 * j for j in range(13)]] for i in range(7)], t=.004, m="lens", part="glass")
        box((.16, .025, .085), (0, .545, 1.060), "gloss", rot=(-28, 0, 0), bev=.012, seg=3); box((.135, .004, .062), (0, .531, 1.066), "plastic", rot=(-28, 0, 0), bev=.002)
        for k_, v_ in parts.items():
            for o in v_[n0.get(k_, 0):]:
                for q_ in o.data.vertices: q_.co.z += .055 * min(1, max(0, (q_.co.z - .84) / .06))
        tank([(.38, .95, .05, .03, .04), (.32, .97, .130, .080, .09), (.18, .975, .160, .110, .12), (.04, .93, .152, .105, .11), (-.06, .87, .110, .065, .07), (-.11, .84, .085, .03, .04)], (0, .18, 1.080), e=2.7)
        loft([(-.05, z0 - .045, .07, .03, .03), (-.12, z0 - .045, .120, .045, .04), (-.26, z0 - .040, .135, .040, .04), (-.38, z0 - .025, .115, .040, .04), (-.42, z0 - .015, .09, .03, .03)], "seat", e=3.4)
        loft([(-.10, .785, .09, .03, .06), (-.24, .79, .118, .025, .07), (-.38, .835, .115, .055, .075), (-.52, .905, .110, .050, .075), (-.72, .975, .085, .040, .055), (-.92, 1.040, .040, .018, .025), (-.96, 1.052, .020, .008, .010)], "paint", e=2.8, k=7); loft([(-.47, .945, .05, .012, .02), (-.54, .955, .080, .020, .02), (-.66, .988, .075, .020, .02), (-.76, 1.012, .045, .012, .02)], "seat", e=3.0)
        shellp([(-.44, .860, .01), (-.62, .930, .01), (-.86, 1.010, .004), (-.72, .945, .01), (-.52, .865, .01)], lambda u, v: .117 - .16 * max(0, -.46 - u), m="plate", t=.003); box((.09, .012, .024), (0, -.945, 1.030), "red", bev=.005, seg=3)
        bars(p, (.415, 1.085), "gloss"); loft([(.45, 1.02, .05, .06, .03), (.42, 1.03, .06, .06, .04), (.38, 1.03, .04, .05, .03)], "gloss", e=3); [flasher((.09, -.86, .90), s=-1)]
        t = V((.300, .60, 1.150)); rod((.150, .66, 1.080), t, .008, "gloss", n=10, mirror=True); mirror_(t + V((.035, 0, .015)), "shape", "paint")
    if not full: box((.10, .012, .034), (0, -.885, .945), "red", bev=.006, seg=3)
    ext([(-.74, .985, .01), (-.86, 1.01, .01), (-.97, .70, .01), (-.95, .69, .01)] if full else [(-.78, .90, .01), (-.86, .92, .01), (-.97, .70, .01), (-.95, .69, .01)], -.030, .030, "plastic"); tag(-.965, .735, 14)
    return dict(hubs={"w0": F, "w2": R}, sw=(0, 0, 0))

# ------------------------------------------------------------------ dirt bike
def dirt(p):
    F, R = (0, .78, .36), (0, -.66, .34); z0 = p[1] + .42
    bikewheel("w0", F, .36, .085, .275, "wire", 36, "gloss", "knob", .030, .040); bikewheel("w2", R, .34, .115, .240, "wire", 36, "gloss", "knob", .036, .045); disc("w0", F, .125, -.058); disc("w2", R, .110, .064); sprocket("w2", R, .112, -.070, "leather", 48)
    top = (.420, 1.150); fork(F, top, .100, .028, .022, .42, "leather", "steel"); yoke(.44, 1.115, .100, 25); yoke(.535, .905, .100, 25); caliper(F, .100, 160, -.085, "leather", .8); caliper(R, .088, 40, .088, "leather", .7)
    ext([(.77, .38, .01), (.83, .40, .02), (.73, .66, .02), (.66, .66, .02)], .082, .136, "plate", mirror=True, bev=.008) # fork guards
    # frame
    ext([(.46, 1.02, .02), (.40, 1.06, .02), (.06, .80, .05), (-.10, .60, .03), (-.12, .40, .02), (-.04, .40, .02), (.00, .58, .05), (.12, .74, .05), (.44, .92, .02)], .090, .116, "rim", mirror=True, bev=.008); lathe([(-.10, .036), (.10, .036)], (0, .47, .99), "rim", axis='z', n=22, rot=(25, 0, 0)); tube([(.02, .46, .90), (.045, .32, .42), (.075, .18, .345), (.085, -.08, .36)], .018, "rim", mirror=True, bend=.06)
    tube([(.075, .06, .84), (.075, -.62, .93)], .011, "rim", mirror=True); tube([(.085, -.06, .56), (.075, -.56, .90)], .010, "rim", mirror=True)
    ext([(-.06, .50, .02), (-.28, .46, .03), (-.70, .37, .02), (-.71, .31, .02), (-.30, .36, .04), (-.06, .38, .02)], .080, .106, "rim", mirror=True, bev=.007); chain((-.09, .45), .032, (-.66, .34), .112, -.070, "steel"); ext([(-.52, .24, .01), (-.60, .235, .01), (-.60, .30, .01), (-.50, .33, .01)], -.090, -.050, "plastic"); shock((0, -.14, .82), (0, -.16, .42), "leather", .040)
    # engine
    box((.21, .34, .22), (0, .06, .43), "steel", bev=.045, seg=4); cover(.10, .05, .42, .082, .035, "rim"); cover(-.10, .10, .42, .065, .030, "rim", 5, False); cover(.10, .15, .38, .040, .025, "rim", 4, False); A, b = fins(V((0, .13, .52)), .150, .17, .13, 3, -8); b((.165, .185, .10), (0, 0, .18), "gloss", .02, 3); b((.13, .10, .03), (0, 0, .24), "caliper", .01); [box((.012, .10, .012), (s * .085, .16, .70), "steel", bev=.003) for s in (-1, 1)]
    ext([(.36, .46, .02), (.27, .33, .03), (-.08, .325, .02), (-.08, .335, .02), (.26, .345, .03), (.35, .47, .02)], -.10, .10, "rim", bev=.002)
    for s in (-1, 1): box((.095, .035, .24), (s * .135, .33, .76), "steel", rot=(-12, 0, 0), bev=.006); [box((.082, .004, .004), (s * .135, .351 - i * .003, .665 + i * .015), "plastic", rot=(-12, 0, 0), bev=0) for i in range(13)]
    tube([(0, .24, .68), (.03, .33, .64), (.10, .30, .50), (.135, .14, .50), (.135, -.02, .66), (.125, -.18, .74)], .021, "steel", bend=.08, n=5); can((.128, -.20, .75), (.140, -.62, .87), .046, "steel", "gloss"); ext([(.06, .54, .02), (-.10, .72, .02), (-.05, .76, .02), (.10, .58, .02)], .158, .166, "gloss")
    # plastics
    tank([(.36, .97, .05, .03, .06), (.28, .985, .100, .050, .14), (.12, .965, .120, .052, .14), (.00, .935, .110, .040, .10), (-.06, .925, .09, .025, .06)], (0, .22, 1.032))
    loft([(.20, z0 + .060, .050, .022, .02), (.10, z0 + .010, .085, .030, .03), (-.04, z0 - .030, .110, .032, .04), (-.28, z0 - .035, .112, .034, .04), (-.52, z0 - .010, .095, .034, .03), (-.66, z0 + .010, .060, .02, .02)], "seat", e=3.4)
    XS = lambda u, v: .135 + .10 * max(0, min(1, (u - .10) / .30)) - .20 * max(0, u - .42)
    shellp([(.20, 1.00, .02), (.36, 1.02, .03), (.56, .90, .02), (.52, .80, .02), (.30, .58, .02), (.22, .62, .03), (.18, .80, .06), (.02, .88, .04), (.02, .93, .03)], XS, t=.007); shellp([(.50, .885, .01), (.34, .985, .01), (.22, .975, .01), (.30, .90, .02), (.40, .80, .01)], XS, m="plate", t=.003, off=.0045)
    shellp([(-.06, .87, .03), (-.38, .90, .03), (-.60, .92, .02), (-.52, .74, .04), (-.30, .66, .04), (-.12, .72, .04)], lambda u, v: .112 + .035 * min(1, max(0, (-.1 - u) / .25)), m="plate", t=.007); shellp([(-.16, .855, .02), (-.44, .875, .02), (-.46, .80, .02), (-.20, .76, .02)], lambda u, v: .116 + .035 * min(1, max(0, (-.1 - u) / .25)), m="paint", t=.003)
    sheet([[(x * (1 - .25 * t), -.54 - .54 * t, .915 + .135 * t + .018 * sin(pi * t) - (x / .10) ** 2 * .035) for x in [-.105 + .0175 * j for j in range(13)]] for t in [i / 12 for i in range(13)]], t=.006, m="paint")
    sheet([[(x * (1 - .50 * max(0, t - .5) ** 1.3 * 1.2 - .30 * max(0, .3 - t)), .46 + .66 * t, .915 + .02 * sin(pi * t) - .080 * t ** 2 + .0 - (x / .075) ** 2 * .022) for x in [-.078 + .013 * j for j in range(13)]] for t in [i / 14 for i in range(15)]], t=.006, m="paint")
    n0 = {k: len(v) for k, v in parts.items()}
    loft([(.560, 1.080, .100, .125, .13), (.585, 1.075, .115, .135, .13), (.610, 1.065, .105, .120, .115), (.622, 1.060, .090, .10, .10)], "paint", e=3.0); loft([(.612, 1.055, .072, .045, .045), (.632, 1.050, .066, .040, .040)], "gloss", e=3.4); headlamp((0, .634, 1.050), .036, .03); wall([(-.08, 1.110, .02), (.08, 1.110, .02), (.065, 1.180, .02), (-.065, 1.180, .02)], .606, .611, "plate")
    for k_, v_ in parts.items(): [o.data.transform(Matrix.Translation((0, -.060, .03))) for o in v_[n0.get(k_, 0):]]
    bars(p, (.415, 1.205), "leather", rise=.012, mir=None); tube([(.13, .37, 1.300), (-.13, .37, 1.300)], .009, "leather"); lathe([(-.085, .026), (.085, .026), (.090, .018), (.090, 0)], (0, .37, 1.302), "paint", n=22); [sheet([[(s * x, .490 - ((x - .25) / .11) ** 2 * .050 + dy, 1.295 + dz * (1 - .45 * abs((x - .25) / .11) ** 2)) for x in [.14 + .22 * j / 12 for j in range(13)]] for dy, dz in ((-.020, .058), (0, .035), (.006, 0), (0, -.035), (-.016, -.055))], t=.006, m="plastic") for s in (-1, 1)]
    for s in (-1, 1): ext([(.00, .55, .02), (-.08, .55, .02), (-.07, .47, .02), (.00, .47, .02)], s * .110, s * .122, "steel"); box((.095, .055, .012), (s * .165, -.03, p[1] - .012), "steel", bev=.003); [box((.090, .005, .012), (s * .165, -.03 + k, p[1] - .002), "steel", bev=.001) for k in (-.022, 0, .022)]
    tube([(.13, .00, .43), (.165, .14, .44), (.20, .15, .44)], .007, "leather", bend=.02); tube([(-.125, .02, .45), (-.16, .15, .47), (-.20, .15, .47)], .007, "leather", bend=.02); tube([(.135, .02, .50), (.150, -.10, .78), (.19, -.10, .78)], .009, "steel", bend=.02); tube([(-.11, -.05, .46), (-.13, -.24, .62), (-.13, -.36, .70)], .011, "rim")
    box((.075, .016, .030), (0, -1.055, 1.020), "red", bev=.006, seg=3); tag(-1.055, .930, 18)
    return dict(hubs={"w0": F, "w2": R}, sw=(0, 0, 0))

# ------------------------------------------------------------------ cruiser
def cruiser(p):
    F, R = (0, 1.0, .34), (0, -.74, .33); z0 = p[1] + .42; C = "bright"
    bikewheel("w0", F, .34, .130, .215, "wire", 40, C, "cruise", .040, .050); bikewheel("w2", R, .33, .180, .210, "wire", 40, C, "cruise", .045, .060)
    for part, at, w in (("w0", F, .130), ("w2", R, .180)): [lathe([(s * w * .478, .252), (s * (w * .478 + .003), .254), (s * (w * .478 + .003), .272), (s * w * .47, .274)], at, "plate", part, n=64) for s in (-1, 1)] # white walls
    disc("w0", F, .145, -.078); disc("w2", R, .140, .098); sprocket("w2", R, .120, -.105, "gloss", 60); caliper(F, .118, 150, -.100, C, .9); caliper(R, .112, 60, .118, C, .9)
    top = (.500, .985); fork(F, top, .108, .032, .024, .50, C, C, usd=False); lathe([(-.17, .040), (.17, .040)], (0, .635, .80), C, axis='z', n=28, rot=(37.5, 0, 0)); [rod((s * .108, .60, .855), (s * .108, .51, .972), .037, C, n=24) for s in (-1, 1)]; yoke(.500, .965, .108, 37, C); yoke(.620, .815, .108, 37, C)
    fender(F, .372, 12, 172, .092, "paint", .055, .005, 34); fender(R, .372, 14, 168, .118, "paint", .060, .005, 34); [ext([(1.0, .34, .01), (1.03, .36, .01), (.95, .60, .02), (.92, .60, .02)], .086, .094, C, mirror=True)]; box((.012, .10, .022), (0, 1.17, .688), C, rot=(-26, 0, 0), bev=.005) # mudguards and their trim
    # frame
    lathe([(-.09, .042), (.09, .042)], (0, .50, .87), "paint", axis='z', n=24, rot=(34, 0, 0)); tube([(0, .49, .86), (0, .20, .80), (0, -.22, .64), (0, -.40, .50)], .026, "paint", bend=.10, n=5); tube([(.03, .53, .81), (.105, .40, .32), (.120, .26, .235), (.120, -.36, .235), (.120, -.50, .33), (.10, -.42, .58)], .020, "paint", mirror=True, bend=.09, n=5); ext([(-.40, .40, .02), (-.76, .36, .02), (-.76, .30, .02), (-.40, .27, .02)], .118, .146, "paint", mirror=True, bev=.008); shock((.150, -.48, .62), (.150, -.72, .36), C, .034, True, C)
    # engine: a big V twin
    box((.22, .34, .22), (0, .07, .37), "rim", bev=.07, seg=5); lathe([(-.115, .13), (.115, .13), (.125, .11), (.125, 0)], (0, .07, .39), "rim", n=44); lathe([(-.125, 0), (-.125, .11), (-.115, .13), (.0, .13)], (0, .07, .39), "rim", n=44)
    for t, y in ((-22, .125), (22, .015)):
        A, b = fins(V((0, y, .47)), .175, .185, .165, 9, t, "gloss"); b((.185, .195, .060), (0, 0, .195), C, .025, 4); [b((.190, .198, .004), (0, 0, .172 + i * .014), "gloss", .001) for i in range(3)]; b((.110, .150, .050), (.0, 0, .240), C, .022, 4); [b((.012, .012, .19), (.075, k, .08), C, .005, 2) for k in (-.030, .030)]; [b((.018, .018, .010), (sx * .070, sy * .070, .228), C, .003) for sx in (-1, 1) for sy in (-1, 1)]
    cover(.115, .07, .385, .088, .035, C, 8); lathe([(0, .055), (.030, .075), (.055, .078), (.062, .066), (.062, .050), (.058, .046), (.058, 0)], (.095, .070, .640), C, n=44); lathe([(.030, .080), (.050, .080)], (.095, .070, .640), "gloss", n=44) # cam cover, air cleaner
    q = [(.24, .40, .10), (.16, .50, .10), (-.22, .47, .08), (-.32, .38, .08), (-.24, .28, .08), (.14, .285, .10)]; ext(q, -.190, -.115, C, bev=.018, smooth=50); ext(grown(q, -.028), -.194, -.180, "gloss", bev=.004); [bolt((-.191, y, z), -1, .008, "steel") for y, z in ((.215, .40), (.13, .475), (-.20, .445), (-.285, .38), (-.21, .305), (.12, .31))]
    box((.20, .20, .22), (0, -.22, .40), "rim", bev=.04, seg=4); box((.05, .19, .20), (.135, -.24, .53), C, bev=.03, seg=4) # gearbox, oil tank
    for y0, y1, z, e in ((.21, .24, .42, -1.10), (-.06, .02, .305, -1.02)): tube([(.10, y0, .66 if y0 > 0 else .67), (.165, y1, .62), (.190, y1 - .06, z + .03), (.196, -.18, z)], .024, C, bend=.09, n=6); rod((.196, -.12, z), (.196, e, z), .043, C, n=32); rod((.196, e - .004, z), (.196, e, z), .034, "under", n=24); rod((.196, -.15, z), (.196, -.11, z), .046, C, n=32); [box((.004, .012, .05), (.236, y0 * .6 - k * .03 + y1 * .4 if False else -.30 - k * .05, z), "gloss", bev=.001) for k in range(5)]
    # tank, console, saddle, bags
    tank([(.46, .815, .030, .03, .03), (.40, .825, .110, .075, .06), (.24, .835, .160, .100, .10), (.06, .800, .150, .085, .10), (-.08, .735, .100, .050, .06), (-.14, .700, .05, .02, .03)], (.075, .22, .922), e=2.3); loft([(.30, .925, .030, .012, .02), (.20, .930, .052, .022, .04), (.02, .890, .044, .022, .04), (-.10, .775, .028, .015, .03)], C, e=2.8); lathe([(-.01, .044), (.010, .044), (.014, .038)], (0, .17, .948), C, axis='z', n=36, rot=(-6, 0, 0)); lathe([(.010, .038), (.011, 0)], (0, .17, .948), "plastic", axis='z', n=36, rot=(-6, 0, 0))
    shellp([(.30, .845, .01), (.16, .860, .02), (.04, .825, .01), (.16, .815, .02)], lambda u, v: .160 - .8 * abs(u - .20) ** 2, m="leather", t=.005)
    loft([(-.05, z0 - .010, .055, .020, .03), (-.12, z0 - .040, .130, .045, .06), (-.24, z0 - .055, .180, .055, .07), (-.36, z0 - .035, .175, .075, .07), (-.44, z0 + .010, .130, .070, .06), (-.47, z0 + .020, .10, .05, .05)], "seat", e=2.9, n=36); loft([(-.44, z0 + .030, .07, .02, .03), (-.50, z0 + .045, .115, .035, .05), (-.68, z0 + .045, .115, .035, .06), (-.80, z0 + .020, .075, .025, .05)], "seat", e=2.9, n=32); [lathe([(0, .008), (.004, .006), (.005, 0)], (s * (.150 + .02 * sin(i)), -.17 - i * .035, z0 - .010 + .009 * i), C, axis='z', n=10) for s in (-1, 1) for i in range(6)]
    tube([(.125, -.66, .60), (.115, -.90, .82), (.105, -.99, 1.16), (0, -1.005, 1.215)], .010, C, mirror=True, bend=.08); loft([(-.945, 1.080, .100, .085, .085), (-.965, 1.080, .115, .100, .10), (-.985, 1.085, .100, .085, .085)], "seat", e=3.4)
    for s in (-1, 1): box((.155, .46, .285), (s * .255, -.76, .545), "seat", bev=.045, seg=5); box((.170, .475, .060), (s * .257, -.76, .680), "seat", bev=.028, seg=4); [box((.006, .030, .20), (s * .337, -.76 + k, .600), "leather", bev=.002) for k in (-.12, .12)]; [box((.010, .042, .034), (s * .341, -.76 + k, .560), C, bev=.004) for k in (-.12, .12)]; [lathe([(0, .008), (s * .004, .006), (s * .005, 0)], (s * .3335, -.96 + j * .057, .455), C, n=10) for j in range(8)]
    # front end
    headlamp((0, .755, .915), .092, .10); loft([(.640, .915, .040, .04, .04), (.670, .915, .080, .08, .08), (.735, .915, .096, .096, .096), (.752, .915, .098, .098, .098)], C, e=2.0, n=40); [rod((s * .06, .66, .86), (s * .16, .66, .86), .010, C, n=12) for s in (-1, 1)]; [headlamp((s * .195, .720, .850), .050, .05) for s in (-1, 1)]; [loft([(.655, .850, .02, .02, .02), (.675, .850, .042, .042, .042), (.718, .850, .053, .053, .053)], C, e=2.0, x=s * .195) for s in (-1, 1)]
    bars(p, (.470, 1.020), C, rise=.055, mir="round", mx=.38, mz=.15, mm=C); sheet([[(x * (1 - .012 * i * i), .690 - .022 * i - (x / .20) ** 2 * .05, 1.010 + .052 * i) for x in [-.205 + .0342 * j for j in range(13)]] for i in range(8)], t=.004, m="lens", part="glass"); [tube([(s * .11, .55, .92), (s * .16, .655, 1.02), (s * .15, .60, 1.28)], .006, C) for s in (-1, 1)]
    for s in (-1, 1): box((.110, .30, .016), (s * .235, .18, p[1] - .010), "rubber", bev=.006); box((.120, .31, .010), (s * .235, .18, p[1] - .020), C, bev=.004); [box((.012, .27, .006), (s * (.200 + k * .023), .18, p[1]), "under", bev=.002) for k in range(4)]; rod((s * .11, .18, p[1] - .03), (s * .20, .18, p[1] - .03), .012, "gloss"); peg(s * .15, -.36, p[1] + .10, C, "rubber", .08)
    tube([(.13, .28, .28), (.21, .36, .30), (.24, .36, .32)], .008, C, bend=.03); box((.055, .070, .012), (.245, .355, .335), "rubber", rot=(30, 0, 0), bev=.004); tube([(.12, .33, .30), (.20, .36, .42), (.235, .33, .52), (.20, .36, .62), (.09, .47, .66)], .013, C, mirror=True, bend=.08); tube([(-.13, .02, .25), (-.20, -.16, .19), (-.21, -.26, .17)], .010, C)
    lathe([(0, .042), (.020, .046), (.045, .040), (.050, 0)], (0, -1.105, .560), "red", axis='y', n=30, rot=(0, 0, 180)); lathe([(-.03, .030), (.004, .050), (.010, .046)], (0, -1.10, .560), C, axis='y', n=30, rot=(0, 0, 180)); [flasher((.130, -1.045, .600), C, -1)]; tag(-1.130, .455, 6)
    return dict(hubs={"w0": F, "w2": R}, sw=(0, 0, 0))

# ------------------------------------------------------------------ scooter
def scooter(p):
    F, R = (0, .66, .23), (0, -.56, .23); z0 = p[1] + .42; C = "bright"
    for part, at in (("w0", F), ("w2", R)): bikewheel(part, at, .23, .098, .135, "disc", 0, "paint2", "road", .040, .030)
    lathe([(-.05, .050), (-.045, .072), (-.02, .075)], F, C, n=28); tube([(.055, .66, .23), (.075, .62, .32), (.050, .54, .50), (0, .50, .58)], .017, "steel", bend=.06); shock((-.07, .56, .45), (-.07, .65, .26), C, .024)
    loft([(.90, .30, .030, .02, .03), (.875, .345, .075, .05, .09), (.78, .420, .098, .070, .16), (.64, .455, .108, .080, .17), (.52, .430, .105, .075, .12), (.44, .385, .080, .05, .05)], "paint", e=2.6, n=36) # front mudguard
    [lathe([(-.115, .250), (-.112, .252), (.112, .252), (.115, .250)], (0, .66, .23), "under", n=48)] if False else None; tube([(0, .60, .537), (0, .70, .517), (0, .78, .494), (0, .85, .440)], .009, C, bend=.05)
    # leg shield and floor: one flowing sheet
    prof = [(.500, 1.035, .115), (.515, .96, .170), (.525, .86, .215), (.515, .74, .235), (.490, .62, .235), (.455, .50, .225), (.405, .415, .215), (.320, .365, .205), (.20, .345, .200), (.05, .340, .200), (-.08, .340, .195)]; f = [spline([i for i in range(11)], [q[k] for q in prof]) for k in range(3)]
    sheet([[(x * f[2](t), f[0](t) - .050 * abs(x) ** 2.5 * (1 if t < 6 else .2), f[1](t) + (.012 * abs(x) ** 4 if t > 6 else 0)) for x in [-1 + j / 8 for j in range(17)]] for t in [i / 3 for i in range(31)]], t=.012, m="paint")
    sheet([[(x * (f[2](t) - .014), f[0](t) - .050 * abs(x) ** 2.5 - .016, f[1](t)) for x in [-1 + j / 8 for j in range(17)]] for t in [i / 3 for i in range(1, 17)]], t=.006, m="paint2"); tube([(f[2](t) * 1.0, f[0](t) - (.050 if t < 6 else .01), f[1](t) + (.012 if t > 6 else 0)) for t in [i / 2 for i in range(0, 21)]], .008, C, mirror=True, bend=.02)
    for i in range(6): box((.018, .40, .010), (-.125 + i * .05, .16, .353), "rubber", bev=.004)
    box((.30, .56, .05), (0, .12, .305), "under", bev=.02); ext([(.49, 1.06, .02), (.555, 1.05, .03), (.585, .90, .1), (.575, .66, .06), (.52, .50, .03), (.47, .50, .02)], -.055, .055, "paint", bev=.035); [box((.07, .010, .010), (0, .583 - .0025 * i * i, .86 - i * .030), C, bev=.003) for i in range(6)]; box((.15, .06, .09), (0, .455, .74), "paint2", bev=.025, seg=4); box((.10, .012, .010), (0, .423, .775), C, bev=.003)
    # the rounded back end with its two cheeks
    loft([(-.02, .56, .10, .15, .20), (-.08, .57, .135, .18, .23), (-.26, .58, .150, .17, .20), (-.50, .58, .150, .15, .10), (-.72, .565, .125, .12, .06), (-.86, .53, .075, .08, .06), (-.90, .515, .04, .04, .04)], "paint", e=3.0, n=36, k=7); [loft([(-.16, .47, .030, .08, .08), (-.24, .48, .072, .125, .125), (-.44, .495, .092, .135, .13), (-.64, .50, .080, .115, .10), (-.80, .50, .035, .06, .05)], "paint", e=2.5, x=s * .150, n=32) for s in (-1, 1)]
    shellp([(-.24, .515, .008), (-.72, .535, .008), (-.72, .522, .008), (-.24, .500, .008)], lambda u, v: .246 - .55 * (u + .46) ** 2, m=C, t=.005); [shellp([(-.36 - i * .03, .46, .003), (-.372 - i * .03, .46, .003), (-.385 - i * .03, .42, .003), (-.373 - i * .03, .42, .003)], lambda u, v: .240 - .5 * (u + .46) ** 2, m="under", t=.004) for i in range(6)]
    box((.17, .34, .15), (.02, -.42, .27), "steel", bev=.05, seg=4); cover(.10, -.50, .25, .070, .03, "rim", 6); can((.140, -.40, .225), (.150, -.80, .270), .040, "steel", C); tube([(.05, -.28, .20), (.12, -.32, .19), (.140, -.40, .22)], .014, "steel"); shock((-.11, -.62, .50), (-.09, -.60, .26), C, .024)
    loft([(-.05, z0 - .030, .06, .015, .02), (-.11, z0 - .030, .125, .030, .03), (-.30, z0 - .035, .148, .035, .03), (-.46, z0 - .015, .135, .035, .04), (-.62, z0 - .005, .130, .035, .04), (-.76, z0 - .015, .090, .025, .03), (-.80, z0 - .020, .05, .015, .02)], "leather", e=3.2, n=36); tube([(.150, -.12, z0 - .038), (.155, -.40, z0 - .036), (.140, -.66, z0 - .025), (0, -.81, z0 - .030)], .006, "plate", mirror=True, bend=.10)
    tube([(.09, -.72, .70), (.10, -.80, .80), (.105, -1.00, .815), (0, -1.03, .815)], .009, C, mirror=True, bend=.05); [rod((-.10, -.84 - i * .045, .812), (.10, -.84 - i * .045, .812), .006, C, n=10) for i in range(4)]
    # headset, lamps
    loft([(.660, 1.085, .045, .04, .045), (.640, 1.090, .085, .065, .075), (.56, 1.100, .105, .070, .085), (.46, 1.095, .115, .050, .060), (.38, 1.090, .080, .03, .04)], "paint", e=2.5, n=36); headlamp((0, .655, 1.088), .066, .05); lathe([(0, .042), (.008, .042), (.010, .037)], (0, .45, 1.140), C, axis='z', n=30, rot=(28, 0, 0)); lathe([(.007, .037), (.008, 0)], (0, .45, 1.140), "plate", axis='z', n=30, rot=(28, 0, 0)); tube([(.09, .47, 1.095), (.16, .30, 1.120), (.19, .20, 1.128)], .024, "paint", mirror=True, n=6)
    bars(p, (.45, 1.090), C, rise=0, mir="round", mx=.32, mz=.20, mm=C); headlamp((0, .575, .60), .022, .02, C) if False else None
    loft([(-.885, .600, .055, .035, .035), (-.915, .600, .045, .028, .028)], "red", e=2.8); [flasher((.115, -.845, .610), C, -1), flasher((.150, .520, .900), C)]; tag(-.900, .455, 10); tube([(-.12, .02, .29), (-.17, -.10, .10), (-.17, -.16, .06)], .009, "steel")
    return dict(hubs={"w0": F, "w2": R}, sw=(0, 0, 0))

# ------------------------------------------------------------------ quad
def quad(p):
    z0 = p[1] + .42; FA, RA, r = .66, -.60, .29; hubs = {}
    for i in range(4):
        s = -1 if i % 2 == 0 else 1; y = FA if i < 2 else RA; w = .22 if i < 2 else .27; k = "w%d" % i; at = (s * .45, y, r); hubs[k] = at; h = w / 2; rr = .155
        lathe([(-h * .75, rr), (-h * .95, rr + .02), (-h, .205), (-h * .97, r - .045), (-h * .80, r - .022), (-h * .4, r - .012), (h * .4, r - .012), (h * .80, r - .022), (h * .97, r - .045), (h, .205), (h * .95, rr + .02), (h * .75, rr)], at, "rubber", k, n=56, smooth=50)
        for j in range(20):
            a = 360 * j / 20
            for e in (-1, 1): q = radians(a + (9 if e > 0 else 0)); box((h * 1.02, .026, .024), (at[0] + e * h * .46, at[1] + (r - .006) * cos(q), at[2] + (r - .006) * sin(q)), "rubber", k, rot=(math.degrees(q) - 90, 0, e * 26), bev=.004, seg=1); box((.030, .032, .050), (at[0] + e * h * .93, at[1] + (r - .036) * cos(q), at[2] + (r - .036) * sin(q)), "rubber", k, rot=(math.degrees(q) - 90, 0, 0), bev=.004, seg=1)
        lathe([(s * h * .80, rr + .008), (s * h * .84, rr + .002), (s * h * .78, rr - .008), (s * h * .30, rr - .022), (-s * h * .7, rr - .022), (-s * h * .80, rr + .008)], at, "gloss", k, n=48); plate([((rr - .02) * cos(2 * pi * j / 48), (rr - .02) * sin(2 * pi * j / 48), 0) for j in range(48)], [[(.095 * cos(a) + .022 * cos(b), .095 * sin(a) + .022 * sin(b), 0) for b in [2 * pi * j / 12 for j in range(12)]] for a in [2 * pi * j / 8 for j in range(8)]], t=.010, bev=.003, f=lambda u, v, w_: (at[0] + s * h * .34 + w_, at[1] + u, at[2] + v), m="steel", part=k, r=0)
        lathe([(s * h * .34, .050), (s * h * .62, .046), (s * h * .68, .036), (s * h * .68, 0)], at, "gloss", k, n=28); [bolt((at[0] + s * h * .38, at[1] + .064 * cos(a), at[2] + .064 * sin(a)), s, .009, "bright") for a in [2 * pi * j / 4 + .4 for j in range(4)]]; disc(k, at, .085, -s * .06, "steel")
        for yy in (-.11, .11): tube([(s * .13, y + yy, .33), (s * .33, y + yy * .25, .27)], .014, "rim"); tube([(s * .13, y + yy, .46), (s * .33, y + yy * .25, .37)], .013, "rim")
        box((.05, .09, .17), (s * .335, y, .315), "steel", bev=.018, seg=3); rod((s * .10, y, .36), (s * .33, y, .30), .014, "steel"); [rod((s * (.13 + j * .014), y, .354 - j * .004), (s * (.138 + j * .014), y, .352 - j * .004), .034 - .002 * j, "rubber", n=16) for j in range(5)]; shock((s * .19, y - .05, .70), (s * .27, y - .02, .38), "caliper", .032)
    tube([(.13, .92, .40), (.13, .55, .33), (.13, -.45, .33), (.13, -.86, .46)], .019, "rim", mirror=True, bend=.12); tube([(.12, .84, .44), (.12, .50, .74), (.12, .0, .74), (.12, -.86, .76)], .017, "rim", mirror=True, bend=.10); [rod((-.13, y, z), (.13, y, z), .015, "rim") for y, z in ((.90, .40), (.50, .33), (-.40, .33), (-.84, .46))]; box((.30, 1.35, .012), (0, .04, .305), "steel", bev=.004)
    box((.24, .46, .24), (0, .02, .46), "steel", bev=.06, seg=4); A, b = fins(V((0, .10, .56)), .19, .20, .12, 6, -12, "steel"); b((.17, .18, .04), (0, 0, .14), "gloss", .015, 3); cover(.12, -.02, .46, .10, .045); cover(-.12, .02, .46, .095, .05, "gloss"); tube([(.04, .20, .64), (.10, .26, .56), (.17, .10, .50), (.19, -.25, .56), (.20, -.45, .62)], .020, "steel", bend=.08); can((.205, -.44, .625), (.215, -.86, .680), .058, "steel", "gloss")
    # bodywork
    loft([(.96, .60, .10, .05, .05), (.93, .62, .17, .09, .11), (.82, .69, .205, .110, .14), (.66, .76, .200, .090, .12), (.50, .82, .150, .080, .10), (.44, .84, .12, .06, .06)], "paint", e=3.0, n=36, k=7); tank([(.46, .84, .10, .06, .08), (.36, .87, .150, .080, .12), (.20, .87, .158, .075, .13), (.04, .84, .135, .050, .10), (-.03, .82, .10, .03, .06)], (0, .26, .945), e=2.7)
    loft([(.02, z0 - .025, .07, .02, .03), (-.05, z0 - .035, .125, .035, .05), (-.20, z0 - .045, .155, .045, .06), (-.44, z0 - .015, .155, .045, .06), (-.66, z0 + .005, .130, .040, .05), (-.74, z0 - .005, .08, .02, .03)], "seat", e=3.3, n=36)
    def guard(y, front): # wide mudguards that sweep off the body and curl down round the tyres
        for s in (-1, 1):
            rows = []
            for i in range(19):
                t = i / 18; a = radians((50 if front else 26) + ((108 if front else 112) * t)); rr = .385 + .02 * sin(pi * t); row = []
                for j in range(11): k = j / 10; x = .14 + .455 * k; lift = .055 * (1 - k) ** 1.5 * sin(pi * t); row.append((s * x, y + (rr + lift) * cos(a) * (1 - .06 * k), r + .02 + (rr + lift) * sin(a) - .050 * max(0, k - .72) ** 1.6 * 6))
                rows.append(row)
            sheet(rows, t=.008, m="paint"); tube([rows[i][-1] for i in range(19)], .010, "plastic", bend=.01, n=3)
    guard(FA, True); guard(RA, False); shellp([(.44, .84, .03), (.36, .64, .05), (.16, .58, .04), (-.02, .66, .04), (-.06, .79, .03), (.14, .86, .05)], lambda u, v: .172 - .10 * abs(u - .2) ** 1.5 - .03 * max(0, v - .74) / .1, m="paint", t=.007, net=14); [shellp([(.27 - i * .055, .735 - i * .006, .004), (.255 - i * .055, .735 - i * .006, .004), (.225 - i * .055, .655, .004), (.240 - i * .055, .655, .004)], lambda u, v: .1735 - .10 * abs(u - .2) ** 1.5, m="under", t=.004) for i in range(4)]; shellp([(-.06, .76, .03), (-.36, .80, .03), (-.34, .62, .04), (-.12, .58, .04)], lambda u, v: .150, m="plastic", t=.008)
    for s in (-1, 1): box((.27, .50, .022), (s * .315, .02, p[1] - .035), "plastic", bev=.008); [box((.23, .012, .012), (s * .315, -.18 + j * .066, p[1] - .020), "plastic", bev=.003) for j in range(7)]; tube([(s * .19, .24, .42), (s * .44, .25, .44), (s * .44, -.22, .44), (s * .19, -.23, .42)], .012, "steel", bend=.06)
    # racks, bumpers, lamps, winch
    for y0, y1, z, w in ((.94, .50, .895, .37), (-.44, -.96, .955, .39)):
        tube([(w, y0, z), (w, y1, z), (-w, y1, z), (-w, y0, z)], .012, "gloss", bend=.07, closed=True); n = 6; [rod((-w + 2 * w * (i + .5) / n, y0, z), (-w + 2 * w * (i + .5) / n, y1, z), .008, "gloss", n=10) for i in range(n)]; [tube([(s * w * .75, y, z), (s * w * .62, y, z - .10), (s * .16, y * .97, z - .17)], .011, "gloss", bend=.04) for s in (-1, 1) for y in (y0 - .06, y1 + .08)]
        tube([(w - .02, y1 if y1 < 0 else y0, z), (w - .02, (y1 - .02) if y1 < 0 else (y0 + .02), z + .055), (-w + .02, (y1 - .02) if y1 < 0 else (y0 + .02), z + .055), (-w + .02, y1 if y1 < 0 else y0, z)], .010, "gloss", bend=.05)
    tube([(.14, .90, .40), (.20, 1.06, .46), (.22, 1.07, .74), (.14, 1.00, .84)], .017, "gloss", mirror=True, bend=.07); [rod((-.21, 1.065, z), (.21, 1.065, z), .014, "gloss") for z in (.52, .76)]; lathe([(-.07, .034), (.07, .034), (.07, .026), (-.07, .026)], (0, 1.00, .455), "steel", n=24); box((.24, .06, .08), (0, .97, .455), "gloss", bev=.012); tube([(0, 1.03, .455), (.02, 1.07, .45), (0, 1.08, .43), (-.02, 1.06, .435)], .006, "caliper", bend=.02)
    for s in (-1, 1): c = (s * .115, .985, .650); loft([(.86, .650, .050, .040, .04), (.965, .650, .056, .046, .046), (.984, .650, .054, .044, .044)], "gloss", e=2.6, x=s * .115); headlamp(c, .040, .04); box((.17, .030, .055), (s * .43, -.900, .610), "gloss", bev=.012, seg=3); box((.09, .010, .042), (s * .40, -.914, .610), "red", bev=.004, seg=2); box((.050, .010, .042), (s * .478, -.914, .610), "amber", bev=.004)
    loft([(.52, 1.080, .070, .030, .04), (.47, 1.105, .085, .040, .05), (.40, 1.125, .075, .025, .05), (.37, 1.125, .05, .015, .03)], "plastic", e=3.0); box((.11, .065, .004), (0, .425, 1.150), "gloss", rot=(-8, 0, 0), bev=.001); rod((0, .47, .80), (0, .42, 1.10), .022, "gloss", n=16); bars(p, (.415, 1.110), "gloss", rise=.030, mir=None)
    tag(-.93, .46, 8); return dict(hubs=hubs, sw=(0, 0, 0))

# ------------------------------------------------------------------ dune buggy
def buggy(p):
    """A glass fibre tub on a shortened floor pan, with its flat four engine out in the open."""
    FA, RA = 1.22, -1.18; hubs = {}; W = .66; C = "bright"
    for i in range(4):
        s = -1 if i % 2 == 0 else 1; f = i < 2; R0 = .35 if f else .40; w = .22 if f else .32; rr = .185 if f else .190; h = w / 2; k = "w%d" % i; at = (s * (.80 if f else .76), FA if f else RA, R0); hubs[k] = at
        lathe([(-h * .72, rr), (-h * .94, rr + .02), (-h, rr + .07), (-h * .97, R0 - .055), (-h * .78, R0 - .022), (-h * .4, R0 - .010), (h * .4, R0 - .010), (h * .78, R0 - .022), (h * .97, R0 - .055), (h, rr + .07), (h * .94, rr + .02), (h * .72, rr)], at, "rubber", k, n=64, smooth=50)
        for j in range(26):
            a = 360 * j / 26
            for e in (-1, 1): chip((h * .80, .034, .020), at, 0, R0 - .008, a + (7 if e > 0 else 0), 0, "rubber", k, e * 24, .004) if False else None; n0 = len(parts[k]); M_ = Matrix.Translation(at) @ Matrix.Rotation(radians(a), 4, 'X'); [(box((h * .84, .036, .020), (e * h * .44, 0, R0 - .006), "rubber", k, rot=(0, 0, e * 22), bev=.004, seg=1), parts[k][-1].data.transform(Matrix.Rotation(radians(7 * (e > 0)), 4, 'X'))) for e in (-1, 1)]; [box((.030, .034, .050), (e * h * .92, 0, R0 - .044), "rubber", k, bev=.004, seg=1) for e in (-1, 1)]; [o.data.transform(M_) for o in parts[k][n0:]]
        lathe([(s * h * .78, rr + .012), (s * h * .84, rr + .004), (s * h * .78, rr - .010), (s * h * .40, rr - .026), (-s * h * .7, rr - .026), (-s * h * .80, rr + .010)], at, C, k, n=56)
        for j in range(8): a = 2 * pi * j / 8; c_, s_ = cos(a), sin(a); plate([(q * c_ - o * s_, q * s_ + o * c_, .004) for q, o in ((.045, -.022), (rr - .02, -.034), (rr - .02, .034), (.045, .022))], t=.016, bev=.005, f=lambda u, v, w_: (at[0] + s * h * (.48 - .5 * (math.hypot(u, v) / rr) ** 2 * .5) + w_, at[1] + u, at[2] + v), m=C, part=k, r=0) # wagon spokes
        lathe([(s * h * .20, .062), (s * h * .56, .058), (s * h * .62, .046), (s * h * .74, .030), (s * h * .74, 0)], at, C, k, n=28); lathe([(-.02, .120), (.02, .120), (.02, 0)], at, "steel", k, n=36); [bolt((at[0] + s * h * .54, at[1] + .050 * cos(a), at[2] + .050 * sin(a)), s, .008, "steel") for a in [2 * pi * j / 5 for j in range(5)]]
    # ---- the tub: nose, sides and tail
    loft([(1.62, .52, .20, .03, .05), (1.58, .545, .33, .075, .10), (1.44, .60, .43, .110, .15), (1.20, .665, .47, .125, .18), (.92, .725, .50, .130, .20), (.70, .765, .545, .125, .22), (.60, .78, .56, .115, .22)], "paint", e=3.0, n=44, k=7)
    loft([(1.50, .665, .05, .015, .03), (1.36, .735, .12, .020, .04), (1.10, .805, .16, .020, .04), (.74, .880, .20, .015, .04)], "paint", e=2.6) # raised bonnet
    q = [(.72, .92, .05), (.60, .93, .04), (.44, .70, .10), (.30, .60, .10), (-.18, .60, .12), (-.34, .74, .12), (-.44, .88, .06), (-.74, .90, .08), (-.82, .60, .06), (-.74, .33, .05), (.70, .33, .05), (.80, .60, .05)]; XB = lambda u, v: W - .10 * max(0, u - .45) / .3 + .02 * sin(pi * min(1, max(0, (v - .33) / .5))) - .05 * max(0, .45 - v) / .12 * .5
    shellp(q, XB, m="paint", t=.022, net=18, bev=.008); shellp(grown(q, -.012), lambda u, v: XB(u, v) - .024, m="seat", t=.004); tube([(XB(u, v) - .010, u, v) for u, v, *_ in steps(q[:8], .08, .04)][:-1], .014, "gloss", mirror=True, bend=.02, n=3)
    shellp([(.62, .47, .02), (-.66, .47, .02), (-.66, .425, .02), (.62, .425, .02)], lambda u, v: XB(u, v) + .003, m="paint2", t=.004, net=18)
    ext([(.74, .33), (.74, .355), (-.70, .355), (-.70, .33)], -W + .03, W - .03, "under", r=0); ext([(-.66, .34), (-.72, .90, .04), (-.80, .90, .03), (-.76, .34)], -W + .03, W - .03, "paint", bev=.012); ext([(-.72, .80, .03), (-.74, .92, .04), (-.98, .90, .05), (-1.02, .82, .03)], -.46, .46, "paint", bev=.02)
    def arch_(y, r0, a0, a1, x0, x1): # guards flowing out over the wheels
        for s in (-1, 1):
            rows = []
            for i in range(23):
                t = i / 22; a = radians(a0 + (a1 - a0) * t); row = []
                for j in range(13): k = j / 12; rr = r0 + .07 * (1 - k) ** 1.6 * sin(pi * t) - .055 * max(0, k - .70) ** 1.5 * 6; row.append((s * (x0 + (x1 - x0) * k), y + rr * cos(a), .36 + rr * sin(a)))
                rows.append(row)
            sheet(rows, t=.012, m="paint"); tube([r_[-1] for r_ in rows], .010, "paint", bend=.01, n=3)
    for y_, r_, a0_, a1_, x_, z_ in ((FA, .475, 30, 166, .375, .52), (RA, .535, 24, 150, .415, .60)): [ext([(y_ + r_ * cos(radians(a0_ + (a1_ - a0_) * i / 24)), .36 + r_ * sin(radians(a0_ + (a1_ - a0_) * i / 24)) + .05 * sin(pi * i / 24), 0) for i in range(25)] + [(y_ + (r_ - .16) * cos(radians(a1_ - (a1_ - a0_) * i / 24)), .36 + (r_ - .16) * sin(radians(a1_ - (a1_ - a0_) * i / 24)), 0) for i in range(25)], x_, x_ + .012, "paint", r=0, bev=.003, mirror=True)]
    arch_(FA, .47, 28, 166, .36, .95); arch_(RA, .53, 24, 150, .40, .95)
    # ---- screen, cage, lights
    a_, b_ = V((0, .66, .90)), V((0, .40, 1.36)); up = (b_ - a_).normalized(); nn = V((0, up.z, -up.y)); L_ = (b_ - a_).length; wf = lambda off: (lambda u, v, w: tuple(V((u, 0, 0)) + a_ + up * v + nn * (w + off)))
    plate([(-.56, 0, .02), (.56, 0, .02), (.53, L_, .05), (-.53, L_, .05)], [[(-.525, .035, .03), (.525, .035, .03), (.497, L_ - .032, .04), (-.497, L_ - .032, .04)]], t=.030, bev=.008, f=wf(0), m=C, seg=3); plate([(-.53, .03, .03), (.53, .03, .03), (.50, L_ - .027, .04), (-.50, L_ - .027, .04)], t=.005, bev=.001, f=wf(0), m="glass", part="glass")
    tube([(.58, -.46, .36), (.57, -.46, 1.10), (.50, -.44, 1.70), (0, -.44, 1.735)], .025, "gloss", mirror=True, bend=.14, n=6); tube([(.56, .60, .60), (.55, .52, 1.10), (.50, .26, 1.68), (0, .26, 1.72)], .022, "gloss", mirror=True, bend=.12, n=6); rod((.46, .27, 1.70), (.46, -.44, 1.715), .021, "gloss", mirror=True); tube([(.50, -.45, 1.62), (.42, -1.00, 1.10), (.34, -1.45, .56)], .021, "gloss", mirror=True, bend=.2); rod((-.54, -.46, 1.25), (.54, -.46, 1.25), .018, "gloss"); rod((-.54, -.47, 1.24), (.48, -.45, 1.66), .016, "gloss")
    sheet([[(x, .25 - .69 * t, 1.752 - .030 * sin(pi * t) - .02 * (x / .5) ** 2) for x in [-.49 + .98 * i / 12 for i in range(13)]] for t in [i / 10 for i in range(11)]], t=.006, m="canvas"); [tube([(s * .47, .1 - k * .16, 1.745), (s * .487, .1 - k * .16, 1.71), (s * .46, .1 - k * .16, 1.685)], .006, "plate") for s in (-1, 1) for k in range(4)]
    for i in range(4): c = (-.36 + i * .24, .335, 1.735); loft([(.27, 1.735, .03, .03, .03), (.29, 1.735, .068, .068, .068), (.328, 1.735, .080, .080, .080)], "gloss", e=2, x=c[0]); headlamp(c, .078, .04)
    for s in (-1, 1): loft([(1.24, .745, .04, .04, .04), (1.28, .745, .085, .085, .085), (1.385, .745, .098, .098, .098)], C, e=2, x=s * .33, n=36); headlamp((s * .33, 1.39, .745), .092, .06); rod((s * .33, 1.32, .60), (s * .33, 1.32, .68), .022, "gloss"); box((.11, .05, .05), (s * .60, 1.52, .66), "amber", bev=.014, seg=3) if False else flasher((.60, 1.55, .60), "gloss") if s > 0 else None
    tube([(-.44, 1.56, .40), (-.46, 1.76, .42), (-.34, 1.80, .62), (.34, 1.80, .62), (.46, 1.76, .42), (.44, 1.56, .40)], .021, C, bend=.10, n=6); rod((-.43, 1.775, .47), (.43, 1.775, .47), .017, C); box((.42, .006, .105), (0, 1.803, .52), "plate", bev=.002); box((.44, .62, .008), (0, 1.52, .36), "steel", rot=(14, 0, 0), bev=.003)
    # ---- axles and springs
    for z in (.36, .46): lathe([(-.44, 0), (-.44, .032), (.44, .032), (.44, 0)], (0, 1.30, z), "gloss", n=20)
    for s in (-1, 1): [box((.030, .16, .045), (s * .47, 1.26, z - .005), "gloss", rot=(0, 0, 0), bev=.010) for z in (.36, .46)]; box((.055, .07, .19), (s * .55, 1.21, .40), "steel", bev=.018, seg=3); rod((s * .55, FA, .35), (s * .72, FA, .35), .026, "steel"); shock((s * .50, 1.10, .78), (s * .53, 1.20, .40), "amber", .032); rod((s * .12, 1.10, .42), (s * .55, 1.14, .38), .010, "steel"); rod((s * .16, RA, .40), (s * .66, RA, .40), .030, "gloss"); [rod((s * (.20 + j * .016), RA, .40), (s * (.209 + j * .016), RA, .40), .052 - j * .002, "rubber", n=18) for j in range(6)]; box((.05, .56, .10), (s * .56, -.92, .40), "gloss", rot=(0, 0, s * 6), bev=.012); shock((s * .50, -.98, .84), (s * .56, -1.12, .42), "amber", .036); lathe([(-.03, .125), (.03, .125), (.035, .10), (.035, 0)], (s * .60, RA, .40), "steel", n=30)
    box((.30, .44, .28), (0, -1.06, .42), "steel", bev=.06, seg=4) # gearbox
    # ---- flat four: case, fan shroud, finned cylinders, belt, carburettors, stinger exhaust
    box((.30, .38, .28), (0, -1.38, .48), "rim", bev=.04, seg=4)
    for s in (-1, 1):
        [box((.200, .30, .0045), (s * .27, -1.38, .435 + i * .013), "rim", bev=.001) for i in range(9)]; box((.16, .29, .10), (s * .26, -1.38, .487), "steel", bev=.01); box((.075, .32, .11), (s * .405, -1.38, .487), C, bev=.022, seg=3); box((.23, .34, .016), (s * .27, -1.38, .562), "gloss", bev=.006); [tube([(s * .12, -1.42 - .015 * i, .70), (s * .22, -1.34 - .07 * i, .66), (s * .28, -1.30 - .13 * i, .575)], .005, "caliper", bend=.05) for i in range(2)]
        tube([(s * .02, -1.32, .84), (s * .13, -1.34, .82), (s * .25, -1.36, .70), (s * .26, -1.38, .57)], .018, C, bend=.06)
    loft([(-1.17, .72, .10, .08, .10), (-1.19, .72, .20, .145, .16), (-1.25, .72, .215, .155, .16), (-1.29, .72, .20, .145, .16), (-1.30, .72, .16, .12, .14)], "gloss", e=2.7, n=36); lathe([(0, .070), (-.03, .068), (-.20, .068), (-.23, .055), (-.23, 0)], (0, -1.30, .73), "steel", axis='y', n=28); lathe([(0, .058), (-.012, .050), (-.024, .058), (-.026, 0)], (0, -1.535, .73), C, axis='y', n=30); lathe([(0, .088), (-.012, .078), (-.024, .088), (-.026, .06), (-.026, 0)], (0, -1.575, .47), C, axis='y', n=36); [tube([(x_, -1.550, z0), (x2, -1.585, z1)], .006, "rubber") for x_, z0, x2, z1 in ((-.056, .74, -.085, .48), (.056, .74, .085, .48))]
    lathe([(0, .038), (.05, .040), (.055, .085), (.115, .088), (.125, .070), (.125, 0)], (0, -1.31, .855), C, axis='z', n=36); lathe([(.060, .0885), (.110, .0885)], (0, -1.31, .855), "gloss", axis='z', n=36); lathe([(0, .036), (.12, .036), (.125, 0)], (.17, -1.52, .60), "gloss", axis='z', n=20)
    for s in (-1, 1):
        for y, k_ in ((-1.28, 0), (-1.47, 1)): tube([(s * .37, y, .435), (s * .40, y, .34), (s * .28, y - .10, .29), (s * .08, -1.60, .32), (s * .03, -1.66, .40)], .020, C, bend=.06, n=5)
    loft([(-1.63, .36, .03, .03, .03), (-1.66, .41, .045, .045, .045)], C, e=2); lathe([(0, .028), (.10, .034), (.42, .058), (.44, .056), (.44, .050), (.40, 0)], (0, -1.655, .40), C, axis='z', n=28, rot=(18, 0, 0)); tube([(-.50, -1.50, .40), (-.52, -1.72, .42), (-.44, -1.76, .60), (.44, -1.76, .60), (.52, -1.72, .42), (.50, -1.50, .40)], .021, C, bend=.10, n=6); [rod((s * .34, -1.46, .56), (s * .44, -1.75, .59), .017, C) for s in (-1, 1)]; [lathe([(0, .050), (.014, .048), (.026, .030), (.028, 0)], (s * .72, -1.62, .60) if False else (s * .60, -1.700, .600), "red", axis='y', n=28, rot=(0, 0, 180)) for s in (-1, 1)]; [tube([(s * .45, -1.74, .60), (s * .60, -1.690, .60)], .012, "gloss") for s in (-1, 1)]; [lathe([(-.02, .040), (.006, .058), (.012, .050)], (s * .60, -1.700, .600), C, axis='y', n=28, rot=(0, 0, 180)) for s in (-1, 1)]; box((.34, .006, .10), (0, -1.785, .52), "plate", bev=.002)
    tube([(-.56, -.62, .90), (-.58, -.66, 1.6), (-.62, -.80, 2.35)], .005, "plate", n=2); sheet([[(-.615 - .003 * i, -.775 - .035 * i, 2.31 - .16 * j / 4 + .012 * sin(i * 1.1)) for j in range(5)] for i in range(8)], t=.002, m="caliper")
    # ---- inside: bucket seats, dash, wheel, pedals, lever
    sw = steer((p[0], p[1], p[2]), .74, .17)
    with indoors():
        for s in (-1, 1):
            x, y = s * .33, -p[2] + .08; loft([(y + .24, .47, .17, .03, .06), (y + .20, .49, .20, .05, .09), (y + .02, .475, .205, .035, .09), (y - .18, .50, .20, .06, .10), (y - .24, .53, .17, .05, .08)], "seat", e=3.2, x=x, n=32); n0 = len(parts["hull"]); loft([(.42, 0, .15, .04, .04), (.50, 0, .20, .055, .055), (.80, .02, .215, .055, .050), (1.02, .0, .20, .050, .045), (1.14, -.01, .150, .045, .040), (1.18, -.01, .10, .03, .03)], "seat", e=3.0, x=x, n=32); o = parts["hull"][-1]; o.data.transform(Matrix.Translation((0, y - .24, 0)) @ Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))); o.data.transform(Matrix.Translation((0, y - .24, .5)) @ Matrix.Rotation(radians(13), 4, 'X') @ Matrix.Translation((0, -y + .24, -.5))); o.data.flip_normals()
            for d in (-.075, .075): tube([(x + d, y - .33, 1.05), (x + d, y - .20, 1.02), (x + d, y - .125, .80), (x + d * 1.6, y - .10, .57)], .016, "caliper", n=4, bend=.05)
        ext([(.70, .62, .02), (.70, .92, .02), (.56, .93, .04), (.52, .88, .03), (.56, .66, .03)], -.56, .56, "paint2", bev=.015); box((.92, .010, .16), (0, .522, .80), "gloss", rot=(-10, 0, 0), bev=.006)
        for x, r0 in ((p[0], .062), (p[0] - .13, .034), (p[0] + .13, .034), (.0, .034), (.09, .034)): lathe([(0, r0), (-.010, r0 * 1.06), (-.014, r0 * .92), (-.006, r0 * .88), (-.006, 0)], (x, .516, .815), C, axis='y', n=30); lathe([(-.0065, r0 * .87), (-.007, 0)], (x, .516, .815), "screen", axis='y', n=30)
        [lathe([(0, .012), (-.018, .010), (-.02, 0)], (.22 + i * .06, .515, .79), C, axis='y', n=14) for i in range(4)]; box((.10, 1.15, .13), (0, .02, .40), "paint2", bev=.03, seg=3); tube([(0, .20, .45), (.01, .14, .62), (.0, .08, .74)], .010, C, bend=.05); lathe([(-.028, 0), (-.022, .020), (0, .028), (.020, .020), (.026, 0)], (0, .08, .755), "gloss", axis='z', n=20); tube([(.05, -.08, .46), (.05, .10, .54)], .012, C)
    tube([(.52, .60, .95), (.62, .60, 1.02), (.66, .58, 1.08)], .008, C, mirror=True, bend=.04); mirror_(V((.70, .58, 1.12)), "round", C)
    return dict(hubs=hubs, sw=sw)

SEATS = {"Sandflea": (-.33, .30, .05), "Kestrel 600": (0, .40, .20), "Streak 1000": (0, .42, .20), "Mudlark 250": (0, .52, .12), "Outrider": (0, .26, .24), "Dash 50": (0, .36, .30), "Trailhand quad": (0, .48, .12)}
if __name__ == "__main__":
    p = SEATS[M]; d = {"Kestrel 600": lambda: sport(p, False), "Streak 1000": lambda: sport(p, True), "Mudlark 250": lambda: dirt(p), "Outrider": lambda: cruiser(p), "Dash 50": lambda: scooter(p), "Trailhand quad": lambda: quad(p), "Sandflea": lambda: buggy(p)}[M]()
    print("BUILT", sum(len(o.data.polygons) for v in parts.values() for o in v))
    if len(arg) > 2: n = M.replace(" ", "_"); view(arg[2], n + "_s", (3.3, .15, .9), (0, 0, .62), 40); view(arg[2], n + "_f", (1.9, 2.5, 1.25), (0, .05, .62), 40); view(arg[2], n + "_b", (-1.9, -2.5, 1.3), (0, -.05, .62), 40)
    if len(arg) > 2 and M == "Sandflea": view(arg[2], M + "_f", (3.0, 4.2, 1.9), (0, 0, .75), 40); view(arg[2], M + "_b", (-3.0, -4.2, 1.9), (0, 0, .75), 40); view(arg[2], M + "_s", (.2, -.62 + .1, 1.62), (-.1, 2, .6), 18)
    if arg[1] != "-":
        for o in [o for o in bpy.data.objects if o.name.startswith("Plane") or o.type == 'CAMERA']: bpy.data.objects.remove(o)
        finish_car(arg[1], {**d["hubs"], **({"sw": d["sw"]} if "sw" in parts else {})})
