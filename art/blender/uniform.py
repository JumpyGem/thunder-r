"""Drapes a combat uniform over Blender's CC0 body scan with a real cloth simulation.
blender -b --factory-startup human_base_meshes_bundle.blend -P uniform.py -- <out folder> <jacket|trousers>     Leaves <out>/<piece>.npz (points, triangles)."""
import bpy, bmesh, sys, math, time, numpy as np
from mathutils import Vector
out, piece = sys.argv[-2:]; K = 1.07; t0 = time.time()
src = bpy.data.objects['GEO-body_male_realistic']; sc = bpy.data.scenes.new('t'); bpy.context.window.scene = sc; sc.collection.objects.link(src); src.location = (0, 0, 0)
def level(n):
    src.modifiers[0].levels = n; bpy.context.view_layer.update(); e = src.evaluated_get(bpy.context.evaluated_depsgraph_get()); return bpy.data.meshes.new_from_object(e)
J = {'sh': (.176, .005, 1.365), 'el': (.285, .010, 1.105), 'wr': (.372, -.052, .880), 'hip': (.090, .0, .880), 'kn': (.133, .012, .475), 'an': (.172, .055, .085)}
J = {k: np.array(v) * K for k, v in J.items()}
def seg(p, a, b): d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[:, None] * d, axis=1), t
me = level(1); me.transform(__import__('mathutils').Matrix.Scale(K, 4)); V = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', V); V = V.reshape(-1, 3); Q = np.abs(V * [1, 0, 0]) + V * [0, 1, 1]
du, tu = seg(Q, J['sh'], J['el']); df, tf = seg(Q, J['el'], J['wr']); arm = (np.minimum(du, df) < .075) & (Q[:, 0] > .15 * K) & (Q[:, 0] - .176 * K > (1.365 * K - Q[:, 2]) * .22 - .02); z = V[:, 2] / K
hand = (tf > .985) & (Q[:, 0] > .33 * K); fore = arm & (df < du)
if piece == 'jacket':
    collar = 1.425 + .035 * np.clip((V[:, 1] / K + .06) / .1, 0, 1); keep = (z > .80) & ~hand & (z < collar) & ~((z < 1.0) & (Q[:, 0] > .24 * K) & ~arm)
    keep &= ~((z < 1.0) & (Q[:, 0] > .215 * K) & (tf >= .985))
else: keep = (z > .10) & (z < .985) & ~arm & (Q[:, 0] < .23 * K)
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep[v.index]], context='VERTS')
while True: # one clean piece with tidy edges
    bad = [v for v in bm.verts if len(v.link_faces) < 2]
    if not bad: break
    bmesh.ops.delete(bm, geom=bad, context='VERTS')
seen = set(); best = []
for v in bm.verts:
    if v in seen: continue
    st = [v]; seen.add(v); l = []
    while st:
        x = st.pop(); l.append(x)
        for e in x.link_edges:
            y = e.other_vert(x)
            if y not in seen: seen.add(y); st.append(y)
    if len(l) > len(best): best = l
best = set(best); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in best], context='VERTS')
for _ in range(14 if piece == 'jacket' else 10): bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm.normal_update(); P = np.array([v.co for v in bm.verts]); N = np.array([v.normal for v in bm.verts]); q = np.abs(P * [1, 0, 0]) + P * [0, 1, 1]; h = P[:, 2] / K; edge = np.array([v.is_boundary for v in bm.verts])
du, tu = seg(q, J['sh'], J['el']); df, tf = seg(q, J['el'], J['wr']); on = np.minimum(du, df) < .08; on &= q[:, 0] > .19 * K
if piece == 'jacket': grow = np.where(on, .016 + .006 * (df < du) * tf, .015 + .012 * np.clip((1.12 - h) / .25, 0, 1)); grow = np.where((h > 1.36) & ~on, .008, grow)
else: grow = .010 + .014 * np.clip((.93 - h) / .2, 0, 1) + .010 * np.clip((.42 - h) / .15, 0, 1); grow = np.where(h < .15, .012, grow)
P = P + N * grow[:, None]
for v, p in zip(bm.verts, P): v.co = p
g = bpy.data.meshes.new(piece); bm.to_mesh(g); bm.free(); ob = bpy.data.objects.new(piece, g); sc.collection.objects.link(ob); print('PIECE', piece, len(g.vertices), 'verts')
pin = ob.vertex_groups.new(name='pin'); n = len(P); w = np.zeros(n)
if piece == 'jacket': w[edge & (h > 1.3)] = 1; w[(h > 1.375) & ~on] = .6; w[on & (df < du) & (tf > .955)] = 1
else: w[h > .955] = 1; w[h < .125] = 1
for i in np.nonzero(w)[0]: pin.add([int(i)], float(w[i]), 'REPLACE')
# the cuffs are pushed up the arms and shins while the cloth settles, so that it bunches the way worn clothes do
ob.shape_key_add(name='b'); k = ob.shape_key_add(name='up'); D = P.copy()
if piece == 'jacket': m = on & (df < du); d = (J['el'] - J['wr']) / np.linalg.norm(J['el'] - J['wr']); D[m] += (d * np.stack([np.sign(P[m, 0]), np.ones(m.sum()), np.ones(m.sum())], 1)) * .040 * np.clip((tf[m] - .5) / .5, 0, 1)[:, None]
else: D[:, 2] += .055 * np.clip((.34 - h) / .24, 0, 1); D[:, 2] -= .0
k.data.foreach_set('co', D.ravel()); k.value = 0; k.keyframe_insert('value', frame=4); k.value = 1; k.keyframe_insert('value', frame=30)
bb = bmesh.new(); bb.from_mesh(me); cr = [v for v in bb.verts if abs(v.co.x) < .075 and .72 * K < v.co.z < .92 * K and v.co.y < 0]
for _ in range(60): bmesh.ops.smooth_vert(bb, verts=cr, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bb.to_mesh(me); bb.free()
body = bpy.data.objects.new('body', me); sc.collection.objects.link(body); cm = body.modifiers.new('c', 'COLLISION'); body.collision.thickness_outer = .003; body.collision.cloth_friction = 12
c = ob.modifiers.new('cloth', 'CLOTH'); s = c.settings; s.quality = 7; s.mass = .25; s.tension_stiffness = 18; s.compression_stiffness = 12; s.shear_stiffness = 6; s.bending_stiffness = .12; s.vertex_group_mass = 'pin'; s.shrink_min = -.085 if piece == 'jacket' else -.075; s.air_damping = 3; s.tension_damping = 12; s.compression_damping = 12
c.collision_settings.collision_quality = 3; c.collision_settings.distance_min = .003; c.collision_settings.use_self_collision = True; c.collision_settings.self_distance_min = .003; c.point_cache.frame_end = 45
sc.frame_start = 1; sc.frame_end = 45; src.hide_render = True
for f in range(1, 46): sc.frame_set(f)
print('SIM', round(time.time() - t0, 1), 's'); e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); r = bpy.data.meshes.new_from_object(e); ob.modifiers.clear(); ob.shape_key_clear(); ob.data = r
sm = ob.modifiers.new('s', 'SMOOTH'); sm.factor = .4; sm.iterations = 2; sd = ob.modifiers.new('d', 'SUBSURF'); sd.levels = sd.render_levels = 1
e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); m = e.to_mesh(); m.calc_loop_triangles(); a = np.empty(len(m.vertices) * 3); m.vertices.foreach_get('co', a); t = np.empty(len(m.loop_triangles) * 3, int); m.loop_triangles.foreach_get('vertices', t)
print('OUT', len(m.vertices), len(m.loop_triangles), a.reshape(-1, 3).min(0).round(3), a.reshape(-1, 3).max(0).round(3)); np.savez_compressed(f'{out}/{piece}.npz', v=a.reshape(-1, 3), t=t.reshape(-1, 3))
for f in ob.data.polygons: f.use_smooth = True
sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.show_cavity = True; sc.display.shading.show_shadows = True; sc.render.resolution_x = 700; sc.render.resolution_y = 900; cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = 1.0 if piece == 'jacket' else 1.15; co = bpy.data.objects.new('c', cd); sc.collection.objects.link(co); sc.camera = co
for nm, an in (('front', 0), ('side', 60)):
    q = math.radians(an); co.location = (math.sin(q) * 4, -math.cos(q) * 4, 1.2 if piece == 'jacket' else .55); co.rotation_euler = (math.pi / 2, 0, q); sc.render.filepath = f'{out}/{piece}_{nm}.png'; bpy.ops.render.render(write_still=True)
print('DONE', piece, round(time.time() - t0, 1))
