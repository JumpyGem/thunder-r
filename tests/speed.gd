extends SceneTree
## Frames a second in the real game, standing in a base, in a wood and driving fast along a road: godot -s tests/speed.gd -- outdir quality...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://sp%d.save" % OS.get_process_id()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.size = Vector2i(1920, 1080); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	for e in [["base", Vector3(0, 0, 40), 0.5], ["wood", Vector3(-900, 0, 860), 0.0], ["town", Vector3(3600, 0, 800), 1.0]]:
		root.disable_3d = true; P.teleport(e[1]); for i in 1500: await physics_frame; if P.placed: break
		root.disable_3d = false; P.pitch = -0.03; P.yaw = e[2]; for i in 200: await process_frame
		for q in a.slice(1):
			Look.set_quality(int(q), M); for i in 100: await process_frame
			var worst := 0.0; var t0 := Time.get_ticks_usec(); var t := t0; for i in 200: await process_frame; var n := Time.get_ticks_usec(); worst = maxf(worst, n - t); t = n
			print("%s %s: %.0f fps, slowest frame %.0f ms" % [e[0], ["low", "medium", "high"][int(q)], 200e6 / (t - t0), worst / 1000.0]); root.get_texture().get_image().save_jpg("%s/g_%s_%s.jpg" % [a[0], e[0], q], 0.9)
	DirAccess.remove_absolute(G.save_path); quit()
