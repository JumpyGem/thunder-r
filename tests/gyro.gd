extends SceneTree
## The jet's gyro stages: pulling up while on its side has to swing the nose sideways, and each stage levels itself as much as it says.
var bad := 0; var G; var W; var M; var P; var n
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func air(bank: float) -> void:
	n.global_position = Vector3(n.global_position.x, W.height(Vector2(n.global_position.x, n.global_position.z)) + 1500.0, n.global_position.z)
	n.basis = Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, bank); n.on_ground = false; n.throttle = 0.8; n.speed = 170.0
	n.air = {"v": -n.basis.z * 170.0, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "landed": 0.0}
	P.lead = Vector2.ZERO; P.aim_d = Vector2(0.7, 0)
func fly(sec: float, stick := Vector2.ZERO) -> void:
	for i in int(sec * 60): P.lead = stick; await physics_frame
func bank() -> float: return rad_to_deg(atan2(n.global_basis.x.y, n.global_basis.y.y))
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W"); G.save_path = "user://gyro%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; P = M.player; P.invert_y = true
	var v = G.s.vehicles.values().filter(func(x): return x.model == "Fighter jet" and x.fac == 0)[0]; n = null
	var r: Vector2 = W.sites[0].c + W.in_base(0, "air", Vector2(-440, -330)); var at := Vector3(r.x, W.sites[0].h + 0.3, r.y)
	P.teleport(at + Vector3(0, 0.3, 4)); G.m().pos = at + Vector3(0, 0.3, 4)
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	var seat := func():
		v.pos = at; v.yaw = -PI / 2; n = M.vehicles[v.id]; n.global_position = at; n.t_pos = at; n.rotation = Vector3(0, -PI / 2, 0); n.t_rot = n.quaternion; n.velocity = Vector3.ZERO
		P.global_position = at + Vector3(0, 0.3, 4); G.m().pos = P.global_position; M.ask_seat(v.id)
	await seat.call(); await process_frame; await physics_frame; check(P.veh == n, "sat in the jet")
	for g in ([3, 2] if OS.has_environment("SWAP") else [2, 3]): # W alone gets it off the ground
		P.set_gyro(g); n.global_position = at; n.rotation = Vector3(0, -PI / 2, 0); n.velocity = Vector3.ZERO; n.speed = 0; n.throttle = 0; n.air = {}; n.on_ground = true; v.hp = n.spec.hp; await fly(1.5)
		M.atc.reset(); n.air.rolling = false; n.global_position = at; Input.action_press("fwd"); var top := 0.0
		for i in 1500: await physics_frame; top = maxf(top, n.global_position.y - at.y); if top > 60: break
		Input.action_release("fwd"); check(top > 60 and v.hp >= n.spec.hp * 0.99, "%s: takes off with W alone, %d m up, wheels %s" % [P.GYROS[g], top, "down" if n.air.get("gear", true) else "up"]); print("   tower: ", M.atc.state, " rolling: ", n.air.get("rolling", "-"), " runway: ", load("res://scripts/flyhelp.gd").runway(n.global_position, Vector2(-n.basis.z.x, -n.basis.z.z).normalized())); print("   speed %.0f throttle %.2f fuel %.2f on ground %s seat %s hp %.0f at %s" % [n.speed, n.throttle, v.get("fuel", 1.0), n.on_ground, P.veh == n, v.hp, n.global_position - at])
	for g in 5:
		P.set_gyro(g)
		if g >= 2:
			for side in [-1.0, 1.0]:
				air(side * PI / 2); var y0: float = n._yaw(); var h0: float = n.global_position.y; await fly(2.5, Vector2(0, -1)) # the mouse pushed forward is "up"
				var got := rad_to_deg(wrapf(n._yaw() - y0, -PI, PI)); check(got * side > 35.0 and n.global_position.y - h0 < 60.0, "%s: on its %s side, up swings the nose %d degrees sideways, height %+d m" % [P.GYROS[g], "left" if side > 0 else "right", got, n.global_position.y - h0])
		air(deg_to_rad(60)); await fly(5.0); var b := bank()
		check(absf(b) < 12.0 if g <= 2 else absf(b) > 35.0, "%s: let go at 60 degrees, 5 s later it is at %d" % [P.GYROS[g], b])
		if g >= 3: air(PI); await fly(3.0); check(absf(bank()) > 120.0, "%s: stays upside down, %d degrees" % [P.GYROS[g], bank()])
		if g >= 2: air(0); var up0: float = n.global_position.y; await fly(1.2, Vector2(0, -0.6)); check(n.global_position.y - up0 > 15.0, "%s: level, up climbs %d m" % [P.GYROS[g], n.global_position.y - up0])
		if g >= 2: air(0); await fly(0.5, Vector2(0.5, 0)); check(bank() < -20.0, "%s: mouse to the right rolls right, %d degrees" % [P.GYROS[g], bank()])
	P.set_gyro(3); Input.action_press("gyro"); await physics_frame; await physics_frame; Input.action_release("gyro"); check(P.gyro == 4 and not P.easy, "N goes on to the next stage: %s" % P.GYROS[P.gyro])
	DirAccess.remove_absolute(G.save_path); print("FAILS: ", bad); quit()
