extends SceneTree
## The player drops the Boar's bombs on the Sky runway.
func _init() -> void:
	await process_frame
	var bad := 0; var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://bo.save"; root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(true); G.s.auto = false; M.airwar.next_raid = 9999.0; M.front.next_try = 9999.0; for i in 200: await physics_frame
	var P = M.player; var X = load("res://scripts/front.gd"); G.m().role = "Pilot"
	var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == "Boar ground attacker")[0]
	P.teleport(v.pos + Vector3(3, 1, 0)); while not P.placed: await physics_frame
	M.ask_seat(v.id); for i in 10: await physics_frame
	var n = M.vehicles[v.id]; var b: Dictionary = W.base_of(1); var c: Vector2 = b.c + W.in_base(1, "air", Vector2(0, -330)); var along: Vector2 = (b.c + W.in_base(1, "air", Vector2(100, -330)) - c).normalized()
	var st: Vector2 = c - along * 1500.0; n.global_position = W.at(st, 260.0); n.rotation = Vector3(0, atan2(-along.x, -along.y), 0); n.on_ground = false
	n.air = {"v": Vector3(along.x, 0, along.y) * 130.0, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "landed": 0.0}; n.velocity = n.air.v; P.aim_d = Vector2(n._yaw(), 0); P.aim_q = n.global_basis.get_rotation_quaternion(); P.chase_q = P.aim_q
	P.ars.pick(P.ars.guns().find("Bombs")); var h0: int = P.ars.load.Bombs; var used := 0
	for i in 60 * 25:
		await physics_frame; v.hp = 900.0
		if P.veh == null: break
		var at: Vector3 = P.ars.bomb_at()
		if i % 150 == 0: print("  h %.0f v %.0f to runway %.0f, lands %.0f from it, veh %s" % [n.global_position.y, n.velocity.length(), Vector2(n.global_position.x, n.global_position.z).distance_to(c), Vector2(at.x, at.z).distance_to(c), P.veh != null])
		if at != Vector3.INF and used < 6 and Vector2(at.x, at.z).distance_to(c) < 110.0 and i % 12 == 0: P.ars._use("Bombs"); P.ars.fire("Bombs"); used += 1
	print("dropped %d, holes %d, bombs left %d of %d" % [used, X.holes(1).size(), P.ars.load.get("Bombs", -1), h0]); if X.holes(1).size() < 3: bad += 1
	print("FAILS: ", bad); G.close(); quit()
