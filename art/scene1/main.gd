extends Node3D
## Thunder R, first scene: a wet checkpoint after a storm.
## Walk: W A S D and the mouse, Shift runs, Esc frees the mouse. 1 to 5 jump to views, G changes quality.
const ROAD := -6.9
var sun_to := Vector3(0.66, 0.40, -0.64).normalized()
var cam: Camera3D; var env: Environment; var sun: DirectionalLight3D; var noise_t: Texture2D
var VIEWS := {"hero": [Vector3(-1.5, 1.62, -13.6), Vector3(-3.55, 1.72, -2.0), 52.0], "car": [Vector3(-3.6, 1.35, -12.4), Vector3(-6.6, 0.95, -7.2), 40.0], "post": [Vector3(-3.4, 1.7, -8.6), Vector3(0.7, 1.75, -2.0), 55.0], "soldier": [Vector3(-3.0, 1.62, -9.1), Vector3(-2.35, 1.36, -6.6), 34.0], "sun": [Vector3(-9.6, 1.35, 0.5), Vector3(-6.2, 2.2, -5.0), 62.0], "gun": [Vector3(-3.2, 1.66, -14.0), Vector3(-5.2, 1.45, -6.0), 62.0], "road": [Vector3(-7.4, 1.5, -26.0), Vector3(-6.2, 2.4, 0.0), 60.0]}

func tex(n: String) -> Texture2D: return load("res://ph/tex/%s.jpg" % n)
func sh(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://sh/%s.gdshader" % n)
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
func shade3() -> Array:
	# the two cloud noises take a while to work out, so they are kept
	var out := []
	for e in [["shape", 96, 0.034, 4, true, 5], ["detail", 48, 0.075, 3, true, 9]]:
		var p := "user://cloud_%s.res" % e[0]
		if not FileAccess.file_exists(p): ResourceSaver.save(noise3(e[1], e[2], e[3], e[4], e[5]), p)
		out.append(load(p))
	return out

func _ready() -> void:
	noise_t = noise2(1024, 0.012, 6)
	_sky(); _ground(); _post(); _car(); _soldier(); _props(); _plants()
	cam = Camera3D.new(); add_child(cam); cam.near = 0.04; cam.far = 4000; cam.near = 0.02; _arms(); view("hero"); cam.make_current()
	var ca := CameraAttributesPractical.new(); ca.auto_exposure_enabled = false; cam.attributes = ca
	if OS.get_environment("SHOTS") == "" and OS.get_environment("BENCH") == "": _help(); view("gun"); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else: _work()

## The player's own arms and rifle: cut from the soldier, so they always match.
var arms: Node3D
func _arms() -> void:
	arms = Node3D.new(); cam.add_child(arms); var s: Node3D = load("res://pack/man_high.glb").instantiate(); add_child(s); var sock: Node3D = s.find_child("weapon_socket", true, false); var gun := sock.global_transform; var src: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var a := src.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array(); var inv := gun.affine_inverse()
	for i in range(0, ix.size(), 3):
		var p := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; var g := inv * p
		if p.y > 1.20 and p.y < 1.62 and g.x > -0.20 + maxf(0.0, -0.05 - g.y) * 0.2 and p.z > 0.19: keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
	a[Mesh.ARRAY_INDEX] = keep; a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); me.surface_set_material(0, src.mesh.surface_get_material(0)); var mi := MeshInstance3D.new(); mi.mesh = me; print("arms ", keep.size() / 3, " triangles")
	var eye := Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(-0.37, 0.150, -0.115)) # where the eye is, measured from the gun (which points along +X)
	arms.transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.03, 0.0)), Vector3.ZERO) * eye.affine_inverse(); mi.transform = inv; arms.add_child(mi); arms.add_child(load("res://pack/ar15.glb").instantiate()); s.queue_free(); arms.visible = false
	for q: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false): q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func view(n: String) -> void:
	if arms: arms.visible = n == "gun"
	_view(n)
func _view(n: String) -> void: cam.fov = VIEWS[n][2]; cam.look_at_from_position(VIEWS[n][0], VIEWS[n][1])

var tip: Label
func _help() -> void:
	var l := CanvasLayer.new(); add_child(l); tip = Label.new(); l.add_child(tip); tip.position = Vector2(24, 20); tip.add_theme_color_override("font_outline_color", Color.BLACK); tip.add_theme_constant_override("outline_size", 6)
func _sky() -> void:
	env = Environment.new(); var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var s3 := shade3(); var m := sh("sky", {"shape": s3[0], "detail": s3[1], "weather": noise2(512, 0.010, 5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 12), "sun_dir": sun_to})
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

var hn: FastNoiseLite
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
	var m := sh("ground", {"noise": noise_t, "road_x": ROAD}); three(m, "road", "asphalt_02"); three(m, "mud", "brown_mud_leaves_01"); three(m, "grav", "gravel_road"); three(m, "gras", "sparse_grass"); three(m, "rock", "cracked_concrete_wall")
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
			else: print("no material for ", k)

func _post() -> void:
	var p: Node3D = load("res://made/guardpost.glb").instantiate(); add_child(p)
	var wall := sh("wall", {"noise": noise_t, "tint": Color(0.86, 0.86, 0.79)}); three(wall, "br", "red_brick_03"); three(wall, "pl", "cracked_concrete_wall")
	var ins := std("cracked_concrete_wall", 0.4, Color(0.72, 0.78, 0.68))
	dress(p, {"wall": wall, "brick": std("red_brick_03", 0.55, Color(0.95, 0.82, 0.76)), "concrete": std("concrete_wall_008", 0.42, Color(0.72, 0.73, 0.72)), "tin": std("rusty_corrugated_iron", 0.4, Color(0.75, 0.72, 0.70), 0.35, 0.85, 0.4), "rust": std("rusty_metal_02", 0.9, Color(0.42, 0.40, 0.40), 0.45), "door": skin(Color(0.10, 0.14, 0.09), 0.5, 0.0, {"wear": 0.9, "dust": 0.25, "mud": 0.7, "mud_h": 0.55, "under": Color(0.20, 0.10, 0.06)}), "wood": std("weathered_planks", 0.7, Color(0.75, 0.68, 0.6)), "glass": glass(Color(0.10, 0.12, 0.12, 0.38), 0.10),
		"sack": _sack(), "black": skin(Color(0.022, 0.022, 0.024), 0.6), "white": skin(Color(0.55, 0.54, 0.50), 0.55, 0.0, {"dust": 0.6, "wear": 0.7, "under": Color(0.22, 0.11, 0.07)}), "redpaint": skin(Color(0.45, 0.03, 0.022), 0.45, 0.0, {"wear": 0.7, "dust": 0.3}), "bulb": lamp(Color(1.0, 0.68, 0.36), 7.0), "steel": skin(Color(0.17, 0.175, 0.17), 0.5, 0.55, {"dust": 0.4, "wear": 0.6, "under": Color(0.22, 0.11, 0.06)}), "paper": std("weathered_planks", 0.2, Color(1.0, 0.92, 0.72)), "inside": ins})
	for e in [[Vector3(-0.02, 2.36, -2.62), 0.7, 4.0], [Vector3(-0.6, 2.22, -0.2), 1.1, 6.0]]: var l := OmniLight3D.new(); l.position = e[0]; l.light_color = Color(1.0, 0.70, 0.40); l.light_energy = e[1]; l.omni_range = e[2]; l.shadow_enabled = true; l.light_size = 0.05; add_child(l)

func _sack() -> StandardMaterial3D:
	# woven cloth: threads over and under, drawn once
	var s := 256; var im := Image.create(s, s, true, Image.FORMAT_RGB8); var hh := Image.create(s, s, true, Image.FORMAT_L8); var r := RandomNumberGenerator.new(); r.seed = 2
	for y in s:
		for x in s: var u := x / 8.0; var v := y / 8.0; var over := (int(u) + int(v)) % 2 == 0; var t := absf(sin((v if over else u) * PI)); var k := 0.45 + 0.55 * t + r.randf_range(-0.08, 0.08); hh.set_pixel(x, y, Color(k, k, k)); im.set_pixel(x, y, Color(0.50, 0.44, 0.33) * k)
	hh.bump_map_to_normal_map(3.0); im.generate_mipmaps(); hh.generate_mipmaps(); var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.normal_enabled = true; m.normal_texture = ImageTexture.create_from_image(hh); m.roughness = 0.95; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 6.0
	m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.detail_albedo = noise_t; m.uv2_triplanar = true; m.uv2_scale = Vector3.ONE * 0.5; return m

func _car() -> void:
	var c: Node3D = load("res://made/ridgeback.glb").instantiate(); add_child(c); c.position = Vector3(-6.05, -0.012, -7.6); c.rotation.y = 0.30
	var g := {"mud": 0.95, "mud_h": 0.86, "dust": 0.30}
	dress(c, {"paint": skin(Color(0.115, 0.135, 0.062), 0.42, 0.0, g.merged({"coat": 0.55, "wear": 0.55})), "plastic": skin(Color(0.022, 0.022, 0.023), 0.62, 0.0, g), "rubber": skin(Color(0.020, 0.019, 0.018), 0.86, 0.0, {"mud": 0.62, "mud_h": 1.0, "dust": 0.55, "grain": 0.3}), "steel": skin(Color(0.050, 0.050, 0.052), 0.5, 0.35, g.merged({"wear": 0.8})), "bright": skin(Color(0.72, 0.72, 0.74), 0.16, 1.0, {"dust": 0.15}), "glass": glass(Color(0.020, 0.026, 0.026, 0.42)), "lens": glass(Color(0.85, 0.92, 1.0, 0.07), 0.02), "red": skin(Color(0.42, 0.012, 0.010), 0.14, 0.0, {"coat": 1.0}), "amber": skin(Color(0.78, 0.26, 0.015), 0.14, 0.0, {"coat": 1.0}), "seat": skin(Color(0.050, 0.046, 0.040), 0.85), "under": skin(Color(0.022, 0.020, 0.018), 0.92, 0.0, {"mud": 0.9, "mud_h": 1.2, "dust": 0.5}), "rim": skin(Color(0.045, 0.047, 0.050), 0.42, 0.5, {"mud": 0.55, "mud_h": 0.95, "dust": 0.35, "wear": 0.5}), "canvas": _sack(), "plate": skin(Color(0.62, 0.62, 0.58), 0.4, 0.0, {"mud": 0.6, "mud_h": 1.5, "dust": 0.5})})
	for i in 4: # wheels are modelled round their own middle, so tell the dirt where the hub is
		var w: MeshInstance3D = c.find_child("w%d" % i, true, false); w.rotation.x = i * 1.3
		if i < 2: w.rotation.y = 0.34

func _soldier() -> void:
	var s: Node3D = load("res://pack/man_game.glb").instantiate(); add_child(s); s.position = Vector3(-2.35, height(-2.35, -6.6), -6.6); s.rotation.y = PI + 0.55
	var ap: AnimationPlayer = s.find_child("AnimationPlayer", true, false); ap.get_animation("idle").loop_mode = Animation.LOOP_LINEAR; ap.play("idle"); s.find_child("weapon_socket", true, false).add_child(load("res://pack/ar15_low.glb").instantiate())
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

func prop(p: String, at: Vector3, yaw := 0.0, tilt := Vector3.ZERO, sc := 1.0) -> Node3D:
	var n: Node3D = load(p).instantiate(); add_child(n); n.position = at; n.rotation = tilt + Vector3(0, yaw, 0); n.scale = Vector3.ONE * sc
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	return n
func _props() -> void:
	var P := "res://ph/%s/%s.gltf"; var b := P % ["concrete_road_barrier", "concrete_road_barrier"]
	for e in [[-3.3, -10.6, 0.25], [-3.05, -12.3, 0.08], [-10.9, -9.0, 1.45], [-10.7, -2.4, 1.6], [-3.1, 4.0, 1.5]]: prop(b, Vector3(e[0], height(e[0], e[1]), e[1]), e[2])
	for e in [[3.75, -2.75, 0.3], [4.3, -2.95, 1.9], [4.05, -3.45, 4.0]]: prop(P % ["Barrel_01", "Barrel_01"], Vector3(e[0], height(e[0], e[1]), e[1]), e[2])
	prop(P % ["metal_jerrycan_green", "metal_jerrycan_green"], Vector3(-1.15, 0.0, -3.0), 0.5); prop(P % ["metal_jerrycan_green", "metal_jerrycan_green"], Vector3(-1.55, 0.0, -2.92), 0.9)
	prop(P % ["ammo_box", "ammo_box"], Vector3(2.35, 0.02, -5.35), 0.6, Vector3.ZERO, 1.6); prop(P % ["dead_tree_trunk", "dead_tree_trunk"], Vector3(8.0, height(8.0, -11.0), -11.0), 0.8, Vector3.ZERO, 1.7)

func _plants() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7; var gm: Array[Mesh] = []
	for f in ["grass_medium_02", "grass_medium_01"]:
		var n: Node = load("res://ph/%s/%s.gltf" % [f, f]).instantiate(); var m := sh("grass", {"col": load("res://ph/%s/textures/%s_diff_1k.jpg" % [f, f]), "noise": noise_t})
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
		if not ResourceLoader.exists("res://made/fir%d_col.png" % i): continue
		var m := sh("tree", {"col": load("res://made/fir%d_col.png" % i), "nor": load("res://made/fir%d_nor.png" % i)}); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
	quality = q; var vp := get_viewport(); env.sdfgi_enabled = q == 2; env.ssil_enabled = q == 2; env.ssr_enabled = q > 0; env.ssao_enabled = q > 0; env.volumetric_fog_enabled = q > 0; env.glow_enabled = true
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = [0.67, 0.85, 1.0][q]; vp.use_taa = q > 0; vp.msaa_3d = Viewport.MSAA_DISABLED if q > 0 else Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = [60, 100, 130][q]
	(env.sky.sky_material as ShaderMaterial).set_shader_parameter("steps", [20, 32, 46][q]); vp.mesh_lod_threshold = [4.0, 2.0, 1.0][q]

func _work() -> void:
	if OS.get_environment("Q") != "": set_quality(int(OS.get_environment("Q")))
	var list := OS.get_environment("SHOTS").split(",", false)
	for n in list:
		view(n); for i in 70: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://shots/s_%s.jpg" % n, 0.9); print("shot ", n)
	if OS.get_environment("BENCH") != "":
		for n in ["hero", "car", "sun", "road"]:
			view(n); for i in 90: await get_tree().process_frame
			var rid := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true)
			var t0 := Time.get_ticks_usec(); for i in 240: await get_tree().process_frame
			print("BENCH q%d %s %.0f fps" % [quality, n, 240e6 / (Time.get_ticks_usec() - t0)], " %.1fM triangles, %d draws, gpu %.1f ms, cpu %.1f ms" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid)])
			if OS.get_environment("OFF") != "" and n == "hero":
				for e in ["sky", "sdfgi_enabled", "ssil_enabled", "ssr_enabled", "ssao_enabled", "volumetric_fog_enabled", "shadow", "plants"]:
					var was = null
					if e == "sky": env.background_mode = Environment.BG_COLOR
					elif e == "shadow": sun.shadow_enabled = false
					elif e == "plants": for q in get_children(): if q is MultiMeshInstance3D: q.visible = false
					else: was = env.get(e); env.set(e, false)
					for i in 60: await get_tree().process_frame
					var s := 0.0
					for i in 60: await get_tree().process_frame; s += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 60
					print("without ", e, ": gpu %.1f ms" % s)
					if e == "sky": env.background_mode = Environment.BG_SKY
					elif e == "shadow": sun.shadow_enabled = true
					elif e == "plants": for q in get_children(): if q is MultiMeshInstance3D: q.visible = true
					else: env.set(e, was)
	get_tree().quit()

var yaw := 0.0; var pitch := 0.0
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: cam.rotation.y -= e.relative.x * 0.0022; cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.0022, -1.5, 1.5); cam.rotation.z = 0
	if e is InputEventMouseButton and e.pressed: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed:
		if e.keycode == KEY_G: set_quality((quality + 1) % 3)
		if e.keycode == KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var i: int = e.keycode - KEY_1; if i >= 0 and i < VIEWS.size(): view(VIEWS.keys()[i])
func _process(dt: float) -> void:
	if tip: tip.text = "%d frames a second   Graphics: %s (press G to change)\nWASD walk, mouse look, Shift run, 1 to 7 views, Alt+F4 quit" % [Engine.get_frames_per_second(), ["Low", "Medium", "High"][quality]]
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
	var v := Vector3(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0, float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))); var d := Basis(Vector3.UP, cam.rotation.y) * v.normalized() * dt * (6.0 if Input.is_key_pressed(KEY_SHIFT) else 2.4); cam.position += d; cam.position.y = lerpf(cam.position.y, height(cam.position.x, cam.position.z) + 1.66, minf(1, dt * 10))
