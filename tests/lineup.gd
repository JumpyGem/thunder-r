extends SceneTree
## Group photographs: godot -s tests/lineup.gd -- outdir
func _init() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	var out: String = OS.get_cmdline_user_args()[0]
	var S = load("res://scripts/scenery.gd").new(); root.add_child(S); S.set_sky(9.5, 0, 30.0, false); S.set_process(false)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("4b5052"); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 34; root.add_child(cam); cam.make_current()
	var V = load("res://scripts/vehicle.gd"); var DD = load("res://scripts/data.gd")
	for g in [["cars", ["Pip", "Hopper RS", "Volta", "Taxi", "Regent", "Brawler 70", "Cielo Spyder", "Zenith"], 3.1], ["bikes", ["Dash 50", "Mudlark 250", "Outrider", "Streak 1000", "Trailhand quad", "Sandflea"], 1.95], ["big", ["Drover", "Ridgeback", "Parcel van", "Ice cream van", "Hauler lorry", "City bus", "Fire engine"], 4.0]]:
		var hold := Node3D.new(); root.add_child(hold); var n: int = g[1].size()
		for i in n:
			var c := Node3D.new(); hold.add_child(c); c.position = Vector3((i - (n - 1) / 2.0) * g[2], 0, DD.VEHICLES[g[1][i]].size.z / 2); c.rotation.y = -0.55 # noses in a row, turned to the camera
			var parts = V._build(g[1][i], 0)
			for k in parts: var mi := MeshInstance3D.new(); mi.mesh = parts[k][0]; mi.position = parts[k][1]; c.add_child(mi); if k == "sw": mi.basis = Basis(Vector3.RIGHT, -0.4)
		var w: float = g[2] * n
		cam.position = Vector3(0, w * 0.20, -w * 0.98); cam.look_at(Vector3(0, w * 0.035, 0))
		for i in 4: await process_frame
		root.get_texture().get_image().save_png("%s/line_%s.png" % [out, g[0]]); hold.free()
	quit()
