"""Trees, bushes, reeds and rocks for the game, with their leaf pictures and flat far-away versions.
blender -b --factory-startup -P trees.py -- <out folder> <bark colour picture>"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix, Euler, noise
out, bark = sys.argv[sys.argv.index("--") + 1:][:2]; pi = math.pi; R = random.Random(4)
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.engine = "CYCLES"; S.cycles.device = "CPU"; S.cycles.samples = 16; S.cycles.use_denoising = False; S.render.film_transparent = True; S.render.threads_mode = "FIXED"; S.render.threads = 6
S.render.image_settings.file_format = "PNG"; S.render.image_settings.color_mode = "RGBA"; S.view_settings.view_transform = "Standard"
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.type = "ORTHO"; S.collection.objects.link(cam); S.camera = cam
VC = {} # mesh name -> colours
def mesh(name, V, F, C, UV=None, mats=None, idx=None, N=None):
    me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); c = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, q in enumerate(C): c.data[i].color = (*q, 1)
    if UV:
        u = me.uv_layers.new(name="UVMap")
        for l in me.loops: u.data[l.index].uv = UV[l.vertex_index]
    for m in mats or []: me.materials.append(m)
    if idx:
        for p, i in zip(me.polygons, idx): p.material_index = i
    for p in me.polygons: p.use_smooth = True
    if N: me.normals_split_custom_set_from_vertices(N)
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o); return o
def emit(name, tex=None, normal=False, two=True):
    """Flat material for taking pictures: colour times shade, or the direction the surface faces."""
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); L = t.links.new; o = t.nodes.new("ShaderNodeOutputMaterial"); e = t.nodes.new("ShaderNodeEmission")
    if normal:
        g = t.nodes.new("ShaderNodeNewGeometry"); x = t.nodes.new("ShaderNodeVectorTransform"); x.vector_type = "NORMAL"; x.convert_from = "WORLD"; x.convert_to = "CAMERA"; a = t.nodes.new("ShaderNodeVectorMath"); a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = (.5, .5, -.5); a.inputs[2].default_value = (.5, .5, .5); L(g.outputs["Normal"], x.inputs[0]); L(x.outputs[0], a.inputs[0]); L(a.outputs[0], e.inputs[0])
    else:
        v = t.nodes.new("ShaderNodeVertexColor"); v.layer_name = "Col"; ao = t.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .35 if tex else .06; r = t.nodes.new("ShaderNodeMapRange"); r.inputs[3].default_value = .30; L(ao.outputs["AO"], r.inputs[0]); L(r.outputs[0], e.inputs[1])
        if tex: i = t.nodes.new("ShaderNodeTexImage"); i.image = tex; mx = t.nodes.new("ShaderNodeVectorMath"); mx.operation = "MULTIPLY"; L(i.outputs[0], mx.inputs[0]); L(v.outputs[0], mx.inputs[1]); L(mx.outputs[0], e.inputs[0])
        else: L(v.outputs[0], e.inputs[0])
    if tex:
        i = t.nodes.new("ShaderNodeTexImage"); i.image = tex; g2 = t.nodes.new("ShaderNodeMath"); g2.operation = "GREATER_THAN"; g2.inputs[1].default_value = .45; tr = t.nodes.new("ShaderNodeBsdfTransparent"); mi = t.nodes.new("ShaderNodeMixShader"); L(i.outputs[1], g2.inputs[0]); L(g2.outputs[0], mi.inputs[0]); L(tr.outputs[0], mi.inputs[1]); L(e.outputs[0], mi.inputs[2]); L(mi.outputs[0], o.inputs[0])
    else: L(e.outputs[0], o.inputs[0])
    return m
def shoot(o, name, eye, look, scale, w, h, mats):
    for q in S.collection.objects: q.hide_render = q is not o and q is not cam
    cam.location = eye; cam.rotation_euler = (Vector(look) - Vector(eye)).to_track_quat("-Z", "Y").to_euler(); cam.data.ortho_scale = scale; S.render.resolution_x = w; S.render.resolution_y = h; keep = list(o.data.materials)
    for kind in ("col", "nor"):
        S.view_settings.view_transform = "Standard" if kind == "col" else "Raw"; S.cycles.samples = 16 if kind == "col" else 6
        for i in range(len(keep)): o.data.materials[i] = mats[kind][i]
        S.render.filepath = f"{out}/{name}_{kind}.png"; bpy.ops.render.render(write_still=True)
    for i, m in enumerate(keep): o.data.materials[i] = m
# ---------------------------------------------------------------- pictures of twigs
def leaf(V, F, C, at, d, up, l, w, c, fold=.25):
    d = d.normalized(); s = d.cross(up).normalized(); u = s.cross(d); n = len(V)
    prof = [(0, 0), (.18, .55), (.42, 1), (.70, .72), (1, 0)]; mid = []
    for t, k in prof: p = at + d * l * t - u * l * .25 * t * t; V += [p - s * w * k / 2 + u * w * fold * k * .5, p, p + s * w * k / 2 + u * w * fold * k * .5]; C += [c, tuple(q * .72 for q in c), c]
    for i in range(4): a = n + i * 3; F += [(a, a + 1, a + 4, a + 3), (a + 1, a + 2, a + 5, a + 4)]
def stick(V, F, C, a, b, r0, r1, c, n=5):
    d = (b - a).normalized(); s = d.orthogonal().normalized(); t = d.cross(s); k = len(V)
    for p, r in ((a, r0), (b, r1)):
        for i in range(n): q = 2 * pi * i / n; V.append(p + (s * math.cos(q) + t * math.sin(q)) * r); C.append(c)
    for i in range(n): j = (i + 1) % n; F.append((k + i, k + j, k + n + j, k + n + i))
def rnd(a, b): return R.uniform(a, b)
col0, nor0 = emit("col0"), emit("nor0", normal=True)
V, F, C = [], [], []; brown = (.10, .070, .045) # broad leaves on a spray of twigs
for i in range(17):
    a = 2 * pi * i / 17 + rnd(-.15, .15); L = rnd(.26, .43); tip = Vector((math.cos(a) * L, math.sin(a) * L, rnd(-.05, .12))); stick(V, F, C, Vector((0, 0, 0)), tip, .004, .002, brown)
    for j in range(13):
        t = rnd(.25, 1.0); p = tip * t; da = a + rnd(-1.25, 1.25); g = rnd(.55, 1.15); yel = rnd(0, .35); leaf(V, F, C, p + Vector((0, 0, rnd(-.02, .06))), Vector((math.cos(da), math.sin(da), rnd(-.2, .5))), Vector((rnd(-.5, .5), rnd(-.5, .5), 1)), rnd(.085, .13), rnd(.050, .072), (.115 * g + .06 * yel, .195 * g + .03 * yel, .045 * g))
o = mesh("leafpic", V, F, C, mats=[col0]); shoot(o, "leaf", (0, 0, 3), (0, 0, 0), 1.0, 1024, 1024, {"col": [col0], "nor": [nor0]}); bpy.data.objects.remove(o)
V, F, C = [], [], [] # a fir branch: stem along +Y, side twigs covered in needles
def needles(a, b, n, l, g):
    d = (b - a).normalized()
    for i in range(n):
        t = i / n; p = a.lerp(b, t); q = i * 2.4; s = d.orthogonal().normalized(); s = Matrix.Rotation(q, 3, d) @ s; s.z = abs(s.z) * .6 + .1; k = (d * .55 + s).normalized(); e = p + k * l * rnd(.75, 1.1); w = d.cross(k).normalized() * .0026; c0 = rnd(.7, 1.2) * g; c = (.050 * c0, .098 * c0, .038 * c0); m = len(V); V.extend([p - w, p + w, e + w * .3, e - w * .3]); C.extend([c] * 4); F.append((m, m + 1, m + 2, m + 3))
stem = [Vector((0, -.48, 0)), Vector((.01, .0, .02)), Vector((0, .47, .0))]
for a, b in zip(stem, stem[1:]): stick(V, F, C, a, b, .011, .006, brown); needles(a, b, 110, .034, 1)
for i in range(15):
    t = i / 14; y = -.40 + .82 * t; L = (.40 * (1 - t) ** .8 + .05) * rnd(.85, 1.1) * min(1, .55 + t * 3)
    for s in (-1, 1):
        a = Vector((0, y, 0)); b = Vector((s * L * .86, y + L * .50, rnd(-.03, .03))); stick(V, F, C, a, b, .005, .002, brown, 4); needles(a, b, int(300 * L) + 12, .027, rnd(.8, 1.2))
        for j in range(int(L * 13)): u = rnd(.25, .85); p = a.lerp(b, u); q = p + Vector((s * rnd(.03, .07), rnd(.06, .12), rnd(-.02, .02))) * (1 if L > .15 else .5); needles(p, q, 22, .024, rnd(.85, 1.3))
o = mesh("needlepic", V, F, C, mats=[col0]); shoot(o, "needle", (0, 0, 3), (0, 0, 0), 1.0, 1024, 1024, {"col": [col0], "nor": [nor0]}); bpy.data.objects.remove(o)
print("PICTURES", flush=True)
# ---------------------------------------------------------------- the plants themselves (Blender's Z is up; leaves are flat cards)
im = {k: bpy.data.images.load(f"{out}/{k}_col.png") for k in ("leaf", "needle")}; im["bark"] = bpy.data.images.load(bark)
M = {k: bpy.data.materials.new(k) for k in ("bark", "leaf", "needle", "rock", "plain")}
class Plant:
    def __init__(s): s.V, s.F, s.C, s.U, s.N, s.I = [], [], [], [], [], []
    def card(s, at, d, up, w, l, mat, c, centre=None, bend=0.0, root=False):
        """A flat picture growing from at along d. Bent cards have two halves."""
        d = d.normalized(); x = d.cross(up).normalized(); n = x.cross(d); k = len(s.V); seg = 2 if bend else 1; o = at if root else at - d * l / 2
        for i in range(seg + 1):
            t = i / seg; p = o + d * l * t - Vector((0, 0, 1)) * bend * l * t * t
            for e in (-1, 1): q = p + x * w * e / 2; s.V.append(q); s.U.append(((e + 1) / 2, t)); s.C.append(tuple(v * (.72 + .28 * t if root else 1) for v in c)); s.N.append(((q - centre).normalized() * .8 + n * .2 * (1 if n.z > 0 else -1)).normalized() if centre is not None else n)
        for i in range(seg): a = k + i * 2; s.F.append((a, a + 1, a + 3, a + 2)); s.I.append(mat)
    def limb(s, pts, rad, c=(1, 1, 1), n=9, vs=.45, mat=0):
        k = len(s.V); L = 0
        for i, (p, r) in enumerate(zip(pts, rad)):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = d.orthogonal().normalized() if abs(d.z) < .9 else (Vector((1, 0, 0)) - d * d.x).normalized(); b = d.cross(a); L += (p - pts[i - 1]).length if i else 0
            for j in range(n + 1): q = 2 * pi * j / n; v = a * math.cos(q) + b * math.sin(q); s.V.append(p + v * r); s.N.append(v); s.U.append((j / n * max(1, round(rad[0] * 6)), L * vs)); s.C.append(c)
        for i in range(len(pts) - 1):
            for j in range(n): a = k + i * (n + 1) + j; s.F.append((a, a + 1, a + n + 2, a + n + 1)); s.I.append(mat)
    def done(s, name, mats): return mesh(name, s.V, s.F, s.C, s.U, [M[m] for m in mats], s.I, s.N)
def wander(a, d, l, n, j, up=0.0):
    P = [a]; d = d.normalized()
    for i in range(n): d = (d + Vector((rnd(-j, j), rnd(-j, j), rnd(-j, j) + up))).normalized(); P.append(P[-1] + d * l / n)
    return P
made = {}
def fir(name, H, wide, first, step, skip=.10):
    """A spruce: hanging lower branches, uneven lengths, gaps, and a trunk that shows between them."""
    p = Plant(); lx, ly = rnd(-.12, .12), rnd(-.12, .12); r0 = H * .0155
    p.limb([Vector((0, 0, -.4)), Vector((0, 0, .15)), Vector((lx * .3, ly * .3, H * .2)), Vector((lx, ly, H * .5)), Vector((lx * .6, ly * .6, H * .8)), Vector((0, 0, H - .3))], [r0 * 1.35, r0 * .95, r0 * .75, r0 * .5, r0 * .25, .012], (.62, .60, .58))
    for i in range(int(first * 2.2)): # dead stubs under the green
        a = rnd(0, 2 * pi); z = rnd(.8, first); d = Vector((math.cos(a), math.sin(a), rnd(-.3, .1))); p.limb([Vector((0, 0, z)), Vector((0, 0, z)) + d * rnd(.4, 1.1)], [.022, .004], n=4)
    z = first; i = 0; side = rnd(0, 6.28)
    while z < H - .3:
        t = (z - first) / (H - first); L = wide * (min(1, .62 + t * 3.2)) * (1 - t) ** .66 + .20; m = 9 if t < .6 else 7; L *= rnd(.82, 1.12)
        for k in range(m):
            if R.random() < skip * (1.3 - t): continue
            a = i * 1.1 + 2 * pi * k / m + rnd(-.35, .35); l = L * rnd(.62, 1.18) * (1 + .13 * math.cos(a - side)); d = Vector((math.cos(a), math.sin(a), -.42 + .95 * t + rnd(-.12, .12))); g = rnd(.62, 1.12) * (.78 + .3 * t); c = (g * rnd(.92, 1.12), g, g * rnd(.85, 1.0)); at = Vector((lx * min(1, z / H * 2), ly * min(1, z / H * 2), z + rnd(-.12, .12))); cen = Vector((0, 0, z - 1.0))
            p.card(at, d, Vector((0, 0, 1)), l * .66, l * 1.05, 1, c, cen, .18, True)
            s = Vector((-math.sin(a), math.cos(a), 0)); p.card(at, d, (Vector((0, 0, 1)) + s * rnd(1.1, 1.9) * (1 if k % 2 else -1)), l * .62, l * .96, 1, tuple(v * .78 for v in c), cen, .22, True)
        z += (step * .72 + step * .8 * (1 - t)) * rnd(.8, 1.2); i += 1
    p.card(Vector((0, 0, H - .75)), Vector((0, 0, 1)), Vector((0, 1, 0)), .34, 1.0, 1, (1, 1, 1), None, 0, True); p.card(Vector((0, 0, H - .75)), Vector((0, 0, 1)), Vector((1, 0, 0)), .34, 1.0, 1, (1, 1, 1), None, 0, True)
    made[name] = p.done(name, ("bark", "needle"))
def broad(name, H, trunk, crown, blobs, per, leaf, forks, r0, white=False):
    """A broad-leaved tree: branches first, then a clump of leaves round the end of each, with sky between them."""
    p = Plant(); bark = (lambda z: (1, 1, 1)); tr = [Vector((0, 0, -.4)), Vector((0, 0, .15))]; q = tr[-1]; n = 6
    for i in range(n): q = q + Vector((rnd(-.11, .11), rnd(-.11, .11), (H * .72 - .15) / n)); tr.append(q)
    rad = [r0 * 1.5, r0 * 1.05] + [r0 * (1 - .13 * (i + 1)) for i in range(n)]; p.limb(tr, rad, n=10); ends = [(tr[-1] + Vector((0, 0, H * .10)), 1.0)]
    for k in range(forks):
        i = 1 + min(n, int(1 + (trunk * n) + k / forks * n * (1 - trunk))); a = k * 2.4 + rnd(-.35, .35); u = k / forks; L = crown * rnd(.75, 1.1) * (math.sin(pi * (.24 + .66 * u)) ** .8); P = wander(tr[i], Vector((math.cos(a), math.sin(a), rnd(.25, .55) + u * .9)), L, 4, .20, .05); f = r0 * (.42 - .2 * u); p.limb(P, [f, f * .8, f * .55, f * .3, .01], n=6); ends.append((P[4], 1.0)); ends.append((P[2] + Vector((rnd(-.6, .6), rnd(-.6, .6), rnd(.2, .7))), .75))
        for q in (2, 3): e = wander(P[q], Vector((rnd(-1, 1), rnd(-1, 1), rnd(.1, .8))), L * .38, 2, .3); p.limb(e, [f * .4, f * .25, .008], n=4); ends.append((e[-1], .72))
    ends = ends[:blobs]; cen = Vector((0, 0, H * .55)); lo = min(c.z for c, _ in ends); hi = max(c.z for c, _ in ends)
    for c, s in ends:
        r = crown * .30 * s * rnd(.8, 1.2); tone = rnd(.78, 1.12)
        for j in range(int(per * s)):
            v = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1) + .2)).normalized(); at = c + Vector((v.x, v.y, v.z * .66)) * r * rnd(.35, 1.05); sun = .60 + .50 * max(0, min(1, (at.z - lo) / (hi - lo + .1))); g = tone * rnd(.78, 1.12) * sun * (.8 if v.z < -.3 else 1); e = Vector((rnd(-1, 1), rnd(-1, 1), rnd(-1, 1))); w = leaf * rnd(.7, 1.2)
            nn = (at - c).normalized() * .55 + (at - cen).normalized(); p.card(at, (v.cross(e)).normalized() + v * rnd(-.4, .4) + (Vector((0, 0, -.7)) if white else Vector((0, 0, 0))), v + e * .6, w, w, 1, (g * rnd(.92, 1.15), g, g * .78), at - nn)
    made[name] = p.done(name, ("bark", "leaf"))
fir("pine", 14.5, 2.75, 1.1, .34) # 0
broad("oak", 12.6, .26, 4.7, 60, 17, .92, 14, .28) # 1
p = Plant() # 2 bush
for k in range(6): a = k * 1.05; p.limb(wander(Vector((0, 0, -.05)), Vector((math.cos(a), math.sin(a), 1.4)), .8, 3, .2), [.03, .022, .015, .006], n=5)
for j in range(46): v = Vector((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, 1)) * .9)).normalized(); q = Vector((v.x * .72, v.y * .72, .22 + v.z * .78)) * rnd(.7, 1.05); g = rnd(.65, 1.1) * (.6 + q.z * .45); p.card(q, v.cross(Vector((rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)))), v + Vector((rnd(-.6, .6), rnd(-.6, .6), .3)), rnd(.5, .8), rnd(.5, .8), 1, (g, g * .98, g * .8), Vector((0, 0, 0)))
made["bush"] = p.done("bush", ("bark", "leaf"))
def rock(name, size, seed, sub=4, rough=.32, z0=0.0, col=(1, 1, 1)):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); off = Vector((seed * 7.1, seed * 3.3, 0)); planes = [(Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized(), rnd(.62, .86)) for _ in range(11)]
    for v in bm.verts:
        n = v.co.normalized(); c = n * (1 + rough * noise.fractal(n * 1.3 + off, .9, 2.1, 4))
        for d, h in planes:
            e = c.dot(d) - h
            if e > 0: c -= d * e * .82
        c += n * .035 * noise.fractal(n * 6 + off, .8, 2.0, 3); v.co = Vector((c.x * size[0], c.y * size[1], c.z * size[2] + z0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(me.vertices): k = .75 + .25 * max(0, min(1, (v.co.z - z0 + size[2]) / (2 * size[2]))); a.data[i].color = (*(q * k for q in col), 1)
    me.materials.append(M["rock"]); [setattr(q, "use_smooth", True) for q in me.polygons]; me.uv_layers.new(name="UVMap"); o = bpy.data.objects.new(name, me); S.collection.objects.link(o); made[name] = o
rock("rock", (1.05, .85, .72), 3, z0=.42) # 3
p = Plant() # 4 dead tree
T = wander(Vector((0, 0, -.2)), Vector((0, 0, 1)), 5.2, 7, .07, .05); p.limb(T, [.26, .20, .17, .14, .11, .08, .05, .015], (.80, .78, .75))
for k in range(13):
    i = 2 + k % 5; a = k * 2.4; b = wander(T[i], Vector((math.cos(a), math.sin(a), rnd(.2, .8))), rnd(.8, 1.7) * (1.25 - i * .11), 4, .28); p.limb(b, [.055, .042, .03, .018, .005], (.80, .78, .75), 5)
    for q in (2, 3): p.limb(wander(b[q], Vector((rnd(-1, 1), rnd(-1, 1), rnd(0, 1))), .5, 2, .3), [.018, .011, .003], (.80, .78, .75), 4)
made["dead"] = p.done("dead", ("bark",))
p = Plant() # 5 reeds: thin bent blades
for j in range(46):
    a = rnd(0, 2 * pi); r = rnd(0, .55) ; at = Vector((math.cos(a) * r, math.sin(a) * r, -.1)); h = rnd(.9, 1.8); d = Vector((math.cos(a) * .22, math.sin(a) * .22, 1)).normalized(); s = Vector((-math.sin(a + rnd(-1, 1)), math.cos(a), 0)).normalized(); k = len(p.V); g = rnd(.75, 1.2)
    for i in range(4):
        t = i / 3; q = at + d * h * t + Vector((math.cos(a), math.sin(a), -.4)) * .38 * t * t * h; w = .016 * (1 - t * .9); c = tuple(v * g * (.45 + .55 * t) for v in (.30, .30, .115)); p.V += [q - s * w, q + s * w]; p.U += [(0, t), (1, t)]; p.C += [c, c]; p.N += [Vector((d.x * .3, d.y * .3, 1)).normalized()] * 2
    for i in range(3): b = k + i * 2; p.F.append((b, b + 1, b + 3, b + 2)); p.I.append(0)
made["reeds"] = p.done("reeds", ("plain",))
rock("spire", (1.25, 1.05, 2.9), 8, 4, .34, 2.1, (1.25, .86, .60)) # 6
p = Plant() # 7 heather
for j in range(150):
    a = rnd(0, 2 * pi); r = rnd(0, .6) ** .8 * .62; at = Vector((math.cos(a) * r, math.sin(a) * r, -.03)); h = rnd(.22, .46) * (1.1 - r * .6); lean = rnd(.1, .5); d = Vector((math.cos(a) * lean, math.sin(a) * lean, 1)).normalized(); s = d.cross(Vector((rnd(-1, 1), rnd(-1, 1), .1))).normalized(); k = len(p.V); g = rnd(.7, 1.25)
    for t, w, c in ((0, .004, (.045, .050, .022)), (.45, .012, (.085, .095, .040)), (.60, .017, (.27, .115, .25)), (1, .004, (.38, .18, .36))): q = at + d * h * t; p.V += [q - s * w, q + s * w]; p.U += [(0, t), (1, t)]; p.C += [tuple(v * g for v in c)] * 2; p.N += [Vector((d.x, d.y, .9)).normalized()] * 2
    for i in range(3): b = k + i * 2; p.F.append((b, b + 1, b + 3, b + 2)); p.I.append(0)
made["heather"] = p.done("heather", ("plain",))
fir("tallfir", 18.5, 2.35, 5.2, .36, .16) # 8: grown in a wood, bare below
broad("birch", 13.0, .24, 2.5, 70, 11, .68, 17, .11, True) # 9
p = Plant() # 10 ferns
for k in range(11): a = k * 2 * pi / 11 + rnd(-.25, .25); l = rnd(.62, .95); g = rnd(.75, 1.2); p.card(Vector((math.cos(a) * .04, math.sin(a) * .04, 0)), Vector((math.cos(a), math.sin(a), rnd(1.0, 1.7))), Vector((0, 0, 1)), l * .46, l, 0, (g, g, g * .8), Vector((0, 0, -.6)), .38, True)
made["fern"] = p.done("fern", ("needle",))
p = Plant(); z = .15; i = 0 # 11 a young fir
while z < 1.75:
    t = z / 1.75
    for k in range(5): a = i * 1.1 + 2 * pi * k / 5 + rnd(-.3, .3); l = (.62 * (1 - t) + .13) * rnd(.75, 1.2); g = rnd(.85, 1.2); p.card(Vector((0, 0, z)), Vector((math.cos(a), math.sin(a), -.05 + .9 * t)), Vector((0, 0, 1)), l * .7, l * 1.1, 0, (g, g, g * .9), Vector((0, 0, z - .5)), .10, True)
    z += .21; i += 1
p.card(Vector((0, 0, 1.55)), Vector((0, 0, 1)), Vector((0, 1, 0)), .2, .5, 0, (1, 1, 1), None, 0, True); made["sapling"] = p.done("sapling", ("needle",))
for k, o in made.items(): print("PLANT", k, sum(len(q.vertices) - 2 for q in o.data.polygons), [round(v, 2) for v in o.dimensions])
bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in made.values()]
bpy.ops.export_scene.gltf(filepath=f"{out}/plants.glb", use_selection=True, export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT")
# ---------------------------------------------------------------- flat pictures for far away
for k, tex, sc, w in (("pine", "needle", 14.8, 512), ("oak", "leaf", 13.4, 1024), ("tallfir", "needle", 18.8, 512), ("birch", "leaf", 14.0, 512)):
    for i in range(2):
        a = i * pi / 2 + .3; mats = {"col": [emit("a", im["bark"]), emit("b", im[tex])], "nor": [emit("c", None, True), emit("d", im[tex], True)]}
        shoot(made[k], f"{k}{i}", (math.cos(a) * 30, math.sin(a) * 30, sc / 2 - .05), (0, 0, sc / 2 - .05), sc, w, 1024, mats)
print("DONE trees")
