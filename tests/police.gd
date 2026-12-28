extends SceneTree
## Plays through the core loop headlessly and checks the results. Uses its own save file.
var G; var W; var M; var P
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func wait(sec: float) -> void:
	var t := 0.0
	while t < sec: t += 1.0 / 60.0; await physics_frame
func tp(p: Vector3) -> void:
	P.teleport(p)
	var n := 0
	while not P.placed and n < 1200: n += 1; await physics_frame
	await wait(0.3)
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://test_%d.save" % OS.get_process_id()
	for f in ["user://test_%d.save" % OS.get_process_id(), "user://test_%d.save.bak" % OS.get_process_id()]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	M = load("res://main.tscn").instantiate()
	root.add_child(M)
	await process_frame
	check(G.host_world(false) == "", "world hosts")
	P = M.player
	var n := 0
	while not P.placed and n < 1500: n += 1; await physics_frame
	await wait(1)
	var me = G.m()
	var pc = M.ai.police
	# arrested standing still in town
	var tw = W.sites[1]
	await tp(Vector3(tw.c.x + 60, tw.h + 0.3, tw.c.y + 2)); await wait(1)
	for i in 2: G.act("fine", {"n": 80, "why": "speeding in Fourtrees"})
	check(me.get("wanted", 0) == 0, "two tickets are only fines")
	G.act("fine", {"n": 80, "why": "speeding in Fourtrees"})
	check(me.wanted == 1, "third ticket makes you wanted")
	var t := 0.0
	var seen_car := false; var seen_foot := false
	while me.status != "jail" and t < 75: await wait(0.5); t += 0.5; seen_car = seen_car or M.vehicles.keys().any(func(k): return k.begins_with("tp")); seen_foot = seen_foot or pc.cops.values().any(func(c): return c.mode == "foot")
	if me.status != "jail": print("FAIL detail: ", me.status, " hp ", me.get("hp"), " at ", me.pos, " player ", P.global_position, " wanted ", me.get("wanted"), " cops ", pc.cops.values().map(func(c): return [c.mode, c.cpos.round(), c.vs, c.path.size(), M.ai.traffic.mem.get(c.car, {}).get("dbg", "")]))
	check(seen_car and seen_foot, "patrol car came and an officer got out")
	check(me.status == "jail" and me.get("cop", false), "arrested after %.0f s" % t)
	await tp(P.global_position)
	var cell = W.nearest_point(["cell"], P.global_position, 6)
	check(not cell.is_empty() and W.sites[cell.site].type == "town", "held in the town station")
	P.global_position += Vector3(8, 0, 8); await wait(0.2); check(P.global_position.distance_to(cell.pos) < 5, "cannot walk out of the cell")
	P._scan_use(1.0, false); check(P.use.get("key", "") == "bail", "bail offered: " + P.use.get("t", ""))
	var cash: int = me.money
	G.act("bail"); await wait(0.5); check(me.status == "ok" and me.money == cash - me.bail, "bail paid and released"); check(W.nearest_point(["cell"], P.global_position, 3).is_empty(), "standing outside the cell")
	# sentence served, and breaking out
	me.wanted = 1; pc.arrest(me); me.term = 1.0; await wait(1.6); check(me.status == "ok", "released when the sentence ends")
	me.wanted = 1; pc.arrest(me); await wait(0.3); await tp(P.global_position); G.act("escape"); await wait(0.3)
	check(me.status == "ok" and me.wanted == 2, "breaking out makes you wanted")
	check(W.nearest_point(["cell"], P.global_position, 3.2).is_empty(), "out of the cell")
	# get away
	pc.cops.clear(); await tp(Vector3(20, W.sites[0].h + 0.3, 8)); me.heat = 0.5; await wait(1.0); check(me.wanted == 1, "a star fades on base"); me.heat = 0.5; await wait(1.0); check(me.wanted == 0, "no longer wanted")
	check(pc.cops.is_empty(), "police do not enter the base")
	# hurting an officer
	pc.cops["p99"] = {"id": "p99", "car": "tp99", "mode": "foot", "pos": P.global_position, "yaw": 0.0, "anim": 0, "cpos": P.global_position, "cyaw": 0.0, "path": PackedVector2Array(), "i": 0, "vs": 0.0, "pitch": 0.0, "tgt": "host", "plan": 0.0, "arr": 0.0, "hp": 100.0, "shoot": 2.0}
	M.host_hit("host", "p99", "", 30); check(me.wanted == 3, "attacking an officer is three stars")
	print("FAILS: ", fails); quit(1 if fails else 0)
