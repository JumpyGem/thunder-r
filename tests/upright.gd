extends SceneTree
## Every vehicle model, parked: is it the right way up?
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); root.disable_3d = true; G.save_path = "user://up%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); G.s.auto = false
	var D = load("res://scripts/data.gd"); var P = M.player; for i in 600: await process_frame; if P.placed: break
	var bad := 0; var tot := 0
	for m in D.VEHICLES:
		for yw in [0.0, 1.2, PI]:
			var at: Vector3 = G.s.vehicles.values()[0].pos + Vector3(0, 0.3, 0); at = Vector3(-396, 30.1, -60)
			var id := "z%d" % tot; M._put_vehicle(id, at, Quaternion(Vector3.UP, yw), m, 0.0); tot += 1
			for i in 20: await physics_frame; M._put_vehicle(id, at, Quaternion(Vector3.UP, yw), m, 0.0)
			var n = M.vehicles[id]; var ft: Array = n.feet; if n.stance(at, yw)[1].y < 0.9 or ft[0].y >= ft[2].y or ft[0].x >= ft[1].x or n.basis.y.y < 0.9 or absf(wrapf(n._yaw() - yw, -PI, PI)) > 0.1: bad += 1; print("BAD ", m, " yaw ", yw, " up ", n.basis.y, " feet ", n.feet)
			n.queue_free(); M.vehicles.erase(id); await process_frame
	print("UPRIGHT checked ", tot, " wrong ", bad); quit()
