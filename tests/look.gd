extends SceneTree
## Looking around from the cockpit: a key unlocks the pilot's view, passengers always can, and the plane keeps flying. SHOT takes pictures.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); var shot := OS.get_environment("SHOT") != ""
	G.save_path = "user://look%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); root.disable_3d = true; await process_frame
	G.host_world(false); G.s.auto = false; G.s.hour = 10.0; G.s.weather = 0; G.s.wt = 99.0; var P = M.player; P.easy = true
	var tw = G.s.vehicles.values().filter(func(x): return x.model == "Viper twin-seat")
	check(tw.size() == 3, "%d two-seat jets in the world" % tw.size())
	for t in tw:
		var near := 99.0
		for o in G.s.vehicles.values(): if o.id != t.id: near = minf(near, Vector2(o.pos.x - t.pos.x, o.pos.z - t.pos.z).length())
		check(near > 13.0, "parked with %.0f m to the next machine" % near)
	var v = tw.filter(func(x): return Vector2(x.pos.x, x.pos.z).distance_to(W.base_of(0).c) < 900)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	for i in 900:
		if shot: M.terrain._update(); M.terrain.drain(40000); M.scenery._stream()
		await process_frame
		if P.placed and (not shot or i > 200): break
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	check(P.veh == n and P.seat == 0, "the pilot sits in front")
	var pal: String = G.s.members.values().filter(func(q): return q.fac == 0 and q.bot and q.named and q.id != G.me)[0].id
	G.s.members[pal].pos = v.pos; M._seat(pal, v.id); await physics_frame
	check(M.seats.get(pal, ["", 9]) == [v.id, 1], "a second person gets the back seat")
	check(n.eye(1).z > n.eye(0).z + 1.0 and n.eye(1).y > n.eye(0).y, "behind the pilot and a little higher")
	var up := func():
		var c: Vector2 = W.base_of(0).c + Vector2(-900, 500); n.global_position = Vector3(c.x, W.height(c) + 500.0, c.y); n.basis = Basis(Vector3.UP, 0.6)
		n.air = {"v": -n.basis.z * 150.0, "w": Vector3.ZERO, "thr": 0.7, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true, "landed": 0.0}; n.throttle = 0.7; n.on_ground = false; n.velocity = n.air.v
		v.pos = n.global_position; v.fuel = 1.0; P.aim_d = Vector2(n._yaw(), 0); P.aim_idle = 0.0
	var key := func(k: String): Input.action_press(k); var e := InputEventAction.new(); e.action = k; e.pressed = true; P._unhandled_input(e); Input.action_release(k)
	var secs := func(t: float): for i in int(t * 60): await physics_frame; await process_frame
	var pic := func(nm: String):
		if not shot: return
		root.disable_3d = false; for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("/tmp/s/%s.png" % nm); root.disable_3d = true
	for easy in [true, false]:
		P.easy = easy; P.third = false; up.call(); await secs.call(1.0)
		P.turn(Vector2(-1.4, 0)) if not easy else null
		await secs.call(1.5); check(absf(P.yaw) < 0.1, "easy flying %s: normally the view faces forward" % easy)
		up.call(); await secs.call(0.5); key.call("freelook"); check(P.free, "L unlocks the view")
		var h0: float = n._yaw(); var y0: float = n.global_position.y
		P.turn(Vector2(-1.4, 0.0)); await secs.call(4.0)
		check(absf(P.yaw - 1.4) < 0.02, "it stays where I look: %.2f" % P.yaw)
		check(absf(wrapf(n._yaw() - h0, -PI, PI)) < 0.12 and absf(n.global_position.y - y0) < 90.0, "and the plane flies on: turned %.2f, height %+.0f m" % [wrapf(n._yaw() - h0, -PI, PI), n.global_position.y - y0])
		if easy: await pic.call("look_side")
		P.turn(Vector2(-3.0, 0.0)); check(absf(P.yaw - 2.75) < 0.01, "a neck only turns so far"); await secs.call(0.3)
		if easy: await pic.call("look_back")
		key.call("freelook"); await secs.call(1.5); check(not P.free and absf(P.yaw) < 0.05, "L faces forward again: %.2f" % P.yaw)
	P.easy = true
	if shot:
		up.call(); await secs.call(0.5); await pic.call("look_front"); P.third = true; key.call("freelook"); P.turn(Vector2(-2.2, 0.12)); await secs.call(1.0); M.hud.visible = false; P.set_physics_process(false); P.cam.top_level = true; await process_frame; await process_frame
		P.cam.look_at_from_position(n.global_transform * Vector3(-7.5, 5.6, -10.0), n.global_transform * Vector3(0, 2.0, -0.6), Vector3.UP); P.cam.fov = 48; await pic.call("twin_out")
		P.cam.look_at_from_position(n.global_transform * Vector3(-3.4, 3.9, -4.6), n.global_transform * Vector3(0, 2.5, -1.3), Vector3.UP); await pic.call("twin_near"); P.set_physics_process(true); M.hud.visible = true; P.third = false
	# a tap on L1 does it with a controller
	var Pd = M.pad; up.call(); P.free = false; await secs.call(0.2); var J := InputEventJoypadButton.new(); J.button_index = 9; J.device = 0
	J.pressed = true; Input.parse_input_event(J); await secs.call(0.1); J = J.duplicate(); J.pressed = false; Input.parse_input_event(J); await secs.call(0.2)
	check(P.free, "a tap on L1 unlocks the view"); var A := InputEventJoypadMotion.new(); A.axis = JOY_AXIS_RIGHT_X; A.axis_value = -1.0; Input.parse_input_event(A); up.call(); await secs.call(0.4)
	check(P.yaw > 0.4 and absf(n.basis.get_euler().z) < 0.2, "the right stick turns the head %.2f and does not roll the plane %.2f" % [P.yaw, n.basis.get_euler().z])
	A = A.duplicate(); A.axis_value = 0.0; Input.parse_input_event(A); Pd.on = false; await secs.call(0.1)
	# swap round: now the player is the passenger
	P.free = false; up.call(); var vel: Vector3 = n.air.v; M.duo.fx("swap", {"veh": v.id, "a": G.me, "b": pal, "vel": vel}); await process_frame; P.third = false
	check(P.seat == 1, "in the back seat"); P.set_physics_process(false)
	var hold := func(t: float): for i in int(t * 60): n.global_position += -n.basis.z * 1.0; n.t_pos = n.global_position; n.tv = -n.basis.z * 60.0; await physics_frame; await process_frame
	await hold.call(0.5); await pic.call("back_front")
	P.turn(Vector2(-1.2, 0.0)); await hold.call(4.0); check(absf(P.yaw - 1.2) < 0.02, "a passenger can look around without any key: %.2f" % P.yaw); await pic.call("back_side")
	P.turn(Vector2(3.4, 0.0)); await hold.call(1.0); check(absf(P.yaw + 2.2) < 0.02, "and over the other shoulder"); await pic.call("back_back")
	print("FAILS: ", bad); quit()
