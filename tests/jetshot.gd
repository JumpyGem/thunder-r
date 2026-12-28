extends SceneTree
## Photographs one plane (PLANE, NAME) in flight: from behind as the pilot sees it, from the side, turning, and from the cockpit.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.size = Vector2i(960, 540); root.disable_3d = true
	G.save_path = "user://js%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; G.s.hour = 11.0; G.s.weather = 0; var P = M.player; P.easy = true; P.third = true
	var cs := OS.get_environment("PLANE")
	var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0 and not M.occupied(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	for i in 30: await physics_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 40; cam.far = 6000
	var fly := func(sp: float, gear: bool, turn: float, secs: float, third: bool):
		var at := Vector2(-900, 700); n.global_position = Vector3(at.x, W.height(at) + 260, at.y); n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = n.global_position; v.fuel = 100.0
		n.air = {"v": -n.basis.z * sp, "w": Vector3.ZERO, "thr": 0.8, "flap": 2 if gear else 0, "gear": gear, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; n.throttle = 0.8; n.on_ground = false; M.atc.state = "away"
		P.aim_d = Vector2(n._yaw(), 0); P.third = third; P.ride_t = 0.0
		for i in int(secs * 60):
			P.aim_idle = 0.0
			if turn != 0: P.aim_d.x = n._yaw() + turn
			await physics_frame
	var snap := func(nm: String, off):
		root.disable_3d = false
		for i in 3:
			if off != null: cam.global_position = n.global_position + n.global_basis * off; cam.look_at(n.global_position, Vector3.UP); cam.make_current()
			else: P.cam.make_current()
			await process_frame
		root.get_texture().get_image().save_png("/tmp/s/jet_%s_%s.png" % [OS.get_environment("NAME"), nm]); root.disable_3d = true
	var L: float = n.spec.size.z
	await fly.call(140.0, false, 0.0, 2.0, true); await snap.call("a", null)
	await fly.call(140.0, false, 0.0, 1.0, true); await snap.call("b", Vector3(L * 1.35, L * 0.25, -L * 0.6))
	await fly.call(80.0, true, 0.0, 2.0, true); await snap.call("c", Vector3(-L * 1.3, -L * 0.12, -L * 0.75))
	await fly.call(150.0, false, 0.9, 2.0, true); await snap.call("d", null)
	await fly.call(140.0, false, 0.0, 1.5, false); await snap.call("e", null)
	quit()
