extends SceneTree
## The big missile from the launch room: does it hurt someone standing at the target, and a chopper parked there?
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true; G.save_path = "user://sk%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); G.s.auto = false
	var P = M.player; for i in 900: await process_frame; if P.placed: break
	var c: Vector2 = W.base_of(1).c; P.teleport(W.at(c + Vector2(30, 20), 0.3)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	var near = G.s.vehicles.values().filter(func(v): return v.pos.distance_to(P.global_position) < 90); G.m().hp = 100.0; var hp: float = G.m().hp
	M.launch_missile(0, 1); for i in 60 * 42: await physics_frame; G.m().pos = P.global_position; if G.m().status != "ok": break
	print("STRIKE player %.0f -> %.0f %s, vehicles close by %d, wrecked %d" % [hp, G.m().hp, G.m().status, near.size(), near.filter(func(v): return v.hp <= 0).size()]); quit()
