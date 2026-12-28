extends SceneTree
## Renders still views: godot -s tests/shots.gd -- outdir name x y z yaw pitch hour weather [name ...]
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var T = load("res://scripts/terrain.gd").new()
	var S = load("res://scripts/scenery.gd").new()
	var cam := Camera3D.new()
	cam.far = 6000; cam.fov = 72
	root.size = Vector2i(1280, 720)
	root.add_child(T); root.add_child(S); root.add_child(cam)
	cam.make_current()
	var W = root.get_node("W")
	var i := 1
	var t0 := Time.get_ticks_msec()
	while i + 8 < a.size() + 0 + 1:
		var p := Vector3(float(a[i + 1]), float(a[i + 2]), float(a[i + 3]))
		p.y += W.height(Vector2(p.x, p.z))
		cam.position = p
		cam.rotation_degrees = Vector3(float(a[i + 5]), float(a[i + 4]), 0)
		T.focus = p; S.focus = p
		root.disable_3d = true
		for f in 3000:
			T._update(); T.drain(50000); S._stream()
			S.set_sky(float(a[i + 6]), int(a[i + 7]), 30.0, false)
			OS.delay_msec(2)
			await process_frame
			if f % 400 == 0: print(f, " t", Time.get_ticks_msec() - t0, " busy ", T.busy(), " chunks ", T.chunks.size(), "/", T.want.size())
			if f > 40 and T.busy() == 0 and T.want.keys().all(func(k): return T.chunks.has(k)): break
		print("streamed ms ", Time.get_ticks_msec() - t0)
		root.disable_3d = false
		await process_frame
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], a[i]])
		print("shot ", a[i], " chunks ", T.chunks.size())
		i += 8
	quit()
