class_name Checkpoint
extends Node3D
## Thunder R, first scene: a wet checkpoint after a storm.
## A test on its own, opened from the title screen: it has nothing to do with the world or the save. art/scene1 is where it was first made.
const ROAD := -6.9
var sun_to := Vector3(0.66, 0.40, -0.64).normalized()
var cam: Camera3D; var env: Environment; var sun: DirectionalLight3D; var noise_t: Texture2D
var VIEWS := {"hero": [Vector3(-1.5, 1.62, -13.6), Vector3(-3.55, 1.72, -2.0), 52.0], "car": [Vector3(-3.6, 1.35, -12.4), Vector3(-6.6, 0.95, -7.2), 40.0], "post": [Vector3(-3.4, 1.7, -8.6), Vector3(0.7, 1.75, -2.0), 55.0], "soldier": [Vector3(-3.0, 1.62, -9.1), Vector3(-2.35, 1.36, -6.6), 34.0], "sun": [Vector3(-9.6, 1.35, 0.5), Vector3(-6.2, 2.2, -5.0), 62.0], "gun": [Vector3(-3.2, 1.66, -14.0), Vector3(-5.2, 1.45, -6.0), 62.0], "road": [Vector3(-7.4, 1.5, -26.0), Vector3(-6.2, 2.4, 0.0), 60.0]}

func tex(n: String) -> Texture2D: return load("res://assets/scene/tex/%s.jpg" % n)
func sh(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/scene/%s.gdshader" % n)
	for k in p: m.set_shader_parameter(k, p[k])
	return m
func three(m: ShaderMaterial, pre: String, t: String) -> void:
	for e in [["d", "diff"], ["n", "nor"], ["a", "arm"]]: m.set_shader_parameter(pre + "_" + e[0], tex(t + "_" + e[1]))
func noise2(sz: int, fr: float, oct: int, type := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, sd := 3) -> ImageTexture:
	var n := FastNoiseLite.new(); n.noise_type = type; n.frequency = fr; n.fractal_octaves = oct; n.seed = sd; var im := n.get_seamless_image(sz, sz); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func noise3(sz: int, fr: float, oct: int, cell: bool, sd: int) -> ImageTexture3D:
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_CELLULAR if cell else FastNoiseLite.TYPE_PERLIN; n.frequency = fr; n.fractal_octaves = oct; n.seed = sd
	if cell: n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE; n.fractal_type = FastNoiseLite.FRACTAL_FBM
	var a := n.get_seamless_image_3d(sz, sz, sz, cell); var t := ImageTexture3D.new(); t.create(a[0].get_format(), sz, sz, sz, false, a); return t
## The player's own arms and rifle: cut from the soldier, so they always match.
func _sky() -> void:
	env = Environment.new(); var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var s3 := [load("res://assets/world/cloud_shape.res"), load("res://assets/world/cloud_detail.res")]; var m := sh("sky", {"shape": s3[0], "detail": s3[1], "weather": noise2(512, 0.010, 5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 12), "sun_dir": sun_to})
	var sky := Sky.new(); sky.sky_material = m; sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 1.0; env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.12; env.tonemap_white = 8.0
	env.ssao_enabled = true; env.ssao_radius = 1.2; env.ssao_intensity = 2.6; env.ssil_enabled = true; env.ssil_intensity = 0.8; env.ssr_enabled = true; env.ssr_max_steps = 96; env.ssr_fade_in = 0.1
	env.sdfgi_enabled = true; env.sdfgi_use_occlusion = true; env.sdfgi_min_cell_size = 0.15; env.sdfgi_cascades = 4; env.sdfgi_bounce_feedback = 0.4; env.sdfgi_energy = 1.0
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.3; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.0055; env.volumetric_fog_albedo = Color(0.90, 0.92, 0.95); env.volumetric_fog_anisotropy = 0.62; env.volumetric_fog_length = 90; env.volumetric_fog_ambient_inject = 0.35; env.volumetric_fog_sky_affect = 0.0
	env.fog_enabled = true; env.fog_light_color = Color(0.55, 0.61, 0.67); env.fog_density = 0.00085; env.fog_sun_scatter = 0.18; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.55
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.04
	sun = DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(sun_to * 10, Vector3.ZERO); sun.light_color = Color(1.0, 0.90, 0.77); sun.light_energy = 3.6; sun.light_angular_distance = 0.55; sun.shadow_enabled = true; sun.shadow_bias = 0.02; sun.shadow_normal_bias = 0.6; sun.directional_shadow_max_distance = 130; sun.directional_shadow_split_1 = 0.06; sun.directional_shadow_split_2 = 0.17; sun.directional_shadow_split_3 = 0.42; sun.directional_shadow_blend_splits = true; sun.light_volumetric_fog_energy = 1.4; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY

var hn: FastNoiseLite; var ground_m: ShaderMaterial
func height(x: float, z: float) -> float:
	if hn == null: hn = FastNoiseLite.new(); hn.frequency = 0.006; hn.fractal_octaves = 5; hn.seed = 4
	var d := absf(x - ROAD); var r := Vector2(x + 2.0, z).length(); var h := 0.0
	var pad := 1.0 - smoothstep(6.0, 9.5, Vector2(x * 0.85, z + 1.5).length()); var off := smoothstep(3.4, 9.0, d) * (1.0 - pad)
	h += -0.42 * smoothstep(3.6, 5.4, d) * (1.0 - smoothstep(5.6, 8.5, d)) * (1.0 - pad); h += hn.get_noise_2d(x * 5.0, z * 5.0) * 0.55 * off + hn.get_noise_2d(x * 26.0, z * 26.0) * 0.10 * off
	h += smoothstep(26.0, 420.0, r) * (hn.get_noise_2d(x + 300, z) * 60.0 + 26.0) * smoothstep(5.0, 60.0, d) + smoothstep(250.0, 900.0, r) * 75.0 * (0.6 + hn.get_noise_2d(x * 0.6, z * 0.6 + 90))
	return h - 0.012 * minf(d, 3.2)

func _ground() -> void:
	var n := 420; var st := PackedVector3Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array(); var c := []
	for i in n + 1: var t := 2.0 * i / n - 1.0; c.append(signf(t) * (absf(t) * 34.0 + pow(absf(t), 5.0) * 1500.0))
	for j in n + 1:
		for i in n + 1:
			var x: float = c[i] - 3.0; var z: float = c[j] - 5.0; st.append(Vector3(x, height(x, z), z)); var e := maxf(0.15, absf(c[i]) * 0.02); nn.append(Vector3(height(x - e, z) - height(x + e, z), 2 * e, height(x, z - e) - height(x, z + e)).normalized())
	for j in n:
		for i in n: var a := j * (n + 1) + i; ix.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = st; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var m := sh("ground", {"noise": noise_t, "road_x": ROAD}); ground_m = m; three(m, "road", "asphalt_02"); three(m, "mud", "brown_mud_leaves_01"); three(m, "grav", "gravel_road"); three(m, "gras", "sparse_grass"); three(m, "rock", "cracked_concrete_wall")
	me.surface_set_material(0, m); var mi := MeshInstance3D.new(); mi.mesh = me; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(mi)

func std(t: String, sc: float, tint := Color.WHITE, metal := 0.0, rough := 1.0, nrm := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = tex(t + "_diff"); m.albedo_color = tint; m.normal_enabled = true; m.normal_texture = tex(t + "_nor"); m.normal_scale = nrm; m.roughness_texture = tex(t + "_arm"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = rough; m.ao_enabled = true; m.ao_texture = tex(t + "_arm"); m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.metallic = metal; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * sc; m.uv1_triplanar_sharpness = 6.0; return m
func skin(c: Color, ro: float, me := 0.0, ex := {}) -> ShaderMaterial:
	var p := {"base": c, "rough": ro, "metal": me, "noise": noise_t, "mud_d": tex("brown_mud_leaves_01_diff"), "mud_n": tex("brown_mud_leaves_01_nor")}; p.merge(ex, true); return sh("skin", p)
func glass(c: Color, ro := 0.04) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = ro; m.metallic = 0.0; m.metallic_specular = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
func lamp(c: Color, e: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; return m
func dress(root: Node, by: Dictionary) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		for i in mi.mesh.get_surface_count():
			var k: String = mi.mesh.surface_get_material(i).resource_name
			if by.has(k): mi.set_surface_override_material(i, by[k])

func _post() -> void:
	var p: Node3D = load("res://assets/scene/made/guardpost.glb").instantiate(); add_child(p); _solid(p); dress_post(p)
	for e in [[Vector3(-0.02, 2.36, -2.62), 0.7, 4.0], [Vector3(-0.6, 2.22, -0.2), 1.1, 6.0]]: var l := OmniLight3D.new(); l.position = e[0]; l.light_color = Color(1.0, 0.70, 0.40); l.light_energy = e[1]; l.omni_range = e[2]; l.shadow_enabled = true; l.light_size = 0.05; add_child(l)

## Paints a guard post. The main world uses it as well.
func dress_post(p: Node3D) -> void:
	var wall := sh("wall", {"noise": noise_t, "tint": Color(0.86, 0.86, 0.79)}); three(wall, "br", "red_brick_03"); three(wall, "pl", "cracked_concrete_wall")
	var ins := std("cracked_concrete_wall", 0.4, Color(0.72, 0.78, 0.68))
	dress(p, {"wall": wall, "brick": std("red_brick_03", 0.55, Color(0.95, 0.82, 0.76)), "concrete": std("concrete_wall_008", 0.42, Color(0.72, 0.73, 0.72)), "tin": std("rusty_corrugated_iron", 0.4, Color(0.75, 0.72, 0.70), 0.35, 0.85, 0.4), "rust": std("rusty_metal_02", 0.9, Color(0.42, 0.40, 0.40), 0.45), "door": skin(Color(0.10, 0.14, 0.09), 0.5, 0.0, {"wear": 0.9, "dust": 0.25, "mud": 0.7, "mud_h": 0.55, "under": Color(0.20, 0.10, 0.06)}), "wood": std("weathered_planks", 0.7, Color(0.75, 0.68, 0.6)), "glass": glass(Color(0.10, 0.12, 0.12, 0.38), 0.10),
		"sack": _sack(), "black": skin(Color(0.022, 0.022, 0.024), 0.6), "white": skin(Color(0.55, 0.54, 0.50), 0.55, 0.0, {"dust": 0.6, "wear": 0.7, "under": Color(0.22, 0.11, 0.07)}), "redpaint": skin(Color(0.45, 0.03, 0.022), 0.45, 0.0, {"wear": 0.7, "dust": 0.3}), "bulb": lamp(Color(1.0, 0.68, 0.36), 7.0), "steel": skin(Color(0.17, 0.175, 0.17), 0.5, 0.55, {"dust": 0.4, "wear": 0.6, "under": Color(0.22, 0.11, 0.06)}), "paper": std("weathered_planks", 0.2, Color(1.0, 0.92, 0.72)), "inside": ins})

func _sack() -> StandardMaterial3D:
	# woven cloth: threads over and under, drawn once
	var s := 256; var im := Image.create(s, s, true, Image.FORMAT_RGB8); var hh := Image.create(s, s, true, Image.FORMAT_L8); var r := RandomNumberGenerator.new(); r.seed = 2
	for y in s:
		for x in s: var u := x / 8.0; var v := y / 8.0; var over := (int(u) + int(v)) % 2 == 0; var t := absf(sin((v if over else u) * PI)); var k := 0.45 + 0.55 * t + r.randf_range(-0.08, 0.08); hh.set_pixel(x, y, Color(k, k, k)); im.set_pixel(x, y, Color(0.50, 0.44, 0.33) * k)
	hh.bump_map_to_normal_map(3.0); im.generate_mipmaps(); hh.generate_mipmaps(); var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.normal_enabled = true; m.normal_texture = ImageTexture.create_from_image(hh); m.roughness = 0.95; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 6.0
	m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.detail_albedo = noise_t; m.uv2_triplanar = true; m.uv2_scale = Vector3.ONE * 0.5; return m

func _car() -> void:
	var c: Node3D = load("res://assets/scene/made/ridgeback.glb").instantiate(); add_child(c); c.position = Vector3(-6.05, -0.012, -7.6); c.rotation.y = 0.30
	var g := {"mud": 0.95, "mud_h": 0.86, "dust": 0.30}
	_solid(c)
	dress(c, {"paint": skin(Color(0.115, 0.135, 0.062), 0.42, 0.0, g.merged({"coat": 0.55, "wear": 0.55})), "plastic": skin(Color(0.022, 0.022, 0.023), 0.62, 0.0, g), "rubber": skin(Color(0.020, 0.019, 0.018), 0.86, 0.0, {"mud": 0.62, "mud_h": 1.0, "dust": 0.55, "grain": 0.3}), "steel": skin(Color(0.050, 0.050, 0.052), 0.5, 0.35, g.merged({"wear": 0.8})), "bright": skin(Color(0.72, 0.72, 0.74), 0.16, 1.0, {"dust": 0.15}), "glass": glass(Color(0.020, 0.026, 0.026, 0.42)), "lens": glass(Color(0.85, 0.92, 1.0, 0.07), 0.02), "red": skin(Color(0.42, 0.012, 0.010), 0.14, 0.0, {"coat": 1.0}), "amber": skin(Color(0.78, 0.26, 0.015), 0.14, 0.0, {"coat": 1.0}), "seat": skin(Color(0.050, 0.046, 0.040), 0.85), "under": skin(Color(0.022, 0.020, 0.018), 0.92, 0.0, {"mud": 0.9, "mud_h": 1.2, "dust": 0.5}), "rim": skin(Color(0.045, 0.047, 0.050), 0.42, 0.5, {"mud": 0.55, "mud_h": 0.95, "dust": 0.35, "wear": 0.5}), "canvas": _sack(), "plate": skin(Color(0.62, 0.62, 0.58), 0.4, 0.0, {"mud": 0.6, "mud_h": 1.5, "dust": 0.5})})
	for i in 4: # wheels are modelled round their own middle, so tell the dirt where the hub is
		var w: MeshInstance3D = c.find_child("w%d" % i, true, false); w.rotation.x = i * 1.3
		if i < 2: w.rotation.y = 0.34

func _soldier() -> void:
	var s: Node3D = load("res://assets/scene/pack/man_game.glb").instantiate(); add_child(s); s.position = Vector3(-2.35, height(-2.35, -6.6), -6.6); s.rotation.y = PI + 0.55
	var ap: AnimationPlayer = s.find_child("AnimationPlayer", true, false); ap.get_animation("idle").loop_mode = Animation.LOOP_LINEAR; ap.play("idle"); s.find_child("weapon_socket", true, false).add_child(load("res://assets/scene/pack/ar15_low.glb").instantiate())
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var b := StaticBody3D.new(); b.set_meta("man", true); var q := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = 0.28; cp.height = 1.8; q.shape = cp; q.position.y = 0.9; b.add_child(q); s.add_child(b)

func prop(p: String, at: Vector3, yaw := 0.0, tilt := Vector3.ZERO, sc := 1.0) -> Node3D:
	var n: Node3D = load(p).instantiate(); add_child(n); n.position = at; n.rotation = tilt + Vector3(0, yaw, 0); n.scale = Vector3.ONE * sc
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	_solid(n); return n
func _props() -> void:
	var P := "res://assets/scene/props/%s/%s.gltf"; var b := P % ["concrete_road_barrier", "concrete_road_barrier"]
	for e in [[-3.3, -10.6, 0.25], [-3.05, -12.3, 0.08], [-10.9, -9.0, 1.45], [-10.7, -2.4, 1.6], [-3.1, 4.0, 1.5]]: prop(b, Vector3(e[0], height(e[0], e[1]), e[1]), e[2])
	for e in [[3.75, -2.75, 0.3], [4.3, -2.95, 1.9], [4.05, -3.45, 4.0]]: prop(P % ["Barrel_01", "Barrel_01"], Vector3(e[0], height(e[0], e[1]), e[1]), e[2])
	prop(P % ["metal_jerrycan_green", "metal_jerrycan_green"], Vector3(-1.15, 0.0, -3.0), 0.5); prop(P % ["metal_jerrycan_green", "metal_jerrycan_green"], Vector3(-1.55, 0.0, -2.92), 0.9)
	prop(P % ["ammo_box", "ammo_box"], Vector3(2.35, 0.02, -5.35), 0.6, Vector3.ZERO, 1.6); prop(P % ["dead_tree_trunk", "dead_tree_trunk"], Vector3(8.0, height(8.0, -11.0), -11.0), 0.8, Vector3.ZERO, 1.7)

func _plants() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7; var gm: Array[Mesh] = []
	for f in ["grass_medium_02", "grass_medium_01"]:
		var n: Node = load("res://assets/scene/props/%s/%s.gltf" % [f, f]).instantiate(); var m := sh("grass", {"col": load("res://assets/scene/props/%s/textures/%s_diff_1k.jpg" % [f, f]), "noise": noise_t})
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh.get_aabb().size.y < 0.15 or mi.mesh.surface_get_array_index_len(0) > 1100: continue # the lush ones have thousands of triangles each
			var q: ArrayMesh = mi.mesh.duplicate(); q.surface_set_material(0, m); gm.append(q)
		n.free()
	var im := noise_t.get_image(); im.decompress() if im.is_compressed() else null
	var at := func(x: float, z: float) -> float: return im.get_pixel(posmod(int(x * 0.021 * 1024), 1024), posmod(int(z * 0.021 * 1024), 1024)).r
	var cells := {}
	for i in 150000:
		var a := r.randf() * TAU; var d := 1.0 + pow(r.randf(), 0.70) * 46.0; var x := -3.0 + cos(a) * d; var z := -6.0 + sin(a) * d; var rd := absf(x - ROAD)
		if rd < 3.7 or (rd < 4.6 and r.randf() < 0.75): continue
		var pad := Vector2(x * 0.85, z + 1.5).length(); if pad < 6.2 or (pad < 9.0 and r.randf() > (pad - 6.2) / 4.0): continue
		if at.call(x, z) > 0.60 and r.randf() < 0.85: continue
		var k := [int(floor(x / 14)), int(floor(z / 14)), r.randi() % gm.size()]; if not cells.has(k): cells[k] = []
		var s := r.randf_range(0.8, 1.7); cells[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.8, 1.5), s)), Vector3(x, height(x, z) - 0.02, z)))
	for k in cells: _many(gm[k[2]], cells[k], 34.0, false)
	var fir: Array[Mesh] = []
	for i in 3:
		if not ResourceLoader.exists("res://assets/scene/made/fir%d_col.png" % i): continue
		var m := sh("tree", {"col": load("res://assets/scene/made/fir%d_col.png" % i), "nor": load("res://assets/scene/made/fir%d_nor.png" % i)}); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in 4:
			var b := Basis(Vector3.UP, q * PI / 4); var v := [[-0.3333, 1.0, 0, 0], [0.3333, 1.0, 1, 0], [0.3333, 0.0, 1, 1], [-0.3333, 0.0, 0, 1]]
			for j in [0, 1, 2, 0, 2, 3]: st.set_uv(Vector2(v[j][2], v[j][3])); st.set_normal(b * Vector3(0, 0, 1)); st.add_vertex(b * Vector3(v[j][0], v[j][1], 0))
		st.set_material(m); fir.append(st.commit())
	if fir.is_empty(): return
	var tc := {}
	for i in 9000:
		var a := r.randf() * TAU; var d := 24.0 + pow(r.randf(), 0.75) * 420.0; var x := -3.0 + cos(a) * d; var z := -6.0 + sin(a) * d
		if absf(x - ROAD) < 11.0 + d * 0.02 or im.get_pixel(posmod(int(x * 4), 1024), posmod(int(z * 4), 1024)).r < 0.44: continue
		var k := [int(floor(x / 90)), int(floor(z / 90)), r.randi() % fir.size()]; if not tc.has(k): tc[k] = []
		var s := r.randf_range(8.0, 17.0); tc[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, height(x, z) - 0.25, z)))
	for k in tc: _many(fir[k[2]], tc[k], 0.0, true)
func _many(me: Mesh, tr: Array, far: float, shadow: bool) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = tr.size(); var c := Vector3.ZERO
	for t in tr: c += t.origin / tr.size()
	for i in tr.size(): var t: Transform3D = tr[i]; t.origin -= c; mm.set_instance_transform(i, t)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = c; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far > 0: n.visibility_range_end = far + 10; n.visibility_range_end_margin = 8; n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(n)

## 0 low (for the slower PC), 1 medium, 2 high
var quality := 2
func set_quality(q: int) -> void:
	quality = q; ground_m.set_shader_parameter("wet", [0.3, 0.35, 0.75][q]) # without bounced light the damp ground would shine like ice
	var vp := get_viewport(); env.sdfgi_enabled = q == 2; env.ssil_enabled = q == 2; env.ssr_enabled = q > 0; env.ssao_enabled = q > 0; env.volumetric_fog_enabled = q > 0; env.glow_enabled = true
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = [0.67, 0.85, 1.0][q]; vp.use_taa = q > 0; vp.msaa_3d = Viewport.MSAA_DISABLED if q > 0 else Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = [60, 100, 130][q]
	(env.sky.sky_material as ShaderMaterial).set_shader_parameter("steps", [20, 32, 46][q]); vp.mesh_lod_threshold = [4.0, 2.0, 1.0][q]

## Things you cannot walk or shoot through.
func _solid(root: Node3D) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var b := StaticBody3D.new(); b.set_meta("metal", root.name.to_lower().contains("ridge") or root.name.to_lower().contains("barrel") or root.name.to_lower().contains("jerry")); var c := CollisionShape3D.new(); c.shape = mi.mesh.create_trimesh_shape(); (c.shape as ConcavePolygonShape3D).backface_collision = true; b.add_child(c); mi.add_child(b)
func _floor() -> void:
	var n := 401; var h := HeightMapShape3D.new(); h.map_width = n; h.map_depth = n; var d := PackedFloat32Array(); d.resize(n * n)
	for j in n: for i in n: d[j * n + i] = height(i - 200.0, j - 200.0)
	h.map_data = d; var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = h; b.add_child(c); add_child(b)
	var ft := StaticBody3D.new(); var fc := CollisionShape3D.new(); fc.shape = WorldBoundaryShape3D.new(); ft.position.y = -30.0; ft.add_child(fc); add_child(ft)

## Steel plates down the road, to shoot at. They fall over and stand up again.
var plates: Array = []
func _targets() -> void:
	var m := std("rusty_metal_02", 1.6, Color(0.62, 0.60, 0.57), 0.6, 0.8)
	for e in [[1.8, 24.0], [-1.6, 42.0], [1.4, 70.0], [-1.9, 110.0], [0.6, 165.0]]:
		var at := Vector3(ROAD + e[0], 0, -7.0 + e[1]); at.y = height(at.x, at.z); var p := Node3D.new(); add_child(p); p.position = at
		var b := StaticBody3D.new(); p.add_child(b); b.set_meta("plate", plates.size())
		for s in [[Vector3(0, 0.95, 0), Vector3(0.44, 0.74, 0.02)], [Vector3(0, 1.45, 0), Vector3(0.22, 0.26, 0.02)], [Vector3(0, 0.29, 0.01), Vector3(0.07, 0.58, 0.05)], [Vector3(0, 0.03, 0), Vector3(0.6, 0.05, 0.4)]]:
			var mi := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = s[1]; mi.mesh = bx; mi.material_override = m; mi.position = s[0]; b.add_child(mi)
			var c := CollisionShape3D.new(); var sh_ := BoxShape3D.new(); sh_.size = s[1]; c.shape = sh_; c.position = s[0]; b.add_child(c)
		plates.append({"b": b, "t": 0.0, "hits": 0})

# ------------------------------------------------------------ the player
const SIT := Vector3(-0.37, 0.150, -0.115)   # where the eye is, measured from the gun (which points along +X)
const HIP := Vector3.ZERO
var me: CharacterBody3D; var arms: Node3D; var home: Transform3D; var flash: OmniLight3D; var burn: MeshInstance3D
var yaw := 0.0; var pitch := 0.0; var aim := 0.0; var walk := 0.0; var kick := Vector2.ZERO; var sway := Vector2.ZERO; var wait := 0.0; var ammo := 30; var load_t := 0.0; var tall := 1.66; var flash_t := 0.0; var hits := 0; var shots := 0
var ready_ := false; var hush := OS.get_environment("THUNDER_BACKGROUND") != ""; var scope: Control; var paused: Control; var holes: Array = []; var brass: Array = []; var snd: Array = []; var snd_i := 0; var step_t := 0.0
var fps_l: Label; var ammo_l: Label; var tip: Label; var cover: ColorRect

func _ready() -> void:
	get_tree().auto_accept_quit = false; Look.start(); var l := CanvasLayer.new(); l.layer = 5; add_child(l); cover = ColorRect.new(); cover.color = Color("0d1114"); cover.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(cover)
	var t := Label.new(); t.text = "CHECKPOINT"; t.set_anchors_preset(Control.PRESET_FULL_RECT); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; t.add_theme_font_size_override("font_size", 44); t.add_theme_color_override("font_color", Color("e8c15a")); cover.add_child(t)
	cam = Camera3D.new(); add_child(cam)
	noise_t = noise2(1024, 0.012, 6)
	for f in [_sky, _ground, _floor, _post, _car, _soldier, _props, _targets, _plants, _player, _hud]:
		await get_tree().process_frame
		if not is_inside_tree(): return
		var t0 := Time.get_ticks_msec(); f.call(); if OS.is_debug_build(): print("checkpoint ", f.get_method(), " ", Time.get_ticks_msec() - t0, " ms")
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH); RenderingServer.environment_set_volumetric_fog_volume_size(96, 64)
	set_quality([0, 2, 2, 2][Look.quality]) # it is a small place, so there is room for High
	for i in 8: await get_tree().process_frame
	ready_ = true; _grab(true); create_tween().tween_property(cover, "modulate:a", 0.0, 0.7); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _exit_tree() -> void: # the game's own settings again
	RenderingServer.directional_soft_shadow_filter_set_quality(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")); RenderingServer.environment_set_volumetric_fog_volume_size(ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_size"), ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_depth"))
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST: get_tree().quit()
	elif w == NOTIFICATION_APPLICATION_FOCUS_OUT and ready_ and not hush: _pause(true)
func _grab(on: bool) -> void:
	if not hush: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _player() -> void:
	me = CharacterBody3D.new(); var c := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = 0.27; cp.height = 1.75; c.shape = cp; c.position.y = 0.875; me.add_child(c); add_child(me); me.floor_max_angle = deg_to_rad(52); me.floor_snap_length = 0.4
	var v: Array = VIEWS.gun; me.position = Vector3(v[0].x, height(v[0].x, v[0].z) + 0.02, v[0].z); var d: Vector3 = v[1] - v[0]; yaw = atan2(-d.x, -d.z); pitch = asin(d.normalized().y)
	cam.near = 0.02; cam.far = 4000; cam.fov = v[2]; cam.reparent(me); cam.position = Vector3(0, tall, 0); cam.make_current(); var ca := CameraAttributesPractical.new(); cam.attributes = ca
	arms = Node3D.new(); cam.add_child(arms); var mi := MeshInstance3D.new(); mi.mesh = load("res://assets/scene/pack/arms.res"); var m := StandardMaterial3D.new(); var P := "res://assets/scene/pack/man_high_man_high_"
	m.albedo_texture = load(P + "color.jpg"); m.normal_enabled = true; m.normal_texture = load(P + "normal.jpg"); m.roughness_texture = load(P + "orm.jpg"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.metallic = 1.0; m.metallic_texture = load(P + "orm.jpg"); m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; m.ao_enabled = true; m.ao_texture = load(P + "orm.jpg"); mi.material_override = m; arms.add_child(mi)
	arms.add_child(load("res://assets/scene/pack/ar15.glb").instantiate()); var eye := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), SIT); home = Transform3D(Basis.from_euler(Vector3(0.0, 0.03, 0.0)), Vector3.ZERO) * eye.affine_inverse(); arms.transform = home
	flash = OmniLight3D.new(); flash.light_color = Color(1.0, 0.72, 0.36); flash.omni_range = 9.0; flash.light_energy = 0.0; flash.position = Vector3(0.68, 0.0, 0.0); arms.add_child(flash)
	burn = MeshInstance3D.new(); var q := SurfaceTool.new(); q.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4 # a ragged star of burning gas
	for i in 9: var a := TAU * i / 9.0; var o := Vector3(0, cos(a), sin(a)); var s := Vector3(0, -sin(a), cos(a)); var L := r.randf_range(0.05, 0.12); for p in [Vector3.ZERO + s * 0.012, Vector3.ZERO - s * 0.012, o * L + Vector3(r.randf_range(0.03, 0.12), 0, 0)]: q.add_vertex(p)
	burn.mesh = q.commit(); var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(6.0, 3.4, 1.2, 0.8); bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.cull_mode = BaseMaterial3D.CULL_DISABLED; burn.material_override = bm; burn.position = Vector3(0.565, 0, 0); burn.visible = false; arms.add_child(burn)
	for w: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false): w.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 8: var s := AudioStreamPlayer.new(); s.bus = "Guns"; add_child(s); snd.append(s)

func play(k: String, db := 0.0, rate := 1.0) -> void: var s: AudioStreamPlayer = snd[snd_i]; snd_i = (snd_i + 1) % snd.size(); s.stream = Sfx.get_sound(k); s.bus = Prefs.bus(k); s.volume_db = db; s.pitch_scale = rate; s.play()

func shoot() -> void:
	if ammo <= 0: play("click"); wait = 0.3; reload(); return
	ammo -= 1; shots += 1; wait = 0.092; flash_t = 0.045; play("rifle", -4.0, randf_range(0.96, 1.04)); kick += Vector2(randf_range(-0.35, 0.35), 1.0) * (0.55 if aim > 0.6 else 1.0)
	burn.rotation.x = randf() * TAU; burn.scale = Vector3.ONE * randf_range(0.7, 1.25)
	var spread := lerpf(0.012, 0.0004, aim) + walk * 0.01 * (1.0 - aim); var d := (-cam.global_basis.z + cam.global_basis.x * randf_range(-spread, spread) + cam.global_basis.y * randf_range(-spread, spread)).normalized()
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + d * 900.0); q.exclude = [me.get_rid()]; q.hit_back_faces = false; var h := get_world_3d().direct_space_state.intersect_ray(q)
	var c := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.0028; cy.bottom_radius = 0.0028; cy.height = 0.044; cy.radial_segments = 8; cy.rings = 1; c.mesh = cy; var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.86, 0.62, 0.25); cm.metallic = 1.0; cm.roughness = 0.25; c.material_override = cm; add_child(c); c.global_position = arms.global_transform * Vector3(0.02, 0.03, 0.035); brass.append([c, me.velocity + cam.global_basis.x * randf_range(1.6, 2.4) + Vector3(0, randf_range(1.2, 1.9), 0), Vector3(randf(), randf(), randf()).normalized(), 0.0])
	if h.is_empty(): return
	var o: Object = h.collider
	if o.has_meta("man"): return # he is on your side
	if o.has_meta("plate"): var p: Dictionary = plates[o.get_meta("plate")]; hits += 1; p.hits += 1; if p.t <= 0.0: p.t = 4.0; play("hit", -10.0 - cam.global_position.distance_to(h.position) * 0.05, randf_range(0.9, 1.1))
	_mark(h.position, h.normal, o)

var hole_m: StandardMaterial3D; var puff_m: StandardMaterial3D
func _mark(at: Vector3, n: Vector3, o: Object) -> void:
	if hole_m == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGBA8); var r := RandomNumberGenerator.new(); r.seed = 8
		for y in 64: for x in 64: var d := Vector2(x - 31.5, y - 31.5).length() / 32.0 + r.randf_range(-0.05, 0.05); im.set_pixel(x, y, Color(0.012, 0.011, 0.010, 1.0) if d < 0.3 else Color(0.30, 0.28, 0.25, clampf((0.95 - d) * 0.9, 0, 0.6)))
		im.generate_mipmaps(); hole_m = StandardMaterial3D.new(); hole_m.albedo_texture = ImageTexture.create_from_image(im); hole_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hole_m.roughness = 0.9
		var s := Image.create(64, 64, true, Image.FORMAT_RGBA8); for y in 64: for x in 64: s.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - Vector2(x - 31.5, y - 31.5).length() / 31.0, 0, 1), 1.6) * r.randf_range(0.7, 1.0)))
		puff_m = StandardMaterial3D.new(); puff_m.albedo_texture = ImageTexture.create_from_image(s); puff_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; puff_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; puff_m.vertex_color_use_as_albedo = true; puff_m.roughness = 1.0; puff_m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var h := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.045; h.mesh = q; h.material_override = hole_m; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (o as Node).add_child(h); var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT; h.global_transform = Transform3D(Basis.looking_at(-n, up), at + n * 0.004); holes.append(h)
	if holes.size() > 80: holes.pop_front().queue_free()
	var p := CPUParticles3D.new(); add_child(p); p.global_position = at + n * 0.03; var metal: bool = o.has_meta("plate") or o.get_meta("metal", false); var qm := QuadMesh.new(); qm.size = Vector2.ONE * (0.014 if metal else 0.22); p.mesh = qm; p.one_shot = true; p.explosiveness = 0.95; p.amount = 12 if metal else 9; p.lifetime = 0.35 if metal else 0.9; p.direction = n; p.spread = 50.0 if metal else 28.0; p.initial_velocity_min = 1.5 if metal else 0.4; p.initial_velocity_max = 6.0 if metal else 1.9; p.gravity = Vector3(0, -9.0 if metal else -0.6, 0); p.damping_min = 0.0 if metal else 1.2; p.damping_max = 0.0 if metal else 2.0
	if metal: var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(5.0, 2.6, 0.8); sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; p.material_override = sm
	else: p.material_override = puff_m; p.color = Color(0.42, 0.36, 0.29, 0.55); var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.9)); g.set_color(1, Color(1, 1, 1, 0)); p.color_ramp = g; var cu := Curve.new(); cu.add_point(Vector2(0, 0.3)); cu.add_point(Vector2(1, 1.0)); p.scale_amount_curve = cu
	p.emitting = true; get_tree().create_timer(1.4).timeout.connect(p.queue_free)

func reload() -> void: if load_t <= 0.0 and ammo < 30: load_t = 2.1; play("reload", -4.0)

func _unhandled_input(e: InputEvent) -> void:
	if not ready_: return
	if e.is_action_pressed("menu"): _pause(not paused.visible); return
	if paused.visible: return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or hush):
		var s: float = 0.0022 * cam.fov / 62.0; yaw = wrapf(yaw - e.relative.x * s, -PI, PI); pitch = clampf(pitch - e.relative.y * s, -1.45, 1.45); sway += e.relative * 0.00016
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_G: set_quality((quality + 1) % 3)

func _physics_process(dt: float) -> void:
	if not ready_: return
	var off := paused.visible; var v := Vector2.ZERO if off else Input.get_vector("left", "right", "fwd", "back"); var duck := not off and Input.is_action_pressed("crouch"); var run := not off and Input.is_action_pressed("run") and v.y < -0.3 and aim < 0.3 and not duck
	var sp := 5.6 if run else (1.4 if duck else (1.7 if aim > 0.5 else 2.9)); var w := Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y) * sp; var g := me.is_on_floor()
	me.velocity.x = lerpf(me.velocity.x, w.x, minf(1, dt * (11.0 if g else 2.0))); me.velocity.z = lerpf(me.velocity.z, w.z, minf(1, dt * (11.0 if g else 2.0))); me.velocity.y -= 9.8 * dt
	if g and not off and Input.is_action_just_pressed("jump"): me.velocity.y = 3.9
	var go := Vector3(me.velocity.x, 0, me.velocity.z) * dt # up kerbs and door steps
	if g and go.length() > 0.002 and me.test_move(me.global_transform, go):
		for rise in [0.16, 0.34]:
			var up := me.global_transform.translated(Vector3(0, rise, 0)); if not me.test_move(me.global_transform, Vector3(0, rise, 0)) and not me.test_move(up, go.normalized() * 0.12): me.global_position.y += rise; break
	me.move_and_slide(); walk = lerpf(walk, Vector2(me.velocity.x, me.velocity.z).length() / 5.6 if g else 0.0, minf(1, dt * 8))
	var c := Vector2(me.global_position.x + 3.0, me.global_position.z + 5.0); if c.length() > 185.0: c = c.limit_length(185.0); me.global_position.x = c.x - 3.0; me.global_position.z = c.y - 5.0
	tall = move_toward(tall, 1.05 if duck else 1.66, dt * 2.6)
	if g and walk > 0.1: step_t += dt * lerpf(1.5, 3.2, walk); if step_t > 1.0: step_t = 0.0; play("step", -14.0, randf_range(0.85, 1.1))
	wait -= dt
	if not off and load_t <= 0.0 and not run:
		if Input.is_action_pressed("fire") and wait <= 0.0: shoot()
		if Input.is_action_just_pressed("reload"): reload()
	if load_t > 0.0: load_t -= dt; if load_t <= 0.0: ammo = 30
	for p in plates:
		if p.t > 0.0: p.t -= dt
		p.b.rotation.x = lerpf(p.b.rotation.x, PI / 2 if p.t > 0.0 else 0.0, minf(1, dt * (9.0 if p.t > 0.0 else 4.0)))
	for b in brass.duplicate():
		b[3] += dt; b[1].y -= 9.8 * dt; b[0].global_position += b[1] * dt; b[0].rotate(b[2], dt * 22.0)
		if b[3] > 1.6: b[0].queue_free(); brass.erase(b)

var clock := 0.0; var near_w := 0.0 # how close a wall is in front
func _process(dt: float) -> void:
	if not ready_: return
	clock += dt; var run := walk > 0.62; aim = move_toward(aim, 1.0 if Input.is_action_pressed("aim") and not paused.visible and load_t <= 0.0 and not run else 0.0, dt * 4.5); var a := aim * aim * (3.0 - 2.0 * aim)
	kick = kick.lerp(Vector2.ZERO, minf(1, dt * 9)); sway = sway.lerp(Vector2.ZERO, minf(1, dt * 7)).limit_length(0.03)
	var breath := Vector2(sin(clock * 0.9), sin(clock * 1.7)) * 0.0009; var ph := clock * lerpf(6.0, 11.0, walk)
	cam.position = Vector3(cos(ph) * 0.012 * walk, tall + absf(sin(ph)) * 0.022 * walk, 0); cam.rotation = Vector3(pitch + kick.y * 0.013 + breath.y * (0.5 if a > 0.5 else 0.0), yaw + kick.x * 0.008 + breath.x * (0.5 if a > 0.5 else 0.0), 0)
	var dip := sin(clampf(1.0 - load_t / 2.1, 0, 1) * PI) if load_t > 0.0 else 0.0; var r := clampf((walk - 0.55) * 3.0, 0, 1) * (1.0 - a)
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 0.95); q.exclude = [me.get_rid()]; var hit := get_world_3d().direct_space_state.intersect_ray(q) # the gun comes back and up against a wall
	near_w = lerpf(near_w, 0.0 if hit.is_empty() else clampf(1.15 - cam.global_position.distance_to(hit.position), 0, 1), minf(1, dt * 10))
	# the eye comes behind the scope: 6.6 cm over the barrel
	var off_ := Vector3(-0.115, 0.084, -0.02) * a + Vector3(sway.x, -sway.y, 0) * (1.0 - a * 0.8) + Vector3(cos(ph) * 0.007 * walk, -absf(sin(ph)) * 0.010 * walk + breath.y * 2.0, kick.y * 0.020) + Vector3(0.0, -0.10, 0.03) * dip + Vector3(-0.03, -0.05, 0.02) * r + Vector3(-0.05, -0.10, 0.16) * near_w
	arms.transform = Transform3D(Basis.from_euler(Vector3(kick.y * 0.022 - dip * 0.45 - r * 0.25 + near_w * 0.9, -sway.x * 1.4 + r * 0.5 + a * -0.03, dip * 0.5 + sway.x * 1.2)), off_) * home
	cam.fov = lerpf(VIEWS.gun[2], 13.0, clampf(a * 1.4 - 0.4, 0, 1)); scope.visible = a > 0.86; arms.visible = a <= 0.86
	flash_t -= dt; burn.visible = flash_t > 0.0; flash.light_energy = 5.0 if flash_t > 0.0 else 0.0
	if Engine.get_process_frames() % 12 == 0: fps_l.text = "%d frames a second   Graphics: %s (G)" % [Engine.get_frames_per_second(), ["Low", "Medium", "High"][quality]]; ammo_l.text = ("Reloading" if load_t > 0.0 else "%d / 30" % ammo) + ("    Plates hit: %d" % hits if hits > 0 else "")

func _hud() -> void:
	var l := CanvasLayer.new(); l.layer = 2; add_child(l); var th := func(n: Label, z: int, c := Color("e9ecec")) -> Label: n.add_theme_font_size_override("font_size", z); n.add_theme_color_override("font_color", c); n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75)); n.add_theme_constant_override("outline_size", 5); return n
	scope = Control.new(); scope.set_anchors_preset(Control.PRESET_FULL_RECT); scope.visible = false; scope.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_child(scope)
	scope.draw.connect(func():
		var z := scope.size; var m := z / 2.0; var r := z.y * 0.455; var big := z.length(); var pts := PackedVector2Array(); var n := 96; var ink := Color(0.01, 0.01, 0.012)
		for i in n: # everything outside the glass
			var a := Vector2.from_angle(TAU * i / n); var b := Vector2.from_angle(TAU * (i + 1) / n); scope.draw_colored_polygon(PackedVector2Array([m + a * r, m + b * r, m + b * big, m + a * big]), ink)
		for i in 14: scope.draw_arc(m, r - i * 1.6, 0, TAU, 96, Color(0, 0, 0, 0.42 * (1.0 - i / 14.0)), 2.4, true)
		for e in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]: scope.draw_line(m + e * 7.0, m + e * r * 0.42, ink, 1.3, true); scope.draw_line(m + e * r * 0.42, m + e * r, ink, 5.0, true)
		for i in 5: for e in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]: var c: Vector2 = m + e * r * 0.08 * (i + 1); var s: Vector2 = e.orthogonal() * 5.0; scope.draw_line(c - s, c + s, ink, 1.3, true)
		scope.draw_circle(m, 1.9, Color(1.0, 0.1, 0.06)))
	fps_l = th.call(Label.new(), 15, Color("b9c0c2")); fps_l.position = Vector2(22, 16); l.add_child(fps_l)
	ammo_l = th.call(Label.new(), 24); ammo_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); ammo_l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; ammo_l.grow_vertical = Control.GROW_DIRECTION_BEGIN; ammo_l.offset_right = -28; ammo_l.offset_bottom = -20; l.add_child(ammo_l)
	tip = th.call(Label.new(), 16); tip.text = "W A S D walk   Shift run   Ctrl crouch   Space jump   Mouse aim and fire   R reload   Esc menu\nThere are steel plates down the road to shoot at."; tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); tip.grow_horizontal = Control.GROW_DIRECTION_BOTH; tip.grow_vertical = Control.GROW_DIRECTION_BEGIN; tip.offset_bottom = -22; l.add_child(tip)
	var tw := create_tween(); tw.tween_interval(12.0); tw.tween_property(tip, "modulate:a", 0.0, 1.5)
	paused = PanelContainer.new(); paused.visible = false; paused.set_anchors_preset(Control.PRESET_FULL_RECT); var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.05, 0.065, 0.075, 0.82); paused.add_theme_stylebox_override("panel", sb); l.add_child(paused); var cc := CenterContainer.new(); paused.add_child(cc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); v.custom_minimum_size.x = 340; cc.add_child(v)
	var h: Label = th.call(Label.new(), 40, Color("e8c15a")); h.text = "CHECKPOINT"; h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h); var s: Label = th.call(Label.new(), 15, Color("a9b0b2")); s.text = "A test scene. It does not touch your world."; s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s)
	for e in [["Carry on", func(): _pause(false)], ["Back to the main menu", leave]]: var b := Button.new(); b.text = e[0]; b.custom_minimum_size.y = 46; b.add_theme_font_size_override("font_size", 19); b.pressed.connect(e[1]); v.add_child(b)
func _pause(on: bool) -> void: paused.visible = on; _grab(not on)
func leave() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().change_scene_to_file("res://main.tscn")
