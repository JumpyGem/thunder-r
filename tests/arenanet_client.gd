extends SceneTree
func _init() -> void:
	await create_timer(5.0).timeout
	var G = root.get_node("G"); root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.join_world("127.0.0.1", "Fern", 0); var t0 := Time.get_ticks_msec(); var step := 0; var was := Vector3.ZERO
	while Time.get_ticks_msec() - t0 < 48000 and step < 9:
		await create_timer(0.1).timeout
		if not M.in_world or M.player == null: continue
		var P = M.player; var F = M.fun
		if P.veh == null or not F.mine(): continue
		var w = F.ev.who[G.me]
		match step:
			0: if w.ready and F.ev.st == "go": step = 1; await create_timer(3.0).timeout; print("client: flying ", P.veh.model, " at ", int(P.veh.velocity.length()), " m/s, sees ", M.vehicles.size(), " jets, foes ", M.vehicles.keys().filter(func(k): return F.foe(k)).size()); was = P.veh.global_position
			1: if w.dead > 0: step = 2; await create_timer(1.0).timeout; print("client: shot down by ", F.down_by, ", back up at ", int(P.veh.global_position.y), " m, moved ", int(P.veh.global_position.distance_to(was)))
			2:
				var t = ""; for k in M.vehicles: if F.foe(k): t = k; break
				var o = M.vehicles[t]; P.veh.global_position = o.global_position - Vector3(900, 0, 0); P.veh.basis = Basis(Vector3.UP, -PI / 2); await create_timer(0.4).timeout
				var n: int = P.ars.load.Missiles; G.act("homing", {"veh": P.veh.vid, "tgt": t, "vel": P.veh.velocity, "pos": P.veh.global_position}); await create_timer(0.3).timeout; print("client: missile away ", M.airwar.msls.any(func(m): return m.by == G.me)); await create_timer(6.0).timeout; print("client: kills ", w.pts, " -> ", F.ev.who[G.me].pts); step = 3
			3: G.act("arena_set", {"car": "Arrow interceptor"}); await create_timer(5.0).timeout; print("client: now in ", P.veh.model if P.veh else "nothing", " ready ", F.ev.who[G.me].ready); step = 9
	print("client: done at step ", step); quit()
