extends SceneTree
## Home, garage, delivery, road shape and how the cars handle.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); var DD = root.get_node("D") if root.has_node("D") else load("res://scripts/data.gd")
	G.save_path = "user://drive%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	var ms = W.sites[15]
	var me := func() -> Vector2: return Vector2(P.global_position.x, P.global_position.z)
	check(me.call().distance_to(ms.c) < 20, "wakes up at the mansion")
	var mine = G.s.vehicles.values().filter(func(v): return v.owner == "host")
	check(mine.size() == 6, "owns %d machines" % mine.size())
	for v in mine: check(v.pos.distance_to(P.global_position) < 45, "%s is parked at home" % v.model)
	# old saves are upgraded
	var old: Dictionary = G.s.duplicate(true); old.v = 3; old.members.host.pos = Vector3(5, 1, 5)
	for id in old.vehicles.keys(): if old.vehicles[id].model in ["Toro Furia", "Manta 427", "Vantiro GT", "Executive helicopter"]: old.vehicles.erase(id)
	var keep: Dictionary = G.s; G.s = old
	G.save(); G.s = {}; G.online = false; G.host_world(false)
	check(G.m().pos.distance_to(G.bed_of(G.m())) < 0.1 and G.s.vehicles.values().filter(func(v): return v.owner == "host").size() == 6, "an old save gets the mansion start and the garage")
	G.s = keep
	# delivery, in several places
	for at in [Vector2(5, 60), Vector2(1200, 40), W.sites[1].c + Vector2(20, 3), Vector2(-900, 1100), W.sites[0].c + Vector2(100, 100)]:
		for id in [mine[0].id, mine[5].id]:
			G.m().pos = W.at(at, 0.2); G.act("valet", {"veh": id}); await process_frame
			var v: Dictionary = G.s.vehicles[id]
			var d := Vector2(v.pos.x, v.pos.z).distance_to(at)
			check(d < 80 and W.open_spot(Vector2(v.pos.x, v.pos.z), 2.0), "%s brought to within %d m of %s" % [v.model, d, at])
	# road shape
	var tight := INF
	for r in W.roads:
		if r.kind == 2: continue
		for i in range(1, r.pts.size() - 1):
			var a: Vector2 = r.pts[i] - r.pts[i - 1]; var b: Vector2 = r.pts[i + 1] - r.pts[i]
			var an := absf(a.angle_to(b))
			if an > 0.01: tight = minf(tight, (a.length() + b.length()) / 2 / an)
	print("tightest bend radius ", int(tight), " m")
	# let go of the wheel on a highway: the car should stay on it
	for cs in [["Corsa Nera S", 30.0], ["Vantiro GT", 45.0], ["Marlowe Estate", 28.0]]:
		var r = W.roads[0]
		var j := 25
		var car = mine.filter(func(v): return v.model == cs[0])[0]
		var dir: Vector2 = (r.pts[j + 1] - r.pts[j]).normalized()
		var s: Vector2 = r.pts[j] + dir.orthogonal() * -5.6
		P.teleport(W.at(s, 0.3)); G.m().pos = W.at(s, 0.3)
		for i in 900:
			M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
			if P.placed: break
		P.teleport(W.at(s + dir.orthogonal() * -9.0, 0.3)); G.m().pos = P.global_position; await physics_frame # not standing inside the car
		var node = M.vehicles[car.id]
		car.pos = W.at(s, 0.3); node.global_position = car.pos; node.rotation = Vector3(0, atan2(-dir.x, -dir.y), 0); node.t_pos = car.pos; node.t_rot = node.quaternion
		node.driven = true; node.set_process(false)
		var worst := -99.0; var t := 0.0
		M.ai.set_process(false); M.ai.cars.clear()
		while t < 14.0:
			for q in 3: node.drive({"throttle": 1.0 if node.speed < cs[1] else 0.0, "steer": 0.0, "up": 0.0, "brake": false, "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0); t += 1.0 / 60
			var rd: Dictionary = W.road_at(Vector2(node.global_position.x, node.global_position.z), Vector2(-node.global_basis.z.x, -node.global_basis.z.z).normalized())
			if OS.has_environment("LOG") and t < 4.0: print("T %.2f off %.2f sp %.1f guide %.3f yaw %.4f dir %.4f pos %s og %s up %s vel %s dt %s inphys %s lay %s col %s" % [t, rd.get("off", 99), node.speed, node.guide, node._yaw(), atan2(-rd.get("dir", Vector2.UP).x, -rd.get("dir", Vector2.UP).y), node.global_position.snappedf(0.01), node.on_ground, node.up.snappedf(0.001), node.get_real_velocity().snappedf(0.1), node.get_process_delta_time(), Engine.is_in_physics_frame(), node.collision_layer, range(node.get_slide_collision_count()).map(func(q): return [node.get_slide_collision(q).get_normal().snappedf(0.01), node.get_slide_collision(q).get_collider().get_parent().name])])
			worst = maxf(worst, 9.0 if rd.is_empty() else absf(rd.off) - rd.hw)
			if worst > -1.5 and not node.has_meta("told"):
				node.set_meta("told", 1); var kc = node.get_last_slide_collision(); print("DRIFTED at %.1f s off %s hw %s slide %.2f skid %.2f guide %.2f hit %s near %s assist %s" % [t, rd.get("off"), rd.get("hw"), node.slide, node.skid, node.guide, kc.get_collider() if kc else "-", M.vehicles.values().filter(func(o): return o != node and o.global_position.distance_to(node.global_position) < 12).map(func(o): return [o.vid, o.model]), node.assist])
			M.ai.cars.clear(); for k in M.vehicles.keys(): if k.begins_with("t"): M.vehicles[k].collision_layer = 0
			M.terrain.focus = node.global_position; M.scenery.focus = node.global_position; M.terrain._update(); M.terrain.drain(20000)
			await physics_frame
		check(worst < -0.5 and node.speed > cs[1] * 0.8, "%s at %d m/s follows the road with no steering, %.1f m inside the edge, went %d m" % [cs[0], int(node.speed), -worst, node.global_position.distance_to(car.pos)])
		node.driven = false; node.set_process(true); node.t_pos = node.global_position; car.pos = node.global_position; node.collision_layer = 0
	print("FAILS: ", bad); quit()
