extends SceneTree
## Takes off in a jet from the runway and in Bramblestar's helicopter, through the same seat and driving code the player uses.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://fly%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.auto = false; var P = M.player; P.invert_y = false; P.easy = false
	for cs in ["Executive helicopter", "Fighter jet", "Cargo plane"]:
		var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0)[0]
		var at: Vector3 = v.pos; var yaw: float = v.yaw
		if cs != "Executive helicopter": var r: Vector2 = W.sites[0].c + W.in_base(0, "air", Vector2(-440, -330)); at = Vector3(r.x, W.sites[0].h + 0.3, r.y); yaw = -PI / 2
		P.teleport(at + Vector3(0, 0.3, 4)); G.m().pos = at + Vector3(0, 0.3, 4)
		for i in 900:
			M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
			if P.placed: break
		v.pos = at; v.yaw = yaw
		var n = M.vehicles[v.id]; n.global_position = at; n.t_pos = at; n.rotation = Vector3(0, yaw, 0); n.t_rot = n.quaternion
		M.ask_seat(v.id); await process_frame; await physics_frame
		check(P.veh == n, "sat in the %s" % cs)
		if P.veh == null: continue
		var top := 0.0; var off_at := -1.0; var t := 0.0
		if cs == "Executive helicopter": Input.action_press("jump")
		else: Input.action_press("fwd")
		while t < (45.0 if cs == "Cargo plane" else 24.0):
			if n.kind == "jet" and n.speed > n.spec.top * 0.27 and n.global_basis.get_euler().x < 0.22: P.lead.y = 0.6
			else: P.lead.y = 0.0
			await physics_frame; t += 1.0 / 60
			var h: float = n.global_position.y - at.y
			if h > 5 and off_at < 0: off_at = Vector2(n.global_position.x - at.x, n.global_position.z - at.z).length()
			top = maxf(top, h)
			if top > 60: break
		Input.action_release("jump"); Input.action_release("fwd")
		check(top > 60 and v.hp >= n.spec.hp * 0.99, "%s climbed %d m in %.0f s, off the ground after %d m, undamaged %s" % [cs, top, t, off_at, v.hp])
		M.ask_seat(""); await process_frame; await physics_frame
	print("FAILS: ", bad); quit()
