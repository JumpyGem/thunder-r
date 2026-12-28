extends SceneTree
## Prints how a slide goes, five times a second: speed, angle, turning rate and front wheels.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://df%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); root.disable_3d = true; await process_frame
	G.host_world(false); G.s.auto = false; G.s.weather = 0; G.s.wt = 99.0; var P = M.player
	var c = W.sites[0].c; var at := func(x): var q: Vector2 = c + W.in_base(0, "air", Vector2(x, -330)); return Vector3(q.x, W.sites[0].h + 0.2, q.y)
	P.teleport(at.call(-400.0)); G.m().pos = P.global_position
	for i in 900: await process_frame; if P.placed: break
	M.ai.set_process(false); P.set_physics_process(false); var d: Vector3 = (at.call(400.0) - at.call(-400.0)).normalized()
	for nm in ["Toro Furia", "Brawler 70", "Hopper"]:
		var id: String = G.add_vehicle(nm, 0, "host", at.call(-300.0), 0.0); if not M.vehicles.has(id): M._make_vehicle(G.s.vehicles[id])
		var n = M.vehicles[id]; n.driven = true
		var plans := {
			"flick and hold power": [20.0, [[0.5, 0.0, 1.0, true], [4.0, 1.0, 1.0, false]]],
			"hold with half steer": [20.0, [[0.5, 0.0, 1.0, true], [4.0, 0.7, 0.5, false]]],
			"let go of everything": [20.0, [[0.6, 0.0, 1.0, true], [2.5, 0.0, 0.0, false]]],
			"let go of steering, power on": [20.0, [[0.6, 0.0, 1.0, true], [2.5, 1.0, 0.0, false]]],
			"catch it the other way": [20.0, [[0.6, 0.0, 1.0, true], [2.4, 0.8, -1.0, false]]],
			"handbrake too long": [25.0, [[2.0, 0.0, 1.0, true], [2.0, 0.0, 0.0, false]]],
			"tap on and off": [22.0, [[0.5, 0.0, 1.0, true], [0.3, 1.0, 1.0, false], [0.3, 1.0, 0.0, false], [0.3, 1.0, 1.0, false], [0.3, 1.0, 0.0, false], [0.3, 1.0, 1.0, false], [0.3, 1.0, 0.0, false], [1.0, 1.0, 0.0, false]]],
			"flat out 40, stab": [40.0, [[0.4, 0.0, 1.0, true], [3.0, 1.0, 0.6, false]]]}
		for k in plans:
			n.global_position = at.call(-380.0); n.basis = Basis(Vector3.UP, atan2(-d.x, -d.z)); n.speed = plans[k][0]; n.slide = 0.0; n.skid = 0.0; n.wspin = 0.0; n.steer = 0.0; n.yr = 0.0; n.guide = 0.0; n.on_ground = true; n.vy = 0.0
			var out := ""; var f := 0; var jump := 0.0; var ly: float = 0.0
			for e in plans[k][1]:
				for i in int(e[0] * 60):
					n.drive({"throttle": e[1], "steer": e[2], "up": 0.0, "brake": e[3], "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0); f += 1
					jump = maxf(jump, absf(n.yr - ly)); ly = n.yr
					if i % 20 == 0: await physics_frame
					if f % 15 == 0: out += " %d/%d/%d" % [Vector2(n.speed, n.slide).length(), rad_to_deg(atan2(n.slide, n.speed)), rad_to_deg(n.front)]
			print("%s | %s | jolt %.2f:%s" % [nm, k, jump, out])
	quit()
