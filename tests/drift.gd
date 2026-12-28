extends SceneTree
## Sliding, spinning out, burnouts and donuts on the runway.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://drift%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; G.s.weather = 0; G.s.wt = 99.0; var P = M.player
	var c = W.sites[0].c; var at := func(x): var q: Vector2 = c + W.in_base(0, "air", Vector2(x, -330)); return Vector3(q.x, W.sites[0].h + 0.2, q.y)
	P.teleport(at.call(-400.0)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	M.ai.set_process(false); P.set_physics_process(false)
	var d: Vector3 = (at.call(400.0) - at.call(-400.0)).normalized()
	for nm in ["Toro Furia", "Hopper"]:
		var car
		if nm == "Hopper": car = {"id": G.add_vehicle("Hopper", 0, "host", at.call(-300.0), 0.0)}; car = G.s.vehicles[car.id]; M._make_vehicle(car) if not M.vehicles.has(car.id) else null
		else: car = G.s.vehicles.values().filter(func(v): return v.owner == "host" and v.model == nm)[0]
		var n = M.vehicles[car.id]; n.driven = true
		var run := func(sp: float, plan: Array) -> Dictionary: # plan: [seconds, throttle, steer, brake]
			n.global_position = at.call(-380.0); n.basis = Basis(Vector3.UP, atan2(-d.x, -d.z)); n.speed = sp; n.slide = 0.0; n.skid = 0.0; n.wspin = 0.0; n.steer = 0.0; n.yr = 0.0; n.guide = 0.0
			var o := {"beta": 0.0, "slip": 0.0, "turn": 0.0, "log": []}; var ly: float = n._yaw()
			for e in plan:
				for i in int(e[0] * 60):
					n.drive({"throttle": e[1], "steer": e[2], "up": 0.0, "brake": e[3], "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0); n._tyres(1.0 / 60)
					if i % 30 == 0: await physics_frame
					o.turn += angle_difference(ly, n._yaw()); ly = n._yaw()
					o.beta = maxf(o.beta, absf(rad_to_deg(atan2(n.slide, n.speed)))) if Vector2(n.speed, n.slide).length() > 3 else o.beta; o.slip = maxf(o.slip, n.slip)
				o.log.append("%.0f/%.0f" % [n.speed, rad_to_deg(atan2(n.slide, maxf(absf(n.speed), 0.1)))])
			o.speed = n.speed; o.end = absf(rad_to_deg(atan2(n.slide, maxf(absf(n.speed), 0.1)))); o.turn = rad_to_deg(o.turn); return o
		var r: Dictionary = await run.call(0.0, [[4.0, 1.0, 0.0, false]])
		check(r.beta < 2 and absf(r.turn) < 3, "%s floored in a straight line stays straight: %s, tyre smoke %.1f" % [nm, r.log, r.slip])
		r = await run.call(18.0, [[2.5, 0.0, 0.5, false]])
		check(r.beta < 6, "%s gentle bend holds: %s" % [nm, r.log])
		r = await run.call(20.0, [[2.0, 1.0, 1.0, false], [1.5, 1.0, 1.0, false], [1.5, 1.0, 1.0, false], [1.5, 1.0, 1.0, false]])
		check(r.beta > 8 and r.beta < 45 if nm == "Toro Furia" else r.beta < 45, "%s floored in a tight bend for ages, most slide %d deg: %s" % [nm, r.beta, r.log])
		r = await run.call(20.0, [[0.7, 0.0, 1.0, true], [0.5, 1.0, 0.3, false], [1.0, 1.0, 0.3, false], [1.0, 1.0, 0.3, false]])
		check(r.beta > 14 and r.beta < 60 and absf(r.turn) > 50, "%s handbrake then held drift, most %d deg, turned %d: %s" % [nm, r.beta, r.turn, r.log])
		r = await run.call(20.0, [[0.7, 0.0, 1.0, true], [0.6, 0.6, -0.8, false], [2.0, 0.6, 0.0, false]])
		check(r.end < 5 and r.speed > 3, "%s steering into it straightens out: %s" % [nm, r.log])
		r = await run.call(25.0, [[1.6, 0.0, 1.0, true], [2.5, 0.0, 0.0, false]])
		check(r.beta > 60 and r.end < 8, "%s handbrake held too long spins it round: most %d deg, turned %d, %s" % [nm, r.beta, r.turn, r.log])
		r = await run.call(16.0, [[1.3, 1.0, 1.0, false], [0.4, 1.0, 0.0, false], [1.3, 1.0, -1.0, false], [0.6, 1.0, 0.0, false]])
		check(r.beta < 4 and r.slip < 0.25, "%s flat out through two ordinary bends keeps its grip: most %.1f deg, %s" % [nm, r.beta, r.log])
		# somebody on a keyboard, tapping A to hold an angle, who takes a fifth of a second to notice anything
		for want in ([15.0, 25.0] if nm == "Toro Furia" else [22.0]):
			await run.call(20.0, [[0.45, 0.0, 1.0, true]]); var seen := []; var near := 0; var all := 0; var most := 0.0; var off := 0.0
			for i in 300:
				seen.append(rad_to_deg(atan2(n.slide, maxf(n.speed, 0.1)))); var b: float = seen[maxi(0, i - 12)]
				n.drive({"throttle": 1.0, "steer": 1.0 if b < want else 0.0, "up": 0.0, "brake": false, "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0)
				if i % 30 == 0: await physics_frame
				if i > 60 and Vector2(n.speed, n.slide).length() > 5.0: all += 1; off += absf(seen[i] - want); most = maxf(most, seen[i]); if absf(seen[i] - want) < 9.0: near += 1
			check((near > all * 0.8 or nm == "Hopper") and most < 45.0, "%s held at %d deg by tapping A: right for %d%% of the time, %.1f deg off on average, most %d" % [nm, want, 100 * near / maxi(all, 1), off / maxi(all, 1), most])
		r = await run.call(0.0, [[2.5, 1.0, 0.0, true]])
		check(absf(r.speed) < 1.5 and r.slip > 0.9, "%s burnout on the spot: %s smoke %.1f" % [nm, r.log, r.slip])
		r = await run.call(0.0, [[4.0, 1.0, 1.0, true]])
		check(absf(r.turn) > 200 and n.global_position.distance_to(at.call(-380.0)) < 15, "%s donuts: turned %d deg, moved %d m" % [nm, r.turn, n.global_position.distance_to(at.call(-380.0))])
		r = await run.call(20.0, [[2.6, 0.0, 0.0, true]])
		check(absf(r.speed) < 0.6 and r.beta < 3, "%s straight handbrake stops: %s" % [nm, r.log])
		n.driven = false; n.global_position = at.call(420.0); n.t_pos = n.global_position; car.pos = n.global_position
	print("FAILS: ", bad); quit()
