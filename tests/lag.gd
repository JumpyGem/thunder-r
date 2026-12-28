extends SceneTree
## Travels across the world at speed and records how long each kind of loading work holds up a frame.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://lag%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	while not P.placed: await process_frame
	M.set_process(false); P.set_physics_process(false); P.set_process(false); M.terrain.set_process(false); M.scenery.set_process(false)
	var a: Vector2 = W.sites[0].c + Vector2(2600, 0); var b: Vector2 = W.sites[0].c
	var rec := {"tick": [], "finish": [], "site": [], "pump": [], "road": []}
	var one := func(k: String, f: Callable) -> void:
		var t := Time.get_ticks_usec(); f.call(); rec[k].append((Time.get_ticks_usec() - t) / 1000.0)
	for i in 700:
		var p := a.lerp(b - (a - b), i / 700.0)
		var f: Vector3 = W.at(p, 60)
		M.terrain.focus = f; M.scenery.focus = f; P.global_position = f
		if i % 3 == 0: one.call("tick", M.terrain._update)
		one.call("finish", M.terrain.drain.bind(3000))
		if i % 15 == 0: one.call("site", M.scenery._stream)
		one.call("pump", M.scenery.pump.bind(2500))
		await process_frame
	for k in rec:
		var l: Array = rec[k]; if l.is_empty(): continue
		l.sort(); print("%s: n %d median %.1f p99 %.1f worst %.1f, over 8 ms: %d" % [k, l.size(), l[l.size() / 2], l[int(l.size() * 0.99)], l[-1], l.filter(func(x): return x > 8).size()])
	print("still to build: ", M.scenery.making.keys(), " sites up ", M.scenery.live.keys()); quit()
