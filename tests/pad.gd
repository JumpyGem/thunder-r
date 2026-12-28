extends SceneTree
## A pretend PS4 controller: walking, looking, shooting, driving, flying and menus.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func btn(b: int, d: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = d; Input.parse_input_event(e)
func axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e)
func tap(b: int) -> void: btn(b, true); await sec(0.08); btn(b, false); await sec(0.08)
func sec(t: float) -> void: for i in int(t * 60): await physics_frame; await process_frame
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); root.disable_3d = true; root.size = Vector2i(1280, 720); G.save_path = "user://pad%d.save" % OS.get_process_id()
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame; G.host_world(false); G.s.auto = false; var P = M.player; M.ai.set_process(false); M.ai.set_physics_process(false)
	for i in 900: await process_frame; if P.placed: break
	var a0 = G.s.vehicles.values().filter(func(x): return x.model == "Attack helicopter" and x.fac == 0)[0]; P.teleport(a0.pos + Vector3(0, 0.3, 9)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	await sec(1); P.yaw = PI; var at: Vector3 = P.global_position; axis(1, -1.0); await sec(1.0); var walked := at.distance_to(P.global_position); check(walked > 1.0, "left stick walks %.1f m" % walked)
	at = P.global_position; await tap(7); await sec(0.9); check(at.distance_to(P.global_position) > walked * 1.3, "L3 runs %.1f m" % at.distance_to(P.global_position)); axis(1, 0.0); await sec(0.3)
	var y: float = P.yaw; axis(2, 0.8); await sec(0.5); axis(2, 0.0); await sec(0.1); check(P.yaw < y - 0.4, "right stick looks right %.2f" % (y - P.yaw)); y = P.yaw; await sec(0.3); check(absf(P.yaw - y) < 0.01, "and stops")
	var w: String = P.weapon; await tap(10); check(P.weapon != w, "R1: %s to %s" % [w, P.weapon]); await tap(10); await sec(1)
	for i in 6:
		if load("res://scripts/data.gd").WEAPONS[P.weapon].mag > 0: break
		await tap(10); await sec(0.8)
	await sec(1.0); var mg: int = P.mag.get(P.weapon, 0); axis(5, 1.0); await sec(0.4); axis(5, 0.0); await sec(0.1); check(P.mag.get(P.weapon, 0) < mg, "R2 fires the %s, %d to %d" % [P.weapon, mg, P.mag.get(P.weapon, 0)])
	axis(4, 1.0); await sec(0.4); check(P.aim > 0.5, "L2 aims"); axis(4, 0.0)
	await tap(1); check(P.crouch, "Circle crouches"); await tap(1)
	# menus
	await tap(4); check(M.hud.panel.visible and M.hud.app == "Inventory", "Share opens the inventory"); await tap(1); check(not M.hud.panel.visible and not P.crouch, "Circle closes it and does not crouch")
	await tap(11); check(M.hud.app == "Phone" and M.hud.panel.visible, "up opens the phone"); await sec(0.2)
	var tg: Vector2 = Vector2.ZERO
	for c in M.hud.panel.find_children("*", "Button", true, false): if c.text.begins_with("Close") and c.is_visible_in_tree(): tg = c.get_global_rect().get_center()
	for i in 400:
		var d: Vector2 = tg - (M.pad.spot if M.pad.spot != Vector2.INF else Vector2(640, 360)); if d.length() < 9: break
		var v := d.normalized() * (0.75 if d.length() > 120 else 0.4); axis(0, v.x); axis(1, v.y); await process_frame
	axis(0, 0.0); axis(1, 0.0); await sec(0.1); check(M.pad.spot.distance_to(tg) < 25, "pointer reached the Close button"); await tap(0); check(not M.hud.panel.visible, "Cross clicked it")
	await tap(13); check(M.hud.squad, "left opens squad orders"); await tap(13); check(not M.hud.squad, "and closes them")
	# car
	var car = G.s.vehicles.values().filter(func(x): return x.owner == "host" and load("res://scripts/data.gd").VEHICLES[x.model].kind == "car" and x.hp > 0)[0]; P.teleport(car.pos + Vector3(3, 0.5, 0)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	await sec(1); M.ask_seat(car.id); await sec(0.3); check(P.veh != null, "in the " + car.model); axis(5, 1.0); await sec(1.0); var s1: float = P.veh.speed; axis(5, 0.0); check(s1 > 3, "R2 drives %.0f m/s" % s1); axis(4, 1.0); await sec(1.0); check(P.veh.speed < s1 - 3, "L2 brakes to %.0f" % P.veh.speed); axis(4, 0.0); await sec(0.2); M.ask_seat(""); await sec(0.3)
	# helicopter
	P.teleport(a0.pos + Vector3(0, 0.3, 5)); G.m().pos = P.global_position
	for i in 900:
		M.terrain._update(); M.terrain.drain(40000); M.scenery._stream(); await process_frame
		if P.placed: break
	await sec(1); M.ask_seat(a0.id); await sec(0.3); check(P.veh != null and P.chopping(), "in the helicopter"); var h: float = P.veh.global_position.y
	axis(5, 1.0); await sec(4); axis(5, 0.0); check(P.veh.global_position.y > h + 10, "R2 takes off, %.0f m" % (P.veh.global_position.y - h)); await tap(0); check(P.hover, "Cross hovers"); await sec(3)
	axis(1, 0.9); await sec(0.8); axis(1, 0.0); await sec(0.5); check(P.veh.basis.z.y > 0.1, "stick back puts the nose down, like the mouse")
	P.veh.global_position.y += 300; axis(2, 1.0); var least := 1.0; for i in 120: await physics_frame; least = minf(least, P.veh.basis.y.y)
	axis(2, 0.0); check(least < 0.0, "right stick rolls it right over"); await sec(2); var fl: int = P.ars.load.Flares; await tap(1); check(P.ars.load.Flares == fl - 1, "Circle drops flares"); w = P.ars.now(); await tap(14); check(P.ars.now() != w, "right picks %s" % P.ars.now())
	check(load("res://scripts/pad.gd").words("Hold E to open") == "Hold Triangle to open", "hints name the buttons"); var k := InputEventKey.new(); k.physical_keycode = KEY_F9; k.pressed = true; Input.parse_input_event(k); await sec(0.1); check(load("res://scripts/pad.gd").words("Hold E to open") == "Hold E to open", "and go back for the keyboard")
	print("FAILS: ", bad); quit()
