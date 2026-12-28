extends SceneTree
## Pictures of the air station and the airport.
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://fs%d.save" % OS.get_process_id()
	change_scene_to_file("res://main.tscn"); for i in 4: await process_frame
	var M = current_scene; G.host_world(false); var P = M.player
	for i in 900: await process_frame; if P.placed: break
	M.hud.visible = false; G.s.hour = 10.0; G.s.weather = 0; P.set_physics_process(false); P.set_process(false); M.scenery.hurry = true
	var f := int(OS.get_environment("F")); var s: Dictionary = W.base_of(f)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 62; cam.far = 6000
	var at := func(x: float, y: float, up: float) -> Vector3: var p: Vector2 = s.c + W.in_base(f, "air", Vector2(x, y)); return Vector3(p.x, s.h + up, p.y)
	M.tower.next[f] = 9999.0; var id: String = M.tower.visit(f)
	var views: Array = {5: [["over", 640, -520, 170, 120, -120, 0], ["line", 285, -292, 7, 375, -225, 2], ["street", -60, -84, 5, 90, -78, 3], ["hang", -145, -262, 3, -190, -226, 2.5]],
		7: [["over", -330, -420, 110, 20, -160, 0], ["apron", -122, -248, 6, -175, -200, 3], ["front", -95, -80, 11, -5, -150, 3], ["inside", 24, -161, 2.4, -20, -172, 1.0]]}[f]
	var pic := 0
	for v in views:
		if OS.has_environment("ONLY") and not v[0] in OS.get_environment("ONLY"): continue
		var p: Vector3 = at.call(v[1], v[2], v[3]); P.global_position = p; M.terrain.focus = p; M.scenery.focus = p; cam.global_position = p; cam.look_at(at.call(v[4], v[5], v[6])); cam.make_current()
		G.m().pos = at.call(0, -260, 1)
		for i in 45: G.s.hour = 10.0; P.global_position = p; cam.make_current(); await process_frame
		if M.tower.vis.has(id): var x = M.tower.vis[id]; x.r.p = 5; x.stay = 999.0; x.pos = x.r.c[0].sample_baked(0.0); x.rot = Quaternion(Vector3.UP, atan2(-(x.r.c[0].sample_baked(3.0) - x.pos).x, -(x.r.c[0].sample_baked(3.0) - x.pos).z))
		for i in 8: cam.make_current(); await process_frame
		root.get_texture().get_image().save_png("/tmp/s/fs%d_%s.png" % [f, v[0]]); print("pic ", v[0], "  draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); pic += 1
	quit()
