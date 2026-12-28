extends SceneTree
## Every civilian road vehicle: buy it, get in, tyres on the ground, drive, turn, stop. PART=0..2 splits the list.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); var DD = load("res://scripts/data.gd"); root.disable_3d = true
	G.save_path = "user://carsall%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; M.ai.set_process(false); M.ai.cars.clear()
	var part := int(OS.get_environment("PART")); var list = DD.VEHICLES.keys().filter(func(m): return DD.VEHICLES[m].price > 0)
	check(list.size() == 28, "%d kinds on sale" % list.size())
	var mine = list.filter(func(m): return list.find(m) % 3 == part)
	var shop: Dictionary = W.nearest_point(["shop_cars"], W.at(W.sites[1].c, 1.0), 99999)
	var r = W.roads[0]; var j := 25; var dir: Vector2 = (r.pts[j + 1] - r.pts[j]).normalized(); var s: Vector2 = r.pts[j] + dir.orthogonal() * -4.6
	for m in mine:
		var sp: Dictionary = DD.VEHICLES[m]
		check(sp.has("cls") and DD.ABOUT.has(m), "%s has a shop group and a description" % m)
		G.m().money = 900000; G.m().pos = shop.pos
		var n: int = G.s.vehicles.size(); G.act("buy", {"item": m}); check(G.s.vehicles.size() == n + 1 and G.m().money == 900000 - sp.price, "%s bought for $%d" % [m, sp.price])
		if G.s.vehicles.size() == n: continue
		var car: Dictionary = G.s.vehicles.values()[-1]
		var home := Vector2(car.pos.x, car.pos.z); check(W.open_spot(home, minf(sp.size.x, 2.4) / 2 + 0.2), "%s delivered to a clear spot" % m)
		P.teleport(W.at(s, 0.3)); G.m().pos = W.at(s, 0.3)
		for i in 900:
			M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
			if P.placed: break
		car.pos = W.at(s, 0.3); M._sync(); await process_frame
		var v = M.vehicles[car.id]; v.global_position = car.pos; v.rotation = Vector3(0, atan2(-dir.x, -dir.y), 0); v.t_pos = car.pos; v.t_rot = v.quaternion; v.driven = true; v.set_process(false)
		for id in M.vehicles: if id != car.id: M.vehicles[id].collision_layer = 0
		for i in sp.seats: # nobody sits outside the bodywork, or two to a seat
			var e: Vector3 = v.seat_pos(i)
			if absf(e.x) > sp.size.x / 2 - 0.1 or absf(e.z) > sp.size.z / 2: check(false, "%s seat %d is outside" % [m, i])
			for q in i: if v.seat_pos(q).distance_to(e) < 0.34: check(false, "%s seats %d and %d overlap" % [m, i, q])
		var top := 0.0; var gap := 0.0; var t := 0.0; var turned := 0.0; var y0 := 0.0; var stop := 0.0; var lift := 0.0
		while t < 11.0:
			for q in 3:
				var st := 0.0 if t < 7.0 or t > 8.2 else 0.5
				if t >= 7.0 and y0 == 0.0: y0 = v._yaw()
				v.drive({"throttle": 1.0 if t < 7.0 and v.speed < 28 else 0.0, "steer": st, "up": 0.0, "brake": t > 8.3, "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0); t += 1.0 / 60
				if t < 8.2: turned = absf(wrapf(v._yaw() - y0, -PI, PI))
			top = maxf(top, v.speed); if t > 8.3 and v.speed > 0.3: stop = t - 8.3
			if t > 1.0 and t < 7.0:
				for nm in v.hub:
					if not nm in ["w0", "w1", "w2", "w3"]: continue
					var wh: Node3D = v.parts[nm]; var rad: float = v.hub[nm].y
					var c: Vector3 = wh.global_position; var u: float = v._under(c, 0.5)
					if not is_nan(u): var g: float = c.y - rad - u; gap = maxf(gap, g); lift = minf(lift, g)
			M.terrain.focus = v.global_position; M.scenery.focus = v.global_position; M.terrain._update(); M.terrain.drain(20000); await physics_frame
		check(top > minf(26.0, sp.top * 0.68), "%s reached %d mph" % [m, top * 2.237]); check(gap < 0.09 and lift > -0.13, "%s tyres: gap %d mm, sink %d mm" % [m, gap * 1000, -lift * 1000])
		check(turned > 0.06, "%s turns %d degrees" % [m, rad_to_deg(turned)]); check(stop < 2.7, "%s stops in %.1f s" % [m, stop])
		G.s.vehicles.erase(car.id); M.vehicles.erase(car.id); v.queue_free(); await process_frame
	print("FAILS: ", bad); quit()
