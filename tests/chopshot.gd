extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); root.size = Vector2i(1280, 720); root.disable_3d = true; G.save_path = "user://cs%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; G.s.hour = 11.0; G.s.weather = 0; G.s.wt = 99.0; var P = M.player; P.tilt = true; P.sim = true; var k := OS.get_environment("WHICH")
	var v = G.s.vehicles.values().filter(func(x): return x.model == ("Executive helicopter" if k == "pad" else "Attack helicopter") and x.fac == 0)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 9 if k == "pad" else 4)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	for i in 60: await physics_frame
	if k == "pad": P.yaw = 0.0
	else:
		M.ask_seat(v.id); await process_frame; await physics_frame; var n = P.veh; P.ride_t = 20.0
		n.global_position.y += 90; n.throttle = 0.5; P.aim_q = Quaternion(Vector3.UP, 0.6); n.basis = Basis(P.aim_q)
		P.heli_aim(Vector2(0, 0.35)); for i in 150: await physics_frame
		if k == "turn": for i in 28: P.heli_aim(Vector2(0.03, 0)); await physics_frame
		if k == "loop": for i in 100: P.heli_aim(Vector2(0, -0.037)); await physics_frame
		if k == "roll": Input.action_press("right"); for i in 62: await physics_frame
	root.disable_3d = false
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/s/chop_%s.png" % k); print("shot ", k); quit()
