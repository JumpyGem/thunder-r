extends SceneTree
## Plays through the core loop headlessly and checks the results. Uses its own save file.
var G; var W; var M; var P
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func wait(sec: float) -> void:
	var t := 0.0
	while t < sec: t += 1.0 / 60.0; await physics_frame
func tp(p: Vector3) -> void:
	P.teleport(p)
	var n := 0
	while not P.placed and n < 1200: n += 1; await physics_frame
	await wait(0.3)
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W")
	G.save_path = "user://test_%d.save" % OS.get_process_id()
	for f in ["user://test_%d.save" % OS.get_process_id(), "user://test_%d.save.bak" % OS.get_process_id()]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	M = load("res://main.tscn").instantiate()
	root.add_child(M)
	await process_frame
	check(G.host_world(false) == "", "world hosts")
	P = M.player
	var n := 0
	while not P.placed and n < 1500: n += 1; await physics_frame
	await wait(1)
	var me = G.m()
	for v in G.s.vehicles.values(): if v.fac == 0 and v.owner == "" and v.model == "Ambulance" and M.occupied(v.id): check(false, "ambulance taken by a bot")
	# ambulance call from start to finish
	var amb = G.s.vehicles.values().filter(func(v): return v.model == "Ambulance" and v.fac == 0)[0]
	G.act("job", {"id": "host", "job": "Ambulance call"})
	var st = me.job.steps[0]
	check(st.pos.distance_to(Vector3(0, st.pos.y, 0)) < 4300, "casualty is %.0f m away" % st.pos.length())
	await tp(st.pos + Vector3(1, 0.3, 0)); await wait(0.5)
	check(M.people.has("cjhost"), "casualty can be seen")
	P._scan_use(1.0, false); check(P.use.get("key", "") == "job0", "prompt: " + P.use.get("t", "")); G.act("step")
	check(me.job.step == 1, "treated"); G.act("step"); check(me.job.step == 1, "cannot load without the ambulance")
	amb.pos = st.pos + Vector3(6, 0.3, 0); M.vehicles[amb.id].t_pos = amb.pos; M.vehicles[amb.id].global_position = amb.pos; await wait(0.2)
	G.act("step"); check(me.job.step == 2, "loaded into the ambulance")
	M.ask_seat(amb.id); await wait(0.3); check(P.veh != null, "driving the ambulance")
	var to: Vector3 = me.job.steps[2].pos
	P.veh.global_position = to; amb.pos = to; await wait(0.2)
	var n5 := 0
	while not P.placed and n5 < 1200: n5 += 1; await physics_frame
	var cash: int = me.money
	await wait(2.0); check(me.job.is_empty() and me.money == cash + 220, "delivered to hospital and paid")
	M.ask_seat(""); await wait(0.3)
	# helicopter rescue
	var h = G.s.vehicles.values().filter(func(v): return v.model == "Utility helicopter" and v.fac == 0 and not M.occupied(v.id) and not M.ai.roster.reserved(v.id))[0]
	G.act("job", {"id": "host", "job": "Helicopter rescue"})
	st = me.job.steps[0]
	for tries in 12: # a pilot on duty may have taken it first
		if P.veh != null: break
		h = G.s.vehicles.values().filter(func(v): return v.model == "Utility helicopter" and v.fac == 0 and not M.occupied(v.id) and not M.ai.roster.reserved(v.id))[0]
		print("     helicopter in use: ", M.occupied(h.id), ", ", int(h.pos.distance_to(h.home)), " m from its pad")
		await tp(h.pos + Vector3(3, 0.3, 0)); M.ask_seat(h.id); await wait(0.3)
		if P.veh != null and P.seat != 0: print("     a pilot was already at the controls: sat in seat ", P.seat); M.ask_seat(""); await wait(8.0)
	check(P.veh != null and P.seat == 0, "in the helicopter")
	P.veh.throttle = 1.0; P.veh.global_position = st.pos + Vector3(2, 18, 1)
	await wait(1.2); P.veh.global_position = st.pos + Vector3(2, 18, 1); await wait(0.3)
	P._scan_use(1.0, false); check(P.use.get("key", "") == "winch", "prompt: " + P.use.get("t", "none"))
	Input.action_press("use"); await wait(3.0); check(M.ropes.has("host"), "basket is on its way down"); var held := 0.0
	while held < 9 and me.job.step == 0: await wait(0.25); held += 0.25
	Input.action_release("use"); check(me.job.step == 1, "casualty winched up")
	to = me.job.steps[1].pos
	P.veh.global_position = to + Vector3(0, 1, 0); P.veh.speed = 0; cash = me.money
	await wait(4.0); check(me.job.is_empty() and me.money == cash + 380, "landed and paid")
	# winching a wounded friend
	var f = G.new_member("utest", "Fern", 0, 1); f.on = true; f.status = "down"; f.pos = P.veh.global_position + Vector3(1, 0, 0); G.s.members["utest"] = f
	P.veh.global_position.y += 20; await wait(0.2); G.act("winch", {"id": "utest"}); await wait(0.2)
	check(f.status == "ok" and M.seats.has("utest"), "wounded friend winched aboard")
	G.s.members.erase("utest"); M.seats.erase("utest"); M.ask_seat("")
	# casualties for the helicopter lie in the open, and nothing grows on any runway or helipad
	var shut := 0
	for i in 40:
		var c: Vector3 = G._casualty(i % 5, false); var v := Vector2(c.x, c.z)
		if W.weights(v)[1] < 0.7 and W.n2.get_noise_2dv(v * 0.6) > -0.18: shut += 1
	check(shut == 0, "helicopter casualties lie in clearings")
	for fac in 5: for part in [["air", Vector2(0, -330)], ["heli", Vector2(-370, -110)], ["core", Vector2(-105, 60)], ["range", Vector2(-190, 80)]]: check(W.keep_clear(fac, W.spot(fac, part[0], part[1])), "%s kept clear for %d" % [part[0], fac])
	# every military can run every duty
	for fac in 5:
		me.fac = fac
		for j in ["Ambulance call", "Helicopter rescue", "Runway cleaning", "Wash vehicles", "Weapons training"]: G.give_job(me, j, 1); check(me.job.steps.size() > 0 and W.territory(Vector2(me.job.steps[0].pos.x, me.job.steps[0].pos.z)) == fac, "%s for faction %d" % [j, fac])
	me.fac = 0; me.job = {}
	# a save from the last version: vehicles move to the new parking places
	var d = G.s.duplicate(true); d.v = 2
	for v in d.vehicles.values(): if v.fac != 0 and v.owner == "": v.pos += Vector3(300, 0, 90); v.home = v.pos
	var fl = FileAccess.open(G.save_path, FileAccess.WRITE); fl.store_var(d); fl.close()
	G.s = {}; G.host_world(false)
	var off := 0
	for fac in range(1, 5):
		var l = G.s.vehicles.values().filter(func(v): return v.fac == fac and v.owner == "")
		var sl = G._slots(fac)
		check(l.size() == sl.size(), "fleet %d complete" % fac)
		for i in l.size(): if l[i].home.distance_to(sl[i][1]) > 0.1: off += 1
	check(G.s.v == 14 and off == 0, "old save upgraded (%d vehicles misplaced)" % off)
	print("FAILS: ", fails); quit(1 if fails else 0)
