extends SceneTree
## Opens a world, asks for every car and aircraft at once, and closes a moment later: nothing may still be loading by then. godot -s tests/closing.gd -- frames
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var G = root.get_node("G"); G.save_path = "user://closing%d.save" % OS.get_process_id(); change_scene_to_file("res://main.tscn")
	await process_frame; await process_frame
	var M = current_scene; G.host_world(false)
	for i in 1500: await physics_frame; if M.player and M.player.placed: break
	var V = load("res://scripts/vehicle.gd"); V.prepare(load("res://scripts/data.gd").VEHICLES.keys())
	for i in int(a[0]) if a.size() else 1: await process_frame
	DirAccess.remove_absolute(G.save_path); print("  ok   closing"); quit()
