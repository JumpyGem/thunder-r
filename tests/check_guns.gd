extends SceneTree
func _init() -> void:
	await process_frame
	var n := 0
	var a := OS.get_environment("GUNS")
	for w in Array(a.split(",")) if a != "" else ["M4A1", "AK-47", "MP5", "M249", "M24", "M9", "Glock 17", "Sword", "SCAR-H", "P90", "M1014", "M82", "Desert Eagle"]:
		var l = load("res://scripts/gunsmith.gd").floating(w)
		n += l.size()
		for t in l: print("! floating: ", t)
	print("FLOATING PARTS: ", n); quit()
