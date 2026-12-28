extends SceneTree
## Pictures of the flying school page, the settings page and simple flying.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://ss.save"
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; G.s.hour = 10.0; G.s.weather = 0; G.s.wt = 99.0; var P = M.player; P.easy = true; P.simple = true
	for i in 900: await process_frame; if P.placed: break
	var snap := func(nm: String):
		for i in 4: await process_frame
		root.get_texture().get_image().save_png("/tmp/s/%s.png" % nm)
	G.m().school = [0, 1, 2]; M.hud.open("School"); await snap.call("p_school"); M.hud.open("Settings"); await snap.call("p_set"); M.hud.close()
	var v = G.s.vehicles.values().filter(func(x): return x.model == "Viper light fighter" and x.fac == 0 and not M.occupied(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos
	for i in 20: await process_frame
	M.ask_seat(v.id); await physics_frame; await physics_frame
	var n = M.vehicles[v.id]; n.global_position += Vector3(0, 420, 0); n.air = {"v": -n.basis.z * 115.0, "w": Vector3.ZERO, "thr": 0.6, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false}; n.throttle = 0.6; n.on_ground = false; P.third = true; P.chase = true
	P.aim_d = Vector2(n._yaw(), 0); P.turn(Vector2(0.5, -0.1)); for i in 40: await process_frame
	await snap.call("p_fly"); print("DONE"); quit()
