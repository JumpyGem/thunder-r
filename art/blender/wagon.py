"""Shared pieces for the vans, trucks and buses: bodywork that wraps round a corner, big wheels, seats, dashboards and lettering.
Blender: +Y is forward, +X right, +Z up. Sizes in metres."""
from forge import *
import forge

def setup():
    reset()
    for n, c, r, me, gl in (("paint", (.25, .30, .32), .3, .1, 0), ("paint2", (.7, .45, .05), .3, 0, 0), ("plastic", (.02, .02, .021), .6, 0, 0), ("rubber", (.013, .013, .013), .85, 0, 0), ("steel", (.10, .10, .105), .5, .6, 0), ("bright", (.75, .75, .77), .18, 1, 0),
        ("red", (.36, .008, .008), .15, 0, 0), ("amber", (.75, .24, .012), .15, 0, 0), ("seat", (.04, .037, .033), .85, 0, 0), ("under", (.018, .017, .015), .9, 0, 0), ("rim", (.05, .05, .052), .45, .5, 0), ("canvas", (.16, .14, .09), .95, 0, 0), ("plate", (.62, .62, .58), .4, 0, 0),
        ("lens", (.9, .92, .95), .05, 0, 1), ("lamp", (.9, .9, .9), .1, 0, 0), ("leather", (.12, .14, .17), .6, 0, 0), ("screen", (.01, .02, .03), .1, 0, 0), ("gloss", (.01, .01, .01), .1, 0, 0), ("caliper", (.4, .02, .01), .3, 0, 0), ("glass", (.03, .04, .04), .03, 0, 1), ("led", (.9, .4, .04), .5, 0, 0), ("lining", (.4, .385, .36), .95, 0, 0),
        ("card", (.42, .25, .115), .9, 0, 0), ("cream", (.6, .61, .6), .4, 0, 0), ("blue", (.01, .06, .42), .1, 0, 0)): mat(n, c, r, me, glass=bool(gl))

class indoors:
    """Everything made inside this block gets no road dirt and brighter light."""
    def __enter__(s): s.n = {k: len(v) for k, v in parts.items()}
    def __exit__(s, *a):
        for k, v in parts.items():
            if k != "glass":
                for o in v[s.n.get(k, 0):]: o["inside"] = 1

def steps(pts, r=0.03, d=0.10):
    """Rounds the corners of a shape and adds points along its edges, so it can follow a curved body."""
    q = fillet(pts, r); out = []
    for a, b in zip(q, q[1:] + q[:1]):
        a, b = Vector(a[:2]), Vector(b[:2]); n = max(1, math.ceil((b - a).length / d)); out += [tuple(a + (b - a) * i / n) for i in range(n)]
    return [(p[0], p[1], 0) for p in out]

def grown(q, k):
    """The same shape, k bigger all round."""
    c = Vector((sum(p[0] for p in q) / len(q), sum(p[1] for p in q) / len(q))); hw = max(abs(p[0] - c.x) for p in q); hh = max(abs(p[1] - c.y) for p in q)
    return [(c.x + (p[0] - c.x) * (1 + k / hw), c.y + (p[1] - c.y) * (1 + k / hh), max(0.004, (p[2] if len(p) > 2 else 0.03) + k)) for p in q]

class Skin:
    """Bodywork as one sheet wrapped round a rounded rectangle, seen from above. u runs from the middle of the front, round the corner, down the side and round the back; v is height.
    lean: how far the front has moved back at a height. tum: how far the sides have come in. R: the rounding where the walls turn into the roof."""
    def __init__(s, W, F, rc, B=-9.0, rr=0.05, lean=lambda z: 0.0, y1=0.0, tum=lambda z: 0.0, T=99.0, R=0.05, bow=0.0, net=0.12):
        s.net = net
        s.W, s.F, s.rc, s.B, s.rr, s.lean, s.y1, s.tum, s.T, s.R, s.bow = W, F, rc, B, rr, lean, y1, tum, T, R, bow
        s.a = W - rc; s.b = s.a + rc * pi / 2; s.c = s.b + (F - rc) - (B + rr); s.d = s.c + rr * pi / 2; s.e = s.d + W - rr; s.top = T - R + R * pi / 2
    def plan(s, u):
        if u < s.a: return u, s.F, 0.0, 1.0
        if u < s.b: t = (u - s.a) / s.rc; return s.a + s.rc * sin(t), s.F - s.rc + s.rc * cos(t), sin(t), cos(t)
        if u < s.c: return s.W, s.F - s.rc - (u - s.b), 1.0, 0.0
        if u < s.d: t = (u - s.c) / s.rr; return s.W - s.rr + s.rr * cos(t), s.B + s.rr - s.rr * sin(t), cos(t), -sin(t)
        return s.W - s.rr - (u - s.d), s.B, 0.0, -1.0
    def pt(s, u, v, w=0.0):
        g = -1 if u < 0 else 1; x, y, nx, ny = s.plan(abs(u)); f = s.T - s.R
        if v <= f: z, i, c, sn = v, s.tum(v), 1.0, 0.0
        else: t = (v - f) / s.R; z = f + s.R * sin(t); i = s.tum(f) + s.R * (1 - cos(t)); c, sn = cos(t), sin(t)
        k = max(0.0, (y - s.y1) / (s.F - s.y1)); y2 = y - ny * i - (s.lean(z) + s.bow * (x / s.W) ** 2) * k
        return (g * (x - nx * i + nx * c * w), y2 + ny * c * w, z + sn * w)
    def at(s, off=0.0): return lambda u, v, w: s.pt(u, v, w + off)
    def U(s, y, z):
        """Where on the sheet a point of the side is, given how far forward it is."""
        f = s.T - s.R; z = z if z <= f else f + s.R * sin(min(pi / 2, (z - f) / s.R)); L = (s.lean(z) + s.bow) / (s.F - s.y1)
        if y > s.y1: y = (y - L * s.y1) / (1 - L)
        return s.b + (s.F - s.rc - y)
    def side(s, q, r=0.03): return [(s.U(p[0], p[1]), p[1], 0) for p in steps(q, r)]
    def cuts(s, extra=()):
        f = s.T - s.R; us = [k * (s.a + (s.b - s.a) * i / 5) for i in range(6) for k in (-1, 1)] + ([s.c + (s.d - s.c) * i / 4 for i in range(5)] if s.rr > 0.02 else [])
        return [('u', us + [i * 0.16 for i in range(-6, 7) if abs(i * 0.16) < s.a]), ('v', [f + (s.top - f) * i / 4 for i in range(4)] + list(extra))]
    def lay(s, q, holes=(), t=0.02, off=0.0, m="paint", part="hull", r=0.03, mirror=False, bev=0.004, seg=1, zs=(), smooth=40):
        """A panel given straight on the sheet, as (u, v)."""
        return plate(steps(q, r), [steps(h, r) for h in holes], t=t, bev=bev, f=s.at(off), cuts=s.cuts(zs), m=m, part=part, r=0, seg=seg, mirror=mirror, smooth=smooth, grid=s.net)
    def panel(s, q, holes=(), t=0.02, off=0.0, m="paint", part="hull", r=0.03, mirror=True, bev=0.004, seg=1, zs=(), smooth=40):
        """A panel on the side, as (how far forward, height)."""
        return plate(s.side(q, r), [s.side(h, r) for h in holes], t=t, bev=bev, f=s.at(off), cuts=s.cuts(zs), m=m, part=part, r=0, seg=seg, mirror=mirror, smooth=smooth, grid=s.net)
    def roof(s, m="paint", t=0.02, off=-0.006, crown=0.0, y0=None, holes=()):
        """The flat of the roof, meeting the rounded edge all round."""
        n = 60; q = [s.pt(s.e * i / n, s.top) for i in range(n + 1)]; q = [p for p in q if y0 is None or p[1] >= y0]; q = [(p[0], p[1], 0) for p in q]
        if y0 is not None: q.append((q[-1][0], y0, 0))
        q = [p for i, p in enumerate(q) if i == 0 or (Vector(p[:2]) - Vector(q[i - 1][:2])).length > 0.004]; q = q[1:] if q[0][0] < 0.01 else q
        ring = [(p[0], p[1], 0) for p in q if p[0] > 0.004] + [(-p[0], p[1], 0) for p in q[::-1] if p[0] > 0.004]; x1 = max(p[0] for p in ring)
        return plate(ring, holes, t=t, f=lambda u, v, w: (u, v, s.T + off + w + crown * (1 - (u / x1) ** 2)), cuts=[('u', [i * 0.2 for i in range(-5, 6)])], m=m, r=0)
    def window(s, q, off=0.0, r=0.05, mirror=True, seal=0.020, uv=False, dark=False):
        """Rubber seal and glass for a hole."""
        go = s.lay if uv else s.panel; g2 = grown(q, 0.008); g1 = grown(q, -seal)
        go(g2, [g1], t=0.012, off=off + 0.006, m="gloss" if dark else "rubber", r=r, mirror=mirror, bev=0.003); go(grown(q, -0.004), t=0.005, off=off - 0.002, m="glass", part="glass", r=r, mirror=mirror, bev=0.001)

def ext(prof, x0, x1, m="plastic", part="hull", r=0.02, bev=0.006, mirror=False, smooth=35, holes=()):
    """A shape seen from the side (how far forward, height), pulled out from x0 to x1."""
    return plate(prof, holes, t=abs(x1 - x0), bev=bev, f=lambda u, v, w: ((x0 + x1) / 2 + w, u, v), m=m, part=part, r=r, mirror=mirror, smooth=smooth)
def wall(prof, y0, y1, m="paint", part="hull", r=0.02, bev=0.004, holes=(), mirror=False):
    """A shape seen from the back (x, height), from y0 to y1."""
    return plate(prof, holes, t=abs(y1 - y0), bev=bev, f=lambda u, v, w: (u, (y0 + y1) / 2 - w, v), m=m, part=part, r=r, mirror=mirror)
def rect(a, b, c, d, r=0.03): return [(a, b, r), (c, b, r), (c, d, r), (a, d, r)]

def text(s, size, at, face, m="plate", part="hull", t=0.004, wide=1.0, align='CENTER', shear=0.0):
    """Lettering on a flat side. face: r, l, f or b."""
    cu = bpy.data.curves.new("t", 'FONT'); cu.body = s; cu.size = size; cu.align_x = align; cu.align_y = 'CENTER'; cu.extrude = t / 2; cu.resolution_u = 3; cu.offset = size * 0.012; cu.shear = shear
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); me.materials.clear()
    A = Vector(at); X, N = {'r': ((0, 1, 0), (1, 0, 0)), 'l': ((0, -1, 0), (-1, 0, 0)), 'f': ((-1, 0, 0), (0, 1, 0)), 'b': ((1, 0, 0), (0, -1, 0))}[face]; X = Vector(X); N = Vector(N)
    for v in me.vertices: v.co = A + X * v.co.x * wide + Vector((0, 0, 1)) * v.co.y + N * v.co.z
    put(me, m, part)

def ring(R0, r, m, part, at, tilt=(0, 0, 0), n=44):
    bm = bmesh.new(); rr = [[bm.verts.new(((R0 + r * cos(b)) * cos(a), r * sin(b), (R0 + r * cos(b)) * sin(a))) for b in [2 * pi * j / 10 for j in range(10)]] for a in [2 * pi * i / n for i in range(n)]]
    for i in range(n):
        for j in range(10): bm.faces.new((rr[i][j], rr[i][(j + 1) % 10], rr[(i + 1) % n][(j + 1) % 10], rr[(i + 1) % n][j]))
    forge._done(bm, m, part, at, tilt, False, 60)

def seat(p, m="seat", belt=1, floor=None, m2="leather", tall=True):
    """A driver's seat round a person. p: the game's floor point (x, height, how far back)."""
    x, y, e = p[0], -p[2] + 0.08, p[1] + 1.27; fz = p[1] if floor is None else floor; z = e - 0.86
    box((0.50, 0.50, 0.15), (x, y, z), m, bev=0.055, seg=4, rot=(6, 0, 0)); box((0.32, 0.46, 0.03), (x, y + 0.01, z + 0.073), m2, bev=0.012, seg=3, rot=(6, 0, 0))
    box((0.48, 0.13, 0.62), (x, y - 0.27, z + 0.33), m, bev=0.055, seg=4, rot=(12, 0, 0), taper=(0.86, 0.8)); box((0.28, 0.02, 0.46), (x, y - 0.205, z + 0.33), m2, bev=0.008, seg=3, rot=(12, 0, 0), taper=(0.9, 1))
    if tall:
        box((0.27, 0.095, 0.17), (x, y - 0.355, z + 0.72), m, bev=0.04, seg=4, rot=(10, 0, 0))
        for d in (-0.06, 0.06): rod((x + d, y - 0.33, z + 0.58), (x + d, y - 0.35, z + 0.68), 0.006, "bright", n=6)
    for s in (-1, 1): box((0.07, 0.42, 0.09), (x + s * 0.215, y, z + 0.07), m, bev=0.03, seg=3); box((0.06, 0.12, 0.42), (x + s * 0.20, y - 0.235, z + 0.29), m, bev=0.028, seg=3, rot=(12, 0, 0))
    h = z - 0.07 - fz; box((0.36, 0.38, h), (x, y - 0.02, fz + h / 2), "plastic", bev=0.02); box((0.30, 0.44, 0.03), (x, y - 0.02, fz + 0.015), "steel", bev=0.004)
    if belt: box((0.045, 0.004, 0.62), (x + belt * 0.18, y - 0.175, z + 0.34), "rubber", rot=(12, 0, 0), bev=0.001); box((0.03, 0.04, 0.09), (x - belt * 0.25, y - 0.10, z + 0.08), "plastic", bev=0.008); box((0.022, 0.03, 0.02), (x - belt * 0.25, y - 0.10, z + 0.13), "red", bev=0.004)

def steer(p, front, R=0.19):
    """The wheel, column, stalks and pedals. Returns the middle of the wheel."""
    c = (p[0], -p[2] + 0.45, p[1] + 0.70); S = Vector(c)
    ring(R, 0.0155, "plastic", "sw", c); box((0.15, 0.05, 0.12), c, "plastic", "sw", bev=0.028, seg=4); box((0.055, 0.006, 0.03), S + Vector((0, -0.027, 0)), "bright", "sw", bev=0.002)
    for a in (200, 340, 270): rod(S, S + Vector(((R - .005) * cos(radians(a)), 0, (R - .005) * sin(radians(a)))), 0.015, "plastic", "sw", n=8)
    for o in parts["sw"]: o["inside"] = 1
    with indoors():
        rod(S + Vector((0, 0.02, -0.01)), S + Vector((0, 0.30, -0.16)), 0.035, "plastic"); box((0.10, 0.14, 0.10), S + Vector((0, 0.10, -0.04)), "plastic", bev=0.025, seg=3)
        for s in (-1, 1): tube([S + Vector((s * 0.04, 0.07, -0.02)), S + Vector((s * 0.12, 0.06, 0.0)), S + Vector((s * 0.17, 0.05, 0.02))], 0.007, "plastic", n=3)
        for x, w in ((-0.16, 0.07), (-0.02, 0.09), (0.12, 0.05)): box((w, 0.02, 0.10), (c[0] + x, front - 0.10, p[1] + 0.16), "rubber", rot=(-25, 0, 0), bev=0.006); rod((c[0] + x, front - 0.09, p[1] + 0.18), (c[0] + x, front, p[1] + 0.36), 0.008, "steel", n=6)
    return c

def dash(p, W, front, z, glove=True, deep=0.0):
    """A full width dashboard. front: where it meets the windscreen; z: how high its top is. It stops short of the driver's knees."""
    y = -p[2] + 0.45 + 0.17; fl = p[1]; X = p[0]; sx = X + 0.36
    with indoors():
        ext([(front, z - 0.42, .02), (front, z + 0.01, .02), (y + 0.10, z + 0.02, .05), (y + 0.005, z - 0.015, .035), (y, z - 0.10, .02), (y + 0.05, z - 0.20, .03), (y + 0.09, z - 0.40, .05)], -W, W, "plastic", bev=0.02)
        ext([(y - 0.008, z - 0.125, .01), (y - 0.008, z - 0.085, .01), (y + 0.02, z - 0.085, 0), (y + 0.02, z - 0.125, 0)], -W + 0.01, W - 0.01, "leather", r=0.01)
        ext([(front, fl + 0.05), (front, z - 0.2), (front - 0.03, z - 0.2), (front - 0.03, fl + 0.05)], -W, W, "under", r=0)
        # the cowl over the dials, curved like a hood
        ext([(y + 0.20, z - 0.01, .02), (y + 0.16, z + 0.075, .05), (y - 0.02, z + 0.085, .02), (y - 0.025, z + 0.068, .008), (y + 0.03, z + 0.055, .02), (y + 0.03, z - 0.07, .01), (y + 0.10, z - 0.08, .01)], X - 0.21, X + 0.21, "plastic", bev=0.012)
        box((0.30, 0.004, 0.105), (X, y + 0.026, z - 0.006), "gloss", bev=0.001); box((0.26, 0.004, 0.07), (X, y + 0.022, z - 0.006), "screen", bev=0.001)
        for d in (-0.105, 0.105): lathe([(0, 0.040), (0.010, 0.042), (0.010, 0.036), (0.001, 0.035)], (X + d, y + 0.020, z - 0.004), "bright", axis='y', n=28, rot=(0, 0, 180))
        # middle: a screen, heater dials, switches, vents
        box((0.30, 0.03, 0.18), (sx + 0.02, y - 0.002, z - 0.02), "gloss", bev=0.010, seg=3); box((0.25, 0.004, 0.135), (sx + 0.02, y - 0.019, z - 0.02), "screen", bev=0.001)
        ext([(y + 0.10, fl + 0.30, .03), (y + 0.10, z - 0.10), (y + 0.0, z - 0.12, .02), (y + 0.02, fl + 0.42, .04)], sx - 0.13, sx + 0.17, "plastic", bev=0.015)
        for i in range(3): lathe([(0, 0.026), (0.016, 0.023), (0.020, 0.018), (0.020, 0)], (sx - 0.06 + i * 0.08, y + 0.008, z - 0.20), "gloss", axis='y', n=20, rot=(0, 0, 180)); lathe([(0, 0.030), (0.004, 0.029), (0.004, 0.026)], (sx - 0.06 + i * 0.08, y + 0.008, z - 0.20), "bright", axis='y', n=20, rot=(0, 0, 180))
        for i in range(6): box((0.030, 0.014, 0.020), (sx - 0.08 + i * 0.040, y + 0.006, z - 0.255), "gloss", bev=0.004); box((0.012, 0.004, 0.003), (sx - 0.08 + i * 0.040, y - 0.002, z - 0.253), "amber" if i == 2 else "plate", bev=0)
        for x in [q for q in (X - 0.26, X + 0.27, sx + 0.27, W - 0.11, -W + 0.11) if abs(q) < W - 0.06]:
            box((0.105, 0.03, 0.055), (x, y + 0.004, z - 0.050), "gloss", bev=0.010, seg=3)
            for i in range(3): box((0.09, 0.012, 0.005), (x, y - 0.012, z - 0.064 + i * 0.014), "steel", rot=(-20, 0, 0), bev=0.001)
        if glove and W - 0.12 - (sx + 0.24) > 0.2:
            a, b = sx + 0.24, W - 0.08; ext([(y + 0.040, z - 0.33, .02), (y + 0.012, z - 0.155, .02), (y + 0.05, z - 0.155, .01), (y + 0.09, z - 0.33, .01)], a, b, "plastic", bev=0.010); box((0.09, 0.012, 0.016), ((a + b) / 2, y + 0.010, z - 0.175), "bright", bev=0.004)
        rod((sx + 0.05, y - 0.02, fl + 0.40), (sx + 0.05, y - 0.07, fl + 0.56), 0.010, "steel"); lathe([(-0.035, 0), (-0.03, 0.02), (0.0, 0.027), (0.025, 0.018), (0.03, 0)], (sx + 0.05, y - 0.075, fl + 0.58), "gloss", axis='z', n=18)
        box((0.13, 0.14, 0.10), (sx + 0.05, y + 0.01, fl + 0.36), "plastic", bev=0.03, seg=3)

def doorcard(S, a, b, z0, z1, off=0.05, speaker=True):
    """The inside of a door from a (front) to b (back): armrest, pull, handle, switches, speaker and pocket."""
    h = z1 - z0; L = a - b; X = lambda y, z, d: S.pt(S.U(y, z), z, -d)
    with indoors():
        S.panel([(b, z0), (a, z0), (a, z1), (b, z1)], off=-off, t=0.014, m="plastic", bev=0.004)
        S.panel([(b + .05, z0 + .50 * h), (a - .05, z0 + .56 * h), (a - .07, z0 + .86 * h), (b + .05, z0 + .86 * h)], off=-off - .010, t=0.014, m="leather", r=0.04, bev=0.005)
        S.panel([(b + .05, z0 + .04), (a - .24, z0 + .04), (a - .28, z0 + .24 * h), (b + .07, z0 + .24 * h)], off=-off - .032, t=0.012, m="plastic", r=0.04)
        S.panel([(b + .02, z1 - .03, .01), (a - .02, z1 - .03, .01), (a - .02, z1 + .012, .01), (b + .02, z1 + .012, .01)], off=-off - .006, t=0.05, m="plastic", r=0.01, bev=0.018, seg=3)
        y = b + L * .42; z = z0 + .47 * h; p = X(y, z, off + .045); box((.085, L * .55, .05), p, "leather", bev=.02, seg=4, mirror=True)
        for i in range(3): q = X(y + L * .20 - i * .036, z, off + .05); box((.024, .026, .008), (q[0], q[1], z + .028), "gloss", bev=.003, mirror=True)
        tube([X(y + L * .18, z, off), X(y + L * .20, z + .13 * h, off + .05), X(y + L * .29, z + .22 * h, off + .05), X(y + L * .32, z + .25 * h, off)], .011, "plastic", mirror=True, n=6, bend=.03)
        y2 = a - L * .2; q = X(y2, z0 + .75 * h, off + .02); box((.008, .13, .045), q, "gloss", bev=.012, mirror=True); q = X(y2 - .01, z0 + .75 * h, off + .03); box((.012, .09, .018), q, "bright", bev=.005, seg=3, mirror=True)
        if speaker:
            q = X(a - .12, z0 + .22 * h, off + .008); lathe([(0, .080), (-.012, .080), (-.014, .070), (-.004, .068)], q, "steel", n=36, mirror=True)
            for rr in (.056, .040, .024): lathe([(-.006, rr), (-.010, rr - .004), (-.006, rr - .008)], q, "steel", n=28, mirror=True)
            lathe([(-.004, .069), (-.005, 0)], q, "under", n=36, mirror=True)

def handle(S, y, z, m="plastic", w=0.17):
    S.panel([(y - w / 2 - .01, z - .026), (y + w / 2 + .01, z - .026), (y + w / 2 + .01, z + .026), (y - w / 2 - .01, z + .026)], t=.006, off=.001, m="under", r=.02)
    p = S.pt(S.U(y, z), z, .024); box((.016, w, .024), p, m, mirror=True, bev=.007, seg=3)
    for d in (-1, 1): q = S.pt(S.U(y + d * (w / 2 - .015), z), z, .010); box((.03, .02, .018), q, m, mirror=True, bev=.004)
    q = S.pt(S.U(y - w / 2 - .04, z), z, 0); lathe([(0, .012), (.005, .011), (.005, 0)], q, "bright", n=14, mirror=True)

def mirrors(S, y, z, h=0.34, w=0.19, out=0.13, arm=2, m="plastic", d=0.09):
    """Big two part door mirrors on arms."""
    p = S.pt(S.U(y, z), z, 0); x = p[0] + out
    for k in range(arm): zz = z - h * .3 + k * h * .6; tube([S.pt(S.U(y, zz), zz, -.01), (p[0] + out * .5, y + .03, zz), (x, y + .02, zz)], .012, "plastic", mirror=True, n=4, bend=.03)
    box((w, d, h), (x + w * .42, y + .02, z), m, mirror=True, bev=.034, seg=5, rot=(0, 0, 7)); box((w - .035, .006, h * .60), (x + w * .42 - .006, y + .02 - d / 2 - .001, z + h * .14), "bright", mirror=True, bev=.002, rot=(0, 0, 7)); box((w - .035, .006, h * .20), (x + w * .42 - .006, y + .02 - d / 2 - .001, z - h * .33), "bright", mirror=True, bev=.002, rot=(0, 0, 7))
    box((.012, .035, .02), (x + w * .9, y + .05, z), "amber", mirror=True, bev=.004)

def lamps(S, hole, bulbs, deep=0.09, amber=None, r=0.04):
    """A headlight: a dark bowl set in a hole, bright reflectors, and a clear cover that follows the bodywork. All in (u, v)."""
    S.lay(grown(hole, .015), t=.01, off=-deep, m="gloss", r=r, mirror=True)
    S.lay(grown(hole, .004), [grown(hole, -.014)], t=deep, off=-deep / 2 - .004, m="gloss", r=r, mirror=True, bev=.003)
    for u, v, rr in bulbs:
        a = Vector(S.pt(u, v, -deep + .008)); d = 1
        lathe([(0, rr * .30), (.004, rr * .62), (.022, rr * .92), (.040, rr), (.044, rr * .97)], a, "bright", axis='y', n=32, mirror=True); lathe([(0, rr * .34), (.030, rr * .32), (.040, rr * .22), (.043, 0)], a, "lens", part="lamps", axis='y', n=20, mirror=True)
    if amber: S.lay(amber, t=.02, off=-.03, m="amber", r=.01, mirror=True)
    S.lay(grown(hole, -.003), t=.006, off=.0, m="lens", part="glass", r=r, mirror=True, bev=.002)

def arch(yc, zc, r, x0, x1, a0=-14, a1=194, m="under", lip=0.0, lipm="plastic"):
    """The liner over a wheel, and if wanted a lip standing out from the body."""
    bm = bmesh.new(); rows = [[bm.verts.new((x, yc + r * cos(radians(t)), zc + r * sin(radians(t)))) for x in (x0, x1)] for t in range(a0, a1 + 1, 8)]
    for A, B in zip(rows, rows[1:]): bm.faces.new((A[0], A[1], B[1], B[0])); bm.faces.new((B[0].co and bm.verts.new(B[0].co), bm.verts.new(B[1].co), bm.verts.new(A[1].co), bm.verts.new(A[0].co)))
    bm.faces.new([bm.verts.new(q[0].co) for q in rows]); bm.faces.new([bm.verts.new(q[0].co) for q in rows[::-1]])
    for s in (1, -1):
        me = bpy.data.meshes.new("l"); b2 = bm.copy()
        for v in b2.verts: v.co.x *= s
        b2.to_mesh(me); b2.free(); put(me, m, "hull")
    bm.free()
    if lip:
        o = arc(yc, zc, r + .055, a0 + 8, a1 - 8, 26) + arc(yc, zc, r - .004, a1 - 8, a0 + 8, 26); ext(o, x1 - .03, x1 + lip, lipm, r=0, bev=.012, mirror=True)

def wheel(part, at, s, r, w, rr, kind="front", nuts=10, chunky=False, cap="steel", face="plate"):
    """A lorry wheel. s: the side that faces out. kind: front bulges out, rear is deep with the second tyre behind, van has a steel disc with a cover."""
    q = "_w"; parts.pop(q, None); h = w / 2; g = .012
    def tyre(cx):
        pr = [(-h + .03, rr), (-h + .008, rr + .012), (-h + .001, rr + .05), (-h - .004, (rr + r) / 2), (-h + .004, r - .05), (-h + .022, r - .014), (-h + .045, r - .004)]
        if chunky: pr += [(0, r - .022)]
        else:
            n = 4 if w > .27 else 3
            for i in range(n): x = -h + .05 + (w - .10) * (i + .5) / n; pr += [(x - .008, r), (x - .005, r - g), (x + .005, r - g), (x + .008, r)]
        pr += [(-a, b) for a, b in pr[6::-1]]; pr = [(a, b) for a, b in pr]; lathe(pr, (cx, 0, 0), "rubber", q, n=56)
        bm = bmesh.new(); N = 30 if chunky else 44
        for i in range(N):
            for k in (-1, 1):
                a = 2 * pi * (i + (.5 if k > 0 and chunky else 0)) / N; t = bmesh.new(); bmesh.ops.create_cube(t, size=1); sx, sy, sz = (h * .86, 2 * pi * r / N * .56, .034) if chunky else (.034, 2 * pi * r / N * .62, .012)
                for v in t.verts: c = .9 if v.co.z > 0 else 1; v.co = Vector((v.co.x * sx * c, v.co.y * sy * c + (v.co.x * .05 * k if chunky else 0), v.co.z * sz))
                bmesh.ops.transform(t, matrix=Matrix.Translation((cx, 0, 0)) @ Matrix.Rotation(a, 4, 'X') @ Matrix.Translation((k * h * .47, 0, r - .017) if chunky else (k * (h - .014), 0, r - .016)) @ Matrix.Rotation(0 if chunky else k * .75, 4, 'Y'), verts=t.verts); me = bpy.data.meshes.new("q"); t.to_mesh(me); bm.from_mesh(me); bpy.data.meshes.remove(me); t.free()
        forge._done(bm, "rubber", q, (0, 0, 0), (0, 0, 0), False, 30)
        for x in (.62, .80): lathe([(s * (h + .0025), rr + (r - rr) * x), (s * (h + .0045), rr + (r - rr) * x - .004), (s * (h + .0025), rr + (r - rr) * x - .008)], (cx, 0, 0), "rubber", q, n=44)
    tyre(0)
    rm = "rim" if chunky or kind == "van" else face
    lathe([(s * (h - .028), rr + .012), (s * (h - .012), rr + .012), (s * (h - .008), rr + .002), (s * (h - .014), rr - .012), (s * (h - .05), rr - .020), (s * (h * .1), rr - .034), (-s * (h - .05), rr - .02), (-s * (h - .028), rr + .012)], (0, 0, 0), rm, q, n=56)
    RO = rr - .026; deep = {"front": h * .30, "rear": -h * .10, "van": h * .45}[kind]; hub = {"front": h + .012, "rear": -h * .02, "van": h * .78}[kind]; bc = rr * (.66 if kind != "van" else .46)
    def df(u, v, k_): d = math.hypot(u, v) / RO; t = min(1, max(0, (1 - d) / .38)); t = t * t * (3 - 2 * t); return (s * (deep + (hub - deep) * t + k_), u, v)
    n = 10 if kind != "van" else 12; hr = RO * .13; hd = RO * .80; holes = [[(hd * cos(2 * pi * k / n) + hr * cos(2 * pi * j / 12), hd * sin(2 * pi * k / n) + hr * sin(2 * pi * j / 12), 0) for j in range(12)] for k in range(n)]
    gr = [i * RO / 7 for i in range(-6, 7)]; plate([(RO * cos(2 * pi * i / 56), RO * sin(2 * pi * i / 56), 0) for i in range(44)], holes, t=.012, bev=.003, f=df, cuts=[('u', gr), ('v', gr)], m=rm, part=q)
    if kind == "van": lathe([(s * (hub - .01), rr * .50), (s * (hub + .012), rr * .47), (s * (hub + .022), rr * .34), (s * (hub + .024), 0)], (0, 0, 0), "steel", q, n=36)
    else:
        for i in range(nuts): a = 2 * pi * i / nuts; c = (0, bc * cos(a), bc * sin(a)); lathe([(s * hub, .017), (s * (hub + .022), .017), (s * (hub + .024), .011), (s * (hub + .034), .010), (s * (hub + .034), 0)], c, "bright", q, n=6, smooth=20)
        L = .035 if kind == "front" else h * .85; lathe([(s * (hub - .01), rr * .46), (s * (hub + L * .7), rr * .42), (s * (hub + L), rr * .34), (s * (hub + L + .006), 0)], (0, 0, 0), cap, q, n=32)
        for i in range(8): a = 2 * pi * i / 8; lathe([(s * (hub + L * .72), .008), (s * (hub + L + .010), .008), (s * (hub + L + .010), 0)], (0, rr * .34 * cos(a), rr * .34 * sin(a)), "steel", q, n=6, smooth=20)
    lathe([(-s * h * .5, 0), (-s * h * .5, rr * .8), (-s * (h * .5 - .03), rr * .82), (-s * .01, rr * .82), (-s * .01, 0)], (0, 0, 0), "under", q, n=32)
    if kind == "rear": tyre(-s * (w + .035)); lathe([(-s * (h + .07), 0), (-s * (h + .07), rr + .01), (-s * (h + .06), rr + .01), (-s * (h + .06), 0)], (0, 0, 0), "rim", q, n=32)
    for o in parts.pop(q): o.data.transform(Matrix.Translation(at)); parts.setdefault(part, []).append(o)

def wheels(r, w, x, ys, rr, kinds, **k):
    hubs = {}
    for i in range(len(ys) * 2): s = -1 if i % 2 == 0 else 1; hubs["w%d" % i] = (s * x, ys[i // 2], r); wheel("w%d" % i, hubs["w%d" % i], s, r, w, rr, kinds[i // 2], **k)
    for i, y in enumerate(ys):
        lathe([(-x + .1, 0), (-x + .1, .05), (-.2, .055), (-.14, .13), (0, .17), (.14, .13), (.2, .055), (x - .1, .05), (x - .1, 0)], (0, y, r), "under", n=20)
        for s in (-1, 1):
            for k_ in range(3): box((.07, 1.0 - k_ * .22, .012), (s * .42, y, r + .10 + k_ * .014), "steel", bev=.002)
            rod((s * .50, y + .16, r - .02), (s * .46, y + .24, r + .30), .026, "steel")
    return hubs

def plates(y0, z0, y1, z1, x1=0.0):
    for y, z, s, x in ((y0, z0, 1, 0), (y1, z1, -1, x1)): box((.54, .012, .125), (x, y, z), "plastic", bev=.003); box((.52, .010, .110), (x, y + s * .005, z), "plate", bev=.002)
def rearlamps(x, y, z, w=.13, h=.36, m="gloss"):
    """An upright cluster: indicator, brake, reverse."""
    box((w, .05, h), (x, y, z), m, bev=.014, seg=3, mirror=True)
    for k, (mm, hh) in enumerate((("amber", .28), ("red", .34), ("plate", .16))): zc_ = z + h * (.5 - sum((.28, .34, .16)[:k]) - hh / 2 - .08 - .02 * k); box((w - .03, .02, h * hh - .008), (x, y - .024, zc_), mm, bev=.007, seg=3, mirror=True)
def wipers(S, us, z, L=0.55, rise=.05):
    for u in us:
        a = S.pt(u, z, .03); b = S.pt(u - L * .5, z + rise + .06, .03); lathe([(-.02, .018), (.012, .016), (.016, 0)], a, "plastic", axis='y', n=12); rod(a, b, .007, "plastic", n=6); tube([S.pt(u - L + L * 1.05 * i / 8, z + rise + .06 + .01 * i / 8, .012) for i in range(9)], .008, "rubber", n=1, bend=.004)

def view(P, n, eye, look, lens=40): picture(f"{P}/{n}.jpg", eye, look, lens, (960, 600), 24)
def done(out, hubs, sw):
    for o in [o for o in bpy.data.objects if o.name.startswith("Plane") or o.type == 'CAMERA']: bpy.data.objects.remove(o)
    finish_car(out, {**hubs, "sw": sw})

def sheet(rows, t=.01, m="canvas", part="hull", smooth=60, two=True):
    """A cloth or thin metal surface through rows of points, seen from both sides."""
    bm = bmesh.new(); V = [[bm.verts.new(p) for p in r] for r in rows]
    for A, B in zip(V, V[1:]):
        for i in range(len(A) - 1): bm.faces.new((A[i], A[i + 1], B[i + 1], B[i]))
    bm.normal_update(); me = bpy.data.meshes.new("s"); bm.to_mesh(me); put(me, m, part, smooth=smooth)
    if two:
        off = [v.normal * -t for v in bm.verts]
        for v, o in zip(bm.verts, off): v.co += o
        bmesh.ops.reverse_faces(bm, faces=bm.faces); me = bpy.data.meshes.new("s"); bm.to_mesh(me); put(me, m, part, smooth=smooth)
    bm.free()

def cab(p, W, F, B, T, sill, top, zd, wy, AR, WZ, z0, rc=.24, lean=.14, tum=.05, R=.12, bow=.08, doors=(), army=False, crew=None, tunnel=.42, back=True, wip=(.62, -.02), wiplen=.62):
    """A cab over the front wheels. sill, top: the windows; zd: the bottom of the doors; doors: (front, back) of each; wy, WZ, AR: the wheel arch."""
    E = p[1] + 1.27; EY = -p[2] + .08; fl = p[1]
    S = Skin(W, F, rc, B=B, rr=.07, lean=lambda z: max(0, z - sill + .06) * lean + .10 * max(0, .75 - z) ** 2, y1=F - 1.0, tum=lambda z: max(0, z - sill) * tum, T=T, R=R, bow=bow)
    ed = lambda z, k=0.0: S.pt(S.b + .03 + k, z)[1]; ue = S.b + .025; za = sill - .075; w0 = (S.b - .015) if not army else S.a - .02
    # ---- windscreen, pillars, roof
    scr = [(-w0, sill - .01, .07), (w0, sill - .01, .07), (w0 - .015, top - .03, .07), (-w0 + .015, top - .03, .07)]
    holes = [scr] if not army else [[(s * .035 if s > 0 else -w0, sill, .03), (w0 if s > 0 else -.035, sill, .03), (w0 if s > 0 else -.035, top - .03, .03), (.035 if s > 0 else -w0, top - .03, .03)] for s in (-1, 1)]
    S.lay([(-ue, za, 0), (ue, za, 0), (ue, S.top, 0), (-ue, S.top, 0)], holes, t=.03, r=0, bev=.006); [S.window(q, uv=True, r=.05, dark=not army, mirror=False) for q in holes]
    S.roof(crown=.025); wipers(S, wip, sill, wiplen)
    # ---- doors and the panels round them
    y0 = ed(za)
    for k, (a, b, low) in enumerate(doors):
        front = k == 0; f0 = lambda z: ed(z, .006) if front else a; wt = top; r_ = .02 if army else .05
        q = [(b, zd, .02)] + (low or []) + [(f0(zd) if not low or front else a, zd, .01), (f0(za), za, 0)] + ([(f0(z), z, 0) for z in (sill + .2, sill + .45, sill + .7)] if front else []) + [(f0(top + .055), top + .055, .03), (b, top + .055, .03)]
        if low and not front: q = low + [(a, za, 0), (a, top + .055, .03), (b, top + .055, .03)]
        wf = (lambda z: ed(z, .050)) if front else (lambda z: a - .055); w = [(b + .06, sill, r_), (wf(sill), sill, r_), (wf(wt), wt, r_), (b + .06, wt, r_)]
        S.panel(q, [w], t=.026, r=0); S.window(w, off=.002, r=r_); cabdoors.append((a, b, w)); handle(S, b + .16, sill - .20, w=.18, m="steel" if army else "plastic")
        zl = zd if not (low and not front) else z0 + .06
        with indoors(): S.panel(grown(w, .016), [grown(w, -.004)], off=-.020, t=.052, m="plastic", r=r_, bev=.002)
        doorcard(S, (ed(za) - .02) if front else a - .03, b + .02, max(fl + .03, zl + .02), sill - .012, off=.045, speaker=front)
        if army:
            for z in (sill - .10, zd + .16): box((.02, .10, .05), S.pt(S.U(f0(z) - .05, z), z, .010), "paint", mirror=True, bev=.006); rod((S.pt(S.U(f0(z), z), z, .016)[0], f0(z), z - .04), (S.pt(S.U(f0(z), z), z, .016)[0], f0(z), z + .04), .012, "steel", mirror=True)
    b = doors[-1][1]; S.panel([(b - .008, zd if not doors[-1][2] or len(doors) == 1 else z0 + .05), (b - .008, S.top), (S.B + .07, S.top), (S.B + .07, zd if not doors[-1][2] or len(doors) == 1 else z0 + .05)], r=0, t=.026)
    if len(doors) > 1: S.panel([(doors[0][1] - .008, zd), (doors[1][0] + .008, zd), (doors[1][0] + .008, top + .06), (doors[0][1] - .008, top + .06)], r=0, t=.026)
    S.panel([(b, top + .063), (ed(top + .063, .006), top + .063), (ed(S.T - R, .006), S.top), (b, S.top)], r=0, t=.026)
    zb = zd if len(doors) == 1 else z0 + .05; S.lay([(S.c - .004, zb, 0), (S.e + .001, zb, 0), (S.e + .001, S.top, 0), (S.c - .004, S.top, 0)], r=0, t=.026, mirror=True)
    # ---- inside
    hy = (F + B) / 2; L = F - B
    with indoors():
        ws_ = [d[2] for d in cabdoors]; S.panel([(S.B + .09, fl), (F - rc - .04, fl), (F - rc - .04, za), (ed(za, -.0), za)] + [(ed(z), z) for z in (sill + .3, sill + .6, T - .045)] + [(S.B + .09, T - .045)], [grown(w, .004) for w in ws_], off=-.034, t=.010, m="plastic", r=0)
        S.lay([(-S.b - .12, fl - .02, 0), (S.b + .12, fl - .02, 0), (S.b + .12, za + .01, 0), (-S.b - .12, za + .01, 0)], off=-.044, t=.012, m="plastic", r=0) # round the footwells
        S.lay([(-ue - .03, za, 0), (ue + .03, za, 0), (ue + .03, S.T - R + .10, 0), (-ue - .03, S.T - R + .10, 0)], [grown(q, .004) for q in holes], off=-.034, t=.012, m="lining", r=0); [S.lay(grown(q, .016), [grown(q, -.004)], off=-.020, t=.052, m="plastic", r=.03 if army else .07, bev=.002) for q in holes]
        inlay(S, T - .062, B + .05, "lining", .032, .02); inlay(S, fl - .008, B + .05, "seat", .045, .03); wall(rect(-W + .06, fl, W - .06, T - .06, 0), B + .085, B + .100, "lining", r=0); ext([(B + .082, T - .26), (B + .102, T - .26), (B + R + .13, T - .066), (B + .082, T - .066)], -W + .062, W - .062, "lining", r=0, bev=.002)
        yc = S.pt(S.a, T - .10)[1] - .05; ext([(yc - .22, T - .07, .02), (yc - .22, T - .20, .03), (yc, T - .245, .03), (yc, T - .07, 0)], -S.a, S.a, "lining", bev=.015) if top < T - .23 else None
        for s in (-1, 1): box((.62, .012, .15), (s * W * .47, F - .33 - lean * .9, top - .045), "gloss" if army else "lining", rot=(-70, 0, 0), bev=.005)
        box((.18, .22, .02), (0, EY + .10, T - .078), "plate", bev=.006)
        ext([(EY - .55, fl), (EY - .55, fl + tunnel, .05), (EY + .45, fl + tunnel, .08), (EY + .62, fl + .12, .05), (EY + .62, fl)], -.24, .24, "plastic", bev=.03); box((.36, .30, .03), (0, EY - .25, fl + tunnel + .012), "seat", bev=.012); [lathe([(0, .042), (.012, .042), (.012, .034), (-.05, .033)], (x, EY + .10, fl + tunnel), "gloss", axis='z', n=24) for x in (-.07, .07)]
        for s in (-1, 1): box((.46, .60, .012), (s * abs(p[0]), EY + .42, fl + .012), "rubber", bev=.004)
    return S, E, EY
cabdoors = []

def inlay(S, z, y0, m, gap=.05, t=.02):
    """A floor or ceiling that follows the inside of the body, so no corner sticks out."""
    q = [S.pt(S.e * i / 160, z, -gap) for i in range(161)]; q = [(p[0], p[1]) for p in q if p[1] >= y0 and p[0] > .02]; q.append((q[-1][0], y0)); k = [q[0]]
    for p in q[1:]:
        if (Vector(p) - Vector(k[-1])).length > .006: k.append(p)
    plate([(x, y, 0) for x, y in k] + [(-x, y, 0) for x, y in k[::-1]], t=t, f=lambda u, v, w: (u, v, z + w), m=m, r=0, bev=0)
def curved(S, off=.014, **k):
    """Lettering laid on a curved front."""
    n0 = len(parts["hull"]); text(k["s"], k["size"], (k["x"], 0, k["z"]), 'f', k["m"], wide=k.get("wide", 1.0), t=.004)
    for o in parts["hull"][n0:]:
        for v in o.data.vertices: v.co.y += S.pt(v.co.x, v.co.z, off)[1]

def underside(y0, y1, z, x=.42, tanks=True, h=.24):
    """Chassis rails with cross members, air tanks and a driveshaft."""
    for s in (-1, 1): plate([(y1, z - h / 2, .01), (y0, z - h / 2, .01), (y0, z + h / 2, .01), (y1, z + h / 2, .01)], t=.07, f=lambda u, v, w, s_=s: (s_ * x + w, u, v), m="under", bev=.008)
    n = max(2, int((y0 - y1) / 1.1))
    for i in range(n + 1): box((x * 2, .08, h * .7), (0, y0 - .1 - (y0 - y1 - .2) * i / n, z), "under", bev=.01)
def sideguard(a, b, x, z0=.50, z1=.86, m="plate"):
    for z in (z0, (z0 + z1) / 2, z1): box((.03, a - b, .085), (x, (a + b) / 2, z), "rim", bev=.010, mirror=True)
    for y in (a - .15, b + .15): box((.03, .05, z1 - z0 + .25), (x - .03, y, (z0 + z1) / 2 + .08), "steel", bev=.005, mirror=True)
def mudguard(yc, zc, r, x0, x1, a0=18, a1=162, m="plastic"):
    o = arc(yc, zc, r + .02, a0, a1, 22) + arc(yc, zc, r, a1, a0, 22); ext(o, x0, x1, m, r=0, bev=.006, mirror=True)
def flap(y, x, w=.40, h=.36, z=.45): box((w, .012, h), (x, y, z), "rubber", bev=.004, mirror=True); box((w - .1, .004, .05), (x, y - .008, z - h * .3), "plate", bev=.001, mirror=True)
