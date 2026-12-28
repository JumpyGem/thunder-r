extends SceneTree
## Writes every base's roads, buildings and gear as text, for drawing plans.
func _init() -> void:
	await process_frame
	var W = root.get_node("W")
	while not W.ready_done: await process_frame
	var B = load("res://scripts/buildings.gd").SIZE
	var F = load("res://scripts/basekit.gd").F
	var o := []
	for f in 5:
		var s = W.sites[f * 3]
		var d := {"name": s.name, "half": [s.half.x, s.half.y], "st": [], "b": [], "p": []}
		for st in s.streets: d.st.append([st[0].x, st[0].y, st[1].x, st[1].y, st[2]])
		for b in s.buildings: var q := []; for v in W.ob(b.lp, B[b.type][0], B[b.type][1], Vector2(sin(b.rot), cos(b.rot))): q.append_array([v.x, v.y]); d.b.append([b.type, q])
		for b in s.props: var q := []; for v in W.ob(b.lp, F[b.k][0], F[b.k][1], Vector2(sin(b.rot), cos(b.rot))): q.append_array([v.x, v.y]); d.p.append(q)
		var a := []
		for x in [-500, 500]: var v = W.in_base(f, "air", Vector2(x, -330)); a.append_array([v.x, v.y])
		d.run = a
		o.append(d)
	FileAccess.open("/tmp/s/plans.json", FileAccess.WRITE).store_string(JSON.stringify(o))
	quit()
