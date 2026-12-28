extends SceneTree
## Cars change gear as they speed up and slow down, and the sports cars play their V10.
## MODEL drives just one car. With --write-movie that also records what the game really sounds like.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://gears%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); root.disable_3d = true; await process_frame
	G.host_world(false); G.s.auto = false; G.s.weather = 0; G.s.wt = 99.0; var P = M.player; var solo := OS.get_environment("MODEL")
	var c = W.sites[0].c; var at := func(x): var q: Vector2 = c + W.in_base(0, "air", Vector2(x, -330)); return Vector3(q.x, W.sites[0].h + 0.2, q.y)
	P.teleport(at.call(-400.0)); G.m().pos = P.global_position
	for i in 900: await process_frame; if P.placed: break
	M.ai.set_process(false); P.set_physics_process(false); P.set_process(false); var d: Vector3 = (at.call(400.0) - at.call(-400.0)).normalized()
	for n in ["World", "Sirens"]: if solo != "" and AudioServer.get_bus_index(n) > 0: AudioServer.set_bus_mute(AudioServer.get_bus_index(n), true)
	var cam := Camera3D.new(); root.add_child(cam)
	for nm in ([solo] if solo != "" else ["Toro Furia", "Manta 427", "Zenith", "Hopper", "City bus", "Streak 1000", "Volta"]):
		var id: String = G.add_vehicle(nm, 0, "host", at.call(-380.0), 0.0); if not M.vehicles.has(id): M._make_vehicle(G.s.vehicles[id])
		var v = M.vehicles[id]; v.driven = true; var top: float = v.spec.top
		v.global_position = at.call(-380.0); v.basis = Basis(Vector3.UP, atan2(-d.x, -d.z)); v.speed = 0.0
		print("START ", Engine.get_process_frames())
		var plan := [[1.5, 0.0], [16.0, 1.0], [6.0, 0.0], [4.0, -1.0], [1.0, 0.0]]
		var most := 1; var ups := 0; var downs := 0; var hunts := 0; var last := 1; var way := 0; var drops := 0; var log := ""; var f := 0; var voices := 0; var slow := 99.0; var tm := 0.0
		for e in plan:
			for i in int(e[0] * 60):
				var th: float = e[1]
				if th < 0 and v.speed < 0.5: th = 0.0; v.speed = 0.0
				var r0: float = v.box.rev
				v.drive({"throttle": th, "steer": 0.0, "up": 0.0, "brake": false, "mx": 0.0, "my": 0.0}, 1.0 / 60, 1.0)
				if v.global_position.distance_to(at.call(-380.0)) > 500.0: v.global_position -= d * 480.0
				cam.global_position = v.global_position - d * 6.0 + Vector3.UP * 2.0; cam.look_at(v.global_position); cam.make_current()
				await physics_frame; await process_frame
				var b = v.box; f += 1; tm += 1.0 / 60
				if v.speed > top * 0.95: slow = minf(slow, tm)
				if b.g != last:
					var w := signi(b.g - last); if w > 0: ups += 1
					else: downs += 1
					if way != 0 and w != way: hunts += 1
					way = w; last = b.g; most = maxi(most, b.g); drops += 1
				var on: int = b.players.filter(func(p): return p.playing).size(); voices = maxi(voices, on)
				if f % 60 == 0: log += " %s:%d/%d" % [b.name(), int(v.speed * 2.237), int(b.rpm())]
		print("   ", nm, log, "  95%% of top speed after %.1f s" % slow)
		if v.box.n > 1: check(most == v.box.n and ups == most - 1 and downs == most - 1 and hunts == 1, "%s goes up and down through its %d gears once" % [nm, v.box.n])
		if v.box.kind != "": check(voices >= 2 and voices <= 4 and not v.engine.playing, "%s plays its V10, %d recordings at most" % [nm, voices])
		else: check(v.engine.playing and voices == 0, "%s keeps its normal engine" % nm)
		v.driven = false; await process_frame; await process_frame
		check(not v.engine.playing and v.box.players.all(func(p): return not p.playing), "%s goes quiet when you get out" % nm); v.collision_layer = 0; v.collision_mask = 0; v.visible = false
	print("FAILS: ", bad); quit()
