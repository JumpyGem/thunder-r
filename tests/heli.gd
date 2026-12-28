extends SceneTree
## Mouse helicopter flying: MODEL picks which. Uses the player's own seat, stick and keys.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://heli%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; var P = M.player; P.tilt = true; P.sim = false; M.ai.set_process(false); M.ai.set_physics_process(false); var part := OS.get_environment("PART")
	var model := OS.get_environment("MODEL") if OS.has_environment("MODEL") else "Utility helicopter"
	var v = G.s.vehicles.values().filter(func(x): return x.model == model and x.fac == 0 and not M.occupied(x.id) and not M.ai.roster.reserved(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	for i in 60: await process_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await process_frame; await physics_frame
	check(P.veh == n and P.seat == 0, "in the " + model)
	var sec := func(t: float) -> void: for i in int(t * 60): G.s.vehicles[v.id].fuel = 1.0; await physics_frame
	var agl := func() -> float: return n.global_position.y - W.height(Vector2(n.global_position.x, n.global_position.z))
	# lift off
	Input.action_press("jump"); await sec.call(11 if part != "base" else 5); Input.action_release("jump"); await sec.call(3)
	var h: float = agl.call(); var y0: float = n.global_position.y; await sec.call(5)
	check(h > 5, "climbed to %.0f m" % h); check(absf(n.global_position.y - y0) < 1.0 and n.velocity.length() < 0.5, "hovers by itself, %.2f m/s" % n.velocity.length())
	if part != "base": Input.action_press("jump"); await sec.call(8)
	Input.action_release("jump"); await sec.call(3); y0 = n.global_position.y
	if part == "wall":
		var c0: Vector2 = W.sites[0].c; var done := 0; var hits := 0
		for q in 400:
			if done >= 8: break
			var st := c0 + Vector2.from_angle(q * 2.4) * (60.0 + (q * 37) % 330); var d := Vector2.from_angle(q * 1.7)
			var from := Vector3(st.x, W.height(st) + 5.0, st.y); var sp2 = n.get_world_3d().direct_space_state
			var r := PhysicsRayQueryParameters3D.create(from, from + Vector3(d.x, 0, d.y) * 170.0, 1); var hit = sp2.intersect_ray(r)
			if hit.is_empty() or hit.position.distance_to(from) < 90.0 or absf(hit.normal.y) > 0.3: continue
			var clear := true
			for a in 12: if not sp2.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.RIGHT.rotated(Vector3.UP, a * TAU / 12) * 14.0, 1)).is_empty(): clear = false
			if not clear: continue
			n.global_position = from; n.velocity = Vector3.ZERO; n.vy = 0; n.rotation = Vector3(0, atan2(-d.x, -d.y), 0); P.tilt_stick = Vector2.ZERO
			var hp1: float = v.hp; var touch := 0; var sm := 0.0; Input.action_press("fwd"); if done % 2: P.push(Vector2(0, 0.3))
			for z in 60 * 7:
				G.s.vehicles[v.id].fuel = 1.0; await physics_frame; sm = maxf(sm, n.speed)
				for k in n.get_slide_collision_count(): if n.get_slide_collision(k).get_normal().y < 0.7: touch += 1
			Input.action_release("fwd"); done += 1
			if v.hp < hp1 - 1 or P.veh != n: hits += 1
			print("T wall %d m ahead: got %d m on, %.0f m up, top %.0f m/s, touched %d frames, damage %.0f" % [hit.position.distance_to(from), Vector2(n.global_position.x - from.x, n.global_position.z - from.z).length(), n.global_position.y - from.y + 5, sm, touch, hp1 - v.hp])
			if P.veh != n: break
		check(done >= 5 and hits == 0, "%d low runs straight at buildings, %d hurt it" % [done, hits])
	elif part != "base":
		# pull the mouse back: nose down, lower and faster
		P.push(Vector2(0, 0.35)); await sec.call(1.0)
		var e: Vector3 = n.basis.get_euler()
		check(P.tilt_stick.y < -0.4 and e.x < -0.05, "mouse back puts the nose down %.0f degrees" % rad_to_deg(e.x)); await sec.call(4)
		check(n.global_position.y < y0 - 5 and n.speed > 10, "and it goes lower (%.0f m) and faster (%.0f m/s)" % [n.global_position.y - y0, n.speed])
		# push forward: nose up and climb
		P.tilt_stick = Vector2.ZERO; P.push(Vector2(0, -0.35)); await sec.call(1.5); y0 = n.global_position.y; var s0: float = n.speed; await sec.call(3)
		check(n.basis.get_euler().x > 0.05 and n.global_position.y > y0 + 6 and n.speed < s0, "mouse forward: nose up %.0f, climbs %.0f m and slows %.0f to %.0f" % [rad_to_deg(n.basis.get_euler().x), n.global_position.y - y0, s0, n.speed])
		# cruise level on W, reach top, bank
		P.tilt_stick = Vector2.ZERO; Input.action_press("fwd"); await sec.call(3); y0 = n.global_position.y; await sec.call(15)
		check(n.speed > n.spec.top * 0.7, "W cruises at %.0f of %.0f m/s, height change %.1f m, nose %.0f" % [n.speed, n.spec.top, n.global_position.y - y0, rad_to_deg(n.basis.get_euler().x)])
		var yaw: float = n._yaw(); P.push(Vector2(0.4, 0)); await sec.call(1.0); var b1 := rad_to_deg(-n.basis.get_euler().z); await sec.call(2.0)
		var turned := rad_to_deg(wrapf(yaw - n._yaw(), -PI, PI))
		check(b1 > 10 and turned > 40, "mouse right banks %.0f degrees after 1 s and turns %.0f right in 3 s, %.0f m/s" % [b1, turned, n.speed])
		Input.action_press("run"); await sec.call(0.5); Input.action_release("run"); check(P.tilt_stick == Vector2.ZERO, "Shift levels the stick")
		# let go of everything
		Input.action_release("fwd"); var t := 0.0; var at: Vector3 = n.global_position; var low: float = at.y; var hi := low
		while t < 30 and n.velocity.length() > 1.0: await sec.call(0.1); t += 0.1; low = minf(low, n.global_position.y); hi = maxf(hi, n.global_position.y)
		check(t < 20, "stops from cruise in %.1f s and %.0f m, height moved %.0f" % [t, at.distance_to(n.global_position), hi - low])
		# reckless: nose hard down at the ground on W, and full of hills, for 40 s
		var lowest := 999.0; P.push(Vector2(0, 2)); Input.action_press("fwd"); var fast := 0.0; var bottom := 0.0
		for i in 40: await sec.call(0.5); lowest = minf(lowest, agl.call()); fast = maxf(fast, n.speed); if n.crash > 0 or P.veh == null: break
		bottom = v.hp
		check(P.veh == n and v.hp >= n.spec.hp * 0.99, "nose hard down for 20 s: lowest %.0f m, top %.0f m/s, condition %.0f" % [lowest, fast, bottom])
		P.tilt_stick = Vector2(0.9, -0.3); for i in 20: await sec.call(1.0); lowest = minf(lowest, agl.call())
		check(P.veh == n and v.hp >= n.spec.hp * 0.99, "hard turn low down for 20 s: lowest %.0f m, condition %.0f" % [lowest, v.hp])
	else:
		# through the base at roof height
		Input.action_release("fwd"); P.tilt_stick = Vector2.ZERO
		var c: Vector2 = W.sites[0].c
		for a in 4:
			var d := Vector2.from_angle(a * PI / 2 + 0.3); var st := c + d * 420.0
			n.global_position = Vector3(st.x, W.sites[0].h + 7, st.y); n.velocity = Vector3.ZERO; n.vy = 0; n.rotation = Vector3(0, atan2(d.x, d.y), 0)
			P.tilt_stick = Vector2.ZERO; G.m().pos = n.global_position
			for i in 200: M.terrain._update(); M.terrain.drain(40000); M.scenery._stream()
			await sec.call(0.5); Input.action_press("fwd"); await sec.call(12); Input.action_release("fwd"); print("T run %d: %.0f m on, %.0f m up, %.0f m/s, condition %.0f, seated %s" % [a, st.distance_to(Vector2(n.global_position.x, n.global_position.z)), agl.call(), n.speed, v.hp, P.veh == n])
		check(P.veh == n and v.hp >= n.spec.hp * 0.99, "four fast low runs across the base, condition %.0f of %.0f" % [v.hp, n.spec.hp])
		await sec.call(6)
		# land with Ctrl
		var pad: Vector3 = v.home; n.global_position = pad + Vector3(0, 40, 0); n.velocity = Vector3.ZERO; await sec.call(1); var t := 0.0; var hp: float = v.hp
		Input.action_press("crouch"); while t < 40 and not n.on_ground: await sec.call(0.1); t += 0.1
		await sec.call(1); Input.action_release("crouch")
		check(n.on_ground and v.hp == hp, "landed gently in %.0f s" % t)
		await sec.call(2); check(n.on_ground and n.velocity.length() < 0.2, "stays put on the ground")
	print("FAILS: ", bad); quit()
