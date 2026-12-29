"""Models a soldier's kit from scratch to fit the uniform from uniform.py, then joins, thins and weights everything.
blender -b --factory-startup -P kit.py -- <folder with jacket.npz and trousers.npz>      Leaves <folder>/soldier.npz and pictures.
Blender axes: he faces -y, his left is +x, z is up. art/soldier_out.gd turns it to the game's axes.
Material numbers (red x 20): 0 cloth, 1 webbing, 2 dark plastic, 3 leather, 4 rubber, 5 metal, 6 lens, 7 trousers cloth, 8 helmet cover. Green is shade, blue is wear on edges."""
import bpy, bmesh, sys, math, time, faulthandler, numpy as np; faulthandler.enable()
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
out = sys.argv[-1]; K = 1.07; t0 = time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
J = {'sh': (.176, .005, 1.365), 'el': (.285, .010, 1.105), 'wr': (.372, -.052, .880), 'hip': (.090, .0, .880), 'kn': (.133, .012, .475), 'an': (.172, .055, .085)}
J = {k: np.array(v) * K for k, v in J.items()}
cloth = {n: np.load(f'{out}/{n}.npz') for n in ('jacket', 'trousers')}
tree = {n: BVHTree.FromPolygons([tuple(p) for p in c['v']], [tuple(map(int, t)) for t in c['t']]) for n, c in cloth.items()}
_v, _t = cloth['jacket']['v'], cloth['jacket']['t']; _k = (np.abs(_v[:, 0]) < np.where(_v[:, 2] < 1.33, .205 - .05 * np.clip((_v[:, 2] - 1.15) / .18, 0, 1) * 0, 9))[_t].all(1); tree['torso'] = BVHTree.FromPolygons([tuple(p) for p in _v], [tuple(map(int, q)) for q in _t[_k]])
parts = {}   # piece -> list of (points, triangles, material, bone or None)

def emit(piece, bm, mat, bone):
    bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.verts.index_update(); parts.setdefault(piece, []).append((np.array([v.co for v in bm.verts]), np.array([[v.index for v in f.verts] for f in bm.faces]), mat, bone)); bm.free()

def box(piece, at, size, mat, bone, turn=None, r=.006, seg=2, puff=0.0, taper=(1, 1), fn=None, cuts=0):
    """A box with rounded edges. puff: swells the faces like stuffed cloth. fn: moves each point afterwards."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: k = v.co.z + .5; v.co = Vector((v.co.x * size[0] * (taper[0] + (1 - taper[0]) * k), v.co.y * size[1] * (taper[1] + (1 - taper[1]) * k), v.co.z * size[2]))
    if cuts: bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    if puff:
        for v in bm.verts:
            a, b, c = (2 * v.co[i] / size[i] for i in range(3)); v.co.y += math.copysign(puff, v.co.y) * max(0, 1 - a * a) * max(0, 1 - c * c)
    sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .7]; bmesh.ops.bevel(bm, geom=sharp, offset=r, segments=seg, profile=.6, affect='EDGES', clamp_overlap=True)
    if turn is not None: bmesh.ops.rotate(bm, matrix=turn, verts=bm.verts[:], cent=(0, 0, 0))
    bmesh.ops.translate(bm, vec=at, verts=bm.verts[:])
    if fn:
        for v in bm.verts: v.co = Vector(fn(v.co))
    emit(piece, bm, mat, bone)

def lathe(piece, prof, mat, bone, at, axis=(0, 0, 1), n=20, flat=1.0):
    """Turns a line of (radius, height) round an axis."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(axis).normalized()).to_matrix(); bm = bmesh.new(); rows = []
    for rad, h in prof: rows.append([bm.verts.new(q @ Vector((math.cos(a) * rad, math.sin(a) * rad * flat, h)) + Vector(at)) for a in np.linspace(0, math.tau, n, endpoint=False)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1]); emit(piece, bm, mat, bone)

def tube(piece, pts, rad, mat, bone, n=8):
    pts = [Vector(p) for p in pts]; bm = bmesh.new(); rows = []; up = Vector((0, 0, 1))
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); x = d.cross(up if abs(d.z) < .9 else Vector((1, 0, 0))).normalized(); y = d.cross(x); rows.append([bm.verts.new(p + (x * math.cos(a) + y * math.sin(a)) * (rad[i] if hasattr(rad, '__len__') else rad)) for a in np.linspace(0, math.tau, n, endpoint=False)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1]); emit(piece, bm, mat, bone)

def out_to(n, o, d, lo=.0): # how far the cloth is from o towards d: the outermost hit
    o = Vector(o); d = Vector(d).normalized(); far = lo; p = o + d * .6
    h = tree[n].ray_cast(p, -d, .6)
    return max(lo, .6 - h[3]) if h[0] else far

def strap(piece, ring, w, th, mat, bone, closed=True):
    """A band: ring is a list of (point, outwards, along the width)."""
    bm = bmesh.new(); rows = []
    for p, o, u in ring: p, o, u = Vector(p), Vector(o), Vector(u); rows.append([bm.verts.new(p + u * w * a + o * b) for a, b in ((-.5, 0), (-.5, th * .7), (-.44, th), (.44, th), (.5, th * .7), (.5, 0))])
    n = len(rows)
    for i in range(n if closed else n - 1):
        a, b = rows[i], rows[(i + 1) % n]
        for j in range(5): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); emit(piece, bm, mat, bone)

def round_body(z, grow, n=40, src='torso', c=(0, -.01)): # a ring round the torso
    r = [out_to(src, (c[0], c[1], z), (math.sin(a), -math.cos(a), 0), .1) + grow for a in np.linspace(0, math.tau, n, endpoint=False)]
    for _ in range(3): r = [max(r[i], (r[i - 1] + r[(i + 1) % n]) / 2) for i in range(n)]
    return [((c[0] + math.sin(a) * q, c[1] - math.cos(a) * q, z), (math.sin(a), -math.cos(a), 0), (0, 0, 1)) for a, q in zip(np.linspace(0, math.tau, n, endpoint=False), r)]

def limb(a, b, t, grow, src, n=24, tilt=0): # a ring round an arm or leg
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); c = a.lerp(b, t); x = Vector((0, -1, 0)); x = (x - d * x.dot(d)).normalized(); y = d.cross(x); res = []
    for q in np.linspace(0, math.tau, n, endpoint=False): o = x * math.cos(q) + y * math.sin(q); h = tree[src].ray_cast(c, o, .2); res.append((c + o * ((h[3] if h[0] else .07) + grow) + d * tilt * math.cos(q), o, d))
    return res

def on_front(x, z, off=0.0, back=False): # a place on the front of the chest
    s = 1 if back else -1; h = tree['jacket'].ray_cast(Vector((x, s * .6, z)), Vector((0, -s, 0)), .7); return s * .6 - s * h[3] + s * off if h[0] else s * (.12 + off)

# ---- plate carrier
Zt, Zb = 1.44, 1.10; front = min(on_front(x, z) for x in (-.07, 0, .07) for z in (1.2, 1.3, 1.36)); rear = max(on_front(x, z, 0, True) for x in (-.08, 0, .08) for z in (1.2, 1.3, 1.38)); print('CHEST', round(front, 3), round(rear, 3))
curve = lambda s, y0: (lambda p: (p[0], p[1] + s * (-1) * (abs(p[0]) / .15) ** 2 * .030, p[2]))   # wraps round the ribs
def plate(y, s, top): # s -1 front, 1 back
    def fn(p):
        k = max(0, (p[2] - (top - .10)) / .10); x = p[0] * (1 - .34 * k); return (x, p[1] - s * (abs(x) / .15) ** 2 * .034 + (-s) * .012 * k, p[2])
    box('vest', (0, y + s * .016, (top + Zb) / 2), (.292, .040, top - Zb), 1, 1, r=.011, seg=3, puff=.004, fn=fn, cuts=7)
    return fn
ff = plate(front, -1, 1.435); fb = plate(rear, 1, 1.475)
for i in range(5): z = 1.125 + i * .040; yy = front - .0385; strap('vest', [((x, ff((x, yy, z))[1], z), (0, -1, 0), (0, 0, 1)) for x in np.linspace(-.135, .135, 15)], .025, .0022, 1, 1, False) if i > 2 else None
for i in range(6): z = 1.14 + i * .044; yy = rear + .0385; strap('vest', [((x, fb((x, yy, z))[1], z), (0, 1, 0), (0, 0, 1)) for x in np.linspace(-.135, .135, 15)], .025, .0022, 1, 1, False)
for s in (-1, 1): # over the shoulders
    pts = []
    for t in np.linspace(0, 1, 15):
        y = front - .012 + (rear - front + .024) * t; x = s * (.088 + .010 * math.sin(math.pi * t)); h = tree['jacket'].ray_cast(Vector((x, y, 1.9)), Vector((0, 0, -1)), .6); z = (1.9 - h[3]) if h[0] else 1.42; e = min(t, 1 - t); pts.append(Vector((x, y, max(z + .006, 1.40 + .0 * t) if e > .05 else (1.40 if t < .5 else 1.44))))
    for _ in range(2): pts = [pts[0]] + [(a + b * 2 + c) / 4 for a, b, c in zip(pts, pts[1:], pts[2:])] + [pts[-1]]
    ring = []
    for i, p in enumerate(pts): d = (pts[min(i + 1, 14)] - pts[max(i - 1, 0)]).normalized(); o = Vector((1, 0, 0)).cross(d).normalized(); o = o if o.dot(p - Vector((s * .09, 0, 1.25))) > 0 else -o; ring.append((p, o, (1, 0, 0)))
    strap('vest', ring, .062, .016, 1, 1, False)
    ring = [((p[0][0], p[0][1], 1.20), p[1], p[2]) for p in round_body(1.20, .006)]; ring = [r for r in ring if r[0][0] * s > .10]; ring.sort(key=lambda r: r[0][1]); strap('vest', ring, .125, .016, 1, 1, False) # side panels
    ring = [((p[0][0], p[0][1], 1.20), p[1], p[2]) for p in round_body(1.20, .022)]; ring = [r for r in ring if r[0][0] * s > .12]; ring.sort(key=lambda r: r[0][1])
    for dz in (-.038, .0, .038): strap('vest', [((a[0], a[1], 1.20 + dz), b, c) for a, b, c in ring], .024, .0025, 1, 1, False)
yf = front - .040
for i in (-1, 0, 1): # three magazine pouches, a magazine in each, a bungee over the top
    x = i * .086; y0 = ff((x, yf, 1.2))[1]; tz = Matrix.Rotation(-i * .16, 3, 'Z')
    box('vest', (x, y0 - .018, 1.170), (.078, .036, .135), 1, 1, tz, r=.007, seg=3, puff=.005, taper=(.96, .9), cuts=4)
    box('vest', (x, y0 - .017, 1.262), (.062, .024, .062), 2, 1, tz @ Matrix.Rotation(.04, 3, 'X'), r=.004); box('vest', (x, y0 - .017, 1.296), (.066, .029, .010), 2, 1, tz, r=.003)
    strap('vest', [((x + a, y0 - .0405 + (abs(a) / .04) ** 2 * .004 + i * a * -.16, 1.19), (0, -1, 0), (0, 0, 1)) for a in np.linspace(-.039, .039, 6)], .020, .002, 1, 1, False)
    tube('vest', [(x + a * .034, y0 - .037 + (.006 if abs(a) == 1 else 0) - i * a * .005, 1.238 + (0 if abs(a) == 1 else .03) * 0 + .064 * (1 - abs(a)) * .92) for a in (-1, -.6, -.15, .15, .6, 1)], .0022, 2, 1, 6)
box('vest', (0, ff((0, yf, 1.36))[1] - .010, 1.352), (.165, .020, .078), 1, 1, r=.006, seg=3, puff=.005, cuts=4); strap('vest', [((x, ff((0, yf, 1.36))[1] - .0265, 1.378), (0, -1, 0), (0, 0, 1)) for x in np.linspace(-.078, .078, 6)], .030, .0025, 1, 1, False)
rx = .148; ry = front + .010 # radio with its aerial, on his left
box('vest', (rx, ry - .012, 1.262), (.052, .038, .135), 1, 1, Matrix.Rotation(-.5, 3, 'Z'), r=.006, seg=2, puff=.003, cuts=3); box('vest', (rx, ry - .012, 1.345), (.046, .030, .060), 2, 1, Matrix.Rotation(-.5, 3, 'Z'), r=.004); lathe('vest', [(.007, 0), (.007, .014), (.0045, .018), (.004, .05), (.0032, .20), (.0032, .212)], 2, 1, (rx + .010, ry - .006, 1.375)); lathe('vest', [(.007, 0), (.007, .012), (.005, .014)], 2, 1, (rx - .010, ry - .016, 1.375))
box('vest', (.095, front - .018, 1.405), (.030, .022, .048), 2, 1, r=.005); tube('vest', [(.095, front - .026, 1.385), (.108, front - .046, 1.345), (.130, front - .044, 1.33), (.146, front - .020, 1.37)], .0028, 2, 1, 6)
box('vest', (0, fb((0, rear + .04, 1.33))[1] + .020, 1.315), (.215, .070, .225), 1, 1, r=.018, seg=3, puff=.012, taper=(1, .9), cuts=6); box('vest', (0, fb((0, rear + .04, 1.2))[1] + .056, 1.262), (.165, .030, .105), 1, 1, r=.010, seg=3, puff=.006, cuts=4) # small pack
for s in (-1, 1): strap('vest', [((s * .070, rear + .038 + .058 * math.sin(math.pi * t) ** .4, 1.425 - .225 * t), (0, 1, 0), (1, 0, 0)) for t in np.linspace(0, 1, 9)], .020, .004, 1, 1, False)
# ---- belt with pouches, holster
def waist(g): return round_body(1.005, g, 44)
strap('belt', waist(.008), .050, .007, 1, 0); strap('belt', waist(.0145), .026, .0025, 1, 0); W = waist(.014)
def hang(piece, deg, size, mat, dz=0, **k):
    a = math.radians(deg) % math.tau; p, o, _ = W[int(round(a / math.tau * 44)) % 44]; d = Vector(o); box(piece, (Vector(p) + d * size[1] * .52 + Vector((0, 0, dz))), size, mat, 0, Matrix.Rotation(math.atan2(d.x, -d.y), 3, 'Z'), **k)
box('belt', Vector(W[0][0]) + Vector((0, -.006, 0)), (.052, .012, .040), 2, 0, r=.004)
for deg, sz, dz in ((38, (.075, .040, .105), -.020), (62, (.075, .042, .110), -.022), (96, (.095, .055, .130), -.028), (150, (.120, .055, .125), -.018), (205, (.115, .055, .125), -.018), (318, (.052, .034, .098), -.014), (298, (.052, .034, .098), -.014)):
    hang('belt', deg, sz, 1, dz, r=.008, seg=3, puff=.005, taper=(.97, .92), cuts=4); a = math.radians(deg); p, o, _ = W[int(round(a / math.tau * 44)) % 44]; d = Vector(o); box('belt', Vector(p) + d * (sz[1] * 1.06) + Vector((0, 0, dz + sz[2] * .28)), (sz[0] * .98, .008, sz[2] * .42), 1, 0, Matrix.Rotation(math.atan2(d.x, -d.y), 3, 'Z'), r=.003, puff=.002, cuts=2)
R = lambda v: Vector((-v[0], v[1], v[2])) # his right side
hip, kn, an = Vector(J['hip']), Vector(J['kn']), Vector(J['an'])
for t in (.26, .40): strap('holster', limb(R(hip), R(kn), t, .006, 'trousers'), .034, .004, 1, 12)
hx = max(-r[0][0] for r in limb(R(hip), R(kn), .33, .004, 'trousers')) - .012; cz = R(hip).lerp(R(kn), .24)
box('holster', (-hx - .008, cz.y - .005, cz.z), (.016, .125, .165), 2, 12, r=.006); box('holster', (-hx - .036, cz.y - .008, cz.z - .008), (.036, .056, .175), 2, 12, Matrix.Rotation(.10, 3, 'X'), r=.009, seg=3); box('holster', (-hx - .036, cz.y + .034, cz.z + .098), (.026, .040, .086), 2, 12, Matrix.Rotation(-.30, 3, 'X'), r=.006); box('holster', (-hx - .036, cz.y - .002, cz.z + .088), (.026, .070, .030), 5, 12, r=.004)
# ---- knee pads
for s, bt, bs in ((1, 9, 10), (-1, 12, 13)):
    a, b, c = (Vector((s * abs(v[0]), v[1], v[2])) for v in (hip, kn, an)); y = min(p[0][1] for p in limb(a, b, .995, .002, 'trousers')); bm = bmesh.new(); g = []
    for i in range(13):
        row = []
        for j in range(11):
            u, v = j / 5 - 1, i / 6 - 1; e = 1 - max(abs(u) ** 3, abs(v) ** 3); w = .062 * (1 - .16 * v * v - (.10 * v if v < 0 else 0)); row.append(bm.verts.new((b.x + u * w, y - .026 * max(0, e) ** .5 + .050 * u * u + .014 * max(0, abs(v) - .55) - .004 * math.exp(-((abs(u) - .45) / .1) ** 2), b.z + .012 + v * .088)))
        g.append(row)
    for i in range(12):
        for j in range(10): bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); ex = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.008); emit('knees', bm, 4, 15 if s > 0 else 16)
    strap('knees', limb(a, b, .90, .005, 'trousers'), .026, .003, 1, bt); strap('knees', limb(b, c, .13, .005, 'trousers'), .026, .003, 1, bs)
# ---- boots: slices through the foot, sole first
for s, bone in ((1, 11), (-1, 14)):
    at = Vector((s * J['an'][0], J['an'][1], 0)); yaw = Matrix.Rotation(s * .16, 3, 'Z'); N = 28
    def ring(z, l0, l1, wd, w2, sq=2.6): # heel, toe, half width at the ball, half width at the heel
        r = []
        for q in np.linspace(0, math.tau, N, endpoint=False):
            cy, cx = math.cos(q), math.sin(q); f = lambda c: math.copysign(abs(c) ** (2 / sq), c); y = (l0 - l1) / 2 + (l0 + l1) / 2 * f(cy); k = (y + l1) / (l0 + l1); wid = wd * (1 - k) + w2 * k if k > .32 else wd * (1 - .02 * (.32 - k)); wid -= .013 * math.exp(-((k - .55) / .12) ** 2); r.append(yaw @ Vector((f(cx) * wid + s * -.004 * math.sin(math.pi * k), y, z)) + at)
        return r
    def loft(rows, mat, cap=True):
        bm = bmesh.new(); vs = [[bm.verts.new(p) for p in r] for r in rows]
        for a, b in zip(vs, vs[1:]):
            for i in range(N): bm.faces.new((a[i], b[i], b[(i + 1) % N], a[(i + 1) % N]))
        if cap: bm.faces.new(vs[0]); bm.faces.new(vs[-1][::-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); emit('boots', bm, mat, bone)
    loft([ring(.0, .060, .205, .049, .036), ring(.004, .064, .212, .053, .039), ring(.022, .064, .213, .054, .039), ring(.030, .062, .210, .052, .038)], 4)
    loft([ring(.028, .058, .206, .049, .036), ring(.050, .058, .204, .051, .037), ring(.068, .056, .190, .048, .037), ring(.082, .054, .160, .044, .037, 2.4), ring(.096, .052, .122, .041, .037, 2.2), ring(.112, .050, .092, .040, .038, 2.1), ring(.135, .051, .072, .041, .040, 2), ring(.170, .055, .064, .044, .043, 2), ring(.205, .060, .063, .047, .046, 2), ring(.235, .063, .064, .050, .049, 2), ring(.240, .060, .060, .047, .046, 2)], 3)
    for i in range(7): # laces
        z = .088 + i * .022; l1 = np.interp(z, [.082, .096, .112, .135, .17, .205, .235], [.160, .122, .092, .072, .064, .063, .064]); w = .022
        for e in (-1, 1): tube('boots', [yaw @ Vector((x * w, -l1 - .003 + abs(x) ** 2 * .008, z + e * x * .008)) + at for x in (-1, -.5, 0, .5, 1)], .0021, 2, bone, 5)
    for x in (-1, 1): tube('boots', [yaw @ Vector((x * .024, -np.interp(z, [.082, .096, .112, .135, .17, .205, .235], [.160, .122, .092, .072, .064, .063, .064]) + .008, z)) + at for z in np.linspace(.08, .232, 9)], .0035, 3, bone, 6)
# ---- pockets and flaps sewn to the clothes
def sewn(piece, src, c, o, up, size, mat, bone):
    c, o, up = Vector(c), Vector(o).normalized(), Vector(up).normalized(); side = up.cross(o); bm = bmesh.new(); g = []
    for i in range(9):
        row = []
        for j in range(9):
            u, v = j / 4 - 1, i / 4 - 1; p = c + side * u * size[0] / 2 + up * v * size[1] / 2; h = tree[src].ray_cast(p + o * .2, -o, .4); q = h[0] if h[0] else p; e = max(0, 1 - max(abs(u), abs(v)) ** 8); row.append(bm.verts.new(q + o * (size[2] * e - .001)))
        g.append(row)
    for _ in range(2): bmesh.ops.smooth_vert(bm, verts=[g[i][j] for i in range(1, 8) for j in range(1, 8)], factor=.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    for i in range(8):
        for j in range(8): bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); f = bm.faces[0]
    bm.normal_update()
    if sum((f.normal.dot(o) for f in bm.faces)) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    emit(piece, bm, mat, bone)
for s in (-1, 1):
    a, b = Vector((s * hip.x, hip.y, hip.z)), Vector((s * kn.x, kn.y, kn.z)); d = (a - b).normalized(); c = a.lerp(b, .52) + Vector((s * .09, 0, 0)); sewn('wear', 'trousers', c, (s, -.12, 0), d, (.135, .175, .016), 7, None); sewn('wear', 'trousers', c + d * .066, (s, -.12, 0), d, (.145, .060, .024), 7, None)
    for z, sz in ((1.285, (.118, .125, .008)), (1.332, (.124, .042, .013))): sewn('jacket', 'jacket', (s * .088, -.1, z), (0, -1, 0), (0, 0, 1), sz, 0, 1)
    sh, el = Vector((s * J['sh'][0], J['sh'][1], J['sh'][2])), Vector((s * J['el'][0], J['el'][1], J['el'][2])); d = (sh - el).normalized(); o = Vector((s, 0, .4)); sewn('wear', 'jacket', sh.lerp(el, .42) + o * .04, o, d, (.10, .13, .007), 0, None); sewn('wear', 'jacket', sh.lerp(el, .30) + o * .04, o, d, (.104, .035, .011), 0, None)
sewn('jacket', 'jacket', (0, -.1, 1.17), (0, -1, 0), (0, 0, 1), (.036, .60, .006), 0, None)
# ---- collar
top = cloth['jacket']['v']; nk = top[top[:, 2] > top[:, 2].max() - .05]; cx, cy = 0, (nk[:, 1].min() + nk[:, 1].max()) / 2; bm = bmesh.new(); g = []
for e, f in ((-.030, 1.22), (-.008, 1.05), (.014, .98), (.026, .99), (.027, 1.05), (.012, 1.13), (-.016, 1.24), (-.018, 1.21)):
    row = []
    for q in np.linspace(-1, 1, 33): a = q * 2.80; k = max(0, abs(q) - .7) / .3; row.append(bm.verts.new((cx + math.sin(a) * .064 * f, cy + math.cos(a) * .070 * (f + k * .16), 1.515 + .030 * math.cos(a) + e - k * .016)))
    g.append(row)
for a, b in zip(g, g[1:]):
    for j in range(32): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); emit('collar', bm, 0, 1)
SCAN = 'D:/ThunderR/asset-packs/human-base-meshes/human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend' # Blender's CC0 body scans
with bpy.data.libraries.load(SCAN) as (a_, b_): b_.objects = ['GEO-body_male_realistic']
sk_ = b_.objects[0].data; skin_ = BVHTree.FromPolygons([tuple(v.co * K) for v in sk_.vertices], [tuple(p.vertices) for p in sk_.polygons])
def neck(a, z): h = skin_.ray_cast(Vector((0, cy, z)), Vector((math.sin(a), -math.cos(a), 0)), .3); return h[3] if h[0] else .08
bm = bmesh.new(); g = [] # the neck of the T-shirt, which also hides the raw edge of the jacket
for u in np.linspace(0, math.tau, 9)[:-1]:
    row = []
    for j in range(40): a = math.tau * j / 40; fr = math.cos(a); zz = 1.508 - .026 * fr + .024 * math.sin(u) - .006 * math.cos(u); rad = neck(a, zz) + .0065 + .0065 * math.cos(u); row.append(bm.verts.new((math.sin(a) * rad, cy - fr * rad, zz)))
    g.append(row)
for i in range(8):
    for j in range(40): a, b = g[i], g[(i + 1) % 8]; bm.faces.new((a[j], a[(j + 1) % 40], b[(j + 1) % 40], b[j]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); emit('collar', bm, 9, 1)
# ---- scarf: a wrapped, creased cloth
bm = bmesh.new(); g = []; M = 56
for i in range(15):
    u = i / 14; row = []
    for j in range(M):
        a = math.tau * j / M; fold = .0065 * math.sin(u * 19 + 1.6 * math.sin(a + .6) + 2.2 * math.sin(a * 2 + 1)) + .004 * math.sin(a * 5 + u * 9); rad = .064 + .052 * math.sin(math.pi * min(1, u * 1.08 + .06)) ** .7 + fold; fr = max(0, math.cos(a)); zz = 1.462 + u * .135 - fr * .042 * (1 - u * .4) + .010 * math.sin(a * 2 + 2) * u
        row.append(bm.verts.new((math.sin(a) * rad * 1.05, cy - math.cos(a) * rad * 1.08 - fr * .012, zz)))
    g.append(row)
for a, b in zip(g, g[1:]):
    for j in range(M): bm.faces.new((a[j], a[(j + 1) % M], b[(j + 1) % M], b[j]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update(); m0 = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
if sum(f.normal.dot(f.calc_center_median() - m0) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
emit('scarf', bm, 9, 1)
# ---- what goes on the head, in the head scan's own place: the crown is at height 0
HC = Vector((0, -.032, -.092))
def dome(a, e, grow=0.0): # a round the head from the front, e down from the crown
    x, y, z = math.sin(e) * math.sin(a), -math.sin(e) * math.cos(a), math.cos(e); k = 1 + .02 * math.cos(2 * a); return HC + Vector((x * (.103 + grow) * k, y * (.124 + grow), z * (.110 + grow)))
def rim(a): # how low the shell comes: brow, a step up over the ears, low at the back
    c = math.cos(a); z = np.interp(abs(math.atan2(math.sin(a), c)), [0, .75, 1.05, 1.35, 1.9, 2.25, math.pi], [-.074, -.078, -.090, -.096, -.098, -.132, -.140]); return math.acos(max(-1, min(1, (z - HC.z) / .110)))
bm = bmesh.new(); M = 48; g = []; crown = bm.verts.new(dome(0, 0))
for i in range(1, 15): g.append([bm.verts.new(dome(math.tau * j / M, rim(math.tau * j / M) * i / 14, .0008 * math.sin(j * 2.1 + i) * (i < 13))) for j in range(M)])
for i in range(1, 5): g.append([bm.verts.new(dome(math.tau * j / M, rim(math.tau * j / M) * (1 - .03 * (i - 1) * (i > 1)) + (.012 if i == 1 else 0), [-.004, -.009, -.012, -.014][i - 1])) for j in range(M)])
for j in range(M): bm.faces.new((crown, g[0][j], g[0][(j + 1) % M]))
for a, b in zip(g, g[1:]):
    for j in range(M): bm.faces.new((a[j], b[j], b[(j + 1) % M], a[(j + 1) % M]))
emit('helmet', bm, 8, 2)
strap('helmet', [(dome(a, rim(a) - .10, .0005), (dome(a, rim(a) - .10) - HC).normalized(), (dome(a, rim(a) - .22) - dome(a, rim(a) - .02)).normalized()) for a in np.linspace(0, math.tau, 40, endpoint=False)], .017, .003, 1, 2)
for s in (-1, 1): # rails, and patches of hook tape
    ring = [(dome(a, rim(a) - .13, .003), (dome(a, 1.4) - HC).normalized(), Vector((0, 0, 1))) for a in np.linspace(.95 * s, 2.15 * s, 12)]; strap('helmet', ring, .022, .0075, 2, 2, False); strap('helmet', [(p + Vector(o) * .0075, o, u) for p, o, u in ring[2:-2]], .008, .003, 2, 2, False)
    for a in (1.25, 1.75): p = dome(a * s, rim(a) - .13, .012); lathe('helmet', [(.0045, 0), (.0045, .002), (.002, .003)], 5, 2, p, (dome(a * s, 1.4) - HC), 10)
box('helmet', dome(0, .98, .006), (.040, .008, .044), 2, 2, Matrix.Rotation(-.52, 3, 'X'), r=.003); box('helmet', dome(0, .93, .013), (.022, .010, .024), 5, 2, Matrix.Rotation(-.52, 3, 'X'), r=.003)
for s in (-1, 1): # chin strap
    for a, b in ((.98, (.052, -.078, -.205)), (2.05, (.060, -.050, -.185))): p = dome(a * s, rim(a) + .02, -.006); q = Vector((b[0] * s, b[1], b[2])); m = (p + q) / 2 + Vector((s * .010, 0, 0)); d = (q - p).normalized(); strap('helmet', [(p.lerp(q, k) + Vector((s * .013 * math.sin(math.pi * k), 0, 0)), Vector((s, 0, 0)), d.cross(Vector((s, 0, 0))).normalized()) for k in np.linspace(0, 1, 7)], .014, .0018, 1, 2, False)
strap('helmet', [((math.sin(a) * .058, -.100 - .046 * math.cos(a) ** 2 - .0, -.212 - .012 * math.cos(a)), (0, -.5, -.86), (0, -.86, .5)) for a in np.linspace(-1.45, 1.45, 13)], .014, .0018, 1, 2, False)
for s in (-1, 1): # ear cups and the microphone
    box('headset', (s * .098, -.018, -.122), (.026, .062, .078), 2, 2, r=.012, seg=3, cuts=0); box('headset', (s * .113, -.018, -.120), (.012, .044, .056), 1, 2, r=.005, seg=2); box('headset', (s * .086, -.018, -.122), (.014, .070, .086), 4, 2, r=.007, seg=3)
tube('headset', [(.108, -.045, -.146), (.100, -.090, -.172), (.074, -.130, -.186), (.048, -.150, -.187)], .0022, 2, 2, 6); box('headset', (.040, -.153, -.186), (.022, .012, .012), 4, 2, Matrix.Rotation(.35, 3, 'Z'), r=.005)
def lens(a, dz, off): c = math.cos(a); return Vector((math.sin(a) * (.079 + off), -.040 - c * (.110 + off) , -.109 + dz))
for s in (-1, 1): # shooting glasses
    bm = bmesh.new(); g = []
    for i in range(7):
        v = i / 6 * 2 - 1; g.append([bm.verts.new(lens(s * lerp_, v * (.0215 if v > 0 else .0235) * (1 - .35 * max(0, (.24 - lerp_) / .18)) * (1 - .30 * max(0, (lerp_ - .75) / .35)), .0045 - .003 * v * v)) for lerp_ in np.linspace(.07, 1.08, 13)])
    for a, b in zip(g, g[1:]):
        for j in range(12): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.0022); emit('goggles', bm, 6, 2)
    tube('goggles', [lens(s * a, .0215 * (1 - .30 * max(0, (a - .75) / .35)) , .005) for a in np.linspace(0, 1.08, 12)], .0022, 2, 2, 6); tube('goggles', [lens(s * 1.08, .012, .005), Vector((s * .084, -.060, -.100)), Vector((s * .085, -.015, -.106))], .0026, 2, 2, 6)
tube('goggles', [lens(-.09, -.004, .004), lens(0, .006, .006), lens(.09, -.004, .004)], .002, 2, 2, 6)
for s in (-1, 1): # night vision, folded up
    b = dome(0, .80, .020) + Vector((s * .024, -.012, -.004)); lathe('nvg', [(.011, 0), (.0135, .003), (.0135, .022), (.0115, .026), (.0115, .046), (.0150, .050), (.0150, .066), (.0125, .068), (.0110, .062)], 2, 2, b, (0, -.35, 1), 16)
box('nvg', dome(0, .72, .024) + Vector((0, -.004, 0)), (.060, .020, .018), 2, 2, Matrix.Rotation(-.5, 3, 'X'), r=.004); box('nvg', dome(0, .86, .018), (.026, .016, .030), 2, 2, Matrix.Rotation(-.5, 3, 'X'), r=.003)
# ---- the clothes, thinned, with the normals of the full version
def thin(v, t, share):
    m = bpy.data.meshes.new('m'); m.from_pydata([tuple(p) for p in v], [], [tuple(map(int, f)) for f in t]); o = bpy.data.objects.new('m', m); sc.collection.objects.link(o)
    for p in m.polygons: p.use_smooth = True
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = share; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); a = np.array([p.co for p in e.vertices]); f = np.array([p.vertices for p in e.loop_triangles]); bpy.data.objects.remove(o); return a, f
def normals(v, t):
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); r = np.zeros_like(v)
    for i in range(3): np.add.at(r, t[:, i], n)
    return r / np.maximum(np.linalg.norm(r, axis=1), 1e-9)[:, None]
from mathutils.kdtree import KDTree
def soft(v, t, ang=.75): # split where the surface folds sharply, so edges stay crisp
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); ar = np.linalg.norm(fn, axis=1); fu = fn / np.maximum(ar, 1e-12)[:, None]; by = {}
    for i, f in enumerate(t):
        for j in f: by.setdefault(tuple(np.round(v[j], 6)), []).append(i)
    nv, nn, nt, seen = [], [], [], {}
    for i, f in enumerate(t):
        row = []
        for j in f:
            k = tuple(np.round(v[j], 6)); l = [q for q in by[k] if fu[q] @ fu[i] > math.cos(ang)]; n = fn[l].sum(0); n /= max(np.linalg.norm(n), 1e-12); key = (k, tuple(np.round(n, 2)))
            if key not in seen: seen[key] = len(nv); nv.append(v[j]); nn.append(n)
            row.append(seen[key])
        nt.append(row)
    return np.array(nv), np.array(nn), np.array(nt)
def seg(p, a, b): a, b = np.array(a), np.array(b); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[:, None] * d, axis=1), t
def smooth(a, b, x): q = np.clip((x - a) / (b - a), 0, 1); return q * q * (3 - 2 * q)
def weights(p, legs): # 0 hips 1 chest 2 head, 3-5 his left arm, 6-8 right, 9-11 left leg, 12-14 right, 15 and 16 the knees, which turn half as far as the shins
    n = len(p); w = np.zeros((n, 17)); q = p * [0, 1, 1] + np.abs(p) * [1, 0, 0]; z = p[:, 2]; left = p[:, 0] > 0
    if legs:
        a, b, c = J['hip'], J['kn'], J['an']; leg = smooth(a[2] + .035, a[2] - .115, z + .10 * (smooth(.075, .0, q[:, 0]))); shin = smooth(b[2] + .055, b[2] - .055, z); foot = smooth(c[2] + .07, c[2] + .03, z) * 0
        for s, m in ((9, left), (12, ~left)): w[m, s] = (leg * (1 - shin))[m]; w[m, s + 1] = (leg * shin)[m]
        w[:, 0] = 1 - leg; mid = smooth(.035, .0, q[:, 0]) * .5 * leg; o = w.copy(); o[:, [9, 10, 12, 13]] = w[:, [12, 13, 9, 10]]; w = w * (1 - mid)[:, None] + o * mid[:, None]; return w
    ax = np.array([.10 * K, 0, 1.385 * K]); d = np.array([.43, 0, -.90]); al = (q - J['sh']) @ (d / np.linalg.norm(d)); side = q[:, 0] - (.155 * K + .10 * np.clip(1.30 * K - z, 0, .2)); arm = smooth(-.045, .050, side + .25 * np.clip(al, -.1, .1)); du, tu = seg(q, J['sh'], J['el']); arm *= smooth(.14, .10, np.minimum(du, seg(q, J['el'], J['wr'])[0])); e = J['el']; f = J['wr'] - J['sh']; f = f / np.linalg.norm(f); fore = smooth(-.055, .055, (q - e) @ f)
    for s, m in ((3, left), (6, ~left)): w[m, s] = (arm * (1 - fore))[m]; w[m, s + 1] = (arm * fore)[m]
    ch = smooth(.98, 1.16, z); thigh = .35 * smooth(.97, .86, z) * smooth(.02, .10, q[:, 0]); w[:, 1] = (1 - arm) * ch; w[:, 0] = (1 - arm) * (1 - ch) * (1 - thigh); w[left, 9] = ((1 - arm) * (1 - ch) * thigh)[left]; w[~left, 12] = ((1 - arm) * (1 - ch) * thigh)[~left]; return w
def ease(v, t, w): # spreads the pull of a raised arm over the whole side of the jacket, so that the armpit does not stretch
    d = np.linalg.norm(np.stack([np.abs(v[:, 0]), v[:, 1], v[:, 2]], 1) - np.array([.165, 0, 1.36]), axis=1)
    m = smooth(.30, .14, d)[:, None]; e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); c = np.zeros(len(v)); np.add.at(c, e[:, 0], 1); np.add.at(c, e[:, 1], 1)
    for _ in range(45): s = np.zeros_like(w); np.add.at(s, e[:, 0], w[e[:, 1]]); np.add.at(s, e[:, 1], w[e[:, 0]]); w = w + (s / np.maximum(c, 1)[:, None] - w) * m * .8
    return w
res = {}
def put(name, v, n, t, mat, w, shade=None):
    o = np.argsort(-w, axis=1)[:, :4]; ww = np.take_along_axis(w, o, 1); ww /= ww.sum(1)[:, None]; c = np.stack([np.full(len(v), mat / 20), np.ones(len(v)) if shade is None else shade, np.zeros(len(v))], 1)
    e = res.setdefault(name, dict(v=[], n=[], t=[], b=[], w=[], c=[], k=0)); e['v'].append(v); e['n'].append(n); e['t'].append(t + e['k']); e['b'].append(o); e['w'].append(ww); e['c'].append(c); e['k'] += len(v)
for far in (False, True):
    tag = '_far' if far else ''
    for n in ('jacket', 'trousers'):
        c = cloth[n]; v, t = thin(c['v'], c['t'], (.035 if far else (.34 if n == 'jacket' else .42))); hn = normals(c['v'], c['t']); kd = KDTree(len(hn))
        for i, p in enumerate(c['v']): kd.insert(p, i)
        kd.balance(); nn = np.array([hn[kd.find(p)[1]] for p in v]); lap = np.zeros(len(hn)); cnt = np.zeros(len(hn))
        for a, b in ((0, 1), (1, 2), (2, 0)): i, j = c['t'][:, a], c['t'][:, b]; dd = ((c['v'][j] - c['v'][i]) * hn[i]).sum(1) / np.maximum(np.linalg.norm(c['v'][j] - c['v'][i], axis=1), 1e-6); np.add.at(lap, i, dd); np.add.at(cnt, i, 1)
        cav = np.clip(1 - (lap / np.maximum(cnt, 1)) * 2.2, .35, 1.15); put('wear' + tag, v, nn, t, 0 if n == 'jacket' else 7, ease(v, t, weights(v, False)) if n == 'jacket' and not far else weights(v, n == 'trousers'), np.array([cav[kd.find(p)[1]] for p in v]))
    for piece, l in parts.items():
        for v, t, mat, bone in l:
            if far and len(t) > 40: v, t = thin(v, t, .16)
            if len(t) == 0: continue
            v2, n2, t2 = soft(v, t, .95)
            if bone is None: w = weights(v2, mat == 7)
            else: w = np.zeros((len(v2), 17)); w[:, bone] = 1
            put(piece + tag, v2, n2, t2, mat, w)
save = {}
for n, e in res.items():
    for k in 'vntbwc': save[f'{n}|{k}'] = np.concatenate(e[k])
    print('GROUP', n, len(save[n + '|v']), len(save[n + '|t']))
np.savez(f'{out}/soldier.npz', **save)
import json, os
os.makedirs(f'{out}/bin', exist_ok=True)
for k, a in save.items(): a.astype('<i4' if k[-1] in 'tb' else '<f4').tofile(f'{out}/bin/{k.replace("|", ".")}.bin')
json.dump({'groups': list(res), 'joints': {k: list(v) for k, v in J.items()}}, open(f'{out}/bin/index.json', 'w'))
# ---- the woman: the same clothes and kit reshaped to the proportions of Blender's female body scan, measured slice by slice against the male one
G = .95; JW = {k: v * G for k, v in J.items()}; JW['sh'] = JW['sh'] * [.875, 1, 1]; JW['el'] = JW['el'] * [.875, 1, 1]; JW['wr'] = JW['wr'] * [.885, 1, 1]; JW['hip'] = JW['hip'] * [.98, 1, 1]; JW['kn'] = JW['kn'] * [.86, 1, 1]; JW['an'] = JW['an'] * [.78, 1, 1]
def along(p, a, b, a2, b2, r): d = b - a; t = ((p - a) @ d) / (d @ d); q = p - a - t[:, None] * d; return a2 + t[:, None] * (b2 - a2) + q * (r[:, None] if hasattr(r, 'shape') else r)
def woman(p, w):
    s = np.where(p[:, 0] < 0, -1.0, 1.0)[:, None] * [1, 0, 0] + [0, 1, 1]; z = p[:, 2] / K / 1.684
    side = np.interp(z, [.46, .50, .54, .575, .61, .645, .69, .75, .79, .84, .87], [.99, 1.01, .99, .945, .885, .855, .85, .855, .875, .90, .92]); front = np.interp(z, [.50, .56, .60, .64, .67, .70, .74, .78, .86], [.93, .95, .93, .91, .98, 1.02, .97, .92, .92]); back = np.interp(z, [.46, .50, .56, .61, .66, .74, .80, .87], [.99, 1.05, .97, .84, .82, .86, .90, .93])
    o = p * np.stack([side, np.where(p[:, 1] < 0, front, back), np.full(len(p), G)], 1); q = p * s
    def limb(m, sg, a, b, r): return along(p, J[a] * [sg, 1, 1], J[b] * [sg, 1, 1], JW[a] * [sg, 1, 1], JW[b] * [sg, 1, 1], r)
    res_ = o * (w[:, [0, 1, 2]].sum(1))[:, None]
    for i, sg in ((3, 1), (6, -1)): res_ += limb(p, sg, 'sh', 'el', .86) * w[:, [i]] + limb(p, sg, 'el', 'wr', .85) * w[:, [i + 1]]
    for i, sg, kk in ((9, 1, 15), (12, -1, 16)):
        res_ += limb(p, sg, 'hip', 'kn', .96) * w[:, [i]] + limb(p, sg, 'kn', 'an', .90) * w[:, [i + 1]] + limb(p, sg, 'kn', 'an', .92) * w[:, [kk]]
        res_ += ((p - J['an'] * [sg, 1, 1]) * [.90, .90, G] + JW['an'] * [sg, 1, 1]) * w[:, [i + 2]]
    return res_
os.makedirs(f'{out}/bin_w', exist_ok=True)
for g in res:
    v, n, b, wt = (save[f'{g}|{k}'].astype(float) if k != 'b' else save[f'{g}|b'] for k in 'vnbw'); W = np.zeros((len(v), 17)); np.put_along_axis(W, b, wt, 1)
    if g.replace('_far', '') in ('helmet', 'headset', 'goggles', 'nvg'): v2, n2 = v, n
    else:
        v2 = woman(v, W); h = np.where(np.abs(n[:, [0]]) < .7, [[1.0, 0, 0]], [[0, 1.0, 0]]); t1 = np.cross(n, h); t1 /= np.linalg.norm(t1, axis=1)[:, None]; t2 = np.cross(n, t1); e = 1e-4
        n2 = np.cross(woman(v + t1 * e, W) - v2, woman(v + t2 * e, W) - v2); n2 /= np.maximum(np.linalg.norm(n2, axis=1), 1e-12)[:, None]
    for k, a in (('v', v2), ('n', n2), ('t', save[f'{g}|t']), ('b', b), ('w', save[f'{g}|w']), ('c', save[f'{g}|c'])): a.astype('<i4' if k in 'tb' else '<f4').tofile(f'{out}/bin_w/{g}.{k}.bin')
json.dump({'groups': list(res)}, open(f'{out}/bin_w/index.json', 'w')); print('WOMAN', {k: [round(float(x), 4) for x in v] for k, v in JW.items()})
# ---- pictures
COL = {0: (.42, .38, .28), 1: (.27, .25, .19), 2: (.04, .04, .045), 3: (.30, .22, .15), 4: (.05, .05, .05), 5: (.15, .15, .16), 7: (.42, .38, .28), 6: (.02, .02, .03), 8: (.40, .37, .27), 9: (.38, .32, .22)}
for n, e in res.items():
    if n.endswith('_far'): continue
    m = bpy.data.meshes.new(n); m.from_pydata([tuple(p) if n not in ('helmet', 'headset', 'goggles', 'nvg') else (p[0], p[1] - .0, p[2] + 1.8437) for p in save[n + '|v']], [], [tuple(map(int, f)) for f in save[n + '|t']]); a = m.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for i, c in enumerate(save[n + '|c']): a.data[i].color = (*[x * c[1] for x in COL[int(round(c[0] * 20))]], 1)
    for p in m.polygons: p.use_smooth = True
    o = bpy.data.objects.new(n, m); sc.collection.objects.link(o)
sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'VERTEX'; sh.show_cavity = True; sh.show_shadows = True; sc.render.resolution_x = 700; sc.render.resolution_y = 1000; cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = 2.0; co = bpy.data.objects.new('c', cd); sc.collection.objects.link(co); sc.camera = co; sc.world = bpy.data.worlds.new('w'); sc.world.color = (.35, .38, .42)
for nm, an in (('front', 0), ('q', 35), ('side', 90), ('back', 180)): q = math.radians(an); co.location = (math.sin(q) * 4, -math.cos(q) * 4, .97); co.rotation_euler = (math.pi / 2, 0, q); sc.render.filepath = f'{out}/kit_{nm}.png'; bpy.ops.render.render(write_still=True)
print('DONE', round(time.time() - t0, 1))
