extends SceneTree
var bad := 0
func ok(c: bool, t: String) -> void: print("ok   friend: " if c else "FAIL friend: ", t); if not c: bad += 1
var G; var M; var heard := []
func until(f: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000:
		if f.call(): return true
		await create_timer(0.1).timeout
	return f.call()
func _init() -> void:
	await create_timer(4.0).timeout
	G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.toast.connect(func(t): heard.append(t))
	G.join_world("127.0.0.1", "Fern", 0); await until(func(): return M.in_world and M.player.placed, 20); var P = M.player
	ok(P.placed and G.s.front.posts.size() == 12 and M.front.is_inside_tree(), "joined, and has the war map")
	await until(func(): return G.m().get("kills", 0) == 3, 10); G.act("coat", {"p": "Tiger"})
	var word := func(w: String) -> Array: await until(func(): return heard.any(func(t): return t.begins_with(w)), 25); return Array(heard.filter(func(t): return t.begins_with(w))[0].split(" "))
	var a: Array = await word.call("FLY"); P.teleport(Vector3(float(a[2]) + 3.0, float(a[3]) + 0.5, float(a[4]))); await until(func(): return P.placed, 10); await create_timer(0.8).timeout; M.ask_seat(a[1])
	ok(await until(func(): return P.veh != null and P.veh.coat == "Tiger" and P.veh.tally == 3, 8), "my helicopter is Tiger with 3 marks")
	ok("First Victory" in G.m().get("medals", []), "has a medal"); var r0 := 2; await until(func(): return G.m().rank > r0, 10); ok(G.m().rank > r0, "promoted"); M.hud.open("Medals"); await create_timer(0.5).timeout; M.hud.close(); M.ask_seat("")
	a = await word.call("SPY"); await until(func(): return M.people.has(a[1]) or G.s.members.has(a[1]), 6); var bp: Vector3 = G.s.members[a[1]].pos; P.teleport(bp + Vector3(1.5, 0.2, 0)); await until(func(): return P.placed, 10); await create_timer(1.0).timeout
	if M.people.has(a[1]): P.teleport(M.people[a[1]].global_position + Vector3(1.2, 0.2, 0)); await until(func(): return P.placed, 10); await create_timer(0.6).timeout
	var u: Dictionary = M.surprise.use(P.global_position, G.m(), a[1]); ok(u.has("run"), "offered: %s" % u.get("t", "")); if u.has("run"): u.run.call()
	a = await word.call("POWER"); ok(await until(func(): return M.surprise.marks().size() == 3 and not M.scenery.cut.is_empty(), 5), "sees the power cut")
	await create_timer(0.5).timeout; print("FAILS friend: ", bad); quit()
