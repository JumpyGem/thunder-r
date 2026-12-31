extends Node
## Shared world state, rules and networking. The host owns the truth; everyone else asks via act().

signal changed
signal toast(text: String)
signal fx(kind: String, d: Dictionary)
signal joined
signal left(reason: String)

const PORT := 24585
var port := 24685 if "-s" in OS.get_cmdline_args() else PORT # tests keep away from a real game on the same PC
const DAY_SECONDS := 2700.0
const MAPN := 96
const MCELL := 500.0
var s := {}
var me := ""                 # my member id
var pids := {}               # peer id -> member id (host)
var online := false
var is_host := false
var main: Node = null        # set by main.gd
var dirty := false
var send_t := 0.0
var save_t := 0.0
var save_path := "user://world.save"
var rng := RandomNumberGenerator.new()

var codes := Codes.new()   # lets friends join with a short code

func _ready() -> void:
	rng.randomize(); add_child(codes)
	codes.lost.connect(func(): multiplayer.multiplayer_peer = null; online = false; left.emit("The connection to the host was lost."))
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.peer_connected.connect(_steady)
	multiplayer.connected_to_server.connect(func(): _hello.rpc_id(1, _uuid(), pending_name, pending_fac))
	multiplayer.connection_failed.connect(func(): left.emit("Could not reach that host."))
	multiplayer.server_disconnected.connect(func(): online = false; left.emit("The host closed the world."))

## ENet drops voice and movement packets when latency wobbles (for example while loading). Never do that.
func _steady(pid: int) -> void:
	var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if p and p.get_peer(pid): p.get_peer(pid).throttle_configure(5000, 32, 0)

var pending_name := ""
var pending_fac := 0

func _uuid() -> String:
	var p := "user://identity.txt"
	if FileAccess.file_exists(p): return FileAccess.get_file_as_string(p)
	var u := "p%d%d" % [Time.get_unix_time_from_system() * 1000, rng.randi()]
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(u)
	return u

func m() -> Dictionary: return s.members.get(me, {}) if s.has("members") else {}

# ------------------------------------------------------------ starting a world
func has_save() -> bool: return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")

## The 10 against 10 dogfight: a world of its own that is never saved.
func host_arena(net: bool, goal: int, lv: int, jet: String, mode := 0) -> String:
	new_world()
	s.arena = {"goal": goal, "lv": lv, "mode": mode}; s.v = 99; s.hour = [9.0, 13.0, 17.2][rng.randi() % 3]; s.weather = 0; s.vehicles = {}
	var h: Dictionary = s.members.host
	h.role = "Pilot"; h.jet = jet; h.job = {}
	s.members = {"host": h}
	h.pos = Vector3(Fun.DUEL_AT.x - 3000.0, maxf(W.height(Fun.DUEL_AT - Vector2(3000, 0)), 0.0) + 900.0, Fun.DUEL_AT.y)
	me = "host"; is_host = true
	if net:
		var p := ENetMultiplayerPeer.new()
		if p.create_server(port, 10) != OK: s = {}; return "Port %d is already in use. Is the game already hosting?" % port
		multiplayer.multiplayer_peer = p; codes.host(port)
	online = true
	joined.emit()
	return ""

## Puts the current world aside under a dated name, so the next start makes a fresh one. Nothing is deleted.
func shelve_world() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")
	var n := 0
	for e in [["", ""], [".bak", " backup"]]:
		if not FileAccess.file_exists(save_path + e[0]): continue
		if DirAccess.rename_absolute(save_path + e[0], "%s old %s%s.save" % [save_path.get_basename(), stamp, e[1]]) != OK: return "Could not set the old world aside. Is the game open twice?"
		n += 1
	s = {}
	return ""

## Moves everything an old save kept in the towns to a sensible place in the new ones.
func _new_towns() -> void:
	var taken := {}; var old := {}
	for q in s.members.values():
		var keep := []
		for h in q.homes:
			var si := int(h[0]); var t: Dictionary = W.sites[si]
			if t.type != "town": keep.append(h); continue
			if not old.has(si): old[si] = W.old_town(si)
			if int(h[1]) >= old[si].size() or old[si][int(h[1])].type == "shop": continue
			var o: Dictionary = old[si][int(h[1])]
			for bi in t.buildings.size():
				if t.buildings[bi].type != o.type or taken.has([si, bi]): continue
				taken[[si, bi]] = true; keep.append([si, bi])
				var to: Transform3D = W.building_xf(t, t.buildings[bi]) * o.xf.affine_inverse()
				var half := Vector2(Buildings.SIZE[o.type][0], Buildings.SIZE[o.type][1]) / 2.0 + Vector2(0.3, 0.3)
				var inside := func(p: Vector3) -> bool: var l: Vector3 = o.xf.affine_inverse() * p; return absf(l.x) < half.x and absf(l.z) < half.y and absf(l.y) < 5.0
				var turned := wrapf(t.buildings[bi].rot - o.xf.basis.get_euler().y, -PI, PI)
				for g in q.furn: if inside.call(g.pos): g.pos = to * g.pos; g.yaw = float(g.yaw) + turned
				if not q.bot and inside.call(q.pos): q.pos = to * q.pos; q["_moved"] = true
				break
		q.homes = keep
	for t in W.sites:
		if t.type != "town": continue
		var within := func(p: Vector3) -> bool: return absf(p.x - t.c.x) < t.half.x and absf(p.z - t.c.y) < t.half.y and p.y < t.h + 8.0
		for q in s.members.values(): if not q.bot and not q.has("_moved") and within.call(q.pos): q.pos = W.at(t.c + t.buildings[0].front, 0.3)
		var used: Array = []
		for v in s.vehicles.values():
			if not within.call(v.pos): continue
			var r: float = maxf(D.VEHICLES[v.model].size.x, D.VEHICLES[v.model].size.z) / 2.0
			var from := Vector2(v.pos.x, v.pos.z); var done := false
			for ring in 40:
				for a in 12:
					var p := from + Vector2.from_angle(TAU * a / 12.0) * ring * 5.0
					if W.street_gap(t, p - t.c) < r + 0.5 or not W.open_spot(p, r) or used.any(func(e): return e[0].distance_to(p) < e[1] + r + 0.5): continue
					used.append([p, r]); v.pos = W.at(p, 0.3); v.home = v.pos; done = true; break
				if done: break
	for q in s.members.values(): q.erase("_moved")

func host_world(net := true) -> String:
	if FileAccess.file_exists(save_path): s = _load()
	if s.is_empty(): s = new_world()
	if s.v < 2: # fuller garrison for Thunder; works on saves from the first version too
		s.v = 2
		for j in 16: _bot(0, "Private %s" % ["Alder", "Moss", "Heron", "Cinder", "Finch", "Bracken", "Sorrel", "Quill"][j % 8] + (" II" if j > 7 else ""), 1, ["Infantry", "Engineer", "Medic", "Infantry"][j % 4], false)
	if s.v < 3: # the other militaries' bases were rebuilt, so their vehicles move to the new parking places
		s.v = 3
		for f in range(1, 5):
			var sl := _slots(f)
			var i := 0
			for v in s.vehicles.values():
				if v.fac != f or v.owner != "" or i >= sl.size() or v.model != sl[i][0]: continue
				v.pos = sl[i][1]; v.home = sl[i][1]; v.yaw = sl[i][2]; v.hyaw = sl[i][2]; i += 1
		for q in s.members.values():
			if q.bot or q.pos == Vector3.ZERO: continue
			var in_f := -1
			for f in range(1, 5): if absf(q.pos.x - W.base_of(f).c.x) < W.base_of(f).half.x and absf(q.pos.z - W.base_of(f).c.y) < W.base_of(f).half.y: in_f = f
			if in_f < 0: continue
			if q.status == "jail": q.pos = _pt("cell", in_f * 3)[0]
			elif q.fac == in_f: q.pos = bed_of(q)
			else: var gt: Vector2 = W.base_of(in_f).c + W.base_of(in_f).gates[0] * 1.06; q.pos = W.at(gt, 0.3)
	if s.v < 4: # Bramblestar lives at the mansion, with a proper garage and a helicopter
		s.v = 4
		var h: Dictionary = s.members.host
		if h.status == "ok": h.pos = bed_of(h)
		for e in W.garage():
			var own = s.vehicles.values().filter(func(v): return v.owner == "host" and v.model == e[0])
			var id: String = own[0].id if own.size() > 0 else add_vehicle(e[0], 0, "host", e[1], e[2])
			var v: Dictionary = s.vehicles[id]
			v.pos = e[1]; v.yaw = e[2]; v.home = e[1]; v.hyaw = e[2]
	if s.v < 5: # houses moved off the new taxiways, so check that everyone still has a real one
		s.v = 5
		for q in s.members.values():
			var bs: Array = W.base_of(q.fac).buildings
			if q.house >= 0 and (q.house >= bs.size() or not bs[q.house].type.begins_with("house")): q.house = -1; q.house = house_for(q.fac, q.rank >= 2)
			if not q.bot and W.base_of(q.fac).idx == int(W.sample(Vector2(q.pos.x, q.pos.z)).w): q.pos = bed_of(q)
	if s.v < 6: # border squads, new faces, and Bramblestar's wife moves in
		s.v = 6
		_cast()
	if s.v < 7: # a busier airfield, and the deputy runs the day
		s.v = 7
		var sl := _slots(0)
		var have := {}
		for v in s.vehicles.values(): if v.fac == 0 and v.owner == "": have[v.model] = have.get(v.model, 0) + 1
		var seen := {}
		for e in sl:
			seen[e[0]] = seen.get(e[0], 0) + 1
			if seen[e[0]] > have.get(e[0], 0): add_vehicle(e[0], 0, "", e[1], e[2])
		s.auto = true
		if s.members.host.job.is_empty() and s.get("play", "host") == "host": give_job(s.members.host, "Morning briefing")
	if s.v < 8: # more aircraft on every airfield
		s.v = 8
		for f in 5:
			var have := {}; var want := {}
			for v in s.vehicles.values(): if v.fac == f and v.owner == "": have[v.model] = have.get(v.model, 0) + 1
			for e in _slots(f):
				want[e[0]] = want.get(e[0], 0) + 1
				if want[e[0]] > have.get(e[0], 0): add_vehicle(e[0], f, "", e[1], e[2])
	if s.v < 9: # the base roads were joined up, so a few houses moved
		s.v = 9
		for q in s.members.values():
			var bs: Array = W.base_of(q.fac).buildings
			if q.house >= 0 and (q.house >= bs.size() or not bs[q.house].type.begins_with("house")): q.house = -1; q.house = house_for(q.fac, q.rank >= 2)
			if not q.bot and W.base_of(q.fac).idx == int(W.sample(Vector2(q.pos.x, q.pos.z)).w): q.pos = bed_of(q)
	if s.v < 10: # new guns for the commander
		s.v = 10
		if s.members.has("host"): _new_guns(s.members["host"])
	if s.v < 11: # the towns were rebuilt: homes, furniture and parked cars move with them
		s.v = 11
		_new_towns()
	if s.v < 12: # the air station opens, and the other militaries fly newer jets
		s.v = 12
		_station()
		for f in range(1, 5):
			var want: Array = D.FLEETS[f].filter(func(m): return D.VEHICLES[m].kind == "jet" and m != "Cargo plane")
			var old := []
			for v in s.vehicles.values():
				if v.fac != f or v.owner != "": continue
				if v.model in want: want.erase(v.model)
				elif v.model == "Fighter jet": old.append(v)
			for i in mini(old.size(), want.size()):
				var v: Dictionary = old[i]
				v.hp = D.VEHICLES[want[i]].hp * clampf(v.hp / D.VEHICLES[v.model].hp, 0.0, 1.0); v.model = want[i]; v.erase("ammo")
	if s.v < 13: # the war map
		s.v = 13
		if not s.has("front"): s.front = Front.fresh()
	if s.v < 14: # the two-seat jets arrive
		s.v = 14
		_station()
		for e in _slots(0): if e[0] == "Viper twin-seat" and not s.vehicles.values().any(func(v): return v.home.distance_to(e[1]) < 5.0): add_vehicle(e[0], 0, "", e[1], e[2])
	me = s.get("play", "host")
	if not s.members.has(me): me = "host"
	is_host = true
	if net:
		var p := ENetMultiplayerPeer.new()
		var e := p.create_server(port, 10)
		if e != OK: return "Port %d is already in use. Is the game already hosting?" % port
		multiplayer.multiplayer_peer = p; codes.host(port)
	online = true
	joined.emit()
	return ""

## With a code instead of an address.
func join_code(c: String, nm: String, fac: int) -> void:
	var e: String = await codes.find(c)
	if e == "Stopped.": return
	if e != "": left.emit(e); return
	join_world("127.0.0.1", nm, fac, codes.port)

func join_world(ip: String, nm: String, fac: int, at := port) -> void:
	if at == port: codes.stop()
	pending_name = nm
	pending_fac = fac
	is_host = false
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, at) != OK: left.emit("That address does not look right."); return
	multiplayer.multiplayer_peer = p

func new_member(id: String, prefix: String, fac: int, rank: int) -> Dictionary:
	return {"id": id, "prefix": prefix, "suffix": "heart", "fixed": "", "fac": fac, "rank": rank, "role": "Infantry", "bot": false, "named": true, "job": {}, "money": 120, "food": 90.0, "rest": 95.0,
		"hp": 100.0, "status": "ok", "weapons": {"M4A1": 90, "M9": 45}, "mags": {}, "items": {"Bandage": 3, "Ready meal": 1}, "house": -1, "homes": [], "furn": [], "mentor": "", "rec": false, "skips": 0,
		"pos": Vector3.ZERO, "sketch": {}, "notes": "", "done": false, "on": false, "call": "", "intel": -1}

func new_world() -> Dictionary:
	var w := {"v": 1, "day": 1, "hour": 8.0, "weather": 0, "wt": 3.0, "members": {}, "wages": [60, 110, 190, 320, 420, 0], "budget": 250000, "rel": [], "pact": [], "mapped": [], "vehicles": {}, "msgs": [], "log": [], "nextv": 1, "nextb": 1, "auto": true, "raid": -1.0}
	for a in 5:
		w.rel.append([0, 0, 0, 0, 0])
		w.pact.append([0, 0, 0, 0, 0])
		var b := PackedByteArray()
		b.resize(MAPN * MAPN)
		for y in MAPN:
			for x in MAPN:
				if W.territory(cell_center(Vector2i(x, y))) == a: b[y * MAPN + x] = 1
		w.mapped.append(b)
	s = w
	_rel(0, 4, 35); _rel(0, 1, -45); _rel(0, 2, 5); _rel(0, 3, 5); _pact(0, 4, 1); _pact(0, 1, 2)
	_rel(1, 4, -20); _rel(2, 3, -10); _rel(1, 2, 10)
	var h := new_member("host", "Bramble", 0, 5)
	h.fixed = "Bramblestar"; h.money = 2500000; h.role = "Commander"; h.house = house_for(0, true)
	h.homes = [[15, 0]]
	h.weapons = {"M4A1": 180, "M9": 60, "Sword": 0, "M24": 25}
	h.items = {"Bandage": 5, "Grenade": 4, "Ready meal": 3}
	_new_guns(h)
	w.members["host"] = h
	for f in 5:
		var F: Dictionary = D.FACTIONS[f]
		if f != 0: _bot(f, F.leader, 5, "Commander", true)
		_bot(f, F.deputy, 4, "Commander", true)
		var i := 0
		for n in F.soldiers:
			_bot(f, n, [2, 1, 1, 3, 1, 2][i % 6], ["Infantry", "Medic", "Pilot", "Tank crew", "Engineer", "Scout"][i % 6], true)
			i += 1
		for j in 8: _bot(f, "Private %s" % ["Reed", "Stone", "Birch", "Flint", "Hazel", "Rowan", "Ash", "Thorn"][j], 1, "Infantry", false)
		_fleet(f)
	return w

## New characters for every military, and the soldiers who walk the borders.
func _cast() -> void:
	for c in D.CAST:
		var id := _bot(c.fac, c.name, c.rank, c.role, true)
		s.members[id].look = c.look.duplicate(); s.members[id].lines = c.lines.duplicate()
		if c.get("squad", false): s.members[id].squad = 0
	for f in 5:
		for j in 7: recruit(f, 0 if j < 3 else 1)
	for q in s.members.values():
		if q.fixed == "Squirrelflight" and s.members.has("host") and s.members.host.get("partner", "") == "": pair(q, s.members.host); q.home = "mansion"

func recruit(f: int, k: int) -> String:
	var nm := "Private %s" % ["Lark", "Pike", "Marsh", "Cole", "Wren", "Tully", "Frost", "Bray", "Dune", "Kit", "Sedge", "Nettle"].pick_random()
	var id := _bot(f, nm, 1, "Infantry", false)
	s.members[id].squad = k
	return id

func pair(a: Dictionary, b: Dictionary) -> void:
	for x in [a, b]:
		var o: Dictionary = s.members.get(x.get("partner", ""), {})
		if not o.is_empty(): o.partner = ""
	a.partner = b.id; b.partner = a.id

## The host steps into somebody else's shoes. Whoever they were carries on by themselves.
func swap(to: String) -> String:
	if not is_host or main == null: return "Only the host can do that."
	var a: Dictionary = m(); var b: Dictionary = s.members.get(to, {})
	if b.is_empty() or to == me: return "Pick somebody else."
	if not b.bot: return "%s is being played by someone." % D.full_name(b)
	if a.status != "ok": return "Get back on your feet first."
	if b.status != "ok": return "%s is hurt or locked up right now." % D.full_name(b)
	var bt: Dictionary = main.ai.bots.get(to, {})
	if bt.get("veh", "") != "":
		var v: Dictionary = s.vehicles.get(bt.veh, {})
		if not v.is_empty() and v.pos.y > W.height(Vector2(v.pos.x, v.pos.z)) + 3: return "%s is flying. Wait until they land." % D.full_name(b)
	if main.player.veh and main.player.veh.kind in ["heli", "jet"] and not main.player.veh.on_ground: return "Land first."
	if main.seats.has(me): main._seat(me, "")
	if bt.get("veh", "") != "": main.bot_seat(to, bt.veh, false)
	a.pos = main.player.global_position; a.yaw = main.player.yaw
	a.bot = true; a.on = false; a.wanted = 0
	if a.id == "host" and not a.has("home"): a.home = "mansion"
	if not bt.is_empty(): b.pos = bt.pos; b.yaw = bt.yaw
	b.bot = false; b.on = true
	for k in [["sketch", {}], ["notes", ""], ["furn", []]]: if not b.has(k[0]): b[k[0]] = k[1]
	if b.weapons.is_empty(): b.weapons = {"M4A1": 90, "M9": 45}
	main.ai.bots.erase(to)
	var keep: Vector3 = a.pos
	main.ai.add_bot(a.id)
	main.ai.bots[a.id].pos = keep; a.pos = keep; main.ai.bots[a.id].yaw = a.yaw; main.ai.bots[a.id].t = 6.0
	me = to; s.play = to
	main.drop_person(to); main.drop_person(a.id)
	main.player.mag = {}; main.player.weapon = ""
	main.player.spawn()
	say("%s is now being played by the host." % D.full_name(b), 99)
	dirty = true; changed.emit()
	return ""

func _bot(f: int, nm: String, rank: int, role: String, named: bool) -> String:
	var id := "b%d" % s.nextb
	s.nextb += 1
	var q := new_member(id, nm, f, rank)
	q.fixed = nm; q.bot = true; q.named = named; q.role = role; q.erase("sketch"); q.erase("notes"); q.erase("furn")
	q.house = house_for(f, rank >= 2) if named else -1
	s.members[id] = q
	return id

func house_for(f: int, big: bool) -> int:
	var used := {}
	for x in s.members.values(): if x.fac == f: used[x.house] = true
	var bs: Array = W.base_of(f).buildings
	for i in bs.size():
		if bs[i].type == ("house_l" if big else "house") and not used.has(i): return i
	return -1

func _fleet(f: int) -> void:
	for e in _slots(f): add_vehicle(e[0], f, "", e[1], e[2])
	if f == 0: _station()

## Fills any empty place at Thunder's air station.
func _station() -> void:
	for e in D.STATION:
		var b: Dictionary = W.base_of(e[1]); var heli: bool = D.VEHICLES[e[0]].kind == "heli"; var part := "heli" if heli else "air"
		var w := W.in_base(e[1], part, Vector2(-420 + e[2] * 24, -110) if heli else Vector2(e[2], -226 if absf(e[2]) < 220 else -238))
		var at := Vector3(b.c.x + w.x, b.h + 0.3, b.c.y + w.y)
		if s.vehicles.values().any(func(v): return v.home.distance_to(at) < 5.0): continue
		add_vehicle(e[0], 0, "", at, -W.base_turn(e[1], part, b.q) * PI / 2)

## Where each of a military's vehicles is parked: [model, position, yaw].
func _slots(f: int) -> Array:
	var out := []
	var b: Dictionary = W.base_of(f)
	var g := 0
	var a := 0
	var p := 0
	for n in D.FLEETS[f]:
		var lp: Vector2
		var part := "core"
		match D.VEHICLES[n].kind:
			"heli": lp = Vector2(-420 + a * 24, -110); a += 1; part = "heli"
			"jet": lp = Vector2(-190 + p * 46 if p < 5 else 52 + (p - 5) * 46, -226); p += 1; part = "air"
			_: lp = Vector2(-153 + g * 12, 62); g += 1
		var w := W.in_base(f, part, lp)
		out.append([n, Vector3(b.c.x + w.x, b.h + 0.3, b.c.y + w.y), -W.base_turn(f, part, b.q) * PI / 2])
	return out

## What is left in a machine's magazines. Anything never used is full.
func ammo(v: Dictionary) -> Dictionary:
	if not v.has("ammo"): v.ammo = Arsenal.full(v.model)
	return v.ammo

func add_vehicle(model: String, f: int, owner_id: String, pos: Vector3, yaw: float) -> String:
	var id := "v%d" % s.nextv
	s.nextv += 1
	s.vehicles[id] = {"id": id, "model": model, "fac": f, "owner": owner_id, "pos": pos, "yaw": yaw, "fuel": 1.0, "hp": float(D.VEHICLES[model].hp), "home": pos, "hyaw": yaw}
	dirty = true
	return id

# ------------------------------------------------------------ relations and the map
func _rel(a: int, b: int, d: float) -> void:
	if a == b: return
	s.rel[a][b] = clampf(s.rel[a][b] + d, -100, 100)
	s.rel[b][a] = s.rel[a][b]
	dirty = true
	if s.pact[a][b] == 1 and s.rel[a][b] < -15:
		_pact(a, b, 0); say("%s has broken off its alliance with %s." % [D.FACTIONS[b if a == 0 else a].name, D.FACTIONS[a if a == 0 else b].name])
	elif s.pact[a][b] == 0 and s.rel[a][b] < -70:
		_pact(a, b, 2); say("%s and %s are now at war." % [D.FACTIONS[a].name, D.FACTIONS[b].name])

func _pact(a: int, b: int, v: int) -> void: s.pact[a][b] = v; s.pact[b][a] = v; dirty = true
## Pilots, the top ranks and anyone who has passed flying school.
func may_fly(q: Dictionary) -> bool: return q.get("role", "") == "Pilot" or int(q.get("rank", 0)) >= 5 or School.wings(q)

func allied(a: int, b: int) -> bool: return a == b or s.pact[a][b] == 1
func at_war(a: int, b: int) -> bool: return a != b and s.pact[a][b] == 2
func cell_of(p: Vector2) -> Vector2i: return Vector2i(((p + Vector2(W.HALF, W.HALF)) / MCELL).floor()).clamp(Vector2i.ZERO, Vector2i(MAPN - 1, MAPN - 1))
func cell_center(c: Vector2i) -> Vector2: return (Vector2(c) + Vector2(0.5, 0.5)) * MCELL - Vector2(W.HALF, W.HALF)
func mapped(f: int, p: Vector2) -> bool:
	var c := cell_of(p)
	return s.mapped[f][c.y * MAPN + c.x] == 1

# ------------------------------------------------------------ messages
## Goes in the news on the phone without popping up.
func jot(t: String) -> void:
	s.log.append([s.day, s.hour, t])
	while s.log.size() > 40: s.log.pop_front()

func say(t: String, f := -1) -> void:
	s.log.append([s.day, s.hour, t])
	while s.log.size() > 40: s.log.pop_front()
	for pid in pids: if f < 0 or s.members[pids[pid]].fac == f: _toast.rpc_id(pid, t)
	if f < 0 or m().fac == f: toast.emit(t)

func tell(id: String, t: String) -> void:
	if id == me: toast.emit(t)
	for pid in pids: if pids[pid] == id: _toast.rpc_id(pid, t)

@rpc("authority", "reliable") func _toast(t: String) -> void: toast.emit(t)

func send_fx(kind: String, d: Dictionary) -> void:
	fx.emit(kind, d)
	if is_host and online and not pids.is_empty(): _fx.rpc(kind, d)
@rpc("authority", "reliable") func _fx(kind: String, d: Dictionary) -> void: fx.emit(kind, d)

# ------------------------------------------------------------ joining and state sync
@rpc("any_peer", "reliable") func _hello(uid: String, nm: String, fac: int) -> void:
	if not is_host: return
	var pid := multiplayer.get_remote_sender_id()
	uid = "u" + uid.substr(0, 60)
	nm = clean_name(nm)
	fac = clampi(fac, 0, 4)
	if uid in pids.values(): _refuse.rpc_id(pid, "You are already in this world."); return
	if not s.members.has(uid):
		var q := new_member(uid, nm, fac, 0)
		q.weapons = {"M9": 45}
		q.house = house_for(fac, false)
		for x in s.members.values(): if x.bot and x.named and x.fac == fac and x.rank in [1, 2] and q.mentor == "": q.mentor = x.id
		var b: Dictionary = W.base_of(fac)
		q.pos = bed_of(q)
		if q.house < 0: q.pos = Vector3(b.c.x + 6, b.h + 0.5, b.c.y + 14)
		s.members[uid] = q
		if not s.has("arena"): give_job(q, "First day")
		else: q.role = "Pilot"; q.pos = s.members.host.pos
	var q: Dictionary = s.members[uid]
	q.on = true
	pids[pid] = uid
	_welcome.rpc_id(pid, uid, var_to_bytes(s).compress(FileAccess.COMPRESSION_GZIP))
	say("%s has reported for duty with %s." % [D.full_name(q), D.FACTIONS[q.fac].name])
	dirty = true

func clean_name(n: String) -> String:
	var o := ""
	for c in n.substr(0, 14): if c.to_lower() >= "a" and c.to_lower() <= "z": o += c
	return o.capitalize().replace(" ", "") if o.length() > 1 else "Fern"

@rpc("authority", "reliable") func _refuse(t: String) -> void: left.emit(t)
@rpc("authority", "reliable") func _welcome(id: String, b: PackedByteArray) -> void:
	me = id
	s = bytes_to_var(b.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	online = true
	joined.emit()
@rpc("authority", "reliable") func _state(b: PackedByteArray) -> void:
	var keep: Array = s.mapped if s.has("mapped") else []
	s = bytes_to_var(b.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	if not s.has("mapped"): s.mapped = keep
	changed.emit()
@rpc("authority", "reliable") func _maps(b: PackedByteArray) -> void:
	s.mapped = bytes_to_var(b.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	changed.emit()

func _peer_left(pid: int) -> void:
	if not is_host or not pids.has(pid): return
	var id: String = pids[pid]
	pids.erase(pid)
	s.members[id].on = false
	if main: main.drop_person(id)
	say("%s has signed off." % D.full_name(s.members[id]))
	dirty = true

func _process(dt: float) -> void:
	if not online or s.is_empty(): return
	if not s.has("arena"): s.hour += dt * 24.0 / DAY_SECONDS
	if s.hour >= 24.0: s.hour -= 24.0; s.day += 1 if is_host else 0
	if not is_host: return
	if not s.has("arena"): _rules(dt)
	send_t -= dt
	if dirty and send_t <= 0:
		dirty = false
		send_t = 0.4
		changed.emit()
		if not pids.is_empty():
			var c := s.duplicate(false)
			c.erase("mapped")
			_state.rpc(var_to_bytes(c).compress(FileAccess.COMPRESSION_GZIP))
	save_t += dt
	if save_t > 60: save_t = 0; save()

func save() -> void:
	if not is_host or s.is_empty() or s.has("arena"): return
	if main: main.write_positions()
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: toast.emit("Could not save the world!"); return
	f.store_var(s)
	f.close()
	if FileAccess.file_exists(save_path): DirAccess.copy_absolute(save_path, save_path + ".bak")
	DirAccess.rename_absolute(tmp, save_path)

func _load() -> Dictionary:
	for p in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var f := FileAccess.open(p, FileAccess.READ)
		var v: Variant = f.get_var()
		if v is Dictionary and v.has("members"):
			for x in v.members.values():
				x.on = false
				if x.has("evb"): x.pos = x.evb; x.erase("evb") # saved in the middle of a race
			for x in v.vehicles.keys(): if v.vehicles[x].has("ev"): v.vehicles.erase(x)
			return v
	return {}

func close() -> void:
	save()
	online = false
	multiplayer.multiplayer_peer = null
	codes.stop()

# ------------------------------------------------------------ rules that run on the host
var minute := 0.0
var last_hour := -1
func _rules(dt: float) -> void:
	var hr := int(s.hour)
	if hr != last_hour:
		if last_hour >= 0: _hourly(hr)
		last_hour = hr
	minute -= dt
	if minute > 0: return
	minute = 2.0
	if main: main.falls.mended()
	for q in s.members.values():
		if q.bot or not (q.on or q.id == me): continue
		q.food = maxf(0, q.food - 2.0 * 100.0 / (DAY_SECONDS * 0.9))
		q.rest = maxf(0, q.rest - 2.0 * 100.0 / (DAY_SECONDS * 1.25))
		if q.status == "ok":
			if q.food <= 0: q.hp = maxf(5, q.hp - 0.8)
			elif q.hp < 60 or (q.food > 50 and q.hp < 100): q.hp = minf(100, q.hp + 0.5)
	dirty = true

func _hourly(h: int) -> void:
	s.wt -= 1
	if s.wt <= 0:
		s.weather = [0, 0, 0, 1, 1, 2, 2, 3, 4][rng.randi() % 9]
		s.wt = rng.randi_range(2, 6)
	if h == 6: _new_day()
	if h == 7 and s.auto:
		for q in s.members.values():
			if not q.bot and (q.on or q.id == me) and q.rank < 5 and q.job.is_empty() and not q.done:
				var pick: String = ["Mess hall cook", "Runway cleaning", "Wash vehicles", "Clean buildings", "Gate guard", "Hospital rounds", "Weapons training", "Mechanic"][rng.randi() % 8]
				if q.role in ["Medic", "Pilot"] and rng.randf() < 0.6: pick = "Ambulance call" if q.role == "Medic" else "Helicopter rescue"
				give_job(q, pick); q.job.by = "auto"
				tell(q.id, "%s has you on duty today: %s." % [D.FACTIONS[q.fac].deputy, pick])
	if main: main.ai.roster.hour(h)
	if s.raid >= 0 and h == int(s.raid):
		s.raid = -1.0
		if main: main.ai.start_raid(1 if at_war(0, 1) else [1, 2, 3, 4].filter(func(f): return at_war(0, f)).front())
	dirty = true

func _new_day() -> void:
	var bill := 0
	for q in s.members.values():
		if q.bot:
			if q.fac == 0 and not q.has("post"): bill += s.wages[q.rank]
			if q.named and q.status != "ok": q.status = "ok"; q.hp = 100.0
			continue
		var pay: int = s.wages[q.rank]
		if not q.job.is_empty() and not q.done and q.job.day < s.day:
			q.skips += 1
			pay = pay / 2
			tell(q.id, "You did not finish your duty (%s). Half pay today." % q.job.name)
			tell(me, "%s did not finish %s. Dock pay or demote them from the command screen if you like." % [D.full_name(q), q.job.name])
			q.job = {}
		q.done = false
		q.money += pay
		if q.fac == 0: bill += pay
		if pay > 0 and q.rank < 5: tell(q.id, "Pay day: $%d." % pay)
	var held: int = Front.S().posts.filter(func(p): return int(p.own) == 0).size() if s.has("front") else 0
	s.budget += 9000 + held * 600 - bill
	if s.budget < 0: say("Thunder's budget is overdrawn. The commander needs to put money in.", 0)
	for a in 5:
		for b in range(a + 1, 5):
			_rel(a, b, -signf(s.rel[a][b]) * 0.6 + rng.randf_range(-2, 2))
			if s.pact[a][b] == 1 and rng.randf() < 0.015:
				_rel(a, b, -60); say("Betrayal! %s has turned on %s." % [D.FACTIONS[b].name, D.FACTIONS[a].name])
	for f in range(1, 5):
		var n := 0
		for q in s.members.values(): if q.fac == f and not q.named and not q.has("squad") and not q.has("post"): n += 1
		for j in 8 - n: _bot(f, "Private %s" % ["Alder", "Moss", "Heron", "Cinder", "Finch", "Bracken"][rng.randi() % 6], 1, "Infantry", false)
		if at_war(0, f) and s.raid < 0 and rng.randf() < 0.45: s.raid = float(rng.randi_range(9, 21))

# ------------------------------------------------------------ jobs
func _pt(kind: String, site := 0) -> Array:
	var l := W.find_points(kind, site)
	l.shuffle()
	return l.map(func(p): return p.pos)

func give_job(q: Dictionary, nm: String, target := 1) -> void:
	if nm in ["Air patrol", "Border drive", "Supply convoy", "Fighter patrol", "Squad training", "Intercept", "Cargo flight"]: return # joined through the roster
	var b: Dictionary = W.base_of(q.fac)
	var si: int = b.idx
	var st := []
	var hold := func(t: String, p: Vector3, sec: float): st.append({"k": "hold", "t": t, "pos": p, "n": sec, "r": 2.6})
	var loc := func(v: Vector2) -> Vector3:
		var w := W.turn(v, b.q)
		return Vector3(b.c.x + w.x, b.h + 0.5, b.c.y + w.y)
	if target == q.fac: target = 1 if q.fac != 1 else 0
	match nm:
		"First day":
			hold.call("Report to %s at the command table" % D.FACTIONS[q.fac].deputy, _pt("command", si)[0], 2); hold.call("Draw your kit at the armoury", _pt("armoury", si)[0], 2)
			st.append({"k": "range", "t": "Try your rifle: hit targets on the range", "pos": _pt("range", si)[0], "n": 10, "r": 14.0}); hold.call("Get some food in the mess hall", _pt("serve", si)[0], 3)
		"Morning briefing":
			hold.call("Drive to the base and meet %s at the command table" % D.FACTIONS[q.fac].deputy, _pt("command", si)[0], 2)
			var ap: Vector2 = b.c + W.in_base(q.fac, "air", Vector2(-120, -250)); st.append({"k": "reach", "t": "Look over the airfield", "pos": Vector3(ap.x, b.h + 0.5, ap.y), "n": 0, "r": 30.0})
		"Mess hall cook": hold.call("Fetch ingredients from the pantry", _pt("pantry", si)[0], 3); hold.call("Cook the meal", _pt("stove", si).filter(func(p): return p.distance_to(_pt("pantry", si)[0]) < 20)[0], 8); hold.call("Serve at the counter", _pt("serve", si)[0], 4)
		"Runway cleaning": for x in [-400, -120, 160, 420]: hold.call("Clear debris off the runway", loc.call(W.spot(q.fac, "air", Vector2(x, -330))), 5)
		"Wash vehicles": for x in [-150, -115, -80]: hold.call("Wash down the vehicle", loc.call(W.spot(q.fac, "core", Vector2(x, 54))), 5)
		"Clean buildings": for p in _pt("clean", si).slice(0, 3): hold.call("Tidy up this building", p, 6)
		"Supply run":
			var t: int = W.sites[si + 1].idx
			hold.call("Load supplies in %s" % W.sites[t].name, _pt("supplies", t)[0], 5); hold.call("Unload at the storehouse", _pt("store", si)[0], 5)
		"Border patrol":
			var r: Dictionary = W.roads[W.patrol[q.fac]]
			var o = rng.randi() % r.pts.size()
			for i in 5:
				var k: int = (o + i * 18) % r.pts.size()
				st.append({"k": "reach", "t": "Check in at patrol marker %d of 5" % (i + 1), "pos": Vector3(r.pts[k].x, r.hs[k], r.pts[k].y), "n": 0, "r": 14.0})
		"Gate guard": st.append({"k": "guard", "t": "Guard the gate. Stay close", "pos": loc.call([Vector2(608, 7), Vector2(-608, 7)][rng.randi() % 2]), "n": 120, "r": 18.0})
		"Checkpoint guard":
			var cp: Dictionary = W.checkpoints[clampi(target - 1, 0, 3)] if q.fac == 0 else W.checkpoints[q.fac - 1]
			st.append({"k": "guard", "t": "Guard the border checkpoint", "pos": Vector3(cp.pos.x, cp.h, cp.pos.y), "n": 150, "r": 25.0})
		"Hospital rounds": for p in _pt("patient", si): hold.call("Check on the patient", p, 5)
		"Mechanic": for p in _pt("service", si).slice(0, 3): hold.call("Service the vehicle", p, 6)
		"Air recon":
			for i in 3:
				var v: Vector2 = b.c + Vector2.from_angle(rng.randf() * TAU) * 4500
				st.append({"k": "fly", "t": "Fly over recon point %d of 3" % (i + 1), "pos": W.at(v, 150), "n": 0, "r": 400.0})
		"Ambulance call":
			var p := _casualty(q.fac, true)
			var cars := ["Ambulance"] if "Ambulance" in D.FLEETS[q.fac] else ["Patrol 4x4", "Supply truck"]
			var hb: Dictionary = b.buildings.filter(func(x): return x.type == "hospital")[0]
			hold.call("Treat the casualty", p, 6)
			st.append({"k": "load", "t": "Park the %s close by, then load the casualty" % cars[0].to_lower(), "pos": p, "n": 3, "r": 2.6, "need": cars})
			st.append({"k": "carry", "t": "Drive the casualty to the hospital and stop outside", "pos": Vector3(b.c.x + hb.street.x, b.h + 0.5, b.c.y + hb.street.y), "n": 0, "r": 16.0, "need": cars})
		"Helicopter rescue":
			var p := _casualty(q.fac, false)
			var pad := W.in_base(q.fac, "heli", Vector2(-324, -110))
			st.append({"k": "winch", "t": "Hover over the casualty and lower the basket", "pos": p, "n": 9, "r": 12.0})
			st.append({"k": "carry", "t": "Land the casualty at the base helipads", "pos": Vector3(b.c.x + pad.x, b.h + 0.5, b.c.y + pad.y), "n": 0, "r": 45.0, "need": ["Utility helicopter", "Attack helicopter"]})
		"Weapons training": st.append({"k": "range", "t": "Hit targets on the firing range", "pos": _pt("range", si)[0], "n": 10, "r": 14.0})
		"Steal intel":
			hold.call("Take the documents from %s's command centre" % D.FACTIONS[target].name, _pt("intel", target * 3)[0], 8); hold.call("Hand the documents in at the command table", _pt("command", si)[0], 2)
		"Scout and map":
			for i in 2:
				var v: Vector2 = D.FACTIONS[target].center + Vector2.from_angle(rng.randf() * TAU) * 4200
				st.append({"k": "reach", "t": "Scout %s's land, point %d of 2" % [D.FACTIONS[target].name, i + 1], "pos": W.at(v), "n": 0, "r": 120.0})
			hold.call("Hand your map in at the command table", _pt("command", si)[0], 2)
	q.job = {"name": nm, "step": 0, "steps": st, "day": s.day, "target": target}
	q.done = false
	dirty = true

## Somewhere believable for an accident: beside a road, or out in the wild for the helicopter.
func _casualty(f: int, road: bool) -> Vector3:
	var c: Vector2 = W.base_of(f).c
	var best := c + Vector2(900, 900)
	for i in 1500:
		var v: Vector2
		if road:
			var r: Dictionary = W.roads[rng.randi() % W.roads.size()]
			var j := rng.randi_range(2, r.pts.size() - 3)
			if r.kind == W.R_DIRT: continue
			v = r.pts[j] + (r.pts[j + 1] - r.pts[j]).normalized().orthogonal() * (W.WIDTH[r.kind] / 2.0 + 2.5)
			if v.distance_to(c) < 900 or v.distance_to(c) > 4200: continue
		else:
			v = c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1500, 4200)
			var smp := W.sample(v)
			if smp.w >= 0 or absf(W.height(v + Vector2(4, 0)) - smp.x) > 1.4 or absf(W.height(v + Vector2(0, 4)) - smp.x) > 1.4: continue
			if W.weights(v)[1] < 0.7: # a natural clearing, so the helicopter can get in
				var open := true
				for o in [Vector2.ZERO, Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14)]: if W.n2.get_noise_2dv((v + o) * 0.6) > -0.2: open = false; break
				if not open: continue
		if W.territory(v) != f or W.height(v) < 1.5: continue
		best = v
		break
	return W.at(best, 0.15)

## Rescue steps need the right vehicle. Returns what is missing, or "" when ready.
func missing(q: Dictionary, st: Dictionary) -> String:
	if q.bot or main == null: return ""
	var seat: Array = main.seats.get(q.id, ["", 0])
	var v: Dictionary = s.vehicles.get(seat[0], {})
	match st.k:
		"winch":
			if v.is_empty() or D.VEHICLES[v.model].kind != "heli": return "You need to be in a helicopter."
			var up: float = v.pos.y - st.pos.y
			if up < 4 or up > 45: return "Hover lower, under 45 metres."
		"carry": if v.is_empty() or not v.model in st.need: return "You need to be in the %s." % st.need[0].to_lower()
		"load":
			if not s.vehicles.values().any(func(x): return x.model in st.need and x.fac == q.fac and x.hp > 0 and x.pos.distance_to(st.pos) < 16): return "Bring the %s closer." % st.need[0].to_lower()
	return ""

func _step(q: Dictionary) -> void:
	if q.job.is_empty(): return
	var st: Dictionary = q.job.steps[q.job.step]
	if q.pos.distance_to(st.pos) > st.r + (50.0 if st.k == "winch" else 12.0): return
	var no := missing(q, st)
	if no != "": tell(q.id, no); return
	if st.k == "hold" and "documents from" in st.t: q.intel = q.job.target; _rel(q.fac, q.job.target, -6)
	if "Hand your map" in st.t: _hand_map(q)
	advance(q)

func advance(q: Dictionary) -> void:
	q.job.step += 1
	if q.job.step >= q.job.steps.size():
		var pay: int = D.JOBS[q.job.name].pay
		q.money += pay
		q.done = true; q.duties = q.get("duties", 0) + 1
		if q.job.name in ["Steal intel", "Scout and map"] and q.fac == 0: s.budget += 5000
		if q.job.name == "Steal intel": q.intel = -1
		tell(q.id, "%s complete.%s" % [q.job.name, " $%d earned." % pay if pay > 0 else ""])
		if q.id != me and not q.job.has("by"): tell(me, "%s finished: %s." % [D.full_name(q), q.job.name])
		if q.job.name in ["First day", "Morning briefing"]: tell(q.id, "Now press J, pick something from the list and join in.")
		q.job = {}
	dirty = true

func _hand_map(q: Dictionary) -> void:
	var n := 0
	for c in q.sketch:
		if s.mapped[q.fac][c] == 0: s.mapped[q.fac][c] = 1; n += 1
	q.sketch = {}
	if n == 0: return
	q.money += n * 4
	say("%s returned with a map. %d new areas are on everyone's GPS." % [D.full_name(q), n], q.fac)
	if not pids.is_empty(): _maps.rpc(var_to_bytes(s.mapped).compress(FileAccess.COMPRESSION_GZIP))
	dirty = true

# ------------------------------------------------------------ actions
## The commander's own collection, with a black and gold pistol.
func _new_guns(h: Dictionary) -> void:
	for e in [["SCAR-H", 160], ["P90", 250], ["M1014", 42], ["M82", 40], ["Desert Eagle", 42]]: h.weapons[e[0]] = maxi(h.weapons.get(e[0], 0), e[1])
	if not h.has("mods"): h.mods = {}
	if not h.mods.has("Desert Eagle"): h.mods["Desert Eagle"] = {"fin": "Midnight and gold", "sil": false, "own": ["Midnight and gold"], "hadsil": false}

func act(a: String, d := {}) -> void:
	if is_host: _do(s.members[me], a, d)
	elif online: _act.rpc_id(1, a, d)

@rpc("any_peer", "reliable") func _act(a: String, d: Dictionary) -> void:
	if not is_host: return
	var id: String = pids.get(multiplayer.get_remote_sender_id(), "")
	if id != "": _do(s.members[id], a, d)

func commands(q: Dictionary, t: Dictionary) -> bool: return q.fac == t.fac and (q.rank == 5 or (q.rank >= 3 and t.rank < q.rank))
func near(q: Dictionary, kinds: Array, r := 7.0) -> bool: return not W.nearest_point(kinds, q.pos, r).is_empty()

func _do(q: Dictionary, a: String, d: Dictionary) -> void:
	var t: Dictionary = s.members.get(str(d.get("id", "")), {})
	var top: bool = q.rank == 5
	if not q.bot: bar_of(q)
	match a:
		"step": _step(q)
		"job":
			if not t.is_empty() and D.JOBS.has(d.job) and not D.JOBS[d.job].has("live") and (commands(q, t) or (t.id == q.id and top)):
				give_job(t, d.job, clampi(int(d.get("target", 1)), 0, 4)); tell(t.id, "%s has assigned you: %s." % [D.full_name(q), d.job])
				if main and t.bot: main.ai.reassign(t.id)
		"join": if main: main.ai.roster.join(q, str(d.get("op", "")))
		"take": # picking something to do for yourself
			var j := str(d.get("job", ""))
			if not D.JOBS.has(j) or D.JOBS[j].has("live") or q.status != "ok": return
			give_job(q, j, clampi(int(d.get("target", 1)), 0, 4)); q.job.by = "self"; tell(q.id, "%s: follow the gold marker." % j)
		"fun_start", "fun_join", "fun_quit", "fun_now", "fun_ready", "fun_reset", "fun_drift", "fun_party", "fun_end", "fun_cake", "school_done", "arena_set", "arena_go": if main: main.fun.ask(q, a, d)
		"quit": if not q.job.is_empty(): q.job = {}; dirty = true
		"dropjob": if top and not t.is_empty() and commands(q, t): t.job = {}
		"rank":
			if t.is_empty() or not commands(q, t) or t.id == q.id: return
			var nr := clampi(int(d.rank), 0, 5 if top else q.rank - 1)
			var up: bool = nr > t.rank
			var old := D.full_name(t)
			if t.rank == 0 and nr > 0 and not t.bot: t.suffix = d.get("suffix", "heart") if d.get("suffix", "") in D.SUFFIXES else "heart"
			t.rank = nr
			t.rec = false
			if nr >= 2 and not t.bot:
				var hb := house_for(t.fac, true)
				if hb >= 0: t.house = hb
			if up:
				say("%s is promoted to %s%s." % [old, D.rank_name(nr), (" and will be known as " + D.full_name(t)) if D.full_name(t) != old else ""])
				send_fx("ceremony", {"name": D.full_name(t), "rank": nr, "fac": t.fac, "old": old})
			else: say("%s is now %s." % [old, D.rank_name(nr)], t.fac)
		"role": if not t.is_empty() and commands(q, t) or (top and not t.is_empty() and t.id == q.id): t.role = d.role if d.role in D.ROLES or d.role == "Commander" else t.role; tell(t.id, "Your posting is now: %s." % t.role)
		"mentor": if not t.is_empty() and commands(q, t): t.mentor = str(d.mentor); tell(t.id, "%s is now your mentor." % D.full_name(s.members[t.mentor])) if s.members.has(t.mentor) else null
		"recommend": if not t.is_empty() and t.mentor == q.id: t.rec = true; tell(me, "%s recommends %s for promotion." % [D.full_name(q), D.full_name(t)])
		"pay":
			if t.is_empty() or not commands(q, t): return
			var n := clampi(int(d.n), -5000, 50000)
			if n > 0 and s.budget < n: tell(q.id, "The budget cannot cover that."); return
			t.money = maxi(0, t.money + n)
			if q.fac == 0: s.budget -= n
			tell(t.id, ("Bonus from %s: $%d." if n > 0 else "%s has docked your pay: $%d.") % [D.full_name(q), absi(n)])
		"wage": if top and q.fac == 0: s.wages[clampi(int(d.rank), 0, 5)] = clampi(int(d.n), 0, 5000)
		"fund":
			var n := clampi(int(d.n), 0, q.money)
			if q.fac == 0: q.money -= n; s.budget += n; tell(q.id, "You put $%d into Thunder's budget." % n)
		"hire":
			if top and q.fac == 0:
				if s.budget < 1500: tell(q.id, "Hiring costs $1500 and the budget is short."); return
				s.budget -= 1500
				var id := _bot(0, "Private %s" % ["Alder", "Moss", "Heron", "Cinder", "Finch", "Bracken", "Sorrel", "Quill"][rng.randi() % 8], 1, d.get("role", "Infantry"), false)
				if main: main.ai.add_bot(id)
		"pact":
			var f := clampi(int(d.f), 0, 4)
			if not top or f == q.fac: return
			if d.v == 1 and s.rel[q.fac][f] < 10: tell(q.id, "%s refuses. Relations need to be better first." % D.FACTIONS[f].leader); return
			if d.v == 2: _rel(q.fac, f, -30)
			_pact(q.fac, f, clampi(int(d.v), 0, 2)); say("%s and %s are now %s." % [D.FACTIONS[q.fac].name, D.FACTIONS[f].name, ["neutral", "allies", "at war"][int(d.v)]])
		"gift":
			var f := clampi(int(d.f), 0, 4)
			if top and q.fac == 0 and s.budget >= 5000: s.budget -= 5000; _rel(0, f, 8); tell(q.id, "%s accepts the supplies." % D.FACTIONS[f].leader)
		"auto": if top: s.auto = not s.auto
		"missile":
			var f := clampi(int(d.f), 0, 4)
			if not top or f == q.fac: return
			if Front.out(q.fac, "silo"): tell(q.id, "The missile silos are wrecked. They have to be mended first."); return
			if s.budget < 40000: tell(q.id, "A launch costs $40,000 and the budget is short."); return
			s.budget -= 40000
			_rel(q.fac, f, -90); _pact(q.fac, f, 2)
			say("MISSILE LAUNCH authorised by %s. Target: %s Base." % [D.full_name(q), D.FACTIONS[f].name])
			if main: main.launch_missile(q.fac, f)
		"buy": _buy(q, d)
		"gunmod":
			var w := str(d.get("w", ""))
			if not q.weapons.has(w) or D.WEAPONS[w].mag == 0: return
			if not q.has("mods"): q.mods = {}
			var md: Dictionary = q.mods.get(w, {"fin": "", "sil": false, "own": [], "hadsil": false})
			if d.has("fin") and Gunsmith.FINISHES.has(str(d.fin)):
				var fi := str(d.fin)
				if fi != "Standard" and not fi in md.own:
					if q.money < Gunsmith.FINISHES[fi]: tell(q.id, "You cannot afford that."); return
					q.money -= Gunsmith.FINISHES[fi]; md.own.append(fi)
				md.fin = "" if fi == "Standard" else fi
			if d.has("sil") and not w in Gunsmith.LOUD:
				if d.sil and not md.hadsil:
					if q.money < 700: tell(q.id, "You cannot afford that."); return
					q.money -= 700; md.hadsil = true
				md.sil = bool(d.sil)
			q.mods[w] = md
		"squad": if main and q.status == "ok": main.ai.tac.order(q, d)
		"eat":
			var it: String = d.item
			if q.items.get(it, 0) > 0 and D.ITEMS[it].has("food"):
				if q.food >= 99 and q.rest >= 99 - 10 * int(not D.ITEMS[it].has("rest")): tell(q.id, "You are not hungry. Save it for later."); return
				_take(q, it); tell(q.id, "%s: +%d food%s." % [it, D.ITEMS[it].food, ", +%d rest" % D.ITEMS[it].rest if D.ITEMS[it].has("rest") else ""]); q.food = minf(100, q.food + D.ITEMS[it].food); q.rest = minf(100, q.rest + D.ITEMS[it].get("rest", 0))
		"meal": if near(q, ["eat", "serve"], 14): q.food = minf(100, q.food + 60); tell(q.id, "A hot meal from the mess hall.")
		"cook": if near(q, ["stove"]): q.food = minf(100, q.food + 40); tell(q.id, "You cook something simple.")
		"sleep":
			if near(q, ["sleep"], 6):
				q.rest = 100.0; q.hp = minf(100, q.hp + 40); q.food = maxf(5, q.food - 12); q.sleeping = true
				var awake := 0
				for x in s.members.values(): if not x.bot and (x.on or x.id == me) and not x.get("sleeping", false): awake += 1
				if awake == 0 and (s.hour > 19 or s.hour < 6):
					var skip = s.hour > 6
					s.hour = 6.0; last_hour = 5
					if skip: s.day += 1
					for x in s.members.values(): x.erase("sleeping")
					send_fx("morning", {})
				elif awake > 0: tell(q.id, "Rested. The night will pass once everyone is in bed.")
		"wake": q.erase("sleeping")
		"heal":
			if near(q, ["heal", "patient"], 8): q.hp = 100.0; tell(q.id, "The medics patch you up.")
		"bandage":
			if q.hp >= 100: tell(q.id, "You are not hurt.")
			elif q.items.get("Bandage", 0) <= 0: tell(q.id, "You have no bandages. Shops and the armoury have them.")
			else: _take(q, "Bandage"); q.hp = minf(100, q.hp + 35); tell(q.id, "Bandaged. +35 health, %d left." % q.items.get("Bandage", 0))
		"bar": # move something on the quick bar, or take it off
			var b := bar_of(q); var i := int(d.get("i", -1)); var it := str(d.get("it", ""))
			if i < 0 or i > 8: return
			if not q.has("barx"): q.barx = []
			if it == "":
				if b[i] != "" and b[i] != "-" and not b[i] in q.barx: q.barx.append(b[i])
				b[i] = "-"
			elif owns(q, it):
				var k := b.find(it)
				if k >= 0: b[k] = b[i]
				elif b[i] != "" and b[i] != "-" and not b[i] in q.barx: q.barx.append(b[i])
				b[i] = it; q.barx.erase(it)
			q.bar = b
		"give": # hand something to another player standing next to you
			var it := str(d.get("it", "")); var n := maxi(1, int(d.get("n", 1)))
			if t.is_empty() or t.bot or t.id == q.id or t.pos.distance_to(q.pos) > 8.0: tell(q.id, "Stand closer to them first."); return
			if q.weapons.has(it):
				t.weapons[it] = t.weapons.get(it, 0) + q.weapons[it]; q.weapons.erase(it); n = 1
				if q.get("mods", {}).has(it):
					if not t.has("mods"): t.mods = {}
					if not t.mods.has(it): t.mods[it] = q.mods[it]
					q.mods.erase(it)
			elif q.items.get(it, 0) > 0:
				n = mini(n, q.items[it]); for i in n: _take(q, it)
				t.items[it] = t.items.get(it, 0) + n
			else: return
			tell(q.id, "You gave %s %d x %s." % [D.full_name(t), n, it]); tell(t.id, "%s gave you %d x %s." % [D.full_name(q), n, it])
		"grenade": if q.items.get("Grenade", 0) > 0: _take(q, "Grenade"); if main: main.throw_grenade(q.id, d.pos, d.vel)
		"ammo": if q.weapons.has(d.w): q.weapons[d.w] = maxi(0, int(d.n))
		"armoury":
			if near(q, ["armoury"], 8):
				var kit := {"M4A1": 180, "M9": 60}
				if q.rank >= 2 or q.role == "Tank crew": kit["MP5"] = 180
				if q.rank >= 3: kit["M24"] = 40
				if q.role == "Infantry" and q.rank >= 2: kit["M249"] = 300
				if q.rank >= 2 and q.role in ["Infantry", "Scout", "Spy"]: kit["P90"] = 200
				if q.rank >= 3: kit["M1014"] = 42; kit["SCAR-H"] = 160
				if q.rank == 5: kit["M82"] = 40; kit["Desert Eagle"] = 42
				if q.rank == 0: kit = {"M9": 60, "M4A1": 90}
				for w in kit: q.weapons[w] = maxi(q.weapons.get(w, 0), kit[w])
				for w in q.weapons: q.weapons[w] = maxi(q.weapons[w], D.WEAPONS[w].mag * 5)
				q.items["Bandage"] = maxi(q.items.get("Bandage", 0), 3)
				if q.rank >= 1: q.items["Grenade"] = maxi(q.items.get("Grenade", 0), 2)
				tell(q.id, "Kit drawn: guns and ammunition topped up, plus bandages%s." % (" and grenades" if q.rank >= 1 else ""))
		"map": if near(q, ["command"], 10): _hand_map(q)
		"revive": if not t.is_empty() and t.status == "down" and t.pos.distance_to(q.pos) < 6: t.status = "ok"; t.hp = 40.0; tell(t.id, "%s got you back on your feet." % D.full_name(q)); if main: main.ai.revived(t.id)
		"winch":
			if t.is_empty() or t.status != "down" or not allied(q.fac, t.fac) or main == null or not main.seats.has(q.id): return
			var v: Dictionary = s.vehicles.get(main.seats[q.id][0], {})
			if v.is_empty() or D.VEHICLES[v.model].kind != "heli" or Vector2(v.pos.x - t.pos.x, v.pos.z - t.pos.z).length() > 16: return
			if t.bot: t.hp = 100.0; main.ai.bots[t.id].t = 0.0; tell(q.id, "%s is safely aboard and on the way to hospital." % D.full_name(t))
			else:
				var used := main.seats.values().filter(func(x): return x[0] == v.id).map(func(x): return x[1]) as Array
				var st := 0
				while st in used: st += 1
				if st >= D.VEHICLES[v.model].seats: tell(q.id, "There is no free seat."); return
				t.status = "ok"; t.hp = 50.0
				send_fx("seat", {"id": t.id, "veh": v.id, "seat": st}); tell(t.id, "%s winched you to safety." % D.full_name(q))
		"rope":
			if main and main.seats.has(q.id) and d.get("pos") is Vector3: send_fx("rope", {"veh": main.seats[q.id][0], "pos": d.pos, "n": clampf(float(d.get("n", 9)), 1, 12), "by": q.id, "on": bool(d.get("on", true))})
		"bail":
			if q.status == "jail" and q.get("cop", false) and main:
				if q.money < q.bail: tell(q.id, "You cannot afford the $%d bail. You will have to wait." % q.bail); return
				q.money -= q.bail; main.ai.police.release(q, "Bail paid: $%d. You are free to go." % q.bail)
		"giveup": if q.status == "down": rescue(q)
		"escape":
			if q.status == "jail":
				q.status = "ok"
				if q.get("cop", false):
					q.erase("cop"); q.erase("term")
					if main: main.ai.police.crime(q, 2, "breaking out of jail")
				else: _rel(q.fac, q.jail, -3)
				send_fx("escape", {"id": q.id}); tell(q.id, "The lock gives. Get out of here!")
		"hit": if main: main.host_hit(q.id, str(d.get("target", "")), str(d.get("veh", "")), clampf(float(d.dmg), 0, 1500))
		"spent", "homing", "flares", "rearm":
			var v: Dictionary = s.vehicles.get(str(d.get("veh", "")), {})
			if main == null or v.is_empty() or not main.duo.may(q, v): return
			var am := ammo(v)
			match a:
				"spent": if d.n is Dictionary: for k in d.n: if am.has(k): am[k] = maxi(0, am[k] - int(d.n[k]))
				"homing":
					var o: Dictionary = s.vehicles.get(str(d.tgt), {})
					if s.has("arena"):
						if am.get("Missiles", 0) > 0 and main.fun.hostile(q.id, str(d.tgt)): main.airwar.launch(v, str(d.tgt), q.id, d.vel, d.pos)
					elif str(d.tgt).begins_with("tr"):
						if am.get("Missiles", 0) > 0 and main.fun.ev.get("k", "") == "school": main.airwar.launch(v, str(d.tgt), q.id, d.vel, d.pos)
					elif am.get("Missiles", 0) > 0 and not o.is_empty() and not allied(o.fac, q.fac): main.airwar.launch(v, o.id, q.id, d.vel, d.pos)
				"flares": if am.get("Flares", 0) > 0: main.airwar.flares(v.id)
				"rearm":
					if v.pos.distance_to(v.home) < 45 or near(q, ["service"], 20): v.ammo = Arsenal.full(v.model); v.fuel = 1.0; dirty = true; tell(q.id, "Rearmed and refuelled.")
		"rocket": if d.pos is Vector3 and d.vel is Vector3: send_fx("rocket", {"pos": d.pos, "vel": d.vel})
		"bomb": if d.pos is Vector3 and d.vel is Vector3: send_fx("bomb", {"pos": d.pos, "vel": d.vel, "by": q.id})
		"coat": if main: main.honours.paint(q, str(d.p))
		"surp": if main and main.surprise: main.surprise.act(q, d)
		"quiet": if top: s.quiet = bool(d.on)
		"pace": if top: s.pace = clampi(int(d.v), 0, 2); dirty = true; Pace.start()
		"mark": if main and d.pos is Vector3 and (d.pos == Vector3.INF or d.pos.is_finite()): send_fx("mark", {"by": q.id, "pos": d.pos, "veh": str(d.veh), "fac": q.fac})
		"swap": if main and d.vel is Vector3 and d.vel.is_finite(): main.duo.swap(q, d.vel.limit_length(350.0))
		"mend": if main and d.at is Vector2: main.front.help(q, str(d.k), d.at)
		"pothole": if main and s.vehicles.has(str(d.veh)): main.host_hit("", "", str(d.veh), D.VEHICLES[s.vehicles[str(d.veh)].model].hp * 0.18)
		"post_go":
			var i := clampi(int(d.i), 0, W.POSTS.size() - 1)
			if not top or not main: return
			if s.budget < 3000: tell(q.id, "There is not enough in the budget."); return
			var why: String = main.front.order(q.fac, i, D.full_name(q))
			if why != "": tell(q.id, why)
			else: s.budget -= 3000
		"bombers":
			var f := clampi(int(d.f), 0, 4)
			if not top or not main or not at_war(q.fac, f): return
			if s.budget < 4000: tell(q.id, "There is not enough in the budget."); return
			if main.airwar.raid(q.fac, f): s.budget -= 4000; say("Bombers are leaving for %s Base." % D.FACTIONS[f].name, q.fac)
			else: tell(q.id, "No bombers can leave right now. They are already up, or the runway is shut.")
		"boom": if main and s.vehicles.has(str(d.get("veh", ""))): main.explode(d.pos, clampf(d.get("r", 7.0), 1, 9), q.id)
		"msg":
			var text := str(d.text).substr(0, 240)
			s.msgs.append({"from": q.id, "to": str(d.to), "text": text, "day": s.day, "hour": s.hour})
			while s.msgs.size() > 200: s.msgs.pop_front()
			if d.to == "all": say("%s: %s" % [D.full_name(q), text], q.fac)
			else: tell(str(d.to), "Message from %s: %s" % [D.full_name(q), text])
			if not t.is_empty() and t.bot: s.msgs.append({"from": t.id, "to": q.id, "text": bot_line(t), "day": s.day, "hour": s.hour})
		"call":
			if t.is_empty() or t.bot: return
			if q.call == t.id: q.call = ""; t.call = "" if t.call == q.id else t.call; return
			q.call = t.id
			tell(t.id, "%s is calling you. Open Phone > Calls to answer." % D.full_name(q) if t.call != q.id else "Call connected.")
		"notes": q.notes = str(d.text).substr(0, 8000)
		"furnish": if q.items.get(d.item, 0) > 0 and D.FURNISHINGS.has(d.item): _take(q, d.item); q.furn.append({"item": d.item, "pos": d.pos, "yaw": float(d.yaw)})
		"unfurnish":
			var i := int(d.i)
			if i >= 0 and i < q.furn.size(): var g: String = q.furn[i].item; q.items[g] = q.items.get(g, 0) + 1; q.furn.remove_at(i)
		"house":
			var si := int(d.site)
			var bi := int(d.b)
			if si < 0 or si >= W.sites.size() or bi < 0 or bi >= W.sites[si].buildings.size(): return
			var ty: String = W.sites[si].buildings[bi].type
			if not ty in ["townhouse", "estate"]: return
			var cost: int = 42000 if ty == "townhouse" else 88000
			for x in s.members.values(): if [si, bi] in x.homes: tell(q.id, "That house is already owned."); return
			if q.money < cost: tell(q.id, "That house costs $%d." % cost); return
			q.money -= cost; q.homes.append([si, bi]); tell(q.id, "The keys are yours. Welcome home.")
		"fine":
			var n := mini(q.money, clampi(int(d.n), 0, 1000)); q.money -= n
			if str(d.why).begins_with("speeding") and main:
				var sp: Array = q.get("tickets", [0, 0])
				sp = [s.day, (sp[1] if sp[0] == s.day else 0) + 1]
				q.tickets = sp
				if sp[1] >= 3: main.ai.police.crime(q, 1, "dangerous driving")
				elif sp[1] == 2: tell(q.id, "One more speeding ticket today and the police will come after you.")
			tell(q.id, "Police fine: $%d for %s." % [n, str(d.why).substr(0, 40)])
		"look": if d.get("look") is Dictionary: q.look = Looks.clean(d.look); changed.emit(); dirty = true # how a player made themselves look
		"person": # the host designs people
			if q.id != me or not is_host: return
			if t.is_empty():
				if not d.has("new"): return
				var nn := str(d.new).strip_edges().substr(0, 24)
				if nn == "": return
				var id := _bot(clampi(int(d.fac), 0, 4), nn, 1, "Infantry", true)
				s.members[id].pos = q.pos
				if main: main.ai.add_bot(id)
				tell(me, "%s has joined %s." % [nn, D.FACTIONS[s.members[id].fac].name]); dirty = true; return
			if d.has("name") and str(d.name).strip_edges() != "": t.fixed = str(d.name).strip_edges().substr(0, 24)
			if d.has("look"): var lk: Dictionary = t.get("look", {}).duplicate(); lk.merge(Looks.clean(d.look), true); t.look = lk
			if d.has("role") and d.role in D.ROLES: t.role = d.role; if main: main.ai.reassign(t.id)
			if d.has("rank"): t.rank = clampi(int(d.rank), 0, 5)
			if d.has("home"): t.home = "mansion" if d.home == "mansion" else ""; if main: main.ai.reassign(t.id)
			if d.has("lines"): t.lines = d.lines
			if d.has("partner"):
				var o: Dictionary = s.members.get(d.partner, {})
				if o.is_empty():
					if s.members.has(t.get("partner", "")): s.members[t.partner].partner = ""
					t.partner = ""
				elif o.id != t.id: pair(t, o)
			changed.emit()
		"talk": # hold still while somebody speaks to you
			if main: main.ai.hail(str(d.get("id", "")), q, 4.0 if d.get("on", true) else 0.0)
		"suspicious":
			var f := clampi(int(d.f), 0, 4)
			if f != q.fac: _rel(q.fac, f, -3); tell(q.id, "The locals have reported your military vehicle to %s." % D.FACTIONS[f].name)
		"valet": # have one of your own vehicles brought to you
			var v: Dictionary = s.vehicles.get(str(d.veh), {})
			if v.is_empty() or v.owner != q.id: return
			if q.status != "ok": tell(q.id, "Not right now."); return
			if v.hp <= 0: tell(q.id, "It is a wreck. The insurers will have it back at home shortly."); return
			if main and main.occupied(v.id): tell(q.id, "Someone is in it."); return
			for f in 5:
				var b: Dictionary = W.base_of(f)
				if not allied(q.fac, f) and absf(q.pos.x - b.c.x) < b.half.x + 60 and absf(q.pos.z - b.c.y) < b.half.y + 60: tell(q.id, "Nobody will drive into %s's base." % D.FACTIONS[f].name); return
			var e := _delivery(q, v)
			if e.is_empty(): tell(q.id, "There is no room here. Try nearer a road."); return
			v.pos = e[0]; v.yaw = e[1]; v.fuel = maxf(v.fuel, 0.5)
			if main: main._put_vehicle(v.id, v.pos, Quaternion(Vector3.UP, v.yaw), "", 0, false)
			send_fx("reset", {"veh": v.id, "pos": v.pos, "yaw": v.yaw})
			tell(q.id, "Your %s is here, %d metres away." % [v.model, int(v.pos.distance_to(q.pos))])
		"fuel":
			var v: Dictionary = s.vehicles.get(str(d.veh), {})
			if v.is_empty() or not near(q, ["fuel", "service"], 16): return
			var cost := 0 if near(q, ["service"], 16) else int((1.0 - v.fuel) * 70)
			if q.money >= cost: q.money -= cost; v.fuel = 1.0; tell(q.id, "Tank filled." + (" $%d." % cost if cost else ""))
		"repair":
			var v: Dictionary = s.vehicles.get(str(d.veh), {})
			if v.is_empty(): return
			var free := near(q, ["service"], 16)
			if free or q.items.get("Repair kit", 0) > 0:
				if not free: _take(q, "Repair kit")
				v.hp = float(D.VEHICLES[v.model].hp); tell(q.id, "Good as new.")
			else: tell(q.id, "You need a repair kit, or the garage on base.")
	dirty = true

func _take(q: Dictionary, it: String) -> void:
	q.items[it] -= 1
	if q.items[it] <= 0: q.items.erase(it)

func _buy(q: Dictionary, d: Dictionary) -> void:
	var it := str(d.get("item", ""))
	var n := clampi(int(d.get("n", 1)), 1, 20) if D.ITEMS.has(it) and it != "Ammo box" else 1
	var sold = D.ITEMS.has(it) and near(q, ["shop_food", "shop_guns", "shop_meal"]) or D.WEAPONS.has(it) and near(q, ["shop_guns"]) or D.FURNISHINGS.has(it) and near(q, ["shop_home"]) or D.VEHICLES.has(it) and D.VEHICLES[it].price > 0 and near(q, ["shop_cars"])
	if not sold: return
	var price := price_of(q, it) * n
	if D.WEAPONS.has(it) and q.weapons.has(it) and D.WEAPONS[it].mag == 0: tell(q.id, "You already have one."); return
	if q.money < price: tell(q.id, "You cannot afford that."); return
	q.money -= price
	if not D.VEHICLES.has(it): tell(q.id, "Bought %s for $%d." % ["%s ammunition" % it if q.weapons.has(it) else (it if n == 1 else "%d x %s" % [n, it]), price])
	if D.WEAPONS.has(it): q.weapons[it] = q.weapons.get(it, 0) + D.WEAPONS[it].mag * 4
	elif D.VEHICLES.has(it):
		var p: Dictionary = W.nearest_point(["shop_cars"], q.pos, 20)
		var b: Dictionary = W.sites[p.site].buildings[p.b]
		var st: Vector2 = W.sites[p.site].c + b.street.lerp(b.front, 0.35)
		add_vehicle(it, q.fac, q.id, Vector3(st.x, W.sites[p.site].h + 0.4, st.y), b.rot + PI / 2)
		tell(q.id, "Your %s is waiting outside." % it)
	elif it == "Ammo box":
		for w in q.weapons: q.weapons[w] += D.WEAPONS[w].mag * 3
	else: q.items[it] = q.items.get(it, 0) + n

## What one of these costs. A gun you already own only needs ammunition.
func price_of(q: Dictionary, it: String) -> int:
	if D.WEAPONS.has(it): return maxi(20, D.WEAPONS[it].price / 20) if q.weapons.has(it) else D.WEAPONS[it].price
	if D.ITEMS.has(it): return D.ITEMS[it].price
	if D.FURNISHINGS.has(it): return D.FURNISHINGS[it]
	return D.VEHICLES[it].price

func owns(q: Dictionary, it: String) -> bool: return q.weapons.has(it) or q.items.get(it, 0) > 0

## The nine things on number keys 1 to 9. New things go into empty places by themselves.
func bar_of(q: Dictionary) -> Array:
	var b: Array = q.get("bar", [])
	var off: Array = q.get("barx", [])
	var fresh := b.is_empty()
	while b.size() < 9: b.append("")
	for i in 9: if D.WEAPONS.has(b[i]) and not q.weapons.has(b[i]): b[i] = "" # sold or given away; used-up supplies keep their place
	var main_g: Array = q.weapons.keys().filter(func(w): return D.WEAPONS[w].slot == 0); var side: Array = q.weapons.keys().filter(func(w): return D.WEAPONS[w].slot == 1); var blade: Array = q.weapons.keys().filter(func(w): return D.WEAPONS[w].slot == 2)
	var want: Array = main_g.slice(0, 4) + side.slice(0, 1) + blade.slice(0, 1) + ["Bandage", "Grenade"] + ["Ready meal", "Sandwich", "Coffee", "Apple"].filter(func(x): return q.items.get(x, 0) > 0).slice(0, 1) if fresh else main_g + side + blade + ["Bandage", "Grenade", "Ready meal", "Sandwich", "Coffee", "Apple", "Repair kit"]
	for w in want:
		if w in b or w in off or not owns(q, w): continue
		var i := b.find("")
		if i < 0: break
		b[i] = w
	q.bar = b
	return b

func bed_of(q: Dictionary) -> Vector3:
	for h in q.get("homes", []):
		if W.sites[h[0]].type == "mansion": return W.find_points("sleep", h[0])[0].pos
	var b: int = q.house
	for p in W.points: if p.kind == "sleep" and p.site == q.fac * 3 and p.b == b: return p.pos
	var l := W.find_points("sleep", q.fac * 3).filter(func(p): return W.sites[p.site].buildings[p.b].type == "barracks")
	return l[0].pos

## The nearest good place to leave someone's vehicle: roads first, and not on top of anything.
func _delivery(q: Dictionary, v: Dictionary) -> Array:
	var P := Vector2(q.pos.x, q.pos.z)
	var air: bool = D.VEHICLES[v.model].kind == "heli"
	var best := []
	var bs := INF
	for r in range(6, 66, 4):
		if r + 0.0 > bs: break
		for i in 16:
			var c := P + Vector2.from_angle(TAU * i / 16.0 + r) * (r + (8 if air else 0))
			var rd: Dictionary = {} if air else W.road_at(c)
			var yaw := 0.0
			if not rd.is_empty():
				var dir: Vector2 = rd.dir
				c += dir.orthogonal() * (-rd.hw * 0.5 - rd.off); yaw = atan2(-dir.x, -dir.y) # park on the right
			var sc := P.distance_to(c) + (18.0 if rd.is_empty() and not air else 0.0)
			if sc >= bs or P.distance_to(c) < 4: continue
			if s.vehicles.values().any(func(x): return x.id != v.id and Vector2(x.pos.x, x.pos.z).distance_to(c) < (13.0 if air else 6.0)): continue
			if not W.open_spot(c, 6.5 if air else 2.4): continue
			best = [W.at(c, 0.3), yaw]; bs = sc
	return best

func bot_line(q: Dictionary) -> String:
	if q.get("partner", "") == me and me != "" and rng.randf() < 0.5: return ["There you are. I was hoping I'd run into you.", "Be careful out there today, all right?", "Dinner tonight? Just the two of us.", "You work too hard. Come home early.", "I'm proud of you, you know."].pick_random()
	if not q.get("lines", []).is_empty() and rng.randf() < 0.8: return q.lines.pick_random()
	if D.PERSONALITY.has(q.fixed) and rng.randf() < 0.75: return D.PERSONALITY[q.fixed][rng.randi() % D.PERSONALITY[q.fixed].size()]
	var o := ["All quiet.", "Long day. I could eat.", "Keep your eyes open out there."]
	if s.weather in [2, 3]: o.append("Miserable weather for a patrol.")
	if q.fac == 0 and at_war(0, 1): o.append("Sky's been pushing at the border again.")
	if not q.job.is_empty(): o.append("Can't stop. I'm on %s." % q.job.name.to_lower())
	return o[rng.randi() % o.size()]

## Someone has run out of time while down: captured if inside enemy ground, otherwise hospital.
func rescue(q: Dictionary) -> void:
	if q.get("wanted", 0) > 0 and main: main.ai.police.arrest(q); return
	var p := Vector2(q.pos.x, q.pos.z)
	var f: int = W.territory(p)
	q.status = "ok"
	if f != q.fac and not allied(f, q.fac) and p.distance_to(D.FACTIONS[f].center) < 1100:
		q.status = "jail"; q.jail = f; q.hp = 60.0; q.sketch = {}; q.intel = -1
		if not q.job.is_empty() and q.job.name in ["Steal intel", "Scout and map"]: q.job.step = 0
		_rel(q.fac, f, -5)
		var c: Vector3 = _pt("cell", f * 3)[0]
		send_fx("teleport", {"id": q.id, "pos": c}); q.pos = c
		say("%s has been captured by %s!" % [D.full_name(q), D.FACTIONS[f].name], q.fac)
	else:
		var bill := mini(q.money, 150)
		q.money -= bill; q.hp = 80.0
		var c: Vector3 = _pt("patient", q.fac * 3)[0]
		send_fx("teleport", {"id": q.id, "pos": c}); q.pos = c
		tell(q.id, "You wake up in the base hospital. The bill is $%d." % bill)
	dirty = true
