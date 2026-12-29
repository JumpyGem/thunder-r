extends SceneTree
## Showroom: each machine with people sitting in it, from outside and from the driver's eyes.
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var G = root.get_node("G"); var a := OS.get_cmdline_user_args()
	var S = load("res://scripts/scenery.gd").new(); root.add_child(S); S.set_sky(10.0, 0, 30.0, false); S.set_process(false)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(90, 90); fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("5a5f60"); fl.material_override = fm; root.add_child(fl)
	var cam := Camera3D.new(); cam.near = 0.05; root.add_child(cam); cam.make_current()
	var V = load("res://scripts/vehicle.gd"); var D = load("res://scripts/data.gd"); var P = load("res://scripts/person.gd")
	for m in a.slice(1):
		var n := Node3D.new(); root.add_child(n); var t := Time.get_ticks_msec()
		var parts = V._build(m, 0); t = Time.get_ticks_msec() - t; var tris := 0; var nd := {}
		var c = V.new(); c.spec = D.VEHICLES[m]; c.kind = c.spec.kind; c.model = m
		for k in parts:
			var mi := MeshInstance3D.new(); mi.mesh = parts[k][0]; mi.position = parts[k][1]
			if k == "barrel": nd.turret.add_child(mi)
			else: n.add_child(mi)
			if k == "sw": mi.basis = Basis(Vector3.RIGHT, -0.4)
			if k == "flame": mi.visible = false
			nd[k] = mi; tris += mi.mesh.get_faces().size() / 3
		print(m, " tris ", tris, " build ms ", t)
		var z: Vector3 = c.spec.size
		if OS.get_environment("CREW") != "0":
			for s in mini(c.spec.seats, 4 if c.kind != "tank" else 2):
				var p = P.new(); n.add_child(p); p.setup("x%d" % s, 0, 1); c.parts = nd; p.ride = c; p.ride_seat = s
				p.position = c.seat_pos(s); p.set("target_pos", p.position); p.anim = P.DRIVE if s == 0 and c.kind != "tank" else P.SIT
				for i in 40: p.pose(0.05, 0.0)
				p.position = c.seat_pos(s); p.rotation = Vector3.ZERO; p.set_process(false); n.set_meta("p%d" % s, p)
		var L := maxf(z.z, z.x * 0.8)
		cam.fov = 40
		for v in [["f", Vector3(-0.85, 0.42, -1.1)], ["b", Vector3(0.95, 0.5, 1.05)], ["s", Vector3(-1.5, 0.3, -0.05)]]:
			cam.position = v[1] * L + Vector3(0, z.y * 0.4, 0); cam.look_at(Vector3(0, z.y * 0.45, 0))
			for i in 3: await process_frame
			root.get_texture().get_image().save_png("%s/mp_%s_%s.png" % [a[0], m, v[0]])
		cam.position = c.eye(0) + (Vector3(0.05, 0.1, 0.32) if c.kind in ["car", "bike"] else Vector3.ZERO); cam.rotation = Vector3(-0.55, 0, 0); cam.fov = 78
		if nd.has("glass"): nd.glass.visible = false
		if n.has_meta("p0") and c.kind in ["car", "bike"]: n.get_meta("p0").parts.head.visible = false
		for i in 3: await process_frame
		root.get_texture().get_image().save_png("%s/mp_%s_e.png" % [a[0], m]); c.free(); n.free()
	quit()
