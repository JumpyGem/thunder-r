extends SceneTree
## A whole flight by the book in each aeroplane: ask the tower, taxi out on the line, take off, come back round, land and park.
## The autopilot only uses the same stick, power and pedals a player has.
var bad := 0; var G; var W; var M; var P; var heard := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func talk() -> void:
	for l in M.atc.lines: if not l.has("p"): l.p = true; print("      [%s] %s" % [l.who, l.text])
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://atc%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player
	var simple := OS.has_environment("EASY"); P.invert_y = false; P.set_gyro(1 if simple else 4)
	var only := OS.get_environment("PLANE")
	var FL := int(OS.get_environment("FLD")); var HB: Dictionary = W.base_of(FL)
	for cs in (["Fighter jet", "Cargo plane"] if FL == 0 and only in ["", "Fighter jet", "Cargo plane"] else [only]):
		if only != "" and cs != only: continue
		print("== ", cs)
		var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0 and (FL in [0, 7] or W.field_at(Vector2(x.home.x, x.home.z), -1) == FL))[0]
		P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
		for i in 900:
			await process_frame
			if P.placed: break
		for i in 60: await physics_frame
		var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
		check(P.veh == n and M.atc.state == "idle", "in the seat, tower is listening (%s): %s" % [M.atc.state, M.atc.hint])
		var leg := OS.get_environment("LEG")
		if leg == "in": # start in the air, a few miles out
			var at: Vector2 = HB.c + (Vector2(-3500, 2700) if OS.has_environment("FAR") else Vector2(-6600, 300)); var h := Vector3(at.x, maxf(HB.h + (420 if FL == 0 else 330), W.height(at) + 90), at.y)
			n.global_position = h; n.basis = Basis(Vector3.UP, PI * 0.8 if OS.has_environment("FAR") else -PI * 0.5); v.pos = h
			n.air = {"v": -n.basis.z * 105.0, "w": Vector3.ZERO, "thr": 0.5, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false}; n.throttle = 0.5; n.speed = 105; n.on_ground = false; M.atc.state = "away"; M.atc.fac = FL; if FL > 0: M.atc.pick = FL
		else: M.atc.call_tower()
		var d = Flight.spec(cs); var t := 0.0; var prev := ""; var log := {}; var worst := 0.0; var td := -1.0; var called := 0.0; var hp0: float = v.hp
		var th := 0.0; var toff := -1.0; var s0 := Vector2.ZERO
		while t < 900.0:
			var A = M.atc; var st: String = A.state; var sp: float = n.speed
			if st != prev: print("   %5.0f s  %s  at %s, %d m/s, %d m up" % [t, st, A.local(n.global_position).round(), sp, n.global_position.y - HB.h]); prev = st; log[st] = t
			talk()
			var act := {"fwd": 0.0, "back": 0.0, "left": 0.0, "right": 0.0, "jump": 0.0}
			var stick := Vector2.ZERO
			var p2 := Vector2(n.global_position.x, n.global_position.z)
			var f2 := Vector2(-n.basis.z.x, -n.basis.z.z).normalized()
			var alt: float = n.global_position.y - HB.h
			var set_th := -1.0
			if st in ["taxi", "rollout"] or st == "lineup" and s0 == Vector2.ZERO:
				var tgt := p2 + f2 * 10
				if not A.path.is_empty():
					var bi := 0; var bd := INF
					for i in A.path.size() - 1:
						var q := Geometry2D.get_closest_point_to_segment(p2, A.path[i], A.path[i + 1]).distance_to(p2)
						if q <= bd: bd = q; bi = i
					worst = maxf(worst, bd if st == "taxi" else 0.0)
					var left := 11.0; var c := Geometry2D.get_closest_point_to_segment(p2, A.path[bi], A.path[bi + 1])
					while bi < A.path.size() - 1 and c.distance_to(A.path[bi + 1]) < left: left -= c.distance_to(A.path[bi + 1]); c = A.path[bi + 1]; bi += 1
					tgt = c if bi >= A.path.size() - 1 else c + (A.path[bi + 1] - c).normalized() * left
				var ang := f2.angle_to(tgt - p2)
				act["right" if ang > 0 else "left"] = clampf(absf(ang) * 2.5, 0, 1)
				var v_t := 9.0 if absf(ang) < 0.2 else 4.5
				if st == "rollout" and A.path.is_empty(): v_t = 12.0
				if st == "rollout" and not A.path.is_empty() and p2.distance_to(A.path[-1]) < 25: v_t = 2.0 if p2.distance_to(A.path[-1]) > 8 else 0.0
				set_th = 0.3 if sp < v_t else 0.0
				if sp > v_t + 1.0 or v_t == 0.0: act.jump = 1.0
				if st == "lineup" and absf(A.local(n.global_position).y + 330) < 2.5 and absf(f2.angle_to(A.along())) < 0.03: s0 = p2
			elif st == "hold":
				set_th = 0.0; act.jump = 1.0
				if sp < 0.5 and t > called + 6: called = t; A.call_tower()
			elif st == "lineup" or st == "climb":
				set_th = 1.0
				if n.on_ground:
					var off: float = (A.local(n.global_position).y + 330) * A.dir
					var ang := f2.angle_to(A.along()) - off * 0.01
					act["right" if ang > 0 else "left"] = clampf(absf(ang) * 6, 0, 1)
					if sp > Flight.rotate_speed(d): stick.y = 0.8
				else:
					if toff < 0: toff = s0.distance_to(p2)
					stick.y = clampf((0.16 - n.basis.get_euler().x) * 3, -0.5, 0.8)
					if alt > 60 and n.air.gear: n.toggle_gear(); n.air.flap = 0
			elif st in ["away", "inbound", "final"]:
				if st == "away" and t > called + 8: called = t; A.call_tower()
				var g: Vector3 = A.goal if A.goal != Vector3.INF else n.global_position + Vector3(f2.x, 0, f2.y) * 1000
				var to := Vector2(g.x, g.z) - p2
				if st == "final": # aim along the centre line
					var D2: Vector2 = A.along(); var al := (p2 - Vector2(g.x, g.z)).dot(D2)
					to = Vector2(g.x, g.z) + D2 * minf(al + 1100.0, 900.0) - p2
				var ang := Vector2(n.velocity.x, n.velocity.z).angle_to(to)
				var bank_t := clampf(ang * 1.6, -0.6, 0.6); var bank := asin(clampf(-n.basis.x.y, -1, 1))
				stick.x = clampf((bank_t - bank) * 1.8, -1, 1)
				var h_t := g.y
				var ref: float = Flight.stall(d, 2) * 1.3
				if st == "final": h_t = HB.h + maxf(0.0, -(A.local(n.global_position).x * A.dir + 380.0)) * 0.056
				var vy_t := clampf((h_t - n.global_position.y) * 0.12, -9, 9) - (ref * 0.056 if st == "final" else 0.0)
				if st == "final" and alt < 9: vy_t = -1.2
				stick.y = clampf((vy_t - n.velocity.y) * 0.09, -0.45, 0.5)
				var sp_t := ref if st == "final" else ref * 1.35
				if st == "final" or st == "inbound" and A.wi >= A.wps.size() and p2.distance_to(HB.c) < 5000:
					if not n.air.gear: n.toggle_gear()
					n.air.flap = 2
				set_th = clampf(0.4 + (sp_t - sp) * 0.06, 0.0, 1.0)
				if st == "final" and alt < 5: set_th = 0.0
			if n.on_ground and td < 0 and log.has("final"): td = t; print("   touchdown at ", A.local(n.global_position).round(), " sink ", snappedf(n.air.v.y, 0.1))
			if set_th >= 0: th = set_th; if n.throttle < th - 0.03: act.fwd = 1.0 
			if set_th >= 0 and n.throttle > th + 0.03: act.back = 1.0
			if simple: # a beginner: whole key presses, and a mouse that moves about once a second and never quite on target
				var turn: float = act.right - act.left
				act = {"fwd": 0.0, "back": 0.0, "left": 0.0, "right": 0.0, "jump": 0.0}
				if n.on_ground:
					if turn > 0.18: act.right = 1.0
					if turn < -0.18: act.left = 1.0
					if st in ["taxi", "rollout"] or st == "lineup" and s0 == Vector2.ZERO: act.fwd = 1.0 if n.speed < (3.5 if absf(turn) > 0.5 else 8.5) and set_th > 0 else 0.0
					elif st == "lineup": act.fwd = 1.0; act.left = 0.0; act.right = 0.0
				elif st in ["away", "inbound"] and int(t * 60) % 55 == 0:
					var g: Vector3 = A.goal if A.goal != Vector3.INF else n.global_position - n.basis.z * 1000
					var to: Vector3 = g - n.global_position
					P.aim_d = Vector2(atan2(-to.x, -to.z) + randf_range(-0.07, 0.07), atan2(to.y, Vector2(to.x, to.z).length()) + randf_range(-0.04, 0.04)); P.aim_idle = 0.0
				stick = Vector2.ZERO
			for k in act: if act[k] > 0.01: Input.action_press(k, act[k]) 
			for k in act: if act[k] <= 0.01: Input.action_release(k)
			P.lead = stick
			if int(t * 60) % (300 if st == "lineup" else 1800) == 0: print("      . pit %.2f stick %.2f n %.2f vy %.1f" % [n.basis.get_euler().x, stick.y, n.air.n, n.air.v.y], " %4.0f s  %s %s  %d m/s  %d m  thr %.2f/%.2f  ground %s  want %s  wall %d s" % [t, st, A.local(n.global_position).round(), sp, alt, n.throttle, th, n.on_ground, act, Time.get_ticks_msec() / 1000])
			await physics_frame; t += 1.0 / 60
			if v.hp < hp0 - 1: print("   DAMAGE ", hp0 - v.hp, " in ", st, " at ", A.local(n.global_position).round(), " alt ", alt); hp0 = v.hp
			if st == "idle" and log.has("rollout") or leg == "out" and st == "away": break
			if v.hp <= 0: break
		for k in ["fwd", "back", "left", "right", "jump"]: Input.action_release(k)
		talk()
		if leg != "in": check(log.has("hold") and worst < 9, "taxied out and stayed within %.1f m of the line" % worst)
		if leg != "in": check(log.has("climb"), "took off after %d m of runway" % toff)
		if leg != "out": check(log.has("final") and td > 0, "landed off the tower's guidance")
		check((M.atc.state == "idle" or leg == "out") and v.hp >= n.spec.hp * 0.99, "taxied back and parked, condition %d of %d" % [v.hp, n.spec.hp])
		M.ask_seat(""); await physics_frame; await physics_frame
	print("solid bodies ", M.find_children("*", "StaticBody3D", true, false).size(), "  land pieces ", M.terrain.chunks.size(), " wanted ", M.terrain.want.size()); print("FAILS: ", bad); quit()
