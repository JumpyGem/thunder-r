extends SceneTree
## Rides along with an NPC on a 144 Hz screen and measures how steady the view is. PART: border, air (real patrols), net (a friend's screen, 14 updates a second).
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); root.disable_3d = true
	G.save_path = "user://pas%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; var R = M.ai.roster; var part := OS.get_environment("PART"); M.airwar.next_raid = 1e9
	var c: Vector2 = W.sites[0].c; P.teleport(Vector3(c.x - 60, W.sites[0].h + 0.3, c.y + 20))
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	var n; var v; var net := part == "net"
	if net:
		v = G.s.vehicles.values().filter(func(x): return x.model == "Patrol 4x4" and x.fac == 0 and not M.occupied(x.id))[0]; M.ai.set_process(false)
		n = M.vehicles[v.id]; P.enter(n, 1); M.seats[G.me] = [v.id, 1]
	else:
		R.wait["0 " + part] = 0.5; var o := {}
		for i in 4000:
			await process_frame
			for x in G.s.ops.values(): if x.fac == 0 and x.kind == part: o = x
			if not o.is_empty(): break
		if o.is_empty(): print("FAIL no patrol"); quit(); return
		G.act("quit"); G.act("join", {"op": o.id}); v = G.s.vehicles[o.veh]; n = M.vehicles[v.id]
		M.ai.bots[o.lead].pos = v.home + Vector3(3, 0, 0); P.set_physics_process(false); P.global_position = v.home + Vector3(3, 0.5, 0); G.m().pos = P.global_position
		for i in 6000: await process_frame; if M.seats.get(o.lead, [""])[0] == v.id: break
		M.ask_seat(v.id); P.set_physics_process(true); o.left = 0.5
		for i in 6000: await process_frame; if n.global_position.distance_to(v.home) > 25: break
	P.third = false; print("     seat ", P.seat, " in the ", n.model)
	var t := 0.0; var snd := 0.0; var a := 0.0; var bad := 0
	for third in [false, true]:
		P.third = third; var pc := Vector3.INF; var pv := Vector3.INF; var rel0 := Vector3.INF; var shake := 0.0; var still := 0; var N := 0; var sp0 := -1.0; var surge := 0.0; var speeds: Array = []; var body := 0.0
		for f in 144 * 14:
			if net: # what a friend's computer receives
				a += 20.0 / 60.0 / 144.0; snd -= 1.0 / 144
				if snd <= 0: snd += 1.0 / 14; var q := c + Vector2(cos(a), sin(a)) * 60.0; M._put_vehicle(v.id, Vector3(q.x, W.sites[0].h + 60.0, q.y), Quaternion(Vector3.UP, -a + PI), "", 0.0)
				if snd > 0 and f % 60 == 0: OS.delay_msec(0)
			await process_frame
			if f < 288: pc = P.cam.global_position; pv = n.global_position; continue
			var rel: Vector3 = n.global_transform.affine_inverse() * P.cam.global_position
			var dc: float = P.cam.global_position.distance_to(pc); var dv: float = n.global_position.distance_to(pv)
			if not third: if rel0 != Vector3.INF: shake = maxf(shake, rel.distance_to(rel0))
			rel0 = rel
			if dv > 0.03: N += 1; speeds.append(dc * 144); if dc < dv * 0.2: still += 1
			if M.people.has(G.me): var want: Vector3 = n.global_transform * n.seat_pos(P.seat); body = maxf(body, M.people[G.me].global_position.distance_to(want))
			pc = P.cam.global_position; pv = n.global_position
		speeds.sort(); var lo: float = speeds[int(speeds.size() * 0.05)] if N > 0 else 0.0; var hi: float = speeds[int(speeds.size() * 0.95)] if N > 0 else 0.0
		var ok := shake < 0.02 and still < N * 0.02 and N > 200 and body < 0.03
		print("ok   " if ok else "FAIL ", "%s %s: view slips %.0f cm a frame against the seat, frozen on %d of %d frames, own body off its seat %.0f cm, view speed %.0f to %.0f m/s" % [part, "outside" if third else "inside", shake * 100, still, N, body * 100, lo, hi]); if not ok: bad += 1
	print("FAILS: ", bad); quit()
