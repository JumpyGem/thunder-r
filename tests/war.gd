extends SceneTree
## PART=raid: Sky sends fighters over, Thunder scrambles, everyone comes home or gets shot down. PART=air: a player's missiles, guns, flares and re-arming. PART=tank: aiming and firing.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); var part := OS.get_environment("PART")
	G.save_path = "user://war%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; G.s.wt = 99.0; var P = M.player; var F = load("res://scripts/falls.gd")
	seed(5); M.airwar.chance.seed = 5
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed and i > 60: break
	G.s.pact[0][1] = 2; G.s.pact[1][0] = 2; G.s.rel[0][1] = -90.0; G.s.rel[1][0] = -90.0
	G.m().job = {}; var A = M.airwar; A.next_raid = 9999.0
	match part:
		"raid":
			for f in 5: for k in M.ai.roster.KINDS: M.ai.roster.wait["%d %s" % [f, k]] = 9999.0
			check(A.raid(1, 0), "Sky sends a raid")
			var seen := {}; var boms := 0; var t0 := 0.0; var hi := 0.0; var lowest := INF; var step := {}; var jump := 0.0; var was := {}; var was_t := {}
			G.fx.connect(func(k, d): seen[k] = seen.get(k, 0) + 1)
			M.set_process(false); A.set_process(false); M.ai.set_process(false); P.set_physics_process(false)
			var dt := 1.0 / 20
			var tk := func():
				M._host(dt); A._process(dt)
				for x in M.vehicles.values(): x.global_position = x.t_pos; x.quaternion = x.t_rot
			for x in M.vehicles.values(): x.set_process(false)
			for i in 20 * 1000:
				tk.call(); t0 += dt
				if i % 40 == 0: await process_frame
				for o in G.s.ops.values():
					if not step.has(o.kind): step[o.kind] = t0; print("%3ds %s: %s" % [t0, o.kind, o.lead])
					if o.state == "out" and M.ai.roster.live.has(o.id):
						for b in M.ai.roster.live[o.id].runs:
							var r = M.ai.roster.live[o.id].runs[b]; var key = "%s %d" % [o.kind, r.p]
							if not step.has(key): step[key] = t0; print("%3ds %s stage %d" % [t0, o.kind, r.p])
							var vb = M.ai.bots[b].veh
							if vb != "" and r.p in [2, 3]:
								var v = G.s.vehicles[vb]; var h = v.pos.y - W.height(Vector2(v.pos.x, v.pos.z)); if r.p == 2: lowest = minf(lowest, h)
								if was.has(vb) and t0 - was_t.get(vb, t0) < 0.2: var jj: float = was[vb].distance_to(v.pos); jump = maxf(jump, jj); if jj > 30: print("jump %.0f m at %.1f s: %s stage %d hp %d" % [jj, t0, v.model, r.p, v.hp])
								elif was.has(vb) and was[vb].distance_to(v.pos) > 30: print("gap of %.1f s, %.0f m" % [t0 - was_t[vb], was[vb].distance_to(v.pos)])
								was[vb] = v.pos; was_t[vb] = t0
				if step.has("attack") and not G.s.ops.values().any(func(o): return o.kind in ["attack", "scramble"]): break
			check(step.has("attack 2") and step.has("scramble 2"), "both sides got into the fight")
			check(seen.get("bomb", 0) > 0, "bombs dropped: %d" % seen.get("bomb", 0)); check(seen.get("msl", 0) > 0, "missiles fired: %d, flares %d" % [seen.get("msl", 0), seen.get("flares", 0)])
			check(lowest > 20, "nobody flew into the ground: lowest %d m" % lowest); check(jump < 30, "smooth flying: biggest step in one frame %.1f m" % jump)
			check(not G.s.ops.values().any(func(o): return o.kind in ["attack", "scramble"]), "raid over after %d s" % t0)
			for i in 20 * 75:
				tk.call()
				if i % 40 == 0: await process_frame
			var lost = G.s.vehicles.values().filter(func(v): return v.model == "Fighter jet" and v.fac in [0, 1] and (v.hp > 0 and v.pos.distance_to(v.home) > 8)); check(lost.is_empty(), "every fighter is parked again %s" % [lost.map(func(v): return [v.id, v.hp, v.pos - v.home])])
			for l in G.s.log.slice(-9): print("     ", l[2])
		"air":
			G.s.auto = false; M.ai.set_process(false)
			for id in G.s.ops.keys(): M.ai.roster._cancel(id, "")
			var mine = G.s.vehicles.values().filter(func(v): return v.model == "Fighter jet" and v.fac == 0)[0]; var foe = G.s.vehicles.values().filter(func(v): return v.model == "Fighter jet" and v.fac == 1)[0]
			P.teleport(mine.pos + Vector3(4, 0.3, 0)); G.m().pos = P.global_position; for i in 40: await physics_frame
			M.ask_seat(mine.id); await physics_frame; await physics_frame
			check(P.veh != null and P.ars.load.Missiles == 6, "in the fighter with %s" % P.ars.load)
			var n = P.veh; var e = M.vehicles[foe.id]; var c := Vector3(300, W.sites[0].h + 900, 900)
			var hold := func(ahead: float, x: float): # both fly level, the enemy in front
				c.z -= 3.0; n.global_position = c; n.basis = Basis.IDENTITY; n.on_ground = false; n.velocity = Vector3(0, 0, -180); P.global_position = c
				var q := c + Vector3(x, 0, -ahead); foe.pos = q; e.global_position = q; e.t_pos = q; e.tv = Vector3(0, 0, -180)
			P.set_physics_process(false); foe.hp = 600.0
			for i in 90: hold.call(900.0, 60.0); P.ars.tick(1.0 / 60, false); await process_frame
			check(P.ars.tgt == foe.id, "sees the enemy"); P.ars.sel = 1
			for i in 80: hold.call(900.0, 60.0); P.cam.global_transform = n.global_transform; P.ars.tick(1.0 / 60, false); await process_frame
			check(P.ars.lock >= 1.0, "locked on")
			Input.action_press("fire"); P.ars.tick(1.0 / 60, false); Input.action_release("fire")
			check(P.ars.load.Missiles == 5 and A.msls.size() == 1 and G.s.vehicles[mine.id].ammo.Missiles == 5, "missile away, five left")
			for i in 400:
				hold.call(900.0, 60.0); await process_frame
				if A.msls.size() > 0 and (i % 40 == 0 or i > 126 and i < 146 and i % 2 == 0): print("  ", i, " ", (e.global_position - A.msls[0].p).round(), " e ", e.tv, " v ", A.msls[0].v, " tgt ", A.msls[0].tgt)
				if A.msls.is_empty(): break
			check(foe.hp < 250 and foe.has("fail"), "missile hit: enemy at %d" % foe.hp)
			await process_frame; var cash: int = G.m().money; foe.hp = 600.0; foe.erase("fail"); foe.erase("doom"); A.marks.clear(); P.ars.sel = 0
			Input.action_press("fire"); var sh := 0
			for i in 420:
				hold.call(500.0, 15.0); P.ars.tick(1.0 / 60, false); M._projectiles(0.0); await process_frame
				sh += 1
				if foe.has("fail"): break
			Input.action_release("fire"); check(foe.has("fail"), "cannon brought it down in %.1f s, %d rounds left" % [sh / 60.0, P.ars.load.Cannon])
			for i in 90: await process_frame
			check(G.m().money in [cash + 900, cash + 1900], "paid for it: %d, marks %s" % [G.m().money - cash, A.marks]); check(G.s.vehicles[mine.id].ammo.Cannon < 500, "the host knows what is left: %s" % G.s.vehicles[mine.id].ammo)
			foe.erase("fail"); foe.hp = 600.0; var dodged := 0
			for k in 12:
				A.launch(foe, mine.id, "", Vector3(0, 0, 200), c + Vector3(0, 0, -900)); foe.ammo.Missiles = 6
				A.flares(mine.id); G.s.vehicles[mine.id].ammo.Flares = 12
				if A.msls.size() > 0 and A.msls[-1].tgt == "": dodged += 1
				for m in A.msls.duplicate(): A._end(m)
			check(dodged > 4 and dodged < 12, "flares fooled %d of 12" % dodged)
			n.global_position = mine.home; n.velocity = Vector3.ZERO; n.on_ground = true; P.global_position = mine.home; mine.pos = mine.home
			await process_frame; var u = P._find_use(); check(u.get("key", "") == "arm", "offers to rearm at its parking spot: %s" % u.get("t", "")); if u.has("run"): u.run.call()
			check(G.s.vehicles[mine.id].ammo.Missiles == 6 and P.ars.load.Cannon == 500, "full again")
			var tr = G.s.vehicles.values().filter(func(v): return v.model == "Attack helicopter" and v.fac == 0)[0]; M.ask_seat(""); await process_frame; P.set_physics_process(true); P.teleport(tr.pos + Vector3(3, 0.3, 0)); G.m().pos = P.global_position; await physics_frame; M.ask_seat(tr.id); await physics_frame; await physics_frame
			check(P.veh != null and P.veh.kind == "heli", "in the attack helicopter: %s" % P.ars.load)
			P.ars.sel = 1; var bl = M.bullets.size(); Input.action_press("fire"); for i in 60: await physics_frame
			Input.action_release("fire"); check(P.ars.load.Rockets < 24, "rockets fired: %d left" % P.ars.load.Rockets)
			A.next_civ = 0.0; for i in 3000: A.next_civ = minf(A.next_civ, 1.0); await process_frame
			check(A.sky.size() > 2, "traffic overhead: %s" % [A.sky.map(func(x): return x.model)])
		"tank":
			G.s.auto = false; var v = G.s.vehicles.values().filter(func(x): return x.model == "Main battle tank" and x.fac == 0)[0]
			P.teleport(v.pos + Vector3(4, 0.3, 0)); G.m().pos = P.global_position
			for i in 400:
				M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await physics_frame
				if P.placed and i > 90: break
			M.ask_seat(v.id); for i in 20: await physics_frame
			check(P.veh != null and P.third, "driving the tank from behind"); var n = P.veh; print("placed ", P.placed, " ", n.global_position, " hp ", v.hp)
			for a in [0.0, 1.2, -2.0]:
				P.yaw = a; P.pitch = -0.02; for i in 150: P.idle = 0.0; await physics_frame
				var want: Vector3 = (P.ars.aim - n.parts.barrel.global_position).normalized(); var off := rad_to_deg((-n.parts.barrel.global_basis.z).angle_to(want))
				check(off < 1.5, "looking %d deg: barrel is %.1f deg off the sight" % [rad_to_deg(a), off])
			var boom := [0]; G.fx.connect(func(k, _d): if k == "boom": boom[0] += 1)
			P.yaw = 0.6; for i in 120: await physics_frame
			var at: Vector3 = P.ars.aim; Input.action_press("fire"); for i in 4: await physics_frame
			Input.action_release("fire"); check(P.ars.load.Shells == 39, "one shell gone")
			for i in 200: await physics_frame
			check(boom[0] > 0, "it exploded somewhere %d m away" % n.global_position.distance_to(at))
			P._unhandled_input(_key(KEY_2)); check(P.ars.now() == "Machine gun", "key 2 picks the machine gun"); Input.action_press("fire"); for i in 60: await physics_frame
			Input.action_release("fire"); check(P.ars.load["Machine gun"] < 895, "machine gun: %d left" % P.ars.load["Machine gun"])
			P._unhandled_input(_key(KEY_C)); for i in 5: await physics_frame
			check(not P.third, "C gives the hatch view")
			Input.action_press("fwd"); for i in 240: await physics_frame
			Input.action_release("fwd"); check(n.speed > 3 and n.global_position.distance_to(Vector3(-105, 30, 62)) > 8, "drives: %.1f m/s, went %d m" % [n.speed, n.global_position.distance_to(Vector3(-105, 30, 62))])
	print("FAILS: ", bad); quit()
func _key(k: int) -> InputEventKey: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; return e
