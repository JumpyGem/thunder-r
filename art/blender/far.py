"""Light versions of a finished vehicle, for further away and for its shadow. Reads the detailed GLB, so nothing needs to be baked again.
blender -b -P far.py -- in.glb out.glb"""
import bpy, sys, math, time
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
src, out = sys.argv[sys.argv.index("--") + 1:][:2]
# triangles wanted at each step: outside, inside, glass, each wheel, anything else
WANT = [dict(hull=17000, inside=2500, glass=1600, wheel=1300, other=1800), dict(hull=3600, inside=0, glass=450, wheel=650, other=1100)]
CRUMB = [0.035, 0.09]     # loose pieces smaller than this are left out
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src, merge_vertices=False)
t0 = time.time(); made = []; total = [0, 0]

CAR = '/cars/' in src.replace('\\', '/'); SPAN = max(max((o.matrix_world @ Vector(q))[1] for q in o.bound_box) - min((o.matrix_world @ Vector(q))[1] for q in o.bound_box) for o in bpy.context.scene.objects if o.type == 'MESH')
def arrays(me):
    me.calc_loop_triangles(); n = len(me.loop_triangles); v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v); t = np.empty(n * 3, np.int64); me.loop_triangles.foreach_get("vertices", t); l = np.empty(n * 3, np.int64); me.loop_triangles.foreach_get("loops", l)
    c = me.color_attributes[0]; per = np.empty(len(c.data) * 4); c.data.foreach_get("color", per); per = per.reshape(-1, 4); nr = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get("vector", nr)
    return v.reshape(-1, 3), t.reshape(-1, 3), (per[l] if c.domain == 'CORNER' else per[t.ravel()]).reshape(-1, 3, 4), nr.reshape(-1, 3)[l].reshape(-1, 3, 3)

def weld(v, t):
    k = np.round(v / 0.0004).astype(np.int64); _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); return v[first], inv.ravel()[t]

def islands(n, t):
    p = np.arange(n)
    while True:     # everything joined to a corner takes the lowest number among its neighbours
        q = p.copy(); m = p[t].min(axis=1)
        for i in range(3): np.minimum.at(q, t[:, i], m)
        q = q[q]
        if (q == p).all(): return p
        p = q

def slim(v, t, want, ids, guard):
    if len(t) == 0 or want == 0: return None
    me = bpy.data.meshes.new("x"); me.from_pydata(v.tolist(), [], t.tolist()); me.update(); o = bpy.data.objects.new("x", me); bpy.context.scene.collection.objects.link(o)
    if len(me.polygons) > want:
      d = o.modifiers.new("d", 'DECIMATE'); d.ratio = want / len(me.polygons); d.use_collapse_triangulate = True
      if guard:
        lo = np.full(len(v), 99.0); hi = np.zeros(len(v))
        for i in range(3): np.minimum.at(lo, t[:, i], ids); np.maximum.at(hi, t[:, i], ids)
        edge = np.nonzero(hi > lo + 0.5)[0]; g = o.vertex_groups.new(name="edge"); g.add(edge.tolist(), 1.0, 'REPLACE')   # where two materials meet, the outline matters most
        d.vertex_group = "edge"; d.invert_vertex_group = True; d.vertex_group_factor = 6.0
      got = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    else: got = me.copy()
    bpy.data.objects.remove(o); return got

for o in [x for x in bpy.context.scene.objects if x.type == 'MESH']:
    v, t, c, n = arrays(o.data); nm = o.name; w, wt = weld(v, t); ok = (wt[:, 0] != wt[:, 1]) & (wt[:, 1] != wt[:, 2]) & (wt[:, 0] != wt[:, 2]); wt, c, n = wt[ok], c[ok], n[ok]
    tree = BVHTree.FromPolygons(w.tolist(), wt.tolist()); isl = islands(len(w), wt)[wt[:, 0]]
    lo = np.full((len(w), 3), 1e9); hi = -lo; f = w[wt]; np.minimum.at(lo, isl, f.min(axis=1)); np.maximum.at(hi, isl, f.max(axis=1)); big = np.linalg.norm(hi - lo, axis=1)[isl]
    ids = np.floor(c[:, 0, 0] * 25.5 + 0.5)
    inside = c[:, :, 2].mean(axis=1) > 0.5
    fn = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]
    for lv in range(2):
        W = dict(WANT[lv]); LONG = CAR and SPAN >= 5.6   # buses and trucks: rows of thin window frames, which tear first
        if LONG:
            for part, k in (("hull", [3.6, 5.0]), ("glass", [5.0, 5.0]), ("inside", [2.6, 1.0])): W[part] = int(W[part] * k[lv])
        keep = big > CRUMB[lv]; bits = []; G = lv == 0 or LONG or nm != 'hull'; count = np.bincount(isl, minlength=len(w))[isl]; plain = keep & (count <= [130, 12][lv]) & (big > [0.05, 0.3][lv]) & ~(inside & (lv == 1))   # plates, signs, slats: already simple, so they stay as they are
        many = nm[0] == "k" and nm[1:].isdigit()   # the road wheels of a tank: there are a lot of them
        if many or nm == "tracks": plain[:] = False; keep[:] = True
        if plain.sum() > [9000, 1200][lv]: plain &= big > [0.25, 0.6][lv]
        keep &= ~plain
        if nm == "hull": bits = [slim(w, wt[keep & ~inside], W["hull"], ids[keep & ~inside], G), slim(w, wt[keep & inside], W["inside"], ids[keep & inside], G)]
        elif nm[0] == "w" and nm[1:].isdigit() and (keep & (ids == 2)).sum() > 1500:   # a finely made wheel: the tyre gets a share of its own, or the brakes and spokes use it all up
            tyre = keep & (ids == 2) & (c[:, 0, 3] > 0.5); rest = keep & ~tyre; bits = [slim(w, wt[tyre], [1100, 560][lv], ids[tyre], False), slim(w, wt[rest], [1300, 480][lv], ids[rest], True)]
        else: k2 = keep if keep.any() else np.ones(len(wt), bool); bits = [slim(w, wt[k2], W["glass"] if nm == "glass" else W["wheel"] if nm[0] == "w" and nm[1:].isdigit() else [350, 80][lv] if many else [6000, 900][lv] if nm == "tracks" else W["other"], ids[k2], G)]
        V, T, C, N = [], [], [], []; base = 0
        for i in np.nonzero(plain)[0]:
            g = fn[i]; V.extend(w[wt[i]] + n[i] * [0.006, 0.02][lv]); T.append([base, base + 1, base + 2]); base += 3
            for j in range(3): e = n[i, j]; col = c[i, j].copy(); col[0] = c[i, 0, 0]; C.append(col); N.append(e if e @ g > 0.2 else g)
        for me in bits:
            if me is None: continue
            me.calc_loop_triangles(); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); tr = np.empty(len(me.loop_triangles) * 3, np.int64); me.loop_triangles.foreach_get("vertices", tr); tr = tr.reshape(-1, 3)
            for a in tr:
                p = co[a]; mid = p.mean(axis=0); g = np.cross(p[1] - p[0], p[2] - p[0]); L = np.linalg.norm(g)
                if L < 1e-9: continue
                g /= L; votes = {}
                for s in (mid, mid * .4 + p[0] * .6, mid * .4 + p[1] * .6, mid * .4 + p[2] * .6): # the nearest old faces that look the same way say what this one is made of
                    best = None
                    for hit in tree.find_nearest_range(s, 0.03)[:40]:
                        if fn[hit[2]] @ g > 0.3 and (best is None or hit[3] < best[3]): best = hit
                    if best is None: best = tree.find_nearest(s)
                    votes.setdefault(ids[best[2]], []).append(best[2])
                best = max(votes.values(), key=len); col = c[best[0]].mean(axis=0); col[0] = c[best[0]][0, 0]
                for q in p:
                    h = tree.find_nearest(q * 0.94 + mid * 0.06); e = n[h[2]].mean(axis=0); e /= max(np.linalg.norm(e), 1e-9)
                    N.append(e if e @ g > 0.45 else g)
                    C.append(col)
                V.extend(p); T.append([base, base + 1, base + 2]); base += 3
        me = bpy.data.meshes.new(f"{nm}_{lv + 1}"); V = np.array(V); k = np.concatenate([np.round(V, 5), np.round(np.array(N), 2), np.round(np.array(C), 3)], axis=1)
        _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); tri = inv.reshape(-1, 3); good = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2]); tri = tri[good]
        me.from_pydata(V[first].tolist(), [], tri.tolist()); NN = np.array(N)[first]; a = me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT'); a.data.foreach_set("color", np.array(C)[first].ravel()); me.color_attributes.active_color = a; me.color_attributes.render_color_index = 0
        me.shade_smooth(); me.normals_split_custom_set_from_vertices((NN / np.linalg.norm(NN, axis=1)[:, None]).tolist())
        q = bpy.data.objects.new(f"{nm}_{lv + 1}", me); q.matrix_world = o.matrix_world; made.append(q); total[lv] += len(tri)
for o in list(bpy.context.scene.objects): bpy.data.objects.remove(o)
for o in made: bpy.context.scene.collection.objects.link(o)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True, export_tangents=False, export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_materials='NONE')
print("DONE", src.replace("\\", "/").split("/")[-1], total, "%.0fs" % (time.time() - t0))
