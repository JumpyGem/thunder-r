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
	load("res://scripts/prefs.gd").mine = {"style": "longcurly", "build": "slim", "gear": [], "hat": "none"}
	var cf := OS.get_environment("CODEFILE") # the same test, joining with a code
	if cf != "":
		await until(func(): return FileAccess.file_exists(cf), 60); await create_timer(0.3).timeout; var t0 := Time.get_ticks_msec(); G.left.connect(func(t): print("  left: ", t))
		G.join_code(Codes.read(FileAccess.get_file_as_string(cf)), "Fern", 0); await until(func(): return G.codes.state != "off" and G.codes.links.has(1) and G.codes.links[1].live, 40); print("  through after %d ms" % (Time.get_ticks_msec() - t0))
	else: G.join_world("127.0.0.1", "Fern", 0)
	await until(func(): return M.in_world and M.player.placed, 20); var P = M.player
	ok(P.placed and G.s.front.posts.size() == 12 and M.front.is_inside_tree(), "joined, and has the war map")
	ok(await until(func(): return G.s.members.host.get("look", {}).get("style", "") == "fade", 10), "sees how the host made themself look")
	await until(func(): return heard.any(func(t): return t.begins_with("TANK")), 15)
	var a: PackedStringArray = heard.filter(func(t): return t.begins_with("TANK"))[0].split(" "); var vid := a[1]
	P.teleport(Vector3(float(a[2]) - 4.0, float(a[3]) + 0.5, float(a[4]))); await until(func(): return P.placed, 10); await until(func(): return G.m().pos.distance_to(P.global_position) < 2.0, 5); await create_timer(0.8).timeout; M.ask_seat(vid)
	ok(await until(func(): return P.veh != null, 5) and P.seat == 1, "in the second seat"); await create_timer(0.8).timeout
	print("  heard ", heard.slice(-4), " pos ", P.global_position, " tank ", a, " host sees ", G.m().pos, " veh here ", M.vehicles[vid].global_position if M.vehicles.has(vid) else "none"); if P.veh == null: quit(); return
	ok(P.ars.guns() == ["Shells", "Machine gun"], "has the guns: %s" % str(P.ars.guns()))
	P.yaw = 1.3; await create_timer(1.6).timeout; P.ars._use("Shells"); P.ars.fire("Shells"); await create_timer(1.2).timeout
	P.pitch = -0.35; await create_timer(0.4).timeout; M.duo.point(); ok(await until(func(): return M.duo.marks.has(G.me), 3), "marked something")
	ok(await until(func(): return P.seat == 0, 12), "given the controls"); ok(P.ars.guns().is_empty(), "and the guns went to the other seat")
	await create_timer(1.0).timeout; ok(absf(P.veh.turret_yaw) > 0.3, "sees the gunner turn the turret: %.2f" % P.veh.turret_yaw); Input.action_press("fwd"); await create_timer(5.0).timeout; Input.action_release("fwd")
	await until(func(): return "HOLES" in heard, 14); M.ask_seat(""); await create_timer(0.8).timeout
	ok(await until(func(): return G.s.front.hurt.get("r0", {"pits": []}).pits.size() == 3, 5), "sees the holes"); ok(int(G.s.front.posts[3].own) == 0, "sees who holds what")
	var at: Vector2 = G.s.front.hurt.r0.pits[0]; P.teleport(W.at(at, 0.4)); await until(func(): return P.placed, 10); await create_timer(0.8).timeout
	var u: Dictionary = P._find_use(); ok(u.get("key", "").begins_with("fix"), "offered to mend: %s" % u.get("t", "")); if u.has("run"): u.run.call()
	await create_timer(1.5).timeout; print("FAILS friend: ", bad); quit()
