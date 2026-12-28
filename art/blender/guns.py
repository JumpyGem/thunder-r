"""Turns the Frontline guns into game guns: barrel to -Z, with the magazine, slide and lamp as separate pieces.
blender -b --factory-startup -P guns.py -- <pack guns folder> <out folder> <name | arms> [arms_raw.glb] [picture folder]"""
import bpy, bmesh, sys, math
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index("--") + 1:]
src, out, name = a[:3]; pics = a[4] if len(a) > 4 else ""

def load(path):
    was = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path)
    ms = [o for o in bpy.data.objects if o not in was and o.type == "MESH"]
    for o in bpy.data.objects: o.select_set(o in ms)
    bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.parent = None; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o

def islands(o):
    """Loose pieces as (face numbers, low corner, high corner). Points at the same place count as joined."""
    me = o.data; ids = {}; at = [ids.setdefault((round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5)), len(ids)) for v in me.vertices]; par = list(range(len(ids)))
    def f(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for p in me.polygons:
        r = f(at[p.vertices[0]])
        for v in p.vertices[1:]: par[f(at[v])] = r
    G = {}
    for p in me.polygons: G.setdefault(f(at[p.vertices[0]]), []).append(p.index)
    L = []
    for q in G.values():
        c = [me.vertices[v].co for i in q for v in me.polygons[i].vertices]
        L.append((q, Vector([min(p[i] for p in c) for i in range(3)]), Vector([max(p[i] for p in c) for i in range(3)])))
    return L

def split(o, rule):
    """rule(low, high, centre) gives the piece each part belongs to, or None to leave it out."""
    want = {}
    for q, lo, hi in islands(o):
        k = rule(lo, hi, (lo + hi) / 2)
        for i in q: want[i] = k
    R = {}
    for k in sorted({v for v in want.values() if v}):
        n = o.copy(); n.data = o.data.copy(); n.name = k; bpy.context.collection.objects.link(n)
        bm = bmesh.new(); bm.from_mesh(n.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in range(len(bm.faces)) if want.get(i) != k], context="FACES"); bm.to_mesh(n.data); bm.free(); R[k] = n
    bpy.data.objects.remove(o); return R

def join(a, b):
    bpy.ops.object.select_all(action="DESELECT"); a.select_set(True); b.select_set(True); bpy.context.view_layer.objects.active = a; bpy.ops.object.join(); return a

def plain(verts, faces, col, rough, metal):
    me = bpy.data.meshes.new("x"); me.from_pydata(verts, [], faces); me.uv_layers.new(name="UVMap"); m = bpy.data.materials.get("plain") or bpy.data.materials.new("plain"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    me.materials.append(m); o = bpy.data.objects.new("x", me); bpy.context.collection.objects.link(o); return o

def slab(p0, p1, l0, l1, w):
    """A box from p0 to p1 (x, z), l0 and l1 long, w wide."""
    V = [(p[0] + s * l / 2, y * w / 2, p[1]) for p, l in ((p0, l0), (p1, l1)) for s, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    return plain(V, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], (0.09, 0.09, 0.10), 0.4, 0.8)

def tube(x0, x1, r, z, n=20):
    V = [(x, r * math.cos(i * math.tau / n), z + r * math.sin(i * math.tau / n)) for x in (x0, x1) for i in range(n)]
    return plain(V, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], (0.45, 0.45, 0.46), 0.3, 1.0)

RULE = {
    "ar15": lambda l, h, c: None if l.z > 0.0285 and -0.13 < c.x < 0.19 else ("mag" if 0.03 < c.x < 0.135 and c.z < -0.09 else "body"),
    "ak": lambda l, h, c: "mag" if 0.03 < c.x < 0.16 and c.z < -0.055 else ("slide" if (l.y < -0.0145 and h.y < 0.004 and -0.03 < l.x and h.x < 0.085 and l.z > -0.001 and h.z < 0.022) else "body"),
    "smg_9mm": lambda l, h, c: "mag" if 0.045 < c.x < 0.125 and c.z < -0.07 else "body",
    "pistol_9mm": lambda l, h, c: "mag" if c.z < -0.1 else ("lamp" if c.x > 0.055 and h.z < -0.0245 else ("body" if (l.x > -0.001 and h.x < 0.045 and l.z > 0.001) or c.x > 0.122 else ("slide" if l.z > -0.015 and h.z > -0.0079 and h.z - l.z < 0.035 and not (l.z < -0.0081 and h.z < 0) else "body"))),
    "shotgun_pump": lambda l, h, c: "slide" if 0.15 < c.x < 0.316 and c.z < -0.008 and h.x - l.x < 0.17 else "body",
    "sniper_bolt": lambda l, h, c: "slide" if (-0.13 < c.x < -0.06 and l.y < -0.019 and h.y < 0.01 and h.z < 0.02) or (h.x < -0.112 and l.x > -0.175 and l.z > -0.018 and h.z < 0.020 and h.y - l.y < 0.032) else "body",
}
bpy.ops.wm.read_factory_settings(use_empty=True)
if name == "arms":
    o = load(a[3]); R = split(o, lambda l, h, c: None if (h - l).length < 0.0 else "all"); o = R["all"]; L = islands(o)
    for q, lo, hi in sorted(L, key=lambda t: -len(t[0]))[:16]: print("ARM", len(q), [round(x, 3) for x in lo], [round(x, 3) for x in hi])
    R = split(o, lambda l, h, c: "left" if h.x > 0.12 else ("right" if h.y < 0.05 and h.x > -0.13 and c.z > -0.2 else None)) # sleeves and gloves only
else:
    R = split(load(f"{src}/{name}.glb"), RULE[name])
    if name == "ar15": # a red dot in place of the big scope
        R["body"] = join(R["body"], split(load(f"{src}/smg_9mm.glb"), lambda l, h, c: "dot" if l.z > 0.0285 and -0.02 < c.x < 0.07 else None)["dot"])
    if name == "pistol_9mm":
        R["mag"] = join(R["mag"], slab((-0.063, -0.112), (-0.030, -0.018), 0.032, 0.030, 0.019)); R["body"] = join(R["body"], tube(0.0, 0.125, 0.0062, 0.003))
for m in bpy.data.images:
    if max(m.size) > 2048: m.scale(2048, 2048)
bpy.context.view_layer.update()
for k, o in R.items(): print("PIECE", name, k, len(o.data.polygons), [round(min(v.co[i] for v in o.data.vertices), 3) for i in range(3)], [round(max(v.co[i] for v in o.data.vertices), 3) for i in range(3)])
def picture(f, move):
    for k, o in R.items(): o.location = move.get(k, (0, 0, 0))
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "OBJECT"; sc.display.shading.show_cavity = True; sc.render.film_transparent = False
    for k, o in R.items(): o.color = {"body": (.5, .52, .55, 1), "mag": (.9, .35, .2, 1), "slide": (.2, .6, .95, 1), "lamp": (.95, .8, .2, 1), "left": (.3, .8, .4, 1), "right": (.8, .5, .8, 1)}.get(k, (1, 1, 1, 1))
    P = [o.matrix_world @ v.co for o in R.values() for v in o.data.vertices]; lo = Vector([min(p[i] for p in P) for i in range(3)]); hi = Vector([max(p[i] for p in P) for i in range(3)]); c = (lo + hi) / 2
    cam = bpy.data.objects.get("c") or bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    sc.camera = cam; d = Vector((0.25, -1, 0.25)).normalized(); cam.location = c + d * 4; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); cam.data.type = "ORTHO"; cam.data.ortho_scale = max(hi.x - lo.x, (hi.z - lo.z) * 2) * 1.12
    sc.render.resolution_x = 900; sc.render.resolution_y = 450; sc.render.filepath = f; bpy.ops.render.render(write_still=True)
if pics: picture(f"{pics}/split_{name}.png", {"mag": (0, 0, -0.06), "slide": (-0.045 if name != "sniper_bolt" else -0.075, 0, 0), "lamp": (0.03, 0, -0.02)})
turn = Matrix.Rotation(math.pi / 2, 4, "Z") # +X to +Y, which the game reads as -Z
def save(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.location = (0, 0, 0); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_image_format="JPEG", export_jpeg_quality=88, export_animations=False, export_tangents=True, export_yup=True)
for o in R.values(): o.data.transform(turn)
save(f"{out}/{name}.glb", R.values())
if name != "arms":
    n = load(f"{src}/{name}_low.glb"); n.name = "whole"; n.data.transform(turn); save(f"{out}/{name}_low.glb", [n])
