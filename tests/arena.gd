extends SceneTree
## The 10 vs 10 dogfight. LV and MODE (play / measure) come from the environment.
var bad := 0
func ok(c: bool, t: String) -> void:
	if not c: bad += 1
	print("ok   " if c else "FAIL ", t)
func _init() -> void:
	await process_frame
	root.disable_3d = true
	var GG = root.get_node("G"); GG.save_path = "user://arena_test.save"
	var f0 := FileAccess.open(GG.save_path, FileAccess.WRITE); f0.store_string("mine"); f0.close()
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; var lv := int(OS.get_environment("LV")) if OS.has_environment("LV") else 1
	var e = GG.host_arena(false, 1000 if OS.get_environment("MODE") == "measure" else 3, lv, "Viper light fighter")
	ok(e == "", "starts")
	for i in 3600:
		await process_frame
		if M.fun.ev.get("st", "") == "count": break
	var F = M.fun; var P = M.player
	ok(F.ev.st == "count" and P.veh != null and P.veh.model == "Viper light fighter", "everyone is ready and I sit in a Viper: %s" % F.ev.st)
	if OS.get_environment("MODE") != "measure": F.ev.goal = 1000
	ok(F.ev.who.size() == 20 and F.ev.who.values().filter(func(w): return w.side == 0).size() == 10, "ten on each side")
	while F.ev.st == "count": await process_frame
	ok(F.ev.st == "go" and P.veh.velocity.length() > 100, "it starts in the air at speed %.0f" % P.veh.velocity.length())
	if OS.get_environment("MODE") == "measure":
		var t := 0.0; var worst := 0.0; var sum := 0.0; var n := 0; var msl := 0; var crashed := 0; var low := 0
		while t < 180.0:
			var a := Time.get_ticks_usec(); await process_frame; var b := (Time.get_ticks_usec() - a) / 1000.0
			t += 1.0 / 60; n += 1; sum += b; worst = maxf(worst, b); msl = maxi(msl, M.airwar.msls.size())
			for x in F.foes.values(): if x.pos.y < M.get_script().source_code.length() * 0.0 + F._ground(Vector2(x.pos.x, x.pos.z)) + 15.0: low += 1
			if n % 3600 == 0: print("M lv%d %ds score %s, mine down %d, missiles up %d, avg frame %.1f worst %.1f ms, low %d" % [lv, int(t), F.ev.score, F.ev.who.host.dead, msl, sum / n, worst, low])
		quit(); return
	# locking on and firing
	var hit := false; var tgt = ""
	var before: int = F.ev.who.host.pts
	for k in 4:
		for id in F.foes: if F.ev.who[id].side == 1: tgt = id; break
		var V = P.veh; var o = M.vehicles[tgt]
		V.global_position = o.global_position + Vector3(-900, 0, 0); V.basis = Basis(Vector3.UP, -PI / 2); V.air.v = Vector3(170, 0, 0); F.ev.who[tgt].safe = 0.0
		P.ars.sel = 1; P.ars.tgt = tgt; P.ars.lock = 1.0
		var ms = M.airwar.msls.size()
		GG.act("homing", {"veh": V.vid, "tgt": tgt, "vel": V.velocity, "pos": V.global_position})
		await process_frame
		if k == 0: ok(M.airwar.msls.size() > ms, "my missile goes")
		for i in 500: await process_frame; if F.ev.who.host.pts > before: hit = true; break
		if hit: break
	ok(hit, "and it scores: %d" % F.ev.who.host.pts)
	GG.act("arena_set", {"car": "Titan heavy fighter"})
	for i in 400: await process_frame; if P.veh and P.veh.model == "Titan heavy fighter" and F.ev.who.host.ready: break
	ok(P.veh and P.veh.model == "Titan heavy fighter" and F.ev.who.host.ready, "changing jet works")
	ok(GG.s.vehicles.size() == 1, "the old one is gone")
	GG.act("arena_set", {"side": 1})
	for i in 400: await process_frame; if P.veh and F.ev.who.host.ready and F.ev.who.host.side == 1: break
	ok(F.ev.who.host.side == 1 and F.ev.who.size() == 20 and F.ev.who.values().filter(func(w): return w.side == 0).size() == 10 and F.foe("ta0_1") and not F.foe("ta1_1"), "changing side works")
	var d: int = F.ev.who.host.dead
	for i in 60: await process_frame
	P.veh.global_position.y = F._ground(Vector2(P.veh.global_position.x, P.veh.global_position.z)) + 3.0; P.veh.air.v = Vector3(0, -120, 0)
	for i in 200: await process_frame; if F.ev.who.host.dead > d or F.ev.st != "go": break
	ok(F.ev.who.host.dead > d or F.ev.st == "done", "crashing costs a jet: %d" % F.ev.who.host.dead)
	for i in 100: await process_frame
	ok(P.veh != null and P.veh.global_position.y - F._ground(Vector2(P.veh.global_position.x, P.veh.global_position.z)) > 300, "back in the air")
	F.ev.goal = 3; F.ev.score = [2, 1]
	for i in 5000: await process_frame; if F.ev.st == "done": break
	ok(F.ev.st == "done" and F.ev.score.max() >= 3, "the match ends: %s" % str(F.ev.score))
	M.hud.open("Today"); ok(M.hud.app == "Arena", "J shows the dogfight page"); M.hud.close()
	GG.act("arena_go")
	for i in 60: await process_frame
	ok(F.ev.st == "count" and F.ev.score == [0, 0], "next round")
	GG.close(); M._left(""); for i in 10: await process_frame
	ok(not current_scene.in_world and current_scene.hud.menu.visible, "back at the main menu")
	ok(FileAccess.get_file_as_string(GG.save_path) == "mine", "my real world was never touched")
	print("FAILS: ", bad); quit()
