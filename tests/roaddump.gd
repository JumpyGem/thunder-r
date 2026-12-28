extends SceneTree
## Writes every road as numbers so it can be drawn from above.
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); var o := {"sites": [], "roads": []}
	for s in W.sites: o.sites.append({"name": s.name, "type": s.type, "c": [s.c.x, s.c.y], "half": [s.half.x, s.half.y], "gates": s.gates.map(func(g): return [g.x, g.y]), "streets": s.streets.map(func(t): return [t[0].x, t[0].y, t[1].x, t[1].y, t[2], t[3] if t.size() > 3 else -1]), "b": s.buildings.map(func(b): return [b.lp.x, b.lp.y])})
	for r in W.roads: o.roads.append({"kind": r.kind, "pts": Array(r.pts).map(func(p): return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]), "hs": Array(r.hs)})
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE); f.store_string(JSON.stringify(o)); f.close(); print("dumped"); quit()
