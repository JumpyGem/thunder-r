extends SceneTree
## Paints the four seamless layers of blotches that every camouflage pattern is printed from: green, brown, light and dark. godot --headless --path . -s art/camo_out.gd
func _init() -> void:
	var N := 512; var out := Image.create(N, N, false, Image.FORMAT_RGBA8); var ly := []
	for i in 4:
		var f := FastNoiseLite.new(); f.seed = 11 + i * 7; f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; f.frequency = [.011, .014, .018, .016][i]; f.fractal_type = FastNoiseLite.FRACTAL_FBM; f.fractal_octaves = 4; f.fractal_gain = .42; f.domain_warp_enabled = true; f.domain_warp_amplitude = 22.0; f.domain_warp_frequency = .02
		var im := f.get_seamless_image(N, N, false, false, .25, true); im.convert(Image.FORMAT_L8); var h := PackedInt32Array(); h.resize(256); var d := im.get_data(); for b in d: h[b] += 1
		var sum := 0; var to := PackedFloat32Array(); to.resize(256) # level it, so that a height says what share of the cloth is below it
		for q in 256: sum += h[q]; to[q] = float(sum) / d.size()
		ly.append([d, to])
	for y in N: for x in N: var q := y * N + x; out.set_pixel(x, y, Color(ly[0][1][ly[0][0][q]], ly[1][1][ly[1][0][q]], ly[2][1][ly[2][0][q]], ly[3][1][ly[3][0][q]]))
	out.save_webp("res://assets/people/camo.webp", true, 0.92); print("CAMO saved"); quit()
