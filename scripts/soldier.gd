class_name Soldier
extends RefCounted
## Realistic bodies: the kit pieces in assets/people put together, and the joints that move them.
## art/people_out.gd makes the pieces. person.gd decides the poses and this class puts them on the skeleton.

enum {HIPS, CHEST, HEAD, LUP, LFORE, LHAND, RUP, RFORE, RHAND, LTHIGH, LSHIN, LFOOT, RTHIGH, RSHIN, RFOOT}
const UP := 0.275; const FORE := 0.28; const THIGH := 0.415; const SHIN := 0.385; const ANKLE := 0.14
const GEAR := {"wear": 0.0, "scarf": 0.0, "helmet": 0.0, "vest": 0.25, "belt": 0.25, "pack": 0.25, "boots": 0.25, "holster": 0.25, "knees": 1.0, "strip": 0.5, "jacket": 0.0, "collar": 0.0, "hem": 0.0, "hair": 0.75, "braid": 0.75}
const ON_HEAD := ["helmet", "goggles", "headset", "nvg", "mask"]
## Where the joints are in the models as they were made, holding a rifle. l and r: shoulder, elbow, wrist; then hip, knee, ankle.
const AT := {"man": {"k": 1.0, "l": [Vector3(-.19, 1.46, -.02), Vector3(-.22, 1.225, -.235), Vector3(.075, 1.43, -.55)], "r": [Vector3(.2, 1.46, 0), Vector3(.31, 1.24, -.05), Vector3(.135, 1.405, -.28)],
		"ll": [Vector3(-.095, .93, .01), Vector3(-.14, .52, -.08), Vector3(-.15, .14, -.07)], "lr": [Vector3(.095, .93, .01), Vector3(.15, .52, 0), Vector3(.17, .14, .09)], "gun": Vector3(.112, 1.494, -.39)},
	"woman": {"k": .95, "l": [Vector3(-.155, 1.385, -.02), Vector3(-.19, 1.17, -.205), Vector3(.048, 1.355, -.505)], "r": [Vector3(.165, 1.385, 0), Vector3(.265, 1.175, -.04), Vector3(.105, 1.335, -.25)],
		"ll": [Vector3(-.09, .883, .009), Vector3(-.133, .494, -.076), Vector3(-.142, .133, -.067)], "lr": [Vector3(.09, .883, .009), Vector3(.142, .494, 0), Vector3(.161, .133, .085)], "gun": Vector3(.084, 1.419, -.356)},
	"man2": {"k": 1.0, "own": true, "l": [Vector3(-0.1883, 1.4606, 0.0054), Vector3(-0.3049, 1.1824, 0.0107), Vector3(-0.3980, 0.9416, -0.0556)], "r": [Vector3(0.1883, 1.4606, 0.0054), Vector3(0.3049, 1.1824, 0.0107), Vector3(0.3980, 0.9416, -0.0556)], "ll": [Vector3(-0.0963, 0.9416, 0.0000), Vector3(-0.1423, 0.5082, 0.0128), Vector3(-0.1840, 0.0910, 0.0589)], "lr": [Vector3(0.0963, 0.9416, 0.0000), Vector3(0.1423, 0.5082, 0.0128), Vector3(0.1840, 0.0910, 0.0589)], "gun": Vector3.ZERO},
	"woman2": {"k": .95, "own": true, "l": [Vector3(-0.1565, 1.3875, 0.0051), Vector3(-0.2535, 1.1232, 0.0102), Vector3(-0.3347, 0.8945, -0.0529)], "r": [Vector3(0.1565, 1.3875, 0.0051), Vector3(0.2535, 1.1232, 0.0102), Vector3(0.3347, 0.8945, -0.0529)], "ll": [Vector3(-0.0897, 0.8945, 0.0000), Vector3(-0.1163, 0.4828, 0.0122), Vector3(-0.1364, 0.0864, 0.0559)], "lr": [Vector3(0.0897, 0.8945, 0.0000), Vector3(0.1163, 0.4828, 0.0122), Vector3(0.1364, 0.0864, 0.0559)], "gun": Vector3.ZERO}}
const GUN_YAW := 0.1   # how far the rifle was turned when the models were made
## Body types: how thick the hips, chest, arms and legs are compared with the models.
const BUILDS := {"slim": [.86, .86, .70, .80], "average": [.96, .97, .82, .92], "athletic": [.96, 1.04, .92, .97], "heavy": [1.22, 1.16, 1.0, 1.12],
	"slim_light": [.84, .80, .62, .76], "average_light": [.94, .89, .71, .88], "athletic_light": [.94, .98, .82, .94], "heavy_light": [1.20, 1.12, .90, 1.08]} # light: no vest, so no thick padding under it
const OWN_BUILDS := {"slim": [.90, .90, .84, .88], "average": [1.0, 1.0, 1.0, 1.0], "athletic": [1.0, 1.06, 1.10, 1.05], "heavy": [1.24, 1.17, 1.16, 1.16]}   # the same for our own models
const TALL := [.92, 1.07]   # shortest and tallest, compared with the models
## The five colours of each pattern: ground, light, green, brown, dark.
const PATTERN := {"multi": ["8f8062", "b7aa86", "6c7650", "62483a", "37352a"], "desert": ["a88f68", "c9b48c", "94805c", "7d5f42", "5a4632"], "wood": ["5d6242", "857f5c", "3f4c30", "4c3a2a", "23241c"], "night": ["3d434a", "585f66", "2c333b", "33302f", "171a1e"]}
static var skins := {}
static var meshes := {}
static var mats := {}

static func _along(d: Vector3, x: Vector3) -> Basis:
	var y := -d.normalized(); x = (x - y * x.dot(y)).normalized(); return Basis(x, y, x.cross(y))

## For every joint, how to bring the model from the way it was made to hanging straight down from that joint.
static func skin(who: String, build := "average", tall := 1.0) -> Dictionary:
	var key := "%s%s%.3f" % [who, build, tall]
	if skins.has(key): return skins[key]
	var a: Dictionary = AT[who]; var k: float = a.k; var m := []; m.resize(15); var rel := {}
	var from := func(b: Basis, at: Vector3, len_: float, want: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(1, want / len_, 1)), Vector3.ZERO) * Transform3D(b, at).affine_inverse()
	m[HIPS] = Transform3D(Basis.IDENTITY, Vector3(0, -.95 * k, 0)); m[CHEST] = Transform3D(Basis.IDENTITY, Vector3(0, -1.0 * k, 0)); m[HEAD] = Transform3D(Basis.IDENTITY, Vector3(-.01, -1.55 * k, 0))
	for s in [["l", LUP], ["r", RUP]]:
		var p: Array = a[s[0]]; var u: Vector3 = p[1] - p[0]; var f: Vector3 = p[2] - p[1]; var x := u.cross(f).normalized(); var fb := _along(f, x); var hb := fb if a.has("own") else Basis(Vector3.UP, GUN_YAW)
		m[s[1]] = from.call(_along(u, x), p[0], u.length(), UP * k); m[s[1] + 1] = from.call(fb, p[1], f.length(), FORE * k); m[s[1] + 2] = Transform3D(hb, p[2]).affine_inverse()
		rel[s[0]] = fb.inverse() * hb; rel[s[0] + "at"] = hb.inverse() * (p[2] - a.gun)
	for s in [["ll", LTHIGH], ["lr", RTHIGH]]:
		var p: Array = a[s[0]]; var u: Vector3 = p[1] - p[0]; var f: Vector3 = p[2] - p[1]
		m[s[1]] = from.call(_along(u, Vector3.RIGHT), p[0], u.length(), THIGH * k); m[s[1] + 1] = from.call(_along(f, Vector3.RIGHT), p[1], f.length(), SHIN * k); m[s[1] + 2] = Transform3D(Basis.IDENTITY, -p[2])
	var g: Array = BUILDS.get(build, BUILDS.average) if not a.has("own") else OWN_BUILDS.get(build.trim_suffix("_light"), OWN_BUILDS.average); var part := [0, 1, -1, 2, 2, -1, 2, 2, -1, 3, 3, -1, 3, 3, -1]; var sk := Skin.new()
	for i in 15:
		var w: float = g[part[i]] if part[i] >= 0 else 1.0
		sk.add_bind(i, Transform3D(Basis.from_scale(Vector3(w, 1, w) * tall), Vector3.ZERO) * m[i])
	if a.has("own"):
		for i in 2: sk.add_bind(19 + i, Transform3D(Basis.from_scale(Vector3(g[3], 1, g[3]) * tall), Vector3.ZERO) * m[LSHIN + i * 3]) # the knees
	for s in ["lat", "rat"]: rel[s] *= tall
	skins[key] = {"skin": sk, "rel": rel, "k": k * tall, "hips": g[0], "chest": g[1]}
	return skins[key]

## One mesh of all the pieces that are worn.
static func mesh(who: String, far: bool, wear: Array) -> ArrayMesh:
	var key := "%s%s%s" % [who, far, wear]
	if meshes.has(key): return meshes[key]
	var src: ArrayMesh = load("res://assets/people/%s_%s.res" % [who, "far" if far else "near"]); var out := []; out.resize(Mesh.ARRAY_MAX)
	var cl := PackedFloat32Array(); var binds: Skin = skin(who).skin; var kk: float = AT[who].k; var stand := [Vector3(0, .95, 0), Vector3(0, 1.0, 0), Vector3(0, 1.55, 0)]
	for s in [-1.0, 1.0]: for l in [[Vector3(.19 * s, 1.46, 0), UP, FORE]]: stand.append_array([l[0], l[0] - Vector3(0, l[1], 0), l[0] - Vector3(0, l[1] + l[2], 0)])
	for s in [-1.0, 1.0]: var l := Vector3(.095 * s, .93, 0); stand.append_array([l, l - Vector3(0, THIGH, 0), l - Vector3(0, THIGH + SHIN, 0)])
	for q in stand.size(): stand[q] *= kk
	var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var u := PackedVector2Array(); var b := PackedInt32Array(); var w := PackedFloat32Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for i in src.get_surface_count():
		var g := src.surface_get_name(i)
		if not g in wear: continue
		var head: bool = AT[who].has("own") and (g in ON_HEAD or g == "helmet")
		var a := src.surface_get_arrays(i); var at := v.size(); var cc := PackedColorArray(); if a[Mesh.ARRAY_TANGENT] == null: a[Mesh.ARRAY_TANGENT] = PackedFloat32Array()
		if a[Mesh.ARRAY_TEX_UV] == null: a[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
		cc.resize(a[Mesh.ARRAY_VERTEX].size()); cc.fill(Color(0.58 if g in ["handl", "handr"] and not "gloves" in wear else GEAR.get(g, 1.0), 0, 0))
		if g == "wear": # green: trousers rather than shirt
			var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var hem: float = .99 * AT[who].k
			for q in cc.size(): cc[q].g = clampf(.5 + (hem - vv[q].y) * 1.25, 0.0, 1.0)
		c.append_array(a[Mesh.ARRAY_COLOR] if AT[who].has("own") else cc)
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ab: PackedInt32Array = a[Mesh.ARRAY_BONES]; var aw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS] # where each bit of cloth is along and around its own limb, for the pattern
		for q in av.size():
			var wh: Vector3 = av[q] if AT[who].has("own") else Vector3.ZERO # our own is made standing with the arms down already
			if not AT[who].has("own"):
				for e in range(q * 4, q * 4 + 4): if aw[e] > 0.01: wh += (binds.get_bind_pose(ab[e]) * av[q] + stand[ab[e]]) * aw[e]
			cl.append_array([wh.x, wh.y + (1.8 if head else 0.0), wh.z, 0.0])
		v.append_array(a[Mesh.ARRAY_VERTEX]); n.append_array(a[Mesh.ARRAY_NORMAL]); t.append_array(a[Mesh.ARRAY_TANGENT]); u.append_array(a[Mesh.ARRAY_TEX_UV]); b.append_array(a[Mesh.ARRAY_BONES]); w.append_array(a[Mesh.ARRAY_WEIGHTS])
		for q in a[Mesh.ARRAY_INDEX]: ix.append(q + at)
	out[Mesh.ARRAY_VERTEX] = v; out[Mesh.ARRAY_NORMAL] = n; out[Mesh.ARRAY_TANGENT] = t; out[Mesh.ARRAY_TEX_UV] = u; out[Mesh.ARRAY_BONES] = b; out[Mesh.ARRAY_WEIGHTS] = w; out[Mesh.ARRAY_COLOR] = c; out[Mesh.ARRAY_INDEX] = ix; out[Mesh.ARRAY_CUSTOM0] = cl
	if u.is_empty(): out[Mesh.ARRAY_TANGENT] = null; out[Mesh.ARRAY_TEX_UV] = null
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); meshes[key] = m
	return m

static func material(who: String, far: bool, camo: String, cloth: Color, kit: Color, sk: Color, hair: Color, legs := Color.TRANSPARENT) -> ShaderMaterial:
	var key := "%s%s%s%s%s%s%s%s" % [who, far, camo, cloth, kit, sk, hair, legs]
	if mats.has(key): return mats[key]
	if AT[who].has("own"):
		var o := ShaderMaterial.new(); o.shader = load("res://shaders/soldier.gdshader"); o.set_shader_parameter("pal", PackedColorArray(PATTERN[camo].map(func(x): return Color(x)))); o.set_shader_parameter("blots", load("res://assets/people/camo.webp")); o.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp"))
		o.set_shader_parameter("cloth", cloth); o.set_shader_parameter("kit", kit); o.set_shader_parameter("plain", 1.0 if legs.a > 0 else 0.0); o.set_shader_parameter("legs", legs); mats[key] = o; return o
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/person.gdshader"); var p := "res://assets/people/" + who + ("_far" if far else "")
	m.set_shader_parameter("pal", PackedColorArray(PATTERN[camo].map(func(x): return Color(x)))); m.set_shader_parameter("blots", load("res://assets/people/camo.webp")); m.set_shader_parameter("tex", load("%s_%s.webp" % [p, camo])); m.set_shader_parameter("nor", load(p + "_n.webp")); m.set_shader_parameter("orm", load(p + "_orm.webp"))
	m.set_shader_parameter("cloth", cloth); m.set_shader_parameter("kit", kit); m.set_shader_parameter("skin", sk); m.set_shader_parameter("hair", hair); m.set_shader_parameter("plain", 1.0 if legs.a > 0 else 0.0); m.set_shader_parameter("legs", legs); mats[key] = m
	return m

## A skeleton wearing the pieces: detailed close by, simple further away and for shadows.
static func body(who: String, build: String, tall: float, wear: Array, camo: String, cloth := Color.WHITE, kit := Color.WHITE, sk := Color("c08a68"), hair := Color("2b1d14"), legs := Color.TRANSPARENT) -> Skeleton3D:
	var s := Skeleton3D.new(); for i in 21: s.add_bone("b%d" % i) # 15 to 18 are the cuffs and hands (hands.gd), 19 and 20 the knees, for knee pads
	for i in 3:
		var mi := MeshInstance3D.new(); mi.mesh = mesh(who, i > 0, wear); mi.skin = skin(who, build, tall).skin; mi.material_override = material(who, i > 0, camo, cloth, kit, sk, hair, legs)
		mi.custom_aabb = AABB(Vector3(-1.1, -.3, -1.1), Vector3(2.2, 2.6, 2.2)); s.add_child(mi); mi.skeleton = NodePath("..")
		match i:
			0: mi.visibility_range_end = 14.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			1: mi.visibility_range_begin = 14.0; mi.visibility_range_end = 420.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			2: mi.visibility_range_end = 120.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return s

## Helmet, goggles, headset, night vision and mask: they sit on the head and never bend. The node goes on the head joint.
static func on_head(who: String, wear: Array, m: Array) -> Node3D:
	var n := Node3D.new(); var man := Transform3D(Basis.IDENTITY, Vector3(-.0373, -1.532, .004)) # the pack's men have their heads a little to the right
	n.transform = man if who == "man" else Face.seat("woman") * Face.seat("man").affine_inverse() * man * Transform3D(Basis.from_scale(Vector3.ONE / .888), Vector3(0, -.1035 / .888, 0))
	if AT[who].has("own"): n.transform = Face.seat("man" if who == "man2" else "woman")
	for i in 3:
		var mi := MeshInstance3D.new(); var key := "head%s%s%s" % [who, i > 0, wear]
		if not meshes.has(key): var a := mesh(who, i > 0, wear).surface_get_arrays(0); a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; meshes[key] = ArrayMesh.new(); meshes[key].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mi.mesh = meshes[key]; mi.material_override = m[1 if i > 0 else 0]; n.add_child(mi)
		mi.visibility_range_begin = 14.0 if i == 1 else 0.0; mi.visibility_range_end = [14.0, 420.0, 120.0][i]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if i == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
