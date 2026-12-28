class_name Arena
extends Fun
## Ten against ten in jets, started from the main menu. It runs in a throwaway world, so nothing here touches the real one.

const TEAM := 10
const GOALS := [10, 20, 30, 50]
const LIMIT := 900.0
const MIX := ["Fighter jet", "Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Fighter jet", "Viper light fighter", "Shade stealth jet", "Fighter jet", "Arrow interceptor", "Titan heavy fighter"]
## How the computer flies each one: turn, top speed.
const FLY := {"Fighter jet": [1.0, 182.0], "Viper light fighter": [1.16, 172.0], "Arrow interceptor": [0.8, 215.0], "Titan heavy fighter": [0.9, 186.0], "Shade stealth jet": [1.0, 178.0], "Boar ground attacker": [0.85, 140.0]}
const MODES := [["10 vs 10", "Ten jets on each side. Shoot down the red ones."], ["Protect the bomber", "Fly with a big slow bomber and keep the enemy off it until it gets home."], ["Waves", "You and your friends against wave after wave. Everyone shares the same lives."]]
const WAVES := 8
const ROUTE := [Vector2(-4000, -2300), Vector2(3300, -2300), Vector2(3300, 1900), Vector2(-3400, 1900)] # the bomber's way home, round the arena
const COL := [Color("5fb4ff"), Color("ff5f4a")]
const BIG := 0.045 # how much of the damage gets through to the bomber
var feed: Array = []     # who got whom: {t, a, b, sa, sb}
var hold := []           # where to wait before the start
var down_t := 0.0
var down_by := ""
var far_t := 0.0
var wave_t := 0.0
var away := []           # shot down, and when they are back
var wave_s := ""

static func mode() -> int: return G.s.arena.get("mode", 0)
func _size(s: int) -> int: return TEAM if mode() == 0 else (4 if s == 0 else (6 if mode() == 1 else 0))
static func on_now() -> bool: return G.s.has("arena")

func mine() -> bool: return not ev.is_empty() and ev.who.has(G.me)
func duel() -> bool: return mine()
func racing() -> bool: return false
func closed(_p: Vector2) -> bool: return false
func held() -> bool: return mine() and (ev.st in ["load", "count"] or not ev.who[G.me].ready)
func title(_e := ev) -> String: return MODES[mode()][0]
func on() -> bool: return mine() and ev.st == "go"

func side_of(vid: String) -> int:
	if vid.begins_with("ta"): return int(vid[2])
	for w in ev.get("who", {}).values(): if w.veh == vid: return w.side
	return -1
func foe(vid: String) -> bool:
	if not mine(): return false
	var s := side_of(vid)
	return s >= 0 and s != ev.who[G.me].side
func hostile(id: String, vid: String) -> bool: return ev.who.has(id) and side_of(vid) >= 0 and side_of(vid) != ev.who[id].side

# ------------------------------------------------------------ host: teams
func ask(q: Dictionary, a: String, d: Dictionary) -> void:
	if ev.is_empty() or not ev.who.has(q.id): return
	var w: Dictionary = ev.who[q.id]
	match a:
		"fun_ready":
			if str(d.get("veh", w.veh)) != w.veh: return
			w.ready = true; w.safe = 4.0; tell_t = 0.0
		"arena_set":
			var car := str(d.get("car", w.car)); var side := clampi(int(d.get("side", w.side)), 0, 1)
			if not car in Jetsmith.ALL: car = w.car
			if side != w.side and _people(side) >= TEAM or mode() > 0: side = w.side
			if car == w.car and side == w.side: return
			if side != w.side: _bot_out(side); w.side = side; q.fac = side; _fill()
			w.car = car; q.jet = car; _give(q.id)
		"arena_go": if q.id == "host" and ev.st == "done": ev.t = 0.0

func _people(side: int) -> int: return ev.who.keys().filter(func(x): return not x.begins_with("ta") and ev.who[x].side == side).size()
func _new_row(nm: String, car: String, side: int) -> Dictionary:
	return {"nm": nm, "car": car, "side": side, "pts": 0, "dead": 0, "hp": 100.0, "veh": "", "ready": false, "safe": 0.0}

func _names(side: int) -> Array: return D.FACTIONS[side].soldiers.filter(func(n): return n != "Bramblestar")
## Keeps both teams at ten.
func _fill() -> void:
	for s in 2:
		var have: Array = ev.who.keys().filter(func(x): return ev.who[x].side == s and x != "ta0_B")
		for j in TEAM:
			var id := "ta%d_%d" % [s, j]
			if have.size() >= _size(s): break
			if ev.who.has(id): continue
			var l := _names(s)
			ev.who[id] = _new_row(l[j] if j < l.size() else ["Vex", "Havoc", "Comet", "Ember", "Wisp", "Tango", "Rook", "Dart", "Flash", "Echo"][j], MIX[j], s)
			ev.who[id].veh = id; ev.who[id].ready = true; have.append(id); _air_foe(id, j)
func _bot_out(side: int) -> void:
	for j in range(TEAM - 1, -1, -1):
		var id := "ta%d_%d" % [side, j]
		if ev.who.has(id): ev.who.erase(id); foes.erase(id); return

func _begin() -> void:
	var c: Dictionary = G.s.arena
	ev = {"k": "war", "tr": 0, "team": true, "by": "host", "st": "load", "t": 60.0, "clock": 0.0, "lv": int(c.lv), "goal": int(c.goal), "score": [0, 0], "who": {}}
	foes.clear(); _fresh(); _fill(); tell_t = 0.0

## What the two team games need at the start of a round.
func _fresh() -> void:
	away.clear()
	for id in ev.who.keys(): if id == "ta0_B" or mode() == 2 and id.begins_with("ta1"): ev.who.erase(id); foes.erase(id)
	if mode() == 1:
		var c: Vector2 = DUEL_AT + ROUTE[0]
		ev.goal = 9999; ev.who["ta0_B"] = _new_row("Bomber", "Cargo plane", 0); ev.who["ta0_B"].veh = "ta0_B"; ev.who["ta0_B"].ready = true; ev.far = 0.0
		foes["ta0_B"] = {"pos": Vector3(c.x, _ground(c) + 900.0, c.y), "dir": Vector3(1, 0, 0), "v": 78.0, "roll": 0.0, "leg": 1, "tgt": "", "fl": 0}
	elif mode() == 2: ev.goal = 9999; ev.wave = 0; ev.gap = 2.0; ev.lives = 0

func _wave() -> void:
	ev.wave += 1; ev.gap = 7.0
	var n := mini(2 + ev.wave + ev.who.keys().filter(func(x): return not x.begins_with("ta")).size() / 2, TEAM)
	var kinds: Array = [["Viper light fighter", "Fighter jet"], ["Fighter jet", "Arrow interceptor"], ["Shade stealth jet", "Viper light fighter", "Fighter jet"], ["Titan heavy fighter", "Arrow interceptor"]][mini((ev.wave - 1) / 2, 3)]
	for j in n:
		var id := "ta1_%d" % j
		ev.who[id] = _new_row(["Vex", "Havoc", "Comet", "Ember", "Wisp", "Tango", "Rook", "Dart", "Flash", "Echo"][j], kinds[j % kinds.size()], 1); ev.who[id].veh = id; ev.who[id].ready = true; _air_foe(id, j)
	G.send_fx("arena_wave", {"n": ev.wave}); tell_t = 0.0

func _again_all() -> void:
	_fresh(); if mode() == 1: _fill()
	ev.st = "count"; ev.t = 5.0; ev.clock = 0.0; ev.score = [0, 0]; ev.erase("won"); tell_t = 0.0
	for id in ev.who: ev.who[id].pts = 0; ev.who[id].dead = 0; _again(id)

func _enter(q: Dictionary) -> void:
	var side := 0 if _people(0) <= _people(1) or q.id == "host" else 1
	if G.s.arena.get("same", true) or mode() > 0: side = 0 if _people(0) < TEAM or mode() > 0 else 1
	_bot_out(side)
	q.fac = side
	if not q.has("jet"): q.jet = "Fighter jet"
	ev.who[q.id] = _new_row(D.full_name(q), q.jet, side)
	_give(q.id)
	G.say("%s joins the fight." % D.full_name(q))

## A fresh jet for a player, in the air behind their own side.
func _give(id: String) -> void:
	var w: Dictionary = ev.who[id]
	if w.veh != "": G.s.vehicles.erase(w.veh); main.falls.loose.erase(w.veh); main.seats.erase(id)
	var sp := _start(w.side)
	w.veh = G.add_vehicle(w.car, w.side, "", sp[0], sp[1]); G.s.vehicles[w.veh].ev = true
	w.ready = false; w.say = 0.9; w.hp = 100.0
	G.s.members[id].pos = sp[0]
	G.dirty = true; tell_t = 0.0

func _start(side: int) -> Array:
	if mode() > 0:
		var mid := DUEL_AT; var way := Vector2(1, 0)
		if foes.has("ta0_B"): mid = Vector2(foes.ta0_B.pos.x, foes.ta0_B.pos.z); way = Vector2(foes.ta0_B.dir.x, foes.ta0_B.dir.z).normalized()
		var o := (-way * rng.randf_range(500, 900) + way.orthogonal() * rng.randf_range(-500, 500)) if side == 0 else way.rotated(rng.randf_range(-1.3, 1.3)) * rng.randf_range(3000, 3600)
		var at_ := mid + o; var look := way if side == 0 else -o.normalized()
		return [Vector3(at_.x, _ground(at_) + rng.randf_range(800, 1200), at_.y), atan2(-look.x, -look.y)]
	var s := -1.0 if side == 0 else 1.0
	var c := DUEL_AT + Vector2(s * rng.randf_range(2700, 3300), rng.randf_range(-1700, 1700))
	return [Vector3(c.x, _ground(c) + rng.randf_range(700, 1100), c.y), -PI / 2 if side == 0 else PI / 2]

func _air_foe(id: String, _j: int) -> void:
	var sp := _start(ev.who[id].side)
	foes[id] = {"pos": sp[0], "dir": Vector3(-sin(sp[1]), 0, -cos(sp[1])), "v": 150.0, "roll": 0.0, "gun": 0.0, "dodge": 0.0, "brk": Vector3.UP, "calm": rng.randf_range(2.0, 4.0), "mis": rng.randf_range(8, 22), "fl": 3, "flt": 0.0,
		"tgt": "", "re": rng.randf(), "floor": 0.0, "ft": 0.0, "am": D.ARMS[ev.who[id].car][1][1] if D.ARMS[ev.who[id].car][1][0] == "Missiles" else 2}

# ------------------------------------------------------------ host: the match
func tick(dt: float) -> void:
	if ev.is_empty(): _begin()
	for q in main.ai.players(): if not ev.who.has(q.id): _enter(q)
	for id in ev.who.keys():
		if id.begins_with("ta"): continue
		var q: Dictionary = G.s.members.get(id, {})
		if q.is_empty() or not q.on and id != G.me:
			var v: String = ev.who[id].veh
			ev.who.erase(id); G.s.vehicles.erase(v); main.seats.erase(id); _fill(); G.dirty = true; tell_t = 0.0
			continue
		var w: Dictionary = ev.who[id]
		w.safe = maxf(0.0, w.safe - dt); q.hp = 100.0; q.food = 100.0; q.rest = 100.0; q.status = "ok"
		if G.s.vehicles.has(w.veh): G.s.vehicles[w.veh].fuel = 1.0
		if w.ready and main.seats.get(id, ["", 0])[0] != w.veh: w.ready = false; w.say = 0.4 # climbed out: straight into a new one
		if not w.ready:
			w.say -= dt
			if w.say <= 0: w.say = 1.5; main.seats[id] = [w.veh, 0]; G.send_fx("seat", {"id": id, "veh": w.veh, "seat": 0})
	ev.t -= dt
	match ev.st:
		"load": if ev.who.values().all(func(w): return w.ready) or ev.t <= 0: ev.st = "count"; ev.t = 5.0; tell_t = 0.0
		"count": if ev.t <= 0: ev.st = "go"; ev.clock = 0.0; ev.t = LIMIT; tell_t = 0.0
		"go":
			ev.clock += dt
			if mode() > 0: _team_game(dt)
			elif ev.score.max() >= ev.goal or ev.t <= 0:
				ev.st = "done"; ev.t = 25.0; tell_t = 0.0
				ev.won = -1 if ev.score[0] == ev.score[1] else (0 if ev.score[0] > ev.score[1] else 1)
		"done": if ev.t <= 0: _again_all()
	for id in foes.keys(): if foes.has(id): _pilot(id, foes[id], dt)
	tell_t -= dt
	if tell_t <= 0: tell_t = 0.35; G.send_fx("fun", {"ev": ev.duplicate(true)})

func _team_game(dt: float) -> void:
	var won := -1
	if mode() == 1:
		ev.t = LIMIT
		for a in away.duplicate():
			a[1] -= dt
			if a[1] <= 0: away.erase(a); var j := int(a[0].get_slice("_", 1)); ev.who[a[0]] = _new_row(["Vex", "Havoc", "Comet", "Ember", "Wisp", "Tango", "Rook", "Dart", "Flash", "Echo"][j], MIX[j], 1); ev.who[a[0]].veh = a[0]; ev.who[a[0]].ready = true; _air_foe(a[0], j)
		if not ev.who.has("ta0_B"): won = 1
		elif ev.far >= 1.0: won = 0
	else:
		ev.t = LIMIT
		if ev.wave == 0: ev.lives = 4 * ev.who.keys().filter(func(x): return not x.begins_with("ta")).size()
		if ev.lives <= 0: won = 1
		elif not ev.who.values().any(func(w): return w.side == 1):
			if ev.wave >= WAVES: won = 0
			else:
				if ev.gap >= 6.99 and ev.wave > 0: G.send_fx("arena_clear", {"n": ev.wave})
				ev.gap -= dt
				if ev.gap <= 0: _wave()
	if won >= 0: ev.st = "done"; ev.t = 25.0; ev.won = won; tell_t = 0.0

## The bomber plods along its route.
func _bomber(r: Dictionary, dt: float) -> void:
	if ev.st in ["go", "done"] and r.leg < ROUTE.size():
		var to: Vector2 = DUEL_AT + ROUTE[r.leg] - Vector2(r.pos.x, r.pos.z)
		if to.length() < 260.0: r.leg += 1
		else:
			var was: Vector3 = r.dir; var up := -INF
			for ah in [0.0, 400.0, 1100.0]: up = maxf(up, _ground(Vector2(r.pos.x, r.pos.z) + Vector2(r.dir.x, r.dir.z) * ah))
			var want := Vector3(to.x, 0, to.y).normalized(); want.y = clampf((up + 850.0 - r.pos.y) / 700.0, -0.12, 0.2); want = want.normalized()
			r.dir = r.dir.slerp(want, minf(1.0, 0.16 * dt / maxf(r.dir.angle_to(want), 0.001))).normalized()
			r.roll = lerpf(r.roll, clampf(angle_difference(atan2(-was.x, -was.z), atan2(-r.dir.x, -r.dir.z)) / maxf(dt, 0.001) * 3.0, -0.5, 0.5), minf(1.0, dt))
			r.pos += r.dir * r.v * dt
			var all := 0.0; var gone := 0.0
			for i in range(1, ROUTE.size()):
				var L: float = ROUTE[i].distance_to(ROUTE[i - 1]); all += L
				if i < r.leg: gone += L
				elif i == r.leg: gone += maxf(0.0, L - to.length())
			ev.far = gone / all
		if r.leg >= ROUTE.size(): ev.far = 1.0
	main._put_vehicle("ta0_B", r.pos, Basis.from_euler(Vector3(asin(clampf(r.dir.y, -1, 1)) + 0.03, atan2(-r.dir.x, -r.dir.z), r.roll)).get_rotation_quaternion(), "Cargo plane", 0.0)
	main.vehicles["ta0_B"].tv = r.dir * r.v

func _alive(id: String) -> bool: return ev.who.has(id) and ev.who[id].ready

func _choose(id: String, r: Dictionary) -> void:
	var on_it := {}
	for x in foes: if x != id and foes[x].tgt != "": on_it[foes[x].tgt] = on_it.get(foes[x].tgt, 0) + 1
	var side: int = ev.who[id].side; var best := ""; var low := INF
	for x in ev.who:
		if ev.who[x].side == side or not _alive(x): continue
		var o := _where(x)
		if o.is_empty(): continue
		var to: Vector3 = o[0] - r.pos
		var c: float = to.length() * (1.0 - 0.35 * r.dir.dot(to.normalized())) + on_it.get(x, 0) * 850.0 - (500.0 if x == r.tgt else 0.0) + (900.0 if ev.who[x].car == "Shade stealth jet" else 0.0)
		if ev.who[x].safe > 0: c += 4000.0
		if x == "ta0_B": c -= 2600.0 if int(id[4]) < 4 else -1500.0 # most of them are after the bomber
		# help a friend who has this one behind them
		if foes.has(x) and foes[x].tgt != "" and ev.who.has(foes[x].tgt) and not foes[x].tgt.begins_with("ta") and to.length() < 2500.0: c -= 500.0
		if c < low: low = c; best = x
	r.tgt = best

func _pilot(id: String, r: Dictionary, dt: float) -> void:
	if id == "ta0_B": _bomber(r, dt); return
	var p: Vector3 = r.pos; var w: Dictionary = ev.who[id]; var F: Array = FLY[w.car]
	if ev.st in ["go", "done"]:
		var turn: float = [0.32, 0.44, 0.58][ev.lv] * F[0]
		for k in ["gun", "dodge", "calm", "mis", "flt", "re", "ft"]: r[k] -= dt
		w.safe = maxf(0.0, w.safe - dt)
		if r.re <= 0 or not _alive(r.tgt): r.re = rng.randf_range(1.0, 1.8); _choose(id, r); _look_behind(id, r)
		var want := Vector3(DUEL_AT.x - p.x, 0, DUEL_AT.y - p.z); var top: float = 150.0
		if r.tgt != "" and ev.st == "go":
			var o := _where(r.tgt)
			if not o.is_empty():
				var far: float = p.distance_to(o[0])
				want = o[0] + o[1] * minf(far / 850.0, 2.0) - p
				top = clampf(o[1].length() + (far - 400.0) * 0.1, 105.0, F[1])
				if far < 190.0: want += r.brk * 260.0
				var an: float = r.dir.angle_to(o[0] - p)
				if r.calm <= 0:
					if an < 0.12 and far < 850.0 and r.gun <= 0:
						r.gun = 0.2
						_tracer(p + r.dir * 8.0, o[0] + Vector3(rng.randf_range(-6, 6), rng.randf_range(-5, 5), rng.randf_range(-6, 6)))
						if rng.randf() < [0.1, 0.17, 0.26][ev.lv]: _hurt(r.tgt, id, 13.0 if r.tgt.begins_with("ta") else [6.0, 8.0, 11.0][ev.lv])
					elif an < 0.22 and far > 600.0 and far < 2600.0 and r.mis <= 0 and r.am > 0 and _inbound(r.tgt) < (1 if r.tgt.begins_with("ta") or ev.lv == 0 else 2) and w.safe <= 0 and ev.who[r.tgt].safe <= 0:
						r.mis = rng.randf_range(16, 30) * [1.6, 1.0, 0.75][ev.lv]; r.am -= 1; main.airwar.n += 1
						G.send_fx("msl", {"id": main.airwar.n, "p": p + Vector3(0, -1, 0) + r.dir * 6.0, "v": r.dir * (r.v + 60.0), "tgt": ev.who[r.tgt].veh, "by": id, "am": 0, "veh": id})
		if r.flt <= 0 and r.fl > 0 and main.airwar.threat(id) < 700.0: # flares and a hard break
			r.flt = 3.0
			if rng.randf() < [0.3, 0.55, 0.8][ev.lv]:
				r.fl -= 1; r.dodge = 2.2; _break(r)
				G.send_fx("flares", {"veh": id})
				for m in main.airwar.msls: if m.tgt == id and rng.randf() < 0.45: G.send_fx("decoy", {"id": m.id})
		if r.dodge > 0: want = r.brk * 100.0 + r.dir * 30.0; turn *= 1.15
		if Vector2(p.x, p.z).distance_to(DUEL_AT) > 5200.0: want = Vector3(DUEL_AT.x - p.x, 0, DUEL_AT.y - p.z)
		want = want.normalized(); want.y = clampf(want.y, -0.6, 0.65)
		if r.ft <= 0:
			r.ft = 0.25; r.floor = -INF
			for ah in [0.0, 2.0, 4.5]: var q: Vector3 = p + r.dir * r.v * ah; r.floor = maxf(r.floor, _ground(Vector2(q.x, q.z)))
		if p.y + r.dir.y * r.v * 3.0 < r.floor + 260.0: want.y = maxf(want.y, 0.45); turn = maxf(turn, 0.7)
		if p.y > r.floor + 2600.0: want.y = minf(want.y, -0.1)
		want = want.normalized()
		var before: Vector3 = r.dir; var ang: float = r.dir.angle_to(want)
		if ang > 3.1: r.dir = r.dir.rotated(Vector3.UP, turn * dt)
		elif ang > 0.0005: r.dir = r.dir.slerp(want, minf(1.0, turn * dt / ang)).normalized()
		r.v = move_toward(r.v, top, dt * 14.0)
		p += r.dir * r.v * dt; r.pos = p
		var rate := angle_difference(atan2(-before.x, -before.z), atan2(-r.dir.x, -r.dir.z)) / maxf(dt, 0.001)
		r.roll = lerpf(r.roll, clampf(rate * 5.0, -1.35, 1.35), minf(1.0, dt * 2.6))
	main._put_vehicle(id, p, Basis.from_euler(Vector3(asin(clampf(r.dir.y, -1, 1)) + 0.03, atan2(-r.dir.x, -r.dir.z), r.roll)).get_rotation_quaternion(), w.car, 0.0)
	main.vehicles[id].tv = r.dir * r.v

func _break(r: Dictionary) -> void: r.brk = (r.dir.cross(Vector3.UP).normalized() * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.UP * rng.randf_range(-0.4, 0.6)).normalized()
## Someone close behind with their nose on this one: break away.
func _look_behind(id: String, r: Dictionary) -> void:
	if r.dodge > -2.0: return
	for x in ev.who:
		if ev.who[x].side == ev.who[id].side or not _alive(x): continue
		var o := _where(x)
		if o.is_empty(): continue
		var to: Vector3 = o[0] - r.pos
		if to.length() < 900.0 and r.dir.dot(to) < 0 and o[2].angle_to(-to) < 0.3: r.dodge = [0.9, 1.6, 2.4][ev.lv]; _break(r); return

func _inbound(id: String) -> int: var v: String = ev.who[id].veh; return main.airwar.msls.filter(func(m): return m.tgt == v).size()

func _tracer(a: Vector3, b: Vector3) -> void:
	if not G.pids.is_empty(): main._shot.rpc(a, b, "rifle")
	if a.distance_squared_to(main.player.global_position) < 6250000.0: main._tracer(a, b, "rifle")

# ------------------------------------------------------------ host: hits
func takes(by: String, target: String, vid: String, dmg: float) -> bool:
	if target != "" or ev.is_empty(): return true
	for id in ev.who:
		if ev.who[id].veh != vid: continue
		if by == "" or by == id:
			if dmg >= 60.0 and ev.who[id].ready and ev.st == "go": _lost(id, "")
		elif ev.who.has(by) and ev.who[by].side != ev.who[id].side: _hurt(id, by, dmg / D.VEHICLES[ev.who[id].car].hp * 100.0 * 3.0)
		return true
	return true

## A missile went off next to it.
func struck(by: String, vid: String) -> void:
	for id in ev.who: if ev.who[id].veh == vid and ev.who.has(by):
		var tough: bool = D.VEHICLES[ev.who[id].car].hp >= 900
		_hurt(id, by, (65.0 if tough else 100.0) if id.begins_with("ta") else (40.0 if tough else 60.0)); return

func _hurt(id: String, by: String, dmg: float) -> void:
	if ev.st != "go" or not _alive(id): return
	var w: Dictionary = ev.who[id]
	if w.safe > 0: return
	if id == "ta0_B": dmg *= BIG
	w.hp -= dmg
	if G.s.members.has(id):
		var o := _where(by)
		G.send_fx("hurt", {"id": id, "by": o[0] if not o.is_empty() else Vector3.ZERO}); tell_t = 0.0
	if w.hp <= 0: _lost(id, by)

func _lost(id: String, by: String) -> void:
	var w: Dictionary = ev.who[id]
	w.dead += 1; ev.score[1 - w.side] += 1; tell_t = 0.0
	if by != "": ev.who[by].pts += 1
	var o := _where(id)
	G.send_fx("fun_splash", {"pos": o[0] if not o.is_empty() else Vector3.ZERO, "by": by, "who": id, "a": ev.who[by].nm if by != "" else "", "b": w.nm, "sa": 1 - w.side, "sb": w.side})
	for m in main.airwar.msls.duplicate(): if m.tgt == w.veh: G.send_fx("decoy", {"id": m.id})
	if mode() == 2 and G.s.members.has(id): ev.lives -= 1
	if mode() == 1 and w.side == 1: away.append([id, 16.0])
	if id == "ta0_B" or mode() > 0 and w.side == 1: ev.who.erase(id); foes.erase(id); return # gone, or gone for a while
	_again(id)

func _again(id: String) -> void:
	if id == "ta0_B": return
	var w: Dictionary = ev.who[id]
	w.hp = 100.0; w.safe = 4.0; tell_t = 0.0
	if id.begins_with("ta"): _air_foe(id, 0); return
	var sp := _start(w.side); var v: Dictionary = G.s.vehicles.get(w.veh, {})
	if v.is_empty(): return
	v.erase("ammo"); v.erase("fail"); v.hp = float(D.VEHICLES[v.model].hp); v.home = sp[0]; v.hyaw = sp[1]; main.falls.loose.erase(w.veh)
	G.send_fx("fun_put", {"id": id, "pos": sp[0], "yaw": sp[1], "v": 150.0})

# ------------------------------------------------------------ everyone
func fx(k: String, d: Dictionary) -> void:
	match k:
		"fun_put":
			if d.id != G.me or main.player.veh == null: return
			hold = [d.pos, d.yaw]; _put(main.player.veh, d.pos, d.yaw, d.v); main.player.ars.refill(); main.player.ars.tgt = ""; main.hud.black = 0.6
		"fun_splash":
			main._boom(d.pos, 4.0)
			feed.append({"t": 7.0, "a": d.a, "b": d.b, "sa": d.sa, "sb": d.sb})
			if feed.size() > 6: feed.pop_front()
			if d.by == G.me: main.hud.note("Splash! You got %s." % d.b); main._play_ui("fanfare")
			elif d.who == G.me: down_t = 3.2; down_by = d.a
		"arena_wave": down_t = 0.0; wave_t = 3.0; wave_s = "Wave %d" % d.n; main._play_ui("beepgo"); main.player.ars.refill()
		"arena_clear": wave_t = 4.0; wave_s = "Wave %d cleared!" % d.n; main._play_ui("fanfare")
		_: super.fx(k, d)

func _gates() -> void: pass
func _stage(_dt: float) -> void: pass
func use() -> Dictionary: return {}

func _me(dt: float) -> void:
	var p = main.player
	down_t -= dt; wave_t -= dt
	for f in feed.duplicate(): f.t -= dt; if f.t <= 0: feed.erase(f)
	if not mine(): return
	var w: Dictionary = ev.who[G.me]
	var in_it: bool = p.veh != null and p.veh.vid == w.veh
	if not in_it: hold = []; return
	if hold.is_empty():
		var v: Dictionary = G.s.vehicles.get(w.veh, {})
		if v.is_empty(): return
		hold = [v.home, v.hyaw]
	asked -= dt
	if held(): _put(p.veh, hold[0], hold[1], 150.0)
	if not w.ready and p.placed and asked <= 0: asked = 0.5; p.ars.refill(); p.ars.sel = 0; G.act("fun_ready", {"veh": w.veh})
	if ev.st == "count":
		var n := ceili(ev.t)
		if n != beep and n <= 3: beep = n; main._play_ui("beep")
	if ev.st == "go" and beep != 0: beep = 0; main._play_ui("beepgo")
	if ev.st in ["load", "done"]: beep = 99
	var P: Vector3 = p.global_position
	far_t = far_t + dt if Vector2(P.x, P.z).distance_to(DUEL_AT) > 7500.0 else 0.0

# ------------------------------------------------------------ on the screen
func table() -> Array:
	var l: Array = ev.who.keys()
	l.sort_custom(func(a, b): var x: Dictionary = ev.who[a]; var y: Dictionary = ev.who[b]; return x.pts > y.pts if x.pts != y.pts else x.dead < y.dead)
	return l

func draw(o: Control, f: Font, S: Vector2) -> void:
	if not mine():
		o._out(f, Vector2(S.x / 2 - 300, S.y / 2), "Joining the fight...", HORIZONTAL_ALIGNMENT_CENTER, 600, 30, Color.WHITE); return
	var C := S / 2; var me: Dictionary = ev.who[G.me]; var p = main.player; var gold := Color("d9a520")
	# score
	o.draw_style_box(main.hud._sb(Color(Hud.INK, 0.78), 12), Rect2(C.x - 250, 12, 500, 62))
	if mode() > 0: _team_bar(o, f, C)
	else: for s in 2:
		var x: float = C.x - 235 if s == 0 else C.x + 85
		o.draw_string(f, Vector2(x, 34), D.FACTIONS[s].name.to_upper() + ("  (you)" if me.side == s else ""), HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT, 150, 16, COL[s])
		o.draw_string(f, Vector2(x, 65), str(ev.score[s]), HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT, 150, 30, Color.WHITE)
	if mode() == 0: for s in 2:
		var k: float = clampf(ev.score[s] / float(ev.goal), 0, 1) * 160.0
		o.draw_rect(Rect2(C.x - 5 - k if s == 0 else C.x + 5, 66, k, 4), COL[s])
	if mode() == 0: o.draw_string(f, Vector2(C.x - 90, 34), "First to %d" % ev.goal, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, gold)
	if mode() == 0: o.draw_string(f, Vector2(C.x - 90, 58), clock(maxf(0, ev.t if ev.st == "go" else LIMIT)), HORIZONTAL_ALIGNMENT_CENTER, 180, 18)
	for i in feed.size():
		var e: Dictionary = feed[i]; var a := clampf(e.t, 0, 1); var y := 110.0 + i * 24
		var bw := f.get_string_size(e.b, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; var t: String = "shot down" if e.a != "" else "crashed"; var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var x := S.x - 24
		if e.a == "": o.draw_string(f, Vector2(x - tw, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, a)); x -= tw + 8
		o.draw_string(f, Vector2(x - bw, y), e.b, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(COL[e.sb], a)); x -= bw + 8
		if e.a != "":
			o.draw_string(f, Vector2(x - tw, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, a)); x -= tw + 8
			var aw := f.get_string_size(e.a, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; o.draw_string(f, Vector2(x - aw, y), e.a, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(COL[e.sa], a))
	match ev.st:
		"load": o._out(f, Vector2(C.x - 300, C.y - 120), "Getting everyone ready...", HORIZONTAL_ALIGNMENT_CENTER, 600, 30, Color.WHITE)
		"count": o._out(f, Vector2(C.x - 300, C.y - 60), str(clampi(ceili(ev.t), 1, 3)) if ev.t <= 3 else "Ready", HORIZONTAL_ALIGNMENT_CENTER, 600, 110, gold); o._out(f, Vector2(C.x - 400, C.y - 190), ["Red planes are the enemy. First team to %d wins" % ev.goal, "Keep the red planes away from the bomber", "Beat all %d waves. Everyone shares the lives" % WAVES][mode()], HORIZONTAL_ALIGNMENT_CENTER, 800, 24, Color.WHITE)
		"go": if ev.clock < 1.2: o._out(f, Vector2(C.x - 300, C.y - 60), "GO!", HORIZONTAL_ALIGNMENT_CENTER, 600, 120, Color("6fe08a"))
	if ev.st == "done" or Input.is_key_pressed(KEY_TAB): _board(o, f, C); if ev.st == "done": return
	_marks(o, f, S); _radar(o, S, f)
	o.draw_string(f, Vector2(24, S.y - 196), "%d kills   %d lost   J  change jet" % [me.pts, me.dead], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	if wave_t > 0 and down_t <= 0: o._out(f, Vector2(C.x - 400, C.y - 190), wave_s, HORIZONTAL_ALIGNMENT_CENTER, 800, 48, Color("d9a520"))
	if down_t > 0: o._out(f, Vector2(C.x - 400, C.y - 150), "Shot down by %s" % down_by if down_by != "" else "You crashed", HORIZONTAL_ALIGNMENT_CENTER, 800, 34, Color("ff5a40")); o._out(f, Vector2(C.x - 400, C.y - 116), "Back in with a fresh jet", HORIZONTAL_ALIGNMENT_CENTER, 800, 20, Color.WHITE)
	elif far_t > 0: o._out(f, Vector2(C.x - 400, C.y - 150), "The fight is behind you. Turn back!", HORIZONTAL_ALIGNMENT_CENTER, 800, 26, gold)
	elif p.veh and main.airwar.threat(p.veh.vid) < 1800.0 and (Time.get_ticks_msec() / 200) % 2 == 0: o._out(f, Vector2(C.x - 400, S.y * 0.24), "MISSILE", HORIZONTAL_ALIGNMENT_CENTER, 800, 34, Color("ff5a40"))

func _team_bar(o: Control, f: Font, C: Vector2) -> void:
	var L := HORIZONTAL_ALIGNMENT_LEFT; var R := HORIZONTAL_ALIGNMENT_RIGHT
	if mode() == 1:
		var hp: float = ev.who.ta0_B.hp if ev.who.has("ta0_B") else 0.0
		for e in [["Bomber", hp / 100.0, "%d%%" % ceili(hp), 34.0, Color("6fe08a") if hp > 50 else (Color("d9a520") if hp > 25 else Color("ff5a40"))], ["Way home", ev.get("far", 0.0), "%d%%" % int(ev.get("far", 0.0) * 100), 60.0, COL[0]]]:
			o.draw_string(f, Vector2(C.x - 235, e[3]), e[0], L, -1, 16); o.draw_rect(Rect2(C.x - 130, e[3] - 11, 290, 11), Color(1, 1, 1, 0.15)); o.draw_rect(Rect2(C.x - 130, e[3] - 11, 290 * clampf(e[1], 0, 1), 11), e[4]); o.draw_string(f, Vector2(C.x + 165, e[3]), e[2], R, 70, 16)
		return
	var n: int = ev.who.values().filter(func(w): return w.side == 1).size()
	o.draw_string(f, Vector2(C.x - 235, 52), "Lives  %d" % maxi(0, ev.get("lives", 0)), L, 150, 22, COL[0]); o.draw_string(f, Vector2(C.x - 100, 54), "Wave %d of %d" % [maxi(1, ev.get("wave", 1)), WAVES], HORIZONTAL_ALIGNMENT_CENTER, 200, 26, Color("d9a520")); o.draw_string(f, Vector2(C.x + 85, 52), "%d left" % n if n > 0 else "Get ready", R, 150, 22, COL[1])

## Everyone in the fight, near enough to matter.
func _marks(o: Control, f: Font, S: Vector2) -> void:
	var cam: Camera3D = main.get_viewport().get_camera_3d(); var my: int = ev.who[G.me].side
	if cam == null: return
	for id in ev.who:
		if id == G.me or not ev.who[id].ready: continue
		var n: Vehicle = main.vehicles.get(ev.who[id].veh)
		if n == null or cam.is_position_behind(n.global_position): continue
		var L := cam.global_position.distance_to(n.global_position)
		var bad: bool = ev.who[id].side != my
		if L > (2200.0 if ev.who[id].car == "Shade stealth jet" and bad else 7000.0): continue
		var c := cam.unproject_position(n.global_position); var k := Color(COL[1] if bad else COL[0], clampf(1.15 - L / 8000.0, 0.35, 1.0))
		if not Rect2(Vector2.ZERO, S).has_point(c): continue
		if bad: o.draw_polyline(PackedVector2Array([c + Vector2(0, -11), c + Vector2(11, 0), c + Vector2(0, 11), c + Vector2(-11, 0), c + Vector2(0, -11)]), k, 2.0)
		else: o.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -20), c + Vector2(6, -20), c + Vector2(0, -12)]), k)
		if L < 3500.0: o.draw_string(f, c + Vector2(-60, 27 if bad else -25), "%.1f km" % (L / 1000.0) if bad else ev.who[id].nm, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, k)

func _radar(o: Control, S: Vector2, f: Font) -> void:
	var R := 78.0; var c := Vector2(24 + R, S.y - 24 - R); var p = main.player; var P: Vector3 = p.global_position
	var yw: float = p.veh.global_rotation.y if p.veh else p.yaw
	o.draw_circle(c, R, Color(Hud.INK, 0.72)); o.draw_arc(c, R, 0, TAU, 48, Color(1, 1, 1, 0.3), 1.5); o.draw_arc(c, R / 2, 0, TAU, 32, Color(1, 1, 1, 0.12), 1.0)
	for id in ev.who:
		if id == G.me or not ev.who[id].ready: continue
		var n: Vehicle = main.vehicles.get(ev.who[id].veh)
		if n == null: continue
		var d := Vector2(n.global_position.x - P.x, n.global_position.z - P.z).rotated(yw) / 5000.0
		var bad: bool = ev.who[id].side != ev.who[G.me].side
		if bad and ev.who[id].car == "Shade stealth jet" and d.length() > 0.44: continue
		o.draw_circle(c + d.limit_length(1.0) * (R - 5), 3.5, Color(COL[1] if bad else COL[0], 1.0 if d.length() < 1.0 else 0.45))
	o.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(5, 5), c + Vector2(-5, 5)]), Color.WHITE)
	var hp: float = ev.who[G.me].hp
	o.draw_string(f, Vector2(c.x + R + 14, S.y - 52), "Jet", HORIZONTAL_ALIGNMENT_LEFT, -1, 15); o.draw_rect(Rect2(c.x + R + 14, S.y - 44, 150, 12), Color(1, 1, 1, 0.15)); o.draw_rect(Rect2(c.x + R + 14, S.y - 44, 150 * clampf(hp / 100.0, 0, 1), 12), Color("35c46a") if hp > 45 else Color("d5543f"))

func _board(o: Control, f: Font, C: Vector2) -> void:
	var l := table(); var white := Color.WHITE
	o.draw_style_box(main.hud._sb(Color(Hud.INK, 0.92), 14), Rect2(C.x - 460, C.y - 230, 920, 460))
	var t := "First to %d" % ev.goal if mode() == 0 else title()
	if ev.st == "done" and mode() == 1: t = "The bomber made it home!" if ev.won == 0 else "The bomber was shot down"
	elif ev.st == "done" and mode() == 2: t = "You beat all %d waves!" % WAVES if ev.won == 0 else "You got to wave %d" % ev.wave
	elif ev.st == "done": t = "A draw" if ev.won < 0 else ("You won!" if ev.won == ev.who[G.me].side else "%s wins" % D.FACTIONS[ev.won].name)
	o._out(f, Vector2(C.x - 300, C.y - 178), t, HORIZONTAL_ALIGNMENT_CENTER, 600, 40, Color("d9a520"))
	for s in 2:
		var x := C.x - 430 + s * 450
		o.draw_string(f, Vector2(x, C.y - 132), "%s   %d" % [D.FACTIONS[s].name, ev.score[s]], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, COL[s]); o.draw_string(f, Vector2(x + 270, C.y - 132), "Kills   Lost", HORIZONTAL_ALIGNMENT_RIGHT, 140, 15, Hud.DIM)
		var i := 0
		for id in l:
			var w: Dictionary = ev.who[id]
			if w.side != s: continue
			var y := C.y - 102 + i * 28; i += 1
			if id == G.me: o.draw_rect(Rect2(x - 8, y - 19, 426, 26), Color("d9a520", 0.22))
			o.draw_string(f, Vector2(x, y), w.nm, HORIZONTAL_ALIGNMENT_LEFT, 160, 17, white if not id.begins_with("ta") else Color(1, 1, 1, 0.75)); o.draw_string(f, Vector2(x + 165, y), w.car.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, 100, 14, Hud.DIM)
			o.draw_string(f, Vector2(x + 270, y), str(w.pts), HORIZONTAL_ALIGNMENT_RIGHT, 72, 18); o.draw_string(f, Vector2(x + 340, y), str(w.dead), HORIZONTAL_ALIGNMENT_RIGHT, 66, 18, Hud.DIM)
	if ev.st == "done": o._out(f, Vector2(C.x - 400, C.y + 212), "Next round in %d.   J  change jet, change side or leave" % maxi(0, ceili(ev.t)), HORIZONTAL_ALIGNMENT_CENTER, 800, 18, white)
