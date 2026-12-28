extends SceneTree
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); var bad := 0
	for i in W.posts.size():
		var s = W.sites[W.posts[i]]; var worst := 0.0
		for y in range(-28, 29, 7): for x in range(-34, 35, 7): worst = maxf(worst, absf(W.height(s.c + Vector2(x, y)) - s.h))
		var rt = W.path(W.base_of(s.border).c, s.c + W.turn(Vector2(0, 13), s.q)); var L := 0.0
		for j in range(1, rt.size()): L += rt[j].distance_to(rt[j - 1])
		var jn = W.joins.filter(func(j): return j.p.distance_to(s.c) < 560).size()
		var end: Vector2 = W.roads.filter(func(r): return r.pts[0].distance_to(s.c + s.gates[0]) < 1.0)[0].pts[-1] if W.roads.any(func(r): return r.pts[0].distance_to(s.c + s.gates[0]) < 1.0) else Vector2.INF
		var ok: bool = worst < 0.6 and rt.size() > 5 and jn > 0 and end != Vector2.INF
		if not ok: bad += 1
		print("ok   " if ok else "FAIL ", s.name, " at ", s.c.round(), " h ", snappedf(s.h, 0.1), " bumps ", snappedf(worst, 0.01), " road out ", snappedf(end.distance_to(s.c), 1), " drive from their base ", int(L), " joins ", jn)
	print("FAILS: ", bad); quit()
