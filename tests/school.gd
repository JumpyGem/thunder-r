extends SceneTree
## Flies every lesson the way the writing on the screen says. LES picks one.
var bad := 0
func ok(c: bool, t: String) -> void:
	if not c: bad += 1
	print("ok   " if c else "FAIL ", t)
func _init() -> void:
	await process_frame
	var G = root.get_node("G"); var W = root.get_node("W"); G.save_path = "user://sc%d.save" % OS.get_process_id(); root.disable_3d = true
	var M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player; for i in 900: await process_frame; if P.placed: break
	var les := int(OS.get_environment("LES")); var home: Vector3 = P.global_position; var cash: int = G.m().money; P.easy = false
	G.act("fun_start", {"k": "school", "les": les}); var F = M.fun
	for i in 60 * 60: await physics_frame; if F.ev.get("st", "") == "go": break
	ok(F.lesson() and F.ev.st == "go" and P.veh != null, "lesson %d starts in a %s" % [les, P.veh.model if P.veh else "nothing"])
	var n = P.veh; var S = F.school; var t := 0.0; var prev := -9; var keys := ["fwd", "back", "left", "right", "jump", "crouch", "run"]
	while F.ev.get("st", "") == "go" and t < 420.0:
		await physics_frame; t += 1.0 / 60
		if S.step != prev: prev = S.step; print("   %3d s  step %d  %s" % [t, prev, S.say()]); for k in keys: Input.action_release(k)
		if S.step < 0 or S.step >= S.LESSONS[les].steps.size(): continue
		var s: Array = S.LESSONS[les].steps[S.step]; var p: Vector3 = n.global_position
		if n.kind == "jet":
			if les == 0 or les == 1: Input.action_press("fwd")
			if S.mark != Vector3.INF:
				var to: Vector3 = S.mark - p; P.aim_d = Vector2(atan2(-to.x, -to.z), clampf(asin(to.normalized().y), -1, 1)); P.aim_idle = 0.0
			elif s[0] == "up": if not n.on_ground: P.aim_d.y = 0.25; P.aim_idle = 0.0
			match s[0]:
				"roll": Input.action_press("right" if s[2] > 0 else "left")
				"call": if fmod(t, 3.0) < 0.02: M.atc.call_tower()
				"final":
					if M.atc.goal != Vector3.INF:
						var to: Vector3 = M.atc.goal - p; P.aim_d = Vector2(atan2(-to.x, -to.z), clampf(asin(to.normalized().y), -0.5, 0.5)); P.aim_idle = 0.0
				"stop": Input.action_press("jump")
				"kill":
					var id: String = F.foes.keys()[0]; var o: Vector3 = F.foes[id].pos
					if fmod(t, 6.0) < 0.02:
						n.global_position = o - F.foes[id].dir * 700.0; n.basis = Basis.looking_at(F.foes[id].dir, Vector3.UP); n.air.v = F.foes[id].dir * 130.0; P.aim_d = Vector2(n._yaw(), 0)
						if s[2] == 1: F._hurt(id, "host", 40.0)
						else: G.act("homing", {"veh": n.vid, "tgt": id, "vel": n.air.v, "pos": n.global_position})
				"level": Input.action_press("run"); await physics_frame; await physics_frame; Input.action_release("run")
				"flare": Input.action_press("flare"); await physics_frame; await physics_frame; Input.action_release("flare")
		else:
			match s[0]:
				"up": Input.action_press("jump")
				"hover": Input.action_press("run"); await physics_frame; await physics_frame; Input.action_release("run"); for i in 300: await physics_frame; t += 1.0 / 60; if S.step != prev: break
				"ring": if fmod(t, 2.0) < 0.02: n.global_position = S.mark; n.velocity = Vector3.ZERO
				"pad":
					if n.on_ground: Input.action_release("crouch")
					else:
						if Vector2(p.x - S.mark.x, p.z - S.mark.z).length() > 6.0: n.global_position = S.mark + Vector3(0, 25, 0); n.velocity = Vector3.ZERO; P.hover = true
						Input.action_press("crouch")
	for k in keys: Input.action_release(k)
	ok(F.ev.get("st", "") == "done" and les in G.m().get("school", []), "passed in %d s" % t)
	for i in 60 * 12: await physics_frame; if F.ev.is_empty() and P.veh == null: break
	for i in 60: await physics_frame
	ok(F.ev.is_empty() and P.veh == null and P.global_position.distance_to(home) < 6.0, "brought back, %.1f m from where I was" % P.global_position.distance_to(home))
	ok(G.m().money == cash + 1000 and P.easy == false and S.ring == null, "paid once, and my own settings are back"); print("FAILS: ", bad); quit()
