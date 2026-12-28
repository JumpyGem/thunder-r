extends SceneTree
## Realistic helicopter flying from the pilot's seat: MODEL picks which.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://chop%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; G.s.weather = 0; var P = M.player; P.tilt = true; P.sim = true; M.ai.set_process(false); M.ai.set_physics_process(false)
	var model := OS.get_environment("MODEL") if OS.has_environment("MODEL") else "Attack helicopter"
	var v = G.s.vehicles.values().filter(func(x): return x.model == model and x.fac == 0 and not M.occupied(x.id) and not M.ai.roster.reserved(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	for i in 60: await process_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await process_frame; await physics_frame
	print("T seat ", P.veh, " ", n.vid, " hp ", v.hp, " up ", n.basis.y, " d ", P.global_position.distance_to(n.global_position), " ", v.pos)
	check(P.veh == n and P.seat == 0 and P.chopping(), "in the " + model)
	var sec := func(t: float) -> void: for i in int(t * 60): G.s.vehicles[v.id].fuel = 1.0; await physics_frame
	var agl := func() -> float: return n.global_position.y - n.ground(n.global_position) + n.foot
	var nose := func() -> float: return rad_to_deg(asin(clampf(-n.basis.z.y, -1, 1)))
	var st := func(t: String) -> void: print("T %s: nose %.0f, roll %.0f, %.0f m/s, climbing %.1f, %.0f m up, power %.2f" % [t, nose.call(), rad_to_deg(atan2(-n.basis.x.y, n.basis.y.y)), n.velocity.length(), n.velocity.y, agl.call(), n.throttle])
	var high := func() -> void: n.global_position.y += 400; n.velocity = Vector3.ZERO; n.basis = Basis(Vector3.UP, n._yaw()); P.aim_q = n.basis.get_rotation_quaternion(); n.throttle = load("res://scripts/chopper.gd").even(model); n.tipping = Vector3.ZERO; P.hover = false; await sec.call(1)
	await sec.call(2); check(n.on_ground and n.velocity.length() < 0.1, "sits still on the ground")
	Input.action_press("jump"); var t := 0.0
	while t < 8 and agl.call() < 15: await sec.call(0.1); t += 0.1
	Input.action_release("jump"); st.call("lift-off"); check(t < 6, "lifts off in %.1f s" % t)
	Input.action_press("run"); await sec.call(0.1); Input.action_release("run"); await sec.call(6); var at: Vector3 = n.global_position; await sec.call(4); st.call("hover")
	check(P.hover and at.distance_to(n.global_position) < 1.5, "Shift hovers, drift %.1f m in 4 s" % at.distance_to(n.global_position))
	# the mouse: back is nose down
	await high.call(); var y0: float = n.global_position.y; P.heli_aim(Vector2(0, 0.4)); await sec.call(2.0); st.call("mouse back")
	check(nose.call() < -15, "mouse back puts the nose down"); await sec.call(3); st.call("later"); check(n.global_position.y < y0 - 5 and n.velocity.length() > 15, "and it goes lower and faster")
	P.heli_aim(Vector2(0, -0.75)); await sec.call(2); st.call("mouse forward"); check(nose.call() > 12 and n.velocity.y > 3, "mouse forward: nose up and climbing")
	# top speed, level
	await high.call(); P.heli_aim(Vector2(0, 0.38)); await sec.call(25); st.call("top speed"); check(n.velocity.length() > n.spec.top * 0.8 and n.velocity.length() < n.spec.top * 1.15 and absf(n.velocity.y) < 14, "shallow dive at top speed, %.0f of %.0f" % [n.velocity.length(), n.spec.top])
	var h0: float = n._yaw(); P.heli_aim(Vector2(1.5, 0)); var tm := 0.0; var bank := 0.0
	while tm < 15 and absf(wrapf(h0 - n._yaw() - 1.5, -PI, PI)) > 0.1: await sec.call(0.1); tm += 0.1; bank = maxf(bank, rad_to_deg(atan2(-n.basis.x.y, n.basis.y.y)))
	st.call("turn"); check(tm < 6 and bank > 25, "mouse right: 86 degree turn in %.1f s, banked %.0f" % [tm, bank])
	# loop with the mouse, all the way over
	await high.call(); P.heli_aim(Vector2(0, 0.35)); await sec.call(8); var least := 1.0; var turned := 0.0
	for i in 60 * 4: P.heli_aim(Vector2(0, -TAU / 240.0)); await physics_frame; least = minf(least, n.basis.y.y); turned += n.tipping.x / 60.0
	await sec.call(1.5); st.call("after loop"); check(least < -0.95 and turned > 4.6, "mouse loop: right over the top, %.0f degrees round" % rad_to_deg(turned)); check(n.basis.y.y > 0.7 and P.veh == n, "right way up again")
	# keys: roll and flip
	await high.call(); P.heli_aim(Vector2(0, 0.35)); await sec.call(5); least = 1.0; turned = 0.0; Input.action_press("right")
	for i in 60 * 4: await physics_frame; least = minf(least, n.basis.y.y); turned -= n.tipping.z / 60.0
	Input.action_release("right"); await sec.call(3); st.call("after rolls"); check(least < -0.9 and turned > TAU * 0.95, "A D: %.1f full rolls in 4 s" % (turned / TAU)); check(n.basis.y.y > 0.8, "levels after letting go")
	await high.call(); turned = 0.0; least = 1.0; Input.action_press("fwd"); for i in 60 * 5: await physics_frame; turned -= n.tipping.x / 60.0; least = minf(least, n.basis.y.y)
	Input.action_release("fwd"); st.call("W held 5 s"); check(turned > 5.0 and least < -0.9, "W flips it nose over tail, %.0f degrees" % rad_to_deg(turned)); P.aim_q = Quaternion(Vector3.UP, n._yaw()); await sec.call(4); st.call("4 s later"); check(n.basis.y.y > 0.7, "recovers")
	# stop from speed with Shift
	await high.call(); P.heli_aim(Vector2(0, 0.35)); await sec.call(12); Input.action_press("run"); await sec.call(0.1); Input.action_release("run"); tm = 0.0
	while tm < 30 and n.velocity.length() > 1.0: await sec.call(0.1); tm += 0.1
	check(tm < 22, "Shift stops it from speed in %.1f s" % tm)
	# sight: aim without steering
	Input.action_press("aim"); at = n.basis.z; await sec.call(1); check(at.angle_to(n.basis.z) < 0.03, "right click leaves the nose alone"); Input.action_release("aim")
	# gentle landing with the hover help, then a crash
	n.global_position = v.home + Vector3(0, 25, 0); n.velocity = Vector3.ZERO; n.basis = Basis(Vector3.UP, 0); P.aim_q = Quaternion.IDENTITY; await sec.call(0.2)
	if not P.hover: Input.action_press("run"); await sec.call(0.1); Input.action_release("run")
	var hp: float = v.hp; Input.action_press("crouch"); tm = 0.0
	while tm < 20 and not n.on_ground: await sec.call(0.1); tm += 0.1
	await sec.call(1); Input.action_release("crouch"); await sec.call(1); st.call("landed"); check(n.on_ground and v.hp >= hp - 1 and P.veh == n, "lands with Ctrl in %.0f s, condition %.0f" % [tm, v.hp])
	n.global_position.y += 150; n.throttle = 0.6; n.velocity = Vector3.ZERO; await sec.call(0.2); P.aim_q = (Basis(Vector3.UP, n._yaw()) * Basis(Vector3.RIGHT, -1.3)).get_rotation_quaternion()
	for i in 60 * 12: await physics_frame; if v.hp <= 0 or P.veh != n: break
	check(v.hp <= 0 or P.veh != n, "diving into the ground wrecks it")
	print("FAILS: ", bad); quit()
