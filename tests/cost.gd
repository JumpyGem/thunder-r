extends SceneTree
## Average AI cost with the player on base at midday.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); G.save_path = "user://cost%d.save" % OS.get_process_id(); var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); while not M.player.placed: await physics_frame
	M.player.teleport(Vector3(-20, root.get_node("W").sites[0].h, -60)); G.m().pos = M.player.global_position; G.s.hour = 10.0
	for i in 600: M.ai.tick(0.05)
	var worst := 0; var all := 0
	for i in 2400: var t := Time.get_ticks_usec(); M.ai.tick(0.016); t = Time.get_ticks_usec() - t; all += t; worst = maxi(worst, t)
	print("members ", G.s.members.size(), " average ms ", all / 2400000.0, " worst ms ", worst / 1000.0); DirAccess.remove_absolute(G.save_path); quit()
