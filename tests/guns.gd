extends SceneTree
## Studio pictures: godot -s tests/guns.gd -- outdir weapon...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var S = load("res://scripts/scenery.gd").new(); root.add_child(S); S.set_process(false)
	S.water.visible = false
	S.set_sky(10.5, 0, 30, false)
	root.size = Vector2i(1280, 720)
	var cam := Camera3D.new(); cam.fov = 30; cam.near = 0.02; root.add_child(cam); cam.make_current()
	var bg := ColorRect.new()
	S.env.background_mode = Environment.BG_COLOR; S.env.background_color = Color("8f969c")
	var mi := MeshInstance3D.new(); root.add_child(mi)
	for w in a.slice(1):
		var t := Time.get_ticks_msec()
		var gs = load("res://scripts/gunsmith.gd"); for c in mi.get_children(): c.free()
		var fi := OS.get_environment("FIN"); var sil := OS.get_environment("SIL") != ""
		mi.mesh = gs.get_mesh(w, 0, "body", fi, sil)
		for part in (["mag", "slide"] if not w in ["M24", "M1014"] else ["slide"]): var e := MeshInstance3D.new(); e.mesh = gs.get_mesh(w, 0, part, fi, sil); mi.add_child(e)
		var tri := 0
		for i in mi.mesh.get_surface_count(): tri += mi.mesh.surface_get_array_len(i) / 3
		var bb := mi.mesh.get_aabb()
		print(w, " tris ", tri, " ms ", Time.get_ticks_msec() - t, " length ", snappedf(bb.size.z, 0.001), " height ", snappedf(bb.size.y, 0.001), " width ", snappedf(bb.size.x, 0.001))
		var c := bb.get_center()
		var im := Image.create(1280, 1440, false, Image.FORMAT_RGB8)
		var v := [Vector3(1, 0.12, 0.06), Vector3(-0.75, 0.35, 0.75)]
		for i in 2:
			cam.position = c + v[i].normalized() * maxf(bb.size.z * 1.12, 0.4)
			cam.look_at(c)
			for q in (14 if w == a[1] else 4): await process_frame
			var g := root.get_texture().get_image(); g.convert(Image.FORMAT_RGB8)
			im.blit_rect(g, Rect2i(0, 0, 1280, 720), Vector2i(0, 720 * i))
		im.save_png("%s/g_%s.png" % [a[0], w])
	quit()
