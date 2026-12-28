extends SceneTree
## Close pictures of heads. godot -s tests/faceview.gd -- outfile [yaw] ; LOOKS is a JSON list of looks.
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var yaw := float(a[1]) if a.size() > 1 else 0.35; root.size = Vector2i(1600, 900); var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); var e := env.environment; e.background_mode = Environment.BG_COLOR; e.background_color = Color("59636b"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("aebccb"); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.ssao_radius = 0.08; w.add_child(env); root.use_taa = true
	for l in [[Vector3(-28, 38, 0), 2.3, "fff0dc"], [Vector3(-10, -120, 0), 0.9, "bcd2ff"]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_energy = l[1]; d.light_color = Color(l[2]); d.shadow_enabled = true; d.directional_shadow_max_distance = 4.0; d.shadow_bias = 0.02; d.shadow_normal_bias = 0.6; w.add_child(d)
	var L: Array = JSON.parse_string(OS.get_environment("LOOKS")) if OS.get_environment("LOOKS") else [{}, {"body": "woman", "skin": "e2b08c", "eyes": "3f6f8f"}, {"skin": "6f452c", "beard": "heavy", "face": [0.6, 0.2, 0.0, 0.0, 0.8, 0.0, 0.0, 0.8, 0.4]}, {"body": "woman", "skin": "8d5a3b", "freckles": 0.6, "face": [-0.6, 0, 0.6, 0.5, -0.3, -0.5, 0, 0.5, 0, 0.8]}]
	var per := 4 if L.size() <= 4 else 6; var cols := mini(per, L.size()); var rows := int(ceil(L.size() / float(per))); var sp := 0.42
	for i in L.size(): var h = load("res://scripts/face.gd").head(L[i]); h.transform = Transform3D(Basis(Vector3.UP, PI - yaw)) * h.transform; w.add_child(h); h.position += Vector3((i % per - (cols - 1) / 2.0) * sp, -floorf(i / float(per)) * 0.46, 0)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 16; var dist := 2.9 if rows == 1 else 1.45 * rows + 1.2; cam.look_at_from_position(Vector3(0, 0.14 - (rows - 1) * 0.23, dist), Vector3(0, 0.12 - (rows - 1) * 0.23, 0)); cam.near = 0.05
	for i in 30: await process_frame
	root.get_texture().get_image().save_jpg(a[0], 0.95); print("shot"); quit()
