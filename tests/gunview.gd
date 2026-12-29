extends SceneTree
## Pictures of guns in the player's hands: held, aimed and halfway through a reload. godot -s tests/gunview.gd -- outfile weapon...
## FIN and SIL choose paint and a silencer.
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://gv%d.save" % OS.get_process_id()
	root.size = Vector2i(960, 540); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true
	G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	var c = W.sites[15]; P.teleport(Vector3(c.c.x + c.half.x * 0.6, 0, c.c.y + c.half.y + 40.0)); for i in 1500: await physics_frame; if P.placed: break
	root.disable_3d = false; Engine.max_fps = 60; M.hud.visible = false
	var n := a.size() - 1; var out := Image.create(960 * 3, 540 * n, false, Image.FORMAT_RGB8)
	for r in n:
		var w: String = a[r + 1]; G.m().weapons[w] = 200
		if OS.get_environment("FIN") != "" or OS.get_environment("SIL") != "": if not G.m().has("mods"): G.m().mods = {}
		if OS.get_environment("FIN") != "" or OS.get_environment("SIL") != "": G.m().mods[w] = {"fin": OS.get_environment("FIN"), "sil": OS.get_environment("SIL") != "", "own": []}
		P.equip(w); P.pitch = -0.03; P.yaw = 0.6
		for i in 60: await process_frame
		for v in 3:
			if v == 1: Input.action_press("aim"); for i in 40: await process_frame
			if v == 2: Input.action_release("aim"); P.reload = load("res://scripts/data.gd").WEAPONS[w].reload * 0.55; for i in 14: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(v * 960, r * 540))
	out.resize(out.get_width() * 2 / 3, out.get_height() * 2 / 3, Image.INTERPOLATE_LANCZOS); out.save_jpg(a[0], 0.9); print("shot ", a[0])
	DirAccess.remove_absolute(G.save_path); quit()
