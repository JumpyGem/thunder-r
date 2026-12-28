extends SceneTree
## Lets surprises happen one after another, left alone, and checks that each one ends and tidies up after itself.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); G.save_path = "user://so%d.save" % OS.get_process_id(); root.disable_3d = true; var bad := 0
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); while M.surprise == null or not M.player.placed: await physics_frame
	var U = M.surprise; M.airwar.next_raid = 9999.0; M.front.next_try = 9999.0; G.s.hour = 22.0; M.player.teleport(root.get_node("W").at(Vector2(6, 0), 0.4)); while not M.player.placed: await physics_frame
	for i in 20: await physics_frame
	for k in ["pilot", "spy", "power"]:
		U.next = 9999.0; if not U._begin([k]): print("FAIL cannot start ", k); bad += 1; continue
		var n0: int = G.s.members.size(); var i := 0
		while not U.S().is_empty() and U.S().k == k and i < 20 * 200: await physics_frame; i += 1; if i % 40 == 0: U._run(18.0); G.m().hp = 100.0
		print("ok   " if U.S().is_empty() or U.S().k != k else "FAIL ", k, " ended after ", i / 20, " s, now ", U.S().get("k", "nothing"), ", people ", n0, " to ", G.s.members.size()); if not U.S().is_empty(): U._clear()
		if G.s.members.values().any(func(q): return q.has("surp")): bad += 1; print("FAIL left somebody behind")
	print("FAILS: ", bad); G.close(); quit()
