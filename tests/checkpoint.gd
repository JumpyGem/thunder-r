extends SceneTree
## The checkpoint test scene, played like a player: from the title screen, walk, shoot, go indoors, and back again. Give a folder to get pictures.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func frames(n: int) -> void: for i in n: await physics_frame
func press(a: String, n: int) -> void: Input.action_press(a); await frames(n); Input.action_release(a)
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var dir: String = a[0] if a.size() else ""; if dir != "": root.size = Vector2i(1600, 900)
	change_scene_to_file("res://main.tscn"); for i in 20: await process_frame
	var M = current_scene; var b: Array = M.hud.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("Checkpoint")); check(b.size() == 1, "the title screen has its button"); var t0 := Time.get_ticks_msec(); b[0].pressed.emit()
	for i in 3000: await process_frame; if current_scene and "ready_" in current_scene and current_scene.ready_: break
	var C = current_scene; check(C != null and "ready_" in C and C.ready_, "the scene opens, %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)); if a.size() > 1: C.set_quality(int(a[1]))
	var snap := func(n: String):
		if dir == "": return
		for i in (2 if n == "firing" else 50): await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(dir + "/" + n + ".jpg", 0.92)
	if dir != "": await frames(60); await snap.call("start"); print("fps ", C.fps_l.text)
	await frames(30); check(C.me.is_on_floor(), "stands on the ground, %.2f m" % C.me.position.y)
	var p0: Vector3 = C.me.position; C.yaw = -PI / 2; await press("fwd", 60); check(C.me.position.distance_to(p0) > 1.5, "walks %.1f m" % C.me.position.distance_to(p0))
	C.me.position = Vector3(C.ROAD, 0.2, -4.0); C.me.velocity = Vector3.ZERO; await frames(30)
	var pl: Node3D = C.plates[1].b; var to: Vector3 = pl.global_position + Vector3(0, 1.0, 0) - (C.me.position + Vector3(0, 1.66, 0)); C.yaw = atan2(-to.x, -to.z); C.pitch = asin(to.normalized().y); await frames(20)
	Input.action_press("aim"); await frames(40); check(C.scope.visible and C.cam.fov < 20, "looks through the scope"); await snap.call("scope"); await press("fire", 3); await frames(12); check(C.hits >= 1 and pl.rotation.x > 0.5, "hits the plate at 42 m and it falls"); await snap.call("scope2"); Input.action_release("aim"); await frames(40); check(not C.scope.visible and C.arms.visible, "lowers the scope")
	Input.action_press("fire"); await frames(5); await snap.call("firing"); await frames(200); Input.action_release("fire"); check(C.shots >= 30, "empties the magazine, %d shots" % C.shots); await press("reload", 3); await frames(180); check(C.ammo == 30, "reloads")
	C.me.position = Vector3(-0.05, 0.1, -6.2); C.yaw = PI; C.pitch = 0.0; C.me.velocity = Vector3.ZERO; await frames(30); await press("fwd", 200); check(C.me.position.z > -3.0, "walks up the step and in at the door, z %.2f y %.2f" % [C.me.position.z, C.me.position.y]); await snap.call("inside")
	C.me.position = Vector3(-6.0, 0.1, -13.5); C.yaw = PI; C.me.velocity = Vector3.ZERO; await frames(20); await press("fwd", 240); check(C.me.position.z < -8.0, "the car stops you, z %.2f" % C.me.position.z)
	C.me.position = Vector3(-2.6, 0.2, -9.4); C.yaw = atan2(-0.25, -2.8); C.yaw = PI; await frames(20); await snap.call("soldier")
	for i in 3: C.me.position.x = 40.0; C.me.position.z = -60.0 + i; await frames(3)
	C._pause(true); check(C.paused.visible, "the menu opens"); await snap.call("menu"); C.leave(); for i in 60: await process_frame
	check(current_scene and current_scene.scene_file_path == "res://main.tscn", "back at the title screen"); var G = root.get_node("G"); G.save_path = "user://cp%d.save" % OS.get_process_id(); check(G.main == current_scene, "and the game is ready again"); await snap.call("title")
	DirAccess.remove_absolute(G.save_path); print("FAILS: ", bad); quit()
