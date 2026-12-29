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
	G.save_path = "user://test_world.save"
	for f in ["user://test_world.save", "user://test_world.save.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	M = load("res://main.tscn").instantiate()
	root.add_child(M)
	await process_frame
	check(G.host_world(false) == "", "world hosts")
	P = M.player
	var n := 0
	while not P.placed and n < 1500: n += 1; await physics_frame
	await wait(1)
	var me = G.m()
	check(P.placed and absf(P.global_position.y - W.sites[15].h) < 1.2, "spawns standing in the mansion (y %.2f, ground %.2f)" % [P.global_position.y, W.sites[15].h])
	check(G.s.members.size() > 70, "population %d" % G.s.members.size())
	check(M.vehicles.size() > 30, "vehicles %d" % M.vehicles.size())
	# job loop
	G.act("job", {"id": "host", "job": "Clean buildings"})
	var cash: int = me.money
	for i in 3:
		await tp(me.job.steps[me.job.step].pos)
		P._scan_use(1.0, false)
		check(P.use.get("key", "").begins_with("job"), "job prompt %d: %s" % [i + 1, P.use.get("t", "none")])
		G.act("step")
	check(me.job.is_empty() and me.money == cash + 70, "job pays out")
	# every job can be created
	for j in root.get_node("D").JOBS:
		if j in ["Air patrol", "Border drive", "Supply convoy", "Fighter patrol", "Squad training"]: continue # joined through the roster, see roster.gd
		G.give_job(me, j, 1)
		check(me.job.steps.size() > 0, "job builds: " + j)
	me.job = {}
	# trainee joins, is mentored, promoted, renamed, housed
	var t = G.new_member("utest", "Fern", 0, 0); t.on = true; t.house = G.house_for(0, false); G.s.members["utest"] = t
	check(root.get_node("D").full_name(t) == "Fernpaw", "trainee is Fernpaw")
	G.act("rank", {"id": "utest", "rank": 1, "suffix": "blaze"})
	check(root.get_node("D").full_name(t) == "Fernblaze" and t.rank == 1, "ceremony names them Fernblaze")
	G._do(t, "rank", {"id": "host", "rank": 0})
	check(me.rank == 5, "a soldier cannot demote the commander")
	G._do(t, "missile", {"f": 1}); check(G.s.budget == 250000, "a soldier cannot launch missiles")
	G.act("pay", {"id": "utest", "n": 500}); check(t.money == 620, "bonus paid from the budget")
	G.s.members.erase("utest")
	# shop
	var sh = W.find_points("shop_guns", 1)[0].pos
	await tp(sh); G.act("buy", {"item": "AK-47"}); check(me.weapons.has("AK-47"), "bought an AK-47 in Fourtrees")
	await wait(2.5)
	check(M.ai.civ.size() > 3, "townsfolk about: %d" % M.ai.civ.size())
	var cd = W.find_points("shop_cars", 1)[0].pos
	await tp(cd); var vc: int = G.s.vehicles.size(); G.act("buy", {"item": "Vantiro GT"}); check(G.s.vehicles.size() == vc + 1, "bought a sports car")
	# drive it out on the highway
	var car = G.s.vehicles.values()[-1]
	await tp(car.pos + Vector3(0, 0.3, 3)); M._sync(); await wait(0.2)
	M.ask_seat(car.id); await wait(0.2)
	check(P.veh != null, "got in the car")
	if P.veh:
		var pth = W.path(Vector2(car.pos.x, car.pos.z), Vector2(6000, 300))
		check(pth.size() > 50, "GPS route has %d points" % pth.size())
		var st: Vector2 = pth[30]; var d: Vector2 = pth[31] - pth[30]
		P.veh.global_position = W.at(st, 0.5); P.veh.rotation = Vector3(0, atan2(-d.x, -d.y), 0)
		await wait(1.5)
		Input.action_press("fwd"); var top := 0.0; for i in 20: await wait(0.25); top = maxf(top, P.veh.speed) # the fastest it went, as it may bump into traffic later on
		Input.action_release("fwd"); check(top > 15, "drives: %.0f mph" % (top * 2.237))
		var gh: float = W.height(Vector2(P.veh.global_position.x, P.veh.global_position.z))
		check(absf(P.veh.global_position.y - gh) < 1.0, "wheels stay on the ground (%.2f off)" % (P.veh.global_position.y - gh))
		M.ask_seat(""); await wait(0.2); check(P.veh == null, "got out")
	# helicopter
	var h = null
	for v in G.s.vehicles.values(): if v.fac == 0 and v.model == "Utility helicopter": h = v
	if M.occupied(h.id): check(true, "helicopter in use by a bot pilot")
	else:
		await tp(h.pos + Vector3(4, 0.3, 0)); M.ask_seat(h.id); await wait(0.2)
		Input.action_press("jump"); await wait(8); Input.action_release("jump")
		check(P.veh != null and P.global_position.y > W.sites[0].h + 15, "helicopter climbs to %.0f m" % (P.global_position.y - W.sites[0].h))
		if P.veh: P.veh.global_position.y = W.sites[0].h + 0.5; await wait(0.4); M.ask_seat(""); await wait(0.2)
	# captured in Sky's base, escape
	var ip = W.find_points("intel", 3)[0].pos
	await tp(ip); await wait(1.0)
	M.host_hit("", "host", "", 500); check(me.status == "down", "goes down, not dead")
	G.act("giveup"); await wait(0.2)
	var n2 := 0
	while not P.placed and n2 < 1200: n2 += 1; await physics_frame
	await wait(0.5)
	check(me.status == "jail" and me.jail == 1, "captured by Sky and jailed")
	var cell = W.nearest_point(["cell"], P.global_position, 5)
	check(not cell.is_empty(), "held inside a cell")
	G.act("escape"); await wait(0.2); check(me.status == "ok" and P.global_position.distance_to(cell.pos) > 1.5, "picks the lock and gets out")
	# mapping
	var before: int = G.s.mapped[0].count(1)
	check(me.sketch.size() > 0, "sketch map has %d areas" % me.sketch.size())
	await tp(W.find_points("command", 0)[0].pos); G.act("map")
	check(G.s.mapped[0].count(1) > before, "handing it in updates the GPS (+%d)" % (G.s.mapped[0].count(1) - before))
	# save and reload
	G.save()
	var money: int = me.money
	var l = G._load(); check(l.members.host.money == money and l.vehicles.size() == G.s.vehicles.size() and l.mapped[0] == G.s.mapped[0], "save file round-trips")
	print("FAILS: ", fails)
	quit(1 if fails else 0)
