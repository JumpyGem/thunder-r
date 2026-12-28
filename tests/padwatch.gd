extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); root.disable_3d = true; G.save_path = "user://pw%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); G.s.auto = false
	var P = M.player; var v = G.s.vehicles.values().filter(func(x): return x.model == "Executive helicopter" and x.fac == 0)[0]
	print("start hp ", v.hp, " pos ", v.pos, " home ", v.home, " ground ", root.get_node("W").height(Vector2(v.pos.x, v.pos.z)))
	if OS.has_environment("NEAR"): P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	var last: float = v.hp
	for i in 1500:
		await process_frame
		if v.hp != last or i == 1499: last = v.hp; var n = M.vehicles.get(v.id); print("frame ", i, " hp ", v.hp, " pos ", v.pos, " keys ", v.keys(), " node ", n.global_position if n else null, " fleet hp0: ", G.s.vehicles.values().filter(func(x): return x.hp <= 0).map(func(x): return x.model)); if v.hp <= 0: break
	quit()
