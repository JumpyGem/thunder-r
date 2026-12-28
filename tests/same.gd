extends SceneTree
## Fingerprint of the land, to prove a faster version makes the same ground.
func _init() -> void:
	await process_frame
	var W = root.get_node("W"); var T = load("res://scripts/terrain.gd").new(); root.add_child(T); T.set_process(false)
	for k in [Vector3i(0, 0, 128), Vector3i(3, 3, 128), Vector3i(-3, 5, 256), Vector3i(-2, 1, 512), Vector3i(1, -1, 1024), Vector3i(0, 0, 2048)]:
		var t := Time.get_ticks_usec(); T._build(k); t = Time.get_ticks_usec() - t
		var d = T.done.pop_back(); print("same ", k, " ", d.V.to_byte_array().hex_encode().md5_text().left(8), " ", d.C.size(), " ", d.t.map(func(x): return x.size()), " sum ", snappedf(Array(d.C).reduce(func(a, c): return a + c.r + c.g * 2, 0.0), 1.0), "  ms ", t / 1000)
	quit()
