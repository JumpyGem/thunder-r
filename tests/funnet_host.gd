extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); G.save_path = "user://fn.save"; root.disable_3d = true
	for f in ["user://fn.save", "user://fn.save.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	print("host up ", G.host_world(true) == ""); var F = M.fun; var t0 := Time.get_ticks_msec(); var step := 6 if OS.get_environment("PARTY") != "" else 0; var home := Vector3.ZERO; var n0 := 0
	while Time.get_ticks_msec() - t0 < 85000 and step < 9:
		await create_timer(0.2).timeout
		var c: Array = G.s.members.values().filter(func(q): return not q.bot and q.id != "host" and q.on)
		match step:
			0: if c.size() > 0 and Time.get_ticks_msec() - t0 > 16000: step = 1; n0 = G.s.vehicles.size(); home = c[0].pos; G.act("fun_start", {"k": "race", "tr": 0, "lv": 0, "car": "Toro Furia"}); print("host: race open")
			1: if F.ev.who.size() == 2: step = 2; G.act("fun_now"); print("host: friend joined the race")
			2: if F.ev.st == "go": step = 3; print("host: go, friend seated ", M.seats.has(c[0].id), " cars out ", F.foes.size()); await create_timer(5.0).timeout; print("host: friend has moved to ", int(F.ev.who[c[0].id].s), " m, gates ", F.ev.who[c[0].id].cp); F.ev.t = 0.0
			3: if F.ev.is_empty(): step = 4; await create_timer(1.5).timeout; print("host: over, friend back within ", snappedf(c[0].pos.distance_to(home), 0.1), " m, vehicles back ", G.s.vehicles.size() == n0); G.act("fun_start", {"k": "duel", "lv": 0, "team": false})
			4: if F.ev.st == "go": step = 5; await create_timer(2.0).timeout; var v: String = F.ev.who[c[0].id].veh; print("host: friend flying at ", int(G.s.vehicles[v].pos.y), " m, ", F.ev.who.size(), " pilots"); for i in 8: G.act("hit", {"veh": v, "dmg": 25.0})
			5: await create_timer(2.0).timeout; print("host: shot friend down, score ", F.ev.who.host.pts, ", they are back up at ", int(G.s.vehicles[F.ev.who[c[0].id].veh].pos.y)); G.act("fun_quit"); step = 6
			6 when not c.is_empty(): step = 7; await create_timer(2.0).timeout; G.m().money = 9000; G.act("fun_party"); print("host: party ", not F.party.is_empty())
			7: if G.pids.is_empty(): step = 9; print("host: friend left, event cleared ", F.ev.is_empty())
	G.close(); quit()
