"""Pictures of the CC0 fir (Poly Haven fir_sapling_medium) for light far-away trees. blender -b -P treecards.py -- <gltf> <out folder>"""
import bpy, sys, math
from mathutils import Vector
src, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 12; s.cycles.use_denoising = False; s.render.film_transparent = True; s.view_settings.view_transform = 'Standard'
try:
    pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'OPTIX'; pr.get_devices(); [setattr(d, "use", True) for d in pr.devices]; s.cycles.device = 'CPU'
except Exception as e: print(e)
obs = [o for o in s.objects if o.type == 'MESH']; roots = {}
for o in obs: roots.setdefault(round(o.matrix_world.translation.x, 1), []).append(o)
print({k: [(o.name, len(o.data.polygons)) for o in v] for k, v in roots.items()})
orig = {}
for m in bpy.data.materials:
    if not m.use_nodes: continue
    nt = m.node_tree; b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if b: orig[m] = (b.inputs["Base Color"].links[0].from_socket if b.inputs["Base Color"].links else None)
def mode(kind):
    for m, src in orig.items():
        nt = m.node_tree; em = nt.nodes.new("ShaderNodeEmission"); o = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
        if kind == "col":
            ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.35; mx = nt.nodes.new("ShaderNodeMath"); mx.operation = 'MULTIPLY_ADD'; mx.inputs[1].default_value = 0.75; mx.inputs[2].default_value = 0.25
            nt.links.new(ao.outputs["AO"], mx.inputs[0]); nt.links.new(mx.outputs[0], em.inputs["Strength"]); nt.links.new(src, em.inputs["Color"])
        else:
            g = nt.nodes.new("ShaderNodeNewGeometry"); a = nt.nodes.new("ShaderNodeVectorMath"); a.operation = 'MULTIPLY_ADD'; a.inputs[1].default_value = (0.5, -0.5, 0.5); a.inputs[2].default_value = (0.5, 0.5, 0.5); nt.links.new(g.outputs["Normal"], a.inputs[0]); nt.links.new(a.outputs[0], em.inputs["Color"])
        nt.links.new(em.outputs[0], o.inputs["Surface"])
c = bpy.data.cameras.new("c"); c.type = 'ORTHO'; co = bpy.data.objects.new("c", c); s.collection.objects.link(co); s.camera = co; co.rotation_euler = (math.pi / 2, 0, 0)
s.render.resolution_x, s.render.resolution_y = 768, 1152; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'
for kind in ("col", "nor"):
    mode(kind); s.view_settings.view_transform = 'Standard' if kind == "col" else 'Raw'
    for i, (k, v) in enumerate(sorted(roots.items())):
        pts = [o.matrix_world @ Vector(q) for o in v for q in o.bound_box]; lo = Vector([min(p[a] for p in pts) for a in range(3)]); hi = Vector([max(p[a] for p in pts) for a in range(3)])
        for o in obs: o.hide_render = o not in v
        h = hi.z; c.ortho_scale = max(h, (hi.x - lo.x) * 1.5) * 1.01; co.location = ((lo.x + hi.x) / 2, lo.y - 5, c.ortho_scale / 2); print("tree", i, "scale", c.ortho_scale, "w", hi.x - lo.x)
        s.render.filepath = f"{out}/fir{i}_{kind}.png"; bpy.ops.render.render(write_still=True)
