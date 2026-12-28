extends SceneTree
## Counts how much happens in MINS minutes of ordinary play while the player stays at PLACE (home or base).
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://bz%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	seed(int(OS.get_environment("SEED"))); G.host_world(false); while M.surprise == null or not M.player.placed: await physics_frame
	G.s.pace = int(OS.get_environment("PACE")); load("res://scripts/pace.gd").start()
	if OS.get_environment("PLACE") == "base": M.player.teleport(W.at(Vector2(6, 0), 0.4)); while not M.player.placed: await physics_frame
	var t := [0.0]; var said := []; var down := {}; var hit := {}
	G.toast.connect(func(s): said.append(s); print("%5.1f min  %s" % [t[0] / 60, s]))
	var mins := float(OS.get_environment("MINS")); var tick := 0
	while t[0] < mins * 60:
		await physics_frame; t[0] += 1.0 / 60; tick += 1; G.m().hp = 100.0; G.m().food = 100.0; G.m().rest = 100.0
		if tick % 30 == 0:
			for id in G.s.vehicles:
				var v = G.s.vehicles[id]; if v.hp <= 0 and not down.has(id): down[id] = v.model; print("%5.1f min  LOST %s of %d" % [t[0] / 60, v.model, v.fac])
				elif v.hp > 0: if down.has(id): hit[id + str(tick)] = down[id]; down.erase(id)
	print("TOTAL %.0f min: %d messages, %d vehicles lost" % [mins, said.size(), down.size() + hit.size()]); G.close(); quit()
