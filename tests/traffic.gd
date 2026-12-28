extends SceneTree
## PART: base0..base4, town, ring. Many drivers on random trips. Counts bumps, waiting, leaving the road, and trips finished.
class FakeAi:
	var civ := {}; var bots := {}
	func players() -> Array: return []
class FakeMain extends Node:
	var vehicles := {}; var seats := {}; var ai := FakeAi.new()
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); var part := OS.get_environment("PART"); var T = load("res://scripts/traffic.gd").new(); var fm := FakeMain.new()
	T.main = fm; seed(4); var bad := 0
	var N := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 22
	var s = W.sites[int(part.substr(4)) * 3 if part.begins_with("base") else 1]
	var pick := func() -> Vector2:
		if part == "ring": var r = W.roads[W.joins[0].side if OS.has_environment("LINK") else 18]; return r.pts[randi() % r.pts.size()] if randf() < 0.7 else s.c + s.gates[randi() % 2]
		return s.c + s.buildings[randi() % s.buildings.size()].street
	var cars := []; var models := ["Patrol 4x4", "Supply truck", "Hopper", "Marlowe Estate", "Patrol 4x4", "Ambulance"]
	if OS.has_environment("MIX"): models = ["City bus", "Hopper", "Hauler lorry", "Dash 50", "Taxi", "Parcel van"] if OS.get_environment("MIX") != "real" else ["Hopper", "Marlowe Estate", "Pip", "City bus", "Taxi", "Volta", "Drover", "Ridgeback", "Parcel van", "Hopper", "Hauler lorry", "Dash 50"]
	for i in N:
		for k in 60:
			var a: Vector2 = pick.call(); var path = W.path(a, pick.call())
			if path.size() < 5 or cars.any(func(c): return Vector2(c.pos.x, c.pos.z).distance_to(path[0]) < 14.0): continue
			var d: Vector2 = path[1] - path[0]
			cars.append({"id": "k%02d" % i, "model": models[i % models.size()], "pos": W.at(path[0], 0.1), "yaw": atan2(-d.x, -d.y), "path": path, "i": 1, "vs": 0.0, "pitch": 0.0, "wait": 0.0, "worst": 0.0, "done": 0, "far": 0.0}); break
	var dt := 1.0 / 30; var hits := {}; var bump := 0; var off := 0; var frames := 0; var dist := 0.0; var worst_off := 0.0; var t0 := Time.get_ticks_usec(); var worst_at := ""
	var parked = null
	if part == "town": # a lorry left in the road
		var q: Vector2 = s.c + Vector2(60, 2.75); T.mem["parked"] = {"seen": 1e9, "stuck": 0.0, "box": {"id": "parked", "p": q, "f": Vector2(1, 0), "v": 0.0, "l": 3.6, "w": 1.25, "ai": false}}
	for f in 30 * (int(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 300):
		T.tick(dt)
		for c in cars:
			var was := Vector2(c.pos.x, c.pos.z)
			if T.follow(c.id, c.model, c, 11.0 if part != "ring" else 21.0, dt):
				c.done += 1
				for k in 20:
					c.path = W.path(was, pick.call()); c.i = 0
					if c.path.size() > 4: break
			var p := Vector2(c.pos.x, c.pos.z); dist += p.distance_to(was); frames += 1
			if c.vs < 0.3: c.wait += dt
			else: c.wait = 0.0
			if c.wait > c.worst: c.worst = c.wait; if c.wait > 12: worst_at = "%s at %s i %d" % [c.id, (p - s.c).round(), c.i]
			if f % 6 == 0:
				var r: Dictionary = W.road_at(p); var o: float = absf(r.off) - r.hw if not r.is_empty() else 9.0
				if o > 0.4:
					off += 1; worst_off = maxf(worst_off, o)
					if OS.get_environment("DBG") != "" and off % 97 == 3: print("   off %3ds %s at %s yaw %.0f v %.1f i %d/%d shift %.1f o %.1f near path %s" % [f * dt, c.id, (p - s.c).round(), rad_to_deg(c.yaw), c.vs, c.i, c.path.size(), T.mem[c.id].shift, o, Array(c.path.slice(maxi(c.i - 2, 0), c.i + 3)).map(func(x): return (x - s.c).round())])
		var tr := OS.get_environment("TRACE").split(",") # from,to,id,id
		if tr[0] == "jam" and f % 300 == 0:
			for c in cars: if c.wait > 5: var m = T.mem[c.id]; print("   jam %d %s %s %s yaw %.0f i %d shift %.1f side %.1f/%.1f stuck %.0f ghost %.0f why %s path %s" % [f * dt, c.id, c.model, (m.box.p - s.c).snapped(Vector2(.1, .1)), rad_to_deg(wrapf(c.yaw, -PI, PI)), c.i, m.shift, m.side, m.side_t, m.stuck, m.ghost, m.dbg, Array(c.path.slice(maxi(c.i - 1, 0), c.i + 3)).map(func(x): return (x - s.c).round())])
		if tr.size() > 2 and f * dt > float(tr[0]) and f * dt < float(tr[1]) and f % 10 == 0:
			for c in cars: if c.id in tr:
				var m = T.mem[c.id]; print("   %.1f %s %s %s yaw %.0f v %.1f i %d shift %.1f side %.1f stuck %.0f back %.1f why %s path %s" % [f * dt, c.id, c.model, (m.box.p - s.c).snapped(Vector2(.1, .1)), rad_to_deg(wrapf(c.yaw, -PI, PI)), c.vs, c.i, m.shift, m.side, m.stuck, m.back, m.get("dbg", ""), Array(c.path.slice(maxi(c.i - 1, 0), c.i + 3)).map(func(x): return (x - s.c).round())])
		if f % 6 == 0:
			for i in cars.size():
				for j in range(i + 1, cars.size()):
					var a = T.mem.get(cars[i].id); var b = T.mem.get(cars[j].id)
					if a == null or b == null: continue
					var r: Vector2 = b.box.p - a.box.p; if r.length() > 7: continue
					var touch := true # separating axes
					for ax in [a.box.f, a.box.f.orthogonal(), b.box.f, b.box.f.orthogonal()]:
						var ea: float = a.box.l * absf(a.box.f.dot(ax)) + a.box.w * absf(a.box.f.cross(ax)); var eb: float = b.box.l * absf(b.box.f.dot(ax)) + b.box.w * absf(b.box.f.cross(ax))
						if absf(r.dot(ax)) > ea + eb - 0.1: touch = false; break
					var key := "%d %d" % [i, j]
					if touch:
						if not hits.has(key): bump += 1; if bump < 7: print("   bump %3ds %s+%s at %s v %.1f %.1f facing %.1f ghost %s" % [f * dt, cars[i].id, cars[j].id, (a.box.p - s.c).round(), a.box.v, b.box.v, a.box.f.dot(b.box.f), a.ghost + b.ghost > 0])
						hits[key] = f
					elif hits.has(key) and f - hits[key] > 60: hits.erase(key)
	var us := (Time.get_ticks_usec() - t0) / 9000.0
	var trips := 0; var worst := 0.0; for c in cars: trips += c.done; worst = maxf(worst, c.worst)
	var km := dist / 1000.0; var avg := dist / (cars.size() * 300.0)
	print("%s: %d drivers, %d trips, %.1f km, average %.1f m/s, bumps %d, longest wait %.0f s (%s), off the road %.2f%% worst %.1f m, %.0f us a frame" % [part, cars.size(), trips, km, avg, bump, worst, worst_at, 100.0 * off * 6 / frames, worst_off, us])
	print("FAILS: ", int(bump > km * 0.15) + int(worst > 32) + int(100.0 * off * 6 / frames > 4.0) + int(avg < 3.0)); quit()
