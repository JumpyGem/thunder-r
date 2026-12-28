class_name Police
extends RefCounted
## Town police: wanted stars, patrol cars that chase, officers who arrest, and the station cell. Host only.

const STAR_TIME := 38.0
const BAIL := [0, 300, 900, 2500]
const TERM := [0.0, 45.0, 90.0, 150.0]
var main: Node
var cops := {}      # id -> {id, car, mode, pos, yaw, anim, cpos, cyaw, path, i, vs, pitch, tgt, plan, arr, hp, shoot}
var track := {}     # player id -> {last, spd, call}
var nextid := 1

func crime(q: Dictionary, stars: int, why: String) -> void:
	if q.is_empty() or q.bot or q.status == "jail": return
	var was: int = q.get("wanted", 0)
	q.wanted = maxi(was, stars)
	q.heat = STAR_TIME
	if q.wanted > was: G.tell(q.id, "You are wanted for %s! Lose the police, or stand still to give yourself up." % why)
	G.dirty = true

func _on_base(p: Vector3) -> bool:
	for f in 5:
		var s: Dictionary = W.base_of(f)
		if absf(p.x - s.c.x) < s.half.x + 25 and absf(p.z - s.c.y) < s.half.y + 25: return true
	return false

func tick(dt: float, ps: Array) -> void:
	for q in ps:
		if not track.has(q.id): track[q.id] = {"last": q.pos, "spd": 0.0, "call": 1.0}
		var t: Dictionary = track[q.id]
		t.spd = lerpf(t.spd, q.pos.distance_to(t.last) / maxf(dt, 0.001), minf(1, dt * 4)); t.last = q.pos
		if q.status == "jail" and q.get("cop", false):
			var was := int(q.term)
			q.term -= dt
			if int(q.term) != was: G.dirty = true
			if q.term <= 0: release(q, "You have served your time. Stay out of trouble.")
		if q.get("wanted", 0) <= 0: continue
		var base := _on_base(q.pos)
		var mine := cops.values().filter(func(c): return c.tgt == q.id)
		var close := false
		for c in mine:
			c.age = c.get("age", 0.0) + dt
			if c.pos.distance_to(q.pos) < 120: close = true; c.met = true
			elif not c.has("met") and c.age < 80.0: close = true # still on its way to the first call
		q.heat = STAR_TIME if close and not base else q.get("heat", STAR_TIME) - dt
		if q.heat <= 0:
			q.wanted -= 1; q.heat = STAR_TIME; G.dirty = true
			G.tell(q.id, "You lost them. You are no longer wanted." if q.wanted == 0 else "The police are losing your trail.")
			if q.wanted == 0: continue
		t.call -= dt
		if t.call <= 0 and mine.size() < q.wanted and not base: t.call = 5.0; _send(q)
	for id in cops.keys(): _cop(cops[id], dt)

## A patrol car sets off from the nearest station, or from a road nearby when the station is far.
func _send(q: Dictionary) -> void:
	var from := Vector2.INF
	var p2 := Vector2(q.pos.x, q.pos.z)
	var bd := 900.0
	for p in W.points:
		if p.kind != "police": continue
		var b: Dictionary = W.sites[p.site].buildings[p.b]
		var v: Vector2 = W.sites[p.site].c + b.street
		if v.distance_to(p2) < bd and v.distance_to(p2) > 25: bd = v.distance_to(p2); from = v
	if from == Vector2.INF:
		var short := 1e9
		for i in 16:
			var v: Vector2 = W.nav.get_point_position(W.nav.get_closest_point(p2 + Vector2.from_angle(randf() * TAU) * randf_range(200, 380)))
			if v.distance_to(p2) > 120 and v.distance_to(p2) < 700 and not _on_base(W.at(v)):
				var w: PackedVector2Array = W.path(v, p2); var L := 0.0
				for k in range(1, w.size()): L += w[k].distance_to(w[k - 1])
				if L > 0 and L < short: short = L; from = v
				if L > 0 and L < 480.0: break # not one with a long way round
	if from == Vector2.INF: return
	var id := "p%d" % nextid
	nextid += 1
	var to := (p2 - from).normalized()
	cops[id] = {"id": id, "car": "t" + id, "mode": "car", "pos": W.at(from, 0.1), "yaw": atan2(-to.x, -to.y), "anim": 0, "cpos": W.at(from, 0.1), "cyaw": atan2(-to.x, -to.y), "path": PackedVector2Array(), "i": 0, "vs": 4.0, "pitch": 0.0, "tgt": q.id, "plan": 0.0, "arr": 0.0, "hp": 100.0, "shoot": 2.0}

func _cop(c: Dictionary, dt: float) -> void:
	var q: Dictionary = G.s.members.get(c.tgt, {})
	if c.mode == "down":
		c.arr -= dt
		if c.arr <= 0: cops.erase(c.id)
		return
	var d: float = c.pos.distance_to(q.pos) if not q.is_empty() else 1e9
	if q.is_empty() or not (q.on or q.id == G.me) or q.get("wanted", 0) <= 0 or q.status == "jail" or d > 1600 or (_on_base(q.pos) and d < 60):
		c.off = c.get("off", 0.0) + dt # stand down: wait a moment, then go
		c.anim = 0
		if c.off > 6: cops.erase(c.id)
		return
	c.off = 0.0
	var spd: float = track[q.id].spd if track.has(q.id) else 0.0
	var ride: bool = main.seats.has(q.id)
	var high: bool = q.pos.y > W.height(Vector2(q.pos.x, q.pos.z)) + 14
	if c.mode == "car":
		c.plan -= dt
		if c.plan <= 0:
			c.plan = 0.7 if d < 90 else 2.5
			var me2 := Vector2(c.cpos.x, c.cpos.z)
			var to2 := Vector2(q.pos.x, q.pos.z)
			if d < 90 and (d < 25 or not W.blocked(me2, to2)): c.path = PackedVector2Array([to2]); c.i = 0
			elif c.path.size() < 2 or c.i >= c.path.size() - 1 or c.get("goal", Vector2.INF).distance_to(to2) > 25.0: # only plans again when the target has moved
				c.goal = to2
				c.path = W.path(me2, to2); c.i = 0
				while c.i < c.path.size() - 1 and (c.path[c.i].distance_to(me2) < 9 or (c.path[c.i + 1] - me2).length() < c.path[c.i].distance_to(c.path[c.i + 1])): c.i += 1
		var top := 36.0
		if d < 45: top = clampf(spd + 5.0, 0, 36) if spd > 5 else maxf(0, d - 9.0)
		var e := {"pos": c.cpos, "yaw": c.cyaw, "path": c.path, "i": c.i, "vs": c.vs, "pitch": 0.0}
		if top > 0.5: main.ai.traffic.follow(c.car, "Police car", e, top, dt, {"siren": true, "skip": main.seats.get(q.id, [q.id])[0]})
		else: e.vs = 0.0
		c.cpos = e.pos; c.cyaw = e.yaw; c.i = e.i; c.vs = e.vs; c.pitch = e.pitch; c.pos = c.cpos; c.yaw = c.cyaw
		c.jam = c.get("jam", 0.0) + dt if c.vs < 0.6 else 0.0 # boxed in: carries on on foot
		if (d < 17 or d < 38 and c.jam > 3.0) and spd < 4.5 and not high:
			c.jam = 0.0
			c.mode = "foot"; c.vs = 0.0
			c.pos = W.at(Vector2(c.cpos.x, c.cpos.z) + Vector2(-cos(c.cyaw), sin(c.cyaw)) * 1.7, 0.12)
		return
	# on foot
	if d > 40 or (ride and spd > 7) or high:
		c.mode = "car"; c.plan = 0; c.arr = 0.0; return
	var to: Vector3 = q.pos - c.pos
	c.yaw = atan2(-to.x, -to.z)
	var reach := 3.4 if ride else 1.9
	if d > reach:
		c.arr = maxf(0, c.arr - dt)
		c.anim = 2
		var n := Vector2(to.x, to.z).normalized() * 5.4 * dt
		c.pos = W.at(Vector2(c.pos.x, c.pos.z) + n, 0.12)
		if q.wanted >= 3 and d > 7: # they only shoot at the most dangerous suspects
			c.shoot -= dt
			if c.shoot <= 0:
				c.shoot = randf_range(1.0, 1.9)
				if not W.blocked(Vector2(c.pos.x, c.pos.z), Vector2(q.pos.x, q.pos.z)):
					var hit := randf() < 0.35
					main.net_fx("shot", {"a": c.pos + Vector3(0, 1.4, 0), "b": q.pos + Vector3(0 if hit else 1.2, 1.2, 0), "s": "pistol"})
					if hit: main.host_hit("", q.id, "", 9.0)
		return
	c.anim = 3
	if c.arr <= 0: G.tell(q.id, "Police! Stay where you are, you are under arrest.")
	c.arr += dt
	if c.arr > 2.0: arrest(q)

func arrest(q: Dictionary) -> void:
	var n := clampi(q.get("wanted", 1), 1, 3)
	if main.seats.has(q.id): main._seat(q.id, "")
	var best := {}
	var bd := INF
	for p in W.points: if p.kind == "cell" and W.sites[p.site].type == "town" and p.pos.distance_to(q.pos) < bd: bd = p.pos.distance_to(q.pos); best = p
	q.status = "jail"; q.cop = true; q.jail = W.sites[best.site].fac; q.term = TERM[n]; q.bail = BAIL[n]; q.wanted = 0; q.hp = maxf(q.hp, 60.0); q.erase("down_t")
	G.send_fx("teleport", {"id": q.id, "pos": best.pos}); q.pos = best.pos
	G.say("%s has been arrested and is in the cells at %s." % [D.full_name(q), W.sites[best.site].name], q.fac)
	G.dirty = true

func release(q: Dictionary, why: String) -> void:
	var p: Dictionary = W.nearest_point(["cell"], q.pos, 60)
	q.status = "ok"; q.erase("cop"); q.erase("term")
	if not p.is_empty():
		var s: Dictionary = W.sites[p.site]
		var v: Vector2 = s.c + s.buildings[p.b].front
		var at := Vector3(v.x, s.h + 0.3, v.y)
		G.send_fx("teleport", {"id": q.id, "pos": at}); q.pos = at
	G.tell(q.id, why)
	G.dirty = true

func hit(id: String, by: String, dmg: float) -> void:
	if not cops.has(id) or by == "": return
	var c: Dictionary = cops[id]
	if c.mode == "down": return
	crime(G.s.members[by], 3, "attacking a police officer")
	c.hp -= dmg
	if c.hp <= 0: c.mode = "down"; c.anim = 4; c.arr = 25.0
