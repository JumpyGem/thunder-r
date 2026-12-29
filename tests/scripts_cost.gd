extends SceneTree
## How long each script takes every frame, called and timed one by one. Works without a screen: godot --headless -s tests/scripts_cost.gd
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://sc%d.save" % OS.get_process_id()
	change_scene_to_file("res://main.tscn"); for i in 5: await process_frame
	var M = current_scene; seed(7); G.host_world(false); G.s.hour = 10.0; G.s.weather = 0; var P = M.player
	for i in 1500: await physics_frame; if P.placed: break
	var town: Dictionary = W.sites.filter(func(s): return s.has("lots") and not s.lots.is_empty())[0]
	for sp in [["base", Vector3(0, 0, 40)], ["town", Vector3(town.c.x, 0, town.c.y)]]:
		P.teleport(sp[1]); for i in 1500: await physics_frame; if P.placed and i > 200 and not M.terrain.busy() and M.scenery.making.is_empty(): break
		var sum := {}; var top := {}; var num := {}; var frames := 240
		for f in frames:
			var list := []; _find(root, list); list.sort_custom(func(a, b): return a.process_priority < b.process_priority)
			for n in list: n.set_process(false)
			await physics_frame
			for n in list:
				if not is_instance_valid(n) or not n.is_inside_tree(): continue
				var k: String = n.get_script().resource_path.get_file(); var t := Time.get_ticks_usec(); n._process(1.0 / 60.0); t = Time.get_ticks_usec() - t
				sum[k] = sum.get(k, 0) + t; num[k] = num.get(k, 0) + 1; top[k] = maxi(top.get(k, 0), t)
			for n in list: if is_instance_valid(n): n.set_process(true)
		var ks := sum.keys(); ks.sort_custom(func(a, b): return sum[a] > sum[b]); var all := 0; for k in ks: all += sum[k]
		print("== %s: scripts %.2f ms a frame, people %d vehicles %d" % [sp[0], all / 1000.0 / frames, M.people.size(), M.vehicles.size()])
		for k in ks.slice(0, 10): print("  %-16s %6.2f ms  %5.1f of them, %5.0f us each, slowest %5.1f ms" % [k, sum[k] / 1000.0 / frames, num[k] / float(frames), sum[k] / float(num[k]), top[k] / 1000.0])
		var t0 := Time.get_ticks_usec(); for i in 60: P._physics_process(1.0 / 60.0)
		print("  player physics   %.2f ms, engine physics step %.2f ms" % [(Time.get_ticks_usec() - t0) / 60000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	DirAccess.remove_absolute(G.save_path); quit()
func _find(n: Node, o: Array) -> void:
	if n.is_processing() and n.get_script() != null and n.has_method("_process"): o.append(n)
	for c in n.get_children(): _find(c, o)
