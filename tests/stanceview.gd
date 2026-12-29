extends SceneTree
## Pictures through the player's own eyes: standing, leaning left and right, crouched, lying down, and aiming while lying down.
## godot -s tests/stanceview.gd -- outfile
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://gv%d.save" % OS.get_process_id()
	root.size = Vector2i(960, 540); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true
	G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	var c = W.sites[15]; P.teleport(Vector3(c.c.x + c.half.x * 0.6, 0, c.c.y + c.half.y + 40.0)); for i in 1500: await physics_frame; if P.placed: break
	root.disable_3d = false; Engine.max_fps = 60; M.hud.visible = false
	P.equip("M4A1"); P.pitch = -0.03; P.yaw = 0.6; for i in 40: await process_frame
	var out := Image.create(960 * 3, 540 * 2, false, Image.FORMAT_RGB8); var k := 0
	for v in [["", false, false, false], ["left", false, false, false], ["right", false, false, false], ["", true, false, false], ["", false, true, false], ["", false, true, true]]:
		if v[0] != "": key(true); Input.action_press(v[0])
		P.crouch = v[1]; P.prone = v[2]
		if v[3]: Input.action_press("aim")
		for i in 60: await process_frame
		print("%s crouch %s prone %s aim %s eye %.2f peek %.2f roll %.2f" % [v[0], P.crouch, P.prone, v[3], P.cam.position.y, P.peek, P.cam.rotation.z])
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i((k % 3) * 960, (k / 3) * 540)); k += 1
		if v[0] != "": Input.action_release(v[0]); key(false)
		Input.action_release("aim")
	out.save_jpg(a[0], 0.9); DirAccess.remove_absolute(G.save_path); quit()

func key(on: bool) -> void:
	var e := InputEventKey.new(); e.keycode = KEY_ALT; e.physical_keycode = KEY_ALT; e.pressed = on; Input.parse_input_event(e)
