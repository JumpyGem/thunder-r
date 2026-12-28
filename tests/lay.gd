extends SceneTree
## Roads that serve the two new airfields, and hills in the way of anyone landing there.
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); var bad := 0
	for i in range(W.roads.size() - 4, W.roads.size()): var r = W.roads[i]; print("road %d kind %d from %s to %s, heights %.0f to %.0f" % [i, r.kind, r.pts[0].round(), r.pts[-1].round(), r.hs[0], r.hs[-1]])
	for f in 8:
		var s = W.base_of(f)
		for d in [1.0, -1.0]:
			var worst := INF; var at := 0.0
			for i in range(0, 60):
				var x: float = -(380.0 + i * 50.0) * d
				for o in [-15.0, 0.0, 15.0]:
					var p: Vector2 = s.c + W.in_base(f, "air", Vector2(x, -330 + o)); var gap: float = s.h + maxf(0.0, i * 50.0) * 0.056 - W.height(p)
					if i > 3 and gap < worst: worst = gap; at = i * 50.0
			print("%s field %d end %d: tightest %.0f m above ground, %.0f m out" % [W.air_name(f), f, d, worst, at])
	quit()
