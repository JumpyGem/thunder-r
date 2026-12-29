extends SceneTree
## What each part of the game costs: the same view with one part switched off at a time. godot -s tests/parts_cost.gd -- quality spot,spot [plain]
var M; var P; var G; var vp: RID
func _frames(n: int) -> Dictionary:
	for i in 25: await process_frame
	var t := Time.get_ticks_usec(); var o := {"gpu": 0.0, "rcpu": 0.0, "proc": 0.0, "phys": 0.0, "setup": 0.0}; var times := []; var last := t
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec(); times.append(now - last); last = now
		o.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / n; o.rcpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) / n; o.setup += RenderingServer.get_frame_setup_time_cpu() / n
		o.proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / n; o.phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 / n
	o.ms = (last - t) / 1000.0 / n; times.sort(); o.worst = times[int(n * 0.98)] / 1000.0; o.mid = times[n / 2] / 1000.0; return o
func _times(n: int) -> Array:
	var l := []; var t := Time.get_ticks_usec()
	for i in n: await process_frame; var u := Time.get_ticks_usec(); l.append((u - t) / 1000.0); t = u
	return l
func _say(n: String, o: Dictionary, b := 0.0) -> void:
	print("%-22s middle %5.1f ms, average %5.1f ms %s worst %5.1f | card %5.1f  draw-cpu %5.1f setup %4.1f  scripts %5.1f  physics %5.1f | draws %d objects %d tris %.1fM" % [n, o.mid, o.ms, "(%+5.1f)" % (o.ms - b) if b > 0 else "       ", o.worst, o.gpu, o.rcpu, o.setup, o.proc, o.phys, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://sp%d.save" % OS.get_process_id()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.size = Vector2i(1920, 1080); change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	M = current_scene; seed(7); G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; P = M.player; vp = root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 1500: await physics_frame; if P.placed: break
	var town: Dictionary = W.sites.filter(func(s): return s.has("lots") and not s.lots.is_empty())[0]
	var spots := {"base": [Vector3(0, 0, 40), 0.5], "wood": [Vector3(-900, 0, 860), 0.0], "town": [Vector3(town.c.x, 0, town.c.y), 0.6]}
	load("res://scripts/look.gd").set_quality(int(a[0]), M)
	for sp in a[1].split(","):
		P.teleport(spots[sp][0]); P.yaw = spots[sp][1]; P.pitch = -0.02
		for i in 2000: await process_frame; if P.placed and i > 240 and not M.terrain.busy() and M.scenery.making.is_empty(): break
		G.s.hour = 10.0; var near := 0; for q in M.people.values(): if q.global_position.distance_to(P.global_position) < 180.0: near += 1
		var b: Dictionary = await _frames(240 if a.size() > 2 else 120); print("== %s, quality %s, people %d (%d near), vehicles %d, nodes %d" % [sp, a[0], M.people.size(), near, M.vehicles.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]); _say("everything", b)
		if a.size() > 2: continue
		var off := {
			"people thinking": [func(on): for q in M.people.values(): q.set_process(on)],
			"people hidden": [func(on): for q in M.people.values(): q.visible = on; q.set_process(on)],
			"vehicles thinking": [func(on): for q in M.vehicles.values(): q.set_process(on)],
			"vehicles hidden": [func(on): for q in M.vehicles.values(): q.visible = on; q.set_process(on)],
			"hud": [func(on): M.hud.visible = on],
			"world rules (main)": [func(on): M.set_process(on)],
			"G rules": [func(on): G.set_process(on)],
			"terrain+scenery think": [func(on): M.terrain.set_process(on); M.scenery.set_process(on)],
			"land hidden": [func(on): M.terrain.visible = on],
			"scenery hidden": [func(on): M.scenery.visible = on],
			"grass": [func(on): M.scenery.grass.visible = on],
			"sun shadows": [func(on): M.scenery.sun.shadow_enabled = on],
			"player": [func(on): P.set_process(on); P.set_physics_process(on)],
			"scripts at all": [func(on): root.propagate_call("set_process", [on]); root.propagate_call("set_physics_process", [on])],
			"sound": [func(on): for i in AudioServer.bus_count: AudioServer.set_bus_mute(i, not on)],
			"all 3d": [func(on): root.disable_3d = not on]}
		for k in off:
			if OS.get_environment("ONLY") != "" and not k in OS.get_environment("ONLY"): continue
			var on := []; var no := [] # on and off in turn, so that other programs disturb both alike
			for r in 5:
				off[k][0].call(false); for i in 6: await process_frame
				no.append_array(await _times(26)); off[k][0].call(true); for i in 6: await process_frame
				on.append_array(await _times(26))
			on.sort(); no.sort(); print("%-22s costs %5.2f ms of %5.2f (middle frame), %5.2f of the slowest tenth" % [k, on[on.size() / 2] - no[no.size() / 2], on[on.size() / 2], on[int(on.size() * .9)] - no[int(no.size() * .9)]])
		_say("everything again", await _frames(60), b.ms)
	if OS.get_environment("SHOT") != "": root.get_texture().get_image().save_jpg(OS.get_environment("SHOT"), .9)
	DirAccess.remove_absolute(G.save_path); quit()
