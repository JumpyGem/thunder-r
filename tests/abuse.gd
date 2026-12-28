extends SceneTree
## Easy flying with a reckless pilot: wild mouse swings, dives at the ground, power cut. Nothing should hit the ground or stall.
var bad := 0
func check(ok: bool, t: String) -> void: print("ok   " if ok else "FAIL ", t); if not ok: bad += 1
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W")
	G.save_path = "user://ab%d.save" % OS.get_process_id()
	var PF = load("res://scripts/prefs.gd"); var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; P.easy = true
	var cs := OS.get_environment("PLANE"); var R := RandomNumberGenerator.new(); R.seed = 4
	var v = G.s.vehicles.values().filter(func(x): return x.model == cs and x.fac == 0)[0]
	P.teleport(v.pos + Vector3(0, 0.3, 4)); G.m().pos = v.pos + Vector3(0, 0.3, 4)
	for i in 900:
		await process_frame
		if P.placed: break
	for i in 30: await physics_frame
	var n = M.vehicles[v.id]; M.ask_seat(v.id); await physics_frame; await physics_frame
	for way in ["wild mouse", "dive at the ground", "power cut", "hands off"]:
		var at := Vector2(-3000, 2000); var h := Vector3(at.x, W.height(at) + 320, at.y)
		n.global_position = h; n.basis = Basis(Vector3.UP, -PI * 0.5); v.pos = h
		n.air = {"v": -n.basis.z * 110.0, "w": Vector3.ZERO, "thr": 0.6, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "man": way != "power cut"}; n.throttle = 0.6; n.on_ground = false
		P.aim_d = Vector2(n._yaw(), 0); P.aim_idle = 9.0; M.atc.state = "away"
		var hp: float = v.hp; var low := INF; var st := 0; var roll := 0.0; var h0: float = n.global_position.y; var flips := 0
		for i in 2400:
			if way == "wild mouse" and i % 50 == 0: P.aim_d = Vector2(n._yaw() + R.randf_range(-1.2, 1.2), R.randf_range(-P._steep(), P._steep())); P.aim_idle = 0.0
			if way == "dive at the ground": P.aim_d.y = -P._steep(); P.aim_idle = 0.0
			if way == "power cut": Input.action_press("back")
			await physics_frame
			var q := Vector2(n.global_position.x, n.global_position.z)
			low = minf(low, n.global_position.y - W.height(q)); if n.air.get("stalled", false): st += 1
			if n.basis.y.y < 0: flips += 1
			roll = maxf(roll, absf(rad_to_deg(asin(clampf(n.basis.x.y, -1, 1)))))
		Input.action_release("back")
		var down: bool = way == "power cut"
		check(v.hp >= hp - 1 and st < 6 and flips == 0 and (low > 10 or down), "%s, %s: lowest %d m, stalled %d frames, most tilt %d deg, height change %d m, end speed %d, damage %d" % [cs, way, low, st, roll, n.global_position.y - h0, n.speed, hp - v.hp])
	if cs == "Fighter jet": # each volume only moves its own sounds
		for k in PF.KINDS: check(AudioServer.get_bus_index(k[1]) >= 0, "sound group " + k[1])
		PF.set_volume("Engines", 0.0); check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Engines")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Guns")), "engines off, guns still on")
		check(n.engine.bus == "Engines" and M.rain_snd.bus == "Weather" and M.hud.music.bus == "Music", "sounds are in the right groups")
		P._play("rifle"); check(P.snd.bus == "Guns", "gun shots in Guns"); P._play("step"); check(P.snd.bus == "Steps", "steps in Steps"); P._play("ring"); check(P.snd.bus == "Alerts", "ringing in Alerts")
		check(AudioServer.get_bus_send(AudioServer.get_bus_index("Radio")) == "Voices", "radio talk in Voice chat")
		P.easy = false; PF.save(M); PF.vol = {}; PF.setup(); check(PF.vol.Engines == 0.0 and PF.vol.Guns == 1.0 and P.easy == false, "settings kept for next time")
		PF.set_volume("Engines", 1.0); P.easy = true; PF.save(M)
	print("FAILS: ", bad); quit()
