extends SceneTree
## Nothing solid may stand on the runway, taxiways or aprons of any base, or within wing reach of the taxi line.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://air%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; var bad := 0
	while not P.placed: await process_frame
	P.set_physics_process(false); P.set_process(false); M.scenery.hurry = true
	for f in range(int(OS.get_environment("FROM")), 8 if OS.get_environment("FROM") != "" else 5):
		var s: Dictionary = W.base_of(f)
		var c: Vector2 = s.c + W.in_base(f, "air", Vector2(0, -300))
		P.global_position = Vector3(c.x, s.h + 20, c.y); M.terrain.focus = P.global_position; M.scenery.focus = P.global_position
		for i in 2500:
			M.terrain.focus = P.global_position; M.scenery.focus = P.global_position
			await process_frame
			if M.scenery.live.has(s.idx) and i > 40: break
		await physics_frame; await physics_frame
		var sp = M.get_world_3d().direct_space_state; var seen := {}
		var areas: Array = W.AIR.duplicate() if f == 7 else W.air_rects(f).duplicate(); areas.append(Rect2(-480, -293, 960, 26))
		for r in areas:
			var x: float = r.position.x + 1
			while x < r.end.x:
				var y: float = r.position.y + 1
				while y < r.end.y:
					var w: Vector2 = s.c + W.in_base(f, "air", Vector2(x, y))
					var q := PhysicsRayQueryParameters3D.create(Vector3(w.x, s.h + 9, w.y), Vector3(w.x, s.h - 1, w.y), 1)
					var h = sp.intersect_ray(q)
					if h and h.position.y > s.h + 0.35: var k := Vector2i(int(x / 12), int(y / 12)); if not seen.has(k): seen[k] = "%s +%.1f m" % [Vector2(x, y).round(), h.position.y - s.h]
					y += 1.5
				x += 1.5
		print("%s base (loaded %s): %d obstacles %s" % [s.name, M.scenery.live.has(s.idx), seen.size(), seen.values().slice(0, 12)]); bad += seen.size()
	print("FAILS: ", bad); quit()
