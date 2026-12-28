extends SceneTree
## An old save with a town house, a sofa inside it, a car outside and the player in bed there: all must land properly in the rebuilt town.
var bad := 0
func check(ok: bool, t: String) -> void: print(("ok    " if ok else "FAIL  ") + t); bad += int(not ok)
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://mig.save"
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	while not W.ready_done: await process_frame
	G.s = G._load(); check(G.s.v < 11, "starts as an older version")
	var old: Array = W.old_town(2); var h: Dictionary = old[9]; var me = G.s.members.host
	me.homes.append([2, 9]); me.homes.append([1, 20]); me.furn.append({"item": "Armchair", "pos": h.xf * Vector3(-2, 0, 1), "yaw": 1.0}); me.pos = h.xf * Vector3(1, 0.1, 2.0)
	var v: Dictionary = G.s.vehicles.values()[-1]; v.pos = h.xf * Vector3(8, 0.2, 0); var v2: Dictionary = G.s.vehicles.values()[-2]; v2.pos = v.pos + Vector3(1, 0, 1)
	G._new_towns()
	var t: Dictionary = W.sites[2]
	check(me.homes.size() == 3 and me.homes.any(func(e): return e[0] == 15), "homes kept: %s" % [me.homes])
	for e in me.homes: if e[0] != 15: print("   ", W.sites[e[0]].buildings[e[1]].type)
	var e2: Array = me.homes.filter(func(e): return e[0] == 2)[0]
	var l: Vector3 = W.building_xf(t, t.buildings[e2[1]]).affine_inverse() * me.furn[-1].pos
	check(l.distance_to(Vector3(-2, 0, 1)) < 0.05, "armchair in the same corner %s" % l)
	var pl: Vector3 = W.building_xf(t, t.buildings[e2[1]]).affine_inverse() * me.pos
	check(pl.distance_to(Vector3(1, 0.1, 2.0)) < 0.05, "player still indoors %s" % pl)
	for x in [v, v2]: check(W.street_gap(t, Vector2(x.pos.x, x.pos.z) - t.c) > 0 and W.open_spot(Vector2(x.pos.x, x.pos.z), 1.0), "%s parked clear at %s" % [x.model, x.pos.round()])
	check(v.pos.distance_to(v2.pos) > 4.0, "cars apart")
	print("FAILS: ", bad); quit()
