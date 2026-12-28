extends SceneTree
## How often homing missiles hit, by what the target is doing. Uses the real missile code against a dummy aircraft.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true; G.save_path = "user://ms%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); G.s.auto = false
	var P = M.player; for i in 900: await process_frame; if P.placed: break
	M.ai.set_process(false); M.ai.set_physics_process(false); var A = M.airwar; A.set_process(false)
	var v = G.s.vehicles.values().filter(func(x): return x.model == "Fighter jet" and x.fac == 0)[0]; var n = M.vehicles[v.id]; n.set_process(false); n.set_physics_process(false)
	M.set_process(false); M.set_physics_process(false); var rng := RandomNumberGenerator.new(); rng.seed = 5; var c := Vector3(-500, 0, 2500)
	# name, speed, sideways g, height above ground
	for k in [["fighter straight", 220.0, 0.0, 900.0, "s"], ["fighter gentle turn", 220.0, 2.5, 900.0, "s"], ["fighter hard turn", 200.0, 7.5, 900.0, "s"], ["fighter breaks at last moment", 200.0, 8.0, 900.0, "b"], ["chopper cruising", 60.0, 0.0, 120.0, "s"], ["chopper circling", 50.0, 1.2, 120.0, "s"], ["chopper weaving", 55.0, 1.2, 120.0, "w"], ["chopper low", 45.0, 0.0, 22.0, "s"], ["chopper hovering", 0.0, 0.0, 60.0, "s"]]:
		for fl in ([0, 1] if k[0] in ["fighter hard turn", "chopper cruising"] else [0]):
			var hits := 0; var near := 0.0; var N := 60
			for q in N:
				var yaw := rng.randf() * TAU; var p := c + Vector3(rng.randf_range(-900, 900), 0, rng.randf_range(-900, 900)); p.y = W.height(Vector2(p.x, p.z)) + k[3]
				var h := Vector3(-sin(yaw), 0, -cos(yaw)); var ang := rng.randf() * TAU; var R := rng.randf_range(700, 2600); var from := p + Vector3(cos(ang), 0, sin(ang)) * R; from.y = maxf(p.y + rng.randf_range(-40, 250), W.height(Vector2(from.x, from.z)) + 60)
				var d := (p - from).normalized().rotated(Vector3.UP, rng.randf_range(-0.35, 0.35)); v.hp = 1e9; A.msls.clear(); n.driven = true
				A.fx("msl", {"id": q, "p": from, "v": d * 260.0, "tgt": v.id, "by": "", "am": 5, "veh": ""}); var best := INF; var side := 1.0 if rng.randf() < 0.5 else -1.0; var fired := false; var t := 0.0; var hp0: float = v.hp
				while A.msls.size() > 0 and t < 16:
					t += 1.0 / 60; var g: float = k[2] * 9.8 * side; var L: float = A.msls[0].p.distance_to(p)
					if k[4] == "b" and L > 500.0: g = 0.0
					if k[4] == "w": g *= signf(sin(t * 1.6))
					if k[1] > 0: h = h.rotated(Vector3.UP, g / k[1] / 60)
					p += h * k[1] / 60; p.y = maxf(p.y, W.height(Vector2(p.x, p.z)) + minf(k[3], 40.0)); n.global_position = p; n.velocity = h * k[1]; best = minf(best, L)
					if fl == 1 and not fired and L < 900: fired = true; G.ammo(v).Flares = 12; A.flares(v.id)
					A._missiles(1.0 / 60)
				if v.hp < 1e9 - 5: hits += 1
			print("M %-32s %s hit %d of %d" % [k[0], "with flares" if fl else "           ", hits, N])
		await process_frame
	quit()
