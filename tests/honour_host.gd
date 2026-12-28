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
	G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://hoh%d.save" % OS.get_process_id(); root.disable_3d = true
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(true); G.s.auto = false; G.s.hour = 11.0; M.front.next_try = 9999.0; M.airwar.next_raid = 9999.0
	await until(func(): return M.player.placed, 15); var P = M.player
	ok(await until(func(): return G.s.members.values().any(func(q): return not q.bot and q.id != "host" and q.on), 25), "friend joined")
	var f: Dictionary = G.s.members.values().filter(func(q): return not q.bot and q.id != "host")[0]; f.role = "Tank crew"; f.rank = 2; var id: String = f.id
	M.surprise.next = 9999.0; var U = M.surprise; f.kills = 3; f.duties = 20; f.money = 20000
	ok(await until(func(): return f.get("livery", "") == "Tiger", 15), "friend bought Tiger"); f.role = "Pilot"
	var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == "Attack helicopter" and not M.occupied(x.id))[0]
	G.tell(id, "FLY %s %s %s %s" % [v.id, v.pos.x, v.pos.y, v.pos.z]); ok(await until(func(): return M.vehicles[v.id].coat == "Tiger" and M.vehicles[v.id].tally == 3, 14), "their helicopter turns Tiger here too")
	ok(await until(func(): return f.get("rec", false), 5), "they are put forward: %s" % [[f.get("rec"), f.rank, load("res://scripts/honours.gd").points(f), f.get("medals"), f.role]]); G.act("rank", {"id": id, "rank": f.rank + 1}); await until(func(): return not M.seats.has(id), 10)
	P.teleport(W.at(W.base_of(0).c + Vector2(4, 0), 0.4)); ok(await until(func(): return P.placed and U._begin(["spy"]), 10), "spy"); var sp: String = U.S().who; await create_timer(1.0).timeout; G.tell(id, "SPY %s" % sp)
	ok(await until(func(): return U.S().is_empty(), 14) and f.get("spies", 0) == 1, "the friend catches the spy")
	U._begin(["power"]); await create_timer(1.5).timeout; G.tell(id, "POWER")
	await until(func(): return G.pids.is_empty(), 12)
	print("FAILS host: ", bad); G.close(); quit()
