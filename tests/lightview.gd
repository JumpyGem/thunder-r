extends SceneTree
## The same places in different light and graphics settings, some while turning: godot -s tests/lightview.gd -- outdir quality,quality hour...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://lv%d.save" % OS.get_process_id();
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.size = Vector2i(1920, 1080); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); G.s.hour = float(a[2]); G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	M.hud.visible = false
	var way := []; var best := INF # standing on a country road, looking along it
	for r in W.roads:
		if r.kind != int(OS.get_environment("ROAD")): continue
		for i in range(6, r.pts.size() - 6): var d: float = r.pts[i].distance_to(Vector2(-900, 860)); if d < best and r.joins.all(func(j): return j.p.distance_to(r.pts[i]) > 90.0): best = d; var f: Vector2 = r.pts[i + 1] - r.pts[i]; way = ["road", Vector3(r.pts[i].x, 0, r.pts[i].y), atan2(-f.x, -f.y)]
	var at := [["base", Vector3(0, 0, 40), 0.5], ["wood", Vector3(-900, 0, 860), 0.0], way].filter(func(e): return OS.get_environment("AT") == "" or e[0] in OS.get_environment("AT"))
	for e in at:
		root.disable_3d = true; P.teleport(e[1]); for i in 1500: await physics_frame; if P.placed: break
		root.disable_3d = false; P.pitch = -0.02
		for h in a.slice(2):
			G.s.hour = float(h); M.scenery.set_sky(float(h), 0, 9.0, false)
			for q in a[1].split(","):
				load("res://scripts/look.gd").set_quality(int(q), M); P.yaw = e[2]; for i in 130: await process_frame
				root.get_texture().get_image().save_jpg("%s/l_%s_%s_%s.jpg" % [a[0], e[0], h, q], 0.92)
				var t := Time.get_ticks_usec(); RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true); var gpu := 0.0
				for i in 60: P.yaw = e[2] + i * 0.004; await process_frame; gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
				root.get_texture().get_image().save_jpg("%s/l_%s_%s_%s_turning.jpg" % [a[0], e[0], h, q], 0.92); print("%s hour %s quality %s: %.0f fps, graphics card %.1f ms" % [e[0], h, q, 60e6 / (Time.get_ticks_usec() - t), gpu / 60.0])
	DirAccess.remove_absolute(G.save_path); quit()
