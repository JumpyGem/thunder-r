extends SceneTree
## The war map: PART take, wreck, attack.
var bad := 0
func ok(c: bool, t: String) -> void: print("ok   " if c else "FAIL ", t); if not c: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://fr%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); root.disable_3d = true; await process_frame
	G.host_world(false); var P = M.player; G.s.hour = 11.0; G.s.auto = false
	for i in 900: await process_frame; if P.placed: break
	var F = M.front; var X = load("res://scripts/front.gd"); G.s.pace = 2; F.next_try = 9999.0; M.airwar.next_raid = 9999.0
	var part := OS.get_environment("PART")
	ok(G.s.v == 14 and G.s.front.posts.size() == 12, "a new world has twelve places, version %d" % G.s.v)
	var go = func(at: Vector2): P.global_position = W.at(at, 1.0); P.velocity = Vector3.ZERO; G.m().pos = P.global_position
	if part == "take":
		var i := 3; var m0: int = G.m().money
		go.call(X.mid(i) + Vector2(330, 0)); G.m().hp = 100.0
		for j in 240: await physics_frame
		ok(F.held.has(i) and F.held[i].bots.size() == 4, "%d soldiers hold %s" % [F.held[i].bots.size() if F.held.has(i) else 0, X.site(i).name])
		var ids: Array = F.held[i].bots.duplicate()
		go.call(X.mid(i)); P.set_process(true)
		for j in 90: await physics_frame; G.m().hp = 100.0
		ok(G.s.front.posts[i].cap == 0.0, "cannot be taken while they stand there")
		for id in ids: if G.s.members.has(id): M.host_hit("host", id, "", 500.0)
		for j in 1500:
			await physics_frame; G.m().hp = 100.0; G.m().status = "ok"; go.call(X.mid(i))
			if j == 300: print("  after 5 s: %.2f, bar shown %s: %s" % [G.s.front.posts[i].cap, F.bar and F.bar.visible, F.bar_l.text if F.bar else ""])
			if G.s.front.posts[i].own == 0: print("  taken after %.1f s" % (j / 60.0)); break
		ok(G.s.front.posts[i].own == 0 and G.m().money == m0 + 2000, "it is ours and paid")
		for j in 60: await physics_frame
		var fr: Array = F.held[i].bots.filter(func(id): return G.s.members.has(id) and G.s.members[id].fac == 0)
		ok(fr.size() == 3, "three friends come to hold it")
		for j in 900: await physics_frame
		ok(fr.all(func(id): return G.s.members[id].pos.distance_to(W.at(X.site(i).c)) < 40.0), "and they reach their places %s" % str(fr.map(func(id): return int(G.s.members[id].pos.distance_to(W.at(X.site(i).c))))))
		ok(F.hearts.has(i) and F.hearts[i].own == 0, "the flag has changed")
		M.hud.open("War"); for j in 5: await process_frame
		ok(M.hud.app == "War", "the War page opens"); M.hud.open("Map"); for j in 5: await process_frame
		M.hud.close(); go.call(Vector2(0, 0))
		for j in 900: await physics_frame
		ok(not F.held.has(i) and G.s.front.posts[i].gar == 3 and not G.s.members.values().any(func(q): return q.has("post") and q.post == i), "they are put away when nobody is near")
		G.save(); var d = FileAccess.open(G.save_path, FileAccess.READ).get_var(); ok(d.front.posts[i].own == 0, "and it is saved")
	if part == "wreck":
		var b: Dictionary = W.base_of(1); var hi := -1
		for i in b.buildings.size(): if b.buildings[i].type == "hangar": hi = i; break
		var at: Vector3 = W.at(b.c + b.buildings[hi].lp, 1.0); go.call(b.c + b.buildings[hi].lp + Vector2(0, 700))
		M.explode(at, 5.0, "host"); ok(not X.down("b%d_%d" % [b.idx, hi]) and G.s.front.hurt.size() > 0, "one rocket only damages a hangar")
		for i in 5: M.explode(at, 5.0, "host")
		ok(X.down("b%d_%d" % [b.idx, hi]), "six rockets wreck it")
		for i in 3: M.explode(W.at(b.c + W.in_base(1, "air", Vector2(-100 + i * 40, -330)), 0.3), 8.0, "host")
		ok(X.shut(1), "three bombs shut the runway")
		G.s.ops = {}; ok(not M.airwar.raid(1, 0), "so Sky cannot send a raid")
		var own: Dictionary = W.base_of(0); M.explode(W.at(own.c + own.buildings[0].lp, 1.0), 8.0, "host"); ok(not X.S().hurt.keys().any(func(k): return F.key_owner(k) == 0), "my own rockets do not break my own base")
		for i in 3: M.explode(W.at(own.c + W.in_base(0, "air", Vector2(-100 + i * 40, -330)), 0.3), 8.0, "")
		M.explode(W.at(own.c + own.buildings[0].lp, 1.0), 60.0, "")
		ok(X.shut(0) and X.down("b0_0"), "theirs do")
		var pit: Vector2 = X.holes(0)[0]; go.call(pit); var c0: int = G.m().money
		for i in 10: await physics_frame
		var u = P._find_use(); ok(u.get("key", "").begins_with("fix"), "prompt: %s" % u.get("t", "")); u.run.call()
		ok(X.holes(0).size() == 2 and not X.shut(0) and G.m().money == c0 + 150, "filling one in opens it again: %d holes, %d dollars" % [X.holes(0).size(), G.m().money - c0])
		go.call(own.c + own.buildings[0].front); for i in 10: await physics_frame
		for i in 5: F.help(G.m(), "b0_0", Vector2.ZERO)
		ok(not X.down("b0_0"), "four or five goes mend a building")
		F._mend(400.0); F._mend(400.0); F._mend(400.0); ok(X.holes(0).is_empty() and not X.down("b%d_%d" % [b.idx, hi]), "the engineers do the rest: %s" % str(X.S().hurt.keys()))
		var ri := 4; M.explode(W.at(X.heart(ri), 1.0), 8.0, "host"); M.explode(W.at(X.heart(ri), 1.0), 8.0, "host"); ok(X.down("p%d" % ri) and X.count(1, "radar") == 0, "two bombs knock out a radar")
		for i in 6: M.launch_missile(0, 1) if i == 0 else null
	if part == "attack":
		var i := 0; go.call(X.mid(i) + Vector2(-20, 0)); for j in 200: await physics_frame
		G.s.front.atk = {"post": i, "f": 1, "n": 6, "t": 3.0, "real": false, "ids": []}
		var most := 0; var t := 0
		for j in 60 * 260:
			await physics_frame; if OS.get_environment("SOFT") == "": G.m().hp = 100.0; G.m().status = "ok"
			t = j
			most = maxi(most, G.s.front.atk.get("ids", []).size())
			if j % 1800 == 0: print("  at ", j / 60, " ", G.s.front.atk.get("ids", []).map(func(id): return [int(M.ai.bots[id].pos.distance_to(X.land(X.mid(i)) if false else Vector3(X.mid(i).x, M.ai.bots[id].pos.y, X.mid(i).y))), int(G.s.members[id].hp)] if M.ai.bots.has(id) else "gone"))
			if G.s.front.atk.is_empty(): break
		ok(most == 6, "six attackers came"); print("  over after %d s, owner %d, left %d" % [t / 60, G.s.front.posts[i].own, F.held[i].bots.size() if F.held.has(i) else 0])
		ok(G.s.front.atk.is_empty(), "the attack ends one way or the other")
		G.act("post_go", {"i": 4}); ok(int(G.s.front.atk.get("post", -1)) == 4, "a commander can send a squad"); G.s.front.atk.t = 1.0
		for j in 200: await physics_frame
		ok(G.s.front.atk.is_empty(), "nobody watching: settled on its own, owner %d" % G.s.front.posts[4].own)
		F.next_try = 0.5; for j in 90: await physics_frame
		ok(not G.s.front.atk.is_empty(), "Sky picks a target: %s" % str(G.s.front.atk))
		ok(G.s.members.values().filter(func(q): return q.fac == 0 and q.has("post") and q.job.size() > 0).is_empty(), "front soldiers get no chores")
	print("FAILS: ", bad); quit()
