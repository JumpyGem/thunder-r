extends SceneTree
## Watches fights and measures whether soldiers use cover, go round the side, throw grenades, pull back and obey orders.
var G; var W; var M; var fails := 0
func check(ok: bool, t: String) -> void: print(("ok    " if ok else "FAIL  ") + t); if not ok: fails += 1
var said := {}; var nades := 0; var moved := 0; var hidden := 0; var open := 0; var stuck := 0; var last := {}; var phases := {}; var slow := []; var through := 0
func run(sec: float) -> void:
	var t := 0.0
	while t < sec:
		var u := Time.get_ticks_usec(); M.ai.tick(0.05); slow.append(Time.get_ticks_usec() - u); t += 0.05
		nades = maxi(nades, 0)
		if int(t * 20) % 10 == 0:
			for b in M.ai.bots.values():
				if b.tgt == "" or not b.has("tm"): continue
				if M.ai.tac.teams.has(b.tm): phases[M.ai.tac.teams[b.tm].phase] = true
				var p := Vector2(b.pos.x, b.pos.z)
				if b.get("st", "") in ["hide", "peek"]:
					for o in M.ai.tac._around(p, 1.0): if o.k != "tree" and M.ai.tac._inside(o, p, -0.35): through += 1; if OS.has_environment("W"): print("IN ", b.id, " ", b.st, " ", b.spot, " ", p, " ", o)
				if b.get("st", "") == "hide": hidden += int(b.spot.low or b.spot.hide != b.spot.peek); open += int(not (b.spot.low or b.spot.hide != b.spot.peek))
		if int(t * 20) % 100 == 0: await process_frame
func far_off(mine, p):
	for b in mine: if b.pos.distance_to(p) > 13: print("     FAR ", b.id, " ", b.pos, " to ", p, " st ", b.get("st", ""), " tgt ", b.tgt, " heal ", b.heal, " goal ", b.goal, " talk ", b.talk, " anim ", b.anim, " i ", b.i, " path ", b.path.slice(b.i, b.i + 4), " think ", b.get("think"), " run ", b.get("run"), " in ", M.ai.tac._around(Vector2(b.pos.x, b.pos.z), 1.0).map(func(o): return o.k), " yard ", M.ai.tac._yard(Vector2(b.pos.x, b.pos.z)))
func go(p: Vector3) -> void: M.player.global_position = p; M.player.velocity = Vector3.ZERO; G.m().pos = p
func squad_at(f: int, n: int, at: Vector2) -> Array:
	var l := []
	for id in M.ai.bots:
		var q = G.s.members[id]; var b = M.ai.bots[id]
		if q.fac == f and not q.named and not q.has("squad") and not b.has("op") and b.veh == "" and q.status == "ok" and l.size() < n and not b.has("used"):
			b.used = true; b.pos = W.at(at + Vector2(l.size() * 3.0, l.size() % 2 * 3.0), 0.12); b.path = PackedVector2Array(); b.erase("flat"); b.goal = ""; b.t = 60.0; b.anim = 0; q.pos = b.pos; b.talk = 0.0; l.append(b)
	return l
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W"); G.save_path = "user://tac_%s.save" % OS.get_environment("PART")
	if FileAccess.file_exists(G.save_path): DirAccess.remove_absolute(G.save_path)
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); root.disable_3d = true; var P = M.player; while not P.placed: await physics_frame
	G.fx.connect(func(k, d):
		if k == "shout": said[d.t] = said.get(d.t, 0) + 1
		elif k == "nade": nades += 1)
	G.s.hour = 11.0; seed(3); M.ai.rng.seed = 3
	var tac = M.ai.tac
	var h: Vector2 = W.sites[0].c
	match OS.get_environment("PART"):
		"wood": # two squads meet in the open country
			var c: Vector2 = h + Vector2(-60, 900)
			while W.height(c) < 2.0: c.y += 60
			P.teleport(W.at(c + Vector2(30, 60))); while not P.placed: await physics_frame
			G.m().status = "jail"
			var a := squad_at(0, 6, c + Vector2(0, 26)); var e := squad_at(1, 6, c + Vector2(0, -26))
			for x in a: x.yaw = 0.0
			for x in e: x.yaw = PI
			await run(100)
			var la: int = a.filter(func(b): return M.ai.bots.has(b.id)).size(); var le: int = e.filter(func(b): return M.ai.bots.has(b.id)).size()
			check(la < 6 or le < 6, "a real fight: Thunder %d of 6 left, Sky %d of 6 left" % [la, le])
			check(hidden > open, "behind cover %d checks, in the open %d" % [hidden, open]); check(phases.has("flank"), "teams used: %s" % [phases.keys()])
		"raid":
			P.teleport(W.at(h + Vector2(-20, -60))); G.m().status = "jail"; await physics_frame
			M.ai.start_raid(1); var r: Array = M.ai.bots.values().filter(func(b): return b.raid); var n0 := r.size()
			var sec := 0
			while sec < 420 and M.ai.bots.values().any(func(b): return b.raid): await run(20); sec += 20
			var alive: int = r.filter(func(b): return M.ai.bots.has(b.id)).size()
			check(not M.ai.bots.values().any(func(b): return b.raid), "raid over after %d s: %d of %d got home" % [sec, alive, n0])
			check(alive < n0, "defenders fought back"); check(hidden > open, "behind cover %d checks, in the open %d" % [hidden, open]); check(phases.has("flank"), "teams used: %s" % [phases.keys()])
		"hunt": # a player sits behind something in Sky's base
			var s = W.base_of(1); tac.learn(s.c)
			var o = null; for x in tac._around(s.c, 200.0): if x.k in ["sandbags", "crates"]: o = x; break
			var me: Vector2 = o.c + Vector2(0, 1.6)
			P.teleport(Vector3(me.x, s.h + 0.2, me.y)); while not P.placed: await physics_frame
			G.s.pact[0][1] = 2; G.s.pact[1][0] = 2
			var e := squad_at(1, 5, me + Vector2(-6, -32)); for x in e: x.yaw = PI
			var q = G.m(); var t0 := -1.0; var downs := 0; var lo := 999; var hi := -999; var close := INF; var ang := []
			for i in 90:
				q.pos = Vector3(me.x, s.h + 0.1, me.y); q.anim = 3 if i < 14 else 5; await run(0.5)
				if q.hp < 100 and t0 < 0: t0 = i * 0.5
				if q.status != "ok" or q.hp < 30: q.status = "ok"; q.hp = 100.0; downs += 1; print("     player would be down after %.0f s" % (i * 0.5))
				for x in e: if M.ai.bots.has(x.id): var d = x.pos - q.pos; var g := int(rad_to_deg(atan2(d.x, -d.z))); lo = mini(lo, g); hi = maxi(hi, g)
				for x in e: if M.ai.bots.has(x.id): close = minf(close, x.pos.distance_to(q.pos))
			for x in e: if M.ai.bots.has(x.id): ang.append(rad_to_deg(Vector2(x.pos.x - me.x, x.pos.z - me.y).angle()))
			check(t0 > 1.0, "first hit after %.1f s" % t0); check(hi - lo > 60, "they come from different sides: %d to %d degrees" % [lo, hi]); check(nades > 0, "%d grenades" % nades); check(close < 26, "closest %.0f m" % close)
		"orders":
			var c: Vector2 = h + Vector2(-20, 60)
			P.teleport(W.at(c)); while not P.placed: await physics_frame
			var q = G.m(); q.pos = P.global_position; var a := squad_at(0, 5, c + Vector2(8, 8))
			G.act("squad", {"o": "call"}); var mine: Array = tac.squad(q.id); check(mine.size() >= 3, "%d answered the call" % mine.size())
			go(W.at(c + Vector2(70, 40))); await run(25)
			var far := 0.0; for b in mine: far = maxf(far, b.pos.distance_to(q.pos))
			far_off(mine, q.pos); check(far < 13, "they follow (furthest %.1f m)" % far)
			var post = W.at(c + Vector2(30, 0)); G.act("squad", {"o": "hold", "pos": post}); await run(25); go(W.at(c + Vector2(-60, 0))); await run(8)
			far = 0.0; for b in mine: far = maxf(far, b.pos.distance_to(post)); check(far < 14, "they hold the spot (furthest %.1f m)" % far)
			var car = G.s.vehicles.values().filter(func(v): return v.fac == 0 and v.owner == "" and root.get_node("D").VEHICLES[v.model].kind == "car" and root.get_node("D").VEHICLES[v.model].seats >= 4 and not M.seats.values().any(func(x): return x[0] == v.id) and not M.ai.roster.live.values().any(func(o): return v.id in o.v))[0]
			G.act("squad", {"o": "back"}); go(car.pos + Vector3(3, 0, 0)); await run(60)
			far = 0.0; for b in mine: far = maxf(far, b.pos.distance_to(q.pos)); far_off(mine, q.pos); check(far < 15, "they come back (furthest %.1f m)" % far)
			M.seats[q.id] = [car.id, 0]; await run(6); var ins: int = mine.filter(func(b): return b.has("ride")).size(); check(ins >= 1, "%d climb into the %s" % [ins, car.model])
			M.seats.erase(q.id); await run(2); check(not mine.any(func(b): return b.has("ride")), "they climb out again")
			var e := squad_at(1, 3, Vector2(q.pos.x, q.pos.z) + Vector2(10, -45)); for x in e: x.yaw = PI
			G.act("squad", {"o": "attack", "pos": e[0].pos, "foe": e[0].id}); await run(45)
			check(e.filter(func(b): return M.ai.bots.has(b.id)).size() < 3, "they attack: %d of 3 enemies left, %d of mine" % [e.filter(func(b): return M.ai.bots.has(b.id)).size(), tac.squad(q.id).size()])
			G.act("squad", {"o": "dismiss"}); check(tac.squad(q.id).is_empty(), "sent home")
	print("said: ", said.keys().slice(0, 14)); slow.sort(); print("grenades %d, inside walls %d, ticks: middle %.1f, 99%% %.1f, slowest %s ms" % [nades, through, slow[slow.size() / 2] / 1000.0, slow[slow.size() * 99 / 100] / 1000.0, slow.slice(-4).map(func(x): return x / 1000)]); check(through < 6, "nobody walks through walls")
	DirAccess.remove_absolute(G.save_path); print("FAILS: ", fails); quit()
