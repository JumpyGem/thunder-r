extends SceneTree
## A busy airfield: one landing, one holding short, one on the apron.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://ts%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	root.disable_3d = true
	G.host_world(false); G.s.hour = 10.5; G.last_hour = 10; G.s.weather = 0; var P = M.player; var T = M.tower
	var s = W.sites[0]; var at := func(x, y, h): var q: Vector2 = s.c + W.in_base(0, "air", Vector2(x, y)); return Vector3(q.x, s.h + h, q.y)
	load("res://scripts/tower.gd").force = 1.0
	P.teleport(at.call(-300, -270, 0.4))
	for i in 700: await process_frame; if i > 300 and M.terrain.pending.is_empty() and P.placed: break
	P.set_physics_process(false); T.next = [1e9, 1e9, 1e9, 1e9, 1e9]
	var a = T.vis[T.visit(0)]; var b = T.vis[T.visit(0)]; T.vis.erase(a.id); T.vis.erase(b.id)
	a.model = "Fighter jet"; b.model = "Cargo plane"
	var third = null; T.vis[a.id] = a; T.vis[b.id] = b
	a.r.p = 5; a.stay = 0.0; a.pos = a.r.c[0].sample_baked(0); b.r.s = b.r.c[3].get_baked_length() - 3000.0 # one leaves the apron as another comes in
	a.r.s = 0; var t := 0.0
	while t < 60.0:
		await process_frame; t += 1.0 / 30
		if a.r.p == 0 and a.r.s < a.r.hold - 70: a.r.s = a.r.hold - 70
		if b.r.p == 3 and b.r.c[3].get_baked_length() - b.r.s < 225.0: break
	print("at ", t, " a ", a.r.p, " ", a.r.v, " b ", b.r.p)
	var cam := Camera3D.new(); root.add_child(cam); cam.far = 9000; cam.fov = 55
	cam.global_position = at.call(-600, -268, 15); cam.look_at(at.call(-470, -326, 10)); cam.make_current(); M.hud.visible = false; P.visible = false
	root.disable_3d = false
	for i in 3: cam.make_current(); await process_frame
	root.get_texture().get_image().save_png("/tmp/s/tower.png"); print("saved"); quit()
