extends SceneTree
## Saving in the middle of a race and opening that save again.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); G.save_path = "user://fsv%d.save" % OS.get_process_id(); root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false)
	for i in 900: await process_frame; if M.player.placed: break
	var home: Vector3 = M.player.global_position; var n: int = G.s.vehicles.size(); G.act("fun_start", {"k": "race", "tr": 0, "lv": 0, "car": "Hopper"})
	for i in 3000: await physics_frame; if M.fun.ev.get("st", "") == "go": break
	for i in 30: await physics_frame
	G.save(); var s: Dictionary = G._load()
	print("ok   " if s.vehicles.size() == n and s.members.host.pos.distance_to(home) < 2 and not s.members.host.has("evb") else "FAIL ", "saved mid-race: vehicles %d of %d, %.1f m from home" % [s.vehicles.size(), n, s.members.host.pos.distance_to(home)]); quit()
