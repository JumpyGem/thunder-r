extends SceneTree
## Pictures: medals page, painted jets, a downed pilot, a dark base with a breaker.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://hs%d.save" % OS.get_process_id()
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); while M.surprise == null: await process_frame
	var P = M.player; var U = M.surprise; G.s.hour = 10.0; G.s.weather = 0; G.s.auto = false; M.front.next_try = 9999.0; M.airwar.next_raid = 9999.0; U.next = 9999.0
	for i in 900: await process_frame; if P.placed: break
	var b: Dictionary = W.base_of(0); var me: Dictionary = G.m()
	me.kills = 7; me.duties = 6; me.foes = 14; me.took = 3; me.fixed_n = 5; me.team = 2; me.liv = ["Tiger", "Arctic"]; me.livery = "Tiger"; for i in 400: await process_frame
	for w in OS.get_environment("WHAT").split(","):
		root.disable_3d = true; M.hud.close(); P.set_process(true); P.set_physics_process(true); var a: Vector3; var e: Vector3
		if w == "page": M.hud.ceremony_t = 0.0; M.hud.open("Medals"); for i in 5: await process_frame
		if w == "paint":
			var s := {}; for md in ["Viper light fighter", "Titan heavy fighter"]:
				var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == md)[0]; v.coat = "Tiger" if s.is_empty() else "Ace gold"; v.tally = 7; if s.is_empty(): s = v
				else:
					var n2 = M.vehicles[v.id]; n2.global_position = s.pos + Vector3(-15, 0, -13); n2.t_pos = n2.global_position; n2.rotation = Vector3(0, 2.6, 0); n2.t_rot = n2.quaternion
			var n = M.vehicles[s.id]; n.rotation = Vector3(0, 2.6, 0); n.t_rot = n.quaternion; a = s.pos + Vector3(8.5, 3.0, 9); e = s.pos + Vector3(-1, 1.2, 0)
		if w == "marks": var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == "Viper light fighter")[0]; a = v.pos + Vector3(4.5, 2.3, 4.6); e = v.pos + Vector3(1.4, 1.5, 3.0)
		if w == "pilot": U._clear(); U._begin(["pilot"]); a = U.S().pos + Vector3(-5, 0.9, -7); e = U.S().pos + Vector3(1, 0.6, 1)
		if w == "power": U._clear(); G.s.hour = 21.2; me.pos = W.at(b.c, 0.2); P.global_position = me.pos; U._begin(["power"]); var q: Vector2 = U.S().box[0][0]; a = W.at(q + (b.c - q).normalized() * 6.0 + Vector2(1.5, 0), 1.7); e = W.at(q, 1.1)
		if w != "page":
			P.set_process(false); P.set_physics_process(false); P.global_position = a; P.placed = true; M.scenery.focus = a; for i in 500: await process_frame
			P.set_process(false); P.gun.visible = false; P.cam.global_position = a; P.cam.look_at(e)
		root.disable_3d = false; for i in 4:
			M.hud.ceremony_t = 0.0
			if w != "page": P.cam.global_position = a; P.cam.look_at(e)
			await process_frame
		root.get_texture().get_image().save_png("/tmp/s/hon_%s.png" % w); print("shot ", w)
	quit()
