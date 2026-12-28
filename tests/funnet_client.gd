extends SceneTree
func _init() -> void:
	await create_timer(3.0).timeout
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.join_world("127.0.0.1", "Fern", 0); var t0 := Time.get_ticks_msec(); var P; var F; var step := 5 if OS.get_environment("PARTY") != "" else 0
	while Time.get_ticks_msec() - t0 < 80000 and step < 9:
		await create_timer(0.1).timeout
		if not M.in_world or M.player == null: continue
		P = M.player; F = M.fun
		match step:
			0: if F.ev.get("st", "") == "join" and P.placed: step = 1; print("client: sees ", F.title(), " starting"); G.act("fun_join", {"car": "Zenith"})
			1: if F.mine() and F.ev.st == "go": step = 2; print("client: racing in a ", P.veh.model if P.veh else "nothing", ", sees rivals ", M.vehicles.keys().filter(func(k): return k.begins_with("tr")).size(), ", host car ", M.vehicles.has(F.ev.who.host.veh)); Input.action_press("fwd"); await create_timer(4.0).timeout; print("client: speed ", int(P.veh.speed), " gate posts ", F.posts.size()); Input.action_release("fwd")
			2: if F.ev.is_empty(): step = 3; await create_timer(1.0).timeout; print("client: out of the car ", P.veh == null, " placed ", P.placed)
			3: if F.ev.get("st", "") == "join": step = 4; print("client: joins the dogfight"); G.act("fun_join", {}); await create_timer(0.8).timeout; G.act("fun_now")
			4: if F.mine() and F.ev.st == "go": step = 5; await create_timer(1.0).timeout; print("client: flying ", P.veh.model if P.veh else "nothing", " at ", int(P.veh.air.v.length()) if P.veh else 0, " m/s, gun ", P.ars.now())
			5: if not F.party.is_empty(): step = 6; print("client: still in my jet after host left ", P.veh != null); G.act("fun_quit"); await create_timer(2.0).timeout; print("client: event over ", F.ev.is_empty(), " on foot ", P.veh == null); var s = W.sites[15]; P.teleport(Vector3(s.c.x + 2, s.h, s.c.y - 19)); await create_timer(9.0).timeout; print("client: party stage ", F.stage != null, ", people here ", M.people.size(), ", use ", P._find_use().get("t", "")); step = 9
	print("client: done at step ", step); quit()
