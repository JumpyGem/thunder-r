extends SceneTree
## Opens a save made by the version before (user://mig.save) and checks nothing was lost.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); G.save_path = "user://mig.save"; var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); while not M.player.placed: await physics_frame
	for i in 60: await process_frame
	var n := {}; for q in G.s.members.values(): n[q.fixed] = q
	var ok: bool = G.s.v == 14 and G.s.vehicles.values().filter(func(v): return v.fac == 0 and v.model == "Fighter jet" and Vector2(v.home.x - 1250, v.home.z - 1000).length() > 640.0).size() == 3 and G.s.auto and G.m().money == 1234567 and G.s.day == 9 and n.has("Rook Tanner") and n.has("Major Dray Vex") and n.Squirrelflight.partner == "host"
	print("ok   " if ok else "FAIL ", "old save opens: v", G.s.v, " money ", G.m().money, " day ", G.s.day, " members ", G.s.members.size()); quit()
