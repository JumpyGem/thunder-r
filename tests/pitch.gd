extends SceneTree
## From a steep climb: how long to point down again. Then A and D: full rolls in the air both ways, height kept, levelling out, and steering on the ground.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://pi%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; var P = M.player; P.easy = true; P.simple = not OS.has_environment("QUICK")
	var cs := OS.get_environment("PLANE"); var big := cs == "Cargo plane"
	var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0 and not M.occupied(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	for i in 30: await physics_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	var put := func(up: float, pitch: float, sp: float):
		var at := Vector2(-3000, 2000); n.global_position = Vector3(at.x, W.height(at) + up, at.y); n.basis = Basis.from_euler(Vector3(pitch, -PI * 0.5, 0)); v.pos = n.global_position
		n.air = {"v": -n.basis.z * sp, "w": Vector3.ZERO, "thr": 0.9, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; n.throttle = 0.9; n.on_ground = false; M.atc.state = "away"
		P.aim_d = Vector2(n._yaw(), pitch); P.aim_idle = 0.0; P.lead = Vector2.ZERO
	var gam := func() -> float: return rad_to_deg(asin(clampf(n.air.v.y / n.air.v.length(), -1, 1)))
	var S: float = P._steep()
	await put.call(2200.0, S * 0.9, 110.0 if big else 160.0)
	for i in 60: await physics_frame
	var from: float = gam.call(); var lvl := 0.0; var dn := 0.0; var most := 0.0
	P.turn(Vector2(0, S * 4.0)) # pull the mouse right back
	check(P.aim_d.y < 0, "mouse back points down")
	for i in 60 * 40:
		P.aim_idle = 0.0; await physics_frame
		var g: float = gam.call(); most = minf(most, n.air.n)
		if lvl == 0 and g < 0: lvl = i / 60.0
		if g < -rad_to_deg(S) * 0.8: dn = i / 60.0; break
	check(lvl > 0 and lvl < (9.0 if big else 4.0) and dn > 0 and dn < (18.0 if big else 8.0), "%s from %.0f deg up: level in %.1f s, steep dive in %.1f s, hardest push %.1f G" % [cs, from, lvl, dn, most])
	for k in ["right", "left"]:
		await put.call(700.0, 0.0, 120.0 if big else 160.0)
		for i in 60: await physics_frame
		var h0: float = n.global_position.y; var y0: float = atan2(-n.air.v.x, -n.air.v.z); var tot := 0.0; var up := false; var last: Basis = n.basis; var one := 0.0; var low := INF
		Input.action_press(k)
		for i in 60 * (12 if big else 5):
			await physics_frame
			var a: float = last.x.signed_angle_to(n.basis.x, n.basis.z); tot += a; last = n.basis; low = minf(low, n.global_position.y); if n.basis.y.y < -0.8: up = true
			if one == 0 and absf(tot) > TAU: one = i / 60.0
		Input.action_release(k)
		var t := 0.0
		for i in 60 * 10: await physics_frame; t = i / 60.0; if n.basis.y.y > 0.97 and absf(n.air.w.z) < 0.2: break
		check(up and one > 0 and signf(tot) == (-1.0 if k == "right" else 1.0), "%s rolls %s right over: %.1f turns, first in %.1f s" % [k, cs, absf(tot) / TAU, one])
		check(t < (8 if big else 4) and h0 - low < (160 if big else 90) and absf(angle_difference(y0, atan2(-n.air.v.x, -n.air.v.z))) < 0.3, "levels in %.1f s, dropped %.0f m, swung %.0f deg, stalled %s" % [t, h0 - low, rad_to_deg(angle_difference(y0, atan2(-n.air.v.x, -n.air.v.z))), n.air.stalled])
	# the same low down must stay safe
	await put.call(45.0, 0.0, 120.0); Input.action_press("right"); var hp: float = v.hp; var lo := INF
	for i in 60 * 8: await physics_frame; lo = minf(lo, n.global_position.y - W.height(Vector2(n.global_position.x, n.global_position.z)))
	Input.action_release("right"); check(v.hp >= hp and lo > 4, "rolling for 8 s starting 45 m up: lowest %.0f m" % lo)
	if not big: # realistic flying
		P.easy = false; await put.call(700.0, 0.0, 160.0); var yaw0: float = n._yaw(); var tot := 0.0; var last: Basis = n.basis
		Input.action_press("right")
		for i in 180: await physics_frame; tot += last.x.signed_angle_to(n.basis.x, n.basis.z); last = n.basis
		Input.action_release("right"); check(tot < -TAU, "realistic: D rolls %.1f turns in 3 s" % [-tot / TAU])
		await put.call(700.0, 0.0, 160.0); P.lead = Vector2.ZERO
		for i in 180: P.push_stick(Vector2(0, 0.02)); await physics_frame
		check(gam.call() < -20, "realistic: mouse back goes down (%.0f deg)" % gam.call()); P.easy = true
	print("FAILS: ", bad); quit()
