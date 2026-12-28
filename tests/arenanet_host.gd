extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	print("host up ", G.host_arena(true, 1000, 1, "Fighter jet", int(OS.get_environment("GM"))) == ""); var F = M.fun; var t0 := Time.get_ticks_msec(); var step := 0
	while Time.get_ticks_msec() - t0 < 58000 and step < 9:
		await create_timer(0.1).timeout
		var c: Array = G.s.members.values().filter(func(q): return q.id != "host" and q.on)
		if c.is_empty():
			if step > 0: await create_timer(0.5).timeout; print("host: friend left, teams still ", F.ev.who.size()); break
			continue
		var w: Dictionary = F.ev.who.get(c[0].id, {})
		match step:
			0: if not w.is_empty() and w.ready and F.ev.st == "go": step = 1; print("host: friend in a ", w.car, " on side ", w.side, ", ", F.ev.who.size(), " pilots, at ", int(G.s.vehicles[w.veh].pos.y), " m")
			1: await create_timer(6.0).timeout; w.safe = 0.0; F._hurt(c[0].id, "ta1_2", 500.0); step = 2; print("host: shot friend down, dead ", w.dead)
	G.close(); quit()
