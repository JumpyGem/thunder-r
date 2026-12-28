extends SceneTree
## Fighters hold short while a player's plane is on the runway, and go once it has left.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://rw%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; G.s.hour = 10.0; G.last_hour = 10; var R = M.ai.roster
	Engine.physics_ticks_per_second = 20
	for i in 200: await process_frame
	var o; for x in G.s.ops.values(): if x.kind == "jets" and x.fac == 0: o = x
	var L = R.live[o.id]
	for i in L.bots.size(): var b = M.ai.bots[L.bots[i]]; R._there(b, b.opat, W.sites[0])
	o.left = 0.0
	for i in 40: await process_frame
	var c = G.s.vehicles.values().filter(func(v): return v.model == "Cargo plane" and v.fac == 0)[0]
	var r: Vector2 = W.sites[0].c + W.in_base(0, "air", Vector2(-300, -330))
	P.set_physics_process(false); M.seats[G.me] = [c.id, 0]
	for i in 20 * 110: P.global_position = Vector3(r.x, W.sites[0].h + 1, r.y); await process_frame
	var run = L.runs[L.bots[0]]
	var held: bool = run.p == 0 and run.v < 0.1
	print("ok   " if held else "FAIL ", "fighter waits at the hold line, phase ", run.p, " speed ", run.v)
	M.seats.erase(G.me); P.global_position.z += 400.0
	for i in 20 * 40: await process_frame
	print("ok   " if run.p >= 1 else "FAIL ", "then takes off, phase ", run.p, " speed ", int(run.v)); quit()
