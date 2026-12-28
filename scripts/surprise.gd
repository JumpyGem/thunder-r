class_name Surprise
extends Node3D
## Things nobody planned: ambushes, pilots down behind the lines, spies in the base and power cuts.
## The host keeps what is going on in G.s.surp and everybody draws it from there.

const ORANGE := Color("ff8a3c")
var main: Node
var t := 0.0
var next := 300.0
var rng := RandomNumberGenerator.new()
var node: Node3D          # what is drawn for it here
var drawn := ""

static func S() -> Dictionary: return G.s.get("surp", {})
func start() -> void: # host
	rng.randomize(); G.s.surp = {}; next = rng.randf_range(260.0, 420.0); Pace.start()

func _process(dt: float) -> void:
	if not main.in_world or G.s.is_empty() or G.s.has("arena"): return
	main.honours.show(dt)
	_draw_it()
	if not G.is_host or main.ai == null: return
	main.honours.tick(dt)
	t -= dt
	if t > 0: return
	t = 0.5
	if S().is_empty():
		if G.s.get("quiet", false) or not main.fun.ev.is_empty(): return
		next -= 0.5
		if next <= 0 and Pace.open(): next = 20.0; if _begin(["ambush", "pilot", "spy", "power"]): next = rng.randf_range(420.0, 720.0) * Pace.times()
	else: _run(0.5)

func free_players() -> Array: return main.ai.players().filter(func(q): return q.status == "ok")

## Starts one of these if it fits what somebody is doing right now.
func _begin(l: Array) -> bool:
	var ps := free_players()
	if ps.is_empty(): return false
	var q: Dictionary = ps[rng.randi() % ps.size()]
	l = l.duplicate(); l.shuffle()
	for k in l:
		var ok := false
		match k:
			"ambush": ok = _ambush(q)
			"pilot": ok = _pilot(q.fac)
			"spy": ok = _spy(q.fac)
			"power": ok = (G.s.hour > 18.5 or G.s.hour < 5.0 or l.size() == 1) and _power(q.fac)
		if ok: G.dirty = true; return true
	return false

func _foe_of(f: int) -> int:
	for e in [1, 2, 3, 4, 0]: if e != f and G.at_war(e, f): return e
	return -1

func _bot(f: int, at: Vector2, what: String, nm := "") -> String:
	if nm == "": nm = "Private %s" % ["Ash", "Briar", "Colt", "Dale", "Flint", "Hale", "Lorne", "Moss", "Reed", "Slate", "Thorn", "Vale"][rng.randi() % 12]
	var id: String = G._bot(f, nm, 1, "Infantry", false)
	var q: Dictionary = G.s.members[id]; q.post = -1; q.surp = what
	main.ai.add_bot(id); var b: Dictionary = main.ai.bots[id]
	b.pos = W.at(at, 0.12); b.erase("flat"); q.pos = b.pos; b.goal = "post"; b.bombs = 1; b.fix = 1
	return id

func _live(l: Array) -> Array: return l.filter(func(id): return G.s.members.has(id) and G.s.members[id].status == "ok" and not main.ai.bots.get(id, {}).get("quit", false))
func _clear() -> void:
	for id in S().get("ids", []): if G.s.members.has(id): main.front._gone(id)
	G.s.surp = {}; G.dirty = true
func _near(p: Vector2) -> float:
	var d := INF
	for q in main.ai.players(): d = minf(d, Vector2(q.pos.x, q.pos.z).distance_to(p))
	return d
func _good(p: Vector2) -> bool:
	var h := W.height(p)
	return h > 1.0 and absf(W.height(p + Vector2(6, 0)) - h) < 3.0 and absf(W.height(p + Vector2(0, 6)) - h) < 3.0 and W.sample(p).w < 0
func _pay(f: int, p: Vector2, r: float, n: int, k: String, why: String) -> void:
	for q in main.ai.players():
		if q.fac == f and Vector2(q.pos.x, q.pos.z).distance_to(p) < r: q.money += n; G.tell(q.id, "%s $%d." % [why, n]); if k != "": main.honours.add(q, k)

# ------------------------------------------------------------ the four of them
func _ambush(q: Dictionary) -> bool: # soldiers waiting beside the road ahead of somebody driving
	var e := _foe_of(q.fac); var s: Array = main.seats.get(q.id, ["", 9])
	if e < 0 or not main.vehicles.has(s[0]) or not main.vehicles[s[0]].kind in ["car", "bike", "tank"]: return false
	if s[1] != 0: for x in main.seats: if main.seats[x][0] == s[0] and main.seats[x][1] == 0 and G.s.members.get(x, {"bot": true}).bot: return false # convoys and patrols have work to do
	var n: Vehicle = main.vehicles[s[0]]
	var v: Vector3 = n.velocity if n.driven else n.tv
	if Vector2(v.x, v.z).length() < 6.0: return false
	var at := Vector2(q.pos.x, q.pos.z); var c := at + Vector2(v.x, v.z).normalized() * 190.0
	for x in W.sites: if maxf(absf(c.x - x.c.x) - x.half.x, absf(c.y - x.c.y) - x.half.y) < 160.0: return false
	var side := Vector2(v.x, v.z).normalized().orthogonal(); var ids := []
	for i in 5:
		var p := c + side * (18.0 + i * 2.0) * (1 if i % 2 else -1) + side.orthogonal() * (i - 2) * 7.0
		if _good(p): ids.append(p)
	if ids.size() < 3: return false
	G.s.surp = {"k": "ambush", "f": q.fac, "pos": W.at(c, 1.0), "t": 0.0, "far": 0.0, "ids": ids.map(func(p): return _bot(e, p, "wait"))}
	for id in S().ids: main.ai.bots[id].aggro[q.id] = 25.0
	G.tell(q.id, "AMBUSH! %s soldiers by the road ahead!" % D.FACTIONS[e].name)
	return true

func _pilot(f: int) -> bool: # one of ours is down in the wild and the enemy is looking too
	var e := _foe_of(f)
	if e < 0: return false
	var b: Dictionary = W.base_of(f); var way: Vector2 = (W.base_of(e).c - b.c).normalized()
	for i in 40:
		var p: Vector2 = b.c + way.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(2600.0, 5200.0)
		if not _good(p) or _near(p) < 700.0: continue
		var id := _bot(f, p, "pilot", "Pilot %s" % ["Finch", "Kestrel", "Martin", "Rook", "Starling", "Wren"][rng.randi() % 6])
		G.s.surp = {"k": "pilot", "f": f, "e": e, "pos": W.at(p, 1.0), "t": 0.0, "ids": [id], "who": id, "came": false}
		G.say("%s has been shot down and is hiding %d km from base! Get there before %s does. The orange mark shows the way." % [G.s.members[id].fixed, maxi(1, int(p.distance_to(b.c) / 1000.0)), D.FACTIONS[e].name], f)
		return true
	return false

func _spy(f: int) -> bool:
	var b: Dictionary = W.base_of(f)
	if _near(b.c) > 900.0: return false
	var spots := []
	for x in b.buildings: if x.type in ["tower", "hangar", "missile", "command", "armoury", "storehouse", "garage"]: spots.append([b.c + x.front, x.type])
	if spots.size() < 4: return false
	spots.shuffle()
	var id := _bot(f, spots[0][0], "spy"); main.ai.bots[id].flat = b.h
	G.s.surp = {"k": "spy", "f": f, "pos": W.at(spots[0][0], 1.0), "t": 0.0, "clue": 0.0, "ids": [id], "who": id, "spots": spots, "at": 0}
	G.say("Somebody in our uniform is taking pictures of the base. Go up to soldiers you do not know and check their papers!", f)
	return true

func _power(f: int) -> bool:
	var b: Dictionary = W.base_of(f)
	if _near(b.c) > 900.0: return false
	var l := []
	for x in b.buildings: if x.type in ["garage", "storehouse", "hangar", "barracks", "mess", "hospital"]: l.append(b.c + x.front + (x.front - x.lp).normalized().orthogonal() * 4.0)
	if l.size() < 3: return false
	l.shuffle()
	G.s.surp = {"k": "power", "f": f, "t": 0.0, "ids": [], "pos": W.at(l[0], 1.0), "box": l.slice(0, 3).map(func(p): return [p, false])}
	G.say("The power is out! Reset the three breaker boxes to get the lights back. F is your torch.", f)
	return true

func _run(dt: float) -> void: # host
	var s := S(); s.t += dt
	match s.k:
		"ambush":
			var c := Vector2(s.pos.x, s.pos.z); s.far = s.far + dt if _near(c) > 450.0 else 0.0
			if _live(s.ids).is_empty(): _pay(s.f, c, 450.0, 1200, "", "You fought off the ambush."); _clear()
			elif s.far > 10.0 or s.t > 420.0: G.say("The ambushers have slipped away.", s.f); _clear()
		"pilot":
			if not G.s.members.has(s.who) or G.s.members[s.who].status != "ok": G.say("We lost the pilot.", s.f); _clear(); return
			var q: Dictionary = G.s.members[s.who]; var car: String = main.seats.get(s.who, ["", 0])[0]
			s.pos = G.s.vehicles[car].pos if G.s.vehicles.has(car) else main.ai.bots[s.who].pos
			var c := Vector2(s.pos.x, s.pos.z)
			if not s.came and _near(c) < 420.0: # the search party gets there at the same time
				s.came = true; var a := rng.randf() * TAU
				for i in 4:
					var p := c + Vector2.from_angle(a + i * 0.12) * (130.0 + i * 6.0)
					if _good(p): s.ids.append(_bot(s.e, p, "hunt"))
				G.say("%s search party! Get the pilot out of there!" % D.FACTIONS[s.e].name, s.f)
			var b: Dictionary = W.base_of(s.f)
			if q.has("sq") and maxf(absf(c.x - b.c.x) - b.half.x, absf(c.y - b.c.y) - b.half.y) < 25.0 and Falls.height({"pos": s.pos}) < 4.0:
				_pay(s.f, c, 120.0, 3000, "saves", "%s is home safe, thanks to you." % q.fixed); _clear()
			elif s.t > 900.0 and not q.has("sq"): G.say("Another crew has picked up the pilot.", s.f); _clear()
		"spy":
			if not G.s.members.has(s.who): _clear(); return
			var bt: Dictionary = main.ai.bots[s.who]; s.clue -= dt
			if s.clue <= 0:
				s.clue = 45.0; s.pos = bt.pos; G.dirty = true
				if s.t > 5.0: G.say("The stranger was just seen near the %s." % {"command": "command centre", "missile": "missile silo", "tower": "control tower"}.get(s.spots[s.at][1], s.spots[s.at][1]), s.f)
			if s.t > 420.0:
				var f: int = s.f; _clear(); G.say("The spy got away, and has cut the power on the way out!", f); _power(f)
		"power":
			if s.box.all(func(x): return x[1]): G.say("The lights are back on. Well done!", s.f); _clear()
			elif s.t > 600.0: G.say("The engineers have got the power back.", s.f); _clear()

## What their soldiers do when they are not fighting. True means it is taken care of.
func bot(b: Dictionary, q: Dictionary, dt: float) -> bool:
	var s := S()
	if s.is_empty(): return false
	var here := Vector2(b.pos.x, b.pos.z); var to := here
	match q.surp:
		"hunt": to = Vector2(s.pos.x, s.pos.z) + Vector2.from_angle(b.pos.x) * 3.0
		"spy":
			to = s.spots[s.at][0]
			if here.distance_to(to) < 1.6: b.idle = b.get("idle", 0.0) + dt; if b.idle > 14.0: b.idle = 0.0; s.at = (s.at + 1) % s.spots.size()
	b.erase("flat") if q.surp != "spy" else null
	if here.distance_to(to) > 1.5:
		if b.path.is_empty() or b.i >= b.path.size() or b.path[b.path.size() - 1].distance_to(to) > 6.0: b.path = main.ai.tac.way(here, to); b.i = 0; if b.path.is_empty(): b.path = PackedVector2Array([to])
		main.ai._walk(b, dt, q.surp == "hunt"); return true
	b.path = PackedVector2Array(); b.i = 0; b.anim = Person.CROUCH
	return true

# ------------------------------------------------------------ what a player can do about it
func use(P: Vector3, m: Dictionary, bp: String) -> Dictionary:
	var s := S()
	if s.is_empty() or s.f != m.fac: return {}
	if s.k == "pilot" and bp == s.who and not G.s.members[bp].has("sq"): return {"key": "sp", "t": "Hold E to help %s up" % G.s.members[bp].fixed, "hold": 2.0, "run": func(): G.act("surp", {"id": bp})}
	if s.k == "spy" and bp != "" and G.s.members.has(bp) and G.s.members[bp].bot and not G.s.members[bp].named and G.s.members[bp].fac == m.fac: return {"key": "sy" + bp, "t": "Hold E to check their papers", "hold": 1.2, "run": func(): G.act("surp", {"id": bp})}
	if s.k == "power": for i in 3: if not s.box[i][1] and s.box[i][0].distance_to(Vector2(P.x, P.z)) < 2.6: return {"key": "bx%d" % i, "t": "Hold E to reset the breaker", "hold": 3.0, "run": func(): G.act("surp", {"i": i})}
	return {}

func act(q: Dictionary, d: Dictionary) -> void: # host
	var s := S()
	if s.is_empty() or q.status != "ok" or q.fac != s.f: return
	var id := str(d.get("id", "")); var o: Dictionary = G.s.members.get(id, {})
	if not o.is_empty() and o.pos.distance_to(q.pos) > 8.0: return
	match s.k:
		"pilot":
			if id != s.who or o.has("sq"): return
			o.sq = q.id; main.ai.tac.orders[q.id] = {"mode": "follow", "at": Vector2.ZERO}
			G.tell(q.id, "%s: Thank goodness! I will stay right behind you. Take me home." % o.fixed)
		"spy":
			if o.is_empty(): return
			if id != s.who: G.tell(q.id, "%s: Here you are. All in order." % D.full_name(o)); return
			G.say("%s has caught the spy!" % D.full_name(q), q.fac); q.money += 2000; main.honours.add(q, "spies"); G.tell(q.id, "The papers are fake. You caught them! $2000."); _clear()
		"power":
			var i := clampi(int(d.get("i", 0)), 0, 2)
			if s.box[i][1] or s.box[i][0].distance_to(Vector2(q.pos.x, q.pos.z)) > 5.0: return
			s.box[i][1] = true; q.money += 500; G.tell(q.id, "Breaker reset. $500. %d to go." % s.box.filter(func(x): return not x[1]).size())
	G.dirty = true

# ------------------------------------------------------------ what everybody sees
func dark() -> Dictionary: return W.base_of(S().f) if S().get("k", "") == "power" else {} # the base without lights
func marks() -> Array: # [name, place]
	var s := S()
	if s.is_empty() or s.f != G.m().get("fac", -1): return []
	match s.k:
		"pilot": return [["Bring them home", W.at(W.base_of(s.f).c, 3.0)]] if G.s.members.get(s.who, {}).has("sq") else [["Pilot down", s.pos + Vector3(0, 2, 0)]]
		"spy": return [["Last seen here", s.pos + Vector3(0, 2, 0)]] if s.t > 5.0 else []
		"power": return s.box.filter(func(x): return not x[1]).map(func(x): return ["Breaker", W.at(x[0], 1.6)])
	return []

func _draw_it() -> void:
	var s := S(); var id := "" if s.is_empty() else "%s%s%s" % [s.k, s.get("who", ""), s.get("box", "")]
	main.scenery.cut = dark()
	if id == drawn: return
	drawn = id
	if is_instance_valid(node): node.queue_free()
	node = Node3D.new(); add_child(node)
	if id == "": return
	if s.k == "power":
		var k := Kit.new()
		for x in s.box:
			var p := W.at(x[0], 0.0)
			k.box(p + Vector3(0, 0.75, 0), Vector3(0.95, 1.5, 0.5), Color("4d5b4a")); k.box(p + Vector3(0, 0.75, 0), Vector3(0.8, 1.3, 0.54), Color("5d6d59"), false); k.box(p + Vector3(0, 0.06, 0), Vector3(1.15, 0.12, 0.7), Color("8b8d8a"), false)
			for sz in [-1, 1]:
				k.box(p + Vector3(0.28, 0.8, sz * 0.28), Vector3(0.05, 0.22, 0.04), Color("22262a"), false); k.box(p + Vector3(-0.2, 1.05, sz * 0.275), Vector3(0.22, 0.16, 0.02), Color("e2b93b"), false)
				k.box(p + Vector3(0.28, 1.2, sz * 0.28), Vector3(0.09, 0.09, 0.04), Color("5dff7a80") if x[1] else Color("ff3a2c80"), false)
		main.scenery._mesh(k, node, false)
	elif s.k == "pilot": # orange smoke, and the parachute lying in the grass
		var at: Vector3 = s.pos; var g := W.height(Vector2(at.x + 5, at.z + 3))
		var k := Kit.new()
		for i in 9: var a := i * 0.7; k.box(Vector3(at.x + 5 + cos(a) * 1.6, g + 0.12, at.z + 3 + sin(a) * 1.6), Vector3(1.6, 0.16, 1.1), Color("e9e4d6") if i % 2 else Color("d9702c"), false)
		main.scenery._mesh(k, node, false)
		var sm := CPUParticles3D.new(); sm.amount = 50; sm.lifetime = 8.0; sm.preprocess = 8.0; sm.direction = Vector3(0.3, 1, 0); sm.spread = 8.0; sm.initial_velocity_min = 2.5; sm.initial_velocity_max = 4.0; sm.gravity = Vector3(0.3, 0.1, 0); sm.scale_amount_min = 2.0; sm.scale_amount_max = 4.5
		var qm := QuadMesh.new(); qm.material = Front.puff(Color(1.0, 0.45, 0.12, 0.55)); sm.mesh = qm
		var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.9)); gr.set_color(1, Color(1, 1, 1, 0)); sm.color_ramp = gr
		node.add_child(sm); sm.position = Vector3(at.x + 2.5, W.height(Vector2(at.x + 2.5, at.z)) + 0.2, at.z); sm.visibility_range_end = 2500.0
