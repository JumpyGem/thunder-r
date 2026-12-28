extends SceneTree
## Pavements, talking, border patrols, swapping and the People editor.
var G; var W; var D; var M; var fails := 0
func check(ok: bool, t: String) -> void:
	print(("ok    " if ok else "FAIL  ") + t); if not ok: fails += 1
func run(sec: float) -> void:
	var t := 0.0
	while t < sec: M.ai.tick(0.05); t += 0.05; if int(t * 20) % 200 == 0: await process_frame
func on_road(s, p: Vector2) -> bool: return W.street_gap(s, p) < -0.25
func _init() -> void:
	await process_frame
	G = root.get_node("G"); W = root.get_node("W"); D = root.get_node("D"); G.save_path = "user://cast_test%s.save" % OS.get_environment("PART")
	if FileAccess.file_exists(G.save_path): DirAccess.remove_absolute(G.save_path)
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.host_world(false); var P = M.player
	while not P.placed: await physics_frame
	var by := {}
	for q in G.s.members.values(): by[q.fixed] = q.id
	var part := OS.get_environment("PART")
	if part in ["", "walk"]:
		# pavements: how much of each walk is on tarmac
		var r := RandomNumberGenerator.new(); r.seed = 4
		for si in [0, 1, 3, 6, 9, 12]:
			var s = W.sites[si]; var road := 0.0; var all := 0.0; var wall := 0; var longest := 0.0
			for n in 80:
				var a: int = r.randi() % s.buildings.size(); var b: int = r.randi() % s.buildings.size()
				if a == b: continue
				var pts = W.route(s, s.c + s.buildings[a].front, b, false); var run_len := 0.0
				for i in range(1, pts.size()):
					var L: float = pts[i].distance_to(pts[i - 1]); var k := maxi(1, int(L))
					for j in k:
						var p: Vector2 = pts[i - 1].lerp(pts[i], (j + 0.5) / k) - s.c; all += L / k
						if on_road(s, p): road += L / k; run_len += L / k
						else: longest = maxf(longest, run_len); run_len = 0.0
						for bl in s.buildings:
							if bl.lp.distance_to(p) > 25 or bl.type in ["range", "yard", "silo"]: continue
							var z = load("res://scripts/buildings.gd").SIZE[bl.type]; var q: Vector2 = (p - bl.lp).rotated(bl.rot)
							if absf(q.x) < z[0] / 2.0 - 0.2 and absf(q.y) < z[1] / 2.0 - 0.2: wall += 1
			print("     %s: %.1f%% of walking is on the road, longest crossing %.0f m, metres through walls %d of %d" % [s.name, road / all * 100, longest, wall, int(all)])
			check(road / all < 0.12, "people at %s keep to the pavement" % s.name); check(wall < all * 0.004, "and do not walk through buildings")
		# talking
		var hq = W.base_of(0); P.teleport(Vector3(hq.c.x + hq.buildings[0].front.x, hq.h + 0.2, hq.c.y + hq.buildings[0].front.y)); await run(4)
		var b = M.ai.bots[by.Graystripe]; b.pos = P.global_position + Vector3(2, 0, 0); G.m().pos = P.global_position; b.goal = "duty"
		M.ai._go(b, 0, 9); await run(0.3); G.act("talk", {"id": by.Graystripe}); var p0 = b.pos; await run(3.0)
		var d = G.m().pos - b.pos
		check(b.pos.distance_to(p0) < 0.05 and absf(angle_difference(b.yaw, atan2(-d.x, -d.z))) < 0.1 and b.anim == 9, "he stops and turns to me when I talk")
		G.act("talk", {"id": by.Graystripe, "on": false}); await run(4.0); check(b.pos.distance_to(p0) > 2.0, "and carries on afterwards")
	if part in ["", "border"]:
		# border
		for q in G.s.members.values(): if q.id == "host": q.items = {}
		var bd = M.ai.border
		for f in [2, 1]:
			var sq = bd.squads[f * 2]; check(bd.members(sq).size() == 4 and bd.members(bd.squads[f * 2 + 1]).size() == 4, "%s has two squads of four" % D.FACTIONS[f].name)
			var tr = bd._pt(sq, 1000.0); P.teleport(W.at(tr[0] + tr[1].orthogonal() * 25, 0.5)); G.m().pos = P.global_position; G.m().hp = 100.0; G.m().status = "ok"
			await run(6); var best := 9999.0; var warned := false; var hurt := false; var t := 0
			while t < 400 and not hurt:
				await run(1.0); G.m().pos = P.global_position; t += 1
				for s2 in [bd.squads[f * 2], bd.squads[f * 2 + 1]]:
					for id in s2.get("list", []): if M.ai.bots.has(id): best = minf(best, M.ai.bots[id].pos.distance_to(P.global_position))
					if s2.warn.has("host"): warned = true
				if G.m().hp < 100: hurt = true
			print("     %s: closest %.0f m, warned %s, fired on me %s after %d s" % [D.FACTIONS[f].name, best, warned, hurt, t])
			if f == 2: check(warned and hurt, "Wind's squad warns me, then opens fire when I will not leave")
			else: check(hurt, "Sky's squad attacks on sight because we are at war")
			G.m().status = "ok"; G.m().hp = 100.0; G.m().erase("down_t")
			for x in M.ai.bots.values(): x.aggro = {}; x.tgt = ""
	if part in ["", "swap"]:
		# swapping
		P.teleport(G.bed_of(G.m())); G.m().pos = P.global_position; await run(1)
		check(G.swap(by.Squirrelflight) == "", "the host becomes Squirrelflight"); check(G.me == by.Squirrelflight and M.ai.bots.has("host") and not M.ai.bots.has(G.me), "and Bramblestar carries on alone")
		G.m().pos = P.global_position; await run(60); for i in 5: await process_frame
		check(G.m().partner == "host", "they are married"); check(P.weapon != "", "she has her weapon")
		check(G.swap(by.Leafstar) == "" and G.m().fac == 1, "the host can even play a rival leader"); for i in 40: await physics_frame
		G.save(); var keep = G.s.duplicate(true); var ld = G._load(); check(ld.play == by.Leafstar, "the save remembers who I am playing")
		check(G.swap("host") == "" and G.me == "host" and G.m().money > 1000000, "and back to Bramblestar with his money")
		# editor
		G.act("person", {"new": "Testy McTest", "fac": 3}); var nid := ""
		for q in G.s.members.values(): if q.fixed == "Testy McTest": nid = q.id
		check(nid != "" and G.s.members[nid].fac == 3 and M.ai.bots.has(nid), "a new person can be added")
		G.act("person", {"id": nid, "name": "Willa", "look": {"hair": "ff0000", "style": "bun"}, "rank": 3, "lines": ["Hello there."]})
		check(G.s.members[nid].fixed == "Willa" and G.s.members[nid].look.hair == "ff0000" and G.s.members[nid].rank == 3, "and changed")
		M.hud.open("People"); await process_frame; M.hud.who = nid; M.hud._show(); await process_frame; M.hud.close()
		var u := 0; G.s.hour = 19.0; await run(120)
		check(M.ai.bots[by.Squirrelflight].goal == "home", "in the evening she is at the mansion")
	DirAccess.remove_absolute(G.save_path); print("FAILS: ", fails); quit()
