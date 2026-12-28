extends SceneTree
## Pictures of the dogfight mode: menu, in the fight from outside and inside, scoreboard.
func snap(n: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("/tmp/s/arena_%s.png" % n)
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var GG = root.get_node("G"); GG.save_path = "user://a.save"
	change_scene_to_file("res://main.tscn"); for i in 4: await process_frame
	var M = current_scene
	M.hud._arena_menu(); for i in 30: await process_frame
	await snap("menu")
	M.hud.arena_box.queue_free(); GG.host_arena(false, 30, 1, OS.get_environment("JET"))
	for i in 900: await process_frame; if M.fun.ev.get("st", "") == "count": break
	var F = M.fun; var P = M.player; print("st ", F.ev.st)
	F.ev.t = 0.0
	for i in 20: await process_frame
	# put me behind an enemy with friends around
	var foe = ""; for id in F.foes: if id.begins_with("ta1"): foe = id; break
	var r = F.foes[foe]; var V = P.veh
	var k := 0
	for id in F.foes:
		var q = F.foes[id]; k += 1
		if id != foe: q.pos = r.pos + Vector3((k % 5 - 2) * 260.0, (k % 3) * 70.0 - 60, (k / 5 - 2) * 300.0 - 200.0)
	V.global_position = r.pos - r.dir * 190.0 + Vector3(0, 14, 0); V.basis = Basis.looking_at(r.dir, Vector3.UP); V.air.v = r.dir * 150.0; V.velocity = V.air.v; P.aim_d = Vector2(V.rotation.y, 0)
	F.ev.score = [12, 9]; F.ev.who.host.pts = 4; F.feed = [{"t": 5.0, "a": "Bramblestar", "b": "Sharpclaw", "sa": 0, "sb": 1}, {"t": 6.0, "a": "Cherrytail", "b": "Dustpelt", "sa": 1, "sb": 0}, {"t": 6.0, "a": "", "b": "Waspwhisker", "sa": 0, "sb": 1}]
	for i in 3: await process_frame
	await snap("out")
	M.player.third = false; for i in 2: await process_frame
	await snap("in")
	M.hud.open("Arena"); for i in 20: await process_frame
	await snap("page"); M.hud.close()
	F.ev.st = "done"; F.ev.won = 0; F.ev.t = 20.0; F.ev.score = [30, 24]
	for id in F.ev.who: F.ev.who[id].pts = randi() % 5; F.ev.who[id].dead = randi() % 5
	await snap("board"); quit()
