extends SceneTree
## Shrinks the CC0 textures for the game: colour in one picture, and bumps, roughness and shade together in another.
## godot --headless --path <scene1> -s <this file> -- <texture folder> <out folder>
const ALL := ["sparse_grass", "forest_ground_04", "sand_01", "rock_face_03", "brown_mud_leaves_01", "gravel_road", "asphalt_02", "rocky_terrain_02", "plastered_wall_04", "red_brick_03", "concrete_wall_008", "roof_slates_03", "weathered_planks", "wood_floor", "rusty_corrugated_iron", "bark_brown_02"]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var jobs := []
	for i in ALL.size(): jobs.append(WorkerThreadPool.add_task(_one.bind(a[0], a[1], i)))
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	for e in [["noise", 1024, 0.012, 6, 3], ["weather", 512, 0.010, 5, 12]]:
		var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = e[2]; n.fractal_octaves = e[3]; n.seed = e[4]; n.get_seamless_image(e[1], e[1]).save_webp("%s/%s.webp" % [a[1], e[0]])
	print("done"); quit()
func _one(from: String, to: String, i: int) -> void:
	var p := "%s/%s_" % [from, ALL[i]]; var c := Image.load_from_file(p + "diff.jpg"); var n := Image.load_from_file(p + "nor.jpg"); var r := Image.load_from_file(p + "arm.jpg")
	for m in [c, n, r]: m.convert(Image.FORMAT_RGBA8); m.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	var nd := n.get_data(); var rd := r.get_data(); var o := PackedByteArray(); o.resize(nd.size())
	for q in range(0, nd.size(), 4): o[q] = nd[q]; o[q + 1] = nd[q + 1]; o[q + 2] = rd[q + 1]; o[q + 3] = rd[q]
	c.convert(Image.FORMAT_RGB8); c.save_webp("%s/%02d_c.webp" % [to, i], true, 0.86)
	Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, o).save_webp("%s/%02d_n.webp" % [to, i], true, 0.88)
