extends SceneTree
## Two players in one tank and one helicopter, marks, and the war map across the network. The friend is duo_client.gd.
var bad := 0
func ok(c: bool, t: String) -> void: print("ok   host: " if c else "FAIL host: ", t); if not c: bad += 1
var G; var M
func until(f: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000:
		if f.call(): return true
		await create_timer(0.1).timeout
	return f.call()
func _init() -> void:
	await process_frame
	G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://duo%d.save" % OS.get_process_id(); root.disable_3d = true
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	load("res://scripts/prefs.gd").mine = {"style": "fade", "hat": "beret"}
	G.host_world(true); G.s.auto = false; G.s.hour = 11.0; M.front.next_try = 9999.0; M.airwar.next_raid = 9999.0
	await until(func(): return M.player.placed, 15); var P = M.player
	var cf := OS.get_environment("CODEFILE")
	if cf != "": await until(func(): return G.codes.state == "on", 15); var f0 := FileAccess.open(cf, FileAccess.WRITE); f0.store_string(Codes.pretty(G.codes.code).to_lower()); f0.close()
	ok(await until(func(): return G.s.members.values().any(func(q): return not q.bot and q.id != "host" and q.on), 25), "friend joined")
	var f: Dictionary = G.s.members.values().filter(func(q): return not q.bot and q.id != "host")[0]; f.role = "Tank crew"; f.rank = 2; var id: String = f.id
	ok(await until(func(): return f.get("look", {}).get("style", "") == "longcurly" and f.look.gear == [], 10), "sees how the friend made themself look")
	for v in G.s.vehicles.values(): if v.fac == 0 and v.model == "Main battle tank": # an idle crew may have gone for a drive in the only one
		for k in M.seats.keys(): if M.seats[k][0] == v.id and M.ai.bots.has(k): print("  tank was taken by a computer soldier: ", G.s.members[k].role); M.bot_seat(k, v.id, false); M.ai.bots[k].veh = ""; M.ai.bots[k].goal = ""
	var tk: Dictionary = G.s.vehicles.values().filter(func(v): return v.fac == 0 and v.model == "Main battle tank" and not M.occupied(v.id))[0]
	P.teleport(tk.pos + Vector3(4, 0.4, 0)); await create_timer(0.6).timeout; M.ask_seat(tk.id); await create_timer(0.4).timeout
	ok(M.seats.get("host", [""])[0] == tk.id and P.ars.guns().size() == 2, "alone in the tank, all guns are mine")
	G.tell(id, "TANK " + tk.id + " %s %s %s" % [tk.pos.x, tk.pos.y, tk.pos.z])
	ok(await until(func(): return M.seats.get(id, ["", 9]) == [tk.id, 1], 12), "friend sits in the second seat")
	ok(P.ars.guns().is_empty(), "now the guns are theirs"); var am: int = G.ammo(tk).Shells
	ok(await until(func(): return G.ammo(tk).Shells < am, 12), "they fire a shell: %d to %d" % [am, G.ammo(tk).Shells])
	ok(absf(M.vehicles[tk.id].turret_yaw) > 0.5, "and the turret turns here too: %.2f" % M.vehicles[tk.id].turret_yaw)
	ok(await until(func(): return M.duo.marks.has(id), 10), "their mark arrives")
	await create_timer(0.8).timeout # time for the friend to see it as well
	if M.duo.marks.has(id):
		var c0: int = G.m().money; var c1: int = f.money; M.duo.struck("host", M.duo.where(M.duo.marks[id])); ok(G.m().money == c0 + 500 and f.money == c1 + 500 and not M.duo.marks.has(id), "hitting it pays us both")
	G.act("swap", {"vel": Vector3.ZERO}); await create_timer(0.4).timeout
	ok(M.seats.host == [tk.id, 1] and M.seats[id] == [tk.id, 0] and P.seat == 1 and P.ars.guns().size() == 2, "controls handed over, I am the gunner"); P.yaw = 0.9
	ok(await until(func(): return absf(M.vehicles[tk.id].turret_yaw) > 0.3, 5), "my turret turns")
	var p0: Vector3 = M.vehicles[tk.id].global_position; ok(await until(func(): return M.vehicles[tk.id].global_position.distance_to(p0) > 4.0, 14), "and they drive me")
	M.ask_seat(""); await create_timer(0.3).timeout
	var b: Dictionary = W.base_of(0); for i in 3: M.explode(W.at(b.c + W.in_base(0, "air", Vector2(-100 + i * 40, -330)), 0.3), 8.0, ""); G.s.front.posts[3].own = 0; G.dirty = true
	ok(G.s.front.hurt.r0.pits.size() == 3, "three holes in the runway"); G.tell(id, "HOLES")
	ok(await until(func(): return G.s.front.hurt.get("r0", {"pits": []}).pits.size() == 2, 14), "the friend fills one in")
	await until(func(): return G.pids.is_empty(), 12)
	print("FAILS host: ", bad); G.close(); quit()
