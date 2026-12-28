extends SceneTree
## Watches an airfield for a while. PART: calm, player, raid. SECS: game seconds.
var bad := 0; var G; var W; var M; var P
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://tw%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player; G.s.hour = 10.0; G.last_hour = 10
	var part := OS.get_environment("PART"); var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 700.0
	var c: Vector2 = W.sites[0].c; P.teleport(Vector3(c.x - 60, W.sites[0].h + 0.3, c.y + 20))
	for i in 600:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	Engine.physics_ticks_per_second = 10
	P.set_physics_process(false); M.airwar.next_raid = 1e9; if part == "raid": M.airwar.next_raid = 150.0
	if OS.has_environment("WAY"): load("res://scripts/tower.gd").force = -1.0
	var T = M.tower; T.next = [5.0, 1e9, 1e9, 1e9, 1e9]
	for k in ["air", "border", "supply", "drill"]: M.ai.roster.wait["0 " + k] = 1e9
	var t := 0.0; var log := {}; var moves := 0; var both := 0; var touch := 0; var where := {}; var arounds := 0; var fastest := 0.0; var last := {}; var under := 0.0; var worst_hold := 0.0; var hold := {}
	var plan := 0.0; var st := "idle"; var since := 0.0; var waits := []; var pv: Dictionary = G.s.vehicles.values().filter(func(v): return v.model == "Fighter jet" and v.fac == 0)[0]; var pnode = null
	M.atc.set_process(false); M.ai.police.track.clear()
	P.global_position = W.at(c + Vector2(0, 2600), 1); G.m().pos = P.global_position; P.set_process(false); M.terrain.set_process(false); M.scenery.set_process(false); M.hud.set_process(false); M.hud.visible = false
	var t00 := Time.get_ticks_msec()
	var said := []; var was := ""
	while t < secs:
		await process_frame
		var dt := 0.1; t += dt
		if part == "player": # a pilot who only talks: lands, then asks to leave, over and over
			M.seats[G.me] = [pv.id, 0]; G.m().on = true
			var L: Vector2 = Vector2(9000, 0); since += dt
			match st:
				"inbound":
					L = Vector2(-380 - maxf(0.0, 6000 - since * 80), -330)
					if since > 76: st = "rollout"; since = 0
				"rollout":
					L = Vector2(-380 + since * 30, -330) if since < 20 else Vector2(250, -280)
					if since > 30: st = "idle"; since = 0
				"idle":
					L = Vector2(0, -262)
					if since > 40: st = "hold"; since = 0
				"hold":
					L = Vector2(-470, -298)
					if T.fields[0].on.has(G.me): waits.append(since); st = "lineup"; since = 0
				"lineup":
					L = Vector2(-430 + since * 20, -330)
					if since > 25: st = "away"; since = 0
				"away":
					if since > 30: st = "inbound"; since = 0
			var dr: float = Tower_dir(); var w: Vector2 = c + W.in_base(0, "air", Vector2(L.x * dr, L.y)); var y: float = W.sites[0].h + 1 + (0.0 if st in ["hold", "lineup", "rollout", "idle"] else maxf(0.0, -(L.x + 380) * 0.16) + (400.0 if st == "away" else 0.0))
			M.vehicles[pv.id].global_position = Vector3(w.x, y, w.y); M.vehicles[pv.id].driven = true
			T.report(G.me, st, 0, st == "hold")
			if OS.has_environment("TWLOG") and st != was: was = st; print("ME %.0f %s" % [t, st])
		if part == "around": # a pilot who stays four kilometres out, so nobody else may land
			M.seats[G.me] = [pv.id, 0]; var w3: Vector2 = c + W.in_base(0, "air", Vector2(-4000 * Tower_dir(), -330)); M.vehicles[pv.id].driven = true; M.vehicles[pv.id].global_position = Vector3(w3.x, 600, w3.y); T.report(G.me, "inbound" if t < 200 else "away", 0, false)
		var now := []
		for id in M.vehicles:
			var v = M.vehicles[id]; if v.kind != "jet" or id.begins_with("ts"): continue
			var p: Vector3 = v.t_pos if not v.driven else v.global_position
			var l: Vector2 = W.air_local(0, Vector2(p.x, p.z)); var h: float = p.y - W.sites[0].h
			if absf(l.x) > 7000 or absf(l.y) > 7000: last.erase(id); continue
			if last.has(id) and not (part in ["player", "around"] and id == pv.id):
				var sp: float = p.distance_to(last[id]) / dt; if last[id] != p and not (G.s.vehicles.has(id) and p.distance_to(G.s.vehicles[id].home) < 2.0): fastest = maxf(fastest, sp)
				if sp > 400: print("   jump ", id, " ", l.round(), " h ", snappedf(h, 1), " ", int(sp))
			last[id] = p
			if absf(l.x) < 900: under = minf(under, h)
			var on: bool = absf(l.y + 330) < 20 and absf(l.x) < 520 and h < 25
			if on: now.append(id)
			if on != where.get(id, false):
				where[id] = on
				if on: moves += 1
			for x in M.vehicles: # bumping wing tips on the ground
				if x <= id or M.vehicles[x].kind != "jet": continue
				var q: Vector3 = M.vehicles[x].t_pos; if h < 6 and absf(q.y - p.y) < 5 and Vector2(q.x - p.x, q.z - p.z).length() < 9.0:
					touch += 1; if touch % 40 == 1: print("   close %s %s at %s t %.0f" % [id, x, l.round(), t])
		if now.size() > 1: both += 1; if both % 40 == 1: print("   two on the runway t %.0f %s %s" % [t, now, now.map(func(i): return W.air_local(0, Vector2(M.vehicles[i].t_pos.x, M.vehicles[i].t_pos.z)).round())])
		for r in T.vis.values().map(func(x): return x.r) + (func(): var o := []; for z in M.ai.roster.live.values(): o.append_array(z.runs.values()); return o).call():
			if r.get("ga", false) and not r.get("cnt", false): arounds += 1; r.cnt = true
			elif not r.get("ga", false): r.cnt = false
		for k in T.fields[0].dep: hold[k] = hold.get(k, 0.0) + dt; worst_hold = maxf(worst_hold, hold[k])
		for k in hold.keys(): if not T.fields[0].dep.has(k): hold.erase(k)
	print("%s: %.0f s, %d runway movements (one every %.0f s), two at once %.1f s, wing tips close %.1f s, go-arounds %d, longest AI hold %.0f s, fastest %.0f m/s, lowest %.1f m" % [part, t, moves, t / maxi(moves, 1), both * 0.1, touch * 0.1, arounds, worst_hold, fastest, under])
	if part == "player": print("   player's waits for take-off: ", waits.map(func(x): return snappedf(x, 0.1))); check(waits.size() > 1 and waits.max() < 50, "never waits long")
	if part == "around": check(arounds > 0, "sent round again"); check(moves > 0, "landed in the end"); print("FAILS: ", bad); quit(); return
	check(moves >= 4, "traffic moves"); check(both * 0.1 < 2.0, "one at a time on the runway"); check(touch * 0.1 < 1.0, "nobody touches"); check(fastest < (330 if part == "raid" else 160), "no jumps"); check(under > -1.0, "never under the ground")
	print("   took %.0f s" % ((Time.get_ticks_msec() - t00) / 1000.0)); print("FAILS: ", bad); quit()
func Tower_dir() -> float: return load("res://scripts/tower.gd").active(0)
