extends SceneTree
## Do all the kinds of traffic really show up around a player in town?
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://street.save"
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; var s = W.sites[1]; var seen := {}; var big := 0; var most := 0
	var bad := 0
	P.teleport(Vector3(s.c.x - 6, s.h + 0.5, s.c.y + 7.5)); G.m().pos = P.global_position
	var t0 := Time.get_ticks_msec()
	for f in 60 * 240:
		await physics_frame
		if f % 1200 == 0: M.ai.cars.clear()
		var n := 0
		for id in M.ai.cars:
			if M.ai.cars[id].pos.distance_to(P.global_position) < 700.0 and f % 1200 > 60:
				n += 1
				if M.vehicles.has(id):
					if M.vehicles[id].model != M.ai.cars[id].model: bad += 1
					seen[M.ai.cars[id].model] = seen.get(M.ai.cars[id].model, 0) + 1
				else: bad += 1
		most = maxi(most, n)
		if Time.get_ticks_msec() - t0 > 60000: break
	print("traffic seen: ", seen.keys().size(), " kinds ", seen.keys(), " most at once ", most)
	print("FAILS: ", (0 if bad == 0 else 1) + (0 if seen.size() >= 8 else 1), " missing frames ", bad); quit()
