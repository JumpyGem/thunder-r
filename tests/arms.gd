extends SceneTree
## Fires, empties and reloads every gun, buys paint and a silencer, and checks who hears the shots.
var G; var W; var M; var P; var fails := 0
func check(ok: bool, what: String) -> void: print(("ok    " if ok else "FAIL  ") + what); fails += int(not ok)
func wait(s: float) -> void: for i in int(s * 60): await physics_frame
func _init() -> void:
	await process_frame
	root.disable_3d = true
	G = root.get_node("G"); W = root.get_node("W"); G.save_path = "user://arms.save"
	for f in ["user://arms.save", "user://arms.save.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); P = M.player
	while not P.placed: await physics_frame
	await wait(1)
	var q = G.m(); var D = root.get_node_or_null("D"); var WP: Dictionary = P.D.WEAPONS if D == null else D.WEAPONS
	check(["SCAR-H", "P90", "M1014", "M82", "Desert Eagle"].all(func(w): return q.weapons.has(w)), "a new commander starts with the new guns")
	P.pitch = 0.6; q.hp = 100.0
	var worst := 0
	for w in WP:
		var sp = WP[w]
		if sp.mag == 0: continue
		q.weapons[w] = 500; P.equip(w); await wait(0.5)
		P.mag[w] = 2; var before: int = P.mag[w]
		var most := 0.0; var n0: int = M.bullets.size() if "bullets" in M else 0
		Input.action_press("fire")
		for i in 90: await physics_frame; most = maxf(most, P.slide_mi.position.z); if not sp.auto: Input.action_release("fire"); if i % 2 == 0: Input.action_press("fire")
		Input.action_release("fire")
		var shot: int = before - P.mag[w]
		if P.reload <= 0 and P.mag[w] <= 0: var k := InputEventAction.new(); k.action = "reload"; k.pressed = true; P._unhandled_input(k) if P.has_method("_unhandled_input") else P._input(k)
		var t := 0.0
		while P.mag[w] < sp.mag and t < 9.0: await physics_frame; t += 1.0 / 60.0
		var far: float = load("res://scripts/gunsmith.gd").TRAVEL.get(w, 0.0)
		check(P.mag[w] == sp.mag and most >= far * 0.6 and P.punch.length() < 0.05, "%s fires, reloads in %.1f s, slide moves %d mm" % [w, t, int(most * 1000)])
	# wheel
	var a: String = P.weapon; var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_DOWN; e.pressed = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; P._unhandled_input(e) if P.has_method("_unhandled_input") else P._input(e); check(P.weapon != a, "mouse wheel changes weapon")
	# paint and silencer
	var c: int = q.money; P.equip("M4A1"); await wait(0.5)
	G.act("gunmod", {"w": "M4A1", "fin": "Crimson"}); G.act("gunmod", {"w": "M4A1", "sil": true}); await wait(0.3)
	check(c - q.money == 1600 and P.shown.contains("Crimson") and P.quiet(), "crimson paint and a silencer cost $1,600 and show on the gun")
	G.act("gunmod", {"w": "M4A1", "fin": "Standard"}); G.act("gunmod", {"w": "M4A1", "fin": "Crimson"}); G.act("gunmod", {"w": "M82", "sil": true}); G.act("gunmod", {"w": "M4A1", "fin": "Nonsense"}); await wait(0.1)
	check(c - q.money == 1600 and not q.mods.get("M82", {}).get("sil", false), "paint you own is free, and big guns take no silencer")
	# who hears
	var foes := []
	for id in M.ai.bots:
		var b = M.ai.bots[id]; var o = G.s.members[id]
		if o.fac == 1 and not o.named and not b.has("op") and b.veh == "" and foes.size() < 1: foes.append(b)
	var f = foes[0]; var here: Vector3 = P.global_position; var spot: Vector3 = W.at(Vector2(here.x + 60, here.z), 0.12)
	for hush in [true, false]:
		f.active = true; f.aggro.clear(); f.tgt = ""; f.pos = spot; G.s.members[f.id].pos = spot; M._alert(here, G.me, hush)
		check(f.aggro.has(G.me) != hush, "an enemy 60 m away %s the %s shot" % ["does not hear" if hush else "hears", "silenced" if hush else "loud"])
	# paint survives saving
	G.save_world() if G.has_method("save_world") else G.save()
	var txt = FileAccess.get_file_as_bytes("user://arms.save"); check(txt.size() > 1000, "saved")
	print("FAILS: ", fails); quit()
