extends SceneTree
## Road checks: what the drawn road and the ground do at every junction, how steep and how sharp. SHOT=n takes pictures from above.
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); var bad := 0
	print("joints ", W.joints.size(), " outside ", W.joints.filter(func(j): return j.site < 0).size())
	var gap := 0.0; var steep := 0.0; var kink := 0.0; var at := []
	for ri in W.roads.size():
		var r = W.roads[ri]
		for i in r.pts.size() - 1:
			var sd: Vector2 = (r.pts[i + 1] - r.pts[i]).normalized().orthogonal()
			if r.kind < 2: # does the ground poke through the surface anywhere across the width?
				for x in [-0.8, 0.8]:
					var hq: Vector2 = r.pts[i] + sd * r.w[i] * x; var gg: float = W.height(hq) - r.hs[i]
					if gg > 0.07 and not r.joins.any(func(j): return j.p.distance_to(hq) < 12.0): bad += 1; if at.size() < 8: at.append(["pokes", ri, hq.round(), snappedf(gg, 0.01)])
			var L: float = r.pts[i].distance_to(r.pts[i + 1]); if L < 0.3: continue
			for t in [0.0, 0.5]:
				var p: Vector2 = r.pts[i].lerp(r.pts[i + 1], t); var g: float = W.height(p) - lerpf(r.hs[i], r.hs[i + 1], t)
				if g > (0.065 if r.kind < 1 else 0.19) or g < -0.3: bad += 1; if at.size() < 8: at.append(["gap", ri, r.kind, p.round(), snappedf(g, 0.01)])
				gap = maxf(gap, absf(g))
			if r.kind < 2 and L > 4.0:
				var sl: float = absf(r.hs[i + 1] - r.hs[i]) / L; steep = maxf(steep, sl)
				if sl > 0.16: bad += 1; at.append(["steep", ri, r.pts[i].round(), snappedf(sl, 0.01)])
			if i > 0 and r.kind < 2 and i < r.pts.size() - 2:
				var k: float = absf((r.pts[i] - r.pts[i - 1]).angle_to(r.pts[i + 1] - r.pts[i])) ; if minf(L, r.pts[i].distance_to(r.pts[i - 1])) > 4.0: kink = maxf(kink, k)
	print("worst gap road/ground %.2f m, steepest %.0f%%, sharpest bend %.0f deg a step" % [gap, steep * 100, rad_to_deg(kink)]); for a in at.slice(0, 14): print("  ", a)
	var islands := {}; var nv = W.nav; var n0: int = nv.get_closest_point(Vector2(0, 0))
	for s in W.sites: if nv.get_id_path(n0, nv.get_closest_point(s.c)).is_empty(): bad += 1; print("cannot reach ", s.name)
	print("FAILS: ", bad); quit()
