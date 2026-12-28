extends SceneTree
## How long a plane takes to turn, how much it wobbles afterwards, and how fast it still is. PLANE, SPEED.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://turn%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; var P = M.player; P.easy = true
	var cs := OS.get_environment("PLANE")
	var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0 and not M.occupied(x.id))[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900: await process_frame; if P.placed: break
	for i in 30: await physics_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	for sp in ([90.0, 130.0, 200.0] if cs == "Fighter jet" else [90.0, 120.0]):
		for easy in [true, false]:
			P.easy = easy; P.invert_y = false
			var at := Vector2(-3000, 2000); n.global_position = Vector3(at.x, W.height(at) + 700, at.y); n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = n.global_position
			n.air = {"v": -n.basis.z * sp, "w": Vector3.ZERO, "thr": 0.9, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": true}; n.throttle = 0.9; n.on_ground = false; M.atc.state = "away"
			P.aim_d = Vector2(n._yaw(), 0); P.aim_idle = 9.0; P.lead = Vector2.ZERO
			var h0: float = n.global_position.y; var last := atan2(-n.air.v.x, -n.air.v.z); var turned := 0.0; var t90 := 0.0; var t180 := 0.0; var g := 0.0; var st := 0; var low := 999.0
			for i in 60 * 40:
				if easy: P.aim_d.x = n._yaw() + 1.2; P.aim_idle = 0.0
				else: # bank hard, then hold the nose up
					var bank := atan2(-n.basis.x.y, n.basis.y.y)
					P.lead = Vector2(clampf((-1.25 - bank) * 2.0, -1, 1), 0.7 if bank < -0.8 else 0.0)
				await physics_frame
				var h := atan2(-n.air.v.x, -n.air.v.z); turned += angle_difference(last, h); last = h; g = maxf(g, n.air.n); low = minf(low, n.air.v.length()); if n.air.stalled: st += 1
				if t90 == 0 and turned > PI / 2: t90 = i / 60.0
				if turned > PI: t180 = i / 60.0; break
			var out := "%s %d m/s %s: 90 deg %.1f s, 180 deg %.1f s, most %.1f G, slowest %d, height %+d, stalled %d" % [cs, sp, "easy" if easy else "real", t90, t180, g, low, n.global_position.y - h0, st]
			if easy: # ask for a new heading and see whether it settles
				P.aim_d = Vector2(n._yaw() - 0.6, 0.0); var goal: float = P.aim_d.x; var over := 0.0; var wob := 0; var was := 0.0
				for i in 60 * 10:
					P.aim_idle = 0.0; await physics_frame
					var e := angle_difference(goal, atan2(-n.air.v.x, -n.air.v.z)); if i > 60: over = maxf(over, -e)
					var r: float = signf(n.air.w.z) if absf(n.air.w.z) > 0.15 else 0.0
					if i > 300 and r != 0 and r != was: wob += 1; was = r
				out += ", then overshoot %.1f deg, wobbles %d, off by %.1f" % [rad_to_deg(over), wob, rad_to_deg(angle_difference(goal, atan2(-n.air.v.x, -n.air.v.z)))]
			print(out)
	quit()
