extends SceneTree
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); for i in 3: await process_frame
	var dr
	for r in W.roads: if r.pts[-1].distance_to(Vector2(-900, 790)) < 3: dr = r
	for i in range(0, dr.pts.size(), 4): 
		var p: Vector2 = dr.pts[i]; var o := ""
		for z in [-190, -165, -140, 140, 165, 190]: 
			var q := p + Vector2(0, z); var lo := INF; var hi := -INF
			for a in [-80, 0, 80]: for b in [-55, 0, 55]: var h: float = W.raw(q + Vector2(a, b)); lo = minf(lo, h); hi = maxf(hi, h)
			o += "  %+d: %.0f (%.0f-%.0f)" % [z, W.raw(q), lo, hi]
		print(p.round(), " road ", snappedf(dr.hs[i], 0.1), o)
	quit()
