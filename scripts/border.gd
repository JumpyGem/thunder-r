class_name Border
extends RefCounted
## Border patrols. Every military has two squads out on its border track. They walk in staggered file, stop to watch,
## salute friends, challenge strangers and call each other in when shooting starts. Host only.

## How each military behaves: marching speed, how close it fights, how often it kneels, how widely it moves round you, seconds before a warning runs out.
const STYLE := [
	{"spd": 1.45, "near": 26.0, "kneel": 0.45, "flank": 1.0, "wait": 18.0, "line": "Halt! You are on Thunder's border. State your business or turn back."},
	{"spd": 1.55, "near": 18.0, "kneel": 0.2, "flank": 1.5, "wait": 11.0, "line": "Stop right there! This is Sky ground. Turn round, now!"},
	{"spd": 2.1, "near": 34.0, "kneel": 0.35, "flank": 1.9, "wait": 15.0, "line": "That's close enough. The moor belongs to Wind. Off you go."},
	{"spd": 1.35, "near": 28.0, "kneel": 0.75, "flank": 0.6, "wait": 18.0, "line": "Hold there. You've crossed into River's land. Head back the way you came."},
	{"spd": 1.25, "near": 22.0, "kneel": 0.6, "flank": 1.3, "wait": 9.0, "line": "You were seen a mile back. Leave Shadow's land."},
]
const HAIL := ["Evening, friend. Border's quiet.", "Good to see you out here.", "Safe travels, neighbour."]
const SLOT := [Vector2(0, 0), Vector2(1.7, 2.6), Vector2(-1.6, 5.0), Vector2(1.6, 7.6)]

var ai: Node
var main: Node
var rng := RandomNumberGenerator.new()
var squads := []
var cars_t := 25.0

func start() -> void:
	rng.randomize()
	for f in 5:
		var tr: PackedVector2Array = W.roads[W.border_track[f]].pts
		var ln := PackedFloat32Array([0.0])
		for i in range(1, tr.size()): ln.append(ln[i - 1] + tr[i].distance_to(tr[i - 1]))
		for k in 2: squads.append({"f": f, "k": k, "pts": tr, "ln": ln, "at": rng.randf() * ln[ln.size() - 1], "dir": 1.0 if rng.randf() < 0.5 else -1.0, "halt": 0.0, "next": rng.randf_range(25, 60), "warn": {}, "met": {}, "cool": 0.0, "help": 0.0, "post": -1})

func _pt(sq: Dictionary, at: float) -> Array:
	var L: float = sq.ln[sq.ln.size() - 1]
	at = fposmod(at, L)
	var i := clampi(sq.ln.bsearch(at), 1, sq.ln.size() - 1)
	var a: Vector2 = sq.pts[i - 1]; var b: Vector2 = sq.pts[i]
	var t: float = (at - sq.ln[i - 1]) / maxf(0.01, sq.ln[i] - sq.ln[i - 1])
	return [a.lerp(b, t), (b - a).normalized()]

func _near(sq: Dictionary, p: Vector2) -> float: # arc position of the closest point of the track
	var best := INF; var at := 0.0
	for i in sq.pts.size():
		var d: float = sq.pts[i].distance_squared_to(p)
		if d < best: best = d; at = sq.ln[i]
	return at

func members(sq: Dictionary) -> Array:
	var o := []
	for id in ai.bots:
		var q: Dictionary = G.s.members.get(id, {})
		if q.get("fac", -1) == sq.f and q.get("squad", -1) == sq.k: o.append(ai.bots[id])
	o.sort_custom(func(a, b): return [-G.s.members[a.id].rank, a.id] < [-G.s.members[b.id].rank, b.id])
	return o

func tick(ps: Array, dt: float) -> void:
	cars_t -= dt
	if cars_t <= 0: cars_t = 40.0; _cars(ps); _fill()
	for sq in squads:
		var pos: Vector2 = _pt(sq, sq.at)[0]
		var best := INF; var who: Dictionary = {}
		for p in ps:
			var d := pos.distance_to(Vector2(p.pos.x, p.pos.z))
			if d < best: best = d; who = p
		sq.cool -= dt
		if best > 1500:
			sq.at += STYLE[sq.f].spd * sq.dir * dt
			if sq.cool <= 0: sq.cool = 2.0; _meet(sq, ps)
			sq.on = false
			continue
		if not sq.get("on", false) and best > 150: _drop(sq) # they have been walking all along; now they are really there
		sq.on = true
		if not sq.has("list") or sq.cool <= 0:
			sq.cool = 1.0; sq.list = members(sq).map(func(b): return b.id)
			if best > 480: _meet(sq, ps)
		var busy := false
		for id in sq.list: if ai.bots.has(id) and ai.bots[id].tgt != "": busy = true
		if busy: _contact(sq, dt); continue
		sq.help = 0.0
		_look(sq, ps, dt)
		if sq.halt > 0: sq.halt -= dt; continue
		if sq.post >= 0: continue
		sq.at += STYLE[sq.f].spd * sq.dir * dt
		sq.next -= dt
		if sq.next <= 0: sq.next = rng.randf_range(40, 90); sq.halt = rng.randf_range(7, 14)

## A patrol car goes out along the border too, wherever a player is within reach of it.
func _cars(ps: Array) -> void:
	for f in 5:
		for p in ps:
			var v := Vector2(p.pos.x, p.pos.z)
			if v.distance_to(D.FACTIONS[f].center) > 9000: continue
			if ai.bots.values().any(func(b): return b.get("bv", false) and b.veh != "" and G.s.members[b.id].fac == f): break
			for b in ai.bots.values():
				var q: Dictionary = G.s.members[b.id]
				b.bv = false
				if q.fac != f or b.has("party") or q.has("squad") or q.has("post") or q.has("sq") or not q.job.is_empty() or q.status != "ok" or b.veh != "" or b.raid or b.tgt != "" or b.talk > 0 or b.goal in ["bed", "sleep", "home"] or not q.role in ["Infantry", "Scout"]: continue
				var sq: Dictionary = squads[f * 2]
				if ai._take_vehicle(b, q, _pt(sq, _near(sq, v) + rng.randf_range(-250, 250))[0]): b.bv = true
				break
			break

## Lost soldiers are replaced from base after a while.
func _fill() -> void:
	for sq in squads:
		if sq.get("on", false) or members(sq).size() >= 4 or rng.randf() < 0.8: continue
		ai.add_bot(G.recruit(sq.f, sq.k)); G.dirty = true

## Someone is travelling near this border and nobody is about: a squad comes along the track to meet them.
func _meet(sq: Dictionary, ps: Array) -> void:
	for p in ps:
		var v := Vector2(p.pos.x, p.pos.z)
		if absf(v.distance_to(D.FACTIONS[sq.f].center) - 6400.0) > 1900: continue
		var at := _near(sq, v)
		var d: float = _pt(sq, at)[0].distance_to(v)
		if d > 650: continue
		var other: Dictionary = squads[sq.f * 2 + 1 - sq.k]
		if _pt(other, other.at)[0].distance_to(v) < 900: continue # one squad at a time
		for side in ([1.0, -1.0] if rng.randf() < 0.5 else [-1.0, 1.0]):
			var a: float = at + side * rng.randf_range(300, 380)
			var c: Vector2 = _pt(sq, a)[0]
			if ps.any(func(o): return Vector2(o.pos.x, o.pos.z).distance_to(c) < 230): continue
			sq.at = a; sq.dir = -side; sq.halt = 0.0; sq.warn = {}; sq.met = {}
			_drop(sq); return

func _drop(sq: Dictionary) -> void:
	var ms := members(sq)
	sq.list = ms.map(func(b): return b.id)
	for i in ms.size():
		var b: Dictionary = ms[i]
		if b.veh != "" or G.s.members[b.id].status != "ok" or not G.s.members[b.id].job.is_empty(): continue
		b.pos = W.at(_slot(sq, i), 0.12); b.path = PackedVector2Array(); b.goal = "border"; b.tgt = ""; b.anim = 1; b.erase("flat")

func _slot(sq: Dictionary, i: int) -> Vector2:
	var s: Vector2 = SLOT[mini(i, 3)]
	var e := _pt(sq, sq.at - sq.dir * s.y)
	return e[0] + e[1].orthogonal() * s.x

## One soldier keeping their place in the squad. False when there is nothing to do and they may live a normal life on base.
func march(b: Dictionary, q: Dictionary, dt: float) -> bool:
	var sq: Dictionary = squads[q.fac * 2 + q.squad]
	if not sq.get("on", false): return true
	var i: int = sq.list.find(b.id)
	if i < 0: return true
	var to := _slot(sq, i)
	var p := Vector2(b.pos.x, b.pos.z)
	var d := p.distance_to(to)
	b.erase("flat")
	if d > 400: b.pos = W.at(to, 0.12); return true
	if d > (0.25 if sq.halt <= 0 else 1.2):
		var keep: float = b.spd
		b.spd = STYLE[sq.f].spd * (1.0 if d < 1.0 else 1.3)
		b.path = PackedVector2Array([to]); b.i = 0
		ai._walk(b, dt, d > 7.0)
		b.spd = keep
		if d < 0.7 and sq.halt <= 0: b.anim = 1
		return true
	if sq.halt <= 0: b.anim = 1; return true
	if sq.has("face") and sq.face != "":
		var o: Dictionary = G.s.members.get(sq.face, {})
		if not o.is_empty(): var v: Vector3 = o.pos - b.pos; b.yaw = atan2(-v.x, -v.z); b.anim = (Person.TALK if i == 0 else Person.IDLE) if sq.nice else (Person.AIM if i % 2 == 0 else Person.CROUCH)
	else: # watch outwards, every other soldier on one knee
		var t: Vector2 = _pt(sq, sq.at)[1].orthogonal() * (1.0 if i % 2 else -1.0)
		b.yaw = lerp_angle(b.yaw, atan2(-t.x, -t.y), minf(1, dt * 3)); b.anim = Person.CROUCH if i % 2 else Person.IDLE
	return true

func _say(sq: Dictionary, t: String) -> void:
	if not sq.list.is_empty(): G.send_fx("shout", {"id": sq.list[0], "t": t})

## Friends get a wave; strangers get one warning; enemies are dealt with by the soldiers' own eyes.
func _look(sq: Dictionary, ps: Array, dt: float) -> void:
	if sq.list.is_empty(): return
	var c: Vector2 = _pt(sq, sq.at)[0]
	if sq.halt <= 0: sq.face = ""
	for p in ps:
		if p.status != "ok" or not p.pos.is_finite(): continue
		var v := Vector2(p.pos.x, p.pos.z)
		var d := c.distance_to(v)
		if G.allied(p.fac, sq.f):
			if d < 14 and not sq.met.has(p.id): sq.met[p.id] = true; sq.face = p.id; sq.nice = true; sq.halt = 5.0; _say(sq, HAIL.pick_random() if p.fac != sq.f else "All quiet on the border%s." % (", Commander" if p.rank == 5 else ""))
			elif d > 200: sq.met.erase(p.id)
			continue
		if G.at_war(p.fac, sq.f): continue
		if d > 130 or W.territory(v) != sq.f or p.pos.y > W.height(v) + 25: sq.warn.erase(p.id); continue
		if not sq.warn.has(p.id):
			if d < 55 and not W.blocked(c, v): sq.warn[p.id] = STYLE[sq.f].wait; _say(sq, STYLE[sq.f].line); G.tell(p.id, "%s's border patrol wants you out of their land." % D.FACTIONS[sq.f].name)
			continue
		sq.face = p.id; sq.nice = false; sq.halt = 1.0
		sq.warn[p.id] -= dt
		if sq.warn[p.id] <= 0:
			sq.warn[p.id] = 45.0
			if d < 90:
				_say(sq, "You were warned!"); G._rel(p.fac, sq.f, -6)
				for id in sq.list: if ai.bots.has(id): ai.bots[id].aggro[p.id] = 30.0

## Shots fired: the other squad comes running from further down the track.
func _contact(sq: Dictionary, dt: float) -> void:
	if sq.help == 0.0: _say(sq, "Contact! Contact on the border!")
	var was: float = sq.help
	sq.help += dt
	if was < 14.0 and sq.help >= 14.0:
		var o: Dictionary = squads[sq.f * 2 + 1 - sq.k]
		var ps: Array = ai.players()
		for side in [1.0, -1.0]:
			var c: Vector2 = _pt(sq, sq.at + side * 260)[0]
			if ps.any(func(p): return Vector2(p.pos.x, p.pos.z).distance_to(c) < 170): continue
			o.at = sq.at + side * 260; o.dir = -side; o.halt = 0.0; o.on = true; _drop(o)
			var foe := {}
			for id in sq.list: if ai.bots.has(id): foe.merge(ai.bots[id].aggro)
			for id in o.list:
				if not ai.bots.has(id): continue
				ai.bots[id].aggro = foe.duplicate()
				for k in ai.bots[id].aggro: ai.bots[id].aggro[k] = 60.0
			break
