extends SceneTree
## Pictures of the world, with the time each frame takes. godot -s tests/world.gd -- outdir quality name x z up yaw pitch hour weather [name ...]
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); Look.quality = int(a[1])
	var T = load("res://scripts/terrain.gd").new(); var S = load("res://scripts/scenery.gd").new(); var cam := Camera3D.new(); cam.far = 7000; cam.fov = 70; cam.near = 0.05
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); root.size = Vector2i(1600, 900); root.add_child(T); root.add_child(S); root.add_child(cam); cam.make_current(); S.hurry = true
	var W = root.get_node("W"); var i := 2
	while i + 7 < a.size():
		var p := Vector3(float(a[i + 1]), 0, float(a[i + 2])); p.y = maxf(W.height(Vector2(p.x, p.z)), 0.0) + float(a[i + 3]); cam.position = p; cam.rotation_degrees = Vector3(float(a[i + 5]), float(a[i + 4]), 0); T.focus = p; S.focus = p; root.disable_3d = true
		for f in 3000:
			T._update(); T.drain(50000); S._stream(); S.set_sky(float(a[i + 6]), int(a[i + 7]), 30.0, false); OS.delay_msec(1); await process_frame
			if f > 40 and T.busy() == 0 and S.making.is_empty() and T.want.keys().all(func(k): return T.chunks.has(k)): break
		root.disable_3d = false
		for f in 90: S.set_sky(float(a[i + 6]), int(a[i + 7]), 0.01, false); await process_frame
		var t := Time.get_ticks_usec(); for f in 60: S.set_sky(float(a[i + 6]), int(a[i + 7]), 0.01, false); await process_frame
		var ms := (Time.get_ticks_usec() - t) / 60000.0
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], a[i]], 0.9)
		print("shot %s  %.1f ms  %d draws  %.2f M tris  %.0f MB" % [a[i], ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6]); i += 8
	quit()
