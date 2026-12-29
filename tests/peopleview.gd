extends SceneTree
## Pictures of soldiers in different poses, in the game's own light. godot -s tests/peopleview.gd -- outfile fac anim... (a number each; body=woman turns them into women, near=1 looks closer)
const BUILD := ["slim", "average", "athletic", "heavy"]
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); var P = load("res://scripts/person.gd"); var body := OS.get_environment("BODY"); var yaw := float(OS.get_environment("YAW")) if OS.get_environment("YAW") else 0.6
	root.size = Vector2i(1600, 900); var w := Node3D.new(); root.add_child(w); var sc = load("res://scripts/scenery.gd")
	var env := WorldEnvironment.new(); env.environment = Environment.new(); var e := env.environment; e.background_mode = Environment.BG_COLOR; e.background_color = Color("8fa3b5"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b9c8da"); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 32, 0); sun.light_energy = 2.6; sun.light_color = Color("fff1dc"); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 20.0; w.add_child(sun)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(60, 60); var fm := StandardMaterial3D.new(); fm.albedo_color = Color("6d6a62"); fl.material_override = fm; w.add_child(fl)
	var n := a.size() - 2; var ps := []; var LL: Array = JSON.parse_string(OS.get_environment("LOOKS")) if OS.get_environment("LOOKS") else []
	for i in n:
		var p = P.new(); w.add_child(p); p.setup("s%d" % (i + int(OS.get_environment("SEED"))), int(a[1]), int(OS.get_environment("RANK")), int(OS.get_environment("CIV")), "", LL[i] if i < LL.size() else ({"body": body} if body else {}).merged({"build": BUILD[i % 4], "tall": [1.0, 1.0, 1.04, 0.95][i % 4]} if OS.get_environment("BUILDS") else {})); p.place(Vector3((i - (n - 1) / 2.0) * 1.15, 0, 0), PI + yaw); p.anim = int(a[i + 2]); p.set_process(false); ps.append(p)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 30; var dist := maxf(3.6, n * 1.25) if not OS.get_environment("NEAR") else n * .75; cam.look_at_from_position(Vector3(0, 1.35 if dist > n else 1.6, dist), Vector3(0, 0.95 if dist > n else 1.45, 0))
	var how := OS.get_environment("HOW").split(",", false); for i in mini(how.size(), ps.size()): ps[i].manner(int(how[i])) # 1 leans right, 2 left, +4 reloads, +8 times how high they look (8 is level)
	var go := OS.get_environment("GO").split(",", false)
	for i in 70 + int(OS.get_environment("WAIT")):
		for j in ps.size(): ps[j].pose(1.0 / 60, (float(go[j]) if j < go.size() else {1: 1.4, 2: 4.5}.get(ps[j].anim, 0.0)) / 60)
		await process_frame
	root.get_texture().get_image().save_jpg(a[0], 0.93); print("shot"); quit()
