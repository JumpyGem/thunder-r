extends SceneTree
## Quits from a real world with guard posts in sight. Look for "leaked at exit" of a Mesh or Instance: a node kept in a static var.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://cw%d.save" % OS.get_process_id()
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; G.host_world(false); var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	var s = W.base_of(G.m().fac); var g: Vector2 = s.c + s.gates[1] * 1.03; P.teleport(Vector3(g.x, 0.5, g.y))
	for i in 900: await physics_frame; if P.placed: break
	for i in 200: await process_frame
	var o := 0; for n in root.find_children("hull", "MeshInstance3D", true, false): o += 1
	print("posts here ", o); G.close(); quit()
