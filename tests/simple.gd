extends SceneTree
## Simple flying: a beginner with a jerky mouse flies through rings, then levelling out, holding speed, and flying permission.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://si%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; var P = M.player; P.set_gyro(0)
	var cs := OS.get_environment("PLANE")
	var v = G.s.vehicles.values().filter(func(x): return x.model == (cs if cs != "" else "Fighter jet") and x.fac == 0 and not M.occupied(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	for i in 30: await physics_frame
	# who may fly
	var m: Dictionary = G.m(); var was := [m.role, m.rank]; m.role = "Infantry"; m.rank = 1; m.school = [0, 1, 2, 3]
	M.ask_seat(v.id); await physics_frame; await physics_frame
	check(P.veh == null and not G.may_fly(m), "four lessons are not enough to fly")
	m.school = [0, 1, 2, 3, 4]; M.ask_seat(v.id); await physics_frame; await physics_frame
	check(P.veh != null and P.seat == 0 and m.role == "Infantry", "all five lessons: an infantry soldier gets the pilot's seat")
	m.role = was[0]; m.rank = was[1]
	var n = M.vehicles[v.id]
	var put := func(up: float, sp: float):
		var at := Vector2(-3000, 2000); n.global_position = Vector3(at.x, W.height(at) + up, at.y); n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = n.global_position; v.fuel = 1.0
		n.air = {"v": -n.basis.z * sp, "w": Vector3.ZERO, "thr": 0.6, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false}; n.throttle = 0.6; n.on_ground = false; M.atc.state = "away"
		P.aim_d = Vector2(n._yaw(), 0); P.aim_idle = 9.0
	var gam := func() -> float: return rad_to_deg(asin(clampf(n.air.v.y / n.air.v.length(), -1, 1)))
	for simple in ([] if OS.get_environment("PART") == "keys" else [OS.get_environment("PART") != "quick"]):
		var hit := 0; var off := 0.0; var rock := 0.0; var steps := 0; var low := 9999.0
		for run in 2:
			seed(11 + run); P.set_gyro(0 if simple else 1); await put.call(700.0, 115.0); var from: Vector3 = n.global_position
			var seen := []; var lb := 0.0; var pre := Vector3.ZERO
			for r in 5:
				var ring: Vector3 = from + Vector3((r + 1) * 1100.0, [60, -80, 90, 0, -60][r], [150, -250, 200, -150, 250][r]); var best := 9999.0
				for i in 60 * 20:
					var to: Vector3 = (ring - n.global_position)
					seen.append(Vector2(wrapf(atan2(-to.x, -to.z) - P.aim_d.x, -PI, PI), asin(to.normalized().y) - P.aim_d.y))
					if i % 20 == 0 and seen.size() > 18: # looks, and flicks the mouse too far or not far enough
						var e: Vector2 = seen[seen.size() - 18]; var px := (Vector2(-e.x, -e.y) / 0.0022 * randf_range(0.5, 2.0) + Vector2(randf_range(-45, 45), randf_range(-45, 45))).limit_length(260.0)
						P.turn(px * P.sens)
					await physics_frame
					var bk := atan2(-n.basis.x.y, n.basis.y.y); if i > 0: rock += absf(angle_difference(lb, bk)); steps += 1
					lb = bk; best = minf(best, n.global_position.distance_to(ring)); low = minf(low, n.global_position.y - W.height(Vector2(n.global_position.x, n.global_position.z)))
					if n.global_position.x > ring.x: break
				if best < 75.0: hit += 1
				off += best
		print("   beginner, %s: %d of 10 rings, %.0f m off on average, rocks %.0f deg a second, lowest %.0f m" % ["simple" if simple else "quick", hit, off / 10.0, rad_to_deg(rock) / (steps / 60.0), low])
		if simple: check(hit >= 8 and low > 30, "a beginner hits most rings (%d of 10)" % hit)
	if OS.get_environment("PART") != "keys": print("FAILS: ", bad); quit(); return
	await put.call(700.0, 115.0); P.turn(Vector2(0, -0.5)); for i in 120: await physics_frame
	check(gam.call() > 6.0, "mouse forward climbs (%.0f deg)" % gam.call())
	P.turn(Vector2(0, 2.0)); for i in 240: await physics_frame
	check(gam.call() < -12.0, "mouse back dives (%.0f deg)" % gam.call())
	P.turn(Vector2(1.0, 0)); for i in 60: await physics_frame
	Input.action_press("run"); await physics_frame; await physics_frame; Input.action_release("run")
	for i in (540 if cs == "Cargo plane" else 240): await physics_frame
	var h0: float = n.global_position.y; var b := rad_to_deg(atan2(-n.basis.x.y, n.basis.y.y)); for i in 600: await physics_frame
	check(absf(gam.call()) < 1.5 and absf(b) < 4.0 and absf(n.global_position.y - h0) < 25.0, "Shift: level again, %.1f deg, leaning %.1f, height changed %.0f m in 10 s" % [gam.call(), b, n.global_position.y - h0])
	Input.action_press("fwd"); for i in 200: await physics_frame
	Input.action_release("fwd"); for i in 30: await physics_frame
	var s0: float = n.air.v.length(); for i in 60 * 15: await physics_frame
	check(absf(n.air.v.length() - s0) < 8.0, "keeps its speed when W is let go: %.0f then %.0f m/s" % [s0, n.air.v.length()])
	Input.action_press("back"); for i in 60 * 12: await physics_frame
	Input.action_release("back"); check(n.air.v.length() < s0 - 10.0 and not n.air.stalled, "S slows down, no stall: %.0f m/s" % n.air.v.length())
	print("FAILS: ", bad); quit()
