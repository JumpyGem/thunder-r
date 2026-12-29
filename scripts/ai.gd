class_name AI
extends Node
## Runs every computer soldier, civilian and driver. Host only.

var main: Node
var bots := {}
var civ := {}
var cars := {}
var traffic := Traffic.new()
var rng := RandomNumberGenerator.new()
var spawn_t := 0.0
var nextid := 1
var raiders: Array = []
var slow := 0
var police := Police.new()
var border: Border
var roster: Roster
var tac := Tactics.new()

func start() -> void:
	rng.randomize()
	police.main = main
	tac.ai = self; tac.main = main; tac.start()
	traffic.main = main
	if G.s.has("arena"): border = Border.new(); border.ai = self; border.main = main; roster = Roster.new(); roster.ai = self; roster.main = main; return
	border = Border.new(); border.ai = self; border.main = main; border.start()
	for id in G.s.members.keys(): if G.s.members[id].has("post"): G.s.members.erase(id) # soldiers out at the front are called up again when somebody is near
	for id in G.s.members: if G.s.members[id].bot: add_bot(id)
	roster = Roster.new(); roster.ai = self; roster.main = main; roster.start()

func add_bot(id: String) -> void:
	var q: Dictionary = G.s.members[id]
	var b: Dictionary = W.base_of(q.fac)
	var bi = rng.randi() % b.buildings.size()
	var p: Vector2 = b.c + b.buildings[bi].front
	bots[id] = {"id": id, "pos": Vector3(p.x, b.h + 0.1, p.y), "yaw": rng.randf() * TAU, "anim": 0, "path": PackedVector2Array(), "i": 0, "t": rng.randf() * 6, "goal": "", "bi": bi, "veh": "", "tgt": "", "fire": 0.0, "scan": rng.randf(), "aggro": {}, "mv": 0.0, "low": false, "talk": 0.0, "active": false, "raid": false, "heal": "", "spd": 1.45}
	q.pos = bots[id].pos

func reassign(id: String) -> void:
	if bots.has(id): bots[id].t = 0; bots[id].goal = ""; bots[id].path = PackedVector2Array()

func revived(id: String) -> void:
	if bots.has(id): bots[id].anim = 0; bots[id].t = 1

func players() -> Array:
	var o := []
	for q in G.s.members.values(): if not q.bot and (q.on or q.id == G.me): o.append(q)
	return o

func tick(dt: float) -> void:
	if G.s.has("arena"): return
	var ps := players()
	traffic.tick(dt)
	for id in bots.keys():
		if not bots.has(id): continue # fell earlier this frame
		var b: Dictionary = bots[id]
		var q: Dictionary = G.s.members.get(id, {})
		if q.is_empty(): bots.erase(id); continue
		b.active = false; var gap := INF
		for p in ps: gap = minf(gap, p.pos.distance_squared_to(b.pos))
		b.gap = gap
		for p in ps: if absf(p.pos.x - b.pos.x) < 1750 and absf(p.pos.z - b.pos.z) < 1750: b.active = true; break
		if not b.active and b.veh == "" and not b.raid and q.job.is_empty() and not b.has("op") and not b.has("chute") and not b.has("party"): continue
		# soldiers going about their day far from every player take fewer, longer steps
		b.late = b.get("late", randf() * 0.08) + dt
		if gap > 2500.0 and b.late < (0.1 if gap > 14400.0 else 0.04) and b.veh == "" and b.tgt == "" and not b.raid and b.heal == "" and not b.has("chute") and not b.has("op") and not q.has("sq"): continue
		var step: float = b.late; b.late = 0.0
		_bot(b, q, step)
		q.pos = b.pos
	tac.tick(dt)
	border.tick(ps, dt)
	roster.tick(dt)
	_town(ps, dt)
	police.tick(dt, ps)

func _walk(b: Dictionary, dt: float, run := false) -> bool:
	if b.i >= b.path.size(): return true
	var p := Vector2(b.pos.x, b.pos.z)
	var g: Vector2 = b.path[b.i]
	var d := g - p
	var sp: float = b.get("fast", 4.6) if run else b.spd
	if d.length() < sp * dt + 0.15:
		b.i += 1
		p = g
		if b.i >= b.path.size(): b.anim = 0
	else:
		p += d.normalized() * sp * dt
		b.yaw = atan2(-d.x, -d.y)
		b.anim = 2 if run else 1
	var smp := W.sample(p) if not b.has("flat") or b.raid else Vector4(b.flat, 0, 0, 0)
	b.pos = Vector3(p.x, smp.x + 0.12, p.y)
	return b.i >= b.path.size()

func _go(b: Dictionary, f: int, bi: int) -> void:
	var s: Dictionary = W.base_of(f)
	var fl: int = W.field_at(Vector2(b.pos.x, b.pos.z), -1)
	if fl >= 5: # still at the air station: in through the nearest door, then a lift home
		var st: Dictionary = W.base_of(fl); var at := Vector2(b.pos.x, b.pos.z); var door := Vector2.ZERO; var fd := INF
		for x in st.buildings: if x.type != "hangar" and (st.c + x.front).distance_to(at) < fd: fd = (st.c + x.front).distance_to(at); door = st.c + x.front
		if fd > 3.0 and _seen(b.pos, 70.0): b.path = PackedVector2Array([at, door]); b.i = 0; b.bi = bi; b.flat = st.h; return
		var h: Vector2 = s.c + s.buildings[bi].front; b.pos = Vector3(h.x, s.h + 0.12, h.y)
	b.path = W.route(s, Vector2(b.pos.x, b.pos.z), bi)
	if b.path.size() > 1:
		var l: Vector2 = b.path[b.path.size() - 1]
		if s.buildings[bi].type == "mess": b.path.append(l.lerp(s.c + s.buildings[bi].lp, rng.randf_range(0.1, 1.1)))
	b.i = 0
	b.bi = bi
	b.flat = s.h

func _pick(f: int, types: Array) -> int:
	var l := []
	var bs: Array = W.base_of(f).buildings
	for i in bs.size(): if bs[i].type in types: l.append(i)
	return l[rng.randi() % l.size()]

## Out of a stricken aircraft and down by parachute.
func bail(id: String) -> void:
	if not bots.has(id): return
	var b: Dictionary = bots[id]
	var v: Dictionary = G.s.vehicles.get(b.veh, {})
	if v.is_empty(): return
	var f := Vector3(-sin(v.yaw), 0, -cos(v.yaw))
	main.bot_seat(id, b.veh, false)
	main.falls.left(b.veh, f * b.get("vs", 0.0))
	b.pos = v.pos + Vector3(cos(v.yaw), 0, -sin(v.yaw)) * 4.0; b.veh = ""; b.goal = ""; b.path = PackedVector2Array(); b.i = 0; b.erase("vyaw")
	b.chute = f * minf(b.get("vs", 0.0), 20.0) * 0.5; b.t = 4.0

func _bot(b: Dictionary, q: Dictionary, dt: float) -> void:
	if b.has("chute"):
		b.chute = b.chute.lerp(Vector3.ZERO, dt * 0.15)
		b.pos += (b.chute + Vector3(0, -5.5, 0)) * dt; b.anim = Person.CHUTE
		var gh := W.height(Vector2(b.pos.x, b.pos.z)) + 0.12
		if b.pos.y <= gh: b.pos.y = gh; b.anim = 0; b.erase("chute"); b.t = 8.0
		return
	if q.status == "down":
		b.anim = 4
		b.t -= dt
		if b.t <= 0:
			var h := _pick(q.fac, ["hospital"])
			var s: Dictionary = W.base_of(q.fac)
			var p: Vector2 = s.c + s.buildings[h].front
			b.pos = Vector3(p.x, s.h + 0.1, p.y); b.flat = s.h
			q.status = "ok"; q.hp = 100.0; b.anim = 0; b.goal = ""; b.raid = false; b.path = PackedVector2Array(); b.t = 5
		return
	b.scan -= dt
	if b.scan <= 0:
		b.scan = 0.45 + rng.randf() * 0.2
		if b.veh == "" and not b.has("ride"): _scan(b, q)
	if b.tgt != "" and b.veh == "" and not b.has("ride"): tac.fight(b, q, dt); return
	if b.get("run", 0.0) > 0: b.run -= dt; _walk(b, dt, true); return
	if b.get("quit", false): tac._withdraw(b, dt); return
	if b.heal != "": _heal(b, q, dt); return
	if b.veh != "": _drive(b, q, dt); return
	if b.has("party"): main.fun.guest(b, dt); return
	if b.talk > 0: _chat(b, dt); return
	if q.has("sq"): tac.follow(b, q, dt); return
	if q.has("squad") and q.job.is_empty() and border.march(b, q, dt): return
	if q.has("surp") and main.surprise.bot(b, q, dt): return
	if q.has("post") and main.front.bot(b, q, dt): return
	if not _walk(b, dt, b.raid or b.has("op")): return
	if b.has("op"): roster.bot(b, q, dt); return
	b.t -= dt
	if b.goal == "sleep" and G.s.hour > 6 and G.s.hour < 21.5: b.t = 0
	if b.t > 0:
		if b.goal == "guard" and rng.randf() < dt * 0.2: b.yaw += rng.randf_range(-1, 1)
		return
	_decide(b, q)

## Someone wants a word: stop, turn round and stay put until they are done.
func hail(id: String, by: Dictionary, sec: float) -> bool:
	var b: Dictionary = bots.get(id, civ.get(id, {}))
	if b.is_empty() or b.pos.distance_to(by.pos) > 7.0: return false
	if bots.has(id) and (b.has("chute") or b.veh != "" or b.tgt != "" or b.heal != "" or b.goal == "bed" or b.has("ride") or G.s.members[id].status != "ok"): return false
	if sec > 0 and b.get("talk", 0.0) <= 0: b.greet = 1.5 if bots.has(id) and G.allied(by.fac, G.s.members[id].fac) and by.rank > G.s.members[id].rank else 0.0
	b.talk = sec; b.to = by.id
	if sec <= 0: b.anim = 0
	return true

func _chat(b: Dictionary, dt: float) -> void:
	b.talk -= dt
	b.greet = b.get("greet", 0.0) - dt
	var o: Dictionary = G.s.members.get(b.to, {})
	if o.is_empty() or o.pos.distance_to(b.pos) > 9.0: b.talk = 0.0; b.anim = 0; return
	var d: Vector3 = o.pos - b.pos
	b.yaw = atan2(-d.x, -d.z)
	b.anim = Person.SALUTE if b.greet > 0 else Person.TALK
	if b.talk <= 0: b.anim = 0

func _decide(b: Dictionary, q: Dictionary) -> void:
	var h: float = G.s.hour
	if b.raid: b.t = 5; return
	if q.job.is_empty():
		if q.get("home", "") == "mansion" and (h >= 17 or h < 9): _at_home(b, q); return
		var bs: Dictionary = W.base_of(q.fac)
		var off: Vector2 = (Vector2(b.pos.x, b.pos.z) - bs.c).abs() - bs.half
		if maxf(off.x, off.y) > 300: # a long way from base with nothing to do: head back once nobody is watching
			b.t = 5; b.goal = ""
			if not _seen(b.pos, 90): var bi := _pick(q.fac, ["hq", "mess"]); var dp: Vector2 = bs.c + bs.buildings[bi].front; b.pos = Vector3(dp.x, bs.h + 0.12, dp.y); b.flat = bs.h; b.path = PackedVector2Array(); b.bi = bi
			return
	if b.goal == "bed": # get out of bed onto the floor
		var bd: Dictionary = W.base_of(q.fac)
		var pp: Vector2 = bd.c + bd.buildings[b.bi].door
		b.pos = Vector3(pp.x, bd.h + 0.12, pp.y); b.anim = 0
	if not q.job.is_empty():
		var st: Dictionary = q.job.steps[q.job.step]
		if b.goal == "work":
			b.goal = ""
			q.pos = st.pos
			G._step(q)
			if q.job.is_empty(): b.t = 4; return
			st = q.job.steps[q.job.step]
		var base: Dictionary = W.base_of(q.fac)
		var d = (Vector2(st.pos.x, st.pos.z) - base.c).abs() - base.half
		if d.x < 10 and d.y < 10:
			var best := 0
			var bd := INF
			for i in base.buildings.size():
				var e: float = (base.c + base.buildings[i].lp).distance_to(Vector2(st.pos.x, st.pos.z))
				if e < bd: bd = e; best = i
			if bd < 20: _go(b, q.fac, best)
			else:
				_go(b, q.fac, best)
				if b.path.size() > 2: b.path.resize(b.path.size() - 2)
				b.path.append(Vector2(st.pos.x, st.pos.z))
			b.goal = "work"
			b.t = float(st.n) + 3.0
		else: _take_vehicle(b, q, Vector2(st.pos.x, st.pos.z))
		return
	if h >= 21.5 or h < 6:
		if q.id.hash() % 5 == 0: _guard(b, q); return
		if b.goal == "sleep":
			var s: Dictionary = W.base_of(q.fac)
			var bl: Dictionary = s.buildings[b.bi]
			var beds := Buildings.get_kit(bl.type, q.fac, bl.v).furn_log.filter(func(x): return x.kind in ["bed", "bigbed", "bunk"])
			if beds.size() > 0:
				var u: Dictionary = beds[absi(q.id.hash()) % beds.size()]
				b.pos = W.building_xf(s, bl) * Vector3(u.x, 0.42, u.z - 0.75); b.yaw = bl.rot + deg_to_rad(u.deg) + PI; b.anim = Person.SLEEP
			b.goal = "bed"
			b.t = fposmod(6.0 - h, 24.0) / 24.0 * G.DAY_SECONDS + rng.randf() * 40
			return
		b.goal = "sleep"
		_go(b, q.fac, q.house if q.house >= 0 else _pick(q.fac, ["barracks"]))
		b.t = 1
		return
	if (int(h) in [7, 12, 18]) and b.goal != "eat":
		b.goal = "eat"; _go(b, q.fac, _pick(q.fac, ["mess"])); b.t = rng.randf_range(25, 60); return
	var r := rng.randf()
	if r < 0.1 and b.active: 
		var road: Dictionary = W.roads[W.patrol[q.fac]]
		if q.role in ["Pilot", "Tank crew", "Scout", "Infantry"] and _take_vehicle(b, q, road.pts[rng.randi() % road.pts.size()]): return
	if r < 0.3: _guard(b, q); return
	b.goal = "duty"
	var by := {"Medic": ["hospital"], "Pilot": ["hangar", "tower"], "Tank crew": ["garage"], "Engineer": ["garage", "missile", "storehouse"], "Scout": ["hq", "armoury"], "Commander": ["hq", "armoury", "hospital"], "Spy": ["hq"]}
	_go(b, q.fac, _pick(q.fac, by.get(q.role, ["yard", "range", "armoury", "storehouse"]) if rng.randf() < 0.65 else ["mess", "barracks", "yard", "storehouse", "hq", "hospital", "range"]))
	b.t = rng.randf_range(15, 60)

func _seen(p: Vector3, r: float) -> bool: return players().any(func(o): return o.pos.distance_to(p) < r)

## Evenings, nights and early mornings at the mansion.
func _at_home(b: Dictionary, q: Dictionary) -> void:
	var s: Dictionary = W.sites.filter(func(x): return x.type == "mansion")[0]
	var bl: Dictionary = s.buildings[0]
	var gate: Vector2 = s.c + bl.front
	if Vector2(b.pos.x, b.pos.z).distance_to(s.c) > 120:
		b.t = 4
		if _seen(b.pos, 45): return
		var way := gate; var far := 0.0 # come up the drive from whichever end nobody is standing at
		for st in s.streets:
			for e in [st[0], st[1]]:
				var near := INF
				for o in players(): near = minf(near, (s.c + e).distance_to(Vector2(o.pos.x, o.pos.z)))
				if near > far: far = near; way = s.c + e
		if far < 25: return
		b.pos = Vector3(way.x, s.h + 0.12, way.y); b.flat = s.h; b.goal = "home"; b.t = 20
		b.path = W.route(s, way, 0, false); b.i = 0; return
	b.flat = s.h; b.i = 0
	var h: float = G.s.hour
	if h >= 22 or h < 6:
		var bed: Vector3 = W.find_points("sleep", s.idx)[0].pos
		if b.goal != "bed" and not _seen(bed, 14): b.pos = bed; b.anim = Person.IDLE
		b.goal = "home"; b.t = 20; return
	b.goal = "home"; b.t = rng.randf_range(15, 45)
	var door: Vector2 = s.c + bl.door
	if Vector2(b.pos.x, b.pos.z).distance_to(gate) > 40 or absf(b.pos.y - s.h) > 1.5: b.pos = Vector3(gate.x, s.h + 0.12, gate.y)
	b.path = PackedVector2Array([gate, door]) if rng.randf() < 0.5 else PackedVector2Array([gate, gate + (gate - door).normalized().rotated(rng.randf_range(-0.9, 0.9)) * rng.randf_range(2, 7)])

func _guard(b: Dictionary, q: Dictionary) -> void:
	var s: Dictionary = W.base_of(q.fac)
	b.goal = "guard"
	var g: AStar2D = s.graph
	var e: Vector2 = s.gates[rng.randi() % 2]
	b.path = PackedVector2Array()
	var post := e * 0.985 + e.normalized().orthogonal() * (7.0 if rng.randf() < 0.5 else -7.0)
	b.path = W.pavement(s, g.get_point_path(g.get_closest_point(Vector2(b.pos.x, b.pos.z) - s.c), g.get_closest_point(e)), post)
	b.path.append(s.c + post)
	b.i = 0; b.flat = s.h
	b.t = rng.randf_range(60, 150)

# ------------------------------------------------------------ fighting
func hostile(b: Dictionary, q: Dictionary, o: Dictionary) -> float:
	if o.fac == q.fac or o.status != "ok": return 0.0
	if b.aggro.has(o.id): return 130.0
	if G.allied(q.fac, o.fac): return 0.0
	var s: Dictionary = W.base_of(q.fac)
	var d: Vector2 = (Vector2(o.pos.x, o.pos.z) - s.c).abs() - s.half
	var inside := d.x < 4 and d.y < 4
	var war = G.at_war(q.fac, o.fac)
	if not inside and not war: return 0.0
	var a: int = o.get("anim", 1)
	var r := 55.0 if inside else 75.0
	if a == 5: r *= 0.3
	elif a in [0, 1]: r *= 0.75
	if G.s.hour > 20.5 or G.s.hour < 5.5: r *= 0.6
	return r

func _scan(b: Dictionary, q: Dictionary) -> void:
	var best := ""
	var bd := INF
	for o in G.s.members.values():
		if o.fac == q.fac or (o.bot and not (bots.has(o.id) and (bots[o.id].active or bots[o.id].raid))): continue
		var d: float = o.pos.distance_to(b.pos)
		if d > 130 or d > bd: continue
		var r := hostile(b, q, o)
		if d > r or r <= 0: continue
		if b.tgt == "" and d > 9:
			var to := atan2(-(o.pos.x - b.pos.x), -(o.pos.z - b.pos.z))
			if absf(angle_difference(b.yaw, to)) > 1.25: continue
		if not tac.sees(b.pos, o.pos, o.get("anim", 1) in [5, 15]): continue
		best = o.id; bd = d
	if best != "" and b.tgt == "":
		for c in bots.values():
			if c.id != b.id and c.active and G.s.members[c.id].fac == q.fac and c.pos.distance_to(b.pos) < 45: c.aggro[best] = 25.0
	b.see = best != ""
	if best != "":
		if b.tgt != best and b.tgt != "" and b.has("tm"): b.aim = minf(b.get("aim", 0.0), 0.6)
		tac.spot(b, q, best, G.s.members[best].pos); b.tgt = best
	for k in b.aggro.keys():
		b.aggro[k] -= 0.55
		if b.aggro[k] <= 0: b.aggro.erase(k)
	if best == "" and b.tgt == "" and b.heal == "":
		for o in G.s.members.values():
			if o.fac == q.fac and o.status == "down" and o.pos.distance_to(b.pos) < (300.0 if q.role == "Medic" else 40.0) and (not o.bot or q.role == "Medic"):
				if not bots.values().any(func(c): return c.heal == o.id): b.heal = o.id; b.t = 4.0; break

func _heal(b: Dictionary, q: Dictionary, dt: float) -> void:
	var o: Dictionary = G.s.members.get(b.heal, {})
	if o.is_empty() or o.status != "down": b.heal = ""; b.path = PackedVector2Array(); b.t = 2; return
	var p := Vector2(o.pos.x, o.pos.z)
	if Vector2(b.pos.x, b.pos.z).distance_to(p) > 1.8:
		b.path = PackedVector2Array([p]); b.i = 0; b.erase("flat")
		_walk(b, dt, true)
	else:
		b.anim = 5; b.t -= dt
		if b.t <= 0: G._do(q, "revive", {"id": b.heal}); b.heal = ""; b.t = 2

func attacked(id: String, by: String) -> void:
	if not bots.has(id): return
	for c in bots.values():
		if c.active and G.s.members[c.id].fac == G.s.members[id].fac and c.pos.distance_to(bots[id].pos) < 60: c.aggro[by] = 40.0
	tac.hurt(id, by)

func start_raid(f: int) -> void:
	var th: Dictionary = W.base_of(0)
	var n := 0
	var side := 1.0 if f != 2 else -1.0
	for id in bots:
		var q: Dictionary = G.s.members[id]
		if q.fac != f or q.named or q.has("squad") or q.has("post") or q.has("sq") or bots[id].has("op") or q.status != "ok" or n >= 6: continue
		var b: Dictionary = bots[id]
		var p: Vector2 = th.c + Vector2(side * (900 + n * 3), 12 + n * 2.5)
		b.pos = W.at(p, 0.1); b.raid = true; b.wing = n % 2; b.quit = false; b.bombs = 1; b.fix = 1; b.rounds = 30; b.erase("tm"); b.goal = "raid"; b.tgt = ""; b.veh = ""; b.anim = 0
		_raid_path(b)
		n += 1
	if n > 0: G.say("Raid! %s soldiers are coming at the %s gate!" % [D.FACTIONS[f].name, "east" if side > 0 else "west"], 0)

func _raid_path(b: Dictionary) -> void:
	var th: Dictionary = W.base_of(0)
	var goal: Vector2 = th.c + Vector2(-40, 0)
	if b.get("wing", 0) == 1: # the second half goes for the workshops and stores
		for x in th.buildings: if x.type in ["armoury", "garage"]: goal = th.c + x.street; break
	b.path = W.path(Vector2(b.pos.x, b.pos.z), goal)
	b.i = mini(1, b.path.size()); b.erase("flat")

# ------------------------------------------------------------ driving and flying
func _take_vehicle(b: Dictionary, q: Dictionary, to: Vector2) -> bool:
	var kinds: Array = {"Pilot": ["heli"], "Tank crew": ["tank"]}.get(q.role, ["car"])
	if not q.job.is_empty(): kinds = ["heli"] if q.job.name in ["Air recon", "Helicopter rescue"] else ["car"]
	if q.job.is_empty() and "heli" in kinds: # just for something to do: not with the last helicopter on the pads
		if G.s.vehicles.values().filter(func(v): return v.fac == q.fac and v.owner == "" and v.hp > 0 and D.VEHICLES[v.model].kind == "heli" and not main.occupied(v.id) and not roster.reserved(v.id)).size() < 2: b.t = 8; return false
	for v in G.s.vehicles.values():
		if v.fac != q.fac or v.owner != "" or (v.model == "Ambulance" and (q.job.is_empty() or q.job.name != "Ambulance call")) or not D.VEHICLES[v.model].kind in kinds: continue
		if main.occupied(v.id) or roster.reserved(v.id) or v.has("fail") or v.pos.distance_to(v.home) > 6 or v.hp <= 0: continue
		b.veh = v.id; b.goal = "drive"
		b.home = v.home; b.to = to; b.back = false
		_plan(b, v, to)
		b.vs = 0.0
		main.bot_seat(b.id, v.id, true)
		return true
	b.t = 8
	return false

func _plan(b: Dictionary, v: Dictionary, to: Vector2) -> void:
	if D.VEHICLES[v.model].kind == "heli": b.path = PackedVector2Array([to])
	else:
		b.path = W.path(Vector2(v.pos.x, v.pos.z), to)
		if b.back: b.path.append(Vector2(b.home.x, b.home.z))
	b.i = 0

## One step of a helicopter flight. Returns [arrived, attitude].
func hover(b: Dictionary, v: Dictionary, g: Vector2, home: bool, top: float, dt: float) -> Array:
	var p := Vector2(v.pos.x, v.pos.z)
	var d := g - p
	var land: bool = home and d.length() < 1.2
	var gh := W.height(p)
	var ahead := maxf(gh, W.height(p + d.normalized() * minf(d.length(), 130.0))) # climbs before the hill, not at it
	var alt := gh + 0.3 if land else ahead + 95.0
	var low: float = v.pos.y - gh
	var y := move_toward(v.pos.y, alt, dt * (clampf(low * 0.35, 0.8, 7.0) if land else 9.0))
	b.vs = move_toward(b.vs, (clampf(d.length() * 0.35, 1.0, top) if low > 25 and not land else 0.0), dt * 7)
	var ly: float = b.yaw
	var want: float = v.hyaw if land else (atan2(-d.x, -d.y) if d.length() > 4 else b.yaw)
	b.yaw = rotate_toward(b.yaw, want, dt * 0.9)
	p += (Vector2(-sin(b.yaw), -cos(b.yaw)) if d.length() > 60 and b.vs > 12 else d.normalized()) * minf(b.vs * dt, d.length())
	v.pos = Vector3(p.x, y, p.y); v.yaw = b.yaw
	b.bank = lerpf(b.get("bank", 0.0), clampf(angle_difference(ly, b.yaw) / maxf(dt, 0.001) * b.vs / 42.0, -1, 1) * 0.3, minf(1, dt * 2))
	b.tilt = lerpf(b.get("tilt", 0.0), -b.vs / 42.0 * 0.22, minf(1, dt * 2))
	var rot := Basis.from_euler(Vector3(b.tilt, b.yaw, b.bank)).get_rotation_quaternion()
	b.pos = v.pos
	main.move_vehicle(v.id, v.pos, rot, b.vs)
	return [(land and absf(y - alt) < 0.4) or (not home and d.length() < (140.0 if b.vs > 25 else 60.0)), rot]

func _drive(b: Dictionary, q: Dictionary, dt: float) -> void:
	var v: Dictionary = G.s.vehicles.get(b.veh, {})
	if v.is_empty() or v.hp <= 0: b.veh = ""; b.t = 3; return
	if v.has("fail") and Falls.flying(v): bail(b.id); return
	if b.has("op"): roster.drive(b, q, v, dt); return
	if b.path.is_empty(): b.back = true; _plan(b, v, Vector2(b.home.x, b.home.z)) # orders changed on the way: bring it home
	var sp: Dictionary = D.VEHICLES[v.model]
	var end := false
	var rot := Quaternion.IDENTITY
	if sp.kind == "heli":
		var g: Vector2 = b.path[0]
		var hv := hover(b, v, g, b.back, 42.0, dt)
		end = hv[0]; rot = hv[1]
	else:
		var e := {"pos": v.pos, "yaw": b.get("vyaw", v.yaw), "path": b.path, "i": b.i, "vs": b.vs}
		var ib: bool = W.sample(Vector2(v.pos.x, v.pos.z)).w >= 0
		end = traffic.follow(v.id, v.model, e, minf(sp.top * 0.62, 10.5 if ib else 19.0), dt)
		v.pos = e.pos; b.vyaw = e.yaw; b.i = e.i; b.vs = e.vs
		rot = Basis.from_euler(Vector3(e.get("pitch", 0.0), e.yaw, 0)).get_rotation_quaternion()
	v.yaw = rot.get_euler().y
	b.pos = v.pos
	main.move_vehicle(v.id, v.pos, rot, b.vs)
	if not end: return
	if not b.back:
		if not q.job.is_empty():
			q.pos = q.job.steps[q.job.step].pos
			G._step(q)
			if not q.job.is_empty():
				var st: Vector3 = q.job.steps[q.job.step].pos
				var bs: Dictionary = W.base_of(q.fac)
				if Vector2(st.x, st.z).distance_to(bs.c) > 700: _plan(b, v, Vector2(st.x, st.z)); return
		b.back = true
		_plan(b, v, Vector2(b.home.x, b.home.z))
	else:
		v.pos = b.home; v.yaw = v.hyaw
		main.move_vehicle(v.id, v.pos, Quaternion(Vector3.UP, v.hyaw), 0)
		main.bot_seat(b.id, v.id, false)
		b.erase("vyaw")
		b.veh = ""; b.goal = ""; b.t = 3; b.pos = Vector3(b.home.x + 3, W.base_of(q.fac).h + 0.1, b.home.z); b.path = PackedVector2Array()

# ------------------------------------------------------------ townsfolk and traffic
func _town(ps: Array, dt: float) -> void:
	spawn_t -= dt
	if spawn_t <= 0:
		spawn_t = 0.6
		for p in ps:
			var pp := Vector2(p.pos.x, p.pos.z)
			for s in W.sites:
				if not s.type in ["town", "airport"] or s.c.distance_to(pp) > 480: continue
				var n := 0
				for c in civ.values(): if c.site == s.idx: n += 1
				if n < 22:
					var bi = rng.randi() % s.buildings.size()
					var q: Vector2 = s.c + s.buildings[bi].front
					var id := "c%d" % nextid
					nextid += 1
					civ[id] = {"id": id, "site": s.idx, "pos": Vector3(q.x, s.h + 0.12, q.y), "yaw": 0.0, "anim": 0, "path": PackedVector2Array(), "i": 0, "t": rng.randf() * 3, "flat": s.h, "raid": false, "spd": rng.randf_range(1.1, 1.6), "flee": 0.0}
			var near := 0
			for c in cars.values(): if c.pos.distance_to(p.pos) < 900: near += 1
			if near < 9 and not main.fun.closed(pp): _spawn_car(pp)
		for id in civ.keys(): if not ps.any(func(p): return p.pos.distance_to(civ[id].pos) < 650): civ.erase(id)
		for id in cars.keys(): if not ps.any(func(p): return p.pos.distance_to(cars[id].pos) < 1100): cars.erase(id)
	for c in civ.values():
		c.flee = maxf(0, c.flee - dt)
		if c.get("talk", 0.0) > 0 and c.flee <= 0 and c.anim != 4: _chat(c, dt); continue
		if _walk(c, dt, c.flee > 0):
			c.t -= dt
			if c.t <= 0:
				var s: Dictionary = W.sites[c.site]
				c.path = W.route(s, Vector2(c.pos.x, c.pos.z), rng.randi() % s.buildings.size()); c.i = 0; c.t = rng.randf_range(4, 25)
	for id in cars.keys():
		var c: Dictionary = cars[id]
		var here := Vector2(c.pos.x, c.pos.z)
		c.late = c.get("late", 0.0) + dt; c.look = c.get("look", 0.0) - dt
		c.skip = c.late < 0.035 and ps.all(func(p): return p.pos.distance_squared_to(c.pos) > 40000.0)
		if c.skip: continue
		var step: float = c.late; c.late = 0.0
		if c.look <= 0.0: c.look = 0.4; c.top = 10.0 if W.sites.any(func(s): return s.c.distance_to(here) < 260) else 21.0
		if not traffic.follow(id, c.model, c, c.top, step): continue
		var ds := W.sites.filter(func(s): return s.type == "town" and s.c.distance_to(here) > 500 and s.c.distance_to(here) < 16000) # arrived: off to somewhere else
		var to: Dictionary = ds[rng.randi() % ds.size()]
		c.path = W.path(here, to.c + to.gates[0] * 0.4); c.i = 1
		if c.path.size() < 4: cars.erase(id)

## What drives around the island, and how common each is.
const TRAFFIC := {"Hopper": 9, "Marlowe Estate": 8, "Pip": 6, "Volta": 5, "Taxi": 6, "Drover": 5, "Ridgeback": 5, "Parcel van": 5, "Hauler lorry": 3, "City bus": 4, "Dash 50": 3, "Kestrel 600": 2, "Outrider": 2, "Hopper RS": 2, "Cielo Spyder": 2, "Brawler 70": 2, "Regent": 1, "Ice cream van": 2, "Vantiro GT": 1, "Manta 427": 1}
func _pick_car() -> String:
	var all := TRAFFIC.keys().filter(func(m): return Vehicle.is_ready(m))
	if all.is_empty(): return "Hopper"
	var n := 0
	for m in all: n += TRAFFIC[m]
	var r := rng.randi() % n
	for m in all:
		r -= TRAFFIC[m]
		if r < 0: return m
	return "Hopper"

func _spawn_car(near: Vector2) -> void:
	for tries in 6:
		var a := near + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(250, 700)
		var id0 := W.nav.get_closest_point(a)
		var p := W.nav.get_point_position(id0)
		if p.distance_to(near) < 160 or p.distance_to(near) > 850: continue
		var smp := W.sample(p)
		if smp.z == W.R_DIRT and smp.y < 1: continue
		var si := int(smp.w)
		if si >= 0 and W.sites[si].type != "town": continue
		var ds := W.sites.filter(func(s): return s.type == "town" and s.c.distance_to(p) > 300 and s.c.distance_to(p) < 16000)
		var to: Dictionary = ds[rng.randi() % ds.size()]
		var path := W.path(p, to.c + to.gates[0] * 0.4)
		if path.size() < 4: continue
		var id := "t%d" % nextid
		nextid += 1
		var dir := (path[1] - path[0]).normalized()
		p += Traffic._right(dir) * 2.5
		if not traffic.free_at(p, 16.0): continue
		cars[id] = {"id": id, "pos": W.at(p, 0.1), "yaw": atan2(-dir.x, -dir.y), "path": path, "i": 1, "vs": 8.0, "pitch": 0.0, "model": _pick_car()}
		return
