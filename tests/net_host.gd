extends SceneTree
var G; var M
func _init() -> void:
	await process_frame
	G = root.get_node("G"); G.save_path = "user://net_test.save"
	for f in ["user://net_test.save", "user://net_test.save.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	print("host: ", "up" if G.host_world(true) == "" else "FAILED")
	var t0 := Time.get_ticks_msec(); var job := false; var up := false; var nade := false; var tone := PackedByteArray(); tone.resize(640); tone.fill(150)
	while Time.get_ticks_msec() - t0 < 26000:
		await create_timer(0.2).timeout
		for q in G.s.members.values():
			if q.bot or q.id == "host": continue
			if not job and q.on: job = true; print("host: joined ", root.get_node("D").full_name(q), " rank ", q.rank, " mentor ", q.mentor != "", " house ", q.house); G.act("job", {"id": q.id, "job": "Clean buildings"})
			if job and not up and q.pos.distance_to(Vector3(12, q.pos.y, 9)) < 4: up = true; q.rank = 2; q.money = 5000; q.role = "Pilot"; G.dirty = true; war(); print("host: sees friend move, node ", M.people.has(q.id)); var hv = G.s.vehicles.values().filter(func(v): return v.model == "Attack helicopter" and v.fac == 0)[0]; hv.pos = hv.home + Vector3(0, 90, 0); hv.fail = "tail"; hv.hp = 100.0; M.falls.loose[hv.id] = {"v": Vector3.ZERO, "t": 1.0, "spin": 2.0, "roll": 0.0, "wreck": false, "side": 1.0}; G.act("rank", {"id": q.id, "rank": 1, "suffix": "storm"}); send_tone(tone); G.act("grenade", {"pos": Vector3(40, 40, 40), "vel": Vector3.ZERO})
		if up and G.pids.is_empty(): print("host: friend left cleanly"); break
	G.close(); quit()

func war() -> void:
	await create_timer(1.0).timeout
	var j = G.s.vehicles.values().filter(func(v): return v.model == "Fighter jet"); var a = j.filter(func(v): return v.fac == 1)[0]; var b = j.filter(func(v): return v.fac == 0)[0]
	M.airwar.launch(a, b.id, "", Vector3(0, 0, 200), b.pos + Vector3(0, 900, 0)); M.airwar.flares(b.id); G.send_fx("bomb", {"pos": b.pos + Vector3(0, 700, 0), "vel": Vector3.ZERO}); M.airwar.next_civ = 0.0

func send_tone(t: PackedByteArray) -> void:
	for i in 8: M.voice.relay("host", 2, t); await create_timer(0.05).timeout
