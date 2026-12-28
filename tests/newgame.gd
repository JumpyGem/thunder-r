extends SceneTree
## Presses New game twice and checks that the old world is kept and a fresh one starts.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func find(n: Node, t: String) -> Button:
	if n is Button and n.text.begins_with(t): return n
	for c in n.get_children(): var r := find(c, t); if r: return r
	return null
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); DirAccess.make_dir_absolute("user://ng"); G.save_path = "user://ng/world.save"
	for f in DirAccess.get_files_at("user://ng"): DirAccess.remove_absolute("user://ng/" + f)
	G.s = G.new_world(); G.s.members.host.money = 77; G.is_host = true; G.save(); G.save(); G.s = {}
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	var b := find(M, "New game"); check(b != null, "button is on the menu")
	b.pressed.emit(); check(FileAccess.file_exists(G.save_path) and b.text.begins_with("Start over"), "first click only asks")
	b.pressed.emit(); var l := DirAccess.get_files_at("user://ng"); check(not G.has_save() and l.size() == 2, "second click sets the old world aside: %s" % [l])
	G.host_world(false); check(G.m().money == 2500000 and G.s.day == 1, "a fresh world starts")
	for i in 5: await process_frame
	print("FAILS: ", bad); quit()
