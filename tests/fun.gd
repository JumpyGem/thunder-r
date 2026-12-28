extends SceneTree
## Races, drift contest, dogfight and party. WHICH picks one.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
var M; var G; var W; var P
func until(f: Callable, sec: float) -> bool:
	for i in int(sec * 60):
		if f.call(): return true
		await physics_frame
	return f.call()
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://fun%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); root.disable_3d = true; await process_frame
	G.host_world(false); P = M.player
	G.toast.connect(func(t): print("  toast: ", t))
	for i in 900: await process_frame; if P.placed: break
	var F = M.fun; var home: Vector3 = P.global_position; var cash: int = G.m().money; var cars: int = G.s.vehicles.size()
	var which := OS.get_environment("WHICH"); var k := which.split(":")[0]
	if k in ["race", "drift", "duel"]:
		G.act("fun_start", {"k": k, "tr": int(which.get_slice(":", 1)), "lv": 1, "car": "Corsa Nera S", "team": true})
		check(not F.ev.is_empty(), "%s opened" % which)
		check(await until(func(): return F.ev.get("st", "") == "count", 30), "everyone loaded and seated")
		check(P.veh != null and P.veh.vid == F.ev.who.host.veh, "sitting in the borrowed %s" % (P.veh.model if P.veh else "nothing"))
		check(await until(func(): return F.ev.get("st", "") == "go", 8), "countdown ran")
		var t0 := Time.get_ticks_msec(); print("  field: ", F.ev.who.values().map(func(w): return [w.nm, w.car, w.pts]))
		if k == "race":
			await until(func(): return false, 1.0)
			var T = F.track(F.ev.tr); var n = F.gates(T); print("  %d gates, lap %.0f m" % [n, T.L]); var v = P.veh; var off := 0.0; var s := 0.0; var near := 0
			var u := 0
			while F.ev.get("st", "") == "go" and F.ev.who.host.time <= 0 and u < 60 * 400: # follow the road at a sensible speed
				u += 1; s += 38.0 / 60; var g = F.at(T, s); var p: Vector3 = W.at(g[0], 0.15); v.global_position = p; v.basis = Basis(Vector3.UP, atan2(-g[1].x, -g[1].y)); v.speed = 38.0; await physics_frame
				if u % 1200 == 0: print("  %.0f s: %s" % [F.ev.clock, F.table().map(func(id): return "%s %d" % [F.ev.who[id].nm, F.ev.who[id].s])])
			check(F.ev.who.host.time > 0, "finished in %s, placed %d" % [F.clock(F.ev.who.host.time), F.table().find("host") + 1])
			check(M.ai.cars.is_empty() or not M.ai.cars.values().any(func(c): return F.closed(Vector2(c.pos.x, c.pos.z))), "no traffic on the course")
		elif k == "drift":
			for j in 4: # real slides: speed up, then handbrake and steer
				F.ev.t = maxf(F.ev.t, 30.0); G.act("fun_reset"); await physics_frame
				Input.action_press("fwd"); await until(func(): return P.veh.speed > 17.0, 6); print("  got to ", P.veh.speed); Input.action_press("jump"); Input.action_press("left" if j % 2 == 0 else "right"); await until(func(): return false, 1.3); print("  sliding ", P.veh.drift, " skid ", P.veh.skid, " slide ", P.veh.slide, " at ", P.veh.speed)
				Input.action_release("jump"); await until(func(): return false, 1.0)
				for x in ["fwd", "left", "right"]: Input.action_release(x)
				await until(func(): return P.veh.drift == 0.0, 5); await physics_frame; print("  points ", F.ev.who.host.pts, " speed ", P.veh.speed, " busy ", M.hud.busy(), " at ", P.veh.global_position, " fuel ", G.s.vehicles[P.veh.vid].fuel)
			await until(func(): return false, 1.0)
			check(F.ev.who.host.pts > 150, "slides counted: %d" % F.ev.who.host.pts)
		else:
			await until(func(): return false, 1.0)
			check(P.veh.global_position.y - W.height(Vector2(P.veh.global_position.x, P.veh.global_position.z)) > 300, "in the air at %d m/s" % P.veh.air.v.length())
			check(P.ars.now() == "Cannon", "cannon ready")
			var e: String = F.foes.keys()[0]
			for i in 8: G.act("hit", {"veh": e, "dmg": 25.0})
			check(F.ev.who.host.pts == 1, "shot one down: %d" % F.ev.who.host.pts)
			G.act("hit", {"veh": F.ev.who.host.veh, "dmg": 900.0}); await physics_frame; await physics_frame
			check(F.ev.who.host.pts == 0 and P.veh != null and P.veh.global_position.y > 500, "crashing costs a point and puts you back up")
			var low := INF; var hurt := 0; var lo := 0
			P.easy = true
			for i in 60 * 45: # fly at the enemy with the easy controls
				if P.veh == null: break
				if F.foes.is_empty(): break
				var d: Vector3 = F.foes.values()[0].pos - P.veh.global_position; P.aim_d = Vector2(atan2(-d.x, -d.z), clampf(asin(d.normalized().y), -1, 1)); P.aim_idle = 0.0
				for r in F.foes.values(): low = minf(low, r.pos.y - W.height(Vector2(r.pos.x, r.pos.z)))
				lo = mini(lo, int(F.ev.who.host.hp) - 100); await physics_frame
			print("  lowest the rival flew %d m, worst damage taken %d, score %s" % [low, -lo, F.ev.who.values().map(func(w): return [w.nm, w.pts])]); check(low > 40, "rivals stay clear of the ground")
			for i in 40: if F.ev.st == "go": G.act("hit", {"veh": F.foes.keys()[0], "dmg": 30.0})
		check(await until(func(): return F.ev.get("st", "") == "done", 100), "ends"); print("  result: ", F.table().map(func(id): return [F.ev.who[id].nm, F.ev.who[id].pts, F.ev.who[id].time, F.ev.who[id].get("prize", 0)]))
		check(await until(func(): return F.ev.is_empty() and P.placed, 20), "all over")
		check(P.veh == null and P.global_position.distance_to(home) < 4, "back where you started (%.1f m)" % P.global_position.distance_to(home))
		check(G.s.vehicles.size() == cars, "borrowed vehicle returned"); check(G.m().money > cash, "prize paid $%d" % (G.m().money - cash))
		check(G.m().status == "ok" and G.m().hp > 90, "unhurt"); check(G.s.vehicles.values().filter(func(v): return v.fac == 0 and v.hp < 1).is_empty(), "nothing of ours broken")
		# leaving halfway
		G.act("fun_start", {"k": k, "tr": 0, "lv": 0, "car": "Hopper"}); await until(func(): return F.ev.get("st", "") == "go", 30); G.act("fun_quit"); await until(func(): return P.placed, 10)
		check(F.ev.is_empty() and P.veh == null and P.global_position.distance_to(home) < 5 and G.s.vehicles.size() == cars, "leaving early works")
	else:
		G.s.hour = 20.0; G.m().money = 5000; G.act("fun_party"); check(not F.party.is_empty() and G.m().money == 3500, "party booked")
		var gs: Array = M.ai.bots.values().filter(func(b): return b.has("party")); print("  guests: ", gs.size(), " ", gs.map(func(b): return root.get_node("D").full_name(G.s.members[b.id]) if root.has_node("D") else b.id))
		check(gs.size() >= 10, "%d guests invited" % gs.size())
		var s = W.sites[15]; P.teleport(Vector3(s.c.x, s.h, s.c.y - 19.0)); await until(func(): return P.placed, 10); var odd := {}
		for i in 3600:
			for b in gs: if (b.veh != "" or b.has("op")) and not odd.has(b.id): odd[b.id] = true; print("  odd at ", i, " ", G.s.members[b.id].fixed, " esc ", b.get("esc", ""), " bv ", b.get("bv", ""), " goal ", b.goal, " job ", G.s.members[b.id].job.get("name", ""), " op ", b.get("op", ""), " sq ", G.s.members[b.id].get("squad", ""))
			await physics_frame
		var f = Vector2(s.c.x, s.c.y - 21.5); check(gs.filter(func(b): return Vector2(b.pos.x, b.pos.z).distance_to(f) < 18).size() == gs.size(), "all of them arrived"); for b in gs: if Vector2(b.pos.x, b.pos.z).distance_to(f) >= 18: print("  missing ", G.s.members[b.id].fixed, " fac ", G.s.members[b.id].fac, " come ", b.come, " at ", Vector2(b.pos.x, b.pos.z) - s.c, " tgt ", b.tgt, " quit ", b.get("quit", false), " veh ", b.veh, " run ", b.get("run", 0.0), " heal ", b.heal, " anim ", b.anim, " st ", G.s.members[b.id].status); print("  dancing: ", gs.filter(func(b): return b.anim == 13).size())
		for b in gs: if W.sites[15].buildings.any(func(bl): return absf(b.pos.x - s.c.x) < 13 and b.pos.z - s.c.y > -12.0 and b.pos.z - s.c.y < 4): check(false, "guest inside a wall")
		var close := 0
		for a in gs: for b in gs: if a != b and a.pos.distance_to(b.pos) < 0.45: close += 1
		check(close <= 2, "guests not standing inside each other (%d)" % (close / 2))
		P._find_use(); var u = P._find_use(); check(u.get("key", "") == "dance", "E offers a dance"); u.run.call(); await until(func(): return false, 0.5); check(P.anim == 13 and M.people.has("host"), "dancing, and you can see yourself")
		F.dancing = false; P.teleport(Vector3(s.c.x + 5.6, s.h, s.c.y - 19.0)); await until(func(): return P.placed, 10); await until(func(): return false, 0.5); var fd: float = G.m().food; G.m().food = 40.0; u = P._find_use(); check(u.get("key", "") == "cake", "E offers cake"); if u.has("run"): u.run.call(); check(G.m().food > 60, "cake fills you up")
		F.party.left = 0.5; await until(func(): return false, 2.0); check(F.party.is_empty() and F.stage == null and not M.ai.bots.values().any(func(b): return b.has("party")), "party ends and everyone goes back to normal")
	M.hud.open("Fun"); await process_frame; check(M.hud.body.get_child_count() > 5, "fun page opens"); M.hud.open("Today"); await process_frame
	print("FAILS: ", bad); quit()
