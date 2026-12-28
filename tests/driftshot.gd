extends SceneTree
## Pictures: a drift from the chase camera and a burnout from the side.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://ds%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	root.disable_3d = true
	G.host_world(false); G.s.auto = false; G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	var c = W.sites[0].c; var at := func(x): var q: Vector2 = c + W.in_base(0, "air", Vector2(x, -330)); return Vector3(q.x, W.sites[0].h + 0.2, q.y)
	P.teleport(at.call(-100.0)); G.m().pos = P.global_position; G.m().job = {}
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed and i > 200: break
	var d: Vector3 = (at.call(400.0) - at.call(-400.0)).normalized()
	var car = G.s.vehicles.values().filter(func(v): return v.owner == "host" and v.model == "Toro Furia")[0]
	var n = M.vehicles[car.id]; n.global_position = at.call(-60.0); n.basis = Basis(Vector3.UP, atan2(-d.x, -d.z)); n.t_pos = n.global_position; n.t_rot = n.quaternion; car.pos = n.global_position
	P.global_position = n.global_position + Vector3(3, 0, 0); G.m().pos = P.global_position; M.ask_seat(car.id); await physics_frame; await physics_frame
	var burn: bool = OS.get_environment("SHOT") == "burn"
	n.speed = 0.0 if burn else 21.0
	Input.action_press("fwd"); if burn: Input.action_press("jump")
	else: Input.action_press("left"); Input.action_press("jump")
	for i in 14: await physics_frame
	if not burn: Input.action_release("jump")
	for i in (70 if burn else 62): await physics_frame
	if burn: P.set_physics_process(false); n.set_process(true); P.cam.top_level = true; P.cam.look_at_from_position(n.global_transform * Vector3(-4.2, 1.3, 5.2), n.global_transform * Vector3(0, 0.6, 0.6), Vector3.UP)
	print("speed ", n.speed, " slide ", n.slide, " skid ", n.skid, " slip ", n.slip)
	root.disable_3d = false
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/s/%s.png" % ("burn" if burn else "drift")); quit()
