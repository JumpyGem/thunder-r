class_name RealGuns
extends RefCounted
## The realistic guns and arms. Each file in assets/guns has the gun in pieces (body, mag, slide, lamp), made by art/blender/guns.py.
## A gun that is not listed here is still built by gunsmith.gd.

const FILE := {"M4A1": "ar15", "AK-47": "ak", "MP5": "smg_9mm", "M24": "sniper_bolt", "M1014": "shotgun_pump", "M9": "pistol_9mm", "Glock 17": "pistol_9mm",
	"M249": "m249", "SCAR-H": "scar_h", "P90": "p90", "M82": "m82", "Desert Eagle": "deagle", "Sword": "sword"}   # this row is modelled by art/blender/arsenal.py
## How far the left hand moves from where it holds the M4.
const LEFT := {"M4A1": Vector3.ZERO, "AK-47": Vector3(0, -0.007, 0), "MP5": Vector3(0, -0.006, 0), "M24": Vector3(0, -0.003, 0), "M1014": Vector3(0, -0.019, -0.045), "M9": Vector3(0.012, -0.05, 0.225), "Glock 17": Vector3(0.012, -0.05, 0.225),
	"M249": Vector3(0, -0.003, -0.05), "SCAR-H": Vector3(0, 0.002, -0.04), "P90": Vector3(0, 0.004, 0.095), "M82": Vector3(0, 0.016, -0.07), "Desert Eagle": Vector3(0.012, -0.045, 0.23)}
## How far the right hand moves, for guns with their grip somewhere else.
const RIGHT := {"M249": Vector3(0, 0.012, 0), "SCAR-H": Vector3(0, 0.014, -0.005), "P90": Vector3(0, 0.03, -0.035), "M82": Vector3(0, 0.014, 0.015), "Desert Eagle": Vector3(0, 0.014, -0.028)}
const DOT := {"M4A1": Vector3(0, 0.0665, -0.03), "MP5": Vector3(0, 0.0665, -0.03), "M1014": Vector3(0, 0.061, 0.005), "M249": Vector3(0, 0.1035, -0.012), "SCAR-H": Vector3(0, 0.1, -0.03), "P90": Vector3(0, 0.132, -0.032)}   # red dot sights
const FIST := Vector3(0, -0.08, 0.08)       # the middle of the right hand on a gun
const SWORD := Vector3(0, 0, 0.0)           # and where it goes on the sword
const HOLD := Vector3(0, -0.055, -0.18)     # the middle of the left hand on the M4
## Where a silencer screws on: distance and height.
const THREAD := {"M4A1": [-0.505, 0.0], "AK-47": [-0.45, 0.0], "MP5": [-0.285, 0.0], "M24": [-0.655, 0.0], "M9": [-0.127, 0.003], "Glock 17": [-0.127, 0.003], "M249": [-0.562, 0.034], "SCAR-H": [-0.505, 0.03], "P90": [-0.207, 0.03]}
## Paint: metal colour, plastic colour, how metallic, how rough, how much of the paint shows.
const PAINT := {"Midnight and gold": [Color("15161a"), Color("121318"), 0.7, 0.32], "Solid gold": [Color("d9a02c"), Color("14120f"), 1.0, 0.24], "Chrome": [Color("c9ced2"), Color("17181a"), 1.0, 0.14], "Crimson": [Color("8c141a"), Color("17181a"), 0.45, 0.36],
	"Desert": [Color("a18a62"), Color("83704c"), 0.1, 0.62], "Arctic": [Color("dfe4e6"), Color("9ba6ac"), 0.1, 0.5], "Woodland camo": [Color("4c5a32"), Color("35432a"), 0.05, 0.66]}

static var files := {}
static var made := {}

static func has(w: String) -> bool: return FILE.has(w)
static func rest(w: String) -> Vector3: return HOLD + LEFT[w]
static func path(n: String) -> String: return "res://assets/guns/%s.glb" % n

## Starts loading in the background, so that drawing a gun for the first time does not stall the game.
static func prepare(w: String, whole: bool) -> void:
	var p := path(FILE[w] + ("_low" if whole else ""))
	if not files.has(p) and not ResourceLoader.has_cached(p): ResourceLoader.load_threaded_request(p)
	if not whole and not files.has(path("arms")) and not ResourceLoader.has_cached(path("arms")): ResourceLoader.load_threaded_request(path("arms"))

## Every mesh in a file, by name.
static func pieces(n: String) -> Dictionary:
	var p := path(n)
	if not files.has(p):
		var sc: PackedScene = ResourceLoader.load_threaded_get(p) if ResourceLoader.load_threaded_get_status(p) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(p)
		var s := sc.instantiate(); var d := {}
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): d[str(m.name)] = m.mesh
		if s is MeshInstance3D: d[str(s.name)] = s.mesh
		s.free(); files[p] = d
	return files[p]

static func mesh(w: String, f: int, part: String, fi: String, sil: bool) -> ArrayMesh:
	var out: ArrayMesh
	if part == "": out = pieces(FILE[w] + "_low").values()[0].duplicate()
	else:
		var d := pieces(FILE[w])
		if not d.has(part): return ArrayMesh.new()
		out = d[part].duplicate()
		if part == "body" and w == "M9": _add(out, d.lamp)
	for i in out.get_surface_count(): out.surface_set_material(i, _painted(out.surface_get_material(i), fi, w))
	if part == "body" and DOT.has(w): _dot(out, DOT[w])
	if sil and part in ["", "body"] and THREAD.has(w):
		var g := Gunsmith.new(); g.fin = ""; g.silencer(w); _add(out, g.build(f))
	return out

## The glowing ring and dot inside a sight.
static func _dot(to: ArrayMesh, at: Vector3) -> void:
	var v := PackedVector3Array(); var n := 40
	for i in n:
		var a := Vector3(cos(TAU * i / n), sin(TAU * i / n), 0); var b := Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0)
		v.append_array([a * 0.0046, b * 0.0046, b * 0.0041, a * 0.0046, b * 0.0041, a * 0.0041, Vector3.ZERO, a * 0.0006, b * 0.0006])
	for i in v.size(): v[i] += at
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v
	if to.shadow_mesh: to.shadow_mesh = null
	to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	if not made.has("dot"): var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(1.0, 0.12, 0.06, 0.95); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.render_priority = 2; made["dot"] = m
	to.surface_set_material(to.get_surface_count() - 1, made["dot"])

static func _add(to: ArrayMesh, from: ArrayMesh, off := Transform3D.IDENTITY) -> void:
	if to.shadow_mesh: to.shadow_mesh = null # the imported one only knows the first surfaces
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i)
		if off != Transform3D.IDENTITY:
			a[Mesh.ARRAY_VERTEX] = off * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if off.basis != Basis.IDENTITY:
				a[Mesh.ARRAY_NORMAL] = Transform3D(off.basis) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array); var t: Variant = a[Mesh.ARRAY_TANGENT]
				if t != null: for j in range(0, t.size(), 4): var q := off.basis * Vector3(t[j], t[j + 1], t[j + 2]); t[j] = q.x; t[j + 1] = q.y; t[j + 2] = q.z
				a[Mesh.ARRAY_TANGENT] = t
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); to.surface_set_material(to.get_surface_count() - 1, from.surface_get_material(i))

static func _painted(m: Material, fi: String, w: String) -> Material:
	var b := m as BaseMaterial3D
	if b == null or b.albedo_texture == null: return m
	var key := "%s|%s|%s" % [b.albedo_texture.get_rid().get_id(), fi, w == "Glock 17"]
	if made.has(key): return made[key]
	var s := ShaderMaterial.new(); s.shader = preload("res://shaders/gun.gdshader")
	s.set_shader_parameter("col", b.albedo_texture); s.set_shader_parameter("nor", b.normal_texture); s.set_shader_parameter("orm", b.roughness_texture); s.set_shader_parameter("noise", Look.pic("tex/noise.webp"))
	if PAINT.has(fi):
		var p: Array = PAINT[fi]
		s.set_shader_parameter("paint", 1.0); s.set_shader_parameter("hard", p[0]); s.set_shader_parameter("soft", p[1]); s.set_shader_parameter("shine", p[2]); s.set_shader_parameter("rough", p[3]); s.set_shader_parameter("camo", 1.0 if fi == "Woodland camo" else 0.0)
	elif w == "Glock 17": s.set_shader_parameter("bright", 0.72)
	made[key] = s; return s

## The player's own arms, in the military's colours. part is "body" for the right arm and "left" for the free one.
static func arms(w: String, f: int, part: String) -> ArrayMesh:
	var out := ArrayMesh.new(); var d := pieces("arms"); var left := part == "left"
	if w == "Sword": # one hand, turned so that the fist closes round the handle
		if left: return out
		var turn := Basis(Vector3.RIGHT, deg_to_rad(-72.0)); _add(out, d.right, Transform3D(turn, SWORD - turn * FIST))
	else: _add(out, d["left" if left else "right"], Transform3D(Basis.IDENTITY, LEFT[w] if left else RIGHT.get(w, Vector3.ZERO)))
	var key := "arms%d" % f
	if not made.has(key):
		var b: BaseMaterial3D = d.right.surface_get_material(0); var s := ShaderMaterial.new(); s.shader = preload("res://shaders/sleeve.gdshader")
		s.set_shader_parameter("col", b.albedo_texture); s.set_shader_parameter("nor", b.normal_texture); s.set_shader_parameter("orm", b.roughness_texture); s.set_shader_parameter("camo", D.FACTIONS[f].camo); made[key] = s
	for i in out.get_surface_count(): out.surface_set_material(i, made[key])
	return out
