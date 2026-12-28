extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://rs%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; G.s.hour = 11.0; var P = M.player; P.easy = true
	var v = G.s.vehicles.values().filter(func(x): return x.model == "Viper light fighter" and x.fac == 0)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	var at := Vector2(300, 1500); n.global_position = Vector3(at.x, 330, at.y); n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = n.global_position
	n.air = {"v": -n.basis.z * 160.0, "w": Vector3.ZERO, "thr": 0.9, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; n.throttle = 0.9; n.on_ground = false; M.atc.state = "away"
	P.aim_d = Vector2(n._yaw(), 0); P.third = true; P.ride_t = 1.0
	var k := 0; var names := ["side", "over"]; Input.action_press("right")
	for i in 400:
		await physics_frame
		if k < 2 and (k == 0 and n.basis.y.y < 0.35 or k == 1 and n.basis.y.y < -0.85):
			await process_frame; await process_frame; root.get_texture().get_image().save_png("/tmp/s/roll_%s.png" % names[k]); k += 1
		if k == 2: break
	print("shots ", k); quit()
