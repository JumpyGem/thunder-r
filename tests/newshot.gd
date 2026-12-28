extends SceneTree
## Pictures of the school and the team games. WHAT: school, bomber, waves.
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://ns%d.save" % OS.get_process_id(); var what := OS.get_environment("WHAT")
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; root.disable_3d = true
	if what == "school":
		G.host_world(false); G.s.hour = 11.0; G.s.weather = 0; var P0 = M.player; for i in 900: await process_frame; if P0.placed: break
		G.m().school = [0, 1]; M.hud.open("School"); root.disable_3d = false; for i in 6: await process_frame
		root.get_texture().get_image().save_png("/tmp/s/ns_page.png"); M.hud.close(); root.disable_3d = true
		G.act("fun_start", {"k": "school", "les": 1})
	else: G.host_arena(false, 30, 1, "Fighter jet", 1 if what == "bomber" else 2); G.s.hour = 11.0
	for i in 4000: await physics_frame; if M.fun.ev.get("st", "") == "go": break
	var P = M.player; P.third = true; var F = M.fun
	for i in (70 if what == "school" else 150): await physics_frame
	if what == "bomber":
		var b = F.foes["ta0_B"]; P.veh.global_position = b.pos - b.dir * 95.0 + Vector3(0, 22, 0) + b.dir.cross(Vector3.UP) * -48.0; P.veh.basis = Basis.looking_at(b.dir, Vector3.UP); P.veh.air.v = b.dir * 100.0
		P.aim_d = Vector2(P.veh._yaw() - 0.2, -0.05); P.ride_t = 0.0
	root.disable_3d = false; for i in 6: await process_frame
	root.get_texture().get_image().save_png("/tmp/s/ns_%s.png" % what); print("shot ", what); quit()
