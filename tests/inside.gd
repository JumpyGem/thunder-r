extends SceneTree
## Looks all the way round from the driving seat of each car: ahead, left, behind, right, down and up. godot -s tests/inside.gd -- outfolder model...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://inside%d.save" % OS.get_process_id(); root.size = Vector2i(1200, 800); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame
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
		var c = V.new(); M.add_child(c); c.setup({"id": "show", "model": m, "fac": 0, "pos": Vector3(at.x, W.height(at), at.y), "yaw": atan2(-dir.x, -dir.y)}); var ps := []
		for s in mini(2, c.spec.seats): var p = PP.new(); M.add_child(p); p.setup("s%d" % s, 0, 0, 0, "", {"hat": "none", "style": ["fade", "long curly"][s], "body": ["man", "woman"][s], "gear": ["belt", "gloves"], "skin": ["a9714b", "8a5a3c"][s]}); p.ride = c; p.in_vehicle = "show"; p.ride_seat = s; p.anim = PP.DRIVE if s == 0 else PP.SIT; p.low = clampf((1.75 - c.eye(s).y) / 0.35, 0.0, 1.0); c.riders[s] = "s%d" % s; ps.append(p)
		var L: float = c.spec.size.z
		for i in 70: await process_frame; cam.make_current(); cam.global_position = c.global_position + Vector3(4, 2, 4); cam.look_at(c.global_position)
		ps[0].parts.head.visible = false; cam.fov = 78.0; var k := 0
		for v in [Vector2(-0.12, 0), Vector2(-0.12, 1.05), Vector2(-0.12, 2.1), Vector2(-0.12, PI), Vector2(-0.12, -2.1), Vector2(-0.12, -1.05), Vector2(-0.85, 0), Vector2(0.75, 0)]: # ahead, round to the left, back round by the right, down at the lap, up at the roof
			for i in 12: await process_frame; cam.global_transform = c.global_transform * Transform3D(Basis(Vector3.UP, v.y) * Basis(Vector3.RIGHT, v.x), c.eye(0)); cam.make_current()
			root.get_texture().get_image().save_jpg("%s/in_%s_%d.jpg" % [out, m.replace(" ", "_"), k], 0.9); k += 1
		print("shot ", m); for p in ps: p.queue_free()
		c.queue_free(); await process_frame
	DirAccess.remove_absolute(G.save_path); quit()
