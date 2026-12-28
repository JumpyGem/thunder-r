extends SceneTree
## Real time, full speed: is there always ground to look at around the aircraft? Then the fighter's top speed.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://ho%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	while not P.placed: await process_frame
	for i in 300: await process_frame
	for z in [128, 256, 512, 1024, 2048]: var t := Time.get_ticks_usec(); M.terrain._build(Vector3i(3, 3 if z < 512 else 0, z)); print("  m/s build size ", z, " takes ms ", (Time.get_ticks_usec() - t) / 1000)
	Engine.max_fps = 60; var T = M.terrain
	for turn in [0.0, 0.35]:
		var q: Vector2 = W.sites[0].c + Vector2(0, 600); var h := 0.0; var worst := 0; var frames := 0; var gap := 0; var both := 0; var where := []; P.set_physics_process(false); P.set_process(false)
		for i in 400: T.focus = W.at(q, 130); M.scenery.focus = T.focus; P.global_position = T.focus; await process_frame
		print("  m/s settled: not there ", T.want.keys().filter(func(k): return not T.chunks.has(k)).size(), " extra ", T.chunks.size() - T.want.size())
		var last := Time.get_ticks_usec(); var from := last
		while Time.get_ticks_usec() - from < 30e6:
			var now := Time.get_ticks_usec(); var dt := (now - last) / 1e6; last = now
			h += turn * dt; q += Vector2(sin(h), -cos(h)) * 260.0 * dt
			var f: Vector3 = W.at(q, 130); P.global_position = f; P.cam.global_position = f; T.focus = f; M.scenery.focus = f; G.m().pos = f
			await process_frame
			var miss := 0
			for k in T.chunks: if T.chunks[k].visible and T._under(k): both += 1; break
			for d in [0.0, 300.0, 800.0, 1500.0, 2500.0]: for a in 8:
				var s := q + Vector2(d, 0).rotated(a * PI / 4); var ok := false
				for k in T.chunks:
					var c = T.chunks[k]; var nd = c.node if c is Dictionary else c
					if Rect2(k.x * float(k.z), k.y * float(k.z), k.z, k.z).has_point(s) and is_instance_valid(nd) and nd.visible: ok = true; break
				if not ok: miss += 1; if where.size() < 6: where.append("%d m" % d)
			if frames % 240 == 0: print("  m/s t=%.0f missing %d  chunks %d want %d not there %d pending %d done %d ops left %d build ms %.0f near %s" % [(now - from) / 1e6, miss, T.chunks.size(), T.want.size(), T.want.keys().filter(func(k): return not T.chunks.has(k)).size(), T.pending.size(), T.done.size(), T.cur.ops.size() - T.cur.i if not T.cur.is_empty() else 0, 0, T.loaded(f)])
			frames += 1; if miss: gap += 1
			worst = maxi(worst, miss)
		print("260 m/s, turning ", turn, ": frames ", frames, ", with missing ground ", gap, ", overlapping ", both, ", worst ", worst, " of 40 spots ", where)
	quit()
