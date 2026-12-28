extends SceneTree
## Measures the gap between every tyre, skid and track and the surface below it. Positive floats, negative sinks.
var bad := 0
var keep := not OS.has_environment("NOKEEP")
var G; var W; var M; var P
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func go(p: Vector3) -> void:
	P.teleport(p); G.m().pos = p
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed and M.terrain.busy() == 0 and i > 60: break
	for i in 100: await physics_frame
## Largest float and sink over all contact points of one machine.
func gaps(n) -> Vector2:
	var r := Vector2(-9, 9)
	for i in n.feet.size():
		var p: Vector3
		var nm := "w%d" % i
		if n.hub.has(nm): p = n.global_transform * (n.parts[nm].position - Vector3(0, n.hub[nm].y, 0))
		else: p = n.global_transform * Vector3(n.feet[i].x, n.foot, n.feet[i].y)
		var y: float = n._under(p)
		if is_nan(y): continue
		r = Vector2(maxf(r.x, p.y - y), minf(r.y, p.y - y))
	return r
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://tyre%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player
	# parked: at the mansion, the motor pool, the helipads and the apron
	var b = W.sites[0]
	for at in [["mansion", W.at(W.sites[15].c + Vector2(0, 24), 0.3)], ["motor pool", W.at(b.c + W.in_base(0, "core", Vector2(-105, 74)), 0.3)], ["helipads", W.at(b.c + W.in_base(0, "heli", Vector2(-400, -92)), 0.3)], ["apron", W.at(b.c + W.in_base(0, "air", Vector2(-160, -212)), 0.3)]]:
		await go(at[1]); var w := Vector2(-9, 9); var c := 0
		for n in M.vehicles.values():
			if n.global_position.distance_to(P.global_position) > 75 or n.ai or M.occupied(n.vid): continue
			var g := gaps(n); c += 1; w = Vector2(maxf(w.x, g.x), minf(w.y, g.y))
			if g.x > 0.03 or g.y < -0.03: print("     ", n.model, " ", g)
		check(c > 0 and w.x < 0.03 and w.y > -0.03, "%d parked at the %s: worst gap %.0f mm, worst sink %.0f mm" % [c, at[0], w.x * 1000, -w.y * 1000])
	# the solid road is the painted road: nothing sticks up through it
	var over := 0; var miss := 0; var tot := 0
	var r = W.roads[0]
	await go(W.at(r.pts[40], 0.3))
	for i in range(34, 47):
		var d: Vector2 = (r.pts[i + 1] - r.pts[i]).normalized()
		for k in 5:
			for s in [-7.0, -4.0, 0.0, 4.0, 7.0]:
				var q: Vector2 = r.pts[i].lerp(r.pts[i + 1], k / 5.0) + d.orthogonal() * s
				var y = P.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, 400, q.y), Vector3(q.x, -50, q.y), 1))
				tot += 1
				if y.is_empty(): miss += 1; continue
				if absf(y.position.y - (lerpf(r.hs[i], r.hs[i + 1], k / 5.0) + 0.07)) > 0.03: over += 1
	check(over == 0 and miss == 0, "road surface is solid and clear of earth at %d points (%d off, %d missing)" % [tot, over, miss])
	# driven by somebody else: only positions arrive, as they do for traffic, soldiers and other players
	for cs in [["Marlowe Estate", 19.0], ["Vantiro GT", 40.0]]:
		var v = G.s.vehicles.values().filter(func(x): return x.model == cs[0])[0]
		var n = M.vehicles[v.id]; var along := 0.0; var hi := 0.0; var lo := 0.0; var over2 := 0; var c := 0
		n.riders = {0: "x"}; n.global_position = W.at(r.pts[36], 0.1); n.t_pos = n.global_position
		for i in 420:
			along += cs[1] / 60.0
			var k := 36; var l := along
			while l > r.pts[k].distance_to(r.pts[k + 1]): l -= r.pts[k].distance_to(r.pts[k + 1]); k += 1
			var d: Vector2 = (r.pts[k + 1] - r.pts[k]).normalized()
			if i % 3 == 0: v.pos = W.at(r.pts[k] + d * l - d.orthogonal() * 3.0, 0.1); n.t_pos = v.pos; n.t_rot = Quaternion(Vector3.UP, atan2(-d.x, -d.y))
			M.terrain.focus = n.global_position; M.scenery.focus = n.global_position; M.terrain._update(); M.terrain.drain(20000)
			await process_frame
			if i < 60: continue
			var g := gaps(n); hi = maxf(hi, g.x); lo = minf(lo, g.y); c += 1; if maxf(g.x, -g.y) > 0.05: over2 += 1
		n.riders = {}
		check(over2 < c * 0.03, "%s driven by someone else at %d m/s: over 50 mm for %.1f%% of the time (worst float %.0f, sink %.0f)" % [cs[0], cs[1], 100.0 * over2 / c, hi * 1000, -lo * 1000])
	# driving: highway, then off across the grass
	M.ai.set_process(false)
	for cs in [["Toro Furia", 40.0, 40, 0.0], ["Manta 427", 20.0, 40, 0.0], ["Patrol 4x4", 14.0, 46, 1.0], ["Supply truck", 14.0, 40, 0.0], ["Main battle tank", 12.0, 46, 1.0], ["Kestrel 600", 25.0, 40, 0.0]]:
		if cs[0] == "Kestrel 600": G.add_vehicle(cs[0], 0, "host", W.at(r.pts[40], 0.2), 0); M._sync()
		var v = G.s.vehicles.values().filter(func(x): return x.model == cs[0] and x.fac == 0)[0]
		var d: Vector2 = (r.pts[cs[2] + 1] - r.pts[cs[2]]).normalized()
		var s: Vector2 = r.pts[cs[2]] - d.orthogonal() * 4.0
		await go(W.at(s, 0.3)); M.ai.cars.clear()
		for k in M.vehicles.keys(): if k.begins_with("t"): M.vehicles[k].collision_layer = 0
		var n = M.vehicles[v.id]; v.pos = W.at(s, 0.3); n.global_position = v.pos; n.t_pos = v.pos
		n.rotation = Vector3(0, atan2(-d.x, -d.y) - cs[3] * 0.5, 0); n.t_rot = n.quaternion; n.speed = 0; n.up = Vector3.UP; n.driven = true
		var hi := 0.0; var lo := 0.0; var sum := 0.0; var c := 0; var mx := 0.0; var loose := 0
		for i in 420:
			await physics_frame
			n.drive({"throttle": 1.0 if n.speed < cs[1] else 0.0, "steer": 0.0, "up": 0.0, "brake": false, "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0)
			M.terrain.focus = n.global_position; M.scenery.focus = n.global_position; M.terrain._update(); M.terrain.drain(20000)
			mx = maxf(mx, n.speed)
			if i < 20: continue
			var g := gaps(n); hi = maxf(hi, g.x); lo = minf(lo, g.y); sum += maxf(g.x, -g.y); c += 1
			if maxf(g.x, -g.y) > 0.05: loose += 1
		check(loose < c * 0.03 or n.kind == "tank" and sum / c < 0.12, "%s %s at up to %d m/s: average error %.0f mm, over 50 mm for %.1f%% of the time (worst float %.0f, sink %.0f)" % [cs[0], "over open ground" if cs[3] > 0 else "on the road", mx, sum / c * 1000, 100.0 * loose / c, hi * 1000, -lo * 1000])
		n.driven = false; n.collision_layer = 0; v.pos = n.global_position; n.t_pos = v.pos; n.t_rot = n.quaternion
		for i in 90:
			await physics_frame
			if keep: M.terrain.focus = n.global_position; M.scenery.focus = n.global_position; M.terrain._update(); M.terrain.drain(20000)
		if n.kind != "tank" and maxf(gaps(n).x, -gaps(n).y) > 0.05:
			for tr in 3:
				var tx := "     why %s: " % n.model
				for q in 4: var wp: Vector3 = n.global_transform * Vector3(n.feet[q].x, n.foot, n.feet[q].y); tx += "[%.0f road %s] " % [(wp.y - n._under(wp)) * 1000, not W.road_at(Vector2(wp.x, wp.z)).is_empty()]
				print(tx, " gaps ", gaps(n), " rest_t ", snappedf(n.rest_t, 0.01), " tilt ", n.basis.y.angle_to(n.rest_up), " cam ", M.player.cam.global_position.distance_to(n.global_position))
				for w in 60: await physics_frame
		var g := gaps(n); check(g.x < 0.06 and g.y > -0.06 or n.kind == "tank", "     then parked there: float %.0f mm, sink %.0f mm" % [g.x * 1000, -g.y * 1000])
	print("FAILS: ", bad); quit()
