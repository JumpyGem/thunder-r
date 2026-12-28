extends SceneTree
## Picture of the fighter in a hard turn, as the pilot sees it.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://ts%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	root.disable_3d = true
	G.host_world(false); G.s.auto = false; G.s.hour = 10.0; var P = M.player; P.easy = true
	var v = G.s.vehicles.values().filter(func(x): return x.model == "Fighter jet" and x.fac == 0)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	for i in 30: await physics_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	var c = W.sites[0].c; var at := Vector2(c.x - 500, c.y + 500)
	n.global_position = Vector3(at.x, W.height(at) + 130, at.y); n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = n.global_position
	n.air = {"v": -n.basis.z * 130.0, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; n.throttle = 0.8; n.on_ground = false; M.atc.state = "away"
	P.aim_d = Vector2(n._yaw(), 0)
	var ms := Time.get_ticks_msec(); var k := 0 # fly level at normal speed first, as in play
	while Time.get_ticks_msec() - ms < 12000: P.aim_d = Vector2(n._yaw() + 0.35, 0.02); P.aim_idle = 0.0; k += 1; await physics_frame; OS.delay_msec(30)
	print("flew ", k, " frames at ", n.global_position)
	for i in 60: P.aim_d.x = n._yaw() + 1.0; P.aim_idle = 0.0; await physics_frame
	var T0 := Time.get_ticks_msec(); root.disable_3d = false
	for i in 3: P.aim_d.x = n._yaw() + 1.0; P.aim_idle = 0.0; await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/s/turn.png"); quit()
