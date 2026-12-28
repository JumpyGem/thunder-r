extends SceneTree
## The air station and the airport: aircraft parked, visitors landing and leaving, patrols from the station.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://fields%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	while not P.placed: await process_frame
	var f := int(OS.get_environment("F")); var s: Dictionary = W.base_of(f)
	P.set_physics_process(false); var c: Vector2 = s.c + W.in_base(f, "air", Vector2(0, -262)); P.global_position = Vector3(c.x, s.h + 1, c.y); G.m().pos = P.global_position
	var here = G.s.vehicles.values().filter(func(v): return W.field_at(Vector2(v.home.x, v.home.z), -1) == f)
	print("field %d: %s, runway %s, parked %s" % [f, W.air_name(f), M.tower.rw(f, M.tower.active(f)), here.map(func(v): return v.model)])
	if f < 7: check(here.size() >= 7, "aircraft on the flight line")
	M.tower.next[f] = 9999.0
	var id: String = M.tower.visit(f); check(id != "", "a visitor calls in: %s" % (M.tower.vis[id].model if id != "" else ""))
	M.tower.vis[id].r.s = M.tower.vis[id].r.c[3].get_baked_length() - 2600.0
	var parked := false; var left := false; var t := 0.0; var low := INF; var o := ""; var out := false; var home := false
	if f == 5: # a fighter patrol from this side
		for i in 40:
			await process_frame
			if not M.ai.roster._open(0, "jets", true): print("  no patrol: pilots free %d" % G.s.members.values().filter(func(q): return q.fac == 0 and q.role == "Pilot" and M.ai.roster.spare(q)).size())
			else:
				G.s.hour = 11.0; var k = M.ai.roster.live.keys()[-1]
				if W.field_at(Vector2(G.s.vehicles[M.ai.roster.live[k].v[0]].home.x, G.s.vehicles[M.ai.roster.live[k].v[0]].home.z), 0) >= 5: o = k; break
				M.ai.roster._cancel(k, "")
		check(o != "", "a patrol gathers at the station"); if o != "": G.s.ops[o].left = 3.0
	while t < 330.0:
		await process_frame; t += 1.0 / 20.0; P.global_position = Vector3(c.x, s.h + 1, c.y)
		if M.tower.vis.has(id):
			var x: Dictionary = M.tower.vis[id]
			if x.r.p == 5 and not parked: parked = true; x.stay = 8.0; print("  parked at %.0f s, %.0f m from the middle of the apron" % [t, Vector2(x.pos.x, x.pos.z).distance_to(c)])
			low = minf(low, x.pos.y - W.height(Vector2(x.pos.x, x.pos.z)))
		elif parked and not left: left = true; print("  gone at %.0f s" % t)
		if o != "":
			if G.s.ops.has(o):
				if M.ai.roster.live[o].runs.values().any(func(r): return r.p == 2): out = true; for r in M.ai.roster.live[o].runs.values(): if r.p == 2 and not r.has("t1"): r.t1 = true; r.laps = 9; r.p = 3; r.s = r.c[3].get_baked_length() - 3500.0
			elif out and not home: home = true; print("  patrol home at %.0f s" % t)
		if left and (o == "" or home) or Time.get_ticks_msec() > 95000: break
	check(parked, "it lands and parks"); check(left, "it leaves again"); check(low > -0.5, "never under the ground (%.1f m)" % low)
	if f == 5: check(out, "the patrol takes off"); check(home, "and comes home")
	check(M.people.keys().filter(func(k): return k.begins_with("k%d" % f)).size() > 5, "ground crew about: %d" % M.people.keys().filter(func(k): return k.begins_with("k")).size())
	if f == 7: check(M.ai.civ.size() > 6, "passengers about: %d" % M.ai.civ.size())
	print("FAILS: ", bad); quit()
