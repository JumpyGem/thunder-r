extends SceneTree
## Studio pictures of the bodies: godot -s tests/people.gd -- outdir
func _init() -> void:
	await process_frame
	root.size = Vector2i(1600, 800)
	var a := OS.get_cmdline_user_args(); var PS = load("res://scripts/person.gd"); var SC = load("res://scripts/scenery.gd")
	var S = SC.new(); root.add_child(S); S.set_sky(10.0, 0, 30.0, false); S.set_process(false)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("7a8076"); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 32; root.add_child(cam); cam.make_current()
	for shot in ["gear", "moves"]:
		var ps := []
		for i in 10:
			var p = PS.new(); root.add_child(p)
			var f: int = i % 5 if shot == "gear" else 0
			p.setup("x%d" % i, f, (1 if i < 5 else 4) if shot == "gear" else 1, 0, "")
			p.place(Vector3((i % 5 - 2) * 1.25, 0, -1.3 if i > 4 else 0.0), PI + 0.35 if shot == "gear" else PI / 2 + 0.5); p.set_process(false); p.anim = [0, 1, 2, 3, 5, 7, 8, 9, 10, 4][i] if shot == "moves" else 0
			p.position.x += 0.5 if i > 4 else 0.0; ps.append(p)
		for q in 40: for i in ps.size(): ps[i].pose(1.0 / 60, [0, 1.4, 5.0, 0, 0, 0, 0, 0, 0, 0][i] / 60.0 if shot == "moves" else 0.0)
		cam.position = Vector3(0, 1.5, 7.2); cam.look_at(Vector3(0, 0.95, 0))
		for i in 4: await process_frame
		root.get_texture().get_image().save_png("%s/ppl_%s.png" % [a[0], shot])
		for p in ps: p.free()
	quit()
