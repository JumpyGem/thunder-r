class_name Roster
extends RefCounted
## The deputy's plan for the day. Hands out jobs to soldiers, and keeps patrols leaving that anyone can join. Host only.

## need: who can lead. cars: what they take. wait: real seconds before it leaves.
const KINDS := {
	"air": {"name": "Air patrol", "need": ["Pilot"], "cars": ["Utility helicopter", "Attack helicopter"], "wait": 110.0},
	"border": {"name": "Border drive", "need": ["Scout", "Infantry", "Tank crew"], "cars": ["Patrol 4x4"], "wait": 100.0},
	"supply": {"name": "Supply convoy", "need": ["Engineer", "Infantry", "Tank crew"], "cars": ["Supply truck"], "wait": 100.0},
	"jets": {"name": "Fighter patrol", "need": ["Pilot"], "cars": ["Fighter jet", "Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet"], "wait": 60.0},
	"airlift": {"name": "Cargo flight", "need": ["Pilot"], "cars": ["Cargo plane"], "wait": 80.0},
	"attack": {"name": "Air raid", "need": ["Pilot"], "cars": ["Fighter jet", "Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet", "Boar ground attacker"], "wait": 4.0, "call": true},
	"defend": {"name": "Air raid", "need": ["Pilot"], "cars": ["Fighter jet", "Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet"], "wait": 2.0, "call": true},
	"scramble": {"name": "Intercept", "need": ["Pilot"], "cars": ["Fighter jet", "Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet"], "wait": 6.0, "call": true},
	"drill": {"name": "Squad training", "need": [], "cars": [], "wait": 90.0},
}
const LINES := {
	"air": ["All clear on the left.", "Look at that view. Best office in the world.", "Checking the tree line.", "Thunder Tower, patrol is on course.", "Coming round for the last leg."],
	"border": ["Watch the ditches. That's where they hide.", "Tracks look old. Nobody has crossed today.", "Slow down here, bad corner.", "Radio check. All good."],
	"supply": ["Hope they packed the good coffee this time.", "Store's just ahead.", "Mind the crates in the back."],
}
var ai: Node
var main: Node
var live := {}      # op id -> {bots: [], v: vehicle ids, and how far each one has got}
var wait := {}      # "fac kind" -> seconds until the next one is planned
var t := 0.0
var n := 0

func start() -> void:
	G.s.ops = {}
	for q in G.s.members.values(): if not q.job.is_empty() and q.job.has("op"): q.job = {}
	for f in 5: for k in KINDS: wait["%d %s" % [f, k]] = {"border": 1.0, "air": 1.0, "supply": 25.0, "drill": 45.0, "jets": 5.0, "airlift": 70.0}.get(k, 0.0) + (0.0 if f == 0 else 60.0 * f)
	if G.s.auto: assign()

func facs() -> Array:
	var o := [0]
	for p in ai.players(): if not p.fac in o: o.append(p.fac)
	return o

func reserved(vid: String) -> bool:
	for o in live.values(): if vid in o.v: return true
	return false

func spare(q: Dictionary) -> bool:
	var b: Dictionary = ai.bots.get(q.id, {})
	return not b.is_empty() and q.bot and q.status == "ok" and q.job.is_empty() and not q.has("squad") and not q.has("post") and not q.has("sq") and b.veh == "" and b.tgt == "" and b.heal == "" and not b.raid and not b.has("op") and not b.has("party") and not b.has("chute") and b.talk <= 0 and q.rank < 4

# ------------------------------------------------------------ jobs around the base
const CHORES := ["Gate guard", "Gate guard", "Mess hall cook", "Mechanic", "Runway cleaning", "Hospital rounds", "Wash vehicles", "Clean buildings"]
func assign() -> void:
	for f in facs():
		var have := {}
		for q in G.s.members.values(): if q.fac == f and not q.job.is_empty(): have[q.job.name] = have.get(q.job.name, 0) + 1
		for j in CHORES:
			if have.get(j, 0) > 0: have[j] -= 1; continue
			var like: String = {"Hospital rounds": "Medic", "Mechanic": "Engineer", "Gate guard": "Infantry", "Runway cleaning": "Pilot"}.get(j, "")
			var l: Array = G.s.members.values().filter(func(q): return q.fac == f and spare(q) and q.role != "Commander" and q.get("home", "") == "" and (q.role != "Pilot" or q.rank < 2))
			if l.size() < 9: break # keep some back for the patrols
			var same := l.filter(func(q): return q.role == like)
			var who: Dictionary = (same if same.size() > 0 else l)[ai.rng.randi() % (same if same.size() > 0 else l).size()]
			G.give_job(who, j); who.job.by = "auto"; ai.reassign(who.id)

func hour(h: int) -> void:
	if not G.s.auto: return
	if h >= 7 and h < 20: assign()
	if h == 7:
		for f in facs(): G.say("%s has posted today's plan. Press J to see it and join in." % D.FACTIONS[f].deputy, f)

# ------------------------------------------------------------ patrols and trips
func tick(dt: float) -> void:
	for id in live.keys(): _run(id, dt)
	t -= dt
	if t > 0: return
	t = 0.5
	n += 1
	var fs := facs()
	if n % 4 == 0:
		for q in G.s.members.values(): if q.bot and q.fac in fs: q.doing = doing(q)
		_meet()
	if not G.s.auto: return
	for f in 5:
		for k in KINDS:
			if KINDS[k].has("call"): continue # sent up by the air war, not by the clock
			var key := "%d %s" % [f, k]
			wait[key] -= 0.5
			if wait[key] > 0: continue
			wait[key] = 12.0
			if k == "jets" and Front.count(f, "fuel") == 0 and f < 2 and ai.rng.randf() < 0.75: continue # not enough fuel
			if not f in fs and not k in ["air", "jets", "airlift"]: continue # other militaries still fly their own patrols
			if k in ["supply", "drill"] and (G.s.hour < 6.5 or G.s.hour > 20.5): continue
			if G.s.ops.values().any(func(o): return o.fac == f and o.kind == k): continue
			if k in ["jets", "airlift"] and main.tower.raid(f): continue # the runway is kept for the fighters
			_open(f, k, f in fs)

func _open(f: int, k: String, shown: bool) -> bool:
	var K: Dictionary = KINDS[k]; var id_n := str(ai.rng.randi())
	var ls: Array = G.s.members.values().filter(func(q): return q.fac == f and spare(q) and (K.need.is_empty() or q.role in K.need))
	if ls.is_empty() and K.has("call"): # there is always somebody on standby
		ls = G.s.members.values().filter(func(q): return q.fac == f and spare(q) and q.rank < 4 and q.role != "Commander")
	if ls.is_empty(): return false
	ls.sort_custom(func(a, b): return _rate(a, k) > _rate(b, k))
	if k == "drill": # one to lead it, and whoever happens to be closest
		var yb: Vector2 = W.base_of(f).c + W.base_of(f).buildings[_yard(f)].lp
		var near := ls.slice(1)
		near.sort_custom(func(a, b): return Vector2(a.pos.x, a.pos.z).distance_squared_to(yb) < Vector2(b.pos.x, b.pos.z).distance_squared_to(yb))
		ls = [ls[0]] + near
	var vs: Array = G.s.vehicles.values().filter(func(v): return v.fac == f and v.owner == "" and v.model in K.cars and v.hp > 0 and not v.has("fail") and not main.occupied(v.id) and not reserved(v.id) and v.pos.distance_to(v.home) < 6)
	if K.cars.has("Fighter jet") or k == "airlift": vs = vs.filter(func(v): return not Front.shut(W.field_at(Vector2(v.home.x, v.home.z), f)))
	if k != "drill" and vs.is_empty(): return false
	if k in ["jets", "air", "scramble", "airlift"] and f in facs() and vs.size() < 2: return false # always leaves one for a player
	if f == 0 and k in ["jets", "scramble", "attack", "defend"]: # some leave from the base, some from the air station
		var at5 := vs.filter(func(v): return W.field_at(Vector2(v.home.x, v.home.z), 0) >= 5)
		var hid := ls.filter(func(q): return not ai._seen(ai.bots[q.id].pos, 70.0))
		if at5.size() > 1 and hid.size() > 0 and (ai.rng.randf() < 0.6 or vs.size() - at5.size() < 2):
			at5.sort_custom(func(a, b): return hash(a.id + id_n) < hash(b.id + id_n))
			var fl: int = W.field_at(Vector2(at5[0].home.x, at5[0].home.z), 0); ls = hid
			vs = at5.filter(func(v): return W.field_at(Vector2(v.home.x, v.home.z), 0) == fl)
		else: vs = vs.filter(func(v): return not v in at5)
		if vs.is_empty(): return false
	var lead: Dictionary = ls[0]
	var id := "op%d%s" % [G.s.day, str(Time.get_ticks_usec())]
	var o := {"bots": [lead.id], "v": [], "runs": {}, "t": 0.0, "say": 25.0, "line": 0, "bail": 0.0}
	if k != "drill":
		o.v.append(vs[0].id)
		if (k == "jets" and vs.size() > 2 or K.has("call") and vs.size() > (2 if f in facs() else 1)) and ls.size() > 1: o.bots.append(ls[1].id); o.v.append(vs[1].id)
	else: for q in ls.slice(1, 6): o.bots.append(q.id)
	var base: Dictionary = W.base_of(f)
	var at: Vector3 = Vector3(base.c.x, base.h, base.c.y)
	if k == "drill":
		var y: int = _yard(f)
		var c: Vector2 = base.c + base.buildings[y].lp
		at = Vector3(c.x, base.h + 0.12, c.y); o.yard = y
	else: at = vs[0].home
	live[id] = o
	G.s.ops[id] = {"id": id, "kind": k, "fac": f, "name": K.name, "lead": lead.id, "state": "gather", "left": K.wait, "pos": at, "veh": o.v[0] if o.v.size() > 0 else "", "in": [], "info": _info(f, k)}
	for i in o.bots.size():
		var b: Dictionary = ai.bots[o.bots[i]]
		b.op = id; b.goal = "op"; b.t = 0.0; b.anim = 0
		_send(b, _spot(o, i, at, base, k))
	G.dirty = true
	if shown and k in ["air", "border"]: G.say("%s: %s leaves in about %d seconds, led by %s. Press J to join." % [D.FACTIONS[f].deputy, K.name, int(K.wait), D.full_name(lead)], f)
	return true

func _rate(q: Dictionary, k: String) -> int:
	return (20 if k in ["air", "jets"] and q.fixed == "Nova Kestrel" else 0) + (30 if k == "drill" and q.fixed == "Sandstorm" else 0) + (5 if q.named else 0) + q.rank

func _yard(f: int) -> int:
	var bs: Array = W.base_of(f).buildings
	for i in bs.size(): if bs[i].type == "yard": return i
	return ai._pick(f, ["range", "hq"])

func _info(f: int, k: String) -> String:
	match k:
		"air": return "Ride along in the helicopter for a loop around the base, about four minutes. No flying needed."
		"border": return "Ride in the 4x4 out to the border track and back, about seven minutes."
		"supply": return "Ride to %s, pick up supplies and bring them home, about seven minutes." % W.sites[W.base_of(f).idx + 1].name
		"scramble": return "Enemy planes are on their way. Take a fighter or attack helicopter up and shoot one down."
		"airlift": return "Ride in the cargo plane for a wide loop over the island, about five minutes."
		"jets": return "Two fighters circling the base. Take any aircraft up and fly with them for a minute. For pilots."
	return "Exercises with the squad, then ten targets on the firing range."

## Where each person waits: beside the machine, or in rows on the training yard.
func _spot(o: Dictionary, i: int, at: Vector3, base: Dictionary, k: String) -> Vector2:
	if k == "drill": return Vector2(at.x, at.z) + (Vector2(0, -3.5) if i == 0 else Vector2(-3.0 + ((i - 1) % 3) * 3.0, 0.5 + ((i - 1) / 3) * 2.4))
	var v: Dictionary = G.s.vehicles[o.v[i]]
	var side: float = minf(D.VEHICLES[v.model].size.x, 4.0) / 2 + 1.1
	return Vector2(v.home.x, v.home.z) + Vector2(-cos(v.hyaw), sin(v.hyaw)) * side

func _send(b: Dictionary, to: Vector2) -> void:
	var f: int = G.s.members[b.id].fac
	var base: Dictionary = W.base_of(f)
	b.opat = to
	var fl: int = W.field_at(to, -1)
	if fl >= 5: # pilots at the air station live there: they walk out of the nearest door
		var st: Dictionary = W.base_of(fl); var from := Vector2.ZERO; var fd := INF
		for x in st.buildings: if x.type != "hangar" and (st.c + x.front).distance_to(to) < fd: fd = (st.c + x.front).distance_to(to); from = st.c + x.front
		if not ai._seen(Vector3(to.x, st.h, to.y), 45.0): _there(b, to, st)
		else: _there(b, from, st); b.path = PackedVector2Array([from, to])
		return
	if not ai._seen(b.pos, 70.0) and not ai._seen(Vector3(to.x, base.h, to.y), 45.0): _there(b, to, base); return
	var best := 0; var bd := INF
	for i in base.buildings.size():
		var e: float = (base.c + base.buildings[i].front).distance_to(to)
		if e < bd: bd = e; best = i
	ai._go(b, f, best)
	if b.path.size() > 2: b.path.resize(b.path.size() - 2)
	b.path.append(to)

func _there(b: Dictionary, to: Vector2, base: Dictionary) -> void:
	var fl: int = W.field_at(to, -1)
	if fl >= 5: base = W.base_of(fl)
	b.pos = Vector3(to.x, base.h + 0.12, to.y); b.path = PackedVector2Array(); b.i = 0; b.flat = base.h; b.anim = 0

func _cancel(id: String, why: String) -> void:
	var g: Dictionary = G.s.ops.get(id, {})
	for q in G.s.members.values():
		if q.job.get("op", "") == id: q.job = {}; if why != "" and not q.bot: G.tell(q.id, why)
	if live.has(id):
		for i in live[id].bots.size():
			var b: Dictionary = ai.bots.get(live[id].bots[i], {})
			if b.is_empty() or b.get("op", "") != id: continue
			b.erase("op")
			if b.veh != "": # finish the trip home the ordinary way, or step out where it stands
				var v: Dictionary = G.s.vehicles.get(b.veh, {})
				if not v.is_empty() and v.hp > 0 and D.VEHICLES[v.model].kind != "jet": b.home = v.home; b.back = true; ai._plan(b, v, Vector2(v.home.x, v.home.z))
				elif not v.is_empty() and Falls.flying(v): ai.bail(b.id)
				else: main.bot_seat(b.id, b.veh, false); b.veh = ""; b.goal = ""
			else: b.goal = ""; b.t = 2.0
	live.erase(id); G.s.ops.erase(id)
	if not g.is_empty(): wait["%d %s" % [g.fac, g.kind]] = (45.0 if g.kind == "jets" else 70.0) if g.fac in facs() else 110.0
	G.dirty = true

func _run(id: String, dt: float) -> void:
	var g: Dictionary = G.s.ops.get(id, {})
	if g.is_empty(): live.erase(id); return
	var o: Dictionary = live[id]
	if g.kind in ["attack", "defend", "scramble", "jets"] and g.state == "out":
		_losses(id, g, o)
		if not G.s.ops.has(id): return
	var lead: Dictionary = G.s.members.get(g.lead, {})
	var b: Dictionary = ai.bots.get(g.lead, {})
	if lead.is_empty() or b.is_empty() or b.get("op", "") != id or lead.status != "ok" or (g.veh != "" and G.s.vehicles[g.veh].hp <= 0) or (g.veh != "" and G.s.vehicles[g.veh].has("fail")):
		_cancel(id, "The %s was called off." % g.name.to_lower()); return
	o.t += dt
	if g.veh != "": g.pos = G.s.vehicles[g.veh].pos
	var with: Array = G.s.members.values().filter(func(q): return q.job.get("op", "") == id)
	g["in"] = with.map(func(q): return q.id)
	for q in with: _member(q, g, o, dt)
	if g.kind != "drill" and main.seats.values().any(func(x): return x[0] == g.veh and x[1] > 0): _chatter(g, o, dt)
	if g.state != "gather": return
	g.left = maxf(0.0, g.left - dt)
	var ready: bool = b.veh != "" or (g.kind == "drill" and b.i >= b.path.size())
	if not ready and g.left <= 0:
		o.bail += dt
		if o.bail > 90.0: _there(b, b.opat, W.base_of(g.fac))
	if not ready or g.left > 0: return
	var late: Array = with.filter(func(q): return q.job.steps[q.job.step].k == "board")
	if late.size() > 0 and o.t < KINDS[g.kind].wait + 150.0: return # they hold the door for anyone who said they were coming
	g.state = "out"; o.t = 0.0
	_depart(g, o)

## Takes out anyone who has been shot down. The wingman carries on alone.
func _losses(id: String, g: Dictionary, o: Dictionary) -> void:
	for i in range(o.bots.size() - 1, -1, -1):
		var bid: String = o.bots[i]
		if not o.runs.has(bid): continue
		var v: Dictionary = G.s.vehicles.get(o.v[i], {})
		var b: Dictionary = ai.bots.get(bid, {})
		if not b.is_empty() and not v.is_empty() and v.hp > 0 and not v.has("fail") and b.veh == v.id: continue
		o.runs.erase(bid)
		if not b.is_empty():
			if b.veh != "": ai.bail(bid)
			b.erase("op")
	if o.runs.is_empty(): _cancel(id, "The sky is clear again. Well flown."); return
	if not o.runs.has(g.lead): g.lead = o.runs.keys()[0]; g.veh = o.v[o.bots.find(g.lead)]; g.pos = G.s.vehicles[g.veh].pos; G.dirty = true

func _chatter(g: Dictionary, o: Dictionary, dt: float) -> void:
	o.say -= dt
	if o.say > 0 or not LINES.has(g.kind) or g.state == "gather": return
	o.say = ai.rng.randf_range(28, 45)
	var s: String = LINES[g.kind][o.line % LINES[g.kind].size()]
	o.line += 1
	for p in main.seats: if main.seats[p][0] == g.veh and not G.s.members[p].bot: G.tell(p, "%s: %s" % [D.full_name(G.s.members[g.lead]), s])

# ------------------------------------------------------------ people who joined in
func join(q: Dictionary, id: String) -> void:
	var g: Dictionary = G.s.ops.get(id, {})
	if g.is_empty() or g.fac != q.fac: G.tell(q.id, "That one has already finished."); return
	if q.status != "ok": return
	if g.state == "out" and g.kind in ["air", "border", "supply", "airlift"]: G.tell(q.id, "They have already left. The next one will be along soon."); return
	if g.kind in ["jets", "scramble"] and not G.may_fly(q): G.tell(q.id, "You need your wings for that. Pass the flying lessons (press J, then Flying school), or ride with the air patrol."); return
	var full = G.s.vehicles.has(g.veh) and not g.kind in ["jets", "scramble"] and g["in"].size() >= D.VEHICLES[G.s.vehicles[g.veh].model].seats - 1
	if full: G.tell(q.id, "No free seats on that one."); return
	var nm := D.full_name(G.s.members[g.lead])
	var st := []
	match g.kind:
		"jets":
			st.append({"k": "wing", "t": "Take a jet or helicopter up and fly with %s" % nm, "pos": g.pos, "n": 60, "r": 0.0})
		"scramble": st.append({"k": "hunt", "t": "Take off and shoot down an enemy plane", "pos": g.pos, "n": 0, "r": 0.0})
		"drill":
			st.append({"k": "drill", "t": "Line up with the squad on the training yard", "pos": g.pos, "n": 30, "r": 0.0})
			st.append({"k": "range", "t": "Hit targets on the firing range", "pos": G._pt("range", W.base_of(q.fac).idx)[0], "n": 10, "r": 14.0})
		_:
			st.append({"k": "board", "t": "Get into %s's %s" % [nm, G.s.vehicles[g.veh].model.to_lower()], "pos": g.pos, "n": 0, "r": 0.0})
			st.append({"k": "along", "t": "Ride along until you are back at base", "pos": g.pos, "n": 0, "r": 0.0})
	q.job = {"name": g.name, "step": 0, "steps": st, "day": G.s.day, "target": 1, "op": id}
	q.done = false; q.opt = 0.0
	G.tell(q.id, "You joined the %s. Follow the gold marker." % g.name.to_lower())
	G.dirty = true

func _member(q: Dictionary, g: Dictionary, o: Dictionary, dt: float) -> void:
	var st: Dictionary = q.job.steps[q.job.step]
	var seat: Array = main.seats.get(q.id, ["", 0])
	match st.k:
		"board":
			st.pos = g.pos
			if seat[0] == g.veh: G.advance(q); G.tell(q.id, "Aboard. Sit back, they will leave %s." % ("in a moment" if g.left < 5 else "in %d seconds" % int(g.left)))
			elif g.state == "out": q.job = {}; G.tell(q.id, "They left without you. The next one will be along soon."); G.dirty = true
		"along":
			st.pos = g.pos
			if seat[0] != g.veh and g.state == "out" and q.pos.distance_to(g.pos) > 250.0: q.job = {}; G.tell(q.id, "You left the patrol."); G.dirty = true
		"hunt":
			var near: Array = main.airwar.hostile_up(q.fac, Vector2(q.pos.x, q.pos.z), 20000.0)
			near.sort_custom(func(a, b): return a.pos.distance_squared_to(q.pos) < b.pos.distance_squared_to(q.pos))
			st.pos = near[0].pos if near.size() > 0 else g.pos
		"wing":
			st.pos = g.pos
			var v: Dictionary = G.s.vehicles.get(seat[0], {})
			var ok: bool = not v.is_empty() and Falls.flying(v) and g.state == "out" and q.pos.distance_to(g.pos) < 1500.0
			if ok: q.opt = q.get("opt", 0.0) + dt
			st.t = "Stay within a mile of %s (%d s left)" % [D.full_name(G.s.members[g.lead]), int(60.0 - q.get("opt", 0.0))] if ok else "Take off and catch up with %s" % D.full_name(G.s.members[g.lead])
			if q.get("opt", 0.0) >= 60.0: G.advance(q)
		"drill":
			if q.pos.distance_to(g.pos) < 11.0 and g.state == "out":
				q.opt = q.get("opt", 0.0) + dt; st.t = "Follow the drill. Ctrl to crouch (%d s left)" % int(30.0 - q.opt)
				if q.opt >= 30.0: q.job.erase("op"); G.advance(q)

# ------------------------------------------------------------ the machines
func _depart(g: Dictionary, o: Dictionary) -> void:
	var base: Dictionary = W.base_of(g.fac)
	match g.kind:
		"air":
			var a: float = ai.rng.randf() * TAU
			o.pts = []
			for i in 5: o.pts.append(base.c + Vector2.from_angle(a + i * TAU / 5.0) * 1450.0)
			o.i = 0
		"border":
			var r: Dictionary = W.roads[W.patrol[g.fac]]
			var m: int = r.pts.size()
			var k: int = ai.rng.randi() % m
			var c := Vector2(g.pos.x, g.pos.z)
			var p: PackedVector2Array = W.path(c, r.pts[k])
			var step := 1 if ai.rng.randf() < 0.5 else -1
			var len := 0.0
			var last: Vector2 = r.pts[k]
			while len < 900.0: k = posmod(k + step, m); len += last.distance_to(r.pts[k]); last = r.pts[k]; p.append(last)
			o.stops = [p.size() - 1]
			p.append_array(W.path(last, c))
			_route(g, p)
		"supply":
			var s: Dictionary = W.sites[base.idx + 1]
			var c := Vector2(g.pos.x, g.pos.z)
			var to: Vector3 = G._pt("supplies", s.idx)[0]
			var p: PackedVector2Array = W.path(c, Vector2(to.x, to.z))
			o.stops = [maxi(p.size() - 1, 1)]
			p.append_array(W.path(p[p.size() - 1], c))
			_route(g, p)
		"jets", "attack", "defend", "scramble", "airlift":
			for i in o.bots.size(): o.runs[o.bots[i]] = _flight(W.field_at(Vector2(G.s.vehicles[o.v[i]].home.x, G.s.vehicles[o.v[i]].home.z), g.fac), G.s.vehicles[o.v[i]], i)
	G.dirty = true

func _route(g: Dictionary, p: PackedVector2Array) -> void:
	var b: Dictionary = ai.bots[g.lead]
	var v: Dictionary = G.s.vehicles[g.veh]
	p.append(Vector2(v.home.x, v.home.z))
	b.path = p; b.i = 0; b.vs = 0.0; b.vyaw = v.yaw; b.hold = 0.0

## Called for every soldier who is on a patrol, once they have nothing left to walk.
func bot(b: Dictionary, q: Dictionary, dt: float) -> void:
	var g: Dictionary = G.s.ops.get(b.op, {})
	if g.is_empty(): b.erase("op"); b.goal = ""; return
	var o: Dictionary = live[b.op]
	var i: int = o.bots.find(b.id)
	if b.veh == "" and Vector2(b.pos.x, b.pos.z).distance_to(b.opat) > 6.0: _send(b, b.opat); return # something held them up on the way
	if g.kind == "drill":
		var d: Vector3 = g.pos - b.pos
		b.yaw = PI if i == 0 else 0.0
		if g.state == "out":
			var beat := int(Time.get_ticks_msec() / 1300) % 4
			b.anim = [Person.IDLE, Person.CROUCH, Person.IDLE, Person.SALUTE][beat] if i > 0 else Person.TALK
			if i == 0 and o.t > 95.0: _cancel(b.op, "")
		else: b.anim = 0
		return
	if b.veh == "":
		var v: Dictionary = G.s.vehicles[o.v[i]]
		b.veh = v.id; b.vs = 0.0; b.yaw = v.yaw; b.home = v.home; b.back = false
		main.bot_seat(b.id, v.id, true)

## Moves a patrol's machine. Called instead of the ordinary driving.
func drive(b: Dictionary, q: Dictionary, v: Dictionary, dt: float) -> void:
	b.pos = v.pos
	var g: Dictionary = G.s.ops.get(b.op, {})
	if g.is_empty(): b.erase("op"); return
	var o: Dictionary = live[b.op]
	if g.state == "gather":
		main.move_vehicle(v.id, v.pos, Quaternion(Vector3.UP, v.yaw), 0)
		return
	match g.kind:
		"air":
			var home: bool = o.i >= o.pts.size()
			var to: Vector2 = Vector2(v.home.x, v.home.z) if home else o.pts[o.i]
			var r: Array = ai.hover(b, v, to, home, 38.0, dt)
			if not r[0]: return
			if not home: o.i += 1; return
			_finish(g, o)
		"border", "supply":
			if b.hold > 0:
				b.hold -= dt; b.vs = 0.0
				main.move_vehicle(v.id, v.pos, Basis.from_euler(Vector3(0, v.yaw, 0)).get_rotation_quaternion(), 0)
				return
			var e := {"pos": v.pos, "yaw": b.get("vyaw", v.yaw), "path": b.path, "i": b.i, "vs": b.vs}
			var end: bool = ai.traffic.follow(v.id, v.model, e, 10.5 if W.sample(Vector2(v.pos.x, v.pos.z)).w >= 0 else 21.0, dt)
			v.pos = e.pos; b.vyaw = e.yaw; b.i = e.i; b.vs = e.vs; v.yaw = e.yaw
			main.move_vehicle(v.id, v.pos, Basis.from_euler(Vector3(e.get("pitch", 0.0), e.yaw, 0)).get_rotation_quaternion(), b.vs)
			if o.stops.size() > 0 and b.i >= o.stops[0]:
				o.stops.pop_front(); b.hold = 12.0
				for p in main.seats: if main.seats[p][0] == v.id and not G.s.members[p].bot: G.tell(p, "%s: %s" % [D.full_name(q), "Quick stop while they load the crates." if g.kind == "supply" else "Hold here. Let's have a look around."])
			if end: _finish(g, o)
		"jets", "attack", "defend", "scramble", "airlift": _jet(b, v, g, o, dt)

func _finish(g: Dictionary, o: Dictionary) -> void:
	for q in G.s.members.values():
		if q.job.get("op", "") != g.id: continue
		if main.seats.get(q.id, [""])[0] == g.veh: G.advance(q)
	for i in o.bots.size(): _park(ai.bots.get(o.bots[i], {}), G.s.vehicles[o.v[i]])
	if g.kind == "supply" and g.fac == 0: G.s.budget += 1500
	if g.kind == "border" and g.fac in facs(): G.jot("%s's patrol is back. The border is quiet." % D.full_name(G.s.members[g.lead]))
	_cancel(g.id, "")

func _park(b: Dictionary, v: Dictionary) -> void:
	if b.is_empty() or b.veh != v.id: return
	v.pos = v.home; v.yaw = v.hyaw
	main.move_vehicle(v.id, v.pos, Quaternion(Vector3.UP, v.hyaw), 0)
	main.bot_seat(b.id, v.id, false)
	G.send_fx("settle", {"veh": v.id, "pos": v.pos, "yaw": v.yaw})
	var at: Vector2 = b.get("opat", Vector2(v.home.x + 3, v.home.z))
	b.veh = ""; b.erase("vyaw"); b.vs = 0.0; b.goal = ""; b.t = 4.0; b.path = PackedVector2Array(); b.i = 0
	_there(b, at, W.base_of(v.fac))

# ------------------------------------------------------------ fighters: taxi, take off, circle, land, taxi back
func _curve(l: Array, tight := false) -> Curve3D:
	var c := Curve3D.new(); c.bake_interval = 6.0 if not tight else 2.0
	for i in l.size():
		var a: Vector3 = l[maxi(i - 1, 0)]; var z: Vector3 = l[mini(i + 1, l.size() - 1)]
		var d := (z - a).normalized()
		var h1: float = l[i].distance_to(a) * (0.33 if not tight else 0.2); var h2: float = l[i].distance_to(z) * (0.33 if not tight else 0.2)
		if tight: h1 = minf(h1, 9.0); h2 = minf(h2, 9.0)
		c.add_point(l[i], -d * h1, d * h2)
	return c

func _flight(f: int, v: Dictionary, i: int) -> Dictionary:
	var base: Dictionary = W.base_of(f)
	var foot: float = main.vehicles[v.id].foot
	var gy: float = base.h - foot + 0.02
	var dir := Tower.active(f)
	var at := func(x: float, y: float, up := 0.0) -> Vector3:
		var p: Vector2 = base.c + W.in_base(f, "air", Vector2(x * dir, y))
		return Vector3(p.x, gy + up, p.y)
	var h: Vector2 = W.air_local(f, Vector2(v.home.x, v.home.z))
	h.x *= dir
	var far: bool = h.x > 215.0 # parked past the first exit: land long and use the last one
	var ex := 470.0 if far else 250.0
	var out := _curve([at.call(h.x, h.y), at.call(h.x, -262), at.call(h.x - 14, -280)] + ([at.call(-200, -280)] if h.x > -170.0 else []) + [at.call(-440, -280), at.call(-470, -294), at.call(-470, -316), at.call(-452, -330), at.call(-430, -330)], true)
	var ring := []
	for k in 8: # a wide circle, joined where the climb ends
		var a := k * TAU / 8.0
		ring.append(at.call(2400.0 * sin(a) + 900.0, -330.0 + 2400.0 * (1.0 - cos(a)), 330.0 + i * 25.0))
	for k in 8: ring[k].y = maxf(ring[k].y, W.height(Vector2(ring[k].x, ring[k].z)) + 180.0)
	var up := _curve([at.call(-430, -330), at.call(-120, -330), at.call(60, -330, 0.5), at.call(420, -330, 45), Vector3(ring[0].x, ring[0].y, ring[0].z)])
	var loop := _curve(ring + [ring[0]])
	var d0: Vector3 = (ring[1] - ring[7]).normalized() * 600.0
	loop.set_point_in(8, -d0); loop.set_point_out(0, d0); up.set_point_in(4, -d0 * 0.35)
	var down := _curve([ring[0], ring[2], ring[4], at.call(-2900, 900, 260), at.call(-3000, -330, 190), at.call(-1700, -330, 95), at.call(-380, -330, 0.0), at.call(-300, -330)])
	down.set_point_out(0, d0)
	down.set_point_in(7, Vector3.ZERO); down.set_point_out(6, Vector3.ZERO)
	var back := _curve([at.call(-300, -330), at.call(100, -330), at.call(ex - 14, -330), at.call(ex, -318), at.call(ex, -292), at.call(ex - 12, -280), at.call(h.x + 14, -280), at.call(h.x, -266), at.call(h.x, h.y)], true)
	return {"f": f, "c": [out, up, loop, down, back], "p": 0, "s": 0.0, "v": 0.0, "wait": i * 9.0, "roll": 0.0, "laps": 0, "yaw": v.yaw, "gy": gy, "lift": 0.0, "i": i, "way": dir, "long": 220.0 if far else 0.0, "hold": out.get_closest_offset(at.call(-470, -289.5)), "slow": 0.8 if D.VEHICLES[v.model].has("cargo") else 1.0}

const PUSH := {0: 3.0, 1: 8.5, 2: 5.0, 3: 5.0, 4: 6.0}
## How fast to go on this leg, after asking the tower. Used by our own pilots and by visitors.
func taxi_speed(f: int, id: String, fac: int, r: Dictionary, len: float, pos: Vector3, hot: bool, dt: float) -> float:
	var T: Tower = main.tower
	var want := 92.0
	match r.p:
		0:
			var nose := Vector3(-sin(r.yaw), 0, -cos(r.yaw))
			var stop = r.s > r.hold - 5.0 and not T.dep(f, id, fac, r.way, hot)
			if stop or r.s > 3.0 and T.ahead(id, pos, nose, r, dt): return 0.0
			return 5.0 if len - r.s < 30.0 else (17.0 if hot else 8.0)
		1:
			if r.s < 620.0: T.dep(f, id, fac, r.way, true)
			else: T.off(f, id)
		3:
			var d: float = len - r.s - 80.0
			if d < 5000.0 and not T.arr(f, id, fac, r.way, maxf(d, 0.0), r.get("hurt", false)): r.ga = true
			want = 92.0 if d > 3120.0 else 66.0
		4:
			if r.s > 590.0 + r.get("long", 0.0): T.off(f, id)
			else: T.arr(f, id, fac, r.way, 0.0)
			var nose := Vector3(-sin(r.yaw), 0, -cos(r.yaw))
			if r.s > 420.0 and T.ahead(id, pos, nose, r, dt): return 0.0
			return 9.0 if r.s > 600.0 else (13.0 if r.s > 440.0 else 36.0)
	return want * r.slow

## Where the aircraft is and how it leans: [position, rotation, heading]. Also flies a go-around until it can rejoin the climb.
func pose(f: int, r: Dictionary, at: Vector3, dt: float) -> Array:
	var p: Vector3; var d: Vector3
	if r.get("ga", false):
		var al: Vector2 = (W.in_base(f, "air", Vector2(r.way, 0)) - W.in_base(f, "air", Vector2.ZERO)).normalized()
		var l := W.air_local(f, Vector2(at.x, at.z))
		r.v = move_toward(r.v, 92.0 * r.slow, dt * 5.0)
		r.vy = move_toward(r.get("vy", -3.0), 11.0 if at.y < r.gy + 110.0 else 0.0, dt * 4.0)
		var side := (Vector2(0, 1) if r.way > 0 else Vector2(0, 1)) * clampf((-330.0 - l.y) * 0.4, -6.0, 6.0)
		var sw: Vector2 = W.in_base(f, "air", side) - W.in_base(f, "air", Vector2.ZERO)
		d = Vector3(al.x * r.v + sw.x, r.vy, al.y * r.v + sw.y); p = at + d * dt
		if l.x * r.way > 430.0: # past the far end: back on to the ordinary way up
			r.ga = false; r.vy = -3.0; r.lift = 0.0; r.p = 1; r.laps = r.get("laps", 0); r.home = true
			r.s = r.c[1].get_closest_offset(Vector3(p.x, r.c[1].sample_baked(860.0).y, p.z)); r.off = p - r.c[1].sample_baked(r.s, true)
	else:
		var c: Curve3D = r.c[r.p]; var len := c.get_baked_length()
		p = c.sample_baked(r.s, true)
		if r.has("off"): r.off = r.off.lerp(Vector3.ZERO, minf(1.0, dt * 0.35)); p += r.off # eases onto the line
		var a = c.sample_baked(minf(r.s + (4.0 if r.p in [0, 4] else 12.0), len), true) + r.get("off", Vector3.ZERO)
		d = a - p
		if d.length() < 0.5: d = p - c.sample_baked(maxf(r.s - 4.0, 0.0), true) - r.get("off", Vector3.ZERO)
		if r.p in [1, 2, 3]:
			var l := W.air_local(f, Vector2(p.x, p.z))
			var need := 0.0
			if absf(l.x) > 1300.0 or absf(l.y + 330.0) > 700.0:
				for ah in [0.0, 250.0, 500.0]: var q := c.sample_baked(minf(r.s + ah, len)); need = maxf(need, W.height(Vector2(q.x, q.z)) + 90.0 - p.y)
			r.lift = move_toward(r.lift, need, dt * 16.0) # climbs over hills smoothly
			p.y = maxf(p.y + r.lift, r.gy if absf(l.x) < 520.0 else p.y + r.lift)
	var yw := atan2(-d.x, -d.z)
	var rate := angle_difference(r.yaw, yw) / maxf(dt, 0.001)
	r.yaw = yw
	var air: bool = Falls.height({"pos": p}) > 4.0
	r.roll = lerpf(r.roll, clampf(rate * r.v / 9.8, -1.1, 1.1) if air else 0.0, minf(1.0, dt * 1.5))
	var pit := atan2(d.y, Vector2(d.x, d.z).length()) + (0.05 if air else 0.0)
	return [p, Basis.from_euler(Vector3(pit, yw, r.roll)).get_rotation_quaternion(), yw]

func _jet(b: Dictionary, v: Dictionary, g: Dictionary, o: Dictionary, dt: float) -> void:
	var r: Dictionary = o.runs.get(b.id, {})
	if r.is_empty(): return
	if r.wait > 0: r.wait -= dt; main.move_vehicle(v.id, v.pos, Quaternion(Vector3.UP, v.yaw), 0); return
	var hot: bool = KINDS[g.kind].has("call")
	if hot and r.p == 2: # past the climb: free to go where the fight is
		if not main.airwar.fly(b, v, g, r, dt): return
		r.p = 3; r.s = 0.0; r.off = v.pos - r.c[3].sample_baked(0.0)
	r.hurt = v.hp < D.VEHICLES[v.model].hp * 0.5
	if r.get("ga", false): _fly_pose(b, v, g, r, dt); return
	var c: Curve3D = r.c[r.p]
	var len := c.get_baked_length()
	if hot and r.p == 1 and r.s > 620.0: main.tower.off(r.f, v.id)
	var want := taxi_speed(r.f, v.id, g.fac, r, len, v.pos, hot, dt)
	r.v = move_toward(r.v, want, dt * (6.0 if want == 0.0 or hot and r.p == 0 else PUSH[r.p]))
	r.s += r.v * dt
	if r.s >= len:
		if r.p == 4 and g.kind == "airlift": _finish(g, o); return
		if r.p == 4:
			_park(ai.bots.get(b.id, {}), v)
			if b.id == g.lead: r.p = 5
			o.runs.erase(b.id)
			if o.runs.is_empty(): _cancel(g.id, "The fighters are back on the ground." if g.kind == "jets" else "The raiders have gone home.")
			else: b.erase("op"); if b.id == g.lead: g.lead = o.runs.keys()[0]; g.veh = o.v[o.bots.find(g.lead)]; g.pos = G.s.vehicles[g.veh].pos
			return
		r.s -= len
		if r.p == 2:
			r.laps += 1
			var busy: bool = g["in"].size() > 0 and r.laps < 6
			if r.laps >= 2 and not busy: r.p = 3
		else: r.p += 1
	_fly_pose(b, v, g, r, dt)

func _fly_pose(b: Dictionary, v: Dictionary, g: Dictionary, r: Dictionary, dt: float) -> void:
	var a := pose(r.f, r, v.pos, dt)
	r.home = false
	v.pos = a[0]; v.yaw = a[2]; b.pos = a[0]; b.vs = r.v; b.yaw = a[2]
	main.move_vehicle(v.id, a[0], a[1], r.v)

# ------------------------------------------------------------ the deputy in person, and what everyone is up to
func _meet() -> void:
	for p in ai.players():
		if p.job.is_empty() or not D.FACTIONS[p.fac].deputy in p.job.steps[p.job.step].t or p.job.has("op"): continue
		for q in G.s.members.values():
			if q.fixed != D.FACTIONS[p.fac].deputy or not ai.bots.has(q.id): continue
			var b: Dictionary = ai.bots[q.id]
			if b.goal == "meet" and b.path.size() == b.i: b.t = 20.0
			if b.goal == "meet" or b.veh != "" or b.tgt != "" or b.talk > 0 or not q.job.is_empty(): continue
			var s: Dictionary = W.base_of(p.fac); var st: Vector3 = p.job.steps[p.job.step].pos
			b.goal = "meet"; b.t = 20.0
			_send(b, Vector2(st.x + 1.4, st.z + 1.4))
			b.goal = "meet"

const PLACES := {"mess": "In the mess hall", "hospital": "At the hospital", "hq": "At the command centre", "hangar": "At the hangars", "tower": "At the control tower", "garage": "In the garage", "range": "On the firing range", "yard": "On the training yard", "armoury": "At the armoury", "barracks": "At the barracks", "storehouse": "At the storehouse"}
func doing(q: Dictionary) -> String:
	var b: Dictionary = ai.bots.get(q.id, {})
	if q.status == "down": return "Wounded"
	if q.status == "jail": return "Captured"
	if b.is_empty(): return ""
	if b.has("chute"): return "Under a parachute!"
	if b.has("op") and G.s.ops.has(b.op): return ("Leading the " if G.s.ops[b.op].lead == q.id else "On the ") + G.s.ops[b.op].name.to_lower()
	if not q.job.is_empty(): return "On duty: " + q.job.name.to_lower()
	if b.tgt != "": return "In a fight"
	if q.has("squad"): return "Walking the border"
	if q.has("post") and q.post < 0: return "Walking about"
	if q.has("post"): return "Holding %s" % Front.site(int(q.post)).name
	if b.veh != "": return "Out in a %s" % G.s.vehicles[b.veh].model.to_lower() if G.s.vehicles.has(b.veh) else "Out driving"
	match b.goal:
		"sleep", "bed": return "Asleep"
		"eat": return "Eating"
		"guard": return "Standing guard"
		"meet": return "Waiting at the command centre"
		"duty": return PLACES.get(W.base_of(q.fac).buildings[b.bi].type, "Around the base")
	return "Off duty"
