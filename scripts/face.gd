class_name Face
extends RefCounted
## Heads: skin, eyes and hair, with everything the character editor can change.
const SLIDERS := ["Jaw width", "Chin length", "Cheeks", "Cheekbones", "Nose width", "Nose length", "Nose bridge", "Lips", "Mouth width", "Eyes", "Brow", "Ears", "Face width", "Chin width"]
## Hairstyles: the name people see, the strips of hair, how thick the hair painted on the scalp is, and how strongly that fades out down the sides.
const HAIR := {"bald": ["Bald", "", 0.0, 0.0], "buzz": ["Buzz cut", "", 0.85, 0.0], "buzzfade": ["Buzz cut fade", "", 0.9, 1.0], "crop": ["Crop", "crop", 0.95, 0.0], "short": ["Short", "short", 0.95, 0.0], "fade": ["Fade", "fade", 0.95, 1.0], "curlytop": ["Curly top fade", "curlytop", 0.95, 1.0],
	"sidepart": ["Side part", "sidepart", 0.95, 0.0], "slickback": ["Slicked back", "slickback", 0.95, 0.0], "mohawk": ["Mohawk", "mohawk", 0.35, 1.0], "afro": ["Afro", "afro", 1.0, 0.0], "dreads": ["Dreadlocks", "dreads", 0.9, 0.0], "bob": ["Bob", "bob", 0.95, 0.0], "long": ["Long and straight", "long", 0.95, 0.0],
	"longcurly": ["Long and curly", "longcurly", 0.95, 0.0], "ponytail": ["Ponytail", "ponytail", 1.0, 0.0], "bun": ["Bun", "bun", 1.0, 0.0], "braid": ["Braid", "braid", 1.0, 0.0]}
const BEARDS := {"none": ["Clean shaven", 0.0, false], "stubble": ["Stubble", 0.45, false], "heavy": ["Heavy stubble", 0.85, false], "full": ["Full beard", 0.95, true]}
static var parts := {}

## Keeps files in memory, so that making a person never waits for the disk.
static func _res(p: String) -> Resource:
	if not parts.has(p): parts[p] = load(p)
	return parts[p]

static func _part(n: String) -> ArrayMesh:
	if not parts.has("eyes"):
		var src: ArrayMesh = load("res://assets/people/heads.res")
		for i in src.get_surface_count(): var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i), [], {}, src.surface_get_format(i)); parts[src.surface_get_name(i)] = m
		parts.eyes = _eyes()
	return parts[n]

static func _eyes() -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedFloat32Array(); var ix := PackedInt32Array(); var R := 0.0119
	for s in [-1.0, 1.0]:
		var at := v.size()
		for i in 13: for j in 25:
			var a := i / 12.0 * 1.75; var b := j / 24.0 * TAU; var d := Vector3(sin(a) * cos(b), sin(a) * sin(b), -cos(a)); var bulge := 1.0 + 0.05 * exp(-pow(a / 0.5, 4.0))
			for e in [Vector3(0.0329 * s, -0.1107, -0.1218)]: v.append(e + d * R * bulge)
			var f := Vector3(0.0329 * s, -0.1069, -0.1215) + d * R * bulge; c.append_array(PackedFloat32Array([f.x, f.y, f.z])); n.append(d); u.append(Vector2(d.x, d.y) if a < PI / 2 else Vector2(d.x, d.y) / maxf(0.001, sin(a)) * 1.1)
			if i < 12 and j < 24: var q := at + i * 25 + j; ix.append_array(PackedInt32Array([q, q + 25, q + 1, q + 1, q + 25, q + 26]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m

static func skin_mat(lk: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = _res("res://shaders/skin.gdshader"); m.set_shader_parameter("mask", _res("res://assets/people/face_mask.webp")); m.set_shader_parameter("noise", _res("res://assets/world/tex/noise.webp")); tune(m, lk); return m

## Puts someone's looks into the material; the editor calls this while a slider moves.
static func tune(m: ShaderMaterial, lk: Dictionary) -> void:
	var s := PackedFloat32Array(); s.resize(14); var g: Array = lk.get("face", []); for i in mini(14, g.size()): s[i] = clampf(float(g[i]), -1.0, 1.0)
	m.set_shader_parameter("s", s); m.set_shader_parameter("male", clampf(float(lk.get("male", 0.0 if lk.get("body", "man") == "woman" else 1.0)), 0.0, 1.0)); var h := Color(lk.get("hair", "2b1d14"))
	m.set_shader_parameter("skin", Color(lk.get("skin", "c98f6b"))); m.set_shader_parameter("hair", h); m.set_shader_parameter("brow", Color(lk.get("brow", h.darkened(0.25 + 0.3 * h.get_luminance()).to_html(false)))); m.set_shader_parameter("brows", float(lk.get("brows", 1.0)))
	m.set_shader_parameter("stubble", BEARDS.get(lk.get("beard", "none"), BEARDS.none)[1]); m.set_shader_parameter("scalp", HAIR.get(lk.get("style", "short"), HAIR.short)[2]); m.set_shader_parameter("fade", HAIR.get(lk.get("style", "short"), HAIR.short)[3]); m.set_shader_parameter("freckles", float(lk.get("freckles", 0.0))); m.set_shader_parameter("paint", int(lk.get("paint", 0)))
	m.set_shader_parameter("masked", 1.0 if lk.get("masked", false) else 0.0); m.set_shader_parameter("lipstick", 1.0 if lk.has("lips") else 0.0); m.set_shader_parameter("lipcol", Color(lk.get("lips", "a02030")))

## Moves the face: how shut the eyes are, where they look (right, up, in radians), and how open the mouth is.
static func live(n: Node3D, v: Vector4, smile := 0.0) -> void:
	var m: ShaderMaterial = n.get_meta("skin"); m.set_shader_parameter("live", v); m.set_shader_parameter("smile", smile); (n.get_meta("eye") as ShaderMaterial).set_shader_parameter("live", v)

static func hair_mat(lk: Dictionary, beard := false) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = _res("res://shaders/hair.gdshader"); m.set_shader_parameter("tex", _res("res://assets/people/strands.webp")); var h := Color(lk.get("hair", "2b1d14")); m.set_shader_parameter("hair", h); var g: Array = lk.get("face", []); m.set_shader_parameter("wide", float(g[12]) if g.size() > 12 else 0.0)
	m.set_shader_parameter("top", HATS.get(lk.get("under", ""), 9.0) if not beard else 9.0); return m

## Hair above this height is tucked away under each kind of hat.
const HATS := {"helmet": -0.085, "beret": -0.062, "cap": -0.068}

static func _hair(n: String, far: bool) -> ArrayMesh:
	var k := "hair_%s%s" % [n, far]
	if not parts.has(k): var src: ArrayMesh = load("res://assets/people/hair_%s.res" % n); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(1 if far else 0)); parts[k] = m
	return parts[k]

static func seat(body: String) -> Transform3D: # from the scans to the soldier's neck joint
	return Transform3D(Basis.from_scale(Vector3.ONE * 1.018), Vector3(0, .2757, .0081)) if body == "man" else Transform3D(Basis.from_scale(Vector3.ONE * .967), Vector3(0, .27, .0077))

static func head(lk: Dictionary) -> Node3D:
	var n := Node3D.new(); n.transform = seat(lk.get("body", "man")); var m := skin_mat(lk); n.set_meta("skin", m)
	for e in [["near", 0.0, 5.0], ["mid", 5.0, 22.0], ["far", 22.0, 420.0]]:
		var mi := MeshInstance3D.new(); mi.mesh = _part(e[0]); mi.material_override = m; mi.visibility_range_begin = e[1]; mi.visibility_range_end = e[2]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[0] == "mid" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	var ey := MeshInstance3D.new(); ey.mesh = _part("eyes"); var em := ShaderMaterial.new(); em.shader = _res("res://shaders/eye.gdshader"); em.set_shader_parameter("iris", Color(lk.get("eyes", "5a3a22"))); em.set_shader_parameter("male", m.get_shader_parameter("male")); ey.material_override = em; n.set_meta("eye", em); live(n, Vector4(0.1, 0, 0, 0)); ey.visibility_range_end = 22.0; ey.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(ey); n.set_meta("eye", em)
	var grown := []; var st: Array = HAIR.get(lk.get("style", "short"), HAIR.short); if st[1] != "": grown.append([st[1], hair_mat(lk)])
	if BEARDS.get(lk.get("beard", "none"), BEARDS.none)[2]: grown.append(["beard", hair_mat(lk, true)])
	if lk.get("masked", false): grown = [] # tucked into the mask
	n.set_meta("hair", grown.map(func(g): return g[1]))
	for g in grown:
		for far in [false, true]:
			var mi := MeshInstance3D.new(); mi.mesh = _hair(g[0], far); mi.material_override = g[1]; mi.visibility_range_begin = 7.0 if far else 0.0; mi.visibility_range_end = 90.0 if far else 7.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; n.add_child(mi)
	return n

## A cap or a beret, in the head's own space (0 is the top of the head, forward is -z).
static func hat(kind: String, col: Color, badge: Color) -> MeshInstance3D:
	var key := "%s%s%s" % [kind, col, badge]
	if parts.has(key): return parts[key].instantiate()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var N := 40; var rows := []
	var ring := func(y: float, x: float, zf: float, zb: float, tilt: float, off := Vector3.ZERO) -> Array:
		var r := []
		for i in N: var a := TAU * i / N; var c := -cos(a); var z := -.028 + c * (zf if c < 0 else zb); r.append(Vector3(sin(a) * x, y + (z + .028) * tilt, z) + off)
		return r
	var B := Vector3(.022, 0, .006)
	if kind == "cap": rows = [ring.call(-.066, .080, .112, .100, -.10), ring.call(-.063, .0835, .116, .104, -.10), ring.call(-.045, .0835, .114, .104, -.06), ring.call(-.020, .078, .102, .096, 0.0), ring.call(-.004, .064, .082, .080, 0.0), ring.call(.004, .042, .054, .054, 0.0), ring.call(.0075, .016, .02, .02, 0.0), ring.call(.0080, .002, .002, .002, 0.0)]
	else: rows = [ring.call(-.064, .080, .112, .100, -.14), ring.call(-.062, .0835, .116, .104, -.14), ring.call(-.046, .084, .116, .104, -.14), ring.call(-.040, .098, .124, .114, -.10, B), ring.call(-.026, .106, .126, .118, -.10, B * 1.4), ring.call(-.006, .100, .116, .110, -.08, B * 1.3), ring.call(.008, .074, .088, .084, -.05, B), ring.call(.014, .038, .045, .045, -.03, B * .8), ring.call(.0155, .002, .002, .002, 0.0, B * .7)]
	if kind == "beret": # it folds down over the right ear
		for r in range(3, rows.size()): for i in N: var p: Vector3 = rows[r][i]; p.y -= smoothstep(.02, .13, p.x) * .042 - smoothstep(0.0, -.10, p.x) * .006; rows[r][i] = p
	for r in rows.size() - 1:
		for i in N:
			var j := (i + 1) % N; for q in [rows[r][i], rows[r + 1][i], rows[r][j], rows[r][j], rows[r + 1][i], rows[r + 1][j]]: st.set_color(Color.WHITE if kind == "cap" or r > 1 else Color(.35, .35, .35)); st.add_vertex(q)
	if kind == "cap":
		for s in [0.0, .0028]: # the peak, both sides
			var g := []
			for u in 13:
				var a := lerpf(-1.12, 1.12, u / 12.0); var e := []
				for w in 5: var f := w / 4.0; var len_ := .080 * pow(maxf(0, cos(a * 1.25)), .6); e.append(Vector3(sin(a) * (.0835 + len_ * .12 * f), -.0535 - s - f * .012 - absf(sin(a)) ** 2 * .012, -.028 - cos(a) * .116 - len_ * f))
				g.append(e)
			for u in 12: for w in 4:
				var q := [g[u][w], g[u + 1][w], g[u][w + 1], g[u + 1][w], g[u + 1][w + 1], g[u][w + 1]]; if s > 0: q.reverse()
				for z in q: st.set_smooth_group(1 if s > 0 else 2); st.set_color(Color(.85, .85, .85)); st.add_vertex(z)
	var bx := Vector3(-.034, -.030, -.137) if kind == "beret" else Vector3(0, -.028, -.1345); st.set_smooth_group(-1) # badge
	for i in 6: var a := TAU * i / 6; var c := TAU * (i + 1) / 6; for q in [bx, bx + Vector3(cos(c) * .011, sin(c) * .014, .002), bx + Vector3(cos(a) * .011, sin(a) * .014, .002)]: st.set_color(badge.srgb_to_linear() / col.srgb_to_linear()); st.add_vertex(q)
	st.index(); st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := StandardMaterial3D.new(); m.albedo_color = col; m.vertex_color_use_as_albedo = true; m.roughness = .92; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true; m.normal_texture = _felt(); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 14; m.normal_scale = .5; mi.material_override = m; mi.visibility_range_end = 420.0; var keep := PackedScene.new(); keep.pack(mi); parts[key] = keep; return mi

static func _felt() -> Texture2D:
	if not parts.has("felt"): var f := FastNoiseLite.new(); f.frequency = .12; var t := NoiseTexture2D.new(); t.width = 256; t.height = 256; t.seamless = true; t.as_normal_map = true; t.bump_strength = 3.0; t.noise = f; parts.felt = t
	return parts.felt
