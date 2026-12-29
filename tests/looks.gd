extends SceneTree
## Looks: what is let through, what gear does to damage, and that everyone on the map gets built without mistakes.
var fails := 0
func check(ok: bool, what: String) -> void: print(("ok    " if ok else "FAIL  ") + what); fails += int(not ok)
func _init() -> void:
	await process_frame
	root.disable_3d = true; var G = root.get_node("G"); G.save_path = "user://looks.save"
	for f in ["user://looks.save", "user://looks.save.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var L = load("res://scripts/looks.gd"); var F = load("res://scripts/face.gd"); var P = load("res://scripts/person.gd"); load("res://scripts/prefs.gd").mine = {}
	var j: Dictionary = L.clean({"style": "../x", "skin": "zzzzzz", "tall": 99.0, "face": [5, "a", NAN], "gear": ["vest", "rocket", "vest"], "body": 4, "paint": 77, "other": 1, "hair": "ff00aa"})
	check(j == {"hair": "ff00aa", "tall": 1.07, "paint": 2, "face": [1.0, 0.0, 0.0], "gear": ["vest"]}, "nonsense from outside is thrown away: %s" % j)
	var good: Dictionary = L.of("abc", {}); var back: Dictionary = L.clean(good); check(good.keys().all(func(k): return back.has(k) and str(back[k]) == str(good[k])), "a real look comes through whole")
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); while not M.player.placed: await physics_frame
	G.s.auto = false; var a: Dictionary = G.s.members.values().filter(func(q): return q.bot and q.fac == 0)[0]; a.look = {}
	var hit := func(gear: Array, hat: String) -> float: G.act("person", {"id": a.id, "look": {"gear": gear, "hat": hat}}); a.hp = 100.0; M.host_hit("", a.id, "", 40.0); return 100.0 - a.hp
	var bare: float = hit.call([], "none"); var full: float = hit.call(L.GEAR.keys(), "helmet"); check(is_equal_approx(bare, 40.0) and full < 32.0 and full > 28.0, "a hit of 40 takes %.1f without gear and %.1f in full gear" % [bare, full]); a.hp = 100.0
	G.act("look", {"look": {"style": "afro", "gear": []}}); check(G.m().look.style == "afro", "the player can change their own look")
	var t0 := Time.get_ticks_usec(); var n := 0
	for s in F.HAIR: for h in L.HATS: for b in ["man", "woman"]:
		var p = P.new(); M.add_child(p); p.setup("t%d" % n, n % 5, n % 6, 0, "", {"style": s, "hat": h, "body": b, "beard": F.BEARDS.keys()[n % 4]}); p.pose(0.02, 0.0); p.free(); n += 1
	check(n == 180, "every hairstyle with every hat: %.1f ms for each person" % ((Time.get_ticks_usec() - t0) / 1000.0 / n))
	for go in 2: # people as the game makes them: the first time, and again when their clothes have been put together before
		t0 = Time.get_ticks_usec(); var worst := 0; for i in 80: var t1 := Time.get_ticks_usec(); var p = P.new(); M.add_child(p); p.setup("q%d" % i, i % 5, i % 3, 0, ""); worst = maxi(worst, Time.get_ticks_usec() - t1); p.free()
		print("      80 soldiers, go %d: %.1f ms each, slowest %.1f ms" % [go + 1, (Time.get_ticks_usec() - t0) / 80000.0, worst / 1000.0])
	for c in 3: var p = P.new(); M.add_child(p); p.setup("c%d" % c, c, 0, c, ""); check(p.real != null and p.face != null, "kind %d has a real body and face" % c); p.free()
	print("FAILS ", fails); G.close(); quit()
