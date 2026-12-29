"""The aircraft. blender -b -P jets.py -- "<name>" <out.glb>
Sizes are written the way the game has them: x across, y up from the ground, z towards the tail. at() turns them into Blender's axes."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
from forge import finish_car, IDS
import forge
from coach import spline
reset()
for m in IDS: mat(m)
def at(x, y, z): return Vector((x, -z, y))
def surf(P, m, part, closed=True, caps=(True, True), smooth=40, pick=None):
    """A skin over rows of points. pick(centre) may name another material for a face, or None to leave it out."""
    bm = bmesh.new(); R = [[bm.verts.new(p) for p in r] for r in P]; n = len(P[0]); names = [m]; F = []
    def add(q, c=None):
        q = list(dict.fromkeys(q))
        if len(q) < 3: return
        k = pick(sum((v.co for v in q), Vector()) / len(q)) if pick else m
        if k is None: return
        if k not in names: names.append(k)
        f = bm.faces.new(q); f.material_index = names.index(k)
    for A, B in zip(R, R[1:]):
        for i in range(n if closed else n - 1): j = (i + 1) % n; add([A[i], A[j], B[j], B[i]])
    if closed and caps[0]: add(R[0])
    if closed and caps[1]: add(R[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free()
    for k in names: me.materials.append(mats[k])
    return put(me, m, part, smooth=smooth)
def ring(x, y, z, w, h, e=2.0, n=48, a0=0.0, a1=2 * pi, full=True):
    out = []
    for i in range(n if full else n + 1):
        a = a0 + (a1 - a0) * i / n; c, s = cos(a), sin(a); out.append(at(x + math.copysign(abs(c) ** (2 / e), c) * w, y + math.copysign(abs(s) ** (2 / e), s) * h, z))
    return out
def body(rings, m="paint", part="hull", x=0.0, e=2.0, n=44, step=0.16, caps=(True, True), pick=None, smooth=40):
    """A smooth body through [z, half width, half height, height above the ground (, squareness)]."""
    zs = [r[0] for r in rings]; f = [spline(zs, [r[i] if len(r) > i else e for r in rings]) for i in range(1, 5)]
    n = 100 if pick and n == 44 else n; q = sorted(set(zs + [zs[0] + (zs[-1] - zs[0]) * i / max(2, int((zs[-1] - zs[0]) / step)) for i in range(max(2, int((zs[-1] - zs[0]) / step)))]))
    return surf([ring(x, f[2](z), z, f[0](z), f[1](z), f[3](z), n) for z in q], m, part, caps=caps, pick=pick, smooth=smooth)
FOIL = [(1.0, 0.03), (0.92, 0.16), (0.8, 0.36), (0.62, 0.68), (0.45, 0.92), (0.32, 1.0), (0.2, 0.93), (0.11, 0.74), (0.05, 0.51), (0.018, 0.29), (0.004, 0.13), (0.0, 0.0)]
def wing(st, m="paint", part="hull", span=10, mirror=True, hinge=None, sharp=False):
    """An aerofoil through stations [x, y, front z, back z, thickness]. hinge = (from, to, how far back): a gap where a flap or rudder starts."""
    for s in ((1, -1) if mirror else (1,)):
        P = []; seg = []
        for A, B in zip(st, st[1:]): seg += [[a + (b - a) * i / span for a, b in zip(A, B)] for i in range(span)]
        seg.append(st[-1]); d = Vector((st[-1][0] - st[0][0], st[-1][1] - st[0][1])).normalized(); up = Vector((-d.y, d.x))
        last = seg[-1]
        for k, w in ((0.012, 0.8), (0.022, 0.35)): q = list(last); q[0] += d.x * k; q[1] += d.y * k; q[4] *= w; seg.append(q)
        prof = [(c, t) for c, t in FOIL] + [(c, -t) for c, t in reversed(FOIL[:-1])]
        for x, y, z0, z1, th in seg: P.append([at(s * (x + up.x * t * th / 2), y + up.y * t * th / 2, z0 + (z1 - z0) * c) for c, t in prof])
        surf(P, m, part, smooth=30)
        if hinge:
            for h in (hinge if isinstance(hinge, list) else [hinge]):
                for sd in (1, -1):
                    rows = []
                    for i in range(13):
                        u = (h[0] + (h[1] - h[0]) * i / 12) * (len(st) - 1); j = min(int(u), len(st) - 2); q = [a + (b - a) * (u - j) for a, b in zip(st[j], st[j + 1])]; c = h[2]
                        t = next(a[1] + (b[1] - a[1]) * (a[0] - c) / (a[0] - b[0]) for a, b in zip(FOIL, FOIL[1:]) if b[0] <= c <= a[0]) * q[4] / 2 + 0.0025; z = q[2] + (q[3] - q[2]) * c
                        rows.append([at(s * (q[0] + up.x * t * sd), q[1] + up.y * t * sd, z - 0.009), at(s * (q[0] + up.x * t * sd), q[1] + up.y * t * sd, z + 0.009)])
                    surf(rows, "under", part, closed=False)
def spin(prof, p, m, part="hull", n=36, smooth=35): # (distance towards the tail, radius)
    return lathe([(-a, r) for a, r in prof], at(*p), m, part, axis='y', n=n, smooth=smooth)
def bar(a, b, r, m="steel", part="hull", mirror=False, n=10): rod(at(*a), at(*b), r, m, part, n, mirror)
def block(p, size, m="paint", part="hull", bev=0.01, mirror=False, taper=None): box((size[0], size[2], size[1]), at(*p), m, part, bev=bev, mirror=mirror, taper=taper)
def nozzle(x, y, z, r, big=True):
    """Overlapping petals, hot inside. z is where the bodywork ends."""
    k = 18
    def petals(r0, r1, z0, z1, m, lift):
        P = []
        for t in (0, 0.35, 0.7, 1.0):
            q = []
            for i in range(k * 6): a = 2 * pi * i / (k * 6); f = (i % 6) / 6; rr = r0 + (r1 - r0) * (t ** 1.4) + lift * (0.0 if f in (0,) else 1.0); q.append(at(x + cos(a) * rr, y + sin(a) * rr, z0 + (z1 - z0) * t))
            P.append(q)
        surf(P, m, "hull", caps=(False, False), smooth=25)
    spin([(-0.10, r * 1.03), (0.0, r * 1.04), (0.03, r * 1.02), (0.03, r * 0.94)], (x, y, z), "rim"); petals(r * 0.98, r * 0.90, z + 0.0, z + 0.42, "carbon", 0.010); petals(r * 0.91, r * 0.74, z + 0.40, z + 0.86, "carbon", 0.012)
    spin([(0.86, r * 0.74), (0.84, r * 0.70), (0.4, r * 0.80), (0.0, r * 0.84), (-0.25, r * 0.80), (-0.25, 0.0)], (x, y, z), "under"); spin([(-0.24, r * 0.72), (-0.2, r * 0.70), (-0.2, 0.0)], (x, y, z), "rim")
    for q in (0.3, 0.5): spin([(-0.10, r * q), (-0.05, r * q + 0.012), (-0.10, r * q + 0.024)], (x, y, z), "steel")
def tyre(x, r, z, w, s=1, legs=True, nose=False):
    P = [(-w / 2 + 0.02, r * 0.55), (-w / 2, r * 0.7), (-w / 2 + 0.008, r * 0.88), (-w * 0.32, r * 0.975), (-w * 0.17, r), (-w * 0.16, r * 0.982), (-w * 0.12, r * 0.982), (-w * 0.11, r), (w * 0.11, r), (w * 0.12, r * 0.982), (w * 0.16, r * 0.982), (w * 0.17, r), (w * 0.32, r * 0.975), (w / 2 - 0.008, r * 0.88), (w / 2, r * 0.7), (w / 2 - 0.02, r * 0.55)]
    lathe(P, at(x, r, z), "rubber", "gear", n=40); lathe([(-w * 0.42, 0), (-w * 0.42, r * 0.2), (-w * 0.30, r * 0.26), (-w * 0.28, r * 0.48), (-w * 0.45, r * 0.56), (w * 0.45, r * 0.56), (w * 0.28, r * 0.48), (w * 0.30, r * 0.26), (w * 0.42, r * 0.2), (w * 0.42, 0)], at(x, r, z), "plate", "gear", n=32)
    for i in range(8): a = 2 * pi * i / 8; lathe([(-w * 0.31, 0.0), (-w * 0.31, 0.012), (w * 0.31, 0.012), (w * 0.31, 0.0)], at(x, r + cos(a) * r * 0.38, z + sin(a) * r * 0.38), "steel", "gear", n=8)
def legs(main=(0.9, 0.34, 2.0), nose=(0, 0.33, -3.6), r=0.34, top=1.45, w=0.21):
    for s in (-1, 1):
        x, y, z = main; x *= s; i = x - s * (w / 2 + 0.05)
        tyre(x, r, z, w); bar((x, y, z), (i - s * 0.02, y, z), 0.035, "steel", "gear"); bar((i, y - 0.03, z), (i, y + 0.42, z + 0.03), 0.032, "bright", "gear", n=16); bar((i, y + 0.36, z + 0.03), (i, top + 0.1, z + 0.1), 0.055, "plate", "gear", n=16)
        bar((i, y + 0.45, z), (i, top, z - 0.62), 0.024, "plate", "gear"); bar((i, y + 0.55, z), (i - s * 0.34, top, z + 0.05), 0.022, "plate", "gear"); tube([at(i + 0.03, y + 0.02, z + 0.05), at(i + 0.05, y + 0.3, z + 0.12), at(i + 0.03, top, z + 0.12)], 0.008, "rubber", "gear")
        bar((i, y + 0.12, z + 0.05), (i, y + 0.28, z + 0.17), 0.014, "steel", "gear"); bar((i, y + 0.28, z + 0.17), (i, y + 0.42, z + 0.07), 0.014, "steel", "gear")
        block((x + s * 0.10, top - 0.36, z + 0.02), (0.016, 0.60, 0.72), "paint", "gear", 0.006); block((x + s * 0.09, top - 0.36, z + 0.02), (0.010, 0.54, 0.66), "plate", "gear", 0.004)
    x, y, z = nose; tyre(x, r * 0.95, z, 0.17); bar((x - 0.12, y, z), (x + 0.12, y, z), 0.028, "steel", "gear")
    for s in (-1, 1): bar((s * 0.115, y, z), (s * 0.10, y + 0.42, z + 0.03), 0.018, "plate", "gear"); block((s * 0.27, top - 0.34, z + 0.25), (0.014, 0.42, 1.0), "paint", "gear", 0.005)
    bar((-0.11, y + 0.42, z + 0.03), (0.11, y + 0.42, z + 0.03), 0.022, "plate", "gear"); bar((0, y + 0.40, z + 0.03), (0, y + 0.72, z + 0.05), 0.030, "bright", "gear", n=16); bar((0, y + 0.66, z + 0.05), (0, top + 0.1, z + 0.1), 0.05, "plate", "gear", n=16); bar((0, y + 0.7, z + 0.05), (0, top, z + 0.75), 0.022, "plate", "gear")
    for s in (-1, 1): spin([(0.05, 0.0), (0.045, 0.045), (0.0, 0.062), (-0.03, 0.066), (-0.03, 0.056)], (s * 0.09, y + 0.72, z - 0.05), "plate", "gear", 20); spin([(-0.022, 0.056), (-0.030, 0.03), (-0.033, 0.0)], (s * 0.09, y + 0.72, z - 0.05), "lens", "gear", 20)
TOP = [[-3.55, 0.16, 0.05, 2.28], [-3.05, 0.36, 0.42, 2.26], [-2.4, 0.43, 0.72, 2.28], [-1.7, 0.42, 0.72, 2.3], [-1.05, 0.31, 0.44, 2.36]]
TOP2 = [[-3.55, 0.16, 0.05, 2.28], [-3.05, 0.36, 0.42, 2.26], [-2.4, 0.43, 0.74, 2.28], [-1.55, 0.45, 0.88, 2.3], [-0.7, 0.44, 0.88, 2.32], [0.0, 0.38, 0.7, 2.36], [0.5, 0.31, 0.46, 2.38]]
def well(z, two=False): # half width of the opening the pilot sits in, or nothing in front of and behind it
    T = TOP2 if two else TOP; return spline([t[0] for t in T], [t[1] for t in T])(z) - 0.03 if -2.98 < z < (0.18 if two else -1.18) else -1
def tub(w, z0, z1, floor, top, part="canopy"): # its walls and floor
    n = max(2, int((z1 - z0) / 0.2)); d = (z1 - z0) / n
    for i in range(n):
        z = z0 + d * (i + 0.5); x = w(z) if callable(w) else w
        for s in (-1, 1): block((s * (x + 0.012), (floor + top) / 2, z), (0.024, top - floor, d + 0.01), "plastic", part, 0.0)
        block((0, floor, z), (x * 2 + 0.05, 0.03, d + 0.01), "plastic", part, 0.0)
    for z in (z0, z1): x = w(min(max(z, z0 + 0.01), z1 - 0.01)) if callable(w) else w; block((0, (floor + top) / 2 - 0.02, z), (x * 2 + 0.05, top - floor - 0.04, 0.03), "plastic", part, 0.0)
def hood(two=False):
    """The clear bubble, its frames, and what shows through it."""
    T = TOP2 if two else TOP; zs = [t[0] for t in T]; f = [spline(zs, [t[i] for t in T]) for i in (1, 2, 3)]; a, b = zs[0], zs[-1]; N = 40
    dome = lambda z, g=0.0, n=28: ring(0, f[2](z), z, f[0](z) + g, f[1](z) + g, 2.1, n, 0, pi, False)
    surf([dome(a + (b - a) * i / N) for i in range(N + 1)], "tint" if False else "glass", "glass", closed=False, smooth=80)
    for z, w in [(-3.02, 0.030), (b - 0.03, 0.045)] + ([(-0.93, 0.030)] if two else [(-2.0, 0.014)]):
        P = [dome(z - w, 0.003), dome(z - w, 0.014), dome(z + w, 0.014), dome(z + w, 0.003)]; surf(P, "gloss", "canopy", closed=False, smooth=30)
    for s in (-1, 1): # rail along the bottom, with its catches
        P = []
        for i in range(N + 1): z = a + (b - a) * i / N; x = f[0](z); y = f[2](z); P.append([at(s * (x - 0.02), y - 0.05, z), at(s * (x + 0.028), y - 0.05, z), at(s * (x + 0.022), y + 0.022, z), at(s * (x - 0.008), y + 0.026, z)])
        surf(P, "paint", "canopy")
    tub(lambda z: well(z, two), -2.97, 0.17 if two else -1.19, 1.42, 2.25)
    for s in (-1, 0, 1): x = s * 0.24; y = f[2](-3.02) + f[1](-3.02) * (1 - (x / f[0](-3.02)) ** 2) ** 0.5 - 0.045; block((x, y, -2.985), (0.10, 0.045, 0.022), "gloss", "canopy", 0.008); block((x, y, -2.972), (0.09, 0.036, 0.003), "lens", "canopy", 0.001) # mirrors
    for o in ([0.0] if not two else [0.0, 1.36]): # shade over the instruments, sight glass
        w = f[0](-2.75 + o); y = f[2](-2.75 + o); block((0, y + 0.10 + o * 0.1, -2.86 + o), (w * 1.55, 0.16, 0.30), "seat", "dash%d" % (o > 0), 0.05, taper=(0.72, 0.8))
        for s in (-1, 1): bar((s * 0.07, y + 0.17 + o * 0.1, -2.83 + o), (s * 0.085, y + 0.38 + o * 0.1, -2.76 + o), 0.007, "steel", "dash%d" % (o > 0))
        block((0, y + 0.29 + o * 0.1, -2.79 + o), (0.15, 0.17, 0.006), "screen", "dash%d" % (o > 0), 0.002)
        for s in (-1, 1): bar((s * 0.13, 2.2 + o * 0.09, -1.62 + o), (s * 0.13, 2.86 + o * 0.09, -1.70 + o), 0.018, "steel", "canopy"); 
        block((0, 2.45 + o * 0.09, -1.63 + o), (0.34, 0.66, 0.08), "seat", "canopy", 0.03)
def radome(z, two=False): return lambda c: None if c.z > 1.9 and abs(c.x) < well(-c.y, two) else "plastic" if -c.y < z else "paint"
def probe(z, y, l=0.6, r=0.012): spin([(0, r * 1.7), (-l * 0.45, r * 1.2), (-l * 0.46, r * 0.6), (-l, r * 0.45), (-l - 0.01, 0)], (0, y, z), "steel", "canopy", 14)
def throat(P): # a tube seen from the inside
    o = surf(P, "under", "hull", caps=(False, True)); V = [v.co for v in o.data.vertices]; c = sum(V, Vector()) / len(V)
    if sum((p.center - c).dot(p.normal) * p.area for p in o.data.polygons) > 0: o.data.flip_normals()
def shell(P): # and one seen from outside
    o = surf(P, "paint", "hull", caps=(False, True)); V = [v.co for v in o.data.vertices]; c = sum(V, Vector()) / len(V)
    if sum((p.center - c).dot(p.normal) * p.area for p in o.data.polygons) < 0: o.data.flip_normals()
def intake(x0, x1, y0, y1, z, back, e=5.0, rake=0.3):
    """A square mouth on each side with a dark throat, running back into the body."""
    for s in (-1, 1):
        cx, w, cy, h = s * (x0 + x1) / 2, (x1 - x0) / 2, (y0 + y1) / 2, (y1 - y0) / 2; n = 40
        def sec(t, k=0.0, tuck=0.0): # leans back towards the bottom
            q = ring(cx - s * tuck * w * 0.8, cy + tuck * h * 0.1, 0, w * (1 - tuck * 0.15) + k, h * (1 - tuck * 0.12) + k, e, n); zz = z + (back - z) * t
            return [Vector((p.x, p.y - zz - (rake * (cy + h - p.z) / (2 * h) if t < 0.99 else 0) * (1 - t), p.z)) for p in q]
        shell([sec(i / 14, 0.0, (i / 14) ** 2 * 1.0) for i in range(15)]); surf([sec(0, 0.0), sec(-0.012, -0.012), sec(0, -0.026)], "steel", "hull", caps=(False, False)); throat([sec(0, -0.026), sec(0.12, -0.04), sec(0.38, -0.07, 0.25)])
        block((s * (x0 - 0.035), cy + 0.02, z + 0.18), (0.05, h * 1.8, 0.5), "steel", "hull", 0.015)
def pylon(x, z, y, l=1.1):
    for s in (-1, 1): wing([[y - 0.2, 0, 0, 0, 0]] if False else [[s * x, y + 0.24, z - l * 0.55, z + l * 0.5, 0.085], [s * x, y - 0.17, z - l * 0.36, z + l * 0.42, 0.075]], "paint", mirror=False, span=2); block((s * x, y - 0.18, z), (0.05, 0.05, l * 0.7), "steel", "hull", 0.01)
def tips(x, y, z):
    for s, m in ((-1, "red"), (1, "amber")): body([[z - 0.13, 0.01, 0.01, y], [z - 0.07, 0.03, 0.03, y], [z + 0.09, 0.028, 0.028, y], [z + 0.15, 0.008, 0.008, y]], m, x=s * x, n=12, step=0.05)
def bits(z0=-4.6, belly=1.1, back=2.62):
    """Aerials, vents, and probes that every jet carries."""
    wing([[0, back - 0.05, 0.75, 1.10, 0.03], [0, back + 0.24, 0.93, 1.12, 0.02]], "paint", mirror=False, span=2); wing([[0, belly + 0.08, -0.6, -0.2, 0.03], [0, belly - 0.20, -0.42, -0.2, 0.02]], "plastic", mirror=False, span=2)
    for s in (-1, 1): bar((s * 0.36, 1.92, z0), (s * 0.46, 1.95, z0 - 0.02), 0.010, "steel", "canopy"); bar((s * 0.46, 1.95, z0 + 0.0), (s * 0.46, 1.95, z0 - 0.16), 0.009, "steel", "canopy")
def blend(rows, y=1.77, e=2.0): body([[z, w, h, y, e] for z, w, h in rows], n=64)
def dress(nose, root, fin=None, flap=(), trail=(), brake=None, hook=None, chaff=None):
    """The small things that make a real one look real. nose: (half width, height, z) for the formation light. root: (x, y, z) on the body behind the wing. fin: (x, y, z). flap: hinge fairings under the wing (x, y, z). trail: static wicks on the back edges (x, y, z)."""
    for s in (-1, 1):
        x, y, z = nose; block((s * x, y, z), (0.012, 0.055, 0.62), "screen", "canopy", 0.004); x, y, z = root; block((s * x, y, z), (0.012, 0.055, 0.70), "screen", "hull", 0.004)
        spin([(0, .022), (-0.06, .018), (-0.13, 0)], (s * (nose[0] - .05), nose[1] - .22, nose[2] - .55), "steel", "canopy", 12) # angle of attack cone
        for x, y, z in flap: body([[z - .42, .012, .012, y], [z - .22, .045, .055, y - .02], [z + .10, .050, .065, y - .03], [z + .46, .010, .012, y - .01]], x=s * x, n=16, step=.12)
        for x, y, z in trail: bar((s * x, y, z - .02), (s * x, y + .004, z + .15), .004, "plastic", n=5)
        if fin: x, y, z = fin; block((s * x if x else s * .035, y, z), (0.010, 0.42, 0.055), "screen", "hull", 0.003)
        if chaff: # flare launchers: a grid of little square lids
            x, y, z = chaff; block((s * x, y, z), (.20, .012, .34), "steel", "hull", .003); [block((s * x + (i - 1.5) * .045, y - .007, z + (j - 2.5) * .052), (.034, .008, .040), "caliper" if (i * 3 + j) % 7 == 0 else "under", "hull", .002) for i in range(4) for j in range(6)]
    if brake: # the airbrake: its edges and two hinge bumps
        y, z, w, l = brake
        for a, b in (((-w, z), (w, z)), ((-w, z + l), (w, z + l)), ((-w, z), (-w, z + l)), ((w, z), (w, z + l))): bar((a[0], y, a[1]), (b[0], y, b[1]), .006, "under", n=6)
        for x in (-w * .55, w * .55): block((x, y + .012, z), (.05, .035, .12), "paint", "hull", .012)
    if hook: y, z = hook; bar((0, y, z), (0, y - .08, z + 1.05), .030, "steel", n=12); block((0, y - .10, z + 1.09), (.08, .05, .10), "rim", "hull", .012); [block((0, y - .012 * i, z + .1 + i * .15), (.066, .066, .06), "plate" if i % 2 else "under", "hull", .004) for i in range(6)]
def gun(x, y, z, l=0.7):
    body([[z - l * 0.6, 0.02, 0.02, y], [z - l * 0.3, 0.075, 0.07, y], [z + l * 0.5, 0.07, 0.06, y], [z + l, 0.01, 0.01, y]], "steel", x=x, n=16, step=0.1); spin([(0, 0.0), (0.0, 0.034), (0.08, 0.036)], (x, y, z - l * 0.45), "under", n=14)

def fighter():
    N = [[-6.45, 0.02, 0.02, 1.7], [-6.0, 0.17, 0.16, 1.71], [-5.2, 0.34, 0.33, 1.73], [-4.4, 0.47, 0.46, 1.75], [-3.4, 0.6, 0.6, 1.76], [-2.2, 0.72, 0.66, 1.75], [-0.8, 0.82, 0.68, 1.76]]
    body(N, part="canopy", pick=radome(-5.0)); probe(-6.42, 1.7); body([[-0.8, 0.82, 0.68, 1.76, 2.0], [1.0, 0.98, 0.64, 1.75, 2.4], [3.2, 1.0, 0.6, 1.75, 2.6], [5.1, 0.95, 0.5, 1.75, 2.7]])
    body([[-1.05, 0.3, 0.42, 2.34], [-0.2, 0.36, 0.44, 2.3], [2.4, 0.3, 0.34, 2.18], [4.7, 0.06, 0.08, 2.05]]); intake(0.74, 1.28, 1.27, 2.12, -1.85, 2.4)
    wing([[0.85, 1.8, -1.0, 3.9, 0.22], [4.5, 1.76, 2.05, 3.35, 0.07]], hinge=[(0.18, 0.55, 0.78), (0.58, 0.95, 0.76)]); wing([[0.62, 1.95, -2.9, -0.6, 0.07], [1.28, 1.86, -1.0, -0.55, 0.03]]); wing([[0.8, 1.72, 4.3, 5.9, 0.12], [2.75, 1.66, 5.5, 6.35, 0.04]])
    wing([[0.72, 2.0, 2.9, 5.3, 0.13], [1.25, 3.72, 4.6, 5.65, 0.05]], hinge=(0.15, 0.85, 0.72))
    for s in (-1, 1): body([[3.2, 0.50, 0.52, 1.75], [5.12, 0.49, 0.49, 1.75]], x=s * 0.48); nozzle(s * 0.48, 1.75, 5.12, 0.47); block((s * 4.53, 1.76, 2.35), (0.07, 0.10, 2.0), "steel", "hull", 0.02)
    pylon(3.4, 1.7, 1.66); pylon(2.3, 1.5, 1.66); tips(4.57, 1.76, 1.25)
    blend([[-3.6, .30, .02], [-2.4, .82, .05], [-1.0, 1.30, .12], [1.0, 1.55, .20], [3.4, 1.45, .17], [5.0, 1.0, .05]], 1.80); dress((.44, 1.78, -4.35), (1.005, 1.75, 2.6), (1.15, 3.1, 4.95), [(2.0, 1.66, 3.3), (3.3, 1.68, 3.1)], [(3.0, 1.75, 3.62), (3.5, 1.75, 3.52), (4.0, 1.75, 3.44), (2.3, 1.68, 6.24), (2.6, 1.67, 6.32)], (2.36, 1.9, .30, 1.1), (1.28, 3.7), (.62, 1.18, 2.6)); gun(-0.62, 2.14, -2.5); bits()
def viper(two=False):
    N = [[-6.3, 0.02, 0.02, 1.78], [-5.9, 0.15, 0.14, 1.78], [-5.1, 0.32, 0.31, 1.78], [-4.3, 0.47, 0.46, 1.78], [-3.4, 0.58, 0.58, 1.78], [-2.2, 0.68, 0.64, 1.77], [-0.8, 0.74, 0.68, 1.76]]
    if not two: body(N, part="canopy", pick=radome(-5.0)); probe(-6.27, 1.78)
    else: # in three pieces, so that each seat only hides the part it sits in
        f = [spline([r[0] for r in N], [r[i] for r in N]) for i in (1, 2, 3)]; cut = lambda a, b: [[z] + [g(z) for g in f] for z in [a + (b - a) * i / 10 for i in range(11)]]
        body(cut(-6.3, -3.15), pick=radome(-5.0, True)); body(cut(-3.15, -1.75), part="mid", pick=radome(-9, True)); body(cut(-1.75, -0.8), part="canopy", pick=radome(-9, True)); probe(-6.27, 1.78)
    body([[-0.8, 0.74, 0.68, 1.76], [1.0, 0.9, 0.7, 1.74], [3.2, 0.82, 0.68, 1.75], [5.32, 0.63, 0.62, 1.78]], pick=radome(-9, two))
    body([[-1.05, 0.3, 0.42, 2.34], [-0.2, 0.36, 0.44, 2.3], [2.4, 0.26, 0.36, 2.25], [4.6, 0.06, 0.10, 2.2]] if not two else [[0.45, 0.31, 0.5, 2.36], [1.3, 0.38, 0.52, 2.32], [3.0, 0.32, 0.46, 2.27], [4.6, 0.10, 0.18, 2.24]])
    P = [ring(0, 1.02, -2.3, 0.56, 0.30, 2.6), ring(0, 1.03, -1.8, 0.58, 0.32, 2.5), ring(0, 1.1, -1.0, 0.60, 0.36, 2.4), ring(0, 1.2, 0.3, 0.60, 0.40, 2.3), ring(0, 1.32, 1.6, 0.54, 0.38, 2.2), ring(0, 1.45, 3.0, 0.3, 0.2)] # the big mouth under the belly
    shell(P); surf([ring(0, 1.02, -2.3, 0.56, 0.30, 2.6), ring(0, 1.02, -2.33, 0.548, 0.288, 2.6), ring(0, 1.02, -2.3, 0.535, 0.275, 2.6)], "steel", "hull", caps=(False, False)); throat([ring(0, 1.02, -2.3, 0.535, 0.275, 2.6), ring(0, 1.06, -1.2, 0.46, 0.24, 2.3)])
    wing([[0.72, 1.78, -0.7, 3.4, 0.19], [4.0, 1.76, 2.05, 3.15, 0.055]], hinge=(0.14, 0.72, 0.77)); wing([[0.55, 1.95, -2.9, -0.6, 0.07], [0.98, 1.86, -0.9, -0.55, 0.03]]); wing([[0.6, 1.68, 4.2, 5.7, 0.1], [2.45, 1.56, 5.3, 6.1, 0.04]])
    wing([[0, 2.2, 2.1, 5.8, 0.15], [0, 2.65, 3.3, 5.82, 0.13], [0, 4.75, 4.75, 5.86, 0.06]], mirror=False, hinge=(0.35, 0.93, 0.76)); wing([[0.45, 1.3, 3.8, 4.7, 0.05], [0.75, 0.85, 4.3, 4.85, 0.03]])
    nozzle(0, 1.78, 5.32, 0.6); tips(4.05, 1.76, 1.85)
    blend([[-3.3, .30, .02], [-2.2, .78, .05], [-0.9, 1.15, .13], [0.8, 1.42, .24], [3.0, 1.30, .22], [4.4, 1.02, .14], [5.35, .78, .06]], 1.79); dress((.44, 1.80, -4.3), (.86, 1.95, 2.2), (0, 3.7, 5.2), [(1.7, 1.67, 3.05), (2.9, 1.70, 3.0)], [(2.6, 1.77, 3.22), (3.1, 1.77, 3.2), (3.6, 1.76, 3.17), (1.9, 1.60, 5.95), (2.2, 1.58, 6.03)], None, (1.10, 3.9), (.52, 1.12, 3.3))
    for s in (-1, 1): body([[4.1, .10, .10, 1.72], [4.9, .17, .13, 1.70], [5.9, .15, .035, 1.70], [6.02, .14, .012, 1.70]], x=s * .74, n=24); bar((s * .66, 1.70, 5.55), (s * .84, 1.70, 5.55), .006, "under")
    body([[4.7, .10, .16, 2.42], [5.3, .13, .19, 2.42], [6.05, .10, .15, 2.42], [6.12, .04, .06, 2.42]], n=24) # the box under the rudder
    gun(-0.66, 2.05, -2.5, 0.6); pylon(2.5, 1.9, 1.62); bits(-4.4, 0.75)
    for s in (-1, 1): block((s * 4.03, 1.76, 2.55), (0.06, 0.09, 1.9), "steel", "hull", 0.02)
def arrow():
    body([[-8.1, 0.02, 0.02, 1.72], [-7.5, 0.13, 0.13, 1.72], [-6.4, 0.27, 0.27, 1.73], [-5.0, 0.42, 0.42, 1.75], [-3.4, 0.58, 0.59, 1.76], [-2.2, 0.68, 0.65, 1.75], [-0.8, 0.8, 0.68, 1.76]], part="canopy", pick=radome(-6.2)); probe(-8.07, 1.72, 0.9)
    body([[-0.8, 0.8, 0.68, 1.76, 2.0], [1.5, 1.05, 0.66, 1.75, 2.5], [4.4, 1.12, 0.6, 1.75, 2.7], [6.38, 1.0, 0.54, 1.75, 2.7]]); body([[-1.05, 0.3, 0.42, 2.34], [0.5, 0.34, 0.44, 2.28], [3.4, 0.24, 0.34, 2.2], [5.8, 0.05, 0.08, 2.1]]); intake(0.74, 1.32, 1.2, 2.12, -1.8, 3.0)
    for s in (-1, 1): spin([(-0.55, 0.0), (0.0, 0.17), (0.35, 0.25), (0.8, 0.2)], (s * 1.0, 1.68, -1.6), "steel"); nozzle(s * 0.52, 1.75, 6.38, 0.5); body([[4.6, 0.52, 0.54, 1.75], [6.38, 0.52, 0.52, 1.75]], x=s * 0.52)
    wing([[0.95, 1.6, -2.2, 5.5, 0.24], [4.6, 1.54, 4.15, 5.35, 0.05]], hinge=[(0.12, 0.5, 0.90), (0.52, 0.92, 0.84)]); wing([[0.6, 2.05, -3.35, -2.2, 0.06], [1.75, 2.12, -2.55, -2.1, 0.03]]); wing([[0, 2.1, 1.9, 6.4, 0.15], [0, 2.4, 2.4, 6.4, 0.13], [0, 5.0, 5.0, 6.3, 0.06]], mirror=False, hinge=(0.35, 0.93, 0.80))
    tips(4.63, 1.54, 4.3)
    blend([[-3.8, .30, .02], [-2.4, .90, .06], [-0.6, 1.45, .14], [2.0, 1.75, .20], [4.6, 1.6, .15], [6.0, 1.1, .04]], 1.70); dress((.40, 1.78, -5.2), (1.13, 1.78, 3.2), (0, 3.6, 5.7), [(1.9, 1.44, 5.2), (3.2, 1.45, 5.0)], [(2.6, 1.56, 5.6), (3.2, 1.55, 5.55), (3.8, 1.55, 5.5)], (2.40, 2.0, .26, 1.0), None, (.60, 1.12, 3.4))
    [pylon(a, b, 1.40, 0.8) for a, b in ((1.7, 1.6), (2.4, 2.6), (3.1, 3.5), (3.8, 4.3))]; gun(-0.6, 2.1, -2.7); bits(-5.2)
def titan():
    body([[-7.2, 0.02, 0.02, 1.7], [-6.7, 0.2, 0.19, 1.71], [-5.6, 0.41, 0.4, 1.73], [-4.6, 0.55, 0.54, 1.75], [-3.4, 0.68, 0.64, 1.76], [-2.2, 0.8, 0.68, 1.75], [-0.8, 0.95, 0.68, 1.76]], part="canopy", pick=radome(-5.6)); probe(-7.17, 1.7, 0.75)
    body([[-0.8, 0.95, 0.68, 1.76, 2.0], [1.2, 1.5, 0.52, 1.82, 2.3], [4.0, 1.62, 0.44, 1.84, 2.4], [6.5, 1.3, 0.24, 1.9, 2.4]]); body([[-1.05, 0.3, 0.42, 2.34], [0.2, 0.42, 0.44, 2.28], [3.4, 0.36, 0.34, 2.2], [6.2, 0.08, 0.10, 2.0]]); intake(0.86, 1.72, 1.02, 2.1, -1.8, 3.2)
    for s in (-1, 1): body([[2.2, 0.60, 0.58, 1.58], [4.6, 0.64, 0.62, 1.62], [6.82, 0.58, 0.58, 1.68]], x=s * 1.02); nozzle(s * 1.02, 1.68, 6.82, 0.56); gun(s * 0.72, 2.12, -2.5)
    body([[5.8, 0.2, 0.16, 1.85], [7.6, 0.14, 0.12, 1.85], [8.1, 0.02, 0.02, 1.85]], n=24)
    wing([[1.45, 1.92, -1.2, 4.0, 0.27], [6.1, 1.88, 2.5, 4.05, 0.08]], hinge=[(0.08, 0.5, 0.78), (0.53, 0.93, 0.78)]); wing([[0.7, 2.05, -3.5, -0.9, 0.08], [1.5, 1.98, -1.2, -0.8, 0.04]]); wing([[1.6, 1.75, 5.2, 7.3, 0.14], [4.0, 1.68, 6.7, 7.8, 0.05]]); wing([[1.5, 2.0, 3.7, 6.7, 0.15], [1.75, 4.6, 5.6, 7.1, 0.06]], hinge=(0.2, 0.9, 0.74))
    tips(6.15, 1.88, 2.7)
    blend([[-3.4, .40, .03], [-2.2, .95, .07], [-0.8, 1.70, .16], [1.4, 2.10, .24], [4.0, 2.00, .20], [6.2, 1.5, .06]], 1.88); dress((.52, 1.78, -4.5), (1.60, 2.0, 3.0), (1.70, 3.5, 5.9), [(2.8, 1.76, 3.9), (4.4, 1.78, 3.9)], [(4.0, 1.9, 4.12), (4.7, 1.9, 4.12), (5.4, 1.89, 4.12), (3.2, 1.71, 7.72), (3.7, 1.70, 7.82)], (2.42, .6, .40, 2.1), (1.2, 5.0), (.45, 1.28, 3.6)); [pylon(a, b, 1.76) for a, b in ((2.6, 1.6), (3.6, 2.2), (4.6, 2.8))]; bits(-5.0)
def shade():
    e = 1.45
    body([[-6.6, 0.02, 0.02, 1.72], [-5.4, 0.42, 0.24, 1.76], [-4.2, 0.72, 0.42, 1.8], [-3.2, 0.9, 0.56, 1.8], [-2.0, 1.05, 0.62, 1.78], [-0.8, 1.2, 0.62, 1.76]], part="canopy", e=e, pick=radome(-5.3)); body([[-0.8, 1.2, 0.62, 1.76], [1.2, 1.5, 0.6, 1.74], [3.6, 1.45, 0.5, 1.74], [5.7, 1.1, 0.3, 1.76]], e=e)
    body([[-1.05, 0.31, 0.46, 2.32], [0.4, 0.44, 0.34, 2.2], [3.0, 0.36, 0.2, 2.1], [5.0, 0.06, 0.05, 2.0]], e=1.7); intake(0.92, 1.6, 1.3, 2.0, -1.8, 2.6, e=2.6, rake=0.6)
    wing([[1.1, 1.76, -1.7, 4.3, 0.22], [4.55, 1.74, 2.2, 3.1, 0.045]], hinge=[(0.15, 0.55, 0.82), (0.58, 0.95, 0.78)]); wing([[1.0, 1.72, 4.0, 5.9, 0.1], [2.9, 1.7, 5.2, 6.2, 0.04]]); wing([[0.95, 1.9, 3.3, 5.5, 0.11], [2.15, 3.55, 4.9, 6.1, 0.05]], hinge=(0.2, 0.9, 0.75))
    for s in (-1, 1): # flat, saw-edged tailpipes, and the doors of the missile bay
        surf([ring(s * 0.45, 1.76, 5.3, 0.42, 0.26, 4), ring(s * 0.45, 1.76, 5.9, 0.37, 0.19, 5), ring(s * 0.45, 1.76, 6.36, 0.34, 0.14, 6)], "carbon", "hull", caps=(False, False)); surf([ring(s * 0.45, 1.76, 6.36, 0.34, 0.14, 6), ring(s * 0.45, 1.76, 6.34, 0.325, 0.125, 6), ring(s * 0.45, 1.76, 5.6, 0.30, 0.12, 6)], "under", "hull", caps=(False, True))
    tips(4.53, 1.74, 2.4)
    blend([[-3.6, .45, .03], [-2.0, 1.25, .08], [-0.4, 1.80, .16], [1.8, 2.05, .20], [4.2, 1.75, .14], [5.8, 1.2, .04]], 1.76, 1.7)
    for s in (-1, 1): # saw-toothed doors
        for z0, x0 in ((-1.0, .30), (1.9, .30)):
            q = [(x0, z0), (x0 + .25, z0 - .12), (x0 + .50, z0), (x0 + .50, z0 + 2.4), (x0 + .25, z0 + 2.52), (x0, z0 + 2.4), (x0, z0)]
            [bar((s * a[0], 1.145, a[1]), (s * b[0], 1.145, b[1]), .005, "under", n=5) for a, b in zip(q, q[1:])]
def boar():
    body([[-6.25, 0.12, 0.12, 1.62], [-5.9, 0.42, 0.42, 1.64], [-5.0, 0.6, 0.6, 1.7], [-3.4, 0.7, 0.68, 1.74], [-2.2, 0.76, 0.7, 1.74], [-0.8, 0.8, 0.72, 1.74]], part="canopy"); body([[-0.8, 0.8, 0.72, 1.74], [2.0, 0.8, 0.72, 1.74], [4.6, 0.62, 0.56, 1.86], [7.6, 0.20, 0.22, 2.05], [7.8, 0.04, 0.05, 2.06]]); body([[-1.05, 0.3, 0.42, 2.34], [0.4, 0.4, 0.34, 2.24], [4.0, 0.2, 0.2, 2.2]])
    spin([(0.6, 0.2), (0.0, 0.2), (-0.35, 0.19), (-0.4, 0.17), (-0.4, 0.0)], (0, 1.42, -6.1), "steel", "canopy") # the cannon is as long as a car
    for i in range(7): a = 2 * pi * i / 7; spin([(0.1, 0.036), (-0.72, 0.036), (-0.72, 0.024), (-0.6, 0.022), (-0.6, 0)], (cos(a) * 0.115, 1.42 + sin(a) * 0.115, -6.4), "carbon", "canopy", 14)
    spin([(-0.02, 0.165), (0.02, 0.165), (0.02, 0.0)], (0, 1.42, -6.98), "steel", "canopy", 24)
    for s in (-1, 1):
        body([[1.42, 0.60, 0.60, 2.95], [1.7, 0.68, 0.68, 2.95], [2.3, 0.72, 0.72, 2.95], [3.4, 0.68, 0.68, 2.95], [4.5, 0.48, 0.48, 2.95]], x=s * 1.25, caps=(False, False)); spin([(0.0, 0.60), (-0.035, 0.585), (0.0, 0.565), (0.35, 0.53), (0.35, 0.0)], (s * 1.25, 2.95, 1.42), "steel"); spin([(-0.12, 0.0), (0.0, 0.10), (0.2, 0.17), (0.34, 0.18)], (s * 1.25, 2.95, 1.42), "bright")
        for i in range(24): a = 2 * pi * i / 24; wing([[0, 0, 0, 0, 0]] * 2, mirror=False) if False else box((0.055, 0.012, 0.36), at(s * 1.25 + sin(a) * 0.35, 2.95 + cos(a) * 0.35, 1.70), "rim", "hull", rot=(0, degrees_(a), 28), bev=0.0)
        spin([(4.5 - 1.42, 0.48), (4.62 - 1.42, 0.45), (4.60 - 1.42, 0.43), (3.9 - 1.42, 0.40), (3.9 - 1.42, 0)], (s * 1.25, 2.95, 1.42), "carbon"); spin([(4.1 - 1.42, 0.24), (4.75 - 1.42, 0.12), (4.95 - 1.42, 0.0)], (s * 1.25, 2.95, 1.42), "steel")
        wing([[s * 0.5, 2.3, 1.9, 4.1, 0.24], [s * 1.05, 2.6, 2.0, 3.9, 0.22]], mirror=False, span=3); body([[0.4, 0.05, 0.05, 1.3], [0.9, 0.22, 0.26, 1.24], [2.2, 0.22, 0.26, 1.24], [2.9, 0.04, 0.05, 1.3]], x=s * 0.95, n=24)
        for x in (2.6, 3.7):
            spin([(-0.76, 0.20), (-0.74, 0.225), (0.6, 0.225), (0.76, 0.17), (0.76, 0)], (s * x, 1.08, 0.9), "canvas"); spin([(-0.75, 0.20), (-0.70, 0.20), (-0.70, 0)], (s * x, 1.08, 0.9), "under")
            for i in range(7): a = 2 * pi * i / 6; k = 0 if i == 6 else 0.13; spin([(-0.76, 0.045), (-0.76, 0.036), (-0.70, 0.034)], (s * x + cos(a) * k, 1.08 + sin(a) * k, 0.9), "steel", n=14)
        block((s * 7.13, 1.80, 1.2), (0.09, 0.36, 1.5), "paint2", "hull", 0.04)
    wing([[0.6, 1.5, -0.1, 2.5, 0.36], [2.6, 1.5, 0.05, 2.4, 0.32], [7.1, 1.86, 0.5, 1.95, 0.15]], hinge=[(0.1, 0.48, 0.74), (0.55, 0.96, 0.72)]); wing([[0.0, 2.08, 6.3, 7.8, 0.17], [2.75, 2.08, 6.35, 7.75, 0.13]], hinge=(0.1, 0.95, 0.66)); wing([[2.76, 1.72, 6.1, 7.95, 0.12], [2.78, 3.78, 6.7, 7.85, 0.09]], hinge=(0.15, 0.9, 0.68))
    tips(7.19, 1.86, 0.6); [pylon(x, 1.1, 1.46) for x in (2.6, 3.7, 4.9)]; bits(-4.8); dress((.62, 1.80, -4.6), (.80, 1.80, 2.6), None, [(1.8, 1.36, 2.3), (4.2, 1.56, 2.2), (5.6, 1.66, 2.1)], [(5.8, 1.76, 2.12), (6.4, 1.8, 2.05), (1.5, 2.08, 7.78), (2.2, 2.08, 7.77)], None, None, (.40, 1.03, 3.0))
degrees_ = lambda a: a * 180 / pi
KIND = {"Fighter jet": fighter, "Viper light fighter": viper, "Viper twin-seat": lambda: viper(True), "Arrow interceptor": arrow, "Titan heavy fighter": titan, "Shade stealth jet": shade, "Boar ground attacker": boar}
def missile():
    spin([(-1.41, 0.0), (-1.40, 0.02), (-1.34, 0.045), (-1.24, 0.066), (-1.15, 0.0745)], (0, 0, 0), "lens"); spin([(-1.15, 0.075), (1.10, 0.075), (1.15, 0.07), (1.15, 0.05), (1.08, 0.045), (1.08, 0)], (0, 0, 0), "plate", n=28)
    for z, m in ((-0.95, "amber"), (-0.66, "amber"), (0.2, "caliper"), (0.72, "steel")): spin([(z, 0.0752), (z, 0.0765), (z + 0.05, 0.0765), (z + 0.05, 0.0752)], (0, 0, 0), m, n=28)
    for i in range(4):
        a = pi / 4 + pi / 2 * i; c, s = cos(a), sin(a); wing([[c * 0.07, s * 0.07, 0.76, 1.14, 0.02], [c * 0.28, s * 0.28, 1.0, 1.14, 0.008]], "plate", mirror=False, span=2); wing([[c * 0.07, s * 0.07, -1.0, -0.76, 0.016], [c * 0.20, s * 0.20, -0.86, -0.76, 0.006]], "steel", mirror=False, span=2)
def seat(x, y, z, part, m="seat", crew=True, harness=True):
    """y is the floor under it."""
    block((x, y + 0.40, z - 0.06), (0.46, 0.13, 0.46), m, part, 0.045); box((0.46, 0.12, 0.66), at(x, y + 0.76, z + 0.20), m, part, rot=(-8, 0, 0), bev=0.045); box((0.27, 0.09, 0.19), at(x, y + 1.20, z + 0.25), m, part, rot=(-8, 0, 0), bev=0.04)
    for s in (-1, 1):
        bar((x + s * 0.17, y, z + 0.12), (x + s * 0.17, y + 0.36, z + 0.05), 0.016, "steel", part); bar((x + s * 0.17, y, z - 0.18), (x + s * 0.17, y + 0.36, z - 0.18), 0.016, "steel", part)
        if harness: box((0.045, 0.008, 0.56), at(x + s * 0.10, y + 0.80, z + 0.125), "canvas", part, rot=(-8, 0, 0), bev=0.002)
def ejector(o, part): # the seat of a jet: rails, padding and a headrest box
    y, z = o * 0.09, o; block((0, 1.80 + y, -2.02 + z), (0.40, 0.14, 0.44), "seat", part, 0.04); block((0, 1.60 + y, -2.0 + z), (0.36, 0.34, 0.36), "plastic", part, 0.02)
    box((0.36, 0.13, 0.62), at(0, 2.32 + y, -1.77 + z), "seat", part, rot=(-9, 0, 0), bev=0.04); box((0.27, 0.15, 0.24), at(0, 2.71 + y, -1.72 + z), "plastic", part, rot=(-9, 0, 0), bev=0.03); box((0.20, 0.05, 0.16), at(0, 2.71 + y, -1.81 + z), "leather", part, rot=(-9, 0, 0), bev=0.02)
    for s in (-1, 1): box((0.045, 0.008, 0.50), at(s * 0.085, 2.36 + y, -1.845 + z), "canvas", part, rot=(-9, 0, 0), bev=0.002); tube([at(s * 0.05, 2.82 + y, -1.80 + z), at(s * 0.06, 2.86 + y, -1.86 + z), at(s * 0.01, 2.86 + y, -1.86 + z)], 0.008, "caliper", part, n=2)
def cabin(rings, levels, holes=(), glass=(), part=lambda z: "hull", inner=True, step=0.12, stop=(), e=3.0, lining="lining", thick=0.03):
    """A body whose openings have clean edges. levels: heights that openings start and end at. holes and glass: (front z, back z, low y, high y, narrowest x). part(z) says which piece of the machine it belongs to."""
    zs = [r[0] for r in rings]; f = [spline(zs, [r[i] if len(r) > i else e for r in rings]) for i in range(1, 5)]; Z = set(zs) | set(stop)
    for h in list(holes) + list(glass): Z |= {h[0], h[1]}
    a = zs[0]
    while a < zs[-1]: Z.add(round(a, 3)); a += step
    Z = sorted(Z); Z = [z for i, z in enumerate(Z) if i == 0 or z - Z[i - 1] > 0.004]
    def sec(z, k=0.0):
        w, h, cy, q = [g(z) for g in f]; w -= k; h -= k; side = []; lv = sorted(set(levels)); Y = [cy - h] + [min(max(l, cy - h), cy + h) for l in lv] + [cy + h]; ang = []
        for y0, y1 in zip(Y, Y[1:]):
            t0, t1 = [math.asin(max(-1, min(1, math.copysign(abs((y - cy) / h) ** (q / 2), y - cy)))) for y in (y0, y1)]; ang += [t0 + (t1 - t0) * i / 8 for i in range(8)]
        ang.append(pi / 2); side = [(abs(cos(t)) ** (2 / q) * w, cy + math.copysign(abs(sin(t)) ** (2 / q), sin(t)) * h) for t in ang]
        return [at(x, y, z) for x, y in side] + [at(-x, y, z) for x, y in reversed(side[1:-1])]
    def inside(c, L): return any(h[0] < -c.y < h[1] and h[2] < c.z < h[3] and abs(c.x) >= h[4] for h in L)
    groups = {}
    for za, zb in zip(Z, Z[1:]): groups.setdefault(part((za + zb) / 2), []).append((za, zb))
    for name, L in groups.items():
        zz = [L[0][0]] + [q[1] for q in L]; P = [sec(z) for z in zz]; first, last = zz[0] == Z[0], zz[-1] == Z[-1]
        surf(P, "paint", name, caps=(first, last), pick=lambda c: None if inside(c, holes) or inside(c, glass) else "paint", smooth=45)
        if inner:
            o = surf([sec(z, thick) for z in zz], lining, name, caps=(False, False), pick=lambda c: None if inside(c, holes) or inside(c, glass) else lining, smooth=45)
            c = sum((v.co for v in o.data.vertices), Vector()) / len(o.data.vertices); s = sum((p.center - c).dot(p.normal) * p.area for p in o.data.polygons)
            if s > 0: o.data.flip_normals()
        if any(inside((p + q) / 2, glass) for A, B in zip(P, P[1:]) for p, q in zip(A, B)): surf([sec(z, 0.008) for z in zz], "glass", "glass", caps=(False, False), pick=lambda c: "glass" if inside(c, glass) else None, smooth=80)
    skin = lambda z, y, s, o=0.0: (lambda w, h, cy, q: at(s * (w * max(0.0, 1 - abs(min(1, max(-1, (y - cy) / h))) ** q) ** (1 / q) + o), min(max(y, cy - h), cy + h), z))(*[g(z) for g in f])
    for h in list(holes) + list(glass): # a dark seal round every opening
        if h[4] > 0.1:
            for s in (-1, 1):
                N = 10; q = [skin(h[0] + (h[1] - h[0]) * i / N, h[2], s) for i in range(N)] + [skin(h[1], h[2] + (h[3] - h[2]) * i / N, s) for i in range(N)] + [skin(h[1] + (h[0] - h[1]) * i / N, h[3], s) for i in range(N)] + [skin(h[0], h[3] + (h[2] - h[3]) * i / N, s) for i in range(N)]
                tube(q, 0.013, "rubber", part((h[0] + h[1]) / 2), n=1, bend=0.0001, closed=True)
    return skin
def rotor(hub, R, n, tail, tr, tn=4, chord=0.46):
    x, y, z = hub
    lathe([(-0.12, 0.0), (-0.12, 0.17), (-0.05, 0.22), (0.04, 0.22), (0.10, 0.13), (0.16, 0.10), (0.18, 0.0)], at(x, y, z), "steel", "rotor", axis='z', n=28)
    for i in range(n):
        a = 2 * pi * i / n; M = lambda r, t, u: at(x + sin(a) * r + cos(a) * t, y + u, z - cos(a) * r + sin(a) * t); P = []
        rod(M(0.15, 0, 0), M(0.95, 0, 0.01), 0.055, "steel", "rotor"); rod(M(0.42, 0.14, -0.22), M(0.42, 0.14, 0.02), 0.014, "bright", "rotor"); rod(M(0.42, 0.0, 0.01), M(0.42, 0.15, 0.01), 0.022, "steel", "rotor")
        prof = [(c, t) for c, t in FOIL] + [(c, -t) for c, t in reversed(FOIL[:-1])]
        for k in range(22):
            u = k / 21; r = 0.85 + (R - 0.85) * u; c = chord * (0.55 + 0.45 * min(1, u * 9)) * (1 if u < 0.95 else 0.8); tw = radians(7 - 9 * u); dr = -0.18 * u * u; sw = 0.0 if u < 0.92 else (u - 0.92) * 2.2
            P.append([M(r, (q[0] - 0.3) * c * cos(tw) + q[1] * 0.045 * sin(tw) + sw, dr - (q[0] - 0.3) * c * sin(tw) + q[1] * 0.045 * c / 0.46) for q in prof])
        surf(P, "gloss", "rotor", smooth=30, pick=lambda c, R=R: "caliper" if (Vector((c.x - x, -c.y - z)).length > R - 0.35) else "gloss")
    lathe([(-0.12, 0.0), (-0.12, 0.09), (0.12, 0.09), (0.14, 0.0)], at(*tail), "steel", "tail", axis='x', n=20)
    for i in range(tn):
        a = 2 * pi * i / tn; P = []; prof = [(c, t) for c, t in FOIL] + [(c, -t) for c, t in reversed(FOIL[:-1])]
        for k in range(9): u = k / 8; r = 0.08 + (tr - 0.08) * u; c = 0.17 * (0.5 + 0.5 * min(1, u * 4)); P.append([at(tail[0] + q[1] * 0.014 + (q[0] - 0.3) * c * 0.2, tail[1] + cos(a) * r - sin(a) * (q[0] - 0.3) * c, tail[2] + sin(a) * r + cos(a) * (q[0] - 0.3) * c) for q in prof])
        surf(P, "gloss", "tail", smooth=30, pick=lambda c: "caliper" if Vector((-c.y - tail[2], c.z - tail[1])).length > tr - 0.14 else "gloss")
def wheel(x, z, r, w, up): # a leg of a helicopter
    s = 1 if x > 0 else -1; tyre(x, r, z, w); bar((x, r, z), (x - s * (w / 2 + 0.05), r, z), 0.035, "steel", "gear"); bar((x - s * (w / 2 + 0.05), r, z), (up[0], up[1], up[2]), 0.05, "plate", "gear"); bar((x - s * (w / 2 + 0.05), r + 0.05, z), (up[0], up[1] - 0.12, up[2] + 0.45), 0.03, "bright", "gear")
def pod(x, y, z, l=0.75, r=0.225):
    spin([(-l, r * 0.9), (-l + 0.02, r), (l * 0.8, r), (l, r * 0.75), (l, 0)], (x, y, z), "canvas"); spin([(-l + 0.01, r * 0.9), (-l + 0.05, r * 0.9), (-l + 0.05, 0)], (x, y, z), "under")
    for i in range(19): k = 0 if i == 0 else (r * 0.38 if i < 7 else r * 0.74); a = 2 * pi * i / 6 if i < 7 else 2 * pi * i / 12; spin([(-l, r * 0.15), (-l, r * 0.12), (-l + 0.05, r * 0.11)], (x + cos(a) * k, y + sin(a) * k, z), "steel", n=10)
def exhaust(x, y, z, s, r=0.17): tube([at(x, y, z - 0.45), at(x, y, z), at(x + s * 0.24, y + 0.04, z + 0.36)], r, "rim", bend=0.25, n=6); lathe([(0, 0), (0, r * 0.9)], at(x + s * 0.245, y + 0.04, z + 0.368), "under", axis='y', n=20, rot=(0, 0, s * 33))
def dash(y, z, w, part="dash"):
    box((w * 2, 0.34, 0.10), at(0, y, z + 0.02), "seat", part, rot=(8, 0, 0), bev=0.04); box((w * 1.9, 0.10, 0.36), at(0, y - 0.20, z + 0.12), "plastic", part, bev=0.02)
    for s in (-1, 1):
        for i in (0.30, 0.68): box((0.22, 0.008, 0.18), at(s * w * i, y - 0.19, z + 0.175), "screen", part, bev=0.003)
def utility():
    R = [[-4.78, 0.26, 0.12, 0.98], [-4.6, 0.52, 0.28, 0.98], [-4.15, 0.88, 0.47, 1.02], [-3.75, 1.04, 0.72, 1.24], [-3.3, 1.12, 0.93, 1.45], [-2.8, 1.14, 0.97, 1.48], [1.7, 1.13, 0.96, 1.5], [2.4, 0.92, 0.82, 1.58]]
    sk = cabin(R, [0.80, 1.34, 1.40, 1.52, 2.05, 2.22], holes=[(-1.45, 1.35, 0.80, 2.22, 0.5)], glass=[(-4.02, -3.12, 1.34, 2.6, 0.0), (-2.98, -2.02, 1.40, 2.22, 0.5)], part=lambda z: "canopy" if z < -1.9 else "hull", stop=[-1.9])
    body([[2.38, 0.92, 0.82, 1.58, 3.0], [3.2, 0.56, 0.58, 1.70, 2.6], [5.0, 0.36, 0.40, 1.78, 2.4], [6.9, 0.19, 0.26, 1.86, 2.2], [7.2, 0.06, 0.08, 1.88]]); block((0, 0.70, -0.9), (2.0, 0.14, 5.2), "plastic", "hull", 0.02); block((0, 1.5, 1.72), (2.0, 1.5, 0.05), "canvas", "hull", 0.01)
    tube([sk(-4.02 + 0.09 * i, 9, 1, 0.0) for i in range(11)], 0.03, "paint", "canopy", n=3)
    for s in (-1, 1): # sliding doors stand open along the tail
        P = [[at(s * (1.19 + o - max(0, z - 1.9) * 0.10), y, z) for y, o in ((0.80, 0.0), (1.2, 0.03), (1.7, 0.03), (2.2, -0.06))] for z in (1.42, 1.9, 2.5, 2.95)]; surf(P, "paint", "hull", closed=False); surf([[p - Vector((s * 0.05, 0, 0)) for p in r] for r in P], "paint", "hull", closed=False)
        for q in P[0], P[-1]: surf([q, [p - Vector((s * 0.05, 0, 0)) for p in q]], "rubber", "hull", closed=False)
        for z in (1.62, 2.28): block((s * (1.225 - max(0, z - 1.65) * 0.10), 1.78, z + 0.22), (0.02, 0.44, 0.46), "gloss", "hull", 0.03)
        bar((s * 1.15, 2.27, -1.5), (s * 1.12, 2.27, 2.9), 0.022, "steel"); block((s * 1.22, 0.42, -0.1), (0.24, 0.045, 2.6), "steel", "hull", 0.015); [bar((s * 1.05, 0.62, z), (s * 1.2, 0.43, z), 0.018, "steel") for z in (-1.1, 0, 0.9)]
        body([[-1.62, 0.26, 0.26, 2.72, 2.6], [-1.3, 0.33, 0.32, 2.72, 2.6], [0.6, 0.35, 0.33, 2.72, 2.8], [1.5, 0.22, 0.24, 2.70, 2.4], [1.7, 0.10, 0.12, 2.68]], x=s * 0.62, caps=(False, True)); surf([ring(s * 0.62, 2.72, -1.62, 0.26, 0.26, 2.6), ring(s * 0.62, 2.72, -1.65, 0.24, 0.24, 2.6), ring(s * 0.62, 2.72, -1.62, 0.22, 0.22, 2.6), ring(s * 0.62, 2.72, -1.1, 0.17, 0.17, 2.4)], "steel", "hull", caps=(False, True)); spin([(-0.06, 0), (0.05, 0.09), (0.3, 0.12)], (s * 0.62, 2.72, -1.6), "rim"); exhaust(s * 0.86, 2.72, 1.05, s)
        wheel(s * 1.27, -2.3, 0.34, 0.22, (s * 0.95, 0.78, -2.35)); bar((s * 0.03, 1.1, -4.6), (s * 0.03, 1.06, -5.35), 0.010, "steel", "canopy")
        tube([at(s * 0.16, 1.45, -4.0), at(s * 0.44, 2.10, -3.58)], 0.010, "rubber", "canopy")
    body([[-2.0, 0.10, 0.06, 2.42], [-1.4, 0.40, 0.30, 2.62], [-0.4, 0.46, 0.55, 2.72, 2.4], [0.9, 0.44, 0.42, 2.68, 2.4], [2.3, 0.10, 0.14, 2.35]]); bar((0, 3.0, -0.55), (0, 3.62, -0.55), 0.075, "steel"); [bar((cos(a) * 0.2, 3.1, -0.55 + sin(a) * 0.2), (cos(a) * 0.15, 3.52, -0.55 + sin(a) * 0.15), 0.014, "bright") for a in (0.5, 2.6, 4.7)]
    wing([[0, 1.8, 5.9, 7.1, 0.24], [0, 2.4, 6.35, 7.35, 0.22], [0, 3.72, 7.05, 7.72, 0.15]], mirror=False, hinge=(0.45, 0.9, 0.72)); wing([[0.1, 1.95, 6.55, 7.35, 0.10], [1.85, 1.95, 6.7, 7.3, 0.07]], hinge=(0.1, 0.92, 0.6)); wheel(-0.08, 5.95, 0.22, 0.14, (0, 1.55, 5.7)); tips(1.12, 2.45, -0.9)
    dash(1.42, -3.78, 0.86); block((0, 1.02, -3.25), (0.26, 0.5, 0.9), "seat", "canopy", 0.03); [seat(x, 0.78, -3.15, "canopy") for x in (-0.52, 0.52)]; [seat(x, 0.78, z, "hull", "canvas") for x in (-0.62, 0.62) for z in (-0.35, 0.75)]
    rotor((0, 3.62, -0.55), 6.9, 4, (0.24, 3.35, 7.35), 1.35, chord=0.5); bar((0, 3.35, 7.35), (0.2, 3.35, 7.35), 0.06, "steel")
def attack():
    body([[-4.95, 0.20, 0.18, 0.95, 2.4], [-4.5, 0.36, 0.32, 0.96, 2.6], [-4.0, 0.46, 0.44, 0.94, 2.8], [-2.2, 0.54, 0.48, 0.94, 3.0], [-0.72, 0.58, 0.50, 0.96, 3.0]], part="canopy", pick=lambda c: None if abs(c.x) < 0.42 and c.z > 1.2 and (-3.92 < -c.y < -2.62 or -2.47 < -c.y < -1.16) else "paint"); tub(0.42, -3.9, -2.64, 0.60, 1.40); tub(0.42, -2.45, -1.18, 1.02, 1.80); body([[-0.74, 0.58, 1.05, 1.53, 3.2], [0.4, 0.56, 1.02, 1.56, 3.0], [2.0, 0.46, 0.82, 1.68, 2.7], [4.0, 0.28, 0.42, 1.72, 2.4], [6.3, 0.17, 0.25, 1.74, 2.2], [6.6, 0.05, 0.08, 1.76]])
    body([[-2.3, 0.46, 0.16, 1.45, 3.0], [-1.95, 0.54, 0.34, 1.52, 3.0], [-0.72, 0.57, 0.38, 1.54, 3.0]], part="canopy", pick=lambda c: None if abs(c.x) < 0.42 and c.z > 1.6 and -2.47 < -c.y < -1.16 else "paint")
    rib = [[-4.0, 0.42, 1.34, 0.26, 1.42], [-3.42, 0.50, 1.38, 0.35, 2.08], [-2.25, 0.52, 1.42, 0.38, 2.16], [-1.92, 0.53, 1.82, 0.38, 2.52], [-0.72, 0.54, 1.86, 0.38, 2.60]] # stepped canopy: gunner low in front, pilot high behind
    for i, a in enumerate(rib):
        for s in (-1, 1): bar((s * a[1], a[2], a[0]), (s * a[3], a[4], a[0]), 0.026, "paint", "canopy")
        bar((-a[3], a[4], a[0]), (a[3], a[4], a[0]), 0.026, "paint", "canopy")
        if i:
            b = rib[i - 1]
            for s in (-1, 1): bar((s * b[3], b[4], b[0]), (s * a[3], a[4], a[0]), 0.024, "paint", "canopy"); bar((s * b[1], b[2], b[0]), (s * a[1], a[2], a[0]), 0.024, "paint", "canopy"); surf([[at(s * b[1], b[2], b[0]), at(s * a[1], a[2], a[0])], [at(s * b[3], b[4], b[0]), at(s * a[3], a[4], a[0])]], "glass", "glass", closed=False)
            surf([[at(-b[3], b[4], b[0]), at(b[3], b[4], b[0])], [at(-a[3], a[4], a[0]), at(a[3], a[4], a[0])]], "glass", "glass", closed=False)
    seat(0, 1.02, -1.55, "canopy"); seat(0, 0.80, -3.0, "canopy"); block((0, 1.55, -3.72), (0.66, 0.26, 0.2), "seat", "dash1", 0.04); block((0, 1.92, -2.18), (0.66, 0.30, 0.16), "seat", "dash0", 0.04); block((0, 1.93, -2.095), (0.36, 0.2, 0.01), "screen", "dash0", 0.003)
    lathe([(-0.16, 0.0), (-0.16, 0.12), (-0.10, 0.18), (0.10, 0.18), (0.16, 0.12), (0.16, 0.0)], at(0, 0.90, -5.02), "plastic", "canopy", axis='x', n=28); block((0.05, 0.93, -5.19), (0.11, 0.09, 0.03), "lens", "canopy", 0.01); block((-0.08, 0.93, -5.19), (0.06, 0.06, 0.03), "lens", "canopy", 0.01) # eyes in the nose
    lathe([(-0.10, 0.0), (-0.10, 0.17), (0.10, 0.20), (0.10, 0)], at(0, 0.42, -3.6), "steel", "canopy", axis='z', n=28); block((0, 0.34, -3.62), (0.16, 0.16, 0.6), "steel", "canopy", 0.03); spin([(0.0, 0.035), (-1.15, 0.030), (-1.15, 0.045), (-1.32, 0.045), (-1.32, 0.02), (-1.2, 0.018), (-1.2, 0)], (0, 0.34, -3.9), "carbon", "canopy", 20)
    wing([[0.5, 1.46, -0.55, 0.45, 0.16], [2.25, 1.36, -0.45, 0.30, 0.11]])
    for s in (-1, 1):
        pod(s * 1.35, 1.06, -0.15); [block((s * x, 1.31, -0.1), (0.07, 0.16, 0.62), "paint", "hull", 0.02) for x in (1.35, 2.0)]
        for a, b in ((-0.12, 0.0), (0.12, 0.0), (-0.12, -0.24), (0.12, -0.24)): spin([(-0.78, 0.0), (-0.76, 0.05), (-0.70, 0.075), (0.66, 0.078), (0.70, 0.06), (0.70, 0)], (s * 2.0 + a, 1.17 + b, -0.15), "canvas", n=20)
        body([[-0.95, 0.26, 0.27, 2.36, 2.6], [-0.6, 0.31, 0.31, 2.36, 2.6], [0.9, 0.31, 0.31, 2.36, 2.8], [1.7, 0.16, 0.18, 2.34]], x=s * 0.70, caps=(False, True)); surf([ring(s * 0.70, 2.36, -0.95, 0.26, 0.27, 2.6), ring(s * 0.70, 2.36, -0.98, 0.24, 0.25, 2.6), ring(s * 0.70, 2.36, -0.95, 0.21, 0.22, 2.6), ring(s * 0.70, 2.36, -0.5, 0.16, 0.17, 2.4)], "steel", "hull", caps=(False, True)); exhaust(s * 0.80, 2.38, 1.20, s, 0.16)
        wheel(s * 1.07, -1.5, 0.34, 0.22, (s * 0.5, 0.95, -1.2)); tips(2.27, 1.36, -0.1) if s > 0 else None
    body([[-1.0, 0.12, 0.10, 2.62], [-0.4, 0.34, 0.32, 2.75], [0.6, 0.32, 0.30, 2.72], [1.6, 0.06, 0.08, 2.5]]); bar((0, 2.9, -0.1), (0, 3.45, -0.1), 0.075, "steel")
    wing([[0, 1.7, 5.3, 6.4, 0.22], [0, 2.3, 5.75, 6.65, 0.20], [0, 3.42, 6.35, 7.0, 0.14]], mirror=False, hinge=(0.45, 0.9, 0.72)); wing([[0.1, 1.78, 5.75, 6.45, 0.09], [1.5, 1.78, 5.85, 6.4, 0.06]]); wheel(-0.08, 5.6, 0.2, 0.12, (0, 1.5, 5.3)); rotor((0, 3.45, -0.1), 6.3, 4, (0.24, 3.05, 6.6), 1.25, chord=0.5); bar((0, 3.05, 6.6), (0.2, 3.05, 6.6), 0.06, "steel")
def executive():
    R = [[-4.4, 0.10, 0.08, 0.98], [-4.2, 0.34, 0.24, 0.99], [-3.7, 0.72, 0.46, 1.03], [-3.25, 0.90, 0.68, 1.20], [-2.75, 0.98, 0.87, 1.38], [-2.2, 1.01, 0.93, 1.43], [1.0, 1.0, 0.92, 1.44], [1.8, 0.74, 0.72, 1.55]]
    sk = cabin(R, [1.32, 1.40, 1.44, 2.06], glass=[(-3.55, -2.62, 1.32, 2.6, 0.0), (-2.48, -1.80, 1.40, 2.06, 0.4), (-1.62, -0.36, 1.44, 2.06, 0.4), (-0.18, 1.0, 1.44, 2.06, 0.4)], part=lambda z: "canopy" if z < -1.72 else "hull", stop=[-1.72], e=2.7, lining="lining")
    body([[1.78, 0.74, 0.72, 1.55, 2.7], [2.6, 0.42, 0.48, 1.62, 2.4], [5.6, 0.15, 0.22, 1.70, 2.1], [5.9, 0.04, 0.06, 1.70]]); block((0, 0.62, -0.9), (1.6, 0.06, 4.0), "leather", "hull", 0.01); block((0, 1.42, 0.98), (1.66, 1.5, 0.05), "leather", "hull", 0.01)
    tube([sk(-3.55 + 0.095 * i, 9, 1) for i in range(11)], 0.024, "paint", "canopy", n=3)
    for s in (-1, 1):
        for z in (-1.71, -0.27): tube([sk(z, 0.62 + 0.15 * i, s, 0.001) for i in range(11)], 0.004, "under", n=1)
        tube([sk(-3.6 + 0.2 * i, 1.24, s, 0.002) for i in range(10)], 0.013, "paint2", "canopy", n=2); tube([sk(-1.7 + 0.2 * i, 1.24, s, 0.002) for i in range(14)], 0.013, "paint2", "hull", n=2); [block((s * 1.015, 1.12, z), (0.02, 0.035, 0.16), "bright", "hull", 0.008) for z in (-0.5, -1.5)]
        body([[-0.7, 0.05, 0.05, 0.62], [-0.2, 0.26, 0.20, 0.62], [0.8, 0.26, 0.20, 0.62], [1.4, 0.05, 0.05, 0.66]], x=s * 0.94); wheel(s * 1.0, 0.3, 0.26, 0.16, (s * 0.8, 0.6, 0.3)); exhaust(s * 0.42, 2.62, 1.25, s * 0.4, 0.13)
        surf([ring(s * 0.42, 2.62, -1.38, 0.17, 0.14, 2.4), ring(s * 0.42, 2.62, -1.41, 0.155, 0.125, 2.4), ring(s * 0.42, 2.62, -1.38, 0.14, 0.11, 2.4), ring(s * 0.42, 2.62, -1.0, 0.1, 0.08)], "steel", "hull", caps=(False, True))
    body([[-1.40, 0.62, 0.17, 2.60, 2.8], [-1.0, 0.68, 0.26, 2.60, 2.8], [0.6, 0.64, 0.28, 2.58, 2.6], [1.8, 0.12, 0.10, 2.35]]); bar((0, 2.7, -0.5), (0, 3.1, -0.5), 0.07, "steel")
    wing([[0, 1.62, 4.9, 6.0, 0.20], [0, 2.2, 5.35, 6.15, 0.18], [0, 3.2, 5.95, 6.5, 0.12]], mirror=False, hinge=(0.45, 0.9, 0.72)); wing([[0.1, 1.76, 5.0, 5.6, 0.08], [1.25, 1.76, 5.08, 5.55, 0.05]]); wing([[1.24, 1.55, 5.05, 5.6, 0.04], [1.26, 2.05, 5.15, 5.62, 0.04]], "paint2"); wheel(-0.08, -3.0, 0.2, 0.14, (0, 0.75, -2.9)); tips(1.03, 0.95, -0.4)
    dash(1.36, -3.12, 0.70); block((0, 0.95, -2.65), (0.22, 0.42, 0.7), "seat", "canopy", 0.03); [seat(x, 0.68, -2.55, "canopy", "leather") for x in (-0.46, 0.46)]; [seat(x, 0.68, z, "hull", "leather", harness=False) for x in (-0.52, 0.52) for z in (-0.85, 0.3)]
    rotor((0, 3.1, -0.5), 5.7, 5, (0.2, 2.75, 6.1), 0.8, chord=0.36); bar((0, 2.75, 6.1), (0.17, 2.75, 6.1), 0.05, "steel")
def prop(i, p, r, n=6, c=0.24):
    k = "p%d" % i; x, y, z = p; spin([(-0.40, 0.0), (-0.38, 0.05), (-0.28, 0.13), (-0.10, 0.21), (0.05, 0.23), (0.05, 0)], p, "bright" if n < 4 else "steel", k, 28)
    for b in range(n):
        a = 2 * pi * b / n; P = []; prof = [(q, t) for q, t in FOIL] + [(q, -t) for q, t in reversed(FOIL[:-1])]
        for j in range(12):
            u = j / 11; rr = 0.12 + (r - 0.12) * u; w = c * (0.45 + 0.75 * sin(pi * min(1, 0.15 + u * 0.75))) * (1 if u < 0.97 else 0.7); tw = radians(62 - 40 * u)
            P.append([(lambda t, d: at(x + cos(a) * t - sin(a) * rr, y + sin(a) * t + cos(a) * rr, z + d))((q[0] - 0.35) * w * cos(tw) + q[1] * 0.022 * sin(tw), (q[0] - 0.35) * w * sin(tw) - q[1] * 0.022 * cos(tw)) for q in prof])
        surf(P, "gloss", k, smooth=30, pick=lambda q: "caliper" if Vector((q.x - x, q.z - y)).length > r - 0.10 else "gloss")
def cargo():
    R = [[-9.05, 0.10, 0.10, 2.0], [-8.75, 0.62, 0.6, 2.05], [-8.3, 1.05, 1.02, 2.15], [-7.55, 1.45, 1.52, 2.32], [-6.7, 1.68, 1.68, 2.4], [-5.6, 1.72, 1.72, 2.4]]
    sk = cabin(R, [2.72, 2.84, 3.42], glass=[(-8.28, -7.62, 2.72, 3.9, 0.0), (-7.42, -6.82, 2.84, 3.42, 0.6)], part=lambda z: "canopy", e=2.0, step=0.2); [tube([sk(-8.28 + 0.066 * i, y, s, 0.0) for i in range(11)], 0.03, "paint", "canopy", n=3) for s in (-1, 1) for y in (3.02, 9)]
    body([[-5.6, 1.72, 1.72, 2.4], [3.4, 1.72, 1.72, 2.4], [6.2, 1.3, 1.25, 2.85], [8.9, 0.42, 0.5, 3.45], [9.3, 0.08, 0.10, 3.5]], step=0.3, n=56); body([[-2.7, 0.3, 0.05, 4.05], [-1.9, 1.1, 0.26, 4.10], [0.9, 1.1, 0.26, 4.10], [2.2, 0.2, 0.04, 4.02]])
    for s in (-1, 1):
        body([[-1.7, 0.1, 0.12, 1.25], [-0.9, 0.42, 0.52, 1.24], [1.9, 0.42, 0.52, 1.24], [2.9, 0.08, 0.10, 1.3]], x=s * 1.55); [lathe([(-0.02, 0.0), (0.02, 0.0), (0.02, 0.16)], at(s * 1.71, 2.8, z), "gloss", n=24) for z in (-4.6, -3.4, 1.8, 2.8)]
        [lathe([(-0.03, 0.16), (0.035, 0.16), (0.035, 0.20), (-0.03, 0.20)], at(s * 1.69, 2.8, z), "steel", n=24) for z in (-4.6, -3.4, 1.8, 2.8)]
        tube([at(s * 1.728, 1.55, -4.95), at(s * 1.728, 3.0, -4.95), at(s * 1.728, 3.0, -4.0), at(s * 1.728, 1.55, -4.0)], 0.012, "under", closed=True, n=1); pass
    for i, x in enumerate((-6.6, -3.5, 3.5, 6.6)):
        body([[-3.30, 0.26, 0.27, 3.72], [-2.9, 0.42, 0.46, 3.68], [-1.0, 0.48, 0.52, 3.72], [0.7, 0.14, 0.18, 3.95], [1.1, 0.04, 0.05, 3.98]], x=x); surf([ring(x, 3.36, -3.12, 0.22, 0.11, 2.6), ring(x, 3.36, -3.20, 0.20, 0.09, 2.6), ring(x, 3.36, -2.7, 0.15, 0.06, 2.4)], "under", "hull", caps=(False, True)); spin([(0, 0.085), (0.5, 0.095), (0.5, 0.075), (0.2, 0.07), (0.2, 0)], (x + 0.40, 3.52, -0.7), "rim", n=20); prop(i, (x, 3.72, -3.4), 1.4)
    wing([[0.4, 4.15, -2.1, 1.2, 0.52], [10.0, 4.05, -1.3, 0.55, 0.18]], hinge=[(0.12, 0.62, 0.72), (0.65, 0.95, 0.74)], span=18); wing([[0.2, 3.85, 6.7, 8.7, 0.26], [3.9, 3.95, 7.7, 8.9, 0.12]], hinge=(0.12, 0.93, 0.66)); wing([[0, 3.6, 5.4, 9.0, 0.34], [0, 4.4, 6.0, 8.95, 0.30], [0, 6.78, 7.4, 8.9, 0.15]], mirror=False, hinge=(0.3, 0.93, 0.68)); tips(10.05, 4.05, -0.6)
    for x in (-1.45, 1.45): [tyre(x, 0.42, z, 0.34) for z in (-0.1, 1.25)]; bar((x, 0.42, -0.1), (x, 0.42, 1.25), 0.07, "steel", "gear"); [bar((x * 0.93, 0.42, z), (x * 0.93, 1.3, z), 0.075, "plate", "gear") for z in (-0.1, 1.25)]
    [tyre(x, 0.42, -5.94, 0.2) for x in (-0.2, 0.2)]; bar((-0.2, 0.42, -5.94), (0.2, 0.42, -5.94), 0.05, "steel", "gear"); bar((0, 0.42, -5.94), (0, 1.2, -5.9), 0.07, "plate", "gear")
    block((0, 1.15, -7.8), (1.6, 0.05, 0.05), "steel", "canopy") if False else None; dash(2.62, -7.95, 0.9); [seat(x, 2.03, -7.12, "canopy") for x in (-0.55, 0.55)]
def airliner():
    B = [[-12.45, 0.06, 0.06, 2.6], [-12.0, 0.6, 0.55, 2.65], [-11.1, 1.05, 1.05, 2.8], [-9.8, 1.35, 1.4, 2.95], [6.0, 1.35, 1.4, 2.95], [9.5, 0.9, 0.95, 3.25], [12.3, 0.2, 0.25, 3.6], [12.7, 0.05, 0.06, 3.62]]
    body(B, step=0.2, n=56, pick=lambda c: "gloss" if 11.05 < c.y < 11.72 and 3.12 < c.z < 3.70 and abs(c.x) > 0.05 else "paint")
    for s in (-1, 1):
        for i in range(26):
            z = -8.8 + i * 0.58; w = 1.35 * (1 - ((3.2 - 2.95) / 1.4) ** 2) ** 0.5; box((0.012, 0.21, 0.30), at(s * (w + 0.001), 3.2, z), "gloss", bev=0.004) if z < 6 else None
        tube([at(s * 1.338, 2.74, -9.4 + 0.4 * i) for i in range(39)], 0.022, "caliper", n=2)
        for z in (-9.3, 5.6): tube([at(s * 1.32 if z < 0 else s * 1.345, 2.35, z), at(s * 1.32 if z < 0 else s * 1.345, 3.6, z), at(s * 1.33, 3.6, z + 0.75), at(s * 1.33, 2.35, z + 0.75)], 0.010, "under", closed=True, n=1)
        body([[-2.2, 0.66, 0.66, 1.62], [-1.7, 0.75, 0.75, 1.62], [-0.4, 0.70, 0.70, 1.64], [0.75, 0.42, 0.42, 1.68]], x=s * 4.1, caps=(False, False)); spin([(0, 0.66), (-0.05, 0.64), (0, 0.61), (0.4, 0.57), (0.4, 0)], (s * 4.1, 1.62, -2.2), "bright"); spin([(0.05, 0), (0.2, 0.10), (0.4, 0.17)], (s * 4.1, 1.62, -2.2), "paint2")
        for i in range(22): a = 2 * pi * i / 22; box((0.09, 0.012, 0.40), at(s * 4.1 + sin(a) * 0.36, 1.62 + cos(a) * 0.36, -1.85), "rim", rot=(0, degrees_(a), 30), bev=0.0)
        spin([(0, 0.42), (0.12, 0.40), (0.1, 0.37), (-0.3, 0.35), (-0.3, 0)], (s * 4.1, 1.68, 0.75), "carbon"); spin([(-0.2, 0.2), (0.25, 0.10), (0.4, 0)], (s * 4.1, 1.68, 0.75), "steel"); wing([[s * 4.1, 2.12, -1.5, 1.2, 0.18], [s * 4.1, 2.45, -0.6, 1.5, 0.16]], mirror=False, span=2)
        [tyre(s * 1.6 + o, 0.45, 1.5, 0.26) for o in (-0.18, 0.18)]; bar((s * 1.4, 0.45, 1.5), (s * 1.8, 0.45, 1.5), 0.05, "steel", "gear"); bar((s * 1.6, 0.45, 1.5), (s * 1.6, 2.2, 1.45), 0.09, "plate", "gear"); bar((s * 1.6, 1.0, 1.5), (s * 0.7, 2.0, 1.4), 0.05, "plate", "gear"); tyre(s * 0.2, 0.4, -9.2, 0.18)
    bar((-0.2, 0.4, -9.2), (0.2, 0.4, -9.2), 0.04, "steel", "gear"); bar((0, 0.4, -9.2), (0, 1.8, -9.2), 0.07, "plate", "gear")
    wing([[1.0, 2.15, -2.4, 2.6, 0.50], [4.2, 2.36, -1.1, 2.75, 0.34], [12.0, 2.95, 2.0, 3.4, 0.12]], "plate", span=12, hinge=[(0.1, 0.62, 0.76), (0.66, 0.92, 0.78)]); wing([[11.98, 2.95, 2.1, 3.4, 0.10], [12.25, 3.95, 2.95, 3.6, 0.05]], "paint2"); wing([[0.3, 3.7, 9.4, 11.8, 0.24], [4.2, 4.0, 11.2, 12.4, 0.09]], hinge=(0.1, 0.93, 0.7)); wing([[0, 3.7, 7.9, 12.0, 0.30], [0, 7.45, 11.0, 12.6, 0.14]], "paint2", mirror=False, hinge=(0.15, 0.93, 0.7)); tips(12.27, 3.95, 3.2)
def wren():
    R = [[-3.15, 0.36, 0.32, 1.35], [-2.9, 0.48, 0.45, 1.35], [-1.75, 0.54, 0.50, 1.37], [-1.15, 0.55, 0.72, 1.52], [-0.75, 0.55, 0.80, 1.58], [0.5, 0.54, 0.78, 1.58], [1.3, 0.42, 0.56, 1.58], [2.4, 0.27, 0.34, 1.62], [4.1, 0.06, 0.10, 1.74]]
    sk = cabin(R, [1.72, 1.76, 2.18], glass=[(-1.68, -0.92, 1.76, 2.6, 0.0), (-0.86, 0.10, 1.72, 2.18, 0.2), (0.20, 0.78, 1.72, 2.18, 0.2)], step=0.14, e=2.6, lining="leather"); spin([(-0.26, 0.0), (-0.24, 0.06), (-0.1, 0.15), (0.02, 0.17)], (0, 1.35, -3.15), "bright")
    for s in (-1, 1):
        bar((s * 0.5, 1.02, -0.5), (s * 2.4, 2.24, -0.5), 0.032, "paint"); surf([ring(s * 0.24, 1.45, -3.13, 0.09, 0.06, 3), ring(s * 0.24, 1.45, -3.16, 0.09, 0.06, 3), ring(s * 0.22, 1.45, -2.9, 0.07, 0.05, 3)], "under", "hull", caps=(False, True)); tube([sk(-0.9, 0.95 + 0.1 * i, s, 0.001) for i in range(12)], 0.004, "under", n=1); tube([sk(0.14, 0.95 + 0.1 * i, s, 0.001) for i in range(12)], 0.004, "under", n=1)
        tyre(s * 1.05, 0.24, -0.2, 0.15); tube([at(s * 0.4, 0.95, -0.25), at(s * 0.98, 0.28, -0.2), at(s * 1.05, 0.24, -0.2)], 0.028, "plate", "gear"); body([[-0.55, 0.03, 0.04, 0.32], [-0.3, 0.12, 0.17, 0.34], [0.05, 0.11, 0.16, 0.34], [0.45, 0.02, 0.03, 0.34]], "paint", "gear", x=s * 1.05, n=20)
        seat(s * 0.24, 0.92, -0.45, "hull", "leather")
    tyre(0, 0.22, -2.6, 0.13); bar((0, 0.22, -2.6), (0, 1.0, -2.5), 0.03, "plate", "gear"); block((0, 1.68, -1.62), (0.9, 0.22, 0.1), "seat", "hull", 0.03); bar((0.2, 0.92, -2.6), (0.22, 0.78, -2.35), 0.03, "rim")
    wing([[0.0, 2.36, -1.3, 0.25, 0.22], [2.6, 2.37, -1.3, 0.24, 0.21], [5.0, 2.40, -1.15, 0.1, 0.13]], hinge=[(0.1, 0.5, 0.74), (0.55, 0.95, 0.76)], span=8); wing([[0.05, 1.75, 3.1, 4.1, 0.09], [1.7, 1.75, 3.4, 4.1, 0.05]], hinge=(0.06, 0.95, 0.55)); wing([[0, 1.7, 2.6, 4.15, 0.10], [0, 2.8, 3.5, 4.25, 0.06]], "paint2", mirror=False, hinge=(0.15, 0.93, 0.6)); tips(5.05, 2.40, -0.7)
    for i in range(4): prop(i, (0, 1.35, -3.3), 0.92, 2 if i == 0 else 0, 0.15)
KIND.update({"Utility helicopter": utility, "Attack helicopter": attack, "Executive helicopter": executive, "Cargo plane": cargo, "Island airliner": airliner, "Wren two-seater": wren})
CIVIL = ["Utility helicopter", "Attack helicopter", "Executive helicopter", "Cargo plane", "Island airliner", "Wren two-seater"]
HUB = {"Utility helicopter": ((0, 3.62, -0.55), (0.24, 3.35, 7.35)), "Attack helicopter": ((0, 3.45, -0.1), (0.24, 3.05, 6.6)), "Executive helicopter": ((0, 3.1, -0.5), (0.2, 2.75, 6.1))}
# ---- The cockpits. Everything is measured from the pilot's eye, which sits UP above the ground here so that the light is worked out properly.
UP = 3.0
def pit(kind):
    import random; rnd = random.Random(7); cab = kind in ("cabin", "cargo"); wide = {"jet": 0.35, "attack": 0.40, "cabin": 0.72, "cargo": 0.95}[kind]; pz = -0.72 if not cab else -0.66; top = -0.31 if not cab else (-0.43 if kind == "cabin" else -0.37)
    B = lambda p, s, m="plastic", part="panel", bev=0.004, **k: block((p[0], p[1] + UP, p[2]), s, m, part, bev, **k)
    L = lambda a, b, r, m="steel", part="panel", n=10: bar((a[0], a[1] + UP, a[2]), (b[0], b[1] + UP, b[2]), r, m, part, n=n)
    T = lambda pts, r, m="rubber", part="panel", **k: tube([at(p[0], p[1] + UP, p[2]) for p in pts], r, m, part, **k)
    def face(p, r, m, d=0.012, part="panel", n=20): lathe([(0, 0.0), (0, r), (-d, r), (-d, r * 0.85), (-d - 0.001, 0)], at(p[0], p[1] + UP, p[2]), m, part, axis='y', n=n, rot=(0, 0, 180)) # a round thing that sticks out towards the pilot
    def cap(p, r, h, m, part="panel", n=14): lathe([(0, 0.0), (0, r), (h * 0.8, r * 0.94), (h, r * 0.8), (h, 0)], at(p[0], p[1] + UP, p[2]), m, part, axis='z', n=n) # and one that sticks up
    SC, DI = SCREENS[kind], DIALS[kind]; low = min(d[2] - d[3] for d in DI) - 0.035; w = wide
    B((0, (top + low) / 2, pz - 0.03), (w * 2, top - low, 0.05), "plastic", bev=0.01)
    for _, x, y, s in SC: # screens sit back in a thick frame with buttons all round
        h = s / 2
        for a in (-1, 1): B((x + a * (h + 0.010), y, pz + 0.004), (0.020, s + 0.04, 0.030), "seat"); B((x, y + a * (h + 0.010), pz + 0.004), (s + 0.04, 0.020, 0.030), "seat")
        for i in range(5):
            q = (i - 2) * s * 0.19
            for a in (-1, 1): B((x + a * (h + 0.010), y + q, pz + 0.021), (0.010, 0.013, 0.008), "canvas", bev=0.002); B((x + q, y + a * (h + 0.010), pz + 0.021), (0.013, 0.010, 0.008), "canvas", bev=0.002)
        for a in (-1, 1):
            for b in (-1, 1): face((x + a * (h + 0.010), y + b * (h + 0.010), pz + 0.019), 0.0065, "steel", 0.008, n=12)
    for _, x, y, r in DI:
        lathe([(0, r), (0, r * 1.16), (-0.016, r * 1.14), (-0.018, r * 1.04), (-0.012, r)], at(x, y + UP, pz - 0.004), "gloss", "panel", axis='y', n=36, rot=(0, 0, 180))
        for a in (-1, 1):
            for b in (-1, 1): face((x + a * r * 0.95, y + b * r * 0.95, pz - 0.005), 0.0035, "steel", 0.003, n=8)
        face((x - r * 0.8, y - r * 0.86, pz - 0.003), 0.006, "seat", 0.016, n=10)
    for i in range(int(w * 2 / 0.07)): x = -w + 0.035 + i * 0.07; [face((x, y, pz - 0.005), 0.004, "steel", 0.002, n=8) for y in (top - 0.012, low + 0.012)]
    for a in (-1, 1): # what is left of the panel fills up with switches
        x = a * (w - 0.022)
        for i in range(7): y = top - 0.05 - i * 0.045; (face((x, y, pz - 0.005), 0.007, "steel", 0.005, n=10), L((x, y, pz), (x, y + 0.008 * rnd.choice((-1, 1)), pz + 0.022), 0.0028, "bright", n=6)) if y > low + 0.02 else None
    # the shade over it, sewn along the edge
    N = 24; P = []
    for z, dy, k in ((pz + 0.10, -0.012, 1.0), (pz + 0.112, 0.004, 1.0), (pz + 0.10, 0.020, 1.0), (pz - 0.02, 0.034, 0.99), (pz - 0.18, 0.030, 0.92), (pz - 0.30, 0.0, 0.80)): P.append([at(-w * k + 2 * w * k * i / N, UP + top + dy - 0.05 * abs(2 * i / N - 1) ** 6, z) for i in range(N + 1)])
    P += [[p - Vector((0, 0, 0.012)) for p in r] for r in reversed(P[2:])]; surf(P, "seat", "panel", closed=False, smooth=50); T([(-w + 2 * w * i / N, top + 0.002 - 0.05 * abs(2 * i / N - 1) ** 6, pz + 0.113) for i in range(N + 1)], 0.0045, "leather", n=1)
    if not cab: # sight glass with its projector, and the keypad under it
        B((0, top + 0.040, pz - 0.05), (0.15, 0.045, 0.20), "plastic", bev=0.012); lathe([(0, 0), (0, 0.045), (0.006, 0.043), (0.007, 0)], at(0, UP + top + 0.062, pz - 0.05), "lens", "panel", axis='z', n=28)
        for s in (-1, 1): L((s * 0.070, top + 0.05, pz + 0.02), (s * 0.084, top + 0.27, pz - 0.07), 0.0055, "gloss"); L((s * 0.070, top + 0.05, pz - 0.12), (s * 0.084, top + 0.25, pz - 0.075), 0.004, "gloss")
        P = [[at(s * 0.078, UP + top + 0.07 + 0.2 * i, pz + 0.012 - 0.085 * i) for s in (-1, 1)] for i in (0, 1)]; surf(P, "glass", "glass", closed=False)
        T([(-0.082, top + 0.262, pz - 0.066), (0.0, top + 0.275, pz - 0.071), (0.082, top + 0.262, pz - 0.066)], 0.004, "gloss", n=3)
        B((0, top - 0.042, pz + 0.012), (0.17, 0.052, 0.035), "seat")
        for i in range(12): B((-0.066 + (i % 6) * 0.0165, top - 0.032 - (i // 6) * 0.021, pz + 0.032), (0.012, 0.015, 0.008), "canvas", bev=0.002)
        B((0.055, top - 0.042, pz + 0.030), (0.045, 0.034, 0.004), "screen", bev=0.001)
        for s in (-1, 1): B((s * 0.125, top - 0.028, pz + 0.004), (0.05, 0.018, 0.014), "amber" if s < 0 else "red", bev=0.002) if False else B((s * 0.125, top - 0.028, pz + 0.004), (0.05, 0.018, 0.014), "caliper" if s < 0 else "leather", bev=0.002)
        T([(-0.06, -0.80, -0.27), (-0.055, -0.70, -0.27), (0, -0.675, -0.27), (0.055, -0.70, -0.27), (0.06, -0.80, -0.27)], 0.011, "caliper", n=4); [T([(s * 0.0575, -0.76 + 0.02 * i, -0.27), (s * 0.0575, -0.752 + 0.02 * i, -0.27)], 0.0125, "seat", n=1) for s in (-1, 1) for i in range(3)] # the handle nobody wants to pull
    def plate(x, y, z, wx, wz, k): # one little panel of switches. Its writing is drawn by scripts/cockpit.gd
        B((x, y + 0.004, z), (wx - 0.006, 0.010, wz - 0.006), "seat", bev=0.002)
        for a in (-1, 1):
            for b in (-1, 1): cap((x + a * (wx / 2 - 0.008), y + 0.009, z + b * (wz / 2 - 0.008)), 0.0032, 0.002, "steel", n=6)
        for i in range(4):
            u = x + (i - 1.5) * wx * 0.225; v = z + wz * 0.16
            if k == 0: cap((u, y + 0.008, v), 0.006, 0.004, "steel", n=8); q = rnd.choice((-1, 1)); L((u, y + 0.01, v), (u, y + 0.034, v + q * 0.010), 0.0028, "bright", n=8); cap((u, y + 0.032, v + q * 0.010), 0.004, 0.006, "bright", n=8)
            elif k == 1: B((u, y + 0.014, v), (0.017, 0.012, 0.020), "canvas", bev=0.002); B((u, y + 0.0205, v - 0.004), (0.011, 0.002, 0.004), "caliper", bev=0.0)
            elif k == 2 and i % 2 == 0: cap((u + wx * 0.11, y + 0.008, v), 0.017, 0.016, "gloss", n=20); B((u + wx * 0.11, y + 0.026, v - 0.006), (0.003, 0.003, 0.016), "plate", bev=0.0)
            elif k == 3 and i % 2 == 0: B((u + wx * 0.11, y + 0.018, v), (0.020, 0.016, 0.034), "leather" if i else "caliper", bev=0.003); B((u + wx * 0.11, y + 0.010, v + 0.020), (0.026, 0.010, 0.006), "steel", bev=0.001)
    def shelf(x, y, z, wx, n, ks, wz=0.095): # a console: plates one behind the other. The first is the furthest forward
        B((x, y - 0.16, z + n * wz / 2), (wx + 0.012, 0.32, n * wz + 0.02), "plastic", bev=0.008); [plate(x, y, z + wz * (i + 0.5), wx, wz, ks[i % len(ks)]) for i in range(n)]
    if not cab:
        shelf(-0.325, -0.60, -0.10, 0.135, 5, (0, 2, 1, 3, 0)); shelf(0.325, -0.60, -0.56, 0.135, 10, (1, 0, 2, 0, 3, 1, 2, 0, 1, 0)); B((-0.325, -0.76, -0.34), (0.147, 0.32, 0.48), "plastic", bev=0.008)
        B((-0.325, -0.603, -0.36), (0.135, 0.012, 0.42), "seat"); [B((-0.325 + s * 0.012, -0.594, -0.38), (0.003, 0.004, 0.32), "steel", bev=0.0) for s in (-1, 1)] # the slot the throttle slides in
        B((-0.355, -0.44, pz + 0.05) if kind == "attack" else (-0.318, -0.50, pz + 0.045), (0.05, 0.12, 0.03), "seat"); X = -0.355 if kind == "attack" else -0.318; Y = -0.44 if kind == "attack" else -0.50; L((X, Y - 0.02, pz + 0.05), (X, Y - 0.035, pz + 0.12), 0.006, "steel"); lathe([(-0.008, 0), (-0.008, 0.020), (0.008, 0.020), (0.008, 0)], at(X, UP + Y - 0.036, pz + 0.125), "rubber", "panel", axis='x', n=20) # the wheel-shaped handle for the wheels
        T([(0.30, -0.62, 0.10), (0.27, -0.50, 0.02), (0.20, -0.45, 0.10), (0.13, -0.38, 0.17)], 0.017, "canvas", n=8, bend=0.08); [T([(p[0] - 0.001, p[1], p[2]), (p[0] + 0.001, p[1], p[2])], 0.0195, "seat", n=1) for p in ((0.27, -0.50, 0.03),)]
        for s in (-1, 1): B((s * 0.13, -1.02, -0.80), (0.10, 0.12, 0.02), "steel", bev=0.006); L((s * 0.13, -0.99, -0.81), (s * 0.13, -0.86, -0.92), 0.010); [B((s * 0.13, -1.06 + 0.02 * i, -0.788), (0.09, 0.005, 0.005), "rubber", bev=0.0) for i in range(5)]
        B((0, (low - 1.24) / 2, pz - 0.04), (0.17, low + 1.24, 0.12), "plastic", bev=0.01)
    else:
        y0 = -0.74; shelf(0, y0, pz + 0.06, 0.25, 7, (1, 0, 2, 1, 0, 3, 2)) if kind == "cabin" else shelf(0, y0, pz + 0.36, 0.25, 5, (1, 0, 2, 3, 0))
        B((0, (low - 1.27) / 2, pz - 0.02), (0.27, 1.27 + low, 0.14), "plastic", bev=0.01); ov = 0.31 if kind == "cabin" else 0.50 # panel over their heads
        B((0, ov + 0.015, 0.02), (0.44, 0.03, 0.46), "plastic", bev=0.008); [L((s * 0.2, ov, -0.18), (s * 0.24, ov + 0.12, -0.02), 0.008) for s in (-1, 1)]
        for r in range(5):
            for i in range(7):
                u, v = (i - 3) * 0.055, -0.15 + r * 0.085; q = rnd.choice((-1, 1)); lathe([(0, 0), (0, 0.007), (-0.004, 0.007), (-0.004, 0)], at(u, UP + ov, v), "steel", "panel", axis='z', n=8); L((u, ov, v), (u, ov - 0.024, v + q * 0.010), 0.0032, "bright" if r % 2 else "caliper" if i == 3 else "bright", n=6)
        for p in (-1, 1):
            c = p * (0.5 if kind == "cabin" else 0.55)
            for s in (-1, 1): B((c + s * 0.11, -1.08, -0.82), (0.095, 0.13, 0.02), "steel", bev=0.006); L((c + s * 0.11, -1.02, -0.83), (c + s * 0.11, -0.86, -0.92), 0.010); [B((c + s * 0.11, -1.12 + 0.02 * i, -0.808), (0.085, 0.005, 0.005), "rubber", bev=0.0) for i in range(5)]
        if kind == "cargo": B((0, y0 - 0.16, pz + 0.20), (0.262, 0.32, 0.34), "plastic", bev=0.008); lathe([(-0.10, 0), (-0.10, 0.13), (0.10, 0.13), (0.10, 0)], at(0, UP + y0 - 0.06, pz + 0.20), "seat", "panel", axis='x', n=40)
        lathe([(0, 0), (0, 0.03), (0.02, 0.045), (0.07, 0.045), (0.085, 0.03), (0.085, 0)], at(0, UP + top + 0.035, pz - 0.04), "gloss", "panel", axis='z', n=24) # whisky compass
    # the stick: a boot, a bent tube and a grip shaped for a hand
    S = STICK[kind]; g = Vector(GRIP_[kind]); part = "stick"
    if kind == "cargo":
        L((S[0], S[1], S[2]), (0, g.y - 0.03, S[2]), 0.024, "gloss", part, 16); B((0, g.y, S[2] + 0.02), (0.075, 0.085, 0.07), "seat", part, 0.015); B((0, g.y + 0.002, S[2] + 0.057), (0.035, 0.035, 0.004), "screen", part, 0.001)
        for s in (-1, 1): T([(0, g.y - 0.012, S[2] + 0.02), (s * 0.10, g.y - 0.016, S[2] + 0.02), (s * 0.145, g.y + 0.01, S[2] + 0.025), (s * 0.150, g.y + 0.065, S[2] + 0.035), (s * 0.135, g.y + 0.10, S[2] + 0.035)], 0.0145, "gloss", part, n=8, bend=0.035); cap((s * 0.137, g.y + 0.098, S[2] + 0.035), 0.017, 0.012, "gloss", part); B((s * 0.142, g.y + 0.085, S[2] + 0.052), (0.012, 0.018, 0.008), "leather", part, 0.002)
    else:
        lathe([(-0.02, 0.075), (0.0, 0.070), (0.03, 0.050), (0.045, 0.052), (0.07, 0.034), (0.085, 0.036), (0.11, 0.016)], at(S[0], S[1] + UP, S[2]), "rubber", part, axis='z', n=24)
        T([(0, S[1], S[2]), (0, S[1] + 0.25, S[2] - (0.05 if cab else 0)), (g.x, g.y - 0.10, g.z), (g.x, g.y - 0.05, g.z)], 0.014, "gloss", part, n=8, bend=0.08); grip(g, part)
    A = LEVER[kind]; part = "lever"; h = Vector(HAND[kind])
    if not cab: L((A[0], A[1] - 0.02, A[2]), (h.x, h.y - 0.05, h.z), 0.011, "steel", part); grip(h, part, True)
    elif kind == "cabin": # collective: lifts from the floor beside the seat
        L((A[0], A[1], A[2]), (h.x, h.y - 0.035, h.z + 0.09), 0.014, "gloss", part); d = (h - Vector((A[0], A[1], A[2]))).normalized(); L(h - d * 0.10, h + d * 0.05, 0.019, "rubber", part, 18); [L(h - d * (0.09 - 0.012 * i), h - d * (0.086 - 0.012 * i), 0.0205, "seat", part, 18) for i in range(11)]; q = h + d * 0.085; B(q, (0.06, 0.05, 0.075), "seat", part, 0.014); [cap((q[0] + x, q[1] + 0.024, q[2] + z), 0.006, 0.008, m, part, 10) for x, z, m in ((-0.015, -0.015, "leather"), (0.015, -0.015, "steel"), (0, 0.015, "plate"))]
    else:
        for i in range(4): x = (i - 1.5) * 0.042 + A[0]; L((x, A[1], A[2]), (x, h.y - 0.02, h.z), 0.006, "steel", part); lathe([(-0.017, 0), (-0.017, 0.016), (-0.012, 0.02), (0.012, 0.02), (0.017, 0.016), (0.017, 0)], at(x, h.y + UP, h.z), "gloss" if i % 3 else "plate", part, axis='x', n=20)
def grip(g, part, left=False):
    P = []
    for y, a, b, dz in ((-0.062, 0.016, 0.019, 0.004), (-0.055, 0.024, 0.030, 0.004), (-0.045, 0.021, 0.026, 0.002), (-0.028, 0.0175, 0.023, 0.0), (-0.006, 0.019, 0.025, -0.002), (0.016, 0.0175, 0.023, -0.002), (0.036, 0.021, 0.026, -0.006), (0.054, 0.026, 0.030, -0.012), (0.068, 0.024, 0.027, -0.016), (0.074, 0.014, 0.016, -0.017)): P.append([at(g[0] + cos(t) * a, UP + g[1] + y, g[2] + dz - sin(t) * b + 0.10 * y * 0.8) for t in [2 * pi * i / 24 for i in range(24)]])
    surf(P, "seat", part, smooth=60); T = lambda x, y, z, r, h, m: lathe([(0, 0), (0, r), (h * 0.8, r * 0.9), (h, 0)], at(g[0] + x, UP + g[1] + y, g[2] + z), m, part, axis='z', n=12)
    T(0, 0.055, -0.012, 0.007, 0.030, "gloss"); T(-0.013, 0.052, 0.004, 0.0055, 0.024, "leather"); T(0.013, 0.052, 0.004, 0.0055, 0.024, "steel"); block((g[0], UP + g[1] + 0.022, g[2] - 0.030), (0.008, 0.026, 0.012), "gloss", part, 0.003); block((g[0] + (0.024 if left else -0.024), UP + g[1] + 0.045, g[2] - 0.008), (0.006, 0.014, 0.014), "plate", part, 0.002)
# Kept the same in scripts/cockpit.gd: which picture, middle (x, y), size or radius
SCREENS = {"jet": [(0, -0.205, -0.475, 0.165), (1, 0, -0.475, 0.165), (2, 0.205, -0.475, 0.165)], "attack": [(0, -0.235, -0.475, 0.185), (1, 0, -0.475, 0.185), (2, 0.235, -0.475, 0.185)], "cabin": [(1, -0.605, -0.550, 0.165), (2, -0.400, -0.550, 0.165), (0, -0.103, -0.550, 0.165), (2, 0.103, -0.550, 0.165), (1, 0.400, -0.550, 0.165), (2, 0.605, -0.550, 0.165)], "cargo": [(1, -0.67, -0.500, 0.185), (2, -0.44, -0.500, 0.185), (0, -0.115, -0.500, 0.185), (2, 0.115, -0.500, 0.185), (1, 0.44, -0.500, 0.185), (2, 0.67, -0.500, 0.185)]}
DIALS = {"jet": [(i, -0.2625 + i * 0.105, -0.625, 0.040) for i in range(6)], "attack": [(i, -0.275 + i * 0.11, -0.635, 0.043) for i in range(6)], "cabin": [(i % 3, s * 0.5 + (i % 3 - 1) * 0.105, -0.695, 0.038) for s in (-1, 1) for i in range(3)] + [(i + 3, (i - 1) * 0.1, -0.690, 0.034) for i in range(3)], "cargo": [(i % 3, s * 0.555 + (i % 3 - 1) * 0.115, -0.660, 0.042) for s in (-1, 1) for i in range(3)] + [(i + 3, (i - 1) * 0.1, -0.655, 0.036) for i in range(3)]}
STICK = {"jet": (0, -1.10, -0.46), "attack": (0, -1.10, -0.46), "cabin": (0, -1.20, -0.42), "cargo": (0, -1.20, -0.50)}; GRIP_ = {"jet": (0, -0.50, -0.47), "attack": (0, -0.50, -0.47), "cabin": (0, -0.56, -0.44), "cargo": (0, -0.55, -0.50)}
LEVER = {"jet": (-0.325, -0.60, -0.40), "attack": (-0.325, -0.60, -0.40), "cabin": (-0.27, -1.10, 0.12), "cargo": (0, -0.85, -0.46)}; HAND = {"jet": (-0.305, -0.50, -0.40), "attack": (-0.305, -0.50, -0.40), "cabin": (-0.27, -0.70, -0.32), "cargo": (0, -0.58, -0.46)}
if "lining" not in mats: mats["lining"] = bpy.data.materials.new("lining")
arg = sys.argv[sys.argv.index("--") + 1:]; own = {}
if arg[0] == "missile": missile()
elif arg[0].startswith("pit_"):
    k = arg[0][4:]; pit(k); own = {"panel": at(0, UP, 0), "glass": at(0, UP, 0), "stick": at(STICK[k][0], STICK[k][1] + UP, STICK[k][2]), "lever": at(LEVER[k][0], LEVER[k][1] + UP, LEVER[k][2])}
elif arg[0] in CIVIL:
    KIND[arg[0]]()
    if arg[0] in HUB: own = {"rotor": at(*HUB[arg[0]][0]), "tail": at(*HUB[arg[0]][1])}; parts["hull"] += parts.pop("gear") # its wheels never fold away
    if arg[0] == "Cargo plane": own = {"p%d" % i: at(x, 3.72, -3.4) for i, x in enumerate((-6.6, -3.5, 3.5, 6.6))}
    if arg[0] == "Wren two-seater": own = {"p%d" % i: at(0, 1.35, -3.3) for i in range(4)}
else:
    KIND[arg[0]](); hood(arg[0] == "Viper twin-seat"); legs(); ejector(0.0, "seat0")
    if arg[0] == "Viper twin-seat": ejector(1.36, "seat1")
finish_car(arg[1], own)
