extends SceneTree
## Pictures of the fun activities as the player sees them. WHICH: race, drift, duel, page
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.size = Vector2i(1280, 720)
	G.save_path = "user://fs%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	root.disable_3d = true
	G.host_world(false); G.s.auto = false; G.s.hour = 11.0; G.s.weather = 0; G.s.wt = 99.0; var P = M.player; var F = M.fun; var k := OS.get_environment("WHICH")
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	if k == "page":
		M.hud.open("Fun")
	else:
		P.chase = true if "chase" in P else false; P.third = true; G.act("fun_start", {"k": k, "tr": 0, "lv": 1, "car": "Toro Furia", "team": true})
		for i in 3000: await physics_frame; if F.ev.get("st", "") == "go": break
		P.chase = true; P.third = true
		if k == "race":
			Input.action_press("fwd"); for i in 75: await physics_frame
		elif k == "drift":
			Input.action_press("fwd"); for i in 75: await physics_frame
			Input.action_press("left"); Input.action_press("jump"); for i in 12: await physics_frame
			Input.action_release("jump"); for i in 24: await physics_frame
		else:
			for i in 30 * 4:
				var r = F.foes.values()[0]; var d: Vector3 = r.pos - P.veh.global_position; P.aim_d = Vector2(atan2(-d.x, -d.z), asin(d.normalized().y)); P.aim_idle = 0.0; await physics_frame
			var r = F.foes.values()[0]; r.pos = P.veh.global_position - P.veh.global_basis.z * 230.0 + Vector3(18, 12, 0); r.dir = -P.veh.global_basis.z; r.dodge = 0.0
			for i in 6: await physics_frame
	root.disable_3d = false
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/s/fun_%s.png" % k); print("shot ", k, " ", F.ev.get("st", "")); quit()
