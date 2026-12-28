extends SceneTree
var G; var M
func _init() -> void:
	await create_timer(3.0).timeout
	G = root.get_node("G")
	M = load("res://main.tscn").instantiate(); root.add_child(M); await process_frame
	G.toast.connect(func(t): print("client toast: ", t))
	var sn := {}; G.fx.connect(func(k, _d): sn[k] = sn.get(k, 0) + 1)
	G.join_world("127.0.0.1", "Fern", 0)
	var t0 := Time.get_ticks_msec()
	while not M.in_world and Time.get_ticks_msec() - t0 < 8000: await process_frame
	print("client: in world ", M.in_world)
	while not M.player.placed and Time.get_ticks_msec() - t0 < 16000: await process_frame
	print("client: placed ", M.player.placed, " job ", G.m().job.get("name", "none"))
	M.player.teleport(Vector3(12, 31, 9)); await create_timer(3.0).timeout
	print("client: now ", root.get_node("D").full_name(G.m()), " rank ", G.m().rank, "; sees people ", M.people.size(), " host visible ", M.people.has("host"), " heard radio ", M.voice.players.keys(), " speaking ", M.hud.speaking)
	var o = G.s.ops.values().filter(func(x): return x.fac == 0 and x.kind == "air")
	if o.size() > 0: G.act("join", {"op": o[0].id})
	await create_timer(1.2).timeout
	print("client: sees ", G.s.ops.size(), " patrols, joined ", G.m().job.get("name", "nothing"), " doing ", G.s.members.values().filter(func(q): return q.fixed == "Nova Kestrel")[0].get("doing", "?"))
	M.falls = null; var hv = M.vehicles.values().filter(func(v): return v.model == "Attack helicopter")[0]
	print("client: falling helicopter seen at ", int(hv.global_position.y), " wreck state ", hv.hurt_l)
	print("client: falling air war: missiles seen ", sn.get("msl", 0), " bombs ", sn.get("bomb", 0), " flares ", sn.get("flares", 0), " traffic ", M.vehicles.keys().filter(func(k): return k.begins_with("ts")).size())
	var near = G.s.members.values().filter(func(x): return x.bot and x.fac == 0 and not x.named and x.job.is_empty() and x.rank <= 1 and x.status == "ok")
	near.sort_custom(func(x, y): return near.filter(func(z): return z.pos.distance_to(x.pos) < 80).size() > near.filter(func(z): return z.pos.distance_to(y.pos) < 80).size())
	M.player.teleport(near[0].pos + Vector3(3, 0.5, 0)); await create_timer(1.5).timeout
	G.act("squad", {"o": "call"}); G.act("gunmod", {"w": G.m().weapons.keys()[0], "fin": "Desert"}); await create_timer(1.5).timeout
	print("client: squad refused or called, patrols ", G.s.members.values().filter(func(x): return x.get("sq", "") == G.me).size(), " soldiers follow, paint ", G.m().get("mods", {}))
	M.player.teleport(G.s.members.host.pos + Vector3(2, 0.3, 0)); await create_timer(1.6).timeout
	var mine: int = G.s.members.host.weapons.get("M9", 0); G.act("bar", {"i": 4, "it": "M9"}); G.act("give", {"id": "host", "it": "M9"}); await create_timer(1.2).timeout
	print("client: squad give: host pistol rounds ", mine, " to ", G.s.members.host.weapons.get("M9", 0), ", I still have it ", G.m().weapons.has("M9"), ", bar ", G.bar_of(G.m()))
	G.act("quit"); var jet = G.s.vehicles.values().filter(func(v): return v.model == "Fighter jet" and v.fac == 0 and not M.occupied(v.id))[0]
	M.player.teleport(jet.pos + Vector3(4, 0.4, 0)); await create_timer(1.5).timeout; M.ask_seat(jet.id); await create_timer(1.0).timeout
	var hw: Vector2 = root.get_node("W").sites[0].c + root.get_node("W").in_base(0, "air", Vector2(-470 * load("res://scripts/tower.gd").active(0), -298)); if M.player.veh: M.player.veh.global_position = root.get_node("W").at(hw, 1.2)
	M.atc.fac = 0; M.atc.state = "hold"; M.atc.call_tower(); await create_timer(2.5).timeout # as if parked at the hold line
	print("client: falling tower answered, state ", M.atc.state, " seated ", M.player.veh != null, " heard ", M.atc.lines.map(func(l): return l.text))
	G.act("rank", {"id": "host", "rank": 0}); G.act("pay", {"id": G.me, "n": 9999}); await create_timer(1.0).timeout
	print("client: cheats refused ", G.s.members.host.rank == 5 and G.m().money < 9000)
	quit()
