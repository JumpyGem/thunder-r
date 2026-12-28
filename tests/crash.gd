extends SceneTree
## Leaving aircraft in the air, tail rotor and engine failures, crashes, parachutes and wrecks coming back.
var bad := 0
var G; var W; var M; var P
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func sec(t: float) -> void: for i in int(t * 60): await physics_frame
func seat(model: String, up: float) -> Array:
	if P.veh: M.ask_seat(""); await sec(0.2)
	P.jumper = false; P.chute = false; P.velocity = Vector3.ZERO
	G.m().hp = 100.0; G.m().status = "ok"
	var free: Array = G.s.vehicles.values().filter(func(x): return x.model == model and x.fac == 0 and x.hp > 0 and not M.occupied(x.id) and not M.ai.roster.reserved(x.id))
	var v = free[0] if free.size() > 0 else G.s.vehicles[G.add_vehicle(model, 0, "", P.global_position + Vector3(0, 1, 30), 0.0)] # every one is out on patrol
	v.hp = float(root.get_node("D").VEHICLES[model].hp); v.erase("fail"); v.erase("doom")
	var at: Vector3 = v.home; P.teleport(at + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	v.pos = at; var n = M.vehicles[v.id]; n.global_position = at; n.t_pos = at
	M.ask_seat(v.id); await sec(0.1)
	if P.veh != n or n.ai: print("  who: occupied ", M.occupied(v.id), " reserved ", M.ai.roster.reserved(v.id), " ai ", n.ai, " hp ", v.hp, " me ", G.m().status, " placed ", P.placed, " mine ", P.veh.vid if P.veh else "", " seats ", M.seats)
	check(P.veh == n, "in the " + model)
	n.global_position.y += up; n.throttle = 1.0; n.on_ground = false
	if n.kind == "jet": n.air = {"v": -n.global_basis.z * 110.0, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "landed": 0.0}; n.throttle = 0.8
	await sec(0.3)
	return [v, n]
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://crash%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player
	var part := OS.get_environment("PART")
	if part in ["", "a"]: await one()
	if part in ["", "b"]: await two()
	if part in ["", "c"]: await three()
	print("FAILS: ", bad); quit()
func one() -> void:
	# 1 jump out of a hovering helicopter
	var a = await seat("Utility helicopter", 160.0); var v = a[0]; var n = a[1]
	M.ask_seat(""); await sec(1.0)
	if not M.falls.loose.has(v.id): print("  who: occupied ", M.occupied(v.id), " reserved ", M.ai.roster.reserved(v.id), " ai ", n.ai, " hp ", v.hp, " pos ", v.pos, " home ", v.home, " seats ", M.seats)
	check(M.falls.loose.has(v.id), "empty helicopter is falling, not frozen (%.0f m)" % (v.pos.y - W.sites[0].h))
	check(P.jumper, "you are in free fall"); var top := 0.0; var spun := 0.0; var ly = v.yaw
	for i in 1200:
		await physics_frame; spun += absf(angle_difference(ly, v.yaw)); ly = v.yaw
		if v.hp <= 0: break
	check(v.hp <= 0 and spun > TAU, "it spun %.1f turns and blew up on the ground" % (spun / TAU))
	check(P.chute, "parachute open at %.0f m" % (P.global_position.y - W.sites[0].h))
	for i in 3000: await physics_frame; if not P.jumper: break
	check(G.m().hp > 90 and P.is_on_floor(), "landed softly with %d health" % G.m().hp)
	check(n.hurt_l == 3 and n.global_position.y - W.sites[0].h < 3, "burnt wreck on the ground")
func two() -> void:
	# 2 tail rotor failure, pilot does nothing
	var a = await seat("Attack helicopter", 120.0); var v = a[0]; var n = a[1]
	M.host_hit("", "", v.id, 560.0); v.fail = "tail"; await sec(4)
	check(n.spin > 3.0, "tail spin %.1f rad/s, falling %.1f m/s" % [n.spin, n.vy])
	for i in 1500: await physics_frame; if v.hp <= 0: break
	check(v.hp <= 0 and G.m().status == "down", "crashed and exploded, pilot badly hurt (%s)" % G.m().status)
	v.hp = 800.0; v.pos = v.home
	# 3 same, but cushioned with Space
	a = await seat("Attack helicopter", 70.0); v = a[0]; n = a[1]
	M.host_hit("", "", v.id, 560.0); v.fail = "tail"; Input.action_press("jump"); await sec(20); Input.action_release("jump")
	check(v.hp > 0 and n.on_ground, "holding Space: hard landing survived, aircraft %d, pilot %d" % [v.hp, G.m().hp])
func three() -> void:
	# 4 fighter into the ground
	var a = await seat("Fighter jet", 300.0); var v = a[0]; var n = a[1]; P.invert_y = false; P.easy = false; n.basis = Basis.from_euler(Vector3(-0.9, n._yaw(), 0)); n.air.v = -n.basis.z * 130.0
	for i in 900: await physics_frame; if v.hp <= 0: break
	check(v.hp <= 0, "fighter dived in and exploded"); v.hp = 600.0; v.pos = v.home
	# 5 fighter abandoned
	a = await seat("Fighter jet", 300.0); v = a[0]; n = a[1]; M.ask_seat(""); var fr: Vector3 = v.pos
	for i in 3600: await physics_frame; if v.hp <= 0: break
	check(v.hp <= 0, "empty fighter flew on %d m and crashed" % fr.distance_to(v.pos))
	# 6 shot out of the sky
	a = await seat("Cargo plane", 300.0); v = a[0]; n = a[1]; M.host_hit("", "", v.id, 1300.0)
	check(v.hp > 0 and v.get("fail", "") == "engine" and P.veh == n, "shot down: burning, engine out, still flyable")
	await sec(1); check(n.hurt_l == 2, "on fire")
	# 7 AI pilot
	M.ask_seat(""); await sec(0.2)
	var id: String = G.s.members.values().filter(func(q): return q.bot and q.fac == 0 and q.role == "Pilot")[0].id
	var b = M.ai.bots[id]; v = G.s.vehicles.values().filter(func(x): return x.model == "Attack helicopter" and x.fac == 0)[0]
	v.hp = 800.0; v.erase("fail"); v.erase("doom"); v.pos = Vector3(P.global_position.x + 120, W.height(Vector2(P.global_position.x + 120, P.global_position.z)) + 110, P.global_position.z); b.veh = v.id; b.vs = 30.0; b.path = PackedVector2Array([Vector2(v.pos.x, v.pos.z + 3000)]); b.home = v.home; b.back = false; b.i = 0; b.pos = v.pos; M.bot_seat(id, v.id, true)
	await sec(0.5); M.host_hit("", "", v.id, 600.0); await sec(0.5)
	check(b.has("chute") and M.falls.loose.has(v.id), "AI pilot bailed out")
	for i in 3000: await physics_frame; if not b.has("chute") and v.hp <= 0: break
	check(v.hp <= 0 and not b.has("chute"), "their helicopter crashed (%d) and they landed (%s at %.0f m, loose %s)" % [v.hp, not b.has("chute"), b.pos.y - W.height(Vector2(b.pos.x, b.pos.z)), M.falls.loose.has(v.id)])
