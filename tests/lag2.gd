extends SceneTree
## Plays the real game in real time while crossing the map, and logs every frame that takes too long.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://lagb%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	var t0 := Time.get_ticks_msec()
	while not P.placed: await process_frame
	print("first spawn ready after ", Time.get_ticks_msec() - t0, " ms")
	Engine.max_fps = 60
	for sp in [45.0, 200.0]:
		var c: Vector2 = W.sites[0].c; var a: Vector2 = c + Vector2(0, 430 + sp * 9.0 + 300)
		P.set_physics_process(false); P.set_process(false)
		var n := 0; var bad := []; var ready_at := -1.0; var pr := []
		var from := Time.get_ticks_usec(); var last := from; var dur := 25.0
		while Time.get_ticks_usec() - from < dur * 1e6:
			var el := (Time.get_ticks_usec() - from) / 1e6
			var p := a - Vector2(0, sp * el); var f: Vector3 = W.at(p, 40 if sp > 100 else 1.5)
			P.global_position = f; P.cam.global_position = f; M.terrain.focus = f; M.scenery.focus = f; G.m().pos = f
			await process_frame
			var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now
			n += 1; pr.append(ms)
			if ms > 30: bad.append("%.0f@%.1fs" % [ms, el])
			if ready_at < 0 and M.scenery.live.has(0): ready_at = p.distance_to(c) - 430
		pr.sort()
		print("%d m/s: %d frames, median %.1f ms, p99 %.1f, worst %.1f, base finished %d m before the fence, slow: %s" % [sp, n, pr[n / 2], pr[int(n * 0.99)], pr[-1], ready_at, bad.slice(0, 14)])
		P.set_physics_process(true)
		P.teleport(W.at(W.sites[0].c + Vector2(9000, 0), 1)); for i in 200: await process_frame
	quit()
