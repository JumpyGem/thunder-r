"""Shared modelling tools for Thunder R's Blender scripts. Blender: +Y is forward, +X right, +Z up (becomes -Z forward in Godot)."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler
from math import pi, sin, cos, radians

parts = {}   # part name -> list of objects
mats = {}

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear(); mats.clear()

def mat(name, col=(0.5, 0.5, 0.5), rough=0.5, metal=0.0, glass=False, glow=0.0):
    if name in mats: return mats[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if glass: b.inputs["Alpha"].default_value = 0.25; m.blend_method = 'BLEND'
    if glow: b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = glow
    mats[name] = m; return m

def put(me, m, part, name="x", smooth=35):
    if not me.materials: me.materials.append(mats[m])
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    me.set_sharp_from_angle(angle=radians(smooth))
    parts.setdefault(part, []).append(o); return o

def fillet(pts, r=0.03, seg=5):
    """Rounds a polygon's corners. A point may carry its own radius as a third number."""
    out = []; n = len(pts)
    for i in range(n):
        p = Vector(pts[i][:2]); rr = pts[i][2] if len(pts[i]) > 2 else r
        a = Vector(pts[i - 1][:2]) - p; b = Vector(pts[(i + 1) % n][:2]) - p
        if rr <= 0 or a.length < 1e-6 or b.length < 1e-6: out.append(p); continue
        ang = a.angle(b)
        if ang > pi - 0.02: out.append(p); continue
        d = min(rr / math.tan(ang / 2), a.length * 0.49, b.length * 0.49)
        s = p + a.normalized() * d; e = p + b.normalized() * d
        for k in range(seg + 1):
            t = k / seg; out.append((1 - t) ** 2 * s + 2 * t * (1 - t) * p + t * t * e)
    return out

def arc(cx, cy, r, a0, a1, n=20):
    return [(cx + r * cos(radians(a0 + (a1 - a0) * i / n)), cy + r * sin(radians(a0 + (a1 - a0) * i / n)), 0) for i in range(n + 1)]

def plate(outer, holes=(), t=0.02, bev=0.004, f=None, cuts=(), m="paint", part="hull", r=0.03, seg=2, mirror=False, smooth=35, grid=None):
    """A flat shape with holes, a thickness and rounded edges. f(u, v, w) puts each point in the world."""
    cu = bpy.data.curves.new("c", 'CURVE'); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'
    for ring in [outer, *holes]:
        q = fillet(ring, r); s = cu.splines.new('POLY'); s.points.add(len(q) - 1)
        for i, p in enumerate(q): s.points[i].co = (p[0], p[1], 0, 1)
        s.use_cyclic_u = True
    bev = min(bev, t * 0.49); cu.extrude = t / 2 - bev; cu.bevel_depth = bev; cu.bevel_resolution = seg; cu.offset = -bev
    o = bpy.data.objects.new("c", cu); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); bpy.data.curves.remove(cu)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    for ax, vals in cuts:
        for v in vals:
            no = Vector((1, 0, 0)) if ax == 'u' else Vector((0, 1, 0))
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=no * v, plane_no=no, dist=1e-6)
    # Put every face the right way out while the shape is still flat, then allow for f turning it inside out.
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.normal_update()
    bad = [q for q in bm.faces if abs(q.normal.z) > 0.9 and q.normal.z * q.calc_center_median().z < 0]
    if bad: print("turned", len(bad), "faces"); bmesh.ops.reverse_faces(bm, faces=bad)
    if f:
        c = Vector(outer[0][:2]).to_3d(); o, a, b, d = (Vector(f(*(c + Vector(k) * 0.001))) for k in ((0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1)))
        for v in bm.verts: v.co = Vector(f(*v.co))
        if (a - o).cross(b - o).dot(d - o) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.normal_update()
    bm.to_mesh(me); me.materials.clear(); res = [put(me, m, part, smooth=smooth)]
    if mirror:
        for v in bm.verts: v.co.x *= -1
        bmesh.ops.reverse_faces(bm, faces=bm.faces); m2 = bpy.data.meshes.new("m"); bm.to_mesh(m2); res.append(put(m2, m, part, smooth=smooth))
    bm.free(); return res

def _done(bm, m, part, at, rot, mirror, smooth=35, scale=None):
    mx = Matrix.Translation(at) @ Euler([radians(a) for a in rot]).to_matrix().to_4x4()
    if scale: mx = mx @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.transform(bm, matrix=mx, verts=bm.verts); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("b"); bm.to_mesh(me); put(me, m, part, smooth=smooth)
    if mirror:
        for v in bm.verts: v.co.x *= -1
        bmesh.ops.reverse_faces(bm, faces=bm.faces); me = bpy.data.meshes.new("b"); bm.to_mesh(me); put(me, m, part, smooth=smooth)
    bm.free()

def box(size, at, m="plastic", part="hull", rot=(0, 0, 0), bev=0.008, seg=2, mirror=False, taper=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if taper and v.co.z > 0: v.co.x *= taper[0]; v.co.y *= taper[1]
    b = min(bev, min(size) * 0.45)
    if b > 0: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=seg, profile=0.5, affect='EDGES')
    _done(bm, m, part, at, rot, mirror)

def lathe(prof, at, m="steel", part="hull", axis='x', n=32, mirror=False, smooth=35, rot=(0, 0, 0)):
    """Spins (distance along axis, radius) points round an axis."""
    bm = bmesh.new(); rings = []
    for a, r in prof:
        if r < 1e-5: rings.append([bm.verts.new((a, 0, 0))])
        else: rings.append([bm.verts.new((a, r * cos(2 * pi * i / n), r * sin(2 * pi * i / n))) for i in range(n)])
    for A, B in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n; q = [A[i % len(A)], A[j % len(A)], B[j % len(B)], B[i % len(B)]]; q = list(dict.fromkeys(q))
            if len(q) > 2: bm.faces.new(q)
    R = {'x': Matrix.Identity(4), 'y': Matrix.Rotation(pi / 2, 4, 'Z'), 'z': Matrix.Rotation(-pi / 2, 4, 'Y')}[axis]
    bmesh.ops.transform(bm, matrix=R, verts=bm.verts); _done(bm, m, part, at, rot, mirror, smooth)

def rod(a, b, r, m="steel", part="hull", n=12, mirror=False):
    a, b = Vector(a), Vector(b); d = b - a; bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r, depth=d.length)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4(), verts=bm.verts)
    _done(bm, m, part, (0, 0, 0), (0, 0, 0), mirror)

def tube(pts, r, m="steel", part="hull", mirror=False, n=4, bend=0.05, closed=False):
    """A bent pipe through some points."""
    P = [Vector(p) for p in pts]; path = []
    for i, p in enumerate(P):
        if not closed and i in (0, len(P) - 1): path.append(p); continue
        a = P[i - 1] - p; b = P[(i + 1) % len(P)] - p; d = min(bend, a.length * 0.45, b.length * 0.45); s = p + a.normalized() * d; e = p + b.normalized() * d
        for k in range(6): t = k / 5; path.append((1 - t) ** 2 * s + 2 * t * (1 - t) * p + t * t * e)
    cu = bpy.data.curves.new("t", 'CURVE'); cu.dimensions = '3D'; s = cu.splines.new('POLY'); s.points.add(len(path) - 1)
    for i, p in enumerate(path): s.points[i].co = (*p, 1)
    s.use_cyclic_u = closed; cu.bevel_depth = r; cu.bevel_resolution = n; cu.use_fill_caps = True
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(me); _done(bm, m, part, (0, 0, 0), (0, 0, 0), mirror, 60)

def finish(out, origins={}):
    """Joins each part to one object, gives it UVs in metres, and writes the GLB."""
    tri = 0
    for name, obs in parts.items():
        with bpy.context.temp_override(active_object=obs[0], object=obs[0], selected_objects=obs, selected_editable_objects=obs): bpy.ops.object.join()
        o = obs[0]; o.name = name; o.data.name = name; org = Vector(origins.get(name, (0, 0, 0)))
        o.data.transform(Matrix.Translation(-org)); o.location = org
        w = o.modifiers.new("w", 'WEIGHTED_NORMAL'); w.keep_sharp = True
        me = o.data; uv = me.uv_layers.new(name="UVMap") if not me.uv_layers else me.uv_layers[0]
        for p in me.polygons:
            n = p.normal; ax = max(range(3), key=lambda i: abs(n[i]))
            for li in p.loop_indices:
                c = me.vertices[me.loops[li].vertex_index].co + org; uv.data[li].uv = (c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y)
        me.calc_loop_triangles(); tri += len(me.loop_triangles); print(f"{name}: {len(me.loop_triangles)} triangles")
    print("TOTAL", tri)
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_apply=True, export_yup=True, export_tangents=False)

def picture(path, eye, look, lens=50, size=(1600, 900), samples=48):
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = True
    pr = bpy.context.preferences.addons['cycles'].preferences
    try:
        pr.compute_device_type = 'OPTIX'; pr.get_devices(); [setattr(d, "use", True) for d in pr.devices]; s.cycles.device = 'GPU'
    except Exception as e: print("cpu", e)
    if not s.world:
        s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True; nt = s.world.node_tree; sky = nt.nodes.new("ShaderNodeTexSky"); sky.sun_elevation = radians(28); sky.sun_rotation = radians(140); sky.sun_intensity = 0.4; nt.links.new(sky.outputs[0], nt.nodes["Background"].inputs[0]); nt.nodes["Background"].inputs[1].default_value = 0.12
        bpy.ops.mesh.primitive_plane_add(size=60); g = bpy.context.object; g.data.materials.append(mat("floor", (0.12, 0.12, 0.12), 0.7))
    c = bpy.data.cameras.new("c"); c.lens = lens; co = bpy.data.objects.new("c", c); s.collection.objects.link(co); co.location = eye; co.rotation_euler = (Vector(look) - Vector(eye)).to_track_quat('-Z', 'Y').to_euler(); s.camera = co
    s.view_settings.view_transform = 'AgX'; s.render.resolution_x, s.render.resolution_y = size; s.render.filepath = path; s.render.image_settings.file_format = 'JPEG'; bpy.ops.render.render(write_still=True)
