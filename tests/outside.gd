extends SceneTree
## Each vehicle with people on it, from the front, the side, behind and the driving seat. godot -s tests/outside.gd -- outfolder model...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://outside%d.save" % OS.get_process_id(); root.size = Vector2i(1200, 800); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); G.s.hour = float(OS.get_environment("HOUR")) if OS.has_environment("HOUR") else 9.0; G.s.weather = int(OS.get_environment("SKY")); var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	var want := Vector2(-900, 860); var best := INF; var at := Vector2.ZERO; var dir := Vector2.UP
	for r in W.roads:
		if r.kind == 2: continue
		for i in range(3, r.pts.size() - 3): var d: float = r.pts[i].distance_to(want); if d < best: best = d; at = r.pts[i]; dir = (r.pts[i + 1] - r.pts[i - 1]).normalized()
	P.teleport(Vector3(at.x + 12, 0, at.y + 12)); for i in 1500: await physics_frame; if P.placed: break
	root.disable_3d = false; Engine.max_fps = 60; M.hud.visible = false; load("res://scripts/look.gd").quality = 2; load("res://scripts/look.gd").apply(root, M.scenery); P.set_process(false); P.set_physics_process(false)
	var cam := Camera3D.new(); M.add_child(cam); cam.near = 0.03; var V = load("res://scripts/vehicle.gd"); var D = load("res://scripts/data.gd"); var PP = load("res://scripts/person.gd")
	var sun: Vector3 = M.scenery.sun.global_basis.z; if dir.dot(Vector2(sun.x, sun.z)) < 0: dir = -dir # the sun shines on its face
	for m in a.slice(1):
		var c = V.new(); M.add_child(c); c.setup({"id": "show", "model": m, "fac": 0, "pos": Vector3(at.x, W.height(at), at.y), "yaw": atan2(-dir.x, -dir.y)}); var ps := []; if OS.has_environment("MUCK"): c.muck = float(OS.get_environment("MUCK"))
		if OS.has_environment("HURT"): c._dents(float(OS.get_environment("HURT")))
		for s in mini(2, c.spec.seats): var p = PP.new(); M.add_child(p); p.setup("s%d" % s, 0, 0, 0, "", {"hat": "none", "style": ["fade", "long curly"][s], "body": ["man", "woman"][s], "gear": ["belt", "gloves"], "skin": ["a9714b", "8a5a3c"][s]}); p.ride = c; p.in_vehicle = "show"; p.ride_seat = s; p.anim = PP.DRIVE if s == 0 else PP.SIT; p.low = clampf((1.75 - c.eye(s).y) / 0.35, 0.0, 1.0); c.riders[s] = "s%d" % s; ps.append(p)
		var L: float = c.spec.size.z
		for i in 70: await process_frame; cam.make_current(); cam.global_position = c.global_position + Vector3(4, 2, 4); cam.look_at(c.global_position)
		cam.fov = 40.0; var k := 0; var r := maxf(L * 1.15, 2.9)
		for v in [Vector3(-0.75, 0.36, -1.0), Vector3(1.0, 0.30, 0.02), Vector3(0.8, 0.45, 1.0)]: # from the front, the side and behind
			for i in 12: await process_frame; cam.global_position = c.global_transform * (v * r + Vector3(0, 0.5, 0)); cam.look_at(c.global_position + Vector3(0, c.spec.size.y * 0.5, 0)); cam.make_current()
			root.get_texture().get_image().save_jpg("%s/out_%s_%d.jpg" % [out, m.replace(" ", "_"), k], 0.9); k += 1
		ps[0].parts.head.visible = false; cam.fov = 78.0
		for i in 12: await process_frame; cam.global_transform = c.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.35), c.eye(0)); cam.make_current()
		root.get_texture().get_image().save_jpg("%s/out_%s_3.jpg" % [out, m.replace(" ", "_")], 0.9)
		print("shot ", m); for p in ps: p.queue_free()
		c.queue_free(); await process_frame
	DirAccess.remove_absolute(G.save_path); quit()
