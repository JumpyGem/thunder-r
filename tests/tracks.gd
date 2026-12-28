extends SceneTree
func rep(n: String, pts: PackedVector2Array) -> void:
	var L := 0.0; var worst := 0.0; var seen := {}; var dup := 0; var sharp := 0
	for i in range(1, pts.size()):
		L += pts[i].distance_to(pts[i - 1]); var k := Vector2i((pts[i] / 1.0).round()); if seen.has(k): dup += 1
		seen[k] = 1
		if i > 1:
			var a := absf((pts[i] - pts[i - 1]).angle_to(pts[i - 1] - pts[i - 2])); worst = maxf(worst, a); if a > 0.9: sharp += 1
	print("%s: %.0f m, %d pts, repeated %d, worst corner %.1f, sharp %d" % [n, L, pts.size(), dup, worst, sharp])
func _init() -> void:
	await process_frame
	var W = root.get_node("W")
	for i in 3: await process_frame
	print("mansion ", W.sites[15].c, " base ", W.sites[0].c)
	for s in W.sites:
		if s.type != "town": continue
		for r in [Vector2(0.8, 0.8), Vector2(0.55, 0.55), Vector2(0.9, 0.5)]:
			var a := []; for d in [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)]: a.append(s.c + d * s.half * r)
			var p := PackedVector2Array()
			for k in 4:
				var w: PackedVector2Array = W.path(a[k], a[(k + 1) % 4]); if p.size() > 0: w = w.slice(1)
				p.append_array(w)
			rep("%s %s %s loop %s" % [s.idx, s.name, s.c, r], p)
	var ts: Array = W.sites.filter(func(s): return s.type == "town")
	for t in ts: rep("mansion to " + t.name, W.path(W.sites[15].c + W.sites[15].gates[0], t.c))
	for r in W.roads.size(): print(r, " kind ", W.roads[r].kind, " loop ", W.roads[r].loop, " n ", W.roads[r].pts.size(), " ", W.roads[r].pts[0].round(), " ", W.roads[r].pts[-1].round())
	quit()
