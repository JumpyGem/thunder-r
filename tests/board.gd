extends SceneTree
## Getting in must work every time, and nobody may be thrown out by themselves.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); G.save_path = "user://bd%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	var bad := 0
	G.toast.connect(func(t): print("   toast: ", t))
	G.host_world(false); G.s.auto = false; var P = M.player; G.m().job = {}
	for f in 5: for k in M.ai.roster.KINDS: M.ai.roster.wait["%d %s" % [f, k]] = 9999.0
	var ls: Array = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model in ["Patrol 4x4", "Supply truck", "Ambulance", "Light tank", "Fighter jet"])
	for i in 260: M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
	for v in ls:
		P.teleport(v.pos + Vector3(4, 0.3, 0)); G.m().pos = P.global_position; await physics_frame
		M.ask_seat(v.id); await process_frame
		var a: bool = P.veh != null; var gone := -1
		for i in 60:
			await physics_frame
			if gone < 0 and P.veh == null: gone = i
		if not a or gone >= 0: bad += 1; print("FAIL ", v.id, " ", v.model, " got in ", a, " out after ", gone, " seats ", M.seats, " dist ", v.pos.distance_to(G.m().pos), " status ", G.m().status, " me ", P.global_position, " car ", v.pos)
		M.ask_seat(""); await physics_frame
	print("FAILS: ", bad, " of ", ls.size()); quit()
