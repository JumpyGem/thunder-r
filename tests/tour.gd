extends SceneTree
## Screenshots of the real game with its interface. Args: outdir scene...
var G; var W; var M; var P; var out := ""
func frames(n: int) -> void:
	for i in n: await process_frame
func icons() -> void:
	root.disable_3d = true; var I = load("res://scripts/icons.gd"); await frames(6); var t := Time.get_ticks_msec()
	while (I.queue.size() > 0 or M.hud.icons.now != "") and Time.get_ticks_msec() - t < 25000: await process_frame
	print("icons ", I.pics.size(), " in ", Time.get_ticks_msec() - t, " left ", I.queue); root.disable_3d = false; await frames(2)
func settle() -> void:
	root.disable_3d = true
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 14000:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream()
		await process_frame
		if P.placed and M.terrain.busy() == 0 and M.terrain.want.keys().all(func(k): return M.terrain.chunks.has(k)): break
	await frames(12)
	root.disable_3d = false
	await frames(4)
func snap(n: String) -> void:
	await frames(3)
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " shot ", n, " fps-cost ms ", int(1000.0 / maxf(1, Engine.get_frames_per_second())))
func go(p: Vector3, yaw: float, pitch := 0.0) -> void:
	P.teleport(p); P.yaw = deg_to_rad(yaw); P.pitch = deg_to_rad(pitch); await settle(); P.yaw = deg_to_rad(yaw)
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	out = a[0]
	root.size = Vector2i(1280, 720)
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://tour%d.save" % OS.get_process_id()
	M = load("res://main.tscn").instantiate(); root.add_child(M)
	await process_frame
	if "menu" in a:
		root.disable_3d = true
		for i in 400:
			M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
			if i > 30 and M.terrain.busy() == 0: break
		root.disable_3d = false; await snap("menu")
	G.host_world(false); P = M.player
	G.s.hour = 10.5; G.last_hour = 10
	var h: float = W.sites[0].h
	for s in a.slice(1):
		match s:
			"bag":
				await go(Vector3(300, h, -8), 75, -2)
				var me = G.m(); me.items = {"Bandage": 5, "Grenade": 4, "Ready meal": 3, "Apple": 6, "Coffee": 2, "Sandwich": 1, "Repair kit": 1, "Armchair": 1, "Guitar": 1}
				M.hud.open("Inventory"); await icons(); M.hud.close(); await frames(2); await snap("quick"); if OS.has_environment("QUICK"): return
				M.hud.open("Inventory"); M.hud.sel = "SCAR-H"; M.hud._show(); await snap("bag"); M.hud.sel = "Bandage"; M.hud._show(); await snap("bag2"); M.hud.close(); await frames(3); await snap("quick")
				M.hud.open("Phone"); await snap("phone_home"); M.hud.open("Controls"); await snap("controls"); M.hud.open("Settings"); await snap("settings"); M.hud.close()
				for k in ["shop_guns", "shop_cars", "shop_food", "shop_home"]: M.hud.shop(k); await icons(); M.hud.sel = {"shop_guns": "P90", "shop_cars": "Toro Furia", "shop_food": "Sandwich", "shop_home": "Television"}[k]; M.hud.shop(k); await snap(k)
				M.hud.close()
			"paint":
				await go(Vector3(300, h, -8), 75, -2)
				G.m().mods["SCAR-H"] = {"fin": "Midnight and gold", "sil": true, "own": ["Midnight and gold"], "hadsil": true}
				M.hud.gun_pick = "SCAR-H"; M.hud.open("My guns"); await frames(6); await snap("paint"); M.hud.close(); await frames(2)
			"fire":
				await go(Vector3(300, h, -8), 75, 0)
				for w in ["M4A1", "M1014", "Desert Eagle", "M249"]:
					G.m().weapons[w] = 100; P.equip(w); await frames(12); P.blaze.visible = false
					P.cool = 0; Input.action_press("fire"); P._weapon(0.001, false); Input.action_release("fire"); P.punch = Vector3(0.04, 0.12, 0.02); P.slide_mi.position.z = load("res://scripts/gunsmith.gd").TRAVEL.get(w, 0.0)
					P.set_physics_process(false); await frames(1); await snap("f_" + w); P.set_physics_process(true)
			"squad":
				await go(Vector3(300, h, 20), 75, -4)
				var me = G.m(); var l := []
				for id in M.ai.bots:
					var q = G.s.members[id]; var b = M.ai.bots[id]
					if q.fac == 0 and not q.named and not q.has("squad") and not b.has("op") and b.veh == "" and l.size() < 5: b.pos = W.at(Vector2(P.global_position.x - 4 - l.size() * 1.5, P.global_position.z - 3 + l.size() * 2), 0.12); b.erase("flat"); b.path = PackedVector2Array(); b.goal = ""; q.pos = b.pos; q.sq = me.id; l.append(b)
				M.ai.tac.orders[me.id] = {"mode": "hold", "at": Vector2(P.global_position.x - 7, P.global_position.z - 3)}
				M.hud.squad = true; for i in 40: M.ai.tick(0.05)
				await frames(6); await snap("squad"); M.hud.squad = false
				var e := []
				for id in M.ai.bots:
					var q = G.s.members[id]; var b = M.ai.bots[id]
					if q.fac == 1 and not q.named and not q.has("squad") and not b.has("op") and b.veh == "" and e.size() < 5: b.pos = W.at(Vector2(P.global_position.x - 46, P.global_position.z - 10 + e.size() * 4), 0.12); b.erase("flat"); b.path = PackedVector2Array(); b.goal = ""; q.pos = b.pos; b.active = true; e.append(b)
				for k in 3:
					for i in 70: M.ai.tick(0.05); me.hp = 100.0; if i > 60: await frames(1)
					await snap("fight%d" % k)
			"hold":
				await go(Vector3(300, h, -8), 75, -2)
				for w in OS.get_environment("GUNS").split(","):
					G.m().weapons[w] = 100; P.equip(w)
					await frames(4); await snap("h_" + w)
			"sights":
				await go(Vector3(300, h, -8), 75, 0)
				Input.action_press("aim")
				for w in OS.get_environment("GUNS").split(","):
					G.m().weapons[w] = 100; P.equip(w)
					for q in 40: P._weapon(0.02, false)
					await frames(3); await snap("a_" + w)
			"reload":
				await go(Vector3(300, h, -8), 75, -2)
				for w in OS.get_environment("GUNS").split(","):
					G.m().weapons[w] = 100; P.equip(w); P.set_physics_process(false)
					for u in [0.2, 0.33, 0.55, 0.68]:
						P.reload = D_reload(w) * (1.0 - u); P.cool = 9; P._weapon(0.0001, false); await frames(2); await snap("r_%s_%d" % [w, int(u * 100)])
					P.reload = 0; P.set_physics_process(true)
			"walkers":
				var hq = W.base_of(0); G.s.hour = 9.5
				for b in M.ai.bots.values(): b.t = 0.0
				for i in 900: M.ai.tick(0.05)
				await go(Vector3(300, h, 30), 75, -4); P.set_physics_process(false); P.view.visible = false; M.hud.panel.visible = false
				var best = null; var bn := -1
				for tr in 40:
					for i in 40: M.ai.tick(0.05)
					for b in M.ai.bots.values():
						if b.veh != "" or b.anim != 1 or b.pos.distance_to(P.global_position) > 260 or W.street_gap(hq, Vector2(b.pos.x, b.pos.z) - hq.c) < 0.3 or W.street_gap(hq, Vector2(b.pos.x, b.pos.z) - hq.c) > 2.0: continue
						var n := 0
						for c in M.ai.bots.values(): if c.anim == 1 and c.veh == "" and c.pos.distance_to(b.pos) < 30: n += 1
						if n > bn: bn = n; best = b
					if bn >= 3: break
				var f := Vector3(-sin(best.yaw), 0, -cos(best.yaw)); var sd := Vector3(f.z, 0, -f.x); await frames(20)
				P.cam.top_level = true; P.cam.global_position = best.pos + f * 6.5 + (sd if W.street_gap(hq, Vector2(best.pos.x + sd.x * 3, best.pos.z + sd.z * 3) - hq.c) < 0.3 else -sd) * 3.4 + Vector3(0, 2.4, 0); P.cam.look_at(best.pos + Vector3(0, 0.9, 0)); await snap("walkers"); P.cam.top_level = false; P.set_physics_process(true); P.view.visible = true
			"squad":
				var bd = M.ai.border; var sq = bd.squads[2]; var tr = bd._pt(sq, sq.at); G.s.pact[0][1] = 0; G.s.pact[1][0] = 0
				var at: Vector3 = W.at(tr[0] + tr[1] * sq.dir * 14 + tr[1].orthogonal() * 4, 0.4); G.m().pos = at
				bd._drop(sq); sq.on = true; sq.halt = 0.0
				var v: Vector2 = -tr[1] * sq.dir; await go(at, rad_to_deg(atan2(-v.x, -v.y)) - 8, -3)
				await frames(4); await snap("squad_march")
				for i in 10: M.ai.tick(0.05)
				sq.warn["host"] = 9.0; bd._say(sq, bd.STYLE[1].line); for i in 20: M.ai.tick(0.05); await process_frame
				for p in M.people.values(): for q in 30: p.pose(0.03, 0)
				await snap("squad_halt")
			"ride":
				var hv = G.s.vehicles.values().filter(func(v): return v.model == "Utility helicopter" and v.fac == 0)[0]
				G.m().pos = hv.pos; await go(hv.pos + Vector3(4, 0.4, 0), 0); G.m().pos = hv.pos
				var bs = M.ai.bots.keys().filter(func(i): return G.s.members[i].fac == 0 and M.ai.bots[i].veh == "" and not G.s.members[i].has("squad")).slice(0, 5)
				for i in 5: M.ai.bots.erase(bs[i])
				M.ask_seat(hv.id); await frames(3); M.ai.set_process(false)
				var vv = M.vehicles[hv.id]; vv.throttle = 1.0; vv.global_position += Vector3(0, 26, 0)
				P.chase = true; P.third = true; P.yaw = 1.05; P.pitch = 0.05; P.set_physics_process(false); vv.set_physics_process(false)
				for i in 12:
					for j in 5: M._put_person(bs[j], hv.pos, 0, 0, hv.id, j + 1)
					M._put_person(G.me, hv.pos, 0, 0, hv.id, 0); await process_frame
				P.cam.top_level = true; vv.driven = false; vv.velocity = Vector3.ZERO; vv.set_process(false); vv.t_pos = vv.global_position; M.set_process(false); P.set_process(false); M.hud.over.visible = false; await frames(2); P.cam.global_position = vv.global_transform * Vector3(-7.5, 2.0, -5.5); P.cam.look_at(vv.global_transform * Vector3(0, 1.4, -0.4)); await snap("ride")
				P.cam.global_position = vv.global_transform * vv.eye(2); P.cam.global_rotation = Vector3(-0.1, vv._yaw() + 0.5, 0); await snap("ride_in")
			"chat":
				var id := ""; for q in G.s.members.values(): if q.fixed == "Rook Tanner": id = q.id
				var b = M.ai.bots[id]; await go(Vector3(300, h, -8), 75, -4); b.pos = P.global_position + Vector3(-2.2, 0, -0.9); b.t = 60; b.path = PackedVector2Array(); G.m().pos = P.global_position
				b.veh = ""; b.tgt = ""; await frames(3); G.act("talk", {"id": id}); b.greet = 0.0; for i in 30: M.ai.tick(0.03); await process_frame
				await snap("chat"); M.hud.talk(id); await snap("chat_menu"); M.hud.open("People"); await snap("people_list"); M.hud.who = id; M.hud._show(); await snap("people_edit"); M.hud.close()
			"home":
				var ms = W.sites[15]
				await go(Vector3(ms.c.x + 20, ms.h, ms.c.y + 27), 45, -6); P.gun.visible = false; M.hud.visible = false; await snap("home")
				await go(Vector3(ms.c.x - 10, ms.h, ms.c.y + 8), 60, -4); P.gun.visible = false; await snap("pad"); M.hud.visible = true; P.gun.visible = true
			"apron", "field", "taxi", "sky":
				var v = G.s.vehicles.values().filter(func(x): return x.model == ("Cargo plane" if s == "field" else "Fighter jet") and x.fac == 0)[0]
				await go(v.pos + Vector3(3, 0.3, -7), 0)
				var n = M.vehicles[v.id]
				for q in 6: if P.veh == null: M.ask_seat(v.id); await frames(3)
				var put := func(l: Vector2, up2: float, d: Vector2, e := Vector3.ZERO) -> void:
					var w: Vector2 = W.sites[0].c + W.in_base(0, "air", l)
					n.global_position = Vector3(w.x, W.sites[0].h + up2, w.y); n.basis = Basis(Vector3.UP, atan2(-d.x, -d.y)) * Basis.from_euler(e); v.pos = n.global_position; P.chase_q = n.global_basis.get_rotation_quaternion(); P.ride_t = 20.0
				if s == "taxi": M.atc.call_tower(); put.call(Vector2(-300, -280), 0.12, Vector2(-1, 0)); P.set("third", true); await frames(8); M.atc.clock += 5; for l in M.atc.queue: l.t = 0.0
				if s == "field": put.call(Vector2(-440, -330), 0.12, Vector2(1, 0)); await frames(8)
				if s == "sky":
					put.call(Vector2(-1500, -330), 66.0, Vector2(1, 0), Vector3(0.02, 0, 0)); M.atc.fac = 0; M.atc.dir = 1.0; M.atc.state = "final"; M.atc.veh = n
					n.air = {"v": -n.basis.z * 74.0 + Vector3(0, -5, 0), "w": Vector3.ZERO, "thr": 0.35, "flap": 2, "gear": true, "n": 1.0, "aoa": 0.0, "stalled": false}; n.throttle = 0.35
					M.atc.say("runway 09, cleared to land. Wind calm. Gear down, flaps for landing, aim for 143 knots.", 0.0)
				await frames(10); await snap("air_" + s)
			"pit_jet", "pit_cargo", "pit_heli", "out_jet":
				var nm: String = {"pit_jet": "Fighter jet", "out_jet": "Fighter jet", "pit_cargo": "Cargo plane", "pit_heli": "Utility helicopter"}[s]
				var v = G.s.vehicles.values().filter(func(x): return x.model == nm and x.fac == 0)[0]
				await go(v.pos + Vector3(3, 0.3, -7), 0)
				var n = M.vehicles[v.id]
				for q in 12: if P.veh == null: G.m().pos = v.pos + Vector3(2, 0.3, 0); P.global_position = G.m().pos; M.ask_seat(v.id); await frames(3)
				var w2: Vector2 = W.sites[0].c + W.in_base(0, "air", Vector2(-900, -330)); var d2: Vector2 = W.sites[0].c - w2
				P.set_physics_process(false); n.set_physics_process(false)
				n.global_position = Vector3(w2.x, W.sites[0].h + 70, w2.y); n.basis = Basis(Vector3.UP, atan2(-d2.x, -d2.y)) * Basis.from_euler(Vector3(0.02, 0, 0.2)); v.pos = n.global_position; n.velocity = -n.basis.z * 78.0; n.on_ground = false; n.throttle = 0.6
				if n.kind == "jet": n.air = {"v": n.velocity, "w": Vector3.ZERO, "thr": 0.6, "flap": 1, "gear": true, "n": 1.1, "aoa": 0.05, "stalled": false}
				P.aim_d = Vector2(n._yaw() + 0.14, 0.06); P.third = s == "out_jet"; P.ride_t = 20.0
				P.chase_q = Basis.from_euler(Vector3(P.aim_d.y * 0.8 - 0.06, P.aim_d.x, 0)).get_rotation_quaternion(); P._ride(0.0001, false); await frames(6); await snap(s)
				P.set_physics_process(true); n.set_physics_process(true); M.ask_seat(""); await frames(6)
			"sound":
				M.hud.open("Sound"); await frames(3); await snap("sound"); M.hud.close()
			"tyres":
				M.hud.visible = false; P.gun.visible = false
				var cm := Camera3D.new(); cm.fov = 45; cm.far = 5000; root.add_child(cm)
				var ms = W.sites[15]
				await go(Vector3(ms.c.x + 9, ms.h, ms.c.y + 24), 0); P.view.visible = false; cm.make_current()
				var gt = ms.c + Vector2(9.5, 17)
				cm.global_position = Vector3(gt.x, ms.h + 0.35, gt.y + 5.5); cm.look_at(Vector3(gt.x - 1.5, ms.h + 0.45, gt.y - 2)); await frames(4); await snap("tyre_home")
				var i := 0
				for e in [["Toro Furia", 40, 0.0], ["Manta 427", 41, 9.5], ["Patrol 4x4", 42, 9.5]]:
					var v = G.s.vehicles.values().filter(func(x): return x.model == e[0] and x.fac == 0)[0]
					var r = W.roads[0]; var d: Vector2 = (r.pts[e[1] + 1] - r.pts[e[1]]).normalized(); var at: Vector2 = r.pts[e[1]] - d.orthogonal() * (3.5 + e[2])
					if i == 0: await go(W.at(at - d.orthogonal() * 14, 0.3), 0); cm.make_current()
					var n = M.vehicles[v.id]; v.pos = W.at(at, 0.3); v.yaw = atan2(-d.x, -d.y); n.global_position = v.pos; n.t_pos = v.pos; n.t_rot = Quaternion(Vector3.UP, v.yaw); n.quaternion = n.t_rot; n.rest_y = NAN; n.rest_t = 0
					root.disable_3d = true; await frames(40); root.disable_3d = false
					var o := Vector3(d.x, 0, d.y); var sd := Vector3(-d.y, 0, d.x)
					cm.global_position = n.global_position + o * 3.4 + sd * 4.6 + Vector3(0, 0.55, 0); cm.look_at(n.global_position + Vector3(0, 0.45, 0)); await frames(6); print("ERROR-free gap ", e[0], " y ", n.global_position.y, " rest ", n.rest_y, " goal ", n.t_pos.y, " under ", n._under(n.global_position), " wheel ", n.parts.w0.position.y, " t ", n.rest_t, " moving ", n.moving, " ai ", n.ai); await snap("tyre_%d" % i); i += 1
				for n in M.vehicles.values():
					if n.global_position.distance_to(cm.global_position) > 60: continue
					for cs in n.get_children():
						if cs is CollisionShape3D: var mi := MeshInstance3D.new(); mi.mesh = cs.shape.get_debug_mesh(); mi.position = cs.position; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("ff30d0"); mt.shading_mode = 0; mi.material_override = mt; n.add_child(mi)
				var n0 = M.vehicles[G.s.vehicles.values().filter(func(x): return x.model == "Toro Furia")[0].id]
				cm.global_position = n0.global_position + Vector3(4.5, 1.8, 4.5); cm.look_at(n0.global_position + Vector3(0, 0.5, 0)); await frames(6); await snap("hitbox")
			"newcars":
				var sh = W.nearest_point(["shop_cars"], W.at(W.sites[1].c, 1.0), 99999); await go(sh.pos, 0); G.m().money = 500000
				M.hud.shop("shop_cars"); M.hud.sel = "Brawler 70"; M.hud.shop("shop_cars"); root.disable_3d = true
				for i in 260: await process_frame
				M.hud.shop("shop_cars"); await frames(3); root.disable_3d = false; await snap("dealer2"); M.hud.close()
			"seatview":
				var tw3 = W.sites[1]; await go(Vector3(tw3.c.x + 8, tw3.h, tw3.c.y + 6), 0); P.equip("")
				for m3 in ["Zenith", "Cielo Spyder", "Streak 1000"]:
					var c3 = G.add_vehicle(m3, 0, G.me, Vector3(tw3.c.x + 10, tw3.h + 0.1, tw3.c.y - 2.7), -PI / 2); M._sync(); await process_frame
					P.teleport(Vector3(tw3.c.x + 10, tw3.h + 0.3, tw3.c.y)); G.m().pos = P.global_position
					P.enter(M.vehicles[c3], 0)
					for q3 in 4: await process_frame
					P.third = false; await frames(2); print("seated ", P.veh != null, " ", m3); await snap("seat_" + m3.split(" ")[0]); M.hud.close()
					P.third = false; G.s.vehicles.erase(c3); M.seats.clear(); P.veh = null; M._sync(); await frames(1)
			"tilt":
				var hv = G.s.vehicles.values().filter(func(x): return x.model == "Attack helicopter" and x.fac == 0)[0]
				M.ai.set_process(false); await go(hv.pos + Vector3(0, 0.3, 5), 0); P.enter(M.vehicles[hv.id], 0); var hn = P.veh
				hn.throttle = 1.0; hn.global_position += Vector3(0, 45, 0); hn.rotation.y = 0.6; hn.set_physics_process(false); P.set_physics_process(false); root.disable_3d = true
				Input.action_press("fwd"); for i in 60 * 6: P._ride(1.0 / 60, false)
				P.push(Vector2(0.42, 0.12))
				for i in 100: P._ride(1.0 / 60, false)
				root.disable_3d = false
				for i in 3: P._ride(1.0 / 60, false); await process_frame
				await snap("tilt1"); P.third = false
				for i in 3: P._ride(1.0 / 60, false); await process_frame
				await snap("tilt2"); Input.action_release("fwd")
			"town":
				var si2 := int(OS.get_environment("SITE")) if OS.has_environment("SITE") else 1
				var tw4 = W.sites[si2]; M.hud.visible = false; M.ai.set_process(false)
				await go(Vector3(tw4.c.x, tw4.h, tw4.c.y), 0); P.set_physics_process(false); P.set_process(false)
				for v9 in P.cam.get_children(): v9.visible = false
				P.cam.top_level = true
				for sh in [["air", Vector3(-150, 120, 190), Vector3(0, 0, 10)], ["high", Vector3(-3, 2.0, -48), Vector3(4, 4, 30)], ["low", Vector3(-20, 22, 62), Vector3(10, 2, -30)], ["home", Vector3(-150, 26, 120), Vector3(-75, 0, 40)]]:
					var tq := func(v: Vector3) -> Vector3: var r9: Vector2 = W.turn(Vector2(v.x, v.z), tw4.q); return Vector3(tw4.c.x + r9.x, tw4.h + v.y, tw4.c.y + r9.y)
					P.cam.global_position = tq.call(sh[1]); P.cam.look_at(tq.call(sh[2])); P.cam.fov = 70; await frames(4); await snap("town%d_%s" % [si2, sh[0]])
			"newstreet":
				var tw2 = W.sites[1]; M.ai.set_process(false); M.ai.cars.clear(); M.hud.visible = false
				await go(Vector3(tw2.c.x - 6, tw2.h, tw2.c.y + 8.5), -52, -6); P.equip("Sword"); var k2 := 0
				for e in [["City bus", 17.0, -2.7, 1], ["Taxi", 9.0, 2.7, -1], ["Ice cream van", 17.0, 2.7, -1], ["Outrider", 27.0, -2.7, 1], ["Drover", 34.0, -2.7, 1], ["Hauler lorry", 29.0, 2.7, -1], ["Brawler 70", 4.5, -2.7, 1]]:
					G.add_vehicle(e[0], 0, "", Vector3(tw2.c.x + e[1], tw2.h + 0.1, tw2.c.y + e[2]), PI / 2 * -e[3])
				M._sync(); await frames(5); for v9 in M.player.cam.get_children(): v9.visible = false
				await snap("street2")
			"funpark":
				var pk = W.sites[16]; M.ai.set_process(false); M.hud.visible = false; G.s.hour = 15.0
				await go(Vector3(pk.c.x, pk.h, pk.c.y - 20), 180, 0); P.set_physics_process(false); for v9 in P.cam.get_children(): v9.visible = false
				P.cam.top_level = true; P.cam.position = Vector3(pk.c.x - 75, pk.h + 38, pk.c.y - 110); P.cam.look_at(Vector3(pk.c.x, pk.h, pk.c.y)); await snap("park_air")
				P.cam.position = Vector3(pk.c.x - 14, pk.h + 3, pk.c.y - 74); P.cam.look_at(Vector3(pk.c.x + 6, pk.h + 1, pk.c.y)); await snap("park_gate")
			"funparty":
				var ms = W.sites[15]; M.hud.visible = false; G.s.hour = 21.0; G.s.weather = 0; G.s.wt = 99.0; G.m().money = 9000
				await go(Vector3(ms.c.x + 3, ms.h, ms.c.y - 16), 0, 0); G.act("fun_party"); P.set_physics_process(false); for v9 in P.cam.get_children(): v9.visible = false
				root.disable_3d = true; Engine.time_scale = 1.0; for b9 in M.ai.bots.values(): if b9.has("party"): b9.come = 0.01
				var t9 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t9 < 34000: await process_frame
				root.disable_3d = false; P.cam.top_level = true; P.cam.position = Vector3(ms.c.x + 5.5, ms.h + 3.4, ms.c.y - 12.9); P.cam.look_at(Vector3(ms.c.x - 0.5, ms.h + 1.0, ms.c.y - 23)); await snap("party1")
				P.cam.position = Vector3(ms.c.x - 4.5, ms.h + 1.7, ms.c.y - 16.5); P.cam.look_at(Vector3(ms.c.x + 3, ms.h + 1.0, ms.c.y - 22.5)); await snap("party2")
			"garage":
				await go(Vector3(300, h, -8), 75, -2); M.hud.open("My cars"); await frames(4); await snap("phone"); M.hud.close()
			"chase":
				var own = G.s.vehicles.values().filter(func(x): return x.model == "Toro Furia")[0]
				var r = W.roads[0]; var d2: Vector2 = (r.pts[41] - r.pts[40]).normalized(); var at: Vector2 = r.pts[40] - d2.orthogonal() * 3.2
				await go(W.at(at, 0.3), 0); G.m().pos = P.global_position
				own.pos = W.at(at, 0.3); var nd = M.vehicles[own.id]; nd.global_position = own.pos; nd.rotation = Vector3(0, atan2(-d2.x, -d2.y), 0); nd.t_pos = own.pos; nd.t_rot = nd.quaternion
				await frames(3); M.ask_seat(own.id); await frames(20); await snap("chase"); P.third = false; await frames(6); await snap("cockpit"); P.third = true
			"police":
				var tw = W.sites[1]
				await go(Vector3(tw.c.x + 60, tw.h, tw.c.y + 3), 90, -3)
				P.equip("M9"); M.ai.police.crime(G.m(), 2, "attacking a civilian")
				var c2 = Vector3(tw.c.x + 50, tw.h + 0.1, tw.c.y - 1.5)
				M.ai.police.cops["p900"] = {"id": "p900", "car": "tp900", "mode": "foot", "pos": c2 + Vector3(3.2, 0, 3), "yaw": -PI / 2, "anim": 3, "cpos": c2, "cyaw": -PI / 2 + 0.5, "path": PackedVector2Array(), "i": 0, "vs": 0.0, "pitch": 0.0, "tgt": "none", "plan": 0.0, "arr": 0.0, "hp": 100.0, "shoot": 2.0, "off": -99.0}
				await frames(14); M.ai.police.cops.p900.anim = 3; await snap("police")
				M.ai.police.cops.clear(); M.ai.police.arrest(G.m()); await settle(); P.yaw = W.sites[W.nearest_point(["cell"], P.global_position, 9).site].buildings[W.nearest_point(["cell"], P.global_position, 9).b].rot - PI / 2 ; P.pitch = -0.05; await snap("cell"); M.ai.police.release(G.m(), "")
			"winch":
				var hv = G.s.vehicles.values().filter(func(x): return x.model == "Utility helicopter" and x.fac == 0)[0]
				G.act("job", {"id": "host", "job": "Helicopter rescue"})
				var sp: Vector3 = G.m().job.steps[0].pos
				await go(sp + Vector3(8, 0.2, 9), 42, 16)
				hv.pos = sp + Vector3(-1.5, 9, 0); M.vehicles[hv.id].global_position = hv.pos; M.vehicles[hv.id].t_pos = hv.pos; M.vehicles[hv.id].ai = true
				M._on_fx("rope", {"veh": hv.id, "pos": sp, "n": 9.0, "by": "host", "on": true})
				var tt = Time.get_ticks_msec()
				for i in M.tmp: if i.node == M.ropes.host: i.t = 9.0 * 0.3
				await frames(4); M.hud.visible = true; await snap("winch")
			"gun": await go(Vector3(-20, h, 24), 40); await snap("gun")
			"people": 
				await go(Vector3(-28, h, 3), 30)
				var i := 0
				for b in M.ai.bots.values():
					if G.s.members[b.id].fac == 0 and i < 6: b.pos = Vector3(-34.0 + i * 1.5, h + 0.12, -6.0 - (i % 2)); b.yaw = PI + 0.3 - i * 0.12; b.path = PackedVector2Array(); b.t = 99; b.goal = "guard"; b.anim = 3 if i == 4 else 0; i += 1
				P.yaw = 0.0; await frames(8); await snap("people")
			"motor": await go(Vector3(-165, h, 92), -38, -6); await snap("motor")
			"air": await go(Vector3(-440, h, -85), -75, 2); await snap("air")
			"car":
				var v = G.s.vehicles.values().filter(func(x): return x.model == "Corsa Nera S")[0]
				var pth = W.path(Vector2(560, 0), Vector2(6000, 300))
				var d: Vector2 = pth[14] - pth[13]
				v.pos = W.at(pth[13], 0.2)
				await go(v.pos + Vector3(2, 0, 2), 0)
				M.vehicles[v.id].global_position = v.pos; M.vehicles[v.id].t_pos = v.pos; M.vehicles[v.id].rotation = Vector3(0, atan2(-d.x, -d.y), 0); M.vehicles[v.id].t_rot = M.vehicles[v.id].quaternion
				P.global_position = v.pos + Vector3(2, 0, 0); G.m().pos = P.global_position
				M.ask_seat(v.id); M.set_gps(W.sites[1].c)
				P.third = true
				Input.action_press("fwd"); await frames(12); Input.action_release("fwd")
				await snap("car"); var L = M.vehicles[v.id].lamp; print("lamp vis ", L.is_visible_in_tree(), " at ", L.global_position, " dir ", -L.global_basis.z, " car ", M.vehicles[v.id].global_position); P.third = false; await snap("dash"); M.ask_seat("")
			"nightdrive": G.s.hour = 21.5; G.last_hour = 21; P.third = false
			"map": await go(Vector3(-20, h, 24), 40); M.set_gps(W.sites[1].c); M._gps(1.0); while M.hud.map_tex == null: await process_frame
				# fallthrough
			"mapshot": M.hud.open("Map"); await snap("map"); M.hud.close()
			"crash", "chute", "wreck", "jetrun", "drill":
				P.set_physics_process(true)
				var c: Vector2 = W.sites[0].c; var gh: float = W.sites[0].h
				if s == "drill":
					var y: Dictionary = W.sites[0].buildings[M.ai.roster._yard(0)]; var yc: Vector2 = c + y.lp
					await go(Vector3(yc.x + 1, gh + 0.3, yc.y + 11), 0, 4)
					root.disable_3d = true
					M.ai.roster.wait["0 drill"] = 0.0; await frames(8)
					for o in G.s.ops.values(): if o.kind == "drill": for i in M.ai.roster.live[o.id].bots.size(): var b = M.ai.bots[M.ai.roster.live[o.id].bots[i]]; M.ai.roster._there(b, b.opat, W.sites[0])
					for o in G.s.ops.values(): if o.kind == "drill": o.left = 0.0
					for i in 60: await process_frame
					while int(Time.get_ticks_msec() / 1300) % 4 != 1: await process_frame
					P.gun.visible = false; P.set_physics_process(false); P.cam.top_level = true; P.cam.look_at_from_position(Vector3(yc.x + 6, gh + 2.4, yc.y + 9), Vector3(yc.x, gh + 1, yc.y), Vector3.UP); print("people ", M.people.values().filter(func(x): return x.global_position.distance_to(Vector3(yc.x, gh, yc.y)) < 9).size(), " ops ", G.s.ops.values().map(func(o): return o.kind + o.state)); root.disable_3d = false; await snap("drill")
				elif s == "jetrun":
					var r: Vector2 = c + W.in_base(0, "air", Vector2(-40, -300))
					await go(Vector3(r.x, gh + 4, r.y), 60, 8); P.set_physics_process(false); root.disable_3d = true
					M.ai.roster.wait["0 jets"] = 0.0; await frames(8)
					var o; for x in G.s.ops.values(): if x.kind == "jets" and x.fac == 0: o = x
					var L = M.ai.roster.live[o.id]
					for i in L.bots.size(): var b = M.ai.bots[L.bots[i]]; M.ai.roster._there(b, b.opat, W.sites[0]); b.i = 99
					o.left = 0.0; await frames(6)
					for i in L.bots.size(): var rn = L.runs[L.bots[i]]; rn.p = 1; rn.s = 330.0 - i * 100.0; rn.v = 72.0; rn.wait = 0.0
					await frames(3); root.disable_3d = false; P.gun.visible = false; M.ai.set_process(false); M.set_process(false)
					P.cam.top_level = true; var jt = M.vehicles[L.v[0]]; for i in 3: jt.global_position = jt.t_pos; jt.quaternion = jt.t_rot; if L.v.size() > 1: M.vehicles[L.v[1]].global_position = M.vehicles[L.v[1]].t_pos; M.vehicles[L.v[1]].quaternion = M.vehicles[L.v[1]].t_rot; await process_frame
					P.cam.look_at_from_position(jt.global_position + jt.global_basis * Vector3(13, 3, -24), jt.global_position, Vector3.UP); await snap("jetrun")
				else:
					await go(Vector3(c.x - 230, gh + 0.3, c.y + 0), 0, 18)
					var hv = G.s.vehicles.values().filter(func(v): return v.model == "Utility helicopter" and v.fac == 0)[0]
					var n = M.vehicles[hv.id]; P.gun.visible = false; P.set_physics_process(false); P.cam.top_level = true; M.hud.over.visible = false
					var at := Vector3(c.x - 230, gh + (22 if s == "crash" else 0.4), c.y - 40)
					root.disable_3d = true
					if s == "crash": at.y += 30; hv.hp = 90.0; hv.fail = "tail"; hv.pos = at; n.global_position = at; n.t_pos = at; M.falls.loose[hv.id] = {"v": Vector3(6, -2, 0), "t": 2.0, "spin": 3.0, "roll": 0.0, "wreck": false, "side": 1.0}
					elif s == "wreck": at = hv.home + Vector3(0, 0.2, 0);  hv.pos = at; n.global_position = at; n.t_pos = at; await frames(4); hv.hp = 0.0; M.explode(at + Vector3(0, 1, 0), 10.0, "", 16)
					var p
					if s == "chute": M.ai.bots.erase("b7"); p = M._person("b7"); p.place(at + Vector3(0, 14, 22), 0.6)
					for i in (45 if s == "crash" else (75 if s == "wreck" else 40)):
						if p: M.seen["b7"] = Time.get_ticks_msec(); p.visible = true; p.target_pos = at + Vector3(0, 14, 22); p.target_yaw = 0.6; p.anim = 12
						await process_frame
					var tg: Vector3 = n.global_position if s != "chute" else at + Vector3(0, 17, 22)
					P.cam.look_at_from_position(tg + (Vector3(9, -5, 19) if s == "crash" else (Vector3(-11, 4, 15) if s == "wreck" else Vector3(5, -3, 13))), tg + Vector3(0, 1.5, 0), Vector3.UP)
					print(s, " ", tg, " hp ", hv.hp); root.disable_3d = false; await snap(s)
			"command":
				root.disable_3d = true
				M.ai.roster.t = 0.0
				for i in 30: M.ai.roster.wait["0 air"] = 0.0; M.ai.roster.wait["0 border"] = 0.0; M.ai.roster.wait["0 supply"] = 0.0; await process_frame
				await frames(90); M.ai.roster.n = 3; M.ai.roster.t = 0.0; await frames(5)
				G.m().job = {}; M.hud.open("Today"); await snap("today")
				M.hud.open("Command"); await snap("command")
				M.hud.pick = G.s.members.values().filter(func(q): return q.fixed == "Graystripe")[0].id; M.hud.cmd = "person"; M.hud._show(); await snap("command_person")
				M.hud.cmd = "others"; M.hud._show(); await snap("command_others"); M.hud.close()
			"inside": await go(W.find_points("command", 0)[0].pos + Vector3(2.4, -1, 4), 28, -6); await snap("inside")
			"wiki": M.hud.open("Wiki"); await snap("wiki"); M.hud.close()
			"mansion": await go(Vector3(-915, W.sites[15].h, 800), -28, 4); await snap("mansion")
			"night": G.s.hour = 22.0; G.last_hour = 22; await go(Vector3(3495, W.sites[1].h, 803), -72, 0); await snap("night"); G.s.hour = 10.5
			"storm": G.s.weather = 3; M.scenery.wet = 1.0; await go(W.at(Vector2(300, -15400)), 20, 3); await snap("storm"); G.s.weather = 0; M.scenery.wet = 0
	DirAccess.remove_absolute(G.save_path)
	quit()

func D_reload(w: String) -> float: return root.get_node("D").WEAPONS[w].reload
