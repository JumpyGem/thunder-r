extends SceneTree
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); root.disable_3d = true; G.save_path = "user://pt%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); G.s.auto = false
	var P = M.player; var v = G.s.vehicles.values().filter(func(x): return x.model == "Executive helicopter" and x.fac == 0)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	for i in 60: await process_frame
	var n = M.vehicles[v.id]; print("before ", n.basis, " pos ", n.global_position, " g ", n.ground(n.global_position), " foot ", n.foot); M.ask_seat(v.id)
	for i in 14:
		await physics_frame
		print(i, " seat ", P.veh != null, " hp ", v.hp, " y ", n.global_position.y, " high ", n.global_position.y - n.ground(n.global_position) + n.foot, " up ", n.basis.y, " vel ", n.velocity, " crash ", n.crash, " ground ", n.on_ground, " cols ", range(n.get_slide_collision_count()).map(func(k): return [n.get_slide_collision(k).get_normal(), n.get_slide_collision(k).get_collider()]))
	quit()
