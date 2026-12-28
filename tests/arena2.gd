extends SceneTree
## The two team games. MODE 1 bomber, 2 waves. GOD: how well the player does (0 hides, 1 shoots down a plane now and then).
var bad := 0
func ok(c: bool, t: String) -> void:
	if not c: bad += 1
	print("ok   " if c else "FAIL ", t)
func _init() -> void:
	await process_frame
	root.disable_3d = true
	var GG = root.get_node("G"); GG.save_path = "user://a2_%d.save" % OS.get_process_id()
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; var md := int(OS.get_environment("MODE")); var god := int(OS.get_environment("GOD"))
	ok(GG.host_arena(false, 30, int(OS.get_environment("LV")), "Fighter jet", md) == "", "starts")
	for i in 3600: await process_frame; if M.fun.ev.get("st", "") == "go": break
	var F = M.fun; var P = M.player
	ok(F.ev.st == "go" and P.veh != null, "in the air"); ok(F._people(0) == 1 and F.ev.who.values().filter(func(w): return w.side == 0).size() == (5 if md == 1 else 4), "%d on my side" % F.ev.who.values().filter(func(w): return w.side == 0).size())
	GG.act("arena_set", {"side": 1}); await process_frame; ok(F.ev.who.host.side == 0, "cannot change side")
	var t := 0.0; var nx := 14.0; var low := INF; var prev := -1; var hp := 100.0
	while F.ev.st == "go" and t < 900.0:
		await process_frame; t += 0.05
		if P.veh: # circles near the fight
			var mid = F.foes["ta0_B"].pos if F.foes.has("ta0_B") else Vector3(F.DUEL_AT.x, 900, F.DUEL_AT.y); var to: Vector3 = mid - P.veh.global_position
			P.aim_d = Vector2(atan2(-to.x, -to.z), 0.1); P.aim_idle = 0.0
		if md == 1 and F.foes.has("ta0_B"): low = minf(low, F.foes["ta0_B"].pos.y - F._ground(Vector2(F.foes["ta0_B"].pos.x, F.foes["ta0_B"].pos.z))); hp = F.ev.who["ta0_B"].hp
		if md == 2 and F.ev.wave != prev: prev = F.ev.wave; print("  wave %d at %d s, lives %d" % [prev, t, F.ev.lives])
		if god and t > nx:
			nx = t + (22.0 if god == 1 else 11.0)
			for id in F.foes: if F.ev.who[id].side == 1 and F.ev.who[id].safe <= 0: F._hurt(id, "host", 200.0); break
	print("M mode %d lv %s god %d: won %s after %d s, bomber %d%%, lowest %d m, me %d kills %d lost, score %s" % [md, OS.get_environment("LV"), god, F.ev.get("won"), t, hp, low, F.ev.who.host.pts, F.ev.who.host.dead, F.ev.score])
	ok(F.ev.st == "done", "it ends"); if md == 1: ok(low > 150 or low == INF, "the bomber keeps clear of the ground")
	F.ev.t = 0.0; for i in 200: await process_frame; if F.ev.st == "go": break
	ok(F.ev.st == "go" and F.ev.score == [0, 0] and (md == 2 or F.foes.has("ta0_B")), "another round"); print("FAILS: ", bad); quit()
