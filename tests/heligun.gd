extends SceneTree
## The helicopter's cannon and rockets land under the sight, and right click moves the sight without steering.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://hg%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; P.tilt = true; M.ai.set_process(false); var bad := 0
	var v = G.s.vehicles.values().filter(func(x): return x.model == "Attack helicopter" and x.fac == 0)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	var n = M.vehicles[v.id]; M.ask_seat(v.id); for i in 5: await physics_frame
	Input.action_press("jump"); for i in 700: await physics_frame
	Input.action_release("jump"); for i in 200: await physics_frame
	for third in [true, false]:
		P.third = third; Input.action_press("aim"); var y0: float = n._yaw()
		for i in 40: P.pitch = -0.35; P.yaw = 0.3; await physics_frame
		var mark: Vector3 = P.ars._under_sight(); var a: Vector3 = n.global_transform * Vector3(0, 0.55, -n.spec.size.z * 0.42)
		var miss: float = (mark - a).normalized().angle_to((mark - P.cam.global_position).normalized())
		var ok: bool = P.tilt_stick == Vector2.ZERO and absf(n._yaw() - y0) < 0.05 and mark.distance_to(a) < 400 and n.velocity.length() < 1.0
		print("ok   " if ok else "FAIL ", "third %s: sight on ground %.0f m away, view and gun differ by %.1f degrees, still hovering %.2f m/s" % [third, mark.distance_to(a), rad_to_deg(miss), n.velocity.length()])
		if not ok: bad += 1
		var had: Dictionary = P.ars.load.duplicate(); Input.action_press("fire"); for i in 60: P.pitch = -0.35; P.yaw = 0.3; await physics_frame
		Input.action_release("fire"); Input.action_release("aim")
		if P.ars.load.Cannon >= had.Cannon: bad += 1; print("FAIL cannon did not fire")
	print("FAILS: ", bad); quit()
