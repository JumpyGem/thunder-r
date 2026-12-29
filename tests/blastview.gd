extends SceneTree
## Pictures of explosions and a crashed car in the real game. godot -s tests/blastview.gd -- outfolder
func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]; var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://blast%d.save" % OS.get_process_id(); root.size = Vector2i(1280, 720); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame
	var M = current_scene; G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	var want := Vector2(-900, 860); var best := INF; var at := Vector2.ZERO; var dir := Vector2.UP
	for r in W.roads:
		if r.kind == 2: continue
		for i in range(3, r.pts.size() - 3): var d: float = r.pts[i].distance_to(want); if d < best: best = d; at = r.pts[i]; dir = (r.pts[i + 1] - r.pts[i - 1]).normalized()
	P.teleport(Vector3(at.x + 12, 0, at.y + 12)); for i in 1500: await physics_frame; if P.placed: break
	load("res://scripts/look.gd").quality = 2; load("res://scripts/look.gd").apply(root, M.scenery); M.hud.visible = false; P.set_process(false); P.set_physics_process(false)
	var cam := Camera3D.new(); M.add_child(cam); var o := Vector3(at.x, W.height(at), at.y); var f := Vector3(dir.x, 0, dir.y); var side := f.cross(Vector3.UP)
	var c = load("res://scripts/vehicle.gd").new(); M.add_child(c); c.setup({"id": "show", "model": "Hopper", "fac": 0, "pos": o, "yaw": atan2(-dir.x, -dir.y)})
	cam.fov = 40; cam.global_position = o + f * 5.0 + side * 3.6 + Vector3(0, 1.6, 0); cam.look_at(o + Vector3(0, 0.6, 0)); cam.make_current(); for i in 60: await process_frame
	for h in [0.35, 0.95]:
		c.dented = 0.0; c._dents(h); for i in 10: await process_frame
		await shot(out, "dent_%d" % int(h * 100))
	c.crunch(1.0); for i in 5: await process_frame
	await shot(out, "crunch"); cam.fov = 60; cam.global_position = o + f * 20.0 + side * 9.0 + Vector3(0, 3, 0); cam.look_at(o + Vector3(0, 3, 0))
	for i in 90: await process_frame
	var t0 := Time.get_ticks_msec(); M._boom(o + Vector3(0, 1, 0), 6.0); for i in 7: M._bit(o + Vector3(0, 1, 0), i)
	for t in [70, 250, 600, 1500, 3500]:
		while Time.get_ticks_msec() - t0 < t: await process_frame
		await shot(out, "boom_%04d" % t)
	print("fps ", Engine.get_frames_per_second()); DirAccess.remove_absolute(G.save_path); quit()
func shot(out: String, n: String) -> void: await process_frame; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92)
