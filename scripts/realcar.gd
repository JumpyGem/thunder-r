class_name Realcar
extends RefCounted
## The realistic cars. Each is one GLB made by art/blender, whose pieces are named like the rest of the game's vehicles: hull, glass, sw, w0-w3.
## Hitboxes, size and handling still come from Carsmith and data.gd, so a car drives the same whatever it looks like.

## eye: where the driver looks from (x is how far left). mud, dust, wear: how much of a life it has had.
const S := {
	"Ridgeback": {"file": "ridgeback", "low": 1.0, "eye": Vector3(0.41, 1.62, 0.0), "brow": 1.19, "back": 0.91, "mud": 0.45, "dust": 0.30, "wear": 0.45, "tone": 0.62, "trim": Color("8b8780")},
	"Marlowe Estate": {"file": "marlowe_estate", "eye": Vector3(0.36, 1.31, 0.27), "back": 0.90, "dust": 0.16, "flake": 0.6, "trim": Color("6e655a")},
	"Taxi": {"file": "taxi", "eye": Vector3(0.36, 1.31, 0.27), "back": 0.71, "dust": 0.18, "trim": Color("26282b")},
	"Police car": {"file": "police_car", "eye": Vector3(0.36, 1.31, 0.27), "back": 0.71, "dust": 0.12, "trim": Color("1d1f22")},
	"Hopper": {"file": "hopper", "eye": Vector3(0.36, 1.28, 0.12), "back": 0.82, "dust": 0.20, "trim": Color("3a3d42")},
	"Hopper RS": {"file": "hopper_rs", "eye": Vector3(0.36, 1.28, 0.12), "back": 0.82, "dust": 0.10, "flake": 0.4, "trim": Color("1b1c1e"), "caliper": Color("b01c12")},
	"Pip": {"file": "pip", "eye": Vector3(0.36, 1.23, 0.04), "back": 0.64, "dust": 0.12, "trim": Color("a8987c"), "paint2": Color("e4dfcf")},
	"Drover": {"file": "drover", "eye": Vector3(0.36, 1.73, -0.08), "back": 0.72, "mud": 0.35, "dust": 0.30, "wear": 0.35, "tone": 0.75, "trim": Color("5a5349")},
	"Regent": {"file": "regent", "eye": Vector3(0.36, 1.53, 0.30), "back": 1.02, "dust": 0.03, "flake": 0.7, "trim": Color("cdbfa6"), "paint2": Color("8b9196")},
	"Corsa Nera S": {"file": "corsa_nera_s", "eye": Vector3(0.36, 1.01, 0.14), "dust": 0.05, "flake": 0.7, "trim": Color("2a2422"), "caliper": Color("e0a010")},
	"Toro Furia": {"file": "toro_furia", "eye": Vector3(0.36, 1.01, 0.14), "dust": 0.05, "flake": 0.5, "trim": Color("1b1c1e"), "caliper": Color("d8331f")},
	"Vantiro GT": {"file": "vantiro_gt", "eye": Vector3(0.36, 1.07, 0.18), "dust": 0.05, "flake": 0.8, "trim": Color("6b4a34"), "caliper": Color("d8331f")},
	"Manta 427": {"file": "manta_427", "eye": Vector3(0.36, 1.10, 0.64), "dust": 0.08, "flake": 0.6, "trim": Color("26211d"), "paint2": Color("eef0f0"), "caliper": Color("d8331f")},
	"Astore V12": {"file": "astore_v12", "thin": true, "art": true, "eye": Vector3(0.36, 0.95, 0.23), "brow": 9.0, "dust": 0.03, "flake": 0.8, "trim": Color("3a1c12"), "caliper": Color("e0511e")},
	"Zenith": {"file": "zenith", "eye": Vector3(0.36, 0.99, 0.06), "dust": 0.03, "flake": 0.8, "trim": Color("1a1c1f"), "paint2": Color("15181b"), "caliper": Color("2fc4d8")},
	"Brawler 70": {"file": "brawler_70", "eye": Vector3(0.36, 1.19, 0.44), "dust": 0.12, "flake": 0.3, "trim": Color("1e1c1a"), "paint2": Color("17181a")},
	"Volta": {"file": "volta", "eye": Vector3(0.36, 1.26, 0.10), "back": 0.82, "dust": 0.06, "flake": 0.7, "trim": Color("d9d6cf"), "paint2": Color("101214"), "caliper": Color("2f9ec4")},
	"Parcel van": {"file": "parcel_van", "truck": -0.5, "eye": Vector3(0.5, 1.83, -1.08), "dust": 0.22, "wear": 0.15, "trim": Color("3b4248"), "paint2": Color("f0a429"), "caliper": Color("d9412a")},
	"Ice cream van": {"file": "ice_cream_van", "truck": -0.5, "eye": Vector3(0.5, 1.83, -1.08), "dust": 0.12, "trim": Color("7c8f96"), "paint2": Color("ec8fb0"), "caliper": Color("c93a5e")},
	"Ambulance": {"file": "ambulance", "truck": -0.5, "eye": Vector3(0.5, 1.83, -1.08), "dust": 0.16, "trim": Color("2f4a5a"), "paint2": Color("e6d21e"), "caliper": Color("1f7a44")},
	"Hauler lorry": {"file": "hauler_lorry", "truck": -0.62, "eye": Vector3(0.62, 2.37, -2.63), "dust": 0.25, "wear": 0.15, "trim": Color("39424d"), "paint2": Color("f0a92c"), "caliper": Color("b5402c")},
	"Supply truck": {"file": "supply_truck", "truck": -0.66, "eye": Vector3(0.66, 2.33, -2.38), "mud": 0.40, "dust": 0.32, "wear": 0.45, "camo": 0.9, "trim": Color("4b4f42"), "caliper": Color("a52a1c")},
	"City bus": {"file": "city_bus", "truck": -0.78, "eye": Vector3(0.78, 1.89, -3.63), "dust": 0.20, "trim": Color("274a86"), "paint2": Color("e8c21e"), "caliper": Color("c43325"), "dark": 0.30},
	"Fire engine": {"file": "fire_engine", "truck": -0.62, "eye": Vector3(0.62, 2.25, -3.03), "dust": 0.10, "trim": Color("a4abb0"), "paint2": Color("dde01c"), "caliper": Color("b3221a")},
	"Patrol 4x4": {"file": "patrol", "low": 1.0, "eye": Vector3(0.41, 1.62, 0.0), "brow": 1.19, "back": 0.91, "mud": 0.45, "dust": 0.34, "wear": 0.45, "camo": 0.9, "trim": Color("4b4f42")},
	"Sandflea": {"file": "sandflea", "own": true, "eye": Vector3(0.33, 1.57, -0.03), "brow": 9.0, "mud": 0.30, "dust": 0.30, "wear": 0.12, "flake": 0.6, "trim": Color("26282b"), "paint2": Color("2b2f33"), "caliper": Color("b8301c")},
	"Kestrel 600": {"file": "kestrel_600", "own": true, "legs": [Vector3(1.35, -2.15, 0.16), Vector3(1.35, -2.15, 0.16)], "eye": Vector3(0, 1.67, 0.12), "brow": 9.0, "dust": 0.10, "flake": 0.5, "trim": Color("9a9ea2"), "caliper": Color("c8331f")},
	"Streak 1000": {"file": "streak_1000", "own": true, "legs": [Vector3(1.35, -2.15, 0.16), Vector3(1.35, -2.15, 0.16)], "eye": Vector3(0, 1.69, 0.12), "brow": 9.0, "dust": 0.05, "flake": 0.7, "trim": Color("9a9ea2"), "caliper": Color("d8331f")},
	"Mudlark 250": {"file": "mudlark_250", "own": true, "legs": [Vector3(1.35, -2.15, 0.16), Vector3(1.35, -2.15, 0.16)], "eye": Vector3(0, 1.79, 0.04), "brow": 9.0, "mud": 0.40, "dust": 0.25, "wear": 0.20, "trim": Color("5c6064"), "caliper": Color("c8331f")},
	"Outrider": {"file": "outrider", "own": true, "legs": [Vector3(1.42, -1.25, 0.16), Vector3(1.38, -1.75, 0.22)], "eye": Vector3(0, 1.53, 0.16), "brow": 9.0, "dust": 0.08, "flake": 0.6, "trim": Color("d8d2c4")},
	"Dash 50": {"file": "dash_50", "own": true, "legs": [Vector3(1.42, -1.45, 0.06), Vector3(1.38, -1.9, 0.46)], "eye": Vector3(0, 1.63, 0.22), "brow": 9.0, "dust": 0.10, "trim": Color("5a3b28"), "paint2": Color("e6dcc4")},
	"Trailhand quad": {"file": "trailhand_quad", "own": true, "legs": [Vector3(1.32, -1.75, 0.28), Vector3(1.32, -1.75, 0.34)], "eye": Vector3(0, 1.75, 0.04), "brow": 9.0, "mud": 0.45, "dust": 0.28, "wear": 0.25, "trim": Color("4a4d50"), "caliper": Color("b8301c")},
	"Cielo Spyder": {"file": "cielo_spyder", "eye": Vector3(0.36, 1.07, 0.32), "dust": 0.06, "flake": 0.5, "trim": Color("8a5a38"), "paint2": Color("15181b")},
}
static var mats := {}
static var scenes := {}

static func has(m: String) -> bool: return S.has(m)

static func paint(m: String, col: Color, c2 := Color.BLACK) -> ShaderMaterial:
	var k := "%s|%s|%s" % [m, col.to_html(), c2.to_html()]
	if mats.has(k): return mats[k]
	var s: Dictionary = S[m]; var r := ShaderMaterial.new(); r.shader = load("res://shaders/car_thin.gdshader" if s.has("thin") else "res://shaders/car.gdshader")
	r.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp")); var l := col.srgb_to_linear() * float(s.get("tone", 1.0)); l *= minf(1.0, 0.52 / maxf(maxf(l.r, l.g), maxf(l.b, 0.01))) # real white paint is not as bright as pure white, which glares in the sun
	r.set_shader_parameter("paint", Color(l, 1.0).linear_to_srgb())
	r.set_shader_parameter("brow", s.get("brow", s.eye.y - 0.14))
	if s.has("camo"): r.set_shader_parameter("camo", s.camo); r.set_shader_parameter("paint2", c2)
	if s.has("truck"): r.set_shader_parameter("wheelx", s.truck)
	if s.has("truck"): r.set_shader_parameter("tall", 1.6)
	for q in ["mud", "dust", "wear", "flake", "paint2", "trim", "caliper"]: if s.has(q): r.set_shader_parameter(q, s[q])
	mats[k] = r; return r

static func glass(m: String) -> ShaderMaterial:
	var k := "glass|%.2f" % S[m].get("dark", 0.40)
	if not mats.has(k):
		var r := ShaderMaterial.new(); r.shader = load("res://shaders/carglass.gdshader"); r.set_shader_parameter("dark", S[m].get("dark", 0.40)); mats[k] = r
	return mats[k]

## Everything to load for a car: the detailed model, the light ones, and screens and lettering with their own pictures where it has them.
static func files(m: String) -> Array: return [path(m), path(m, true)] + (["res://assets/cars/%s_art.glb" % S[m].file] if S[m].has("art") else [])
static func path(m: String, far := false) -> String: return "res://assets/cars/%s%s.glb" % [S[m].file, "_far" if far else ""]

## Starts loading a car in the background. Only the engine's own loader may do this: two threads calling load() on these files can lock the game up.
static func prepare(m: String) -> void:
	if DisplayServer.get_name() == "headless": return # without graphics the engine cannot make meshes on two threads at once
	if not scenes.has(S[m].file): for p in files(m): if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(p)
## Loads still running when the game closes would crash it, so they are seen through first.
static func finish() -> void:
	for m in S:
		for p in files(m): if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: ResourceLoader.load_threaded_get(p)
static func is_loaded(m: String) -> bool: return scenes.has(S[m].file) or files(m).all(func(p): return ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)

## The paint belongs to the mesh, so every colour needs its own. Copying one means fetching it back from the graphics card, which is slow, so the first colour just takes the original.
static func mine(me: ArrayMesh) -> ArrayMesh:
	if me.has_meta("taken"): return me.duplicate()
	me.set_meta("taken", true); return me

## Main thread only.
static func build(m: String, col: Color, c2 := Color.BLACK) -> Dictionary:
	var f: String = S[m].file
	if not scenes.has(f): scenes[f] = files(m).map(func(p): return ResourceLoader.load_threaded_get(p) if ResourceLoader.load_threaded_get_status(p) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(p))
	var root: Node = scenes[f][0].instantiate(); var out := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var me: ArrayMesh = mine(n.mesh) # the paint belongs to the mesh, and each colour has its own
		for i in me.get_surface_count(): me.surface_set_material(i, glass(m) if n.name == "glass" else paint(m, col, c2))
		out[String(n.name)] = [me, n.position]
	root.free(); root = scenes[f][1].instantiate() # the light pieces, called hull_1, hull_2 and so on
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var nm := String(n.name); var of := nm.left(-2)
		if not out.has(of): continue
		if out[of].size() < 3: out[of].append([null, null])
		var me: ArrayMesh = mine(n.mesh); for i in me.get_surface_count(): me.surface_set_material(i, glass(m) if of == "glass" else paint(m, col, c2))
		out[of][2][int(nm.right(1)) - 1] = me
	root.free()
	if S[m].has("art"):
		root = scenes[f][2].instantiate()
		for n in root.find_children("*", "MeshInstance3D", true, false): out["art"] = [n.mesh, n.position]
		root.free()
	return out

static func eye(m: String, seat: int) -> Vector3:
	var s: Dictionary = S[m]; var e: Vector3 = s.eye
	if s.has("truck") or s.has("own"): var p: Array = Milsmith.S[m].seats; return p[mini(seat, p.size() - 1)] + Vector3(0, 1.27, -0.08) # every seat has its own place in these
	return Vector3(-e.x if seat % 2 == 0 else e.x, e.y, e.z + (s.get("back", 0.0) if seat > 1 else 0.0))
