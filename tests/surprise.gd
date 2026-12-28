extends SceneTree
## Medals, promotion, paint and the four surprises. PART=honours or spy (with the power cut) or pilot or ambush
var bad := 0
func ok(c: bool, t: String) -> void: printerr("ok   " if c else "FAIL ", t); if not c: bad += 1
func _init() -> void:
	await process_frame
	var part := OS.get_environment("PART"); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://su%d.save" % OS.get_process_id(); root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); while M.surprise == null or M.airwar == null: await process_frame
	G.s.auto = false; G.s.hour = 11.0; M.airwar.next_raid = 9999.0; M.front.next_try = 9999.0; M.surprise.next = 9999.0
	var P = M.player; while not P.placed: await physics_frame
	var U = M.surprise; var H = M.honours; var b: Dictionary = W.base_of(0); var me: Dictionary = G.m()
	var go := func(p: Vector2) -> void: P.teleport(W.at(p, 0.4))
	if part == "honours":
		var c0: int = me.money; me.kills = 1; for i in 120: await physics_frame
		ok("First Victory" in me.medals and me.money == c0 + 1000, "one aircraft earns a medal and its bonus")
		G.act("coat", {"p": "Tiger"}); ok(me.get("livery", "") != "Tiger", "Tiger is still locked"); me.kills = 7; G.act("coat", {"p": "Tiger"}); ok(me.livery == "Tiger" and me.money <= c0 - 7000, "bought Tiger")
		for md in ["Viper light fighter", "Shade stealth jet", "Fighter jet", "Titan heavy fighter", "Arrow interceptor", "Boar ground attacker", "Attack helicopter", "Utility helicopter"]:
			var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == md and not M.occupied(x.id))[0]
			go.call(Vector2(v.pos.x + 4, v.pos.z)); while not P.placed: await physics_frame
			for i in 5: await physics_frame
			M.ask_seat(v.id); for i in 80: await physics_frame
			var n = M.vehicles[v.id]; ok(n.coat == "Tiger" and n.tallies != null and n.get_children().any(func(c): return c is MeshInstance3D and c.mesh == n.meshes[n.key(md, 0) + "|Tiger"].values()[0][0]), "%s is painted with %d marks, %d corners" % [md, n.tally, n.tallies.mesh.surface_get_array_len(0) if n.tallies else 0]); M.ask_seat(""); await physics_frame
		var o: Dictionary = G.s.members.values().filter(func(q): return q.fac == 0 and q.bot and q.named and q.rank == 0 or q.fac == 0 and q.named and q.rank == 1)[0]; o.bot = false; o.on = true; o.duties = 9; o.kills = 2
		for i in 200: await physics_frame
		ok(o.get("rec", false) and H.ready(o), "a friend is put forward"); var r0: int = o.rank; G.act("rank", {"id": o.id, "rank": o.rank + 1}); ok(o.rank == r0 + 1, "and promoted")
		M.hud.open("Medals"); for i in 5: await process_frame
	if part == "spy":
		go.call(b.c + b.buildings[2].front); while not P.placed: await physics_frame
		ok(U._begin(["spy"]), "a spy is about"); for i in 700: await physics_frame
		var id: String = U.S().who; var bt = M.ai.bots[id]; ok(U.marks().size() == 1 and M.vehicles.size() > 0, "last seen marked, spy is %d m from the building" % int(Vector2(bt.pos.x, bt.pos.z).distance_to(U.S().spots[U.S().at][0])))
		var plain: Dictionary = G.s.members.values().filter(func(q): return q.fac == 0 and q.bot and not q.named and not q.has("surp") and q.status == "ok")[0]
		me.pos = plain.pos; G.act("surp", {"id": plain.id}); ok(not U.S().is_empty(), "an honest soldier is let go")
		P.teleport(bt.pos + Vector3(1.2, 0.1, 0)); for i in 60: await physics_frame
		var u: Dictionary = U.use(P.global_position, me, id); ok(u.get("t", "").contains("papers"), u.get("t", "nothing")); var c0: int = me.money; if u.has("run"): u.run.call()
		ok(U.S().is_empty() and me.money >= c0 + 2000 and not G.s.members.has(id), "caught")
		G.s.hour = 22.0; ok(U._begin(["power"]), "power cut"); for i in 60: await physics_frame
		var lit := func() -> int: return M.scenery.lamps.filter(func(l): return is_instance_valid(l) and l.visible and absf(l.global_position.x - b.c.x) < b.half.x and absf(l.global_position.z - b.c.y) < b.half.y).size()
		ok(lit.call() == 0 and U.marks().size() == 3, "no lights in the base, three breakers marked")
		for i in 3: go.call(U.S().box[i][0] + Vector2(1.4, 0)); while not P.placed: await physics_frame
		for i in 3:
			if U.S().is_empty(): break
			go.call(U.S().box[i][0] + Vector2(1.4, 0)); for j in 40: await physics_frame
			u = U.use(P.global_position, me, ""); ok(u.has("run"), u.get("t", "nothing")); if u.has("run"): u.run.call()
		for i in 90: await physics_frame
		ok(U.S().is_empty() and lit.call() > 0, "the lights are back: %d lit" % lit.call())
	if part == "pilot":
		ok(U._begin(["pilot"]), "a pilot is down"); var id: String = U.S().who; var at := Vector2(U.S().pos.x, U.S().pos.z); print("  %d m from base" % int(at.distance_to(b.c)))
		var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == "Main battle tank" and not M.occupied(x.id))[0]; go.call(at + Vector2(2, 0)); while not P.placed: await physics_frame
		for i in 60: await physics_frame
		var u: Dictionary = U.use(P.global_position, me, id); ok(u.has("run"), u.get("t", "nothing")); if u.has("run"): u.run.call()
		ok(G.s.members[id].get("sq", "") == "host" and U.S().ids.size() >= 4, "follows me, %d hunters come" % (U.S().ids.size() - 1))
		for k in U.S().ids.slice(1): M.host_hit("host", k, "", 500.0)
		ok(me.get("foes", 0) >= 3, "beating them counts: %d" % me.get("foes", 0))
		var n = M.vehicles[v.id]; n.global_position = W.at(at + Vector2(6, 3), 0.6); n.t_pos = n.global_position; v.pos = n.global_position; M.ask_seat(v.id)
		for i in 400: await physics_frame; if M.seats.has(id): break
		ok(M.seats.get(id, [""])[0] == v.id, "gets into the car with me"); var c0: int = me.money
		n.global_position = W.at(b.c + b.gates[0] * 0.9, 0.6); for i in 240: n.global_position = W.at(b.c + b.gates[0] * 0.9, 0.6); n.velocity = Vector3.ZERO; await physics_frame
		ok(U.S().is_empty() and me.get("saves", 0) == 1 and me.money >= c0 + 3000, "home safe")
	if part == "ambush":
		var v: Dictionary = G.s.vehicles.values().filter(func(x): return x.fac == 0 and x.model == "Main battle tank" and not M.occupied(x.id))[0]; var rd = W.roads.filter(func(r): return r.kind == 0)[0]; var j := -1
		for i in rd.pts.size() - 1: if W.sites.all(func(s): return s.c.distance_to(rd.pts[i]) > 1300.0): j = i; break
		var at: Vector2 = rd.pts[j]; var dn: Vector2 = (rd.pts[j + 1] - at).normalized(); go.call(at + Vector2(3, 0)); while not P.placed: await physics_frame
		var n = M.vehicles[v.id]; n.global_position = W.at(at, 0.9); v.pos = n.global_position; M.ask_seat(v.id); for i in 10: await physics_frame
		ok(not U._begin(["ambush"]), "not while parked"); n.rotation = Vector3(0, atan2(-dn.x, -dn.y), 0); n.velocity = Vector3(dn.x, 0, dn.y) * 20.0; me.pos = n.global_position
		ok(U._begin(["ambush"]), "driving into an ambush"); var ids: Array = U.S().get("ids", []); M.ask_seat("")
		var h0: float = me.hp; go.call(at + dn * 120.0); while not P.placed: await physics_frame
		for i in 2400:
			await physics_frame; if i % 600 == 0: printerr("  ", ids.filter(func(x): return M.ai.bots.has(x)).map(func(x): return [int(M.ai.bots[x].pos.distance_to(P.global_position)), M.ai.bots[x].tgt, M.ai.bots[x].active, M.ai.bots[x].get("st", "-"), M.ai.bots[x].get("see", "-")]))
			if me.hp < h0: break
		ok(me.hp < h0, "they shoot: health %d" % me.hp); me.hp = 100.0; me.status = "ok"; me.pos = P.global_position; var c0: int = me.money
		for k in ids: M.host_hit("host", k, "", 500.0)
		for i in 60: await physics_frame
		ok(U.S().is_empty() and me.money >= c0 + 1200, "fought off")
	printerr("FAILS: ", bad); G.close(); quit()
