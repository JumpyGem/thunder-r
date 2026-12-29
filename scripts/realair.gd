class_name Realair
extends RefCounted
## The realistic aircraft. Each is one GLB made by art/blender/jets.py. Only the bodywork is replaced: seats, exhaust flames, where the missiles hang,
## hitboxes and the way they fly still come from Jetsmith, Milsmith and Flight.

## hot: where along the body the exhaust begins to blacken it. split: height at which the pale underside starts.
const S := {
	"Fighter jet": {"file": "fighter_jet", "hot": 4.9}, "Viper light fighter": {"file": "viper_light_fighter", "hot": 5.0}, "Viper twin-seat": {"file": "viper_twin_seat", "hot": 5.0},
	"Arrow interceptor": {"file": "arrow_interceptor", "hot": 6.1}, "Titan heavy fighter": {"file": "titan_heavy_fighter", "hot": 6.4},
	"Shade stealth jet": {"file": "shade_stealth_jet", "hot": 6.6, "camo": 0.0, "grime": 0.15, "split": -9.0}, "Boar ground attacker": {"file": "boar_ground_attacker", "hot": 9.0, "grime": 0.8, "split": 1.35},
	"Utility helicopter": {"file": "utility_helicopter", "hot": 20.0, "split": 0.75}, "Attack helicopter": {"file": "attack_helicopter", "hot": 20.0, "split": 0.6},
	"Executive helicopter": {"file": "executive_helicopter", "hot": 20.0, "camo": 0.0, "grime": 0.05, "shine": 1.0, "tone": 0.9, "same": true},
	"Cargo plane": {"file": "cargo_plane", "hot": 20.0, "split": 1.4},
	"Island airliner": {"file": "island_airliner", "hot": 40.0, "camo": 0.0, "grime": 0.12, "shine": 0.8, "tone": 0.9, "split": 2.60, "paint": Color("eef1f3"), "paint2": Color("2367b0"), "belly": Color("2367b0")},
	"Wren two-seater": {"file": "wren_two_seater", "hot": 40.0, "camo": 0.0, "grime": 0.12, "shine": 0.8, "tone": 0.9, "split": 1.32, "paint": Color("f3efe4"), "paint2": Color("b8322a"), "belly": Color("b8322a")},
	"Main battle tank": {"file": "main_battle_tank", "hot": 40.0, "split": -9.0, "grime": 0.9, "tank": true}, "Light tank": {"file": "light_tank", "hot": 40.0, "split": -9.0, "grime": 0.9, "tank": true},
	"missile": {"file": "missile"},
}
static var mats := {}
static var scenes := {}

static func has(m: String) -> bool: return S.has(m)
static func path(f: String) -> String: return "res://assets/aircraft/%s.glb" % f

## Starts loading in the background. Only the engine's own loader may do this: see Realcar.
static func prepare(m: String) -> void:
	if DisplayServer.get_name() == "headless": return # without graphics the engine cannot make meshes on two threads at once
	for f in [S[m].file, S[m].file + "_far", "missile"] + ([] if S[m].file in ["island_airliner", "wren_two_seater", "main_battle_tank", "light_tank"] else ["pit_" + Cockpit.kind_of(m)]): if not scenes.has(f) and ResourceLoader.load_threaded_get_status(path(f)) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(path(f))
## Loads still running when the game closes would crash it, so they are seen through first.
static func finish() -> void:
	for f in S.values().map(func(e): return e.file) + S.values().map(func(e): return e.file + "_far") + ["missile", "pit_jet", "pit_attack", "pit_cabin", "pit_cargo"]:
		if ResourceLoader.load_threaded_get_status(path(f)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: ResourceLoader.load_threaded_get(path(f))
static func is_loaded(m: String) -> bool: return [S[m].file, S[m].file + "_far", "missile"].all(func(f): return scenes.has(f) or ResourceLoader.load_threaded_get_status(path(f)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)

## Main thread only. Every mesh in a file, by name.
static func pieces(f: String) -> Dictionary:
	if not scenes.has(f):
		var sc: PackedScene = ResourceLoader.load_threaded_get(path(f)) if ResourceLoader.load_threaded_get_status(path(f)) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(path(f))
		var root := sc.instantiate(); var d := {}
		for n in root.find_children("*", "MeshInstance3D", true, false): d[String(n.name)] = [n.mesh, n.position]
		if root is MeshInstance3D: d[String(root.name)] = [root.mesh, root.position]
		root.free(); scenes[f] = d
	return scenes[f]

static func paint(m: String, col: Color, c2: Color, own: bool) -> ShaderMaterial:
	var k := "%s|%s|%s" % [m, col.to_html(), c2.to_html()]
	if mats.has(k): return mats[k]
	var s: Dictionary = S.get(m, {}); var r := ShaderMaterial.new(); r.shader = load("res://shaders/aircraft.gdshader"); r.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp"))
	if not own:
		if m == "Shade stealth jet": col = col.lerp(Color("2b2f33"), 0.78); c2 = col.lightened(0.07)
		elif m == "Boar ground attacker": col = col.lerp(Color("6d7568"), 0.35)
		elif m == "Arrow interceptor": col = col.lerp(Color("aab3b8"), 0.45); c2 = c2.lerp(Color("7d878d"), 0.45)
	r.set_shader_parameter("paint", col); r.set_shader_parameter("paint2", c2); r.set_shader_parameter("belly", col if s.has("same") else col.lerp(Color("a9b0b2"), 0.72))
	for q in ["hot", "camo", "grime", "split", "shine", "tone", "paint", "paint2", "belly"]: if s.has(q): r.set_shader_parameter(q, s[q])
	mats[k] = r; return r

static func glass() -> ShaderMaterial:
	if not mats.has("glass"): var r := ShaderMaterial.new(); r.shader = load("res://shaders/carglass.gdshader"); r.set_shader_parameter("dark", 0.26); r.set_shader_parameter("colour", Color(0.10, 0.10, 0.07)); mats["glass"] = r
	return mats["glass"]

## Puts the real bodywork in place of the blocky one.
static func build(m: String, out: Dictionary, col: Color, c2: Color, own := false) -> void:
	for nm in ["hull", "canopy", "mid", "gear", "glass"]: out.erase(nm)
	if S[m].has("tank"): for nm in out.keys(): if nm in ["tracks", "turret", "barrel"] or nm.begins_with("k"): out.erase(nm)
	var p := pieces(S[m].file); var mt := paint(m, col, c2, own)
	var far := pieces(S[m].file + "_far")
	for nm in p:
		var me: ArrayMesh = Realcar.mine(p[nm][0]); for i in me.get_surface_count(): me.surface_set_material(i, glass() if nm == "glass" else mt)
		out[nm] = [me, p[nm][1]]
		if not far.has(nm + "_1") or not far.has(nm + "_2"): continue
		out[nm].append(["_1", "_2"].map(func(q):
			var l: ArrayMesh = Realcar.mine(far[nm + q][0]); for i in l.get_surface_count(): l.surface_set_material(i, glass() if nm == "glass" else mt)
			return l))
	if S[m].has("tank"): out["barrel"][1] -= out["turret"][1] # the gun hangs on the turret
	if out.has("m0"):
		if not mats.has("missile"): var q: ArrayMesh = pieces("missile").values()[0][0].duplicate(); q.surface_set_material(0, paint("missile", Color.WHITE, Color.WHITE, true)); mats["missile"] = q
		for i in 10: if out.has("m%d" % i): out["m%d" % i][0] = mats["missile"]

## The badge on the nose is a small patch that follows the curve of the body.
static func badge(m: String, side: int, on: Array) -> ArrayMesh:
	var k := "badge%s%d" % [m, side]
	if mats.has(k): return mats[k]
	var skins := on.filter(func(q): return q != null).map(func(q): return q.mesh.generate_triangle_mesh()); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const N := 8
	for j in N + 1: for i in N + 1:
		var u := i / float(N); var w := j / float(N); var x := 0.45; var n := Vector3(side, 0, 0); var y := 2.02 - w * 0.5; var z := -4.05 - (u - 0.5) * 0.5 * side
		for t in skins: var h: Dictionary = t.intersect_ray(Vector3(side * 5.0, y, z), Vector3(-side, 0, 0)); if not h.is_empty() and absf(h.position.x) > x - 0.2: x = absf(h.position.x)
		st.set_normal(n); st.set_uv(Vector2(u, w)); st.add_vertex(Vector3(side * (x + 0.008), y, z))
	for j in N: for i in N: var a := j * (N + 1) + i; for q in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]: st.add_index(q)
	st.generate_normals(); mats[k] = st.commit(); return mats[k]
