extends SceneTree
## Lets the computer soldiers live a sped-up day and checks what they do.
var G; var W; var M; var fails := 0
func check(ok: bool, t: String) -> void:
	print(("ok    " if ok else "FAIL  ") + t); if not ok: fails += 1
func run(sec: float) -> void:
	var t := 0.0
	while t < sec: M.ai.tick(0.05); t += 0.05; if int(t * 20) % 200 == 0: await process_frame
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W"); G.save_path = "user://ai_test.save"
	if FileAccess.file_exists(G.save_path): DirAccess.remove_absolute(G.save_path)
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	while not P.placed: await physics_frame
	var by := {}
	for q in G.s.members.values(): by[q.fixed] = q.id
	# border patrol by a named soldier, start to finish
	G.act("job", {"id": by.Sandstorm, "job": "Border patrol"}); G.act("job", {"id": by.Graystripe, "job": "Mess hall cook"}); G.act("job", {"id": by.Leafpool, "job": "Air recon"})
	G.act("role", {"id": by.Leafpool, "role": "Pilot"})
	var why := {}
	var drove := false; var flew := false; var mx := 0.0; var stuck := 0
	for i in 60:
		await run(20)
		var a = M.ai.bots[by.Sandstorm]; if a.veh != "": drove = true
		if not drove and i % 6 == 0:
			for v in G.s.vehicles.values(): if v.fac == 0 and v.owner == "" and root.get_node("D").VEHICLES[v.model].kind == "car": print("     ", i, " ", v.model, " hp ", v.hp, " off ", int(v.pos.distance_to(v.home)), " by ", M.seats.keys().filter(func(k): return M.seats[k][0] == v.id).map(func(k): return [G.s.members[k].fixed, G.s.members[k].status, M.ai.bots[k].goal if M.ai.bots.has(k) else "", G.s.members[k].job.get("name", ""), M.ai.bots[k].back if M.ai.bots.has(k) and M.ai.bots[k].has("back") else "", M.ai.bots[k].i if M.ai.bots.has(k) else -1, M.ai.bots[k].path.size() if M.ai.bots.has(k) else -1]))
		var l = M.ai.bots[by.Leafpool]
		if l.veh != "" and G.s.vehicles[l.veh].model.contains("helicopter"): flew = true; mx = maxf(mx, G.s.vehicles[l.veh].pos.y)
		if OS.has_environment("DBG") and i % 3 == 0: var gb = M.ai.bots[by.Graystripe]; print(i, " h ", snappedf(G.s.hour, 0.1), " ", gb.goal, " ", gb.pos, " t ", gb.t, " path ", gb.path.size(), " ", G.s.members[by.Graystripe].job)
		if G.s.members[by.Sandstorm].job.is_empty() and G.s.members[by.Graystripe].job.is_empty() and G.s.members[by.Leafpool].job.is_empty() and i > 20: break
	var sb = M.ai.bots[by.Sandstorm]; if not G.s.members[by.Sandstorm].done: print("     stuck: goal ", sb.goal, " drove ", drove, " veh ", sb.veh, " pos ", sb.pos, " path ", sb.path.size(), " i ", sb.i, " t ", sb.t, " step ", G.s.members[by.Sandstorm].job.get("step", -1), " hour ", G.s.hour, " status ", G.s.members[by.Sandstorm].status, " near ", M.vehicles.values().filter(func(v): return v.global_position.distance_to(sb.pos) < 14).map(func(v): return [v.model, v.vid, v.global_position]))
	check(drove and G.s.members[by.Sandstorm].done, "Sandstorm drives the whole border patrol")
	check(G.s.members[by.Graystripe].done, "Graystripe cooks in the mess hall")
	check(flew and G.s.members[by.Leafpool].done, "Leafpool flies recon (up to %d m)" % int(mx))
	for b in M.ai.bots.values():
		if b.active and b.veh == "" and not G.s.members[b.id].status == "down":
			var w: float = W.height(Vector2(b.pos.x, b.pos.z)); if absf(b.pos.y - w) > 1.2: stuck += 1
	check(stuck == 0, "soldiers keep their feet on the ground (%d floating)" % stuck)
	# night
	G.s.hour = 22.5
	for b in M.ai.bots.values(): b.t = 0.5
	await run(420)
	var bed := 0; var guard := 0
	for b in M.ai.bots.values(): if G.s.members[b.id].fac == 0: bed += int(b.goal in ["bed", "sleep"]); guard += int(b.goal == "guard")
	check(bed > 6 and guard >= 1, "at night %d are in bed and %d keep watch" % [bed, guard])
	# raid
	G.s.hour = 11.0
	for b in M.ai.bots.values(): b.t = 0.5
	var n0: int = G.s.members.size()
	M.player.teleport(Vector3(-20, W.sites[0].h, -60)); M.ai.start_raid(1)
	var rd: Array = M.ai.bots.values().filter(func(b): return b.raid); check(rd.size() >= 5, "Sky sends %d raiders" % rd.size())
	await run(500)
	var hurt := 0
	for q in G.s.members.values(): if q.status == "down" or q.hp < 100: hurt += 1
	check(G.s.members.size() < n0 or hurt > 0, "the raid turns into a real fight (%d lost, %d hurt)" % [n0 - G.s.members.size(), hurt])
	var t := Time.get_ticks_usec(); for i in 100: M.ai.tick(0.016)
	print("AI cost per frame ms: ", (Time.get_ticks_usec() - t) / 100000.0)
	DirAccess.remove_absolute(G.save_path)
	print("FAILS: ", fails); quit()
