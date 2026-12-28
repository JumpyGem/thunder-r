extends SceneTree
func _init() -> void:
	await process_frame
	var t0 := Time.get_ticks_msec()
	var w = root.get_node("W")
	while not w.ready_done and Time.get_ticks_msec() - t0 < 20000: await process_frame
	var bad := 0
	print("sites ", w.sites.size(), " roads ", w.roads.size(), " points ", w.points.size(), " boot ms ", Time.get_ticks_msec())
	# buildings must not overlap each other or stand on a street
	for s in w.sites:
		# rotated outlines rebuilt from the finished positions, then tested against each other
		var B = load("res://scripts/buildings.gd").SIZE
		var F = load("res://scripts/basekit.gd").F
		var road = w.Shapes.new(); var solid = w.Shapes.new()
		for st in s.streets: road.add(w.ob((st[0] + st[1]) / 2, st[2] - 0.02, st[0].distance_to(st[1]), (st[1] - st[0]).normalized()))
		for b in s.buildings:
			var n := Vector2(sin(b.rot), cos(b.rot))
			var o = w.ob(b.lp, B[b.type][0], B[b.type][1], n)
			if road.hit(o) != null: bad += 1; print("! ", s.name, " ", b.type, " ", b.lp, " on a road")
			var h = solid.hit(w.ob(b.lp, B[b.type][0] + 1.6, B[b.type][1] + 1.6, n))
			if h != null: bad += 1; print("! ", s.name, ": ", b.type, " overlaps ", h, " at ", b.lp)
			for v in o: if absf(v.x) > s.half.x or absf(v.y) > s.half.y: bad += 1; print("! outside fence ", b.type); break
			solid.add(o, b.type)
			if b.front.distance_to(b.street) > 24: bad += 1; print("! long path ", s.name, " ", b.type, " ", b.front.distance_to(b.street))
		for b in s.buildings: # nothing may stand on the path to a door
			if b.type == "petrol": continue # its canopy is meant to cover the forecourt
			var mid: Vector2 = (b.front + b.street) / 2
			var h = solid.hit(w.ob(mid, 1.4, maxf(b.front.distance_to(b.street) - 0.6, 0.1), (b.street - b.front).normalized()))
			if h != null: bad += 1; print("! ", h, " blocks the path to ", b.type, " in ", s.name)
		if s.has("props"):
			print(s.name, ": ", s.buildings.size(), " buildings, ", s.get("lanes", []).size(), " roads, ", s.props.size(), " props")
			for o in s.props:
				var r = w.ob(o.lp, F[o.k][0], F[o.k][1], Vector2(sin(o.rot), cos(o.rot)))
				if road.hit(r) != null: bad += 1; print("! prop on road ", o.k, o.lp)
				var h = solid.hit(r)
				if h != null: bad += 1; print("! ", o.k, " overlaps ", h, " ", o.lp)
				solid.add(r, o.k)
		for bi in s.buildings.size():
			var path: PackedVector2Array = w.route(s, s.c, bi)
			if path.size() < 3: bad += 1; print("! no route in ", s.name, " to ", s.buildings[bi].type)
	var mxg := 0.0
	for r in w.roads:
		var L := 0.0
		var g := 0.0
		for i in r.pts.size() - 1:
			var l: float = r.pts[i].distance_to(r.pts[i + 1]); L += l
			g = maxf(g, absf(r.hs[i + 1] - r.hs[i]) / l)
		if g > 0.35: bad += 1; print("! road too steep: kind ", r.kind, " length ", int(L), " grade ", snappedf(g, 0.01))
		mxg = maxf(mxg, g)
		for i in r.pts.size():
			for s in w.sites:
				var q: Vector2 = (r.pts[i] - s.c).abs() - s.half
				if q.x < -3 and q.y < -3: bad += 1; print("! road kind ", r.kind, " runs through ", s.name, " at ", r.pts[i]); break
	print("max grade ", mxg)
	for i in [0, 1, 2, 3]:
		pass
	for c in w.checkpoints: print("checkpoint ", c.pos, " with ", c.b)
	var t := Time.get_ticks_usec()
	for i in 4225: w.sample(Vector2(700 + i % 65 * 2, i / 65 * 2))
	print("65x65 samples ms ", (Time.get_ticks_usec() - t) / 1000.0)
	print("PROBLEMS: ", bad)
	quit(1 if bad else 0)
