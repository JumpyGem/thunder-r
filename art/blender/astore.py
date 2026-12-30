"""Fits the Astore V12 pack to the game: one surface with the game's own paint, wheels that carry their tyres, and a small extra file for the screens and lettering.
blender -b -P astore.py -- astore-v12.glb astore_v12.glb astore_v12_art.glb"""
import bpy, bmesh, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Matrix, Vector
src, out, art = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
from forge import parts, finish_car
# the pack's materials -> the game's (IDS), and those only this car has (OWN, told apart by vertex alpha 0; see shaders/car.gdshaderinc)
TO = {"Paint": "paint", "BlackPlastic": "plastic", "Shadow": "under", "Carbon": "carbon", "Suede": "seat", "Leather": "leather", "LampHousing": "gloss", "Headlight": "lamp", "LampCover": "lens", "Iron": "steel", "Indicator": "amber", "Grille": "plastic", "TailLight": "red", "TailCover": "glass", "Glass": "glass", "Mirror": "bright", "Rubber": "rubber", "Caliper": "caliper", "RimAccent": "rim", "BrakeDisc": "rim", "DiscBell": "rim", "StartButton": "red", "ShiftLight_Green": "gloss", "ShiftLight_Amber": "gloss", "ShiftLight_Red": "gloss"}
OWN = {"CreamLeather": 0, "RedTrim": 1, "AmbientLight": 2, "Gold": 3, "Rim": 4, "DarkLeather": 5, "BrushedMetal": 6}
ART = ("ClusterScreen", "CentreScreen", "Lettering1", "Lettering2", "Lettering3", "Lettering6", "Lettering7")
CABIN = ("Cabin", "SteeringWheel", "Pedal", "StartCover"); SOFT = ("Suede", "CreamLeather", "DarkLeather", "RedTrim", "AmbientLight")
turn = Matrix.Rotation(math.pi, 4, 'Z'); obs = [o for o in bpy.data.objects if o.type == 'MESH']; hub = {}
for i, n in enumerate(("FL", "FR", "RL", "RR")): hub["w%d" % i] = turn @ bpy.data.objects["Hub_" + n].matrix_world.translation
sw = turn @ bpy.data.objects["SteeringWheel"].matrix_world.translation; arts = []
def islands(bm):
    seen = set(); res = []
    bm.verts.ensure_lookup_table(); near = {}
    for v in bm.verts: near.setdefault(tuple(round(c, 4) for c in v.co), []).append(v)
    for v in bm.verts:
        if v in seen: continue
        st = [v]; seen.add(v); g = []
        while st:
            a = st.pop(); g.append(a)
            for b in [e.other_vert(a) for e in a.link_edges] + near[tuple(round(c, 4) for c in a.co)]:
                if b not in seen: seen.add(b); st.append(b)
        res.append(g)
    return res
def put(me, part, m, inside):
    k = "own%d" % OWN[m] if m in OWN else TO[m]; mt = bpy.data.materials.get(k) or bpy.data.materials.new(k); me.materials.clear(); me.materials.append(mt)
    for p in me.polygons: p.material_index = 0
    o = bpy.data.objects.new(part, me); bpy.context.scene.collection.objects.link(o); o["keep"] = 1
    if inside: o["inside"] = 1
    parts.setdefault(part, []).append(o)
for o in obs:
    m = o.data.materials[0].name; nm = o.name; me = o.data.copy(); mw = turn @ o.matrix_world
    if m in ("TyreLettering", "CaliperText"): continue
    if m == "BrakeDisc": # the holes in the discs are finer than anyone will see
        d = o.modifiers.new("d", 'DECIMATE'); d.ratio = 0.22; me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    me.transform(mw); me.name = nm
    if m in ART: a = bpy.data.objects.new("art", me); bpy.context.scene.collection.objects.link(a); arts.append(a); continue
    w = next(("w%d" % i for i, n in enumerate(("FL", "FR", "RL", "RR")) if n + "_" in nm and nm.startswith(("Hub", "Wheel"))), None)
    ins = nm.startswith(CABIN) or (nm.startswith(("Door", "Roof", "FrontBody", "Chassis")) and m in SOFT) or m == "Mirror"
    if m in ("Glass", "LampCover", "TailCover"): put(me, "glass", m, False)
    elif nm.startswith("SteeringWheel"): me.transform(Matrix.Translation(sw) @ Matrix.Rotation(0.4, 4, 'X') @ Matrix.Translation(-sw)); put(me, "sw", m, True) # the game leans it back again
    elif w and (nm.startswith("Wheel") or m in ("Rim", "RimAccent", "Rubber", "Gold")): put(me, w, m, False)
    elif w: # what sits outside the spokes turns with them, the rest is brakes and suspension
        for spins in (True, False):
            bm = bmesh.new(); bm.from_mesh(me); drop = []
            for g in islands(bm):
                if (min(abs(v.co.x) for v in g) - abs(hub[w].x) > 0.05) != spins: drop += g
            keep_ = len(bm.verts) - len(drop); bmesh.ops.delete(bm, geom=drop, context='VERTS'); q = bpy.data.meshes.new(nm)
            q2 = me.copy(); bm.to_mesh(q2); bm.free()
            if keep_: put(q2, w if spins else "hull", m, False)
    else: put(me, "hull", m, ins)
for o in obs: bpy.data.objects.remove(o)
for o in [o for o in bpy.data.objects if o.type != 'MESH']: bpy.data.objects.remove(o)
# screens and lettering keep their own pictures
for q in bpy.context.selected_objects: q.select_set(False)
with bpy.context.temp_override(active_object=arts[0], object=arts[0], selected_objects=arts, selected_editable_objects=arts): bpy.ops.object.join()
a = arts[0]; a.name = a.data.name = "art"; a.select_set(True); bpy.ops.export_scene.gltf(filepath=art, export_format='GLB', use_selection=True, export_yup=True, export_animations=False); bpy.data.objects.remove(a)
b = [Vector(c) for o in parts["hull"] for c in o.bound_box]; print("SIZE", [round(max(v[i] for v in b) - min(v[i] for v in b), 2) for i in range(3)], "HUBS", {k: tuple(round(c, 3) for c in v) for k, v in hub.items()}, "SW", tuple(round(c, 3) for c in sw))
p = [v.co for o in parts["hull"] if o.data.materials[0].name == "paint" for v in o.data.vertices]
for y in [i * .3 - 2.4 for i in range(17)]:
    q = [v for v in p if abs(v.y - y) < .08]
    if q: print("CUT %.1f half %.2f low %.2f top %.2f" % (y, max(v.x for v in q if v.z < .8), min(v.z for v in q), max(v.z for v in q)))
finish_car(out, {**hub, "sw": sw})
