extends SceneTree
## Pictures of roads. SHOT=x,z,height,back,yaw(deg),name;...
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://rs%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	root.disable_3d = true; G.host_world(false); G.s.auto = false; G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	for e in OS.get_environment("SHOT").split(";"):
		var a := e.split(","); var p := Vector2(float(a[0]), float(a[1]))
		P.teleport(W.at(p, 2.0)); G.m().pos = P.global_position; P.set_physics_process(false)
		for i in 900:
			M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
			if i > 420 and M.terrain.pending.is_empty(): break
		M.hud.visible = false; P.set_process(false)
		var c := Camera3D.new(); c.far = 3000; M.add_child(c); var y := deg_to_rad(float(a[4])); var f := Vector3(-sin(y), 0, -cos(y))
		c.global_position = W.at(p, float(a[2])) - f * float(a[3]); c.look_at(W.at(p, 0)); c.make_current()
		root.disable_3d = false; for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/s/road_%s.png" % a[5]); root.disable_3d = true; print("saved ", a[5]); c.queue_free()
	quit()
