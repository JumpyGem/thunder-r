extends SceneTree
## Close-ups of both hands in every pose. godot -s tests/handview.gd -- outfile anim... (LOOK and GUN in the environment)
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var P = load("res://scripts/person.gd"); var W := 480; var H := 400; root.size = Vector2i(W, H); var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); var e := env.environment; e.background_mode = Environment.BG_COLOR; e.background_color = Color("8fa3b5"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("aab4c0"); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 152, 0); sun.light_energy = 2.2; w.add_child(sun); var cam := Camera3D.new(); w.add_child(cam); cam.fov = 30; cam.near = 0.02; cam.make_current()
	var look: Dictionary = JSON.parse_string(OS.get_environment("LOOK")) if OS.get_environment("LOOK") else {}; var n := a.size() - 1; var sheet := Image.create(W * n, H * 3, false, Image.FORMAT_RGB8)
	for i in n:
		var p = P.new(); w.add_child(p); p.setup("s0", 0, 0, 0, "", look); p.anim = int(a[i + 1]); p.set_process(false); if OS.get_environment("GUN"): p.set("weapon", OS.get_environment("GUN"))
		for k in 70: p.pose(1.0 / 60, 0.0)
		for j in 3:
			var h: Vector3 = p.parts[["hl", "hr", "hl"][j]].global_position; if j == 2: h = (p.parts.hl.global_position + p.parts.hr.global_position) / 2
			cam.look_at_from_position(h + [Vector3(-0.45, 0.15, -0.5), Vector3(0.45, 0.15, -0.5), Vector3(0.0, 0.5, -1.15)][j], h); for k in 4: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i * W, j * H))
		p.free()
	sheet.save_jpg(a[0], 0.92); print("shot"); quit()
