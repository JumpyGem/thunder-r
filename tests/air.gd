extends SceneTree
## Showroom pictures of aircraft: godot -s tests/air.gd -- outdir model...
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720); var a := OS.get_cmdline_user_args(); var S = load("res://scripts/scenery.gd").new(); root.add_child(S); S.set_sky(9.0, 0, 30.0, false); S.set_process(false)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(120, 120); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("5a5f60"); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 38; root.add_child(cam); cam.make_current(); var V = load("res://scripts/vehicle.gd"); var i := 0
	for m in a.slice(1):
		var n := Node3D.new(); root.add_child(n); var t := Time.get_ticks_msec(); var parts = V._build(m, i % 5); t = Time.get_ticks_msec() - t; i += 1; var tris := 0
		for k in parts: if k != "flame": var mi := MeshInstance3D.new(); mi.mesh = parts[k][0]; mi.position = parts[k][1]; n.add_child(mi); tris += mi.mesh.get_faces().size() / 3
		var L: float = load("res://scripts/data.gd").VEHICLES[m].size.z; print("%s tris %d build ms %d parts %s" % [m, tris, t, parts.keys()])
		for v in [["f", Vector3(-0.62, 0.24, -0.92)], ["b", Vector3(0.72, 0.42, 0.95)], ["s", Vector3(-1.25, 0.10, -0.1)], ["c", Vector3(-0.24, 0.27, -0.48)]]:
			cam.position = v[1] * L + Vector3(0, 0.6, 0); cam.look_at(Vector3(0, 1.7, 0) if v[0] != "c" else Vector3(0, 2.3, -1.6))
			for j in 3: await process_frame
			root.get_texture().get_image().save_jpg("%s/air_%s_%s.jpg" % [a[0], m.replace(" ", "_"), v[0]], 0.92)
		n.free()
	quit()
