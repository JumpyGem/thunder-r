extends SceneTree
## Pictures of being the gunner and of a marked target.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://ds.save"
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); var P = M.player; G.s.hour = 10.0; G.s.weather = 0; G.s.auto = false; M.front.next_try = 9999.0; M.airwar.next_raid = 9999.0
	for i in 900: await process_frame; if P.placed: break
	var f: Dictionary = G.s.members.values().filter(func(q): return q.fac == 0 and q.id != "host" and q.bot and q.named)[2]; f.bot = false; f.name = "Fern"; f.suffix = "paw" if false else "heart"
	var sp = load("res://scripts/front.gd").site(0)
	for sh in ["heli", "tank"]:
		root.disable_3d = true
		var md := "Attack helicopter" if sh == "heli" else "Main battle tank"; var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == md)[0]
		var n = M.vehicles[v.id]; var at: Vector2 = sp.c + W.turn(Vector2(30, 260 if sh == "heli" else 120), sp.q)
		P.teleport(W.at(at, 1.0)); for i in 700: await process_frame; if P.placed: break
		n.global_position = W.at(at, 45.0 if sh == "heli" else 0.6); n.t_pos = n.global_position; var d: Vector2 = sp.c - at; n.rotation = Vector3(0, atan2(-d.x, -d.y), 0); n.t_rot = n.quaternion; v.pos = n.global_position
		G.send_fx("seat", {"id": f.id, "veh": v.id, "seat": 0}); G.send_fx("seat", {"id": "host", "veh": v.id, "seat": 1}); n.driven = false
		P.pitch = -0.2 if sh == "heli" else 0.0; P.third = sh == "tank"
		for i in 12: await process_frame; n.global_position = n.t_pos
		G.send_fx("mark", {"by": f.id, "pos": W.at(sp.c + W.turn(Vector2(-15, -4), sp.q), 3.0), "veh": "", "fac": 0})
		root.disable_3d = false; for i in 4: P.ride_t = 1.0; await process_frame
		root.get_texture().get_image().save_png("/tmp/s/duo_%s.png" % sh); print("shot ", sh)
		G.send_fx("seat", {"id": f.id, "veh": "", "seat": 0}); G.send_fx("seat", {"id": "host", "veh": "", "seat": 0})
	quit()
