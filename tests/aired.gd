extends SceneTree
## An older save gets the air station's aircraft once, and the others' newer jets, without losing anything.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true; var bad := 0
	G.save_path = "user://aired%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); while not M.player.placed: await process_frame
	var here := func() -> int: return G.s.vehicles.values().filter(func(v): return W.field_at(Vector2(v.home.x, v.home.z), -1) in [5, 6] or v.home.distance_to(Vector3(1250, v.home.y, 1000)) < 640.0).size()
	var n0: int = here.call(); var cash: int = G.s.members.host.money
	# turn it back into a version 11 save
	for id in G.s.vehicles.keys(): if Vector2(G.s.vehicles[id].home.x, G.s.vehicles[id].home.z).distance_to(Vector2(1250, 1000)) < 640.0: G.s.vehicles.erase(id)
	for v in G.s.vehicles.values(): if v.fac > 0 and v.owner == "" and D.VEHICLES[v.model].kind == "jet" and v.model != "Cargo plane": v.model = "Fighter jet"
	G.s.v = 11; var left: int = G.s.vehicles.size(); G.save()
	for i in 2: # opening it twice must not double anything
		G.host_world(false); for k in 5: await process_frame
		var a: Array = G.s.vehicles.values().filter(func(v): return v.fac > 0 and D.VEHICLES[v.model].kind == "jet").map(func(v): return v.model)
		print("opened: version %d, %d at the station (wanted %d), %d in all, rivals fly %s" % [G.s.v, here.call(), n0, G.s.vehicles.size(), a])
		if here.call() != n0 or G.s.vehicles.size() != left + n0 or G.s.members.host.money != cash or not "Shade stealth jet" in a: bad += 1
		G.save()
	print("FAILS: ", bad); quit()
