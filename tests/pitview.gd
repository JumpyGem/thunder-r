extends SceneTree
## The view from the pilot's seat: godot -s tests/pitview.gd -- outdir model...   BARE=1 leaves the cockpit out, DOWN tilts the head.
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1280, 720); var G = root.get_node("G"); G.save_path = "user://pv%d.save" % OS.get_process_id(); G.host_world(false); G.s.hour = 9.7; var V = load("res://scripts/vehicle.gd"); var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); e.sky.sky_material = ProceduralSkyMaterial.new(); e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.ssao_enabled = true; env.environment = e; w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.9, 2.5, 0); sun.shadow_enabled = true; sun.light_energy = 1.3; w.add_child(sun); var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.05; w.add_child(cam); cam.make_current()
	for m in a.slice(1):
		var v = V.new(); w.add_child(v); v.setup({"id": "x", "model": m, "fac": 0, "pos": Vector3(0, 30, 0), "yaw": 0.0}); v.set_process(false); v.set_physics_process(false); v.throttle = 0.7; v.velocity = Vector3(6, 4, -90); v.driven = true; v.global_position = Vector3(0, 30, 0)
		for i in 400: await process_frame; if v.parts.has("hull"): break
		if v.parts.has("glass"): v.parts.glass.visible = false
		for d in ["dash", "dash0"]: if v.parts.has(d): v.parts[d].visible = false
		print(m, " eye ", v.eye(0), " eye2 ", v.eye(1))
		if not OS.has_environment("BARE"):
			if v.parts.has("canopy"): pass
			var p = load("res://scripts/cockpit.gd").new(); v.add_child(p); p.setup(v, 0)
		for q in [["a", Vector3(-0.12, 0, 0)], ["d", Vector3(-0.75, 0, 0)], ["l", Vector3(-0.45, 0.9, 0)], ["r", Vector3(-0.35, -0.9, 0)]]:
			cam.global_transform = v.global_transform * Transform3D(Basis.from_euler(q[1]), v.eye(0)); for i in 12: await process_frame
			root.get_texture().get_image().save_jpg("%s/pit_%s_%s.jpg" % [a[0], m.replace(" ", "_"), q[0]], 0.92)
		v.queue_free(); await process_frame
	DirAccess.remove_absolute(G.save_path); quit()
