extends SceneTree
## The organised day: jobs handed out, patrols leaving, joining in and being paid. PART picks which patrol to follow from start to finish.
var bad := 0
var G; var W; var M; var P; var R
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func op(k: String) -> Dictionary:
	for o in G.s.ops.values(): if o.fac == 0 and o.kind == k: return o
	return {}
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://roster%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player; R = M.ai.roster
	G.s.hour = 9.0; G.last_hour = 9
	if not OS.has_environment("RAIDS"): M.airwar.next_raid = 1e9 # a raid may shoot the patrol down, which is fair
	var part := OS.get_environment("PART")
	check(G.m().job.get("name", "") == "Morning briefing", "Bramblestar starts with a briefing")
	var c: Vector2 = W.sites[0].c
	P.teleport(Vector3(c.x - 60, W.sites[0].h + 0.3, c.y + 20))
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	var jobs: Array = G.s.members.values().filter(func(q): return q.bot and q.fac == 0 and not q.job.is_empty()).map(func(q): return q.job.name)
	Engine.physics_ticks_per_second = 20 # run with --fixed-fps 20: a whole patrol in under a minute
	R.wait["0 " + part] = minf(R.wait["0 " + part], 1.0)
	check(jobs.size() >= 6, "Firestar handed out: %s" % [jobs])
	for i in 900: await process_frame; if not op(part).is_empty(): break
	var o := op(part)
	check(not o.is_empty(), "%s planned, led by %s" % [o.get("name", "?"), root.get_node("D").full_name(G.s.members[o.lead]) if not o.is_empty() else "nobody"])
	if o.is_empty(): print("FAILS: 1"); quit(); return
	G.act("quit"); G.act("join", {"op": o.id}); check(G.m().job.get("op", "") == o.id, "joined: %s" % (G.m().job.steps[0].t if not G.m().job.is_empty() else "no job"))
	var money: int = G.m().money
	var v: Dictionary = G.s.vehicles.get(o.veh, {})
	if part in ["air", "border", "supply"]:
		P.set_physics_process(false); P.global_position = v.home + Vector3(3, 0.5, 0); G.m().pos = P.global_position
		for i in 9000: await process_frame; if M.seats.get(o.lead, [""])[0] == v.id: break
		check(M.seats.get(o.lead, [""])[0] == v.id, "the leader is at the controls")
		M.ask_seat(v.id); P.set_physics_process(true)
		for i in 60: await physics_frame
		check(P.veh != null and P.seat > 0, "aboard as a passenger"); check(G.m().job.get("step", -1) == 1, "step moved on")
	elif part == "drill": P.set_physics_process(false)
	o.left = minf(o.left, 2.0)
	var t := 0.0; var far := 0.0; var top := 0.0; var fast := 0.0; var low := INF; var stuck := 0.0; var last := Vector3.INF; var under := 0.0
	var ids: Array = R.live[o.id].v.duplicate()
	var wing := part == "jets"
	while t < 1500.0 and G.s.ops.has(o.id):
		await physics_frame; t += 1.0 / 20
		if OS.has_environment("SUR") and t > 60.0 and int(t * 20) % 40 == 0 and not has_meta("sur") and M.surprise._begin([OS.get_environment("SUR")]): set_meta("sur", 1); print("  surprise at %d s: %s" % [t, M.surprise.S().get("k")])
		if OS.has_environment("SUR") and int(t * 20) % 1200 == 0: print("  %d s: %s, me %s hp %d, lead %s, seats %d, truck %s, foes %d" % [t, o.state, G.m().status, G.m().hp, G.s.members.get(o.lead, {}).get("status", "gone"), M.seats.size(), v.get("pos"), M.surprise._live(M.surprise.S().get("ids", [])).size()])
		if part == "jets" and t > 200.0: o["in"] = [] # we leave, so they head home after two laps
		if OS.has_environment("LOG") and int(t * 20) % 400 == 0: print("LOG %.0f %s wall %d tower %s runs %s" % [t, o.state, Time.get_ticks_msec() / 1000, M.tower.fields[0], R.live[o.id].runs.values().map(func(r): return [r.p, int(r.s), int(r.v), r.laps, r.get("ga", false)]) if R.live.has(o.id) else ""])
		if part == "drill": P.global_position = o.pos + Vector3(2, 0, 4); G.m().pos = P.global_position
		if wing: G.m().pos = o.pos + Vector3(0, 0, 200); if o.state == "out" and (o.pos.y - W.height(Vector2(o.pos.x, o.pos.z))) > 30 and not M.seats.has(G.me): M.seats[G.me] = [G.s.vehicles.values().filter(func(x): return x.owner == "host" and x.model.begins_with("Exec"))[0].id, 0]
		if wing and M.seats.has(G.me): G.s.vehicles[M.seats[G.me][0]].pos = o.pos + Vector3(0, 0, 200)
		if G.m().job.get("steps", [{"k": ""}])[mini(G.m().job.get("step", 0), G.m().job.get("steps", [{}]).size() - 1)].k == "range" and part == "drill": break
		if ids.size() > 0:
			var p: Vector3 = G.s.vehicles[ids[0]].pos
			if last != Vector3.INF: fast = maxf(fast, p.distance_to(last) * 20)
			last = p
			far = maxf(far, Vector2(p.x, p.z).distance_to(c)); var h: float = p.y - W.height(Vector2(p.x, p.z)); top = maxf(top, h); under = minf(under, h)
	for i in 30: await physics_frame
	check(not G.s.ops.has(o.id) or part == "drill", "finished after %d s" % t)
	if ids.size() > 0:
		check(far > 1000, "went %d m out, up to %d m high, lowest %.1f, fastest step %.0f m/s" % [far, top, under, fast])
		for id in ids: check(G.s.vehicles[id].pos.distance_to(G.s.vehicles[id].home) < 1 and G.s.vehicles[id].hp > 100, "%s parked again, condition %d, %d m from its spot, falling %s" % [G.s.vehicles[id].model, G.s.vehicles[id].hp, G.s.vehicles[id].pos.distance_to(G.s.vehicles[id].home), G.s.vehicles[id].has("fail")])
	if part != "drill": check(G.m().money > money and G.m().job.is_empty(), "paid $%d" % (G.m().money - money))
	else: check(G.m().job.get("step", 0) == 1, "drill done, on to the range")
	check(M.ai.bots[o.lead].get("op", "") != o.id or part == "drill", "leader is free again, now: %s" % R.doing(G.s.members[o.lead]))
	print("FAILS: ", bad); quit()
