extends SceneTree
## Handing over the controls in the air, with a stand-in for the friend.
func _init() -> void:
	await process_frame
	var bad := 0; var G = root.get_node("G"); G.save_path = "user://da.save"; root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; M.airwar.next_raid = 9999.0; M.front.next_try = 9999.0; for i in 200: await physics_frame
	var P = M.player; var f: Dictionary = G.s.members.values().filter(func(q): return q.fac == 0 and q.id != "host" and q.bot)[3]; f.bot = false; f.role = "Pilot"
	for md in ["Utility helicopter", "Attack helicopter", "Patrol 4x4"]:
		var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == md and not M.occupied(x.id))[0]
		P.teleport(v.pos + Vector3(3, 1, 0)); for i in 60: await physics_frame
		M.ask_seat(v.id); for i in 10: await physics_frame
		var n = M.vehicles[v.id]; var fly: bool = n.kind == "heli"
		G.send_fx("seat", {"id": f.id, "veh": v.id, "seat": 1})
		if fly: n.global_position.y += 150; n.velocity = -n.global_basis.z * 35.0; n.on_ground = false
		for i in 60: await physics_frame
		var g: Array = P.ars.guns(); var s0: float = n.velocity.length(); var y0: float = n.global_position.y
		G.act("swap", {"vel": n.velocity}); for i in 6: await physics_frame
		var g1: Array = P.ars.guns(); var a: bool = P.seat == 1 and M.seats[f.id][1] == 0 and not n.driven
		M.duo.fx("swap", {"veh": v.id, "a": f.id, "b": "host", "vel": n.tv if n.tv.length() > 5 else -n.global_basis.z * s0}); for i in 40: await physics_frame
		var y1: float = n.global_position.y; var good: bool = a and P.seat == 0 and n.driven and (not fly or n.velocity.length() > 15.0 and absf(y1 - y0) < 40.0)
		if not good: bad += 1
		print("ok   " if good else "FAIL ", md, " my guns ", g, " then as gunner ", g1, " speed %.0f to %.0f, height %.0f to %.0f" % [s0, n.velocity.length(), y0, y1])
		G.send_fx("seat", {"id": f.id, "veh": "", "seat": 0}); M.ask_seat(""); for i in 20: await physics_frame
	print("FAILS: ", bad); G.close(); quit()
