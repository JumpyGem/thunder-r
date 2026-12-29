"""Coachbuilder: smooth car bodies from the cross sections in scripts/carsmith.gd, with windows, lamps and grilles cut into them. Used by cars.py."""
import sys, os, re; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
import forge
import numpy as np
from mathutils.bvhtree import BVHTree

def table():
    s = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../scripts/carsmith.gd"), encoding="utf8").read()
    s = s[s.index("const S := {") + 11:]; s = s[:s.index("\n}") + 2]; s = re.sub(r'Color\("(\w+)"\)', r'"\1"', s)
    return eval(s.replace("true", "True").replace("false", "False"))

def spline(xs, ys):
    """Smooth curve through points that never overshoots them."""
    xs = np.array(xs, float); ys = np.array(ys, float); h = np.diff(xs); d = np.diff(ys) / h; m = np.zeros(len(xs)); m[0] = d[0]; m[-1] = d[-1]
    for i in range(1, len(xs) - 1):
        if d[i - 1] * d[i] > 0: w1 = 2 * h[i] + h[i - 1]; w2 = h[i] + 2 * h[i - 1]; m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    def f(x):
        x = min(max(x, xs[0]), xs[-1]); i = min(max(int(np.searchsorted(xs, x)) - 1, 0), len(h) - 1); t = (x - xs[i]) / h[i]
        return float((1 + 2 * t) * (1 - t) ** 2 * ys[i] + t * (1 - t) ** 2 * h[i] * m[i] + t * t * (3 - 2 * t) * ys[i + 1] + t * t * (t - 1) * h[i] * m[i + 1])
    return f

def bspline(P, n):
    P = [Vector(p) for p in P]; k = 3; N = len(P); kn = [0] * k + list(range(N - k + 1)) + [N - k] * k; out = []
    for i in range(n):
        t = (N - k) * i / (n - 1); t = min(t, N - k - 1e-9); s = int(t) + k; d = [P[j + s - k].copy() for j in range(k + 1)]
        for r in range(1, k + 1):
            for j in range(k, r - 1, -1): a = (t - kn[j + s - k]) / (kn[j + 1 + s - r] - kn[j + s - k]); d[j] = d[j - 1] * (1 - a) + d[j] * a
        out.append(d[k])
    return out

class Skin:
    """A closed smooth surface that things can be laid on and cut into."""
    def __init__(s, bm):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update(); t = bm.copy(); bmesh.ops.triangulate(t, faces=t.faces); t.normal_update(); t.verts.ensure_lookup_table()
        s.co = [v.co.copy() for v in t.verts]; s.no = [v.normal.copy() for v in t.verts]; s.tri = [[v.index for v in f.verts] for f in t.faces]; s.tree = BVHTree.FromPolygons(s.co, s.tri); t.free(); s.bm = bm
    def normal(s, p, i):
        a, b, c = s.tri[i]; A, B, C = s.co[a], s.co[b], s.co[c]; n = (B - A).cross(C - A); k = n.length_squared
        if k < 1e-14: return s.no[a]
        u = (C - B).cross(p - B).dot(n) / k; v = (A - C).cross(p - C).dot(n) / k; return (s.no[a] * u + s.no[b] * v + s.no[c] * (1 - u - v)).normalized()

class View:
    """Looks at a skin from one side: 2D shapes drawn there land on the surface."""
    def __init__(s, skin, n, up=(0, 0, 1)):
        s.k = skin; s.o = (0.0, 0.0); s.n = Vector(n).normalized(); s.b = Vector(up); s.b = (s.b - s.n * s.b.dot(s.n)).normalized(); s.a = s.b.cross(s.n)
        if s.a.x < -0.1 or (abs(s.a.x) <= 0.1 and s.a.y < 0): s.a = -s.a
    def corner(s, p, z):
        """From now on 0 across is this corner of the car, growing towards its side, and up is measured from the road."""
        p = Vector(p); s.o = (p.dot(s.a), p.dot(s.b) - z); return s
    def hit(s, u, v):
        u += s.o[0]; v += s.o[1]
        o = s.a * u + s.b * v + s.n * 6; p, n, i, d = s.k.tree.ray_cast(o, -s.n)
        if p is None: # just past the edge: carry on from the nearest place
            p, n, i, d = s.k.tree.find_nearest(o - s.n * 6)
            q = s.a * u + s.b * v; p = q + s.n * p.dot(s.n)
        return p, s.k.normal(p, i)
    def at(s, off=0.0, straight=False):
        def f(u, v, w): p, n = s.hit(u, v); return p + (s.n if straight else n) * (off + w)
        return f
    def flat(s, p): p = Vector(p); return (p.dot(s.a), p.dot(s.b))

def dense(q, step=0.03):
    out = []
    for i in range(len(q)):
        a, b = Vector(q[i]), Vector(q[(i + 1) % len(q)]); n = max(1, math.ceil((b - a).length / step)); out += [a + (b - a) * k / n for k in range(n)]
    return out

def prism(view, outline, depth, r=0.03, m="under", mirror=True):
    """A cutter whose floor follows the surface, depth below it."""
    q = dense(fillet(outline, r)); res = []; bm = bmesh.new(); hit = [view.hit(*p)[0] for p in q]; top = max(p.dot(view.n) for p in hit) + 0.08
    A = [bm.verts.new(p + view.n * (top - p.dot(view.n))) for p in hit]; B = [bm.verts.new(p - view.n * depth) for p in hit]; n = len(q)
    bm.faces.new(A); bm.faces.new(B[::-1])
    for i in range(n): bm.faces.new((A[i], B[i], B[(i + 1) % n], A[(i + 1) % n]))
    bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    P2 = [(p.dot(view.a), p.dot(view.b)) for p in hit]; cap = abs(sum(P2[i - 1][0] * P2[i][1] - P2[i][0] * P2[i - 1][1] for i in range(n))) / 2
    for s in ((1, -1) if mirror else (1,)):
        t = bm.copy()
        if s < 0:
            for v in t.verts: v.co.x *= -1
            bmesh.ops.reverse_faces(t, faces=t.faces)
        me = bpy.data.meshes.new("cut"); t.to_mesh(me); t.free(); me.materials.append(mats[m]); o = bpy.data.objects.new("cut", me); o["cap"] = cap; o["n"] = view.n * Vector((s, 1, 1)); bpy.context.scene.collection.objects.link(o); res.append(o)
    bm.free(); return res

def drum(at, r, x0, x1, m="under", n=56):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r, depth=x1 - x0); bmesh.ops.transform(bm, matrix=Matrix.Translation(((x0 + x1) / 2, at[0], at[1])) @ Matrix.Rotation(pi / 2, 4, 'Y'), verts=bm.verts)
    me = bpy.data.meshes.new("cut"); bm.to_mesh(me); bm.free(); me.materials.append(mats[m]); o = bpy.data.objects.new("cut", me); bpy.context.scene.collection.objects.link(o); return o

def block(lo, hi, m="under"):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); lo, hi = Vector(lo), Vector(hi)
    for v in bm.verts: v.co = (lo + hi) / 2 + Vector((v.co.x * (hi - lo).x, v.co.y * (hi - lo).y, v.co.z * (hi - lo).z))
    me = bpy.data.meshes.new("cut"); bm.to_mesh(me); bm.free(); me.materials.append(mats[m]); o = bpy.data.objects.new("cut", me); bpy.context.scene.collection.objects.link(o); return o

def shell(skin, thick, outer, inner, cuts, part="hull", drop=None, flip=False):
    """Turns a skin into bodywork: a wall of some thickness with holes cut in it. Paint keeps the smooth light of the uncut surface.
    With no thickness it is a single sheet, and drop(face, material, depths) says which of the cut faces to throw away."""
    bm = skin.bm.copy(); dup = {"geom": []} if not thick else bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:]); vs = [g for g in dup["geom"] if isinstance(g, bmesh.types.BMVert)]; fs = [g for g in dup["geom"] if isinstance(g, bmesh.types.BMFace)]
    push = {v: -v.normal * thick for v in vs}
    for _ in range(14 if vs else 0): push = {v: (d + sum((push[e.other_vert(v)] for e in v.link_edges), Vector())) / (1 + len(v.link_edges)) for v, d in push.items()} # evened out, or the inside folds back through sharp noses
    ends = (min(v.co.y for v in vs), max(v.co.y for v in vs)) if vs else (0, 0); long = ends[1] - ends[0] > 3.0
    for v in vs: v.co += push[v] * (min(1.0, max(0.12, min(v.co.y - ends[0], ends[1] - v.co.y) / 0.6)) if long else 1.0) # thinner towards the tips of a car
    bmesh.ops.reverse_faces(bm, faces=fs)
    for f in fs: f.material_index = 1
    if not thick:
        for f in bm.faces: f.material_index = 0
    me = bpy.data.meshes.new("shell"); bm.to_mesh(me); bm.free(); me.materials.append(mats[outer]); me.materials.append(mats[inner]); o = bpy.data.objects.new("shell", me); bpy.context.scene.collection.objects.link(o)
    def seen(me, n): # how much of the bodywork faces that way
        k = [i for i, m in enumerate(me.materials) if m and m.name == outer]; return sum(p.area * max(0, p.normal.dot(n)) for p in me.polygons if p.material_index in k)
    def area(me): k = {i for i, m in enumerate(me.materials) if m and m.name == outer}; return sum(p.area for p in me.polygons if p.material_index in k)
    def volume(me): t = bmesh.new(); t.from_mesh(me); v = t.calc_volume(signed=True); t.free(); return v
    for c in cuts:
        full = volume(o.data); whole = area(o.data); cap = c.get("cap"); n = Vector(c["n"]) if cap else None; was = seen(o.data, n) if cap else 0; best = None
        tries = [(k, sv, ow) for k in ((0, 0, 0), (.0007, .0009, .0006), (-.0008, -.0006, .0009), (.0004, -.0013, -.0011)) for sv, ow in (('EXACT', False), ('EXACT', True), ('FAST', False))]; home = c.location.copy()
        for nudge, solver, own in tries: # a cut that fails goes through once the cutter is moved by less than a millimetre
            c.location = home + Vector(nudge)
            md = o.modifiers.new("b", 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.solver = solver; md.object = c; md.material_mode = 'TRANSFER' if solver == 'EXACT' else 'INDEX'
            if own: md.use_self = True
            bpy.context.view_layer.update(); new = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.remove(md)
            if solver == 'FAST' and mats[c.data.materials[0].name].name not in [m.name for m in new.materials if m]: new.materials.append(c.data.materials[0])
            off = abs(was - seen(new, n) - cap) / cap if cap else 0; v = volume(new)
            if v < 0 or v > full + 1e-5: off += 5.0 # the solver now and then adds the cutter instead of taking it away
            if area(new) < whole * 0.70 and thick: off += 5.0 # the cut swallowed the bodywork
            if best is None or off < best[0]: best = (off, new, solver)
            if off < 0.10: break
        if best[0] >= 0.20: print("WARN cut", outer, "off by %.2f of %.3f" % (best[0], cap), best[2])
        o.data = best[1]
    me2 = o.data; bpy.data.objects.remove(o)
    for c in cuts: bpy.data.objects.remove(c)
    bm = bmesh.new(); bm.from_mesh(me2); bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    if drop:
        bm.normal_update(); names = [m.name for m in me2.materials]; dp = {v: skin.tree.find_nearest(v.co)[3] for v in bm.verts}
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if drop(f, names[f.material_index], [dp[v] for v in f.verts])], context='FACES')
    if flip: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me2); bm.free()
    for p in me2.polygons: p.use_smooth = True
    me2.set_sharp_from_angle(angle=radians(35)); names = [m.name for m in me2.materials]; nor = [None] * len(me2.loops); keep = [n.vector.copy() for n in me2.corner_normals]
    for p in me2.polygons:
        o1 = names[p.material_index] == outer
        for li in p.loop_indices:
            nor[li] = keep[li]
            if not o1: continue
            c = me2.vertices[me2.loops[li].vertex_index].co; q, n, i, d = skin.tree.find_nearest(c)
            if d < 0.002 and n.dot(p.normal) > 0.6: nor[li] = skin.normal(q, i)
    me2.normals_split_custom_set(nor); ob = bpy.data.objects.new("body", me2); bpy.context.scene.collection.objects.link(ob); ob["keep"] = 1; parts.setdefault(part, []).append(ob); return ob

def line(view, pts, w=0.006, m="under", mirror=True, off=0.0012, closed=False, part="hull"):
    """A shut line: a thin dark ribbon lying on the surface."""
    P = [Vector(p[:2]) for p in pts]; path = []
    if closed: P = fillet(pts, 0.03); path = dense(P, 0.02) + [P[0]]
    else:
        for a, b in zip(P, P[1:]): n = max(1, math.ceil((b - a).length / 0.02)); path += [a + (b - a) * k / n for k in range(n)]
        path.append(P[-1])
    bm = bmesh.new(); rows = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]); t = t.normalized() if t.length else Vector((1, 0)); s = Vector((-t.y, t.x)) * w / 2
        rows.append([bm.verts.new(q[0] + q[1] * off) for q in (view.hit(*(p + s)), view.hit(*(p - s)))])
    for A, B in zip(rows, rows[1:]):
        if (A[0].co - B[0].co).length < 0.05 and max((A[0].co - A[1].co).length, (B[0].co - B[1].co).length) < w * 2.5: bm.faces.new((A[0], A[1], B[1], B[0])) # not where the line jumps over an edge
    bm.normal_update(); q = sum((f.normal.dot(view.n) for f in bm.faces), 0.0)
    if q < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    for s in ((1, -1) if mirror else (1,)):
        t = bm.copy()
        if s < 0:
            for v in t.verts: v.co.x *= -1
            bmesh.ops.reverse_faces(t, faces=t.faces)
        me = bpy.data.meshes.new("line"); t.to_mesh(me); t.free(); put(me, m, part)
    bm.free()

def lay(view, outline, holes=(), t=0.008, off=0.0, m="plastic", part="hull", r=0.03, mirror=True, bev=0.003, step=0.06, seg=2):
    """A plate that follows the surface."""
    us = [p[0] for p in outline]; vs = [p[1] for p in outline]; g = lambda a, b: [a + (b - a) * k / max(1, math.ceil((b - a) / step)) for k in range(1, max(1, math.ceil((b - a) / step)))]
    return plate(outline, holes, t=t, bev=min(bev, t * 0.45), f=view.at(off), cuts=[('u', g(min(us), max(us))), ('v', g(min(vs), max(vs)))], m=m, part=part, r=r, mirror=mirror, seg=seg)

def grow(q, k):
    """Moves an outline outwards by k."""
    n = len(q); P = [Vector(p[:2]) for p in q]; ar = sum(P[i - 1].x * P[i].y - P[i].x * P[i - 1].y for i in range(n)); s = 1 if ar > 0 else -1; out = []
    for i in range(n):
        a = (P[i] - P[i - 1]).normalized(); b = (P[(i + 1) % n] - P[i]).normalized(); na = Vector((a.y, -a.x)) * s; nb = Vector((b.y, -b.x)) * s; d = na + nb; l = d.length_squared
        out.append(tuple(P[i] + d * (2 * k / max(l, 1.0)) / 1.0 * (1.0 if l > 0 else 0)) + ((q[i][2],) if len(q[i]) > 2 else ()))
    return out
