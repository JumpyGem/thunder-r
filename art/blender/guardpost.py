"""The checkpoint guard post. blender -b -P guardpost.py -- <out.glb> [picture folder]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
import forge
reset(); random.seed(11); rnd = random.uniform
mat("wall", (0.42, 0.37, 0.30), 0.9); mat("brick", (0.30, 0.11, 0.07), 0.9); mat("concrete", (0.32, 0.31, 0.29), 0.9); mat("tin", (0.25, 0.17, 0.12), 0.6, 0.5); mat("rust", (0.20, 0.09, 0.05), 0.7, 0.5)
mat("door", (0.08, 0.11, 0.07), 0.5, 0.2); mat("wood", (0.22, 0.15, 0.09), 0.8); mat("glass", (0.05, 0.06, 0.06), 0.08, glass=True); mat("sack", (0.33, 0.27, 0.18), 0.95); mat("black", (0.02, 0.02, 0.02), 0.6); mat("white", (0.6, 0.6, 0.57), 0.6)
mat("redpaint", (0.45, 0.03, 0.02), 0.5); mat("bulb", (1.0, 0.72, 0.38), 0.4, glow=6.0); mat("steel", (0.16, 0.16, 0.16), 0.5, 0.7); mat("paper", (0.62, 0.55, 0.40), 0.9); mat("inside", (0.30, 0.31, 0.27), 0.95)
HW, HD, H, T = 3.2, 2.3, 3.05, 0.24      # half width, half depth, wall height, wall thickness
front = lambda off=0: (lambda u, v, w: (u, HD - T / 2 + w + off, v)); back = lambda off=0: (lambda u, v, w: (u, -HD + T / 2 - w - off, v))
right = lambda off=0: (lambda u, v, w: (HW - T / 2 + w + off, u, v)); left = lambda off=0: (lambda u, v, w: (-HW + T / 2 - w - off, u, v))
rect = lambda x0, z0, x1, z1: [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
# ---- a shell hole that follows the bricks, course by course
def blast(cx, cz, rx, rz):
    rows = []; z = round((cz - rz) / 0.075) * 0.075; n = int(2 * rz / 0.075)
    for i in range(n):
        k = math.sqrt(max(0.03, 1 - ((i + 0.5) / n * 2 - 1) ** 2)); off = 0.1125 * (i % 2)
        q = lambda x: round((x - off) / 0.1125) * 0.1125 + off
        rows.append((z + i * 0.075, q(cx - rx * k + rnd(-0.13, 0.13)), q(cx + rx * k + rnd(-0.13, 0.13))))
    poly = []
    for z, a, b in rows: poly += [(b, z, 0), (b, z + 0.075, 0)]
    for z, a, b in reversed(rows): poly += [(a, z + 0.075, 0), (a, z, 0)]
    return [p for i, p in enumerate(poly) if p != poly[i - 1]], rows
door = rect(-0.52, 0.0, 0.48, 2.16); win1 = rect(-2.45, 1.05, -1.25, 2.10); hole, rows = blast(2.25, 1.62, 0.62, 0.62)
W = dict(r=0.0, t=T, bev=0.006, seg=1)
plate([(-HW, 0), (-0.52, 0), (-0.52, 2.16), (0.48, 2.16), (0.48, 0), (HW, 0), (HW, H), (-HW, H)], [win1, hole], f=front(), m="wall", **W)
side = HD - T; w2 = rect(-0.75, 1.05, 0.75, 2.10)
plate(rect(-side, 0, side, H), [w2], f=right(), m="wall", **W); plate(rect(-side, 0, side, H), [rect(0.2, 1.35, 1.2, 2.10)], f=left(), m="wall", **W); plate(rect(-HW, 0, HW, H), [rect(-1.9, 1.6, -1.1, 2.1)], f=back(), m="wall", **W)
def brick(at, rot, m="brick", s=1.0): box((0.215 * s, 0.10, 0.065), at, m, rot=rot, bev=0.005, seg=1)
for z, a, b in rows:                                             # broken ends sticking out round the hole
    for x, s in ((a, 1), (b, -1)):
        for d in (0.055, 0.165):
            if random.random() < 0.72: brick((x + s * rnd(-0.03, 0.075), HD - d + rnd(-0.012, 0.022), z + 0.0375), (rnd(-3, 3), rnd(-4, 4), rnd(-9, 9)), s=rnd(0.55, 1.0))
for i in range(120):                                             # and what fell out of it
    a = rnd(0, 6.28); q = abs(random.gauss(0, 0.55)); x = 2.25 + q * cos(a) * 1.1; y = HD + 0.35 + abs(q * sin(a)) * 0.9; brick((x, y, 0.035 + max(0, 0.26 - q * 0.42) * rnd(0, 1)), (rnd(-35, 35), rnd(-35, 35), rnd(0, 180)), random.choice(["brick", "brick", "brick", "wall"]), rnd(0.3, 1.0))
for i in range(70): s = rnd(0.02, 0.07); box((s, s * rnd(0.6, 1.4), s * 0.7), (2.25 + random.gauss(0, 0.8), HD + 0.3 + abs(random.gauss(0, 0.6)), s * 0.3), random.choice(["brick", "concrete"]), rot=(rnd(0, 90), rnd(0, 90), rnd(0, 90)), bev=0.006, seg=1)
for i in range(3): tube([(1.85 + i * 0.4, HD - 0.12, 1.02 + rnd(0, 0.1)), (1.85 + i * 0.4 + rnd(-0.05, 0.05), HD - 0.10, 1.35), (1.85 + i * 0.4 + rnd(-0.2, 0.2), HD + rnd(0.05, 0.25), 1.62 + rnd(-0.1, 0.1))], 0.006, "rust", bend=0.1, n=2)
# ---- plinth, corner piers, lintels, sills, ring beam, roof slab
box((2 * HW - 0.52 - HW + 0.10, 0.05, 0.36), (-(HW + 0.52) / 2 - 0.02, HD + 0.02, 0.18), "concrete", bev=0.012); box((HW - 0.48 + 0.04, 0.05, 0.36), ((HW + 0.48) / 2 + 0.02, HD + 0.02, 0.18), "concrete", bev=0.012)
box((0.05, 2 * HD + 0.09, 0.36), (HW + 0.02, 0, 0.18), "concrete", bev=0.012, mirror=True); box((2 * HW + 0.09, 0.05, 0.36), (0, -HD - 0.02, 0.18), "concrete", bev=0.012)
for x in (-1, 1):
    for y in (-1, 1): box((0.34, 0.34, H), (x * (HW - 0.13), y * (HD - 0.13), H / 2), "concrete", bev=0.018)
box((2 * HW + 0.06, 0.29, 0.26), (0, HD - T / 2 + 0.01, H - 0.13), "concrete", bev=0.012); box((2 * HW + 0.06, 0.29, 0.26), (0, -HD + T / 2 - 0.01, H - 0.13), "concrete", bev=0.012); box((0.29, 2 * HD, 0.26), (HW - T / 2 + 0.01, 0, H - 0.13), "concrete", bev=0.012, mirror=True)
box((1.40, 0.30, 0.19), (-0.02, HD - T / 2 + 0.012, 2.255), "concrete", bev=0.012)
def window(cx, w, z0, z1, pos, broken=0.0, bars=True):
    """pos(u, d, z): d is the distance out from the wall's outer face."""
    ax = Vector(pos(1, 0, 0)) - Vector(pos(0, 0, 0)); side_on = abs(ax.y) > 0.5; h = z1 - z0; zc = (z0 + z1) / 2
    def b(u, d, z, su, sd, sz, m, bev=0.006, tilt=0): box((sd, su, sz) if side_on else (su, sd, sz), pos(u, d, z), m, bev=bev)
    b(cx, -T / 2 + 0.012, z1 + 0.09, w + 0.42, 0.30, 0.18, "concrete", 0.012); b(cx, -0.03, z0 - 0.035, w + 0.20, 0.27, 0.07, "concrete", 0.012)
    for u in (cx - w / 2 + 0.028, cx + w / 2 - 0.028): b(u, -0.13, zc, 0.056, 0.07, h, "wood")
    for z in (z0 + 0.028, z1 - 0.028, z0 + h * 0.68): b(cx, -0.13, z, w, 0.066, 0.056, "wood")
    b(cx, -0.13, zc, 0.05, 0.06, h, "wood")
    for s in (-1, 1):
        for (za, zb) in ((z0 + 0.05, z0 + h * 0.68 - 0.02), (z0 + h * 0.68 + 0.02, z1 - 0.05)):
            u0, u1 = sorted((cx + s * 0.025, cx + s * (w / 2 - 0.05)))
            if random.random() < broken:                          # shards left in the frame
                for (p, q, n) in (((u0, za), (u1, za), (0, 1)), ((u0, zb), (u1, zb), (0, -1)), ((u0, za), (u0, zb), (1, 0)), ((u1, za), (u1, zb), (-1, 0))):
                    t = 0.0
                    while t < 0.98:
                        e = min(1, t + rnd(0.12, 0.35)); k = rnd(0.03, 0.17); P = Vector(p).lerp(Vector(q), t); Q = Vector(p).lerp(Vector(q), e); M = P.lerp(Q, rnd(0.2, 0.8)) + Vector(n) * k
                        plate([(P.x, P.y, 0), (Q.x, Q.y, 0), (M.x, M.y, 0)], t=0.004, bev=0.0, f=lambda uu, vv, ww: tuple(pos(uu, -0.13 + ww, vv)), m="glass", part="glass", r=0); t = e
            else: b((u0 + u1) / 2, -0.13, (za + zb) / 2, u1 - u0 + 0.01, 0.004, zb - za + 0.01, "glass", 0); parts["glass"] = parts.get("glass", []) + [parts["hull"].pop()]
    if bars:
        for i in range(int(w / 0.13)): u = cx - w / 2 + 0.07 + i * (w - 0.14) / (int(w / 0.13) - 1); rod(pos(u, 0.035, z0 - 0.02), pos(u, 0.035, z1 + 0.02), 0.0085, "rust", n=8)
        for z in (z0 + 0.10, zc, z1 - 0.10): b(cx, 0.035, z, w + 0.12, 0.008, 0.035, "rust", 0.002)
fp = lambda u, d, z: (u, HD + d, z); rp = lambda u, d, z: (HW + d, u, z); lp = lambda u, d, z: (-HW - d, u, z); bp = lambda u, d, z: (u, -HD - d, z)
window(-1.85, 1.20, 1.05, 2.10, fp, 0.5); window(0, 1.50, 1.05, 2.10, rp, 0.4); window(0.7, 1.0, 1.35, 2.10, lp, 0.3); window(-1.5, 0.8, 1.6, 2.1, bp, 0)
RB = lambda k: (lambda u, v, w: (u, v, k + w))
plate(rect(-HW - 0.38, -HD - 0.30, HW + 0.38, HD + 0.55), t=0.20, bev=0.02, f=RB(H + 0.10), m="concrete", r=0.02)
box((2 * HW + 0.76, 0.07, 0.03), (0, HD + 0.50, H - 0.005), "concrete", bev=0.005)
for (a, b, sx, sy) in ((0, HD + 0.47, 2 * HW + 0.74, 0.14), (0, -HD - 0.22, 2 * HW + 0.74, 0.14), (HW + 0.30, 0.13, 0.14, 2 * HD + 0.62), (-HW - 0.30, 0.13, 0.14, 2 * HD + 0.62)): box((sx, sy, 0.24), (a, b, H + 0.31), "concrete", bev=0.015)
plate(rect(-HW + 0.02, -HD + 0.02, HW - 0.02, HD - 0.02), t=0.10, f=RB(0.05), m="concrete", r=0)
# ---- door standing open, frame, steps, tin awning
for x in (-0.495, 0.455): box((0.05, 0.13, 2.16), (x, HD - 0.10, 1.08), "door", bev=0.006)
box((1.0, 0.13, 0.05), (-0.02, HD - 0.10, 2.135), "door", bev=0.006)
an = radians(112); hx, hy = -0.47, HD - 0.05
def leaf(u, v, w): return (hx + u * cos(an) - w * sin(an), hy + u * sin(an) + w * cos(an), v)
plate(rect(0.0, 0.13, 0.91, 2.10), [rect(0.28, 1.50, 0.63, 1.78)], t=0.045, bev=0.006, f=leaf, m="door", r=0.01)
for (a, b, c, d) in ((0.0, 0.13, 0.91, 0.22), (0.0, 2.01, 0.91, 2.10), (0.0, 1.04, 0.91, 1.13), (0.0, 0.13, 0.08, 2.10), (0.83, 0.13, 0.91, 2.10)): plate(rect(a, b, c, d), t=0.062, bev=0.004, f=leaf, m="door", r=0.0)
for u in [0.04, 0.87]:
    for i in range(14): p = leaf(u, 0.20 + i * 0.140, 0.031); q = leaf(u, 0.20 + i * 0.140, 0.040); rod(p, q, 0.010, "door", n=8)
for i in range(4): rod(leaf(0.32 + i * 0.09, 1.50, 0), leaf(0.32 + i * 0.09, 1.78, 0), 0.007, "rust", n=6)
rod(leaf(0.80, 1.06, 0.03), leaf(0.80, 1.06, 0.075), 0.012, "steel"); rod(leaf(0.80, 1.06, 0.07), leaf(0.68, 1.06, 0.07), 0.010, "steel")
box((1.55, 0.95, 0.10), (-0.02, HD + 0.50, 0.05), "concrete", bev=0.02); box((1.30, 0.34, 0.09), (-0.02, HD + 0.20, 0.135), "concrete", bev=0.02)
def tin(x0, x1, y0, z0, y1, z1, part="hull", m="tin", pitch=0.076):
    bm = bmesh.new(); n = int((x1 - x0) / pitch * 6); A = Vector((0, y0, z0)); B = Vector((0, y1, z1)); d = (B - A).normalized(); no = Vector((0, -d.z, d.y)); rowsv = []
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n; h = 0.011 * sin(2 * pi * x / pitch); rowsv.append([bm.verts.new(A.lerp(B, t) + Vector((x, 0, 0)) + no * (h + 0.012 * sin(t * 5 + x * 3))) for t in (0, 0.25, 0.5, 0.75, 1)])
    for P, Q in zip(rowsv, rowsv[1:]):
        for k in range(4): bm.faces.new((P[k], Q[k], Q[k + 1], P[k + 1]))
    r = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.002); forge._done(bm, m, part, (0, 0, 0), (0, 0, 0), False, 50)
tin(-1.05, -0.02, HD, 2.72, HD + 1.25, 2.44); tin(-0.09, 1.02, HD, 2.735, HD + 1.22, 2.455)
for x in (-0.95, 0.92):
    rod((x, HD, 2.67), (x, HD + 1.18, 2.405), 0.018, "rust"); rod((x, HD + 0.02, 2.18), (x, HD + 0.85, 2.47), 0.014, "rust"); box((0.09, 0.012, 0.62), (x, HD + 0.008, 2.42), "rust", bev=0.003)
for y in (0.15, 0.62, 1.12): box((2.0, 0.045, 0.035), (-0.015, HD + y, 2.685 - y * 0.224), "wood", bev=0.004)
# ---- things on the walls
box((0.82, 0.30, 0.56), (-2.55, HD + 0.20, 2.62), "white", bev=0.025, seg=3); lathe([(0, 0.215), (0.012, 0.215), (0.012, 0.20), (0.0, 0.195), (-0.03, 0.05), (-0.02, 0)], (-2.66, HD + 0.352, 2.62), "black", axis='y', n=32)
for r in (0.06, 0.10, 0.14, 0.18): tube([(-2.66 + r * cos(a * pi / 12), HD + 0.366, 2.62 + r * sin(a * pi / 12)) for a in range(24)], 0.0028, "steel", closed=True, n=1, bend=0.001)
for i in range(9): box((0.17, 0.012, 0.012), (-2.26, HD + 0.352, 2.42 + i * 0.05), "black", bev=0.002)
for x in (-2.85, -2.25): tube([(x, HD, 2.05 + 0.24), (x, HD + 0.36, 2.33)], 0.014, "rust")
tube([(-2.95, HD + 0.10, 2.50), (-3.02, HD + 0.05, 2.35), (-3.02, HD + 0.03, 0.30)], 0.014, "white", bend=0.06)
box((0.30, 0.13, 0.42), (0.98, HD + 0.065, 1.55), "steel", bev=0.012); box((0.26, 0.012, 0.38), (0.98, HD + 0.136, 1.55), "steel", bev=0.005); box((0.02, 0.02, 0.05), (1.075, HD + 0.150, 1.55), "black", bev=0.004)
tube([(0.98, HD + 0.03, 1.76), (0.98, HD + 0.03, 2.62), (1.45, HD + 0.03, 2.72), (3.05, HD + 0.03, 2.72)], 0.012, "steel", bend=0.06); tube([(0.92, HD + 0.03, 1.34), (0.92, HD + 0.03, 0.02)], 0.012, "steel")
for z in (0.5, 1.0, 1.95, 2.35): box((0.05, 0.02, 0.016), (0.95, HD + 0.02, z), "steel", bev=0.003)
tube([(HW + 0.09, HD + 0.09 - 0.35, H + 0.02), (HW + 0.09, HD + 0.09 - 0.35, 0.35), (HW + 0.26, HD + 0.09 - 0.35, 0.16)], 0.042, "rust", bend=0.07, n=6)
for z in (0.7, 1.7, 2.7): lathe([(-0.02, 0.052), (0.02, 0.052)], (HW + 0.09, HD - 0.26, z), "rust", axis='z', n=18); box((0.09, 0.03, 0.03), (HW + 0.03, HD - 0.26, z), "rust", bev=0.004)
# cage lamp over the door
box((0.12, 0.06, 0.12), (-0.02, HD + 0.03, 2.36), "steel", bev=0.012); lathe([(0, 0.035), (0.03, 0.045), (0.09, 0.045), (0.125, 0.025), (0.13, 0)], (-0.02, HD + 0.06, 2.36), "bulb", axis='y', n=18)
for a in range(4): t = a * pi / 4; tube([(-0.02 + 0.055 * cos(t), HD + 0.06, 2.36 + 0.055 * sin(t)), (-0.02 + 0.055 * cos(t), HD + 0.16, 2.36 + 0.055 * sin(t)), (-0.02, HD + 0.205, 2.36), (-0.02 - 0.055 * cos(t), HD + 0.16, 2.36 - 0.055 * sin(t)), (-0.02 - 0.055 * cos(t), HD + 0.06, 2.36 - 0.055 * sin(t))], 0.0032, "steel", bend=0.03, n=1)
# ladder to the roof
for x in (-0.22, 0.22): tube([(-HW - 0.18, -1.35 + x, 0.0), (-HW - 0.18, -1.35 + x, H + 1.15), (-HW + 0.35, -1.35 + x, H + 1.15), (-HW + 0.35, -1.35 + x, H + 0.2)], 0.020, "rust", bend=0.15)
for i in range(13): rod((-HW - 0.18, -1.57, 0.3 + i * 0.27), (-HW - 0.18, -1.13, 0.3 + i * 0.27), 0.012, "rust", n=8)
for z in (0.8, 2.4):
    for x in (-0.22, 0.22): rod((-HW, -1.35 + x, z), (-HW - 0.18, -1.35 + x, z), 0.012, "rust", n=8)
# ---- sandbags, floodlights, horn and aerial on the roof
def sack(at, yaw, s=1.0, tilt=0.0, lie=0.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=7, use_grid_fill=True); ph = rnd(0, 50); hx, hy, hz = 0.265 * s, 0.155 * s, 0.075 * s
    for v in bm.verts:
        x, y, z = v.co; e = (abs(x) ** 5 + abs(y) ** 3.2 + abs(z) ** 2.6) ** (1 / 3.4); x, y, z = x / e, y / e, z / e; pinch = 1 - 0.30 * max(0, abs(x) - 0.72) / 0.28; nn = 0.045 * sin(x * 7 + ph) * cos(y * 5 + ph) + 0.03 * sin(x * 19 + y * 13 + ph)
        v.co = Vector((x * hx * (1 + 0.02 * sin(y * 9 + ph)), y * hy * pinch * (1 + nn), z * hz * (0.75 + 0.25 * pinch) * (1 + nn * 1.6) - 0.012 * (1 - x * x) * (z < 0)))
    forge._done(bm, "sack", "sacks", at, (tilt, lie, yaw), False, 80)
def bags(a, b, rowsn, z0=0.0, skip=0.0):
    a, b = Vector(a), Vector(b); L = (b - a).length; d = (b - a) / L; yaw = math.degrees(math.atan2(d.y, d.x))
    for r in range(rowsn):
        n = int(L / 0.49) - (r % 2)
        for i in range(n):
            if r == rowsn - 1 and random.random() < skip: continue
            p = a + d * (0.25 + 0.49 * i + 0.245 * (r % 2)); sack((p.x + rnd(-0.015, 0.015), p.y + rnd(-0.02, 0.02), z0 + 0.075 + r * 0.128), yaw + rnd(-5, 5), rnd(0.95, 1.05), rnd(-4, 4), rnd(-3, 3))
Z = H + 0.20
bags((-1.6, HD + 0.20), (3.3, HD + 0.20), 5, Z, 0.35); bags((3.25, HD + 0.0), (3.25, -1.2), 5, Z, 0.35); bags((-1.65, HD + 0.0), (-1.65, 0.2), 4, Z, 0.35)
for x in (-2.45, -2.95):
    box((0.34, 0.12, 0.26), (x, HD + 0.42, H + 0.78), "black", rot=(-24, 0, 14), bev=0.02, seg=3); box((0.29, 0.01, 0.21), (x - 0.013, HD + 0.482, H + 0.752), "bulb", rot=(-24, 0, 14), bev=0.003); rod((x, HD + 0.37, H + 0.36), (x, HD + 0.37, H + 0.68), 0.018, "steel")
lathe([(-0.16, 0.05), (-0.14, 0.055), (0.0, 0.06), (0.10, 0.10), (0.17, 0.165), (0.20, 0.215), (0.205, 0.215), (0.172, 0.155), (0.05, 0.03), (0.06, 0)], (-2.05, HD + 0.42, H + 0.72), "white", axis='y', n=28, rot=(-6, 0, -20)); rod((-2.05, HD + 0.34, H + 0.36), (-2.05, HD + 0.34, H + 0.68), 0.016, "steel")
rod((-2.6, -1.4, Z), (-2.6, -1.4, Z + 4.2), 0.030, "steel"); rod((-2.6, -1.4, Z + 4.2), (-2.6, -1.4, Z + 6.0), 0.012, "steel")
for z, l in ((3.6, 0.7), (3.9, 0.55), (4.15, 0.40)): rod((-2.6 - l, -1.4, Z + z), (-2.6 + l, -1.4, Z + z), 0.008, "steel", n=8)
for a in (30, 150, 270): rod((-2.6, -1.4, Z + 3.2), (-2.6 + 1.25 * cos(radians(a)) * (0.7 if a != 30 else 1), -1.4 + 1.25 * sin(radians(a)) * 0.6, Z), 0.003, "steel", n=5)
# ---- inside: desk, chair, radio, map, lamp
box((2 * HW - 0.5, 0.012, H - 0.3), (0, -HD + T + 0.007, (H) / 2), "inside", bev=0); box((2 * HW - 0.5, 2 * HD - 0.5, 0.012), (0, 0, H - 0.01), "inside", bev=0)
box((1.35, 0.62, 0.045), (-1.80, HD - 0.68, 0.83), "wood", bev=0.006)
for x in (-2.40, -1.20):
    for y in (HD - 0.94, HD - 0.42): box((0.05, 0.05, 0.72), (x, y, 0.45), "wood", bev=0.004)
box((0.42, 0.26, 0.20), (-2.15, HD - 0.62, 0.955), "door", bev=0.012)
for i in range(4): lathe([(0, 0.018), (0.018, 0.016), (0.02, 0)], (-2.28 + i * 0.085, HD - 0.75, 0.92), "black", axis='y', n=14, rot=(0, 0, 180))
box((0.30, 0.22, 0.008), (-1.62, HD - 0.70, 0.857), "paper", rot=(0, 0, 12), bev=0); lathe([(0, 0.036), (0.085, 0.040), (0.086, 0.034), (0.01, 0.03), (0.01, 0)], (-1.35, HD - 0.62, 0.853), "white", axis='z', n=20)
box((0.42, 0.42, 0.04), (-1.8, HD - 1.30, 0.55), "wood", bev=0.01); box((0.42, 0.03, 0.40), (-1.8, HD - 1.50, 0.88), "wood", bev=0.01)
for x in (-1.98, -1.62):
    for y in (HD - 1.48, HD - 1.12): box((0.035, 0.035, 0.45), (x, y, 0.32), "wood", bev=0.004)
box((1.5, 0.012, 1.0), (0.3, -HD + T + 0.02, 1.65), "paper", bev=0.002); box((1.56, 0.010, 1.06), (0.3, -HD + T + 0.014, 1.65), "wood", bev=0.002)
rod((-0.6, 0.2, H - 0.02), (-0.6, 0.2, 2.42), 0.005, "black", n=6); lathe([(0.10, 0.02), (0.08, 0.04), (0.0, 0.17), (-0.005, 0.17), (0.07, 0.03), (0.07, 0)], (-0.6, 0.2, 2.32), "door", axis='z', n=28); lathe([(-0.05, 0.0), (-0.04, 0.025), (-0.01, 0.034), (0.03, 0.02)], (-0.6, 0.2, 2.36), "bulb", axis='z', n=16)
# ---- in front: sandbag nest and boom gate
bags((3.75, HD + 2.2), (3.75, HD + 0.2), 7, 0, 0.2); bags((3.60, HD + 2.35), (1.75, HD + 2.35), 7, 0, 0.25)
G = (-3.6, HD + 2.4)
box((0.30, 0.34, 0.98), (G[0], G[1], 0.49), "steel", bev=0.02, seg=3); box((0.42, 0.46, 0.06), (G[0], G[1], 0.03), "concrete", bev=0.01); lathe([(-0.20, 0.0), (-0.20, 0.06), (0.20, 0.06), (0.20, 0)], (G[0], G[1], 0.90), "rust", axis='y', n=20)
for i in range(12): lathe([(0, 0.042), (0.5, 0.042)], (G[0] - 0.35 - 0.5 * (i + 1), G[1] + 0.13, 0.94), "redpaint" if i % 2 else "white", part="boom", n=18)
lathe([(-0.35, 0.042), (0.75, 0.042), (0.75, 0)], (G[0], G[1] + 0.13, 0.94), "steel", part="boom", n=18); box((0.34, 0.12, 0.34), (G[0] + 0.62, G[1] + 0.13, 0.94), "concrete", part="boom", bev=0.02)
lathe([(-0.012, 0), (-0.012, 0.21), (0.012, 0.21), (0.012, 0)], (G[0] - 3.1, G[1] + 0.18, 0.94), "redpaint", part="boom", axis='y', n=8, rot=(0, 22.5, 0)); box((0.26, 0.004, 0.055), (G[0] - 3.1, G[1] + 0.194, 0.94), "white", part="boom", bev=0)
rod((G[0] - 6.45, G[1], 0), (G[0] - 6.45, G[1], 0.98), 0.035, "rust"); box((0.09, 0.22, 0.03), (G[0] - 6.45, G[1] + 0.10, 0.88), "rust", bev=0.005)
arg = sys.argv[sys.argv.index("--") + 1:]
if len(arg) > 1:
    P = arg[1]; picture(P + "/post_a.jpg", (3.2, 11.5, 1.8), (-0.4, 2, 1.9), 34); picture(P + "/post_b.jpg", (2.9, 6.6, 1.7), (1.0, 2.2, 1.6), 35)
    for o in [o for o in bpy.data.objects if o.name.startswith("Plane")]: bpy.data.objects.remove(o)
finish(arg[0], {"boom": (G[0], G[1], 0.94)})
