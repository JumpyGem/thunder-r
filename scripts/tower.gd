class_name Tower
extends RefCounted
## Decides who has the runway at every airfield. Players and computer pilots ask the same tower. Host only.
## Also brings in visiting aircraft that land, park for a while and leave again.

var main: Node
var fields: Array = []   # per military: on {id: who has the runway}, dep {holding short}, arr {on the way in}
var pilots := {}         # player id -> {f, st, ready, ...}
var vis := {}            # visiting aircraft
var clock := 0.0
var next: Array = [35.0, 60.0, 60.0, 60.0, 60.0, 45.0, 70.0, 15.0]
var talk := {}
var n := 0
var t := 0.0
var rng := RandomNumberGenerator.new()
const STANDS := [150.0, 95.0]
## What each military sends when it visits.
const FLIES := [["Fighter jet", "Viper light fighter", "Titan heavy fighter", "Boar ground attacker"], ["Fighter jet", "Arrow interceptor", "Titan heavy fighter"], ["Viper light fighter", "Arrow interceptor"], ["Fighter jet", "Boar ground attacker"], ["Shade stealth jet", "Fighter jet"]]

func _init() -> void:
	rng.randomize()
	for f in W.FIELDS: fields.append({"on": {}, "dep": {}, "arr": {}})

## +1 or -1: which way the runway is in use. Worked out the same way on every machine.
static var force := 0.0 # for tests
static func active(f: int) -> float:
	if f == 6: return -active(5) # side by side runways are used the same way round
	if force != 0.0: return force
	var al: Vector2 = W.in_base(f, "air", Vector2(1, 0)) - W.in_base(f, "air", Vector2.ZERO)
	var w := Flight.wind(G.s.day, G.s.hour, G.s.weather)
	var head := -Vector2(w.x, w.z).dot(al.normalized())
	return signf(head) if absf(head) > 2.5 else 1.0
static func rw(f: int, dir: float) -> String:
	var al: Vector2 = (W.in_base(f, "air", Vector2(dir, 0)) - W.in_base(f, "air", Vector2.ZERO)).normalized()
	var no := Atc.runway_no(Atc.heading(al))
	if f != 5 and f != 6: return no
	var o: Vector2 = W.in_base(11 - f, "air", Vector2(0, -330)) - W.in_base(f, "air", Vector2(0, -330))
	return no + ("L" if o.dot(Vector2(-al.y, al.x)) > 0 else "R")
static func sign_of(f: int, id: String) -> String: return "%s %d" % [W.air_name(f), 10 + absi(hash(id)) % 89]

func raid(f: int) -> bool: return W.owner_of(f) >= 0 and main.airwar.running(W.owner_of(f), "scramble") or W.owner_of(f) >= 0 and main.airwar.running(W.owner_of(f), "defend")

# ------------------------------------------------------------ talking
func tell(pid: String, k: String, d: Variant) -> void:
	if pid == G.me: main.atc.heard(k, d)
	else:
		for p in G.pids: if G.pids[p] == pid: main._tw_say.rpc_id(p, k, d)

## Radio talk that every pilot on this frequency can hear.
func chat(f: int, who: String, text: String, must := false) -> void:
	if not must and clock < talk.get(f, -1.0): return
	talk[f] = clock + 5.0
	for id in pilots: if pilots[id].f == f and id != who: tell(id, "chat", "%s, %s" % [who, text])

# ------------------------------------------------------------ computer pilots ask here, every frame while they wait
func _stop(f: int, but := "") -> String: # a player standing or rolling on the runway
	for p in main.ai.players():
		if p.id == but: continue
		var st: Array = main.seats.get(p.id, ["", 1])
		if st[0] == "" or st[1] != 0: continue
		var l := W.air_local(f, Vector2(p.pos.x, p.pos.z))
		if absf(l.y + 330.0) < 26.0 and absf(l.x) < 700.0 and p.pos.y < W.base_of(f).h + 60.0: return p.id
	return ""

func _player_first(f: int, near: float) -> String:
	for id in pilots:
		var p: Dictionary = pilots[id]
		if p.f != f: continue
		if p.st == "hold" and p.ready or p.st in ["lineup", "final"] or p.st == "inbound" and (p.d < near or p.emer): return id
	return ""

func dep(f: int, id: String, fac: int, dir: float, hot := false) -> bool:
	var F: Dictionary = fields[f]
	if F.on.has(id): F.on[id].seen = clock; return true
	if not F.dep.has(id): F.dep[id] = {"t": clock, "hot": hot, "told": false}
	var me: Dictionary = F.dep[id]
	me.seen = clock
	var no := ""
	for k in F.on: no = F.on[k].name + (" is landing" if F.on[k].k == "land" else " is taking off")
	var pf := _player_first(f, 2500.0 if hot else 5500.0)
	if no == "" and pf != "": no = pilots[pf].name + (" is landing" if pilots[pf].st in ["inbound", "final"] else " goes first")
	if no == "" and _stop(f) != "": no = "there is an aircraft on the runway"
	if no == "": for k in F.arr: if F.arr[k].d < 2600.0: no = F.arr[k].name + " is on final approach"
	if no == "": for k in F.dep: if k != id and F.dep[k].t < me.t: no = "you are number 2 in line"
	if no != "":
		if not me.told and clock - me.t > 0.6: me.told = true; chat(f, sign_of(fac, id), "hold short of the runway, %s." % no)
		return false
	F.dep.erase(id)
	F.on[id] = {"k": "dep", "name": sign_of(fac, id), "seen": clock}
	chat(f, sign_of(fac, id), "runway %s, cleared for take-off." % rw(f, dir))
	return true

## d: metres to touchdown. Returns false when it must go around.
func arr(f: int, id: String, fac: int, dir: float, d: float, emer := false) -> bool:
	var F: Dictionary = fields[f]
	if F.on.has(id): F.on[id].seen = clock; return true
	F.arr[id] = {"d": d, "name": sign_of(fac, id), "seen": clock}
	if d < 2600.0 and F.on.is_empty() and _stop(f) == "" and (_player_first(f, 5500.0) == "" or emer and not pilots.values().any(func(p): return p.f == f and p.emer)):
		F.arr.erase(id)
		F.on[id] = {"k": "land", "name": sign_of(fac, id), "seen": clock}
		chat(f, sign_of(fac, id), ("we see the damage. " if emer else "") + "Runway %s, cleared to land." % rw(f, dir) if emer else "runway %s, cleared to land." % rw(f, dir))
		return true
	if d > 1000.0: return true
	F.arr.erase(id)
	var pf := _player_first(f, 5500.0)
	chat(f, sign_of(fac, id), "go around. %s" % ("Make room for %s." % pilots[pf].name if pf != "" else "The runway is not clear."))
	return false

func off(f: int, id: String) -> void:
	var F: Dictionary = fields[f]
	if F.on.has(id):
		if F.on[id].k == "land": chat(f, F.on[id].name, "welcome in. Taxi to the hangars.")
		F.on.erase(id)
	F.dep.erase(id); F.arr.erase(id)

## Anything close in front of an aircraft on the ground, going the same way or standing in the way.
func ahead(id: String, p: Vector3, d: Vector3, r: Dictionary, dt: float) -> bool:
	var f := Vector2(d.x, d.z).normalized(); var c := Vector2(p.x, p.z)
	var my: float = D.VEHICLES[main.vehicles[id].model].size.z / 2.0 if main.vehicles.has(id) else 7.0
	var hit := false
	for v in main.vehicles.values():
		if v.vid == id or v.global_position.y > p.y + 9.0: continue
		var q := Vector2(v.global_position.x, v.global_position.z) - c
		if q.length_squared() > 2500.0: continue
		var sz: Vector3 = D.VEHICLES[v.model].size; var a := q.dot(f)
		if a < 1.0 or a - my - sz.z / 2.0 > 9.0 or absf(q.cross(f)) > sz.x / 2.0 + 3.0: continue
		var g: Dictionary = G.s.vehicles.get(v.vid, {})
		if not g.is_empty() and not v.driven and not main.occupied(v.vid) and g.pos.distance_to(g.home) < 4.0: continue # parked where it belongs
		hit = true; break
	r.jam = r.get("jam", 0.0) + dt if hit else maxf(0.0, r.get("jam", 0.0) - dt * 0.5)
	return hit and r.jam < 40.0

# ------------------------------------------------------------ players
## What a pilot's own machine reports: state of the flight, whose tower, and whether they asked to go.
func report(id: String, st: String, f: int, ready: bool) -> void:
	var q: Dictionary = G.s.members.get(id, {})
	var seat: Array = main.seats.get(id, ["", 1])
	if q.is_empty() or st == "" or f < 0 or f >= W.FIELDS or seat[1] != 0 or not main.vehicles.has(seat[0]): _gone(id); return
	var v: Vehicle = main.vehicles[seat[0]]
	if v.kind != "jet" and v.kind != "heli": _gone(id); return
	if pilots.has(id) and pilots[id].f != f: _gone(id)
	if not pilots.has(id): pilots[id] = {"f": f, "st": "", "ready": false, "t": clock, "told": "", "go": 0.0, "emer": false, "name": sign_of(q.fac, v.vid), "d": 1e9}
	var p: Dictionary = pilots[id]
	p.name = sign_of(q.fac, v.vid); p.heli = v.kind == "heli"
	if ready and not p.ready: p.t = clock; p.told = ""
	if p.st != st:
		if st in ["away", "climb", "idle"]: fields[f].on.erase(id); p.go = 0.0
		if st in ["inbound", "lineup"] and p.heli: st = "away"
		elif st == "inbound" and p.st != "final": _inbound(id, p, q, v)
	p.st = st; p.ready = ready; p.seen = clock
	var dir := active(f)
	var l := W.air_local(f, Vector2(v.global_position.x, v.global_position.z))
	p.d = absf(l.x * dir + 380.0) + absf(l.y + 330.0) * 0.5
	p.on = absf(l.y + 330.0) < 26.0 and absf(l.x) < 520.0

func _gone(id: String) -> void:
	if not pilots.has(id): return
	fields[pilots[id].f].on.erase(id); pilots.erase(id)

func _inbound(id: String, p: Dictionary, q: Dictionary, v: Vehicle) -> void:
	var F: Dictionary = fields[p.f]
	var g: Dictionary = G.s.vehicles.get(v.vid, {})
	p.emer = not g.is_empty() and g.hp < D.VEHICLES[v.model].hp * 0.5
	if p.emer:
		tell(id, "say", "we can see the damage. The runway is yours, everybody else is holding. Come straight in when you can.")
		chat(p.f, "All aircraft", "hold where you are. %s is damaged and landing first." % p.name, true); return
	var before := []
	for k in F.on: if F.on[k].k == "land": before.append(F.on[k].name)
	for k in pilots: if k != id and pilots[k].f == p.f and pilots[k].st in ["inbound", "final"]: before.append(pilots[k].name)
	if before.is_empty(): tell(id, "say", "you are number 1 to land. Other traffic will wait for you.")
	else: tell(id, "say", "you are number %d to land, behind %s." % [before.size() + 1, before[-1]])

func _players() -> void:
	for id in pilots.keys():
		var p: Dictionary = pilots[id]
		if clock - p.seen > 3.0: _gone(id); continue
		var F: Dictionary = fields[p.f]
		var no := ""
		for k in F.on: if k != id: no = F.on[k].name + (" is landing" if F.on[k].k == "land" else " is taking off")
		if no == "": var s := _stop(p.f, id); if s != "": no = (pilots[s].name if pilots.has(s) else "Another aircraft") + " is on the runway"
		tell(id, "rw", [no == "", no])
		match p.st:
			"hold":
				if not p.ready: continue
				if no == "": for k in pilots: if k != id and pilots[k].f == p.f and (pilots[k].st == "final" or pilots[k].st == "inbound" and pilots[k].d < 4000.0 or pilots[k].st == "hold" and pilots[k].ready and pilots[k].t < p.t): no = pilots[k].name + (" goes first" if pilots[k].st == "hold" else " is landing")
				if no == "" and p.go == 0.0:
					p.go = clock; F.on[id] = {"k": "dep", "name": p.name, "seen": clock}; tell(id, "go", "")
				elif no != "" and p.told != no: p.told = no; tell(id, "say", "hold position. %s. You are next." % no)
			"lineup":
				if F.on.has(id) and clock - p.go > 100.0 and not p.on: F.on.erase(id) # changed their mind
			"inbound", "final":
				if F.on.is_empty() and p.d < 3500.0: F.on[id] = {"k": "land", "name": p.name, "seen": clock}
			"rollout": if not p.on: F.on.erase(id); p.emer = false
		if F.on.has(id): F.on[id].seen = clock

# ------------------------------------------------------------ every frame
func tick(dt: float) -> void:
	clock += dt; t -= dt
	for id in vis.keys(): _visit(id, vis[id], dt)
	if t > 0: return
	t = 0.25
	for F in fields: for g in [F.on, F.dep, F.arr]: for k in g.keys(): if clock - g[k].seen > 1.5: g.erase(k)
	_players()
	var ps: Array = main.ai.players()
	for f in W.FIELDS:
		next[f] -= 0.25
		if next[f] > 0: continue
		var c: Vector2 = W.base_of(f).c
		if not ps.any(func(p): return Vector2(p.pos.x, p.pos.z).distance_to(c) < 6000.0) or raid(f): next[f] = 10.0; continue
		next[f] = rng.randf_range(55, 95) if f == 7 else rng.randf_range(110, 170)
		visit(f)

## A visitor lands, parks on the apron for a minute or two and leaves again.
func visit(f: int) -> String:
	var taken := vis.values().filter(func(v): return v.f == f).map(func(v): return v.stand)
	var stand := -1
	var ST: Array = [165.0, 105.0] if f == 7 else STANDS
	for i in ST.size(): if not i in taken: stand = i; break
	if stand < 0: return ""
	var from := range(5).filter(func(e): return W.welcome(f, e))
	var fac: int = from[rng.randi() % from.size()]
	var m: String = "Cargo plane"
	if f == 7: m = "Island airliner" if rng.randf() < 0.7 else "Wren two-seater"; fac = 0
	elif rng.randf() < 0.72: m = Tower.FLIES[fac][rng.randi() % Tower.FLIES[fac].size()]
	n += 1
	var id := "tv%d%d" % [fac, n]
	var dir := active(f)
	var b: Dictionary = W.base_of(f)
	var gy: float = b.h + 0.6
	var at := func(x: float, y: float, up := 0.0) -> Vector3:
		var p: Vector2 = b.c + W.in_base(f, "air", Vector2(x * dir, y))
		return Vector3(p.x, gy + up, p.y)
	var hx: float = ST[stand] * dir
	var by := -248.0 if f == 7 else -261.0
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var C := Callable(main.ai.roster, "_curve")
	var down: Curve3D = C.call([at.call(-5600, -330 + side * 2300, 420), at.call(-4300, -330 + side * 900, 300), at.call(-3000, -330, 190), at.call(-1700, -330, 95), at.call(-380, -330, 0.0), at.call(-300, -330)])
	down.set_point_in(5, Vector3.ZERO); down.set_point_out(4, Vector3.ZERO)
	var ex := 250.0 if hx < 215.0 else 470.0
	var back: Curve3D = C.call([at.call(-300, -330), at.call(100, -330), at.call(ex - 14, -330), at.call(ex, -318), at.call(ex, -292), at.call(ex - 12, -280), at.call(hx + 36, -280), at.call(hx + 16, by - 2), at.call(hx, by)], true)
	var out: Curve3D = C.call([at.call(hx, by), at.call(hx - 16, by - 2), at.call(hx - 36, -280), at.call(-440, -280), at.call(-470, -294), at.call(-470, -316), at.call(-452, -330), at.call(-430, -330)], true)
	var up: Curve3D = C.call([at.call(-430, -330), at.call(-120, -330), at.call(60, -330, 0.5), at.call(420, -330, 45), at.call(2400, -330 - side * 200, 300), at.call(6000, -330 - side * 2500, 560)])
	var pos := down.sample_baked(0.0)
	vis[id] = {"id": id, "f": f, "fac": 7 if f == 7 else fac, "stand": stand, "model": m, "pos": pos, "rot": Quaternion.IDENTITY, "r": {"c": [out, up, up, down, back], "p": 3, "s": 0.0, "v": 85.0, "yaw": 0.0, "gy": gy, "lift": 0.0, "roll": 0.0, "way": dir, "hold": out.get_closest_offset(at.call(-470, -289.5)), "slow": 0.8 if m == "Cargo plane" else 1.0}, "stay": rng.randf_range(55, 110), "tries": 0}
	return id

func _visit(id: String, x: Dictionary, dt: float) -> void:
	var r: Dictionary = x.r; var ros: Roster = main.ai.roster
	if r.p == 5: # parked
		x.stay -= dt
		if x.stay <= 0 and not raid(x.f): r.p = 0; r.s = 0.0; r.v = 0.0
		main._put_vehicle(id, x.pos, x.rot, x.model, 0.0, false); return
	if not r.get("ga", false):
		var len: float = r.c[r.p].get_baked_length()
		var want = ros.taxi_speed(x.f, id, x.fac, r, len, x.pos, false, dt)
		r.v = move_toward(r.v, want, dt * ros.PUSH[r.p])
		if r.p == 0 and want == 0.0 and r.v < 1.2: r.v = 0.0
		r.s += r.v * dt
		if r.s >= len:
			if r.p == 1: vis.erase(id); return
			r.s -= len
			r.p = {0: 1, 3: 4, 4: 5}[r.p]
			if r.p == 5: r.s = 0.0; off(x.f, id); return
	var a: Array = ros.pose(x.f, r, x.pos, dt)
	if r.get("home", false): r.home = false; x.tries += 1; if x.tries > 2: vis.erase(id); return
	x.pos = a[0]; x.rot = a[1]
	main._put_vehicle(id, x.pos, x.rot, x.model, 0.0)
