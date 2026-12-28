extends SceneTree
## A test pilot flies one plane (PLANE) through the same moves as every other, with easy flying, and writes down how it felt:
## shaking (how often the turning rate changes direction), overshoot, how far the nose points from the way it really goes, and height lost.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); var DD = root.get_node("D"); root.disable_3d = true
	G.save_path = "user://tp%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; var P = M.player; P.easy = true; P.invert_y = false; P.third = true
	var cs := OS.get_environment("PLANE")
	var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0 and not M.occupied(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	for i in 30: await physics_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	var put := func(sp: float, thr := 0.7, up := 900.0):
		var at := Vector2(-3000, 2000); n.global_position = Vector3(at.x, W.height(at) + up, at.y); n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = n.global_position; v.fuel = 100.0
		n.air = {"v": -n.basis.z * sp, "w": Vector3.ZERO, "thr": thr, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; n.throttle = thr; n.on_ground = false; M.atc.state = "away"
		P.aim_d = Vector2(n._yaw(), 0); P.aim_idle = 0.0; P.lead = Vector2.ZERO
	var gam := func() -> float: return rad_to_deg(asin(clampf(n.air.v.y / n.air.v.length(), -1, 1)))
	var bank := func() -> float: return rad_to_deg(atan2(-n.basis.x.y, n.basis.y.y))
	# fly for some seconds and measure
	var rec := func(secs: float) -> Dictionary:
		var o := {"shake": 0, "bmax": 0.0, "aoa": 0.0, "stall": 0, "camera": 0.0, "g0": 9.0, "g1": -9.0, "jerk": 0.0}; var lw: Vector3 = n.air.w; var ld := Vector3.ZERO; var N := int(secs * 60); var h: float = n.global_position.y
		for i in N:
			P.aim_idle = 0.0; await physics_frame
			var dw: Vector3 = n.air.w - lw; lw = n.air.w
			for k in 3: if absf(dw[k]) > 0.012 and absf(ld[k]) > 0.012 and signf(dw[k]) != signf(ld[k]): o.shake += 1
			ld = dw; o.jerk += dw.length() / N; o.bmax = maxf(o.bmax, absf(bank.call())); o.aoa += rad_to_deg(n.air.aoa) / N; if n.air.stalled: o.stall += 1
			o.camera = maxf(o.camera, rad_to_deg((-P.cam.global_basis.z).angle_to(-n.global_basis.z))); o.g0 = minf(o.g0, n.air.n); o.g1 = maxf(o.g1, n.air.n)
		o.h = n.global_position.y - h; o.sp = n.air.v.length(); return o
	var fmt := func(o: Dictionary) -> String: return "shake %d, jerk %.4f, bank %.0f, nose %+.1f above path, camera off %.0f, G %.1f..%.1f, height %+.0f, %d m/s%s" % [o.shake, o.jerk, o.bmax, o.aoa, o.camera, o.g0, o.g1, o.h, o.sp, ", STALLED %d" % o.stall if o.stall else ""]
	print("### ", cs)
	await put.call(150.0, 1.0); for i in 60 * 25: P.aim_idle = 0.0; await physics_frame
	var top: float = n.air.v.length(); print("flat out: ", int(top), " m/s"); 
	await put.call(130.0); await rec.call(1.0); var off := func() -> float: return rad_to_deg((Basis.from_euler(Vector3(P.aim_d.y, P.aim_d.x, 0)) * Vector3.FORWARD).angle_to(-n.global_basis.z))
	P.aim_d += Vector2(0.05, 0.03); var a0: Vector2 = P.aim_d; for i in 240: P.aim_d = a0; P.aim_idle = 0.0; await physics_frame
	var o1: float = off.call(); Input.action_press("aim"); for i in 240: P.aim_d = a0; P.aim_idle = 0.0; await physics_frame
	print("guns off the marker: %.1f deg, zoomed in %.1f deg" % [o1, off.call()]); Input.action_release("aim")
	for sp in ([140.0] if OS.has_environment("QUICK") else [90.0, 130.0, top * 0.95]):
		await put.call(sp); print("%d cruise 8 s: %s" % [sp, fmt.call(await rec.call(8.0))])
		await put.call(sp); await rec.call(1.0); P.aim_d.x -= deg_to_rad(4); print("%d nudge 4 deg: %s" % [sp, fmt.call(await rec.call(5.0))])
		await put.call(sp); await rec.call(1.0)
		var wig := 0.0 # a hand that is never quite still
		for i in 300: P.aim_d.x += deg_to_rad(1.5) * sin(i * 0.12) * 0.12; P.aim_d.y += deg_to_rad(1.0) * cos(i * 0.1) * 0.1; P.aim_idle = 0.0; await physics_frame; wig = maxf(wig, absf(bank.call()))
		print("%d unsteady hand 1.5 deg: rocks to %.0f deg of bank" % [sp, wig])
		await put.call(sp); await rec.call(1.0); var goal: float = P.aim_d.x - deg_to_rad(60); var t := 0.0; var over := 0.0; var settled := 0.0; var hh: float = n.global_position.y; var lo := 0.0; var hi := 0.0
		for i in 60 * 14:
			P.aim_d.x = goal; P.aim_idle = 0.0; await physics_frame
			var e := rad_to_deg(angle_difference(goal, atan2(-n.air.v.x, -n.air.v.z))); if t == 0 and e < 3: t = i / 60.0
			over = maxf(over, -e); if absf(e) > 1.5 or absf(bank.call()) > 6: settled = i / 60.0
			lo = minf(lo, n.global_position.y - hh); hi = maxf(hi, n.global_position.y - hh)
		print("%d turn 60 deg: there in %.1f s, past it by %.1f, steady after %.1f s, height %+.0f/%+.0f" % [sp, t, over, settled, lo, hi])
		await put.call(sp); await rec.call(1.0); P.aim_d.y = deg_to_rad(20); var tc := 0.0; var ov := 0.0; var sc := 0.0
		for i in 60 * 8:
			P.aim_d.y = deg_to_rad(20); P.aim_idle = 0.0; await physics_frame; var g: float = gam.call(); if tc == 0 and g > 18: tc = i / 60.0
			ov = maxf(ov, g - 20); if absf(g - 20) > 1.0: sc = i / 60.0
		P.aim_d.y = 0.0; var od := 0.0
		for i in 60 * 6: P.aim_idle = 0.0; P.aim_d.y = 0.0; await physics_frame; od = minf(od, gam.call())
		print("%d climb 20 deg: there in %.1f s, past it by %.1f, steady after %.1f s; back to level dips %.1f" % [sp, tc, ov, sc, od])
	await put.call(120.0, 0.0); var o = await rec.call(25.0); print("engine idle 25 s: ", fmt.call(o))
	quit()
