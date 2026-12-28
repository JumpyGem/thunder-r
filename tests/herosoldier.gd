extends SceneTree
## Pictures of soldiers standing in the real game. godot -s tests/herosoldier.gd -- outfolder
func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]; var G = root.get_node("G"); G.save_path = "user://hero%d.save" % OS.get_process_id(); root.size = Vector2i(1600, 900); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true; G.host_world(false); G.s.hour = 9.0; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	P.teleport(Vector3(-900, 0, 860)); for i in 1500: await physics_frame; if P.placed: break
	root.disable_3d = false; Engine.max_fps = 60; M.hud.visible = false; load("res://scripts/look.gd").quality = 2; load("res://scripts/look.gd").apply(root, M.scenery)
	var at: Vector3 = P.global_position; at.y = root.get_node("W").height(Vector2(at.x, at.z)); var ps := []; var sun: Vector3 = M.scenery.sun.global_basis.z; var fw: Vector3 = Vector3(sun.x, 0, sun.z).normalized().rotated(Vector3.UP, 0.7); var side: Vector3 = fw.cross(Vector3.UP)
	for e in [[0.0, 0.0, {"hat": "none", "style": "fade", "beard": "stubble", "gear": ["vest", "belt", "gloves", "holster"], "build": "athletic", "body": "man", "skin": "a9714b", "hair": "17130f"}, 0], [1.5, -1.6, {"hat": "none", "style": "longcurly", "gear": ["belt"], "body": "woman", "build": "slim", "skin": "e2b08c", "hair": "5a3a20"}, 0], [-1.7, -2.4, {"body": "man", "build": "heavy", "hat": "helmet", "beard": "full", "style": "short"}, 3], [-2.9, -4.2, {"body": "woman", "hat": "beret", "style": "bun", "gear": ["belt", "holster"]}, 9], [2.8, -4.4, {"body": "man", "hat": "cap", "style": "dreads", "gear": []}, 1]]:
		var p = load("res://scripts/person.gd").new(); M.add_child(p); p.setup("s%d" % ps.size(), 0, 0, 0, "", e[2]); var q: Vector3 = at + fw * (-6.0 + e[1]) + side * e[0]; q.y = root.get_node("W").height(Vector2(q.x, q.z))
		p.place(q, atan2(-fw.x, -fw.z) + [0.35, -0.2, 0.7, 0.3, -0.5][ps.size()]); p.anim = e[3]; ps.append(p)
	var cam := Camera3D.new(); M.add_child(cam); cam.fov = 32; var v: Vector3 = ps[0].global_position
	P.set_process(false); P.set_physics_process(false)
	for shot in [["group", 5.0, 1.45, 1.05, 32.0], ["close", 1.75, 1.62, 1.5, 30.0]]:
		cam.fov = shot[4]; cam.global_position = v + fw * shot[1] + Vector3(0, shot[2], 0); cam.look_at(v + Vector3(0, shot[3], 0)); cam.make_current()
		for i in 90: await process_frame; cam.make_current()
		root.get_texture().get_image().save_jpg("%s/hero_%s.jpg" % [out, shot[0]], 0.94); print("shot ", shot[0], " y ", v.y)
	DirAccess.remove_absolute(G.save_path); quit()
