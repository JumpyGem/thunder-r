extends SceneTree
## Showroom pictures: godot -s tests/cars.gd -- outdir model...
func _init() -> void:
	await process_frame
	root.size = Vector2i(960, 540)
	var a := OS.get_cmdline_user_args()
	var S = load("res://scripts/scenery.gd").new(); root.add_child(S)
	S.set_sky(10.0, 0, 30.0, false); S.set_process(false)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("5a5f60"); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 40; root.add_child(cam); cam.make_current()
	var V = load("res://scripts/vehicle.gd")
	for m in a.slice(1):
		var n := Node3D.new(); root.add_child(n)
		var t := Time.get_ticks_msec()
		var parts = V._build(m, 0)
		t = Time.get_ticks_msec() - t
		var tris := 0
		for k in parts:
			var mi := MeshInstance3D.new(); mi.mesh = parts[k][0]; mi.position = parts[k][1]; n.add_child(mi); tris += mi.mesh.get_faces().size() / 3
		print(m, " tris ", tris, " build ms ", t)
		for v in [["f", Vector3(-3.9, 1.7, -5.2)], ["b", Vector3(4.0, 1.9, 5.0)], ["s", Vector3(-7.0, 1.0, 0)]]:
			cam.position = v[1]; cam.look_at(Vector3(0, 0.55, 0))
			for i in 3: await process_frame
			root.get_texture().get_image().save_png("%s/car_%s_%s.png" % [a[0], m, v[0]])
		if "eye" in OS.get_environment("EYE"):
			var c = load("res://scripts/vehicle.gd").new(); c.spec = load("res://scripts/data.gd").VEHICLES[m]; c.kind = "car"; c.model = m
			cam.position = c.eye(0); cam.rotation = Vector3.ZERO; cam.fov = 78; cam.near = 0.05
			for k in n.get_children(): if k.mesh.get_surface_count() == 1 and k.mesh.surface_get_material(0) == load("res://scripts/carsmith.gd").mat("glass"): k.visible = false
			for i in 3: await process_frame
			root.get_texture().get_image().save_png("%s/car_%s_e.png" % [a[0], m]); cam.fov = 40; c.free()
		n.free()
	quit()
