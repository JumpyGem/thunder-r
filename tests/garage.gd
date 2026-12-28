extends SceneTree
## Vehicles with people in them and next to them: godot -s tests/garage.gd -- outdir model...
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var a := OS.get_cmdline_user_args(); var V = load("res://scripts/vehicle.gd"); var PS = load("res://scripts/person.gd"); var DD = root.get_node("D")
	var S = load("res://scripts/scenery.gd").new(); root.add_child(S); S.set_sky(10.0, 0, 30.0, false); S.set_process(false)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(90, 90); fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("6a7068"); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 40; root.add_child(cam); cam.make_current()
	for m in a.slice(1):
		var n := Node3D.new(); root.add_child(n)
		var parts = V._build(m, 0); var c = V.new(); c.spec = DD.VEHICLES[m]; c.kind = c.spec.kind; c.model = m
		var tris := 0
		for k in parts: var mi := MeshInstance3D.new(); mi.mesh = parts[k][0]; mi.position = parts[k][1]; n.add_child(mi); tris += mi.mesh.get_faces().size() / 3
		print(m, " tris ", tris)
		var ps := []
		for i in c.spec.seats:
			if c.kind in ["jet", "tank"]: break
			var p = PS.new(); n.add_child(p); p.setup("s%d" % i, 0, 1 if i else 3, 0 if c.spec.has("mil") else 1, ""); p.place(c.seat_pos(i), 0); p.anim = 8 if i == 0 else 7; p.low = clampf((1.75 - c.eye(i).y) / 0.35, 0.0, 1.0) if c.kind == "car" else 0.0; ps.append(p)
		for x in [-1, 1]: var p = PS.new(); n.add_child(p); p.setup("o%d" % x, 0, 1, 0, ""); p.place(Vector3(x * (c.spec.size.x / 2 + (1.2 if c.spec.size.x < 5 else -2.0)), 0, 1.0 if c.kind != "heli" else 2.2), PI * 0.6 * x); ps.append(p)
		for p in ps: p.set_process(false); for q in 40: p.pose(1.0 / 60, 0.0)
		var L: float = maxf(c.spec.size.z, c.spec.size.x)
		for v in [["f", Vector3(-0.62, 0.3, -0.85)], ["s", Vector3(-1.05, 0.12, -0.08)]]:
			cam.position = v[1] * L * 1.15 + Vector3(0, 0.8, 0); cam.look_at(Vector3(0, c.spec.size.y * 0.42, 0))
			for i in 4: await process_frame
			root.get_texture().get_image().save_png("%s/gar_%s_%s.png" % [a[0], m.replace(" ", "_"), v[0]])
		c.free(); n.free()
	quit()
