extends SceneTree
## Pictures in the game. SHOT: dogfight, tank, cockpit4x4.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); var shot := OS.get_environment("SHOT")
	G.save_path = "user://ws%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	root.disable_3d = true
	G.host_world(false); G.s.auto = false; for f in 5: for k in M.ai.roster.KINDS: M.ai.roster.wait["%d %s" % [f, k]] = 9999.0
	G.s.hour = 10.0; G.s.weather = 0; var P = M.player; G.m().job = {}; M.airwar.cool = {0: 999.0}
	G.s.pact[0][1] = 2; G.s.pact[1][0] = 2
	var name: String = {"dogfight": "Fighter jet", "tank": "Main battle tank", "cockpit4x4": "Patrol 4x4"}[shot]
	var v = G.s.vehicles.values().filter(func(x): return x.model == name and x.fac == 0)[0]
	for id in G.s.ops.keys(): M.ai.roster._cancel(id, "")
	P.teleport(v.pos + Vector3(4, 0.3, 0)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed and i > 200: break
	M.seats.clear(); M.ask_seat(v.id); for i in 6: await physics_frame
	var n = P.veh; print("seated ", n != null, " car ", M.vehicles[v.id].global_position, " me ", P.global_position, " seats ", M.seats, " v ", v)
	P.ride_t = 20.0
	match shot:
		"dogfight":
			M.ai.set_process(false); var foe = G.s.vehicles.values().filter(func(x): return x.model == name and x.fac == 1)[0]; var e = M.vehicles[foe.id]
			P.easy = true; P.third = true; P.ars.sel = 1
			var c: Vector3 = Vector3(700, W.sites[0].h + 420, 900)
			n.global_position = c; n.basis = Basis.from_euler(Vector3(0.03, 0.9, 0.25)); n.velocity = -n.global_basis.z * 180.0; n.on_ground = false; n.throttle = 0.8; n.air = {"v": -n.basis.z * 180.0, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; M.atc.state = "away"; M.airwar.set_process(true); P.aim_d = Vector2(0.9, 0.03); P.aim_idle = 0.0
			var f := func(d: float, r: float, u: float) -> Vector3: return n.global_position + Basis(Vector3.UP, 0.9) * Vector3(r, u, -d)
			for i in 100:
				var q: Vector3 = f.call(210.0, 24.0, 22.0); foe.pos = q; e.global_position = q; e.t_pos = q; e.t_rot = Basis.from_euler(Vector3(0.05, 1.25, 0.7)).get_rotation_quaternion(); e.quaternion = e.t_rot; e.tv = n.velocity; e.ai = true; e.moving = 180
				await physics_frame
			M.airwar.launch(v, foe.id, "host", n.velocity); for i in 9: await physics_frame
			M.airwar.flares(foe.id); for i in 8: await physics_frame
		"tank": P.third = true; P.yaw = 0.75; P.pitch = -0.04; for i in 120: P.idle = 0.0; await physics_frame
		"cockpit4x4": P.third = false; P.pitch = float(OS.get_environment("PITCH")); for i in 12: P.idle = 0.0; await physics_frame
	root.disable_3d = false
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/s/ws_%s.png" % shot); print("saved"); quit()
