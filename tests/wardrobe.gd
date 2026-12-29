extends SceneTree
## Opens the character editor from the real main menu and pictures its pages. godot -s tests/wardrobe.gd -- outfolder
func press(n: Node, t: String) -> bool:
	for b in n.find_children("*", "Button", true, false): if b.text == t and b.is_visible_in_tree(): b.pressed.emit(); return true
	print("NO BUTTON ", t); return false
func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]; root.size = Vector2i(1600, 900); change_scene_to_file("res://main.tscn"); for i in 20: await process_frame
	var hud = current_scene.hud; root.get_texture().get_image().save_jpg(out + "/ed_menu.jpg", 0.9); press(hud.root, "My character"); await process_frame
	var w = hud.root.get_child(hud.root.get_child_count() - 1)
	for t in ["Body", "Face", "Hair", "Gear"]:
		press(w, t)
		if t == "Hair": press(w, "Long and curly")
		if t == "Gear": press(w, "Cap")
		for i in 90: await process_frame
		root.get_texture().get_image().save_jpg(out + "/ed_%s.jpg" % t, 0.92)
	press(w, "Save"); for i in 5: await process_frame
	var c := ConfigFile.new(); c.load("user://settings.cfg"); print("in the settings file: ", c.get_value("me", "look", {}).get("style"), " ", c.get_value("me", "look", {}).get("hat"))
	print("saved style ", load("res://scripts/prefs.gd").mine.get("style"), ", editor closed ", not is_instance_valid(w)); quit()
