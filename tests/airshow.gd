extends SceneTree
## Aircraft in the real world with somebody in the seat: godot -s tests/airshow.gd -- outdir model...   Parked, from the pilot's eye, and flying.
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://as%d.save" % OS.get_process_id(); root.size = Vector2i(1280, 720)
	root.disable_3d = true; change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; G.host_world(false); G.s.hour = float(OS.get_environment("HOUR")) if OS.has_environment("HOUR") else 9.5; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	G.m().role = "Pilot"; var cam := Camera3D.new(); cam.fov = 50; cam.far = 9000; root.add_child(cam); M.hud.visible = false
	for m in a.slice(1):
		var L: Array = G.s.vehicles.values().filter(func(v): return v.model == m and v.fac == 0); var v: Dictionary
		if L.is_empty():
			var b: Dictionary = W.base_of(0); G.add_vehicle(m, 0, "", W.at(b.c + W.in_base(0, "air", Vector2(60, 40)), 0.3), 0.4); M._sync(); v = G.s.vehicles.values()[-1]
		else: v = L[0]
		root.disable_3d = true; P.teleport(v.pos + Vector3(4, 0.5, 0)); for i in 900: await physics_frame; if P.placed: break
		root.disable_3d = false; var n = M.vehicles[v.id]; M.ask_seat(v.id); for i in 30: await process_frame
		print(m, " seated ", P.veh != null)
		P.third = false; P.pitch = -0.28; for i in 60: P.pitch = -0.28; await process_frame
		if OS.has_environment("FPS"):
			root.size = Vector2i(1920, 1080); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; for i in 60: await process_frame
			var t0 := Time.get_ticks_usec(); for i in 200: await process_frame
			print(m, " from the seat: %.0f fps" % (200e6 / (Time.get_ticks_usec() - t0)))
		root.get_texture().get_image().save_jpg("%s/as_%s_e.jpg" % [a[0], m.replace(" ", "_")], 0.9)
		if P.veh: P.third = true
		for i in 10: await process_frame
		cam.make_current(); var z: float = load("res://scripts/data.gd").VEHICLES[m].size.z
		for q in [["p", Vector3(-0.55, 0.25, -0.75), 1.7], ["h", Vector3(-0.22, 0.20, -0.36), 2.2]]:
			cam.global_position = n.global_transform * (q[1] * z + Vector3(0, 1.0, 0)); cam.look_at(n.global_transform * Vector3(0, q[2], -1.0 if q[0] == "h" else 0.0)); for i in 8: await process_frame
			root.get_texture().get_image().save_jpg("%s/as_%s_%s.jpg" % [a[0], m.replace(" ", "_"), q[0]], 0.9)
		cam.clear_current(); M.ask_seat(""); for i in 10: await process_frame
	DirAccess.remove_absolute(G.save_path); quit()
