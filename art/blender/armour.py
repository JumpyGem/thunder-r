"""The tanks. blender -b -P armour.py -- "Main battle tank" <out.glb> [picture folder]
Modelled on the kind of tank each one is: the big one has the flat faceted armour, seven road wheels, hung skirts and bustle rack of a modern western main battle tank; the light one is an air-portable tank with five wheels and a small wedge turret.
x across, y up from the ground, z towards the back, the same places as Milsmith uses, so seats, guns and hitboxes still fit."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
from forge import finish_car, IDS
import forge, random
rnd = random.Random(4)
arg = sys.argv[sys.argv.index("--") + 1:]; BIG = arg[0] == "Main battle tank"; U = 1.0 if BIG else 0.79
reset()
for m in IDS: mat(m)
if "lining" not in mats: mats["lining"] = bpy.data.materials.new("lining")
def at(x, y, z): return Vector((x * U, -z * U, y * U))
RING = 1.35; GUN = (0, 1.35 + 0.42, -1.45 if BIG else -1.2)
def solid(P, faces, m="paint", part="hull", bev=0.012, mirror=True):
    """Armour plate: corners and the faces between them, with its edges just broken. Mirrored in x when wanted."""
    for s in ((1, -1) if mirror else (1,)):
        bm = bmesh.new(); V = [bm.verts.new(at(s * p[0], p[1], p[2])) for p in P]
        for f in faces: bm.faces.new([V[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 0.12], offset=bev * U, segments=2, profile=0.6, affect='EDGES')
        me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free(); me.materials.append(mats[m]); put(me, m, part, smooth=28)
def prismx(prof, xa, xb, m="paint", part="hull", bev=0.012, mirror=False, lean=0.0):
    """A side view (z, y) pulled across from xa to xb."""
    n = len(prof); P = [(xa, y, z) for z, y in prof] + [(xb - lean * (y - prof[0][1]), y, z) for z, y in prof]
    solid(P, [list(range(n)), list(range(n, 2 * n))[::-1]] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], m, part, bev, mirror)
def prismy(plan, ya, yb, m="paint", part="hull", bev=0.012, mirror=False, inset=0.0):
    """A plan (x, z) pulled upwards."""
    n = len(plan); c = (sum(p[0] for p in plan) / n, sum(p[1] for p in plan) / n); P = [(x, ya, z) for x, z in plan] + [(x + (c[0] - x) * inset, yb, z + (c[1] - z) * inset) for x, z in plan]
    solid(P, [list(range(n)), list(range(n, 2 * n))[::-1]] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], m, part, bev, mirror)
def B(p, s, m="paint", part="hull", bev=0.008, mirror=False, rot=(0, 0, 0)): box((s[0] * U, s[2] * U, s[1] * U), at(*p), m, part, rot=rot, bev=bev * U, mirror=mirror)
def L(a, b, r, m="steel", part="hull", n=10, mirror=False): rod(at(*a), at(*b), r * U, m, part, n, mirror)
def T(P, r, m="steel", part="hull", mirror=False, bend=0.05, n=5): tube([at(*p) for p in P], r * U, m, part, mirror=mirror, n=n, bend=bend * U)
def lath(prof, p, m="steel", part="hull", axis='z', n=28, mirror=False): lathe([((-a if axis == "y" else a) * U, r * U) for a, r in prof], at(*p), m, part, axis=axis, n=n, mirror=mirror)
def bolts(ps, r=0.012, part="hull", axis='z', m="paint"):
    for p in ps: lath([(0, 0), (0, r), (r * 0.7, r * 0.85), (r * 0.7, 0)], p, m, part, axis, 6)
def lamp(x, y, z, s):
    lath([(0.06, 0), (0.06, 0.075), (-0.02, 0.085), (-0.05, 0.085), (-0.05, 0.072), (-0.03, 0.068)], (x, y, z), "plastic", axis='y', n=24); lath([(-0.035, 0), (-0.032, 0.070)], (x, y, z), "lens", axis='y', n=24)
    T([(x - 0.12, y - 0.08, z - 0.05), (x - 0.12, y + 0.12, z - 0.07), (x + 0.12, y + 0.12, z - 0.07), (x + 0.12, y - 0.08, z - 0.05)], 0.009, "paint", bend=0.04)
# ------------------------------------------------ hull
DECK = 1.35; W = 1.74
if BIG: # a long shallow glacis over a sharp nose
    prismx([(-3.10, .50), (-3.52, .86), (-3.50, .98), (-2.35, 1.27), (-1.55, DECK), (3.38, DECK), (3.50, 1.24), (3.46, .74), (3.06, .46)], -1.10, 1.10)
    prismx([(-3.36, .98), (-2.35, 1.24), (-1.55, DECK), (3.38, DECK), (3.46, 1.26), (3.44, 1.04), (-3.30, .93)], 1.09, W, mirror=True)
else:
    prismx([(-2.95, .48), (-3.50, .92), (-3.44, 1.02), (-1.75, DECK), (3.30, DECK), (3.48, 1.10), (3.30, .60), (3.0, .46)], -1.10, 1.10)
    prismx([(-3.38, 1.00), (-1.75, DECK), (3.30, DECK), (3.46, 1.20), (3.44, 1.06), (-3.32, .95)], 1.09, W, mirror=True)
for s in (-1, 1): # mudguards, their rubber flaps, tow hooks and shackles
    B((s * 1.43, 0.86, -3.42), (0.60, 0.24, 0.014), "rubber", bev=0.003, rot=(8, 0, 0)); B((s * 1.43, 0.84, 3.52), (0.60, 0.34, 0.014), "rubber", bev=0.003)
    for z, d in ((-3.44, -1), (3.46, 1)):
        for q in (-0.05, 0.05): B((s * 0.72 + q, 0.80, z), (0.025, 0.16, 0.12), "paint")
        T([(s * 0.72 - 0.05, 0.78, z), (s * 0.72 - 0.055, 0.74, z + d * 0.14), (s * 0.72 + 0.055, 0.74, z + d * 0.14), (s * 0.72 + 0.05, 0.78, z)], 0.018, "steel", bend=0.06)
    lamp(s * 1.30, 1.27 if BIG else 1.24, -2.90, s); B((s * 1.50, 1.20, 3.50), (0.20, 0.09, 0.03), "plastic"); B((s * 1.53, 1.20, 3.518), (0.09, 0.05, 0.012), "red", bev=0.003); B((s * 1.45, 1.20, 3.518), (0.05, 0.05, 0.012), "lens", bev=0.003)
# driver's hatch with three glass blocks, set into the glacis
hz = -1.62; prismy([(-.40, hz - .30), (.40, hz - .30), (.46, hz + .10), (.34, hz + .34), (-.34, hz + .34), (-.46, hz + .10)], 1.325, 1.395, bev=0.018); B((0, 1.402, hz + 0.14), (0.16, 0.02, 0.03), "steel")
for i, a in ((-1, 24), (0, 0), (1, -24)): B((i * 0.25, 1.385, hz - 0.30 + abs(i) * 0.06), (0.21, 0.085, 0.08), "paint", rot=(0, 0, a)); B((i * 0.25 - i * 0.017, 1.392, hz - 0.342 + abs(i) * 0.06), (0.17, 0.05, 0.012), "glass", bev=0.002, rot=(0, 0, a))
# engine deck: grilles made of slats, covers with handles, filler caps
for s in (-1, 1):
    for z0, z1 in ((1.90, 2.55), (2.62, 3.27)):
        B((s * 0.56, DECK + 0.002, (z0 + z1) / 2), (0.92, 0.012, z1 - z0), "under", bev=0); n = 15
        for i in range(n): B((s * 0.56, DECK + 0.012, z0 + 0.03 + (z1 - z0 - 0.06) * i / (n - 1)), (0.90, 0.026, 0.012), "paint", bev=0.003, rot=(28, 0, 0))
        for x in (0.09, 1.03): B((s * x, DECK + 0.014, (z0 + z1) / 2), (0.035, 0.034, z1 - z0 + 0.03), "paint", bev=0.005)
        for z in (z0 - 0.005, z1 + 0.005): B((s * 0.56, DECK + 0.014, z), (0.97, 0.034, 0.03), "paint", bev=0.005)
    B((s * 1.40, DECK + 0.016, 1.55), (0.52, 0.030, 0.9), "paint"); T([(s * 1.33, DECK + 0.03, 1.30), (s * 1.33, DECK + 0.075, 1.30), (s * 1.47, DECK + 0.075, 1.30), (s * 1.47, DECK + 0.03, 1.30)], 0.008, "steel", bend=0.02)
    lath([(0, 0), (0, 0.10), (0.035, 0.10), (0.045, 0.085), (0.045, 0)], (s * 1.38, DECK, 2.55), "paint"); B((s * 1.38, DECK + 0.05, 2.55), (0.13, 0.016, 0.022), "steel")
    T([(s * 1.62, DECK + 0.03, 0.2), (s * 1.62, DECK + 0.03, 1.0), (s * 1.62, DECK + 0.03, 2.6), (s * 1.50, DECK + 0.03, 3.0), (s * 1.20, DECK + 0.03, 3.36)], 0.018, "steel", bend=0.12) # tow cable
    [B((s * 1.62, DECK + 0.025, z), (0.07, 0.035, 0.03), "paint", bev=0.004) for z in (0.3, 1.1, 1.9, 2.5)]
# back plate: exhaust louvres, a phone for the infantry, a spare track run
for i in range(11 if BIG else 7): B((0, 0.66 + i * 0.046, 3.487 - (0 if BIG else 0.05)), (1.55, 0.010, 0.05), "rim", bev=0.002, rot=(-30, 0, 0))
B((0, 0.89 if BIG else 0.80, 3.47 - (0 if BIG else 0.06)), (1.62, 0.54 if BIG else 0.36, 0.02), "under", bev=0.004); B((1.22, 1.08, 3.52), (0.18, 0.24, 0.10), "paint"); B((1.22, 1.08, 3.575), (0.13, 0.17, 0.01), "paint", bev=0.004)
for i in range(6): lath([(0, 0), (0, 0.020), (0.02, 0.020), (0.02, 0)], (-0.55 + i * 0.22, 1.22, 3.46), "steel", axis='y', n=8)
slope = lambda z: 1.27 + (z + 2.35) * (0.10 if z > -2.35 else 0.252) if BIG else 1.02 + (z + 3.44) * 0.195
for i in range(5): x = -0.5 + i * 0.25; B((x, slope(-2.72) + 0.035, -2.72), (0.225, 0.055, 0.16), "steel", rot=(14 if BIG else 11, 0, 0)); B((x, slope(-2.72) + 0.075, -2.72), (0.16, 0.030, 0.10), "rubber", rot=(14 if BIG else 11, 0, 0))
bolts([(x, slope(-3.2) + 0.012, -3.2) for x in (-0.9, -0.6, -0.3, 0, 0.3, 0.6, 0.9)], 0.016)
# hung skirts: thick blocks in front, thinner plates behind, each with its hinges
if BIG:
    E = [-3.18, -2.36, -1.54, -0.68, 0.18, 1.04, 1.90, 2.74]
    for i, (a, b) in enumerate(zip(E, E[1:])):
        t = 0.062 if i < 3 else 0.022; lo = 0.50 if i < 6 else 0.62; solid([(W, lo, a + .012), (W, 1.17, a + .012), (W, 1.17, b - .012), (W, lo if i != 6 else 0.80, b - .012), (W + t, lo, a + .012), (W + t, 1.17, a + .012), (W + t, 1.17, b - .012), (W + t, lo if i != 6 else 0.80, b - .012)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "paint", bev=0.010)
        for s in (-1, 1):
            for z in (a + 0.16, b - 0.16): L((s * (W + 0.02), 1.185, z - 0.07), (s * (W + 0.02), 1.185, z + 0.07), 0.020, "paint"); B((s * (W + t), 1.10, z), (0.012, 0.13, 0.05), "paint", bev=0.004); bolts([(s * (W + t + (0.005 if s > 0 else -0.012)), y, z) for y in (1.06, 1.13)], 0.010, axis='x')
else:
    for s in (-1, 1): B((s * W, 1.11, 0.05), (0.03, 0.12, 6.6), "paint"); [B((s * W, 1.03, -2.6 + i * 0.9), (0.02, 0.10, 0.04), "paint") for i in range(7)]
# ------------------------------------------------ running gear: links that follow the wheels, each with pads and end pins
WZ = [-2.4 + i * 0.8 for i in range(7)] if BIG else [-2.15 + i * 1.03 for i in range(5)]; WR = 0.35 if BIG else 0.40; X = 1.43
def path():
    P = [(-2.55, 0.045), (2.5, 0.045)]
    for a in range(0, 9): t = math.radians(-60 + a * 26); P.append((3.15 + 0.31 * cos(t), 0.76 + 0.31 * sin(t)))
    for i in range(1, 12): u = i / 12; P.append((3.0 - 6.0 * u, 1.055 - 0.030 * abs(math.sin(u * pi * 3))))
    for a in range(0, 9): t = math.radians(90 + a * 18); P.append((-3.10 + 0.31 * cos(t), 0.76 + 0.31 * sin(t)))
    return P
P = path(); D = [0]
for a, b in zip(P, P[1:] + P[:1]): D.append(D[-1] + math.dist(a, b))
n = int(D[-1] / 0.165); lk = []
def along(d):
    d %= D[-1]
    for i in range(len(P)):
        if D[i + 1] >= d: a, b = P[i], P[(i + 1) % len(P)]; t = (d - D[i]) / (D[i + 1] - D[i]); return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
bm = bmesh.new(); lay = {}
def cube(bm, c, s, M, mi, bev=0.0):
    g = bmesh.ops.create_cube(bm, size=1.0); vs = g["verts"]; fs = {f for v in vs for f in v.link_faces}
    for v in vs: v.co = M @ (Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) + Vector(c))
    for f in fs: f.material_index = mi
for i in range(n):
    a, b = along(D[-1] * (i - 0.5) / n), along(D[-1] * (i + 0.5) / n); c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); d = Vector((0, -(b[0] - a[0]), b[1] - a[1])).normalized(); out = d.cross(Vector((1, 0, 0)))
    if out.dot(Vector((0, -c[0], c[1] - 0.55))) < 0: out = -out
    for s in (-1, 1):
        M = Matrix.Translation(at(s * X, c[1], c[0])) @ Matrix((Vector((1, 0, 0)), d, out)).transposed().to_4x4() @ Matrix.Scale(U, 4)
        for q in (-1, 1): cube(bm, (q * 0.148, 0, 0), (0.265, 0.125, 0.045), M, 0); cube(bm, (q * 0.148, 0, 0.032), (0.225, 0.095, 0.030), M, 1)
        cube(bm, (0, 0, -0.055), (0.030, 0.075, 0.085), M, 0) # guide horn
        for q in (-1, 0, 1): cube(bm, (q * 0.298, 0.0825, 0), (0.045, 0.085, 0.056), M, 0)
        cube(bm, (0, 0.0825, 0), (0.60, 0.028, 0.028), M, 2)
me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free()
for m in ("rim", "rubber", "steel"): me.materials.append(mats[m])
put(me, "rim", "tracks", smooth=30)
def wheel(part, x, y, z, r, s, teeth=False):
    if teeth:
        for q in (-0.17, 0.17):
            lath([(-0.02, 0), (-0.02, r * 0.93), (0.02, r * 0.93), (0.02, 0)], (x + q, y, z), "steel", part, 'x', 44)
            for i in range(11): a = 2 * pi * i / 11; M = (0, y + r * cos(a), z + r * sin(a)); box((0.036 * U, 0.075 * U, 0.11 * U), at(x + q, M[1], M[2]), "steel", part, rot=(math.degrees(a), 0, 0), bev=0.008)
        lath([(-0.17, r * .62), (0.17, r * .62)], (x, y, z), "rim", part, 'x', 32)
    else:
        for q in (-0.125, 0.125): # a pair of dished discs with solid rubber tyres
            o = 1 if q * s > 0 else -1
            lath([(-0.080, r - .055), (-0.080, r - .012), (-0.066, r), (0.066, r), (0.080, r - .012), (0.080, r - .055)], (x + q, y, z), "rubber", part, 'x', 44)
            lath([(o * 0.082, r - .050), (o * 0.082, r - .072), (o * 0.030, r - .095), (o * 0.018, r * .42), (o * 0.055, r * .36), (o * 0.055, 0)], (x + q, y, z), "paint", part, 'x', 44)
        for i in range(10): a = 2 * pi * i / 10; lath([(0, 0), (0, .017), (s * .022, .015), (s * .022, 0)], (x + s * 0.145, y + r * .50 * cos(a), z + r * .50 * sin(a)), "steel", part, 'x', 6)
    e = x + s * (0.19 if teeth else 0.18); lath([(0, r * .40), (s * .05, r * .37), (s * .075, r * .28), (s * .085, 0)], (e, y, z), "paint", part, 'x', 28)
    for i in range(8): a = 2 * pi * i / 8; lath([(0, 0), (0, .012), (s * .016, .011), (s * .016, 0)], (e + s * .055, y + r * .32 * cos(a), z + r * .32 * sin(a)), "steel", part, 'x', 6)
own = {}; k = 0
for s in (-1, 1):
    for z in WZ: wheel("k%d" % k, s * X, WR + 0.095, z, WR, s); own["k%d" % k] = at(s * X, WR + 0.095, z); k += 1
    for z in (-3.10, 3.15): wheel("k%d" % k, s * X, 0.76, z, 0.27, s, z > 0); own["k%d" % k] = at(s * X, 0.76, z); k += 1
    for z in WZ: prismx([(z + .02, .34), (z + .10, .42), (z + .52, .66), (z + .50, .76), (z - .04, .50)], s * 1.10, s * 1.17, "paint", bev=0.006) # suspension arms
    for z in (-1.6, 0.4, 2.2): lath([(-.10, 0), (-.10, .085), (.10, .085), (.10, 0)], (s * X, 0.92, z), "rubber", 'hull', 'x', 24)
# ------------------------------------------------ turret
def Y(y): return RING + y
def tb(p, s, m="paint", **k): B((p[0], Y(p[1]), p[2]), s, m, "turret", **k)
lath([(0, 0), (0, 1.16), (0.10, 1.16), (0.10, 0)], (0, RING - 0.01, 0.1), "rim", "turret", n=56)
if BIG: # flat slabs meeting at hard angles: long sloping cheeks, a wedge roof and an overhanging bustle
    Q = [(.44, .12, -1.62), (.44, .74, -1.40), (1.40, .16, -.98), (1.34, .74, -.70), (1.46, .16, .55), (1.40, .80, .55), (1.40, .24, 2.02), (1.33, .80, 2.02), (.44, .90, -.30), (.98, .92, .10), (1.02, .90, 1.95), (0, .24, 2.05), (0, .90, 2.0), (0, .12, .4), (0, .92, -.25)]
    solid([(q[0], Y(q[1]), q[2]) for q in Q], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (1, 8, 9, 3), (3, 9, 5), (5, 9, 10, 7), (6, 7, 10, 12, 11), (8, 14, 12, 10, 9), (0, 2, 4, 13), (4, 6, 11, 13)], bev=0.014, part="turret")
    prismx([(-1.40, Y(.725)), (-1.02, Y(.80)), (-.28, Y(.905)), (-.28, Y(.60)), (-1.0, Y(.69)), (-1.40, Y(.69))], -.45, .45, part="turret")
    for s in (-1, 1):
        # sponson boxes along the sides, each with lids, hinges and latches
        for a, b in ((.62, 1.28), (1.31, 1.98)):
            solid([(1.36, Y(.28) - RING + RING, a), (1.36, Y(.72), a), (1.36, Y(.72), b), (1.36, Y(.28), b), (1.60, Y(.30), a), (1.55, Y(.70), a), (1.55, Y(.70), b), (1.60, Y(.30), b)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], part="turret", bev=0.012, mirror=False) if s > 0 else solid([(-1.36, Y(.28), a), (-1.36, Y(.72), a), (-1.36, Y(.72), b), (-1.36, Y(.28), b), (-1.60, Y(.30), a), (-1.55, Y(.70), a), (-1.55, Y(.70), b), (-1.60, Y(.30), b)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], part="turret", bev=0.012, mirror=False)
            for z in (a + .14, b - .14): tb((s * 1.585, .60, z), (.02, .07, .035), "steel", bev=.004)
        for y in (.80, .92): T([(s * 1.36, Y(y), .60), (s * 1.58, Y(y), .60), (s * 1.58, Y(y), 2.0), (s * 1.36, Y(y), 2.0)], .012, "paint", "turret", bend=.05) # rails
        for z in (.75, 1.3, 1.9): L((s * 1.58, Y(.70), z), (s * 1.58, Y(.92), z), .010, "paint", "turret")
    G = 2.60; R0 = 2.04
    for y in (.30, .52, .74): T([(-1.30, Y(y), R0), (-1.30, Y(y), G), (1.30, Y(y), G), (1.30, Y(y), R0)], .015, "paint", "turret", bend=.08)
    for i in range(9): L((-1.30 + i * .325, Y(.30), G), (-1.30 + i * .325, Y(.74), G), .010, "paint", "turret")
    for i in range(12): L((-1.25 + i * .227, Y(.30), R0), (-1.25 + i * .227, Y(.30), G), .007, "paint", "turret")
    tb((-.78, .50, 2.30), (.80, .36, .40), "canvas", bev=.05); tb((.05, .46, 2.32), (.62, .28, .36), "paint", bev=.012); [L((x, Y(.40), 2.30), (x + .62, Y(.40), 2.30), .12, "canvas", "turret", 18) for x in (.50,)]; L((.46, Y(.62), 2.36), (1.22, Y(.62), 2.36), .10, "canvas", "turret", 18)
    for x in (-1.0, -.55): tb((x, .50, 2.30), (.03, .37, .41), "seat", bev=.052)
else: # a small wedge with applique plates bolted on
    Q = [(.36, .12, -1.50), (.36, .60, -1.32), (1.12, .14, -.55), (1.04, .66, -.35), (1.22, .16, .60), (1.12, .74, .60), (.96, .22, 1.62), (.90, .74, 1.55), (.36, .84, -.25), (.80, .86, .10), (.72, .84, 1.45), (0, .22, 1.66), (0, .84, 1.50), (0, .12, .3), (0, .86, -.2)]
    solid([(q[0], Y(q[1]), q[2]) for q in Q], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (1, 8, 9, 3), (3, 9, 5), (5, 9, 10, 7), (6, 7, 10, 12, 11), (8, 14, 12, 10, 9), (0, 2, 4, 13), (4, 6, 11, 13)], bev=0.014, part="turret")
    prismx([(-1.32, Y(.60)), (-.90, Y(.71)), (-.23, Y(.845)), (-.23, Y(.56)), (-1.0, Y(.57)), (-1.32, Y(.575))], -.37, .37, part="turret")
    for s in (-1, 1): # reactive armour bricks, tilted with the wall
        for i in range(3):
            for j in range(2): tb((s * (1.225 - j * .035), .29 + j * .27, -.30 + i * .34), (.09, .25, .32), "paint2" if (i + j) % 2 else "paint", bev=.012, rot=(0, s * -8, s * (9 if i < 1 else 0)))
    for y in (.32, .56): T([(-.85, Y(y), 1.60), (-.85, Y(y), 2.05), (.85, Y(y), 2.05), (.85, Y(y), 1.60)], .015, "paint", "turret", bend=.08)
    for i in range(7): L((-.85 + i * .283, Y(.32), 2.05), (-.85 + i * .283, Y(.56), 2.05), .010, "paint", "turret"); L((-.80 + i * .266, Y(.32), 1.6), (-.80 + i * .266, Y(.32), 2.05), .007, "paint", "turret")
    tb((-.35, .46, 1.83), (.75, .28, .34), "canvas", bev=.05); L((.15, Y(.45), 1.82), (.75, Y(.45), 1.82), .13, "canvas", "turret", 18)
top = .92 if BIG else .86
for s in (-1, 1):
    # the open hatches people stand in, ringed by periscopes
    x, z = s * .48, .35; lath([(-.02, .42), (.075, .40), (.10, .37), (.10, .30), (-.02, .30)], (x, Y(top), z), "paint", "turret", n=40); lath([(.055, 0), (.056, .30)], (x, Y(top), z), "under", "turret", n=30)
    for i in range(7 if s > 0 else 4): a = 2 * pi * i / (7 if s > 0 else 4) + .3; q = (x + math.sin(a) * .365, top + .115, z + cos(a) * .365); tb(q, (.13, .075, .07), "paint", bev=.008, rot=(0, 0, math.degrees(a))); tb((x + math.sin(a) * .402, top + .120, z + cos(a) * .402), (.10, .042, .008), "glass", bev=.001, rot=(0, 0, math.degrees(a)))
    lath([(0, 0), (0, .345), (.035, .345), (.05, .31), (.05, 0)], (0, 0, 0), "paint", "turret", n=36); o = parts["turret"][-1]; o.matrix_world = Matrix.Translation(at(x, Y(top + .20), z + .47)) @ Matrix.Rotation(math.radians(72), 4, 'X') # lid, hinged back
    n = 6 if BIG else 4 # smoke launchers in a fan
    for i in range(n): r = i // 2; c = i % 2; q = Vector((s * ((1.44 if BIG else 1.18) + .02 * r), Y(.50 + .10 * c), (-.42 if BIG else -.52) + r * .15)); d = Vector((s * (.55 + .12 * r), .42, -.75 + .12 * r)).normalized(); L(q - d * .06, q + d * .16, .043, "paint", "turret", 16); L(q + d * .155, q + d * .165, .036, "rubber", "turret", 16)
    tb((s * (1.42 if BIG else 1.16), .52, -.22 if BIG else -.37), (.05, .26, .46), "paint")
    lath([(0, .035), (.10, .032), (.12, .012)], (s * .95 if BIG else s * .70, Y(top - .03), 1.55 if BIG else 1.30), "rubber", "turret", n=14); L((s * .95 if BIG else s * .70, Y(top + .08), 1.55 if BIG else 1.30), (s * 1.02 if BIG else s * .76, Y(top + 1.75), 1.85), .007, "plastic", "turret", 6)
# gunner's sight, the commander's own thermal sight, wind mast
tb((.62 if BIG else -.42, top + .09, -.36), (.36, .22, .42), "paint", bev=.02); tb((.62 if BIG else -.42, top + .10, -.575), (.24, .13, .01), "glass", bev=.002); tb((.62 if BIG else -.42, top + .205, -.40), (.40, .02, .50), "paint", bev=.006)
x = -.62 if BIG else .40; lath([(0, .17), (.05, .17), (.06, .145), (.30, .145), (.34, .11), (.34, 0)], (x, Y(top - .02), -.42), "paint", "turret", n=32); tb((x, top + .19, -.565), (.15, .13, .02), "glass", bev=.004)
L((0, Y(top), 1.35), (0, Y(top + .38), 1.35), .014, "paint", "turret"); lath([(0, 0), (0, .035), (.09, .035), (.09, 0)], (0, Y(top + .36), 1.35), "plastic", "turret", n=14)
bolts([(sx * a, Y(top) - .004, b) for sx in (-1, 1) for a, b in ((.15, .1), (.15, .6), (.15, 1.1), (.80, 1.1), (.60, 1.3))], .014, "turret")
for s in (-1, 1): T([(s * .20, Y(top), .95), (s * .20, Y(top + .06), .95), (s * .20, Y(top + .06), 1.15), (s * .20, Y(top), 1.15)], .009, "steel", "turret", bend=.03)
# heavy machine gun by the commander: receiver, jacketed barrel, ammunition box, belt, spade grips. Its muzzle is where Arsenal fires from.
g = (.90, top + .28, 0); L((.90, Y(top - .02), .10), (.90, Y(top + .20), .02), .030, "steel", "turret", 12); tb((.90, top + .27, .02), (.075, .11, .46), "gloss", bev=.008); L((.90, Y(top + .285), -.22), (.90, Y(top + .285), -.56), .026, "gloss", "turret", 14); L((.90, Y(top + .285), -.5), (.90, Y(top + .285), -1.05), .016, "gloss", "turret", 12); L((.90, Y(top + .285), -1.03), (.90, Y(top + .285), -1.10), .022, "gloss", "turret", 12)
for i in range(6): L((.90, Y(top + .285), -.27 - i * .045), (.90, Y(top + .285), -.285 - i * .045), .0275, "under", "turret", 10)
tb((1.05, top + .24, .03), (.17, .19, .28), "canvas", bev=.01); [tb((.985 - i * .012, top + .335 + .010 * math.sin(i), .03), (.012, .018, .07), "bright" if i % 2 else "caliper", bev=.002) for i in range(5)]
for s in (-1, 1): L((.90 + s * .035, Y(top + .22), .27), (.90 + s * .035, Y(top + .33), .27), .013, "rubber", "turret", 10)
# ------------------------------------------------ gun: mantlet, thermal sleeve in clamped sections, fume extractor, muzzle
gx, gy, gz = GUN; r = .098 if BIG else .078; Ln = 4.4 if BIG else 3.6; P3 = "barrel"
def gl(prof, m="paint", n=36): lath([(z, q) for z, q in prof], (0, gy, gz), m, P3, axis='y', n=n)
solid([(.42, gy - .24, gz + .30), (.42, gy + .26, gz + .30), (.40, gy + .20, gz - .30), (.40, gy - .18, gz - .30), (.26, gy + .12, gz - .52), (.26, gy - .12, gz - .52), (0, gy - .24, gz + .30), (0, gy + .26, gz + .30), (0, gy + .20, gz - .30), (0, gy - .18, gz - .30), (0, gy + .12, gz - .52), (0, gy - .12, gz - .52)], [(0, 1, 2, 3), (3, 2, 4, 5), (1, 7, 8, 2), (2, 8, 10, 4), (0, 3, 9, 6), (3, 5, 11, 9), (4, 10, 11, 5)], part=P3, bev=.012)
gl([(-.48, r * 1.9), (-.62, r * 1.85), (-.80, r * 1.35)]); s0 = -.62; e0 = -.5 - Ln
gl([(s0, r * 1.18), (e0 + .30, r * 1.02)])
for i in range(6): z = -.95 - i * (Ln - 1.0) / 5.6; gl([(z + .025, r * 1.1), (z + .022, r * 1.26), (z - .022, r * 1.26), (z - .025, r * 1.1)], "paint2"); B((0, gy + r * 1.28, gz + z), (.030, .020, .034), "steel", P3, bev=.004)
c = -.5 - Ln * .52; gl([(c + .34, r * 1.1), (c + .27, r * 1.42), (c + .20, r * 1.50), (c - .20, r * 1.50), (c - .27, r * 1.42), (c - .34, r * 1.1)])
if BIG: gl([(e0 + .30, r * .98), (e0 + .10, r * .96), (e0 + .09, r * 1.18), (e0, r * 1.18), (e0, r * .62), (e0 + .5, r * .62)], "rim"); B((0, gy + r * 1.35, gz + e0 + .05), (.05, .05, .08), "steel", P3)
else: # a slotted muzzle brake
    gl([(e0 + .30, r * .98), (e0 + .20, r * .98), (e0 + .18, r * 1.5), (e0 - .18, r * 1.5), (e0 - .20, r * 1.2), (e0 - .20, r * .62), (e0 + .3, r * .62)], "rim"); [B((0, gy, gz + e0 + q), (r * 3.06, r * 1.2, .06), "under", P3, bev=.004) for q in (-.08, .06)]
gl([(e0 + .2, r * .60), (e0 + .201, 0)], "under"); L((.24, gy + .03, gz - .45), (.24, gy + .03, gz - .78), .020, "gloss", P3)
for q in parts:
    for o in parts[q]:
        c = sum((o.matrix_world @ v.co for v in o.data.vertices), Vector()) / max(1, len(o.data.vertices))
        if abs(c.x) > 2.1 * U or abs(c.y) > 6.5 * U or c.z > 3.6 * U: print("STRAY", q, len(o.data.vertices), [round(v, 2) for v in c], o.data.materials[0].name)
own["turret"] = at(0, RING, 0); own["barrel"] = at(*GUN)
if len(arg) > 2:
    nm = arg[0].replace(" ", "_"); COL = {"paint": (.115, .12, .07), "paint2": (.06, .055, .035), "rubber": (.015, .015, .015), "steel": (.16, .15, .14), "rim": (.07, .065, .06), "under": (.008, .008, .008), "canvas": (.12, .11, .06), "glass": (.02, .06, .06), "gloss": (.03, .03, .03), "plastic": (.03, .03, .03), "seat": (.04, .04, .03), "bright": (.6, .5, .3), "caliper": (.5, .3, .05)}
    for m, c in COL.items():
        q = mats[m]; q.use_nodes = True; b = q.node_tree.nodes.get("Principled BSDF")
        if b: b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = .6
    for v, e in (("f", (5.6, 7.6, 2.7)), ("b", (-6.0, -6.6, 3.4)), ("s", (9.5, 0.6, 1.5))): picture(arg[2] + "/tk_%s_%s.jpg" % (nm, v), tuple(q * U for q in e), (0, .3 * U, 1.0 * U), 42, (1120, 630), 12)
if arg[1] != "-": finish_car(arg[1], own)
