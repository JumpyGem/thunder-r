extends SceneTree
func _init() -> void:
	await process_frame
	var B = load("res://scripts/buildings.gd")
	var total := 0
	for t in B.SIZE:
		var k = B.get_kit(t, 0, 0)
		var bad: Array = k.check()
		if t in ["shopflat", "flats", "townhouse", "estate"]:
			for v in range(1, 5):
				for b in B.get_kit(t, 1, v).check(): bad.append("v%d %s" % [v, b])
		total += bad.size()
		print("%-11s furniture=%-3d tris=%-5d %s" % [t, k.furn_log.size(), (k.I.size() + k.indoor.I.size()) / 3, "OK" if bad.is_empty() else ""])
		for b in bad: print("    ! ", b)
	# winding: convex shapes must face outward
	var q = load("res://scripts/kit.gd").new()
	q.box(Vector3.ZERO, Vector3.ONE, Color.RED); q.cyl(Vector3.ZERO, 1, 1, Color.RED)
	var flip := 0
	for i in q.V.size(): if q.N[i].dot(q.V[i]) < -0.001: flip += 1
	print("inward normals: ", flip)
	print("PROBLEMS: ", total)
	quit(1 if total + flip > 0 else 0)
