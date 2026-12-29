class_name Realcar
extends RefCounted
## The realistic cars. Each is one GLB made by art/blender, whose pieces are named like the rest of the game's vehicles: hull, glass, sw, w0-w3.
## Hitboxes, size and handling still come from Carsmith and data.gd, so a car drives the same whatever it looks like.

## eye: where the driver looks from (x is how far left). mud, dust, wear: how much of a life it has had.
const S := {
	"Ridgeback": {"file": "ridgeback", "low": 1.0, "eye": Vector3(0.41, 1.62, 0.0), "back": 0.91, "mud": 0.45, "dust": 0.30, "wear": 0.45, "tone": 0.62, "trim": Color("8b8780")},
}
static var mats := {}
static var scenes := {}

static func has(m: String) -> bool: return S.has(m)

static func paint(m: String, col: Color) -> ShaderMaterial:
	var k := "%s|%s" % [m, col.to_html()]
	if mats.has(k): return mats[k]
	var s: Dictionary = S[m]; var r := ShaderMaterial.new(); r.shader = load("res://shaders/car.gdshader")
	r.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp")); r.set_shader_parameter("paint", Color(col.srgb_to_linear() * s.get("tone", 1.0), 1.0).linear_to_srgb())
	for q in ["mud", "dust", "wear", "flake", "paint2", "trim", "caliper"]: if s.has(q): r.set_shader_parameter(q, s[q])
	mats[k] = r; return r

static func glass(m: String) -> ShaderMaterial:
	var k := "glass|%.2f" % S[m].get("dark", 0.40)
	if not mats.has(k):
		var r := ShaderMaterial.new(); r.shader = load("res://shaders/carglass.gdshader"); r.set_shader_parameter("dark", S[m].get("dark", 0.40)); mats[k] = r
	return mats[k]

static func build(m: String, col: Color) -> Dictionary:
	var f: String = S[m].file
	if not scenes.has(f): scenes[f] = load("res://assets/cars/%s.glb" % f)
	var root: Node = scenes[f].instantiate(); var out := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var me: ArrayMesh = n.mesh.duplicate() # the paint belongs to the mesh, and each colour has its own
		for i in me.get_surface_count(): me.surface_set_material(i, glass(m) if n.name == "glass" else paint(m, col))
		out[String(n.name)] = [me, n.position]
	root.free(); return out

static func eye(m: String, seat: int) -> Vector3:
	var s: Dictionary = S[m]; var e: Vector3 = s.eye
	return Vector3(-e.x if seat % 2 == 0 else e.x, e.y, e.z + (s.get("back", 0.0) if seat > 1 else 0.0))
