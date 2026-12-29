class_name Blast
extends RefCounted
## Explosions, fire, smoke, sparks and scorch marks. Only for show: the host works out who is hurt.
static var mats := {}
static var quad: QuadMesh
static var spark: Mesh
static var mark: Texture2D

static func smoke_mat(heat: float) -> ShaderMaterial:
	if not mats.has(heat):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/smoke.gdshader"); m.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp")); m.set_shader_parameter("heat", heat); mats[heat] = m
	return mats[heat]

static func curve(a: float, b: float, c: float) -> Curve:
	var k := Curve.new(); k.max_value = 4.0; k.add_point(Vector2(0, a)); k.add_point(Vector2(0.25, b)); k.add_point(Vector2(1, c)); return k

static func fade(cols: Array) -> Gradient:
	var g := Gradient.new(); g.offsets = PackedFloat32Array(cols.map(func(c): return c[0])); g.colors = PackedColorArray(cols.map(func(c): return c[1])); return g

## A cloud of soft puffs. o: n, life, size, heat, v (slowest, fastest), dir, spread, g, damp, r, cols, grow
static func cloud(o: Dictionary) -> CPUParticles3D:
	if quad == null: quad = QuadMesh.new(); quad.size = Vector2(2, 2)
	var c := CPUParticles3D.new(); c.mesh = quad; c.material_override = smoke_mat(o.get("heat", 0.0)); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.amount = o.n; c.lifetime = o.life; c.local_coords = false; c.lifetime_randomness = 0.35; c.emitting = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = o.get("r", 0.4)
	c.direction = o.get("dir", Vector3.UP); c.spread = o.get("spread", 85.0); c.flatness = o.get("flat", 0.0); c.initial_velocity_min = o.v[0]; c.initial_velocity_max = o.v[1]
	c.gravity = o.get("g", Vector3(0.4, 1.4, 0.2)); c.damping_min = o.get("damp", 0.0) * 0.7; c.damping_max = o.get("damp", 0.0)
	c.scale_amount_min = o.size * 0.6; c.scale_amount_max = o.size * 1.25; var gr: Array = o.get("grow", [0.4, 0.8, 1.5]); c.scale_amount_curve = curve(gr[0], gr[1], gr[2]); c.color_ramp = fade(o.cols)
	return c

static func _go(main: Node, c: CPUParticles3D, p: Vector3) -> void:
	c.one_shot = true; c.explosiveness = 0.92; main.add_child(c); c.global_position = p; c.emitting = true; main.tmp.append({"node": c, "t": c.lifetime * 1.4 + 0.3})

## Bright bits of hot metal or stone that arc away and fall.
static func sparks(main: Node, p: Vector3, dir: Vector3, n: int, sp: float, life := 0.9, wide := 60.0) -> void:
	if spark == null:
		var b := BoxMesh.new(); b.size = Vector3(0.009, 0.13, 0.009); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.albedo_color = Color(4.0, 2.2, 0.8); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; b.material = m; spark = b
	var c := CPUParticles3D.new(); c.mesh = spark; c.amount = n; c.lifetime = life; c.lifetime_randomness = 0.5; c.local_coords = false; c.particle_flag_align_y = true; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.direction = dir; c.spread = wide; c.initial_velocity_min = sp * 0.3; c.initial_velocity_max = sp; c.gravity = Vector3(0, -9.8, 0); c.color_ramp = fade([[0.0, Color(1, 1, 1, 1)], [0.6, Color(1, 0.6, 0.3, 1)], [1.0, Color(0.6, 0.1, 0.0, 0)]])
	c.emitting = false; _go(main, c, p)

## The burnt patch left on the ground.
static func scorch(main: Node, p: Vector3, r: float, t := 60.0) -> void:
	if mark == null:
		var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.width = 128; g.height = 128; g.gradient = fade([[0.0, Color(0.015, 0.013, 0.012, 0.95)], [0.45, Color(0.03, 0.026, 0.022, 0.75)], [1.0, Color(0.05, 0.04, 0.03, 0.0)]]); mark = g
	var d := Decal.new(); d.texture_albedo = mark; d.size = Vector3(r * 2, 3, r * 2); d.distance_fade_enabled = true; d.distance_fade_begin = 120; d.distance_fade_length = 40
	main.add_child(d); d.global_position = p; d.rotation.y = randf() * TAU; main.tmp.append({"node": d, "t": t, "fn": func(x, left): x.modulate.a = minf(1.0, left / 8.0)})

static func boom(main: Node, p: Vector3, r: float) -> void:
	var s := clampf(r, 2.5, 60.0); var big := s > 20.0; var lo: bool = Look.quality == 0; var k := 0.5 if lo else 1.0
	var ground: float = W.height(Vector2(p.x, p.z)); var low := p.y - ground < s * 0.7 + 1.0
	var l := OmniLight3D.new(); l.omni_range = minf(s * 6.0, 260.0); l.light_color = Color("ffab5c"); l.light_energy = 14.0; main.add_child(l); l.global_position = p + Vector3(0, s * 0.3 + 0.5, 0)
	var T := 2.2 if big else 0.75
	main.tmp.append({"node": l, "t": T, "fn": func(x, t): x.light_energy = 14.0 * pow(clampf(t / T, 0, 1), 2.2) * randf_range(0.8, 1.1)})
	# the fireball, the black smoke rolling out of it, then the column that hangs about
	_go(main, cloud({"n": int(26 * k), "life": 1.1 if not big else 3.5, "size": s * 0.34, "heat": 1.15, "v": [s * 0.5, s * 1.9], "damp": s * 2.0, "g": Vector3(0, s * 0.35, 0), "r": s * 0.12, "cols": [[0.0, Color(0.10, 0.07, 0.05, 1)], [0.5, Color(0.045, 0.04, 0.037, 0.9)], [1.0, Color(0.09, 0.085, 0.08, 0)]]}), p)
	_go(main, cloud({"n": int(38 * k), "life": 6.0 if not big else 14.0, "size": s * 0.46, "heat": 0.45, "v": [s * 0.25, s * 1.0], "damp": s * 0.7, "spread": 70.0, "g": Vector3(0.7, minf(s * 0.16, 3.0), 0.3), "r": s * 0.2, "cols": [[0.0, Color(0.05, 0.045, 0.04, 0.0)], [0.08, Color(0.035, 0.032, 0.03, 0.97)], [0.5, Color(0.06, 0.057, 0.054, 0.85)], [1.0, Color(0.16, 0.155, 0.15, 0)]], "grow": [0.4, 0.9, 2.0]}), p)
	if low: # dirt thrown up, a ring of dust racing out along the ground, and a burnt patch
		var g := Vector3(p.x, ground + 0.15, p.z)
		_go(main, cloud({"n": int(22 * k), "life": 1.7, "size": s * 0.13, "v": [s * 1.2, s * 2.8], "spread": 32.0, "g": Vector3(0, -9.8, 0), "r": s * 0.15, "cols": [[0.0, Color(0.13, 0.10, 0.07, 1)], [0.6, Color(0.20, 0.165, 0.12, 0.7)], [1.0, Color(0.28, 0.24, 0.19, 0)]]}), g)
		_go(main, cloud({"n": int(30 * k), "life": 2.6, "size": s * 0.22, "v": [s * 1.6, s * 2.4], "damp": s * 1.9, "dir": Vector3(1, 0.05, 0), "spread": 180.0, "flat": 0.96, "g": Vector3(0.3, 0.3, 0.1), "r": s * 0.15, "cols": [[0.0, Color(0.36, 0.31, 0.25, 0.55)], [1.0, Color(0.44, 0.40, 0.34, 0)]]}), g)
		if not big: scorch(main, g, s * 0.75)
	sparks(main, p, Vector3.UP, int((50 if big else 34) * k), s * 3.2, 1.6, 80.0)

## Metal hitting something hard: sparks, a breath of dust, and glass if it was a big one.
static func crunch(main: Node, p: Vector3, dir: Vector3, hard: float) -> void:
	sparks(main, p, dir + Vector3(0, 0.5, 0), int(clampf(hard * 22.0, 6, 40)), 4.0 + hard * 6.0, 0.7, 50.0)
	_go(main, cloud({"n": 8, "life": 1.3, "size": 0.4 + hard * 0.3, "v": [0.6, 2.4], "damp": 1.2, "cols": [[0.0, Color(0.40, 0.37, 0.33, 0.45)], [1.0, Color(0.46, 0.43, 0.39, 0)]]}), p)
	if hard < 0.5: return
	var c := CPUParticles3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.022, 0.006, 0.016); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.88, 0.86, 0.75); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.08; b.material = m
	c.mesh = b; c.amount = 40; c.lifetime = 1.0; c.local_coords = false; c.direction = dir + Vector3(0, 0.7, 0); c.spread = 60; c.initial_velocity_min = 1.0; c.initial_velocity_max = 5.0; c.gravity = Vector3(0, -9.8, 0); c.angular_velocity_min = -500; c.angular_velocity_max = 500; c.emitting = false; _go(main, c, p + Vector3(0, 0.4, 0))
