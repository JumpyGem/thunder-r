extends SceneTree
## Pictures of the war map. WHAT: post, radar, fuel, wreck, runway, map, page, capture
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://fs%d.save" % OS.get_process_id()
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); var P = M.player; G.s.hour = 10.0; G.s.weather = 0; G.s.auto = false
	for i in 900: await process_frame; if P.placed: break
	var F = M.front; var X = load("res://scripts/front.gd"); F.next_try = 9999.0; M.airwar.next_raid = 9999.0
	for w in OS.get_environment("WHAT").split(","):
		var a: Vector3; var e: Vector3; root.disable_3d = true
		var n := {"post": 3, "radar": 1, "fuel": 2, "deadfuel": 5, "deadradar": 4, "capture": 6}
		if n.has(w):
			var s = X.site(n[w]); a = W.at(s.c + W.turn(Vector2(26, 52), s.q), 15.0); e = W.at(s.c + W.turn(Vector2(-6, -2), s.q), 3.0)
			if w.begins_with("dead"): for i in 3: M.explode(W.at(X.heart(n[w]), 1.0), 8.0, "host")
		if w in ["wreck", "runway"]:
			var b = W.base_of(1); var h = b.buildings.filter(func(x): return x.type == "hangar"); var at: Vector2 = b.c + h[1].lp
			for x in [h[0], h[1], b.buildings.filter(func(y): return y.type == "tower")[0]]: for i in 4: M.explode(W.at(b.c + x.lp, 1.0), 8.0, "host")
			for i in 6: M.explode(W.at(b.c + W.in_base(1, "air", Vector2(-170 + i * 27, -330 + (i % 3) * 9 - 9)), 0.2), 8.0, "host")
			var tw: Vector2 = b.c + b.buildings.filter(func(y): return y.type == "tower")[0].lp; at = b.c + h[0].lp; var dn: Vector2 = W.turn(Vector2(0, -1), b.q); a = W.at(at + dn * 88.0 + dn.orthogonal() * 45.0, 20.0); e = W.at(at + dn.orthogonal() * -10.0, 7.0); print("  wrecks ", F.wrecks.keys(), " hurt ", X.S().hurt.keys(), " h0 ", at, " h1 ", b.c + h[1].lp, " tower ", tw)
		if w in ["map", "page"]:
			G.s.front.posts[3].own = 0; G.s.front.posts[4].own = 0; G.s.front.atk = {"post": 1, "f": 1, "n": 6, "t": 120.0, "real": false, "ids": []}
			for x in G.s.mapped[0].size(): G.s.mapped[0][x] = 1
			P.global_position = W.at(Vector2(7000, 0), 1); M.hud.open("Map" if w == "map" else "War")
			for i in 400: await process_frame; if M.hud.map_tex: break
			M.hud._show()
			if w == "map": for c in M.hud.body.find_children("*", "Control", true, false): if c.get("zoom") != null: c.zoom = 660.0 / 26000.0; c.ctr = Vector2(6000, 0)
		else:
			M.hud.close(); P.set_process(false); P.set_physics_process(false); P.global_position = a - Vector3(0, 5, 0); M.scenery.focus = a
			if w == "capture": P.global_position = W.at(X.mid(n[w]) + Vector2(3, 3), 0.2)
			var cam := Camera3D.new(); M.add_child(cam); cam.global_position = a; cam.look_at(e); cam.fov = 62; cam.far = 6000; cam.current = true
		for i in 500: await process_frame
		if w == "wreck": print("  now ", F.wrecks.keys(), " live ", M.scenery.live.keys())
		root.disable_3d = false; for i in 6: await process_frame
		root.get_texture().get_image().save_png("/tmp/s/fs_%s.png" % w); print("shot ", w)
	quit()
