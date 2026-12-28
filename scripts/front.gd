class_name Front
extends Node3D
## The war map. Outposts, radar sites and fuel depots change hands, and bases stay broken until somebody mends them.
## The host decides everything; every screen draws it from G.s.front.

const TAKE := 16.0        # seconds one soldier needs to take a place
const FULL := 5           # soldiers who hold a place
const WHAT := {"outpost": "Outpost", "radar": "Radar site", "fuel": "Fuel depot"}
const WHY := {"outpost": "Holds the ground around it.", "radar": "Shows enemy aircraft on your map and warns you of air raids sooner.", "fuel": "Keeps jets flying. Without one, a military sends up half as many."}
const TOUGH := {"hangar": 260.0, "tower": 200.0, "silo": 320.0, "garage": 260.0, "armoury": 260.0, "hq": 420.0, "missile": 260.0, "hospital": 320.0, "mess": 260.0}
const NAMES := {"hangar": "Hangar", "tower": "Control tower", "silo": "Missile silo", "garage": "Vehicle workshop", "armoury": "Armoury", "hq": "Headquarters", "missile": "Launch control", "hospital": "Hospital", "mess": "Mess hall", "barracks": "Barracks", "storehouse": "Storehouse", "office": "Offices", "classroom": "Classrooms", "rec": "Recreation hall"}
const SHUT := 3           # holes that close a runway

var main: Node
var rng := RandomNumberGenerator.new()
var held := {}            # host: post -> {"bots": [], "far": seconds without anyone near}
var next_try := 260.0
var t := 0.0
var slow := 0.0
var bar: PanelContainer
var bar_l: Label
var bar_p: ProgressBar
var bar_t := 0.0
var hearts := {}          # post -> what stands there on this screen
var wrecks := {}          # key -> node
var look_t := 0.0
var bump := 0.0

static func fresh() -> Dictionary:
	var o := {"posts": [], "hurt": {}, "atk": {}}
	for e in W.POSTS: o.posts.append({"own": e[1], "gar": 4, "cap": 0.0, "by": -1})
	return o

static func S() -> Dictionary: return G.s.get("front", {})
static func site(i: int) -> Dictionary: return W.sites[W.posts[i]]
static func mid(i: int) -> Vector2: return site(i).c + W.turn(W.FLAG, site(i).q)
static func heart(i: int) -> Vector2: return site(i).c + W.turn(W.HEART, site(i).q)
static func owner_at(si: int) -> int: var i := W.posts.find(si); return W.sites[si].fac if i < 0 else int(S().posts[i].own)
static func count(f: int, kind: String) -> int:
	var n := 0
	if S().is_empty(): return 1
	for i in W.posts.size(): if site(i).kind == kind and int(S().posts[i].own) == f and not down("p%d" % i): n += 1
	return n
static func down(key: String) -> bool: return S().get("hurt", {}).get(key, {}).get("down", false)
static func holes(field: int) -> Array: return S().get("hurt", {}).get("r%d" % field, {}).get("pits", [])
static func shut(field: int) -> bool: return holes(field).size() >= SHUT
## Every building of this kind in a base is wrecked.
static func out(f: int, type: String) -> bool:
	var b: Dictionary = W.base_of(f); var n := 0
	for i in b.buildings.size():
		if b.buildings[i].type != type: continue
		if not down("b%d_%d" % [b.idx, i]): return false
		n += 1
	return n > 0

func _ready() -> void:
	rng.randomize()
	if G.is_host and not G.s.has("front") and not G.s.has("arena"): G.s.front = fresh()

func _process(dt: float) -> void:
	if not main.in_world or S().is_empty() or G.s.has("arena"): return
	bar_t -= dt
	if bar: bar.visible = bar_t > 0
	look_t -= dt
	if look_t <= 0: look_t = 0.5; _show_hearts(); _show_wrecks()
	for i in hearts: if is_instance_valid(hearts[i].spin): hearts[i].spin.rotation.y += dt * 0.9
	_potholes(dt)
	if not G.is_host or main.ai == null: return
	t -= dt
	if t <= 0: t = 0.5; _tick(0.5)

# ------------------------------------------------------------ who holds what (host)
func _tick(dt: float) -> void:
	var P: Array = S().posts
	var ps: Array = main.ai.players()
	for i in P.size():
		var c := mid(i); var near := INF
		for q in ps: near = minf(near, Vector2(q.pos.x, q.pos.z).distance_to(c))
		if near < 900.0 and not held.has(i): _man(i)
		elif held.has(i):
			held[i].far = held[i].far + dt if near > 1300.0 else 0.0
			if held[i].far > 12.0: _leave(i)
		if held.has(i): _flag_fight(i, dt)
	_attack(dt, ps)
	slow -= dt
	if slow > 0: return
	slow = 2.0
	for i in P.size():
		if held.has(i): continue
		P[i].rest = P[i].get("rest", 0.0) + 2.0
		if P[i].rest > 110.0: P[i].rest = 0.0; if P[i].gar < FULL: P[i].gar += 1; G.dirty = true
	_mend(2.0)

func _soldier(i: int, f: int, at: Vector2, wave := false) -> String:
	var id: String = G._bot(f, "Private %s" % ["Ash", "Briar", "Colt", "Dale", "Flint", "Hale", "Lorne", "Moss", "Reed", "Slate", "Thorn", "Vale"][rng.randi() % 12], 1, "Infantry", false)
	var q: Dictionary = G.s.members[id]; q.post = i
	main.ai.add_bot(id)
	var b: Dictionary = main.ai.bots[id]
	b.pos = W.at(at, 0.12); q.pos = b.pos; b.goal = "post"; b.wave = wave; b.bombs = 1; b.fix = 1; b.raid = wave
	return id

func _man(i: int) -> void:
	held[i] = {"bots": [], "far": 0.0}
	var s := site(i); var p: Dictionary = S().posts[i]
	for j in int(p.gar): held[i].bots.append(_soldier(i, int(p.own), s.c + W.turn(SPOTS[j % SPOTS.size()], s.q)))
	G.dirty = true

func _gone(id: String) -> void: G.s.members.erase(id); main.ai.bots.erase(id); main.drop_person(id)

func _leave(i: int) -> void:
	S().posts[i].gar = _alive(i, int(S().posts[i].own)).size(); S().posts[i].cap = 0.0
	for id in held[i].bots: if G.s.members.has(id) and not G.s.members[id].has("sq"): _gone(id)
	held.erase(i); G.dirty = true
	if int(S().atk.get("post", -1)) == i and S().atk.get("real", false): S().atk.real = false; S().atk.t = 30.0; S().atk.n = maxi(1, S().atk.n)

func _alive(i: int, f: int) -> Array:
	return held[i].bots.filter(func(id): return G.s.members.has(id) and G.s.members[id].fac == f and G.s.members[id].status == "ok") if held.has(i) else []

const SPOTS := [Vector2(-22, 19), Vector2(23, 19), Vector2(5, -3), Vector2(-9, 24), Vector2(27, -16), Vector2(-26, -16)]

## A soldier who belongs to one of these places. True while there is something for them to do here.
func bot(b: Dictionary, q: Dictionary, dt: float) -> bool:
	var i: int = q.post
	if i < 0 or i >= S().posts.size(): return false
	var p: Dictionary = S().posts[i]; var s := site(i)
	var l: Array = _alive(i, q.fac); var j := maxi(0, l.find(b.id))
	var to := mid(i) + Vector2.from_angle(j * 1.3) * (4.0 + j)
	if q.fac == int(p.own) and p.cap <= 0.0: to = s.c + W.turn(SPOTS[j % SPOTS.size()], s.q)
	var here := Vector2(b.pos.x, b.pos.z); b.erase("flat")
	if here.distance_to(to) > 1.0:
		if b.path.is_empty() or b.path[b.path.size() - 1].distance_to(to) > 3.0 or b.i >= b.path.size():
			b.path = main.ai.tac.way(here, to); b.i = 0
			if b.path.is_empty(): b.path = PackedVector2Array([to])
		main.ai._walk(b, dt, here.distance_to(to) > 5.0)
		return true
	b.path = PackedVector2Array(); b.i = 0
	var out_ = (here - s.c).normalized()
	b.yaw = lerp_angle(b.yaw, atan2(-out_.x, -out_.y), minf(1.0, dt * 3.0)); b.anim = Person.CROUCH if j % 2 else Person.IDLE
	return true

## Standing by the flag with nobody left to stop you takes the place.
func _flag_fight(i: int, dt: float) -> void:
	var p: Dictionary = S().posts[i]; var c := mid(i); var own := int(p.own)
	held[i].bots = held[i].bots.filter(func(id): return G.s.members.has(id))
	var who := {}; var guard := 0; var heroes := []
	for q in G.s.members.values():
		if q.status != "ok" or q.bot and not q.has("post") and not q.has("sq"): continue
		var d := Vector2(q.pos.x, q.pos.z).distance_to(c)
		if d > 45.0 or absf(q.pos.y - site(i).h) > 6.0: continue
		if q.fac == own or G.allied(q.fac, own): guard += 1
		elif G.at_war(q.fac, own) and d < 20.0 and not main.seats.has(q.id):
			who[q.fac] = who.get(q.fac, 0) + 1
			if not q.bot: heroes.append(q.id)
	var was: float = p.cap
	if who.size() > 0 and guard == 0:
		var f: int = who.keys()[0]
		if int(p.by) != f: p.by = f; p.cap = 0.0
		p.cap = minf(1.0, p.cap + dt / TAKE * (1.0 + 0.3 * (mini(who[f], 5) - 1)))
	elif who.is_empty(): p.cap = maxf(0.0, p.cap - dt / 10.0)
	if p.cap != was or who.size() > 0: G.send_fx("cap", {"i": i, "v": p.cap, "f": int(p.by), "stop": guard if who.size() > 0 else 0})
	if p.cap >= 1.0: _take(i, int(p.by), heroes)

func _take(i: int, f: int, heroes: Array) -> void:
	var p: Dictionary = S().posts[i]; var was := int(p.own)
	p.own = f; p.cap = 0.0; p.by = -1; p.gar = 3; p.rest = 0.0
	G._rel(f, was, -4.0)
	G.say("%s has taken %s from %s!" % [D.FACTIONS[f].name, site(i).name, D.FACTIONS[was].name])
	if f == 0: G.s.budget += 5000
	for id in heroes: G.s.members[id].money += 2000; G.s.members[id].took = G.s.members[id].get("took", 0) + 1; G.tell(id, "You took %s! $2000." % site(i).name)
	if held.has(i): # friends come up the road to hold it
		var s := site(i)
		for id in held[i].bots: if G.s.members.has(id) and G.s.members[id].fac == f: main.ai.bots[id].wave = false; main.ai.bots[id].raid = false
		for j in maxi(0, 3 - _alive(i, f).size()): held[i].bots.append(_soldier(i, f, s.c + W.turn(Vector2(-3 + j * 3, 50 + j * 4), s.q)))
	if int(S().atk.get("post", -1)) == i: S().atk = {}
	G.send_fx("taken", {"i": i, "f": f}); G.dirty = true

# ------------------------------------------------------------ attacks
func order(f: int, i: int, who: String) -> String: # a commander sends a squad
	if not S().atk.is_empty(): return "Wait until the fighting at %s is over." % site(int(S().atk.post)).name
	if not G.at_war(f, int(S().posts[i].own)): return "You are not at war with them."
	S().atk = {"post": i, "f": f, "n": 6, "t": 150.0, "real": false, "ids": []}
	G.say("%s is sending a squad to %s. They arrive in two and a half minutes. Get there first and lead them in!" % [who, site(i).name], f); G.dirty = true
	return ""

func _attack(dt: float, ps: Array) -> void:
	var a: Dictionary = S().atk
	if a.is_empty():
		next_try -= dt
		if next_try > 0 or not Pace.open(): return
		next_try = rng.randf_range(330, 560) * Pace.times()
		var l := []
		for f in main.ai.roster.facs():
			for i in S().posts.size():
				var e := W.POSTS[i][0] as int
				if int(S().posts[i].own) == f and f == 0 and G.at_war(e, f): l.append([i, e])
				elif int(S().posts[i].own) == f and f == e and G.at_war(0, f): l.append([i, 0])
		if l.is_empty(): return
		var c: Array = l[rng.randi() % l.size()]
		S().atk = {"post": c[0], "f": c[1], "n": 5 + rng.randi() % 2, "t": 170.0, "real": false, "ids": []}
		var s := site(c[0])
		G.say("%s soldiers are marching on %s! They get there in about three minutes. Open War on your phone for the way." % [D.FACTIONS[c[1]].name, s.name], int(S().posts[c[0]].own))
		G.dirty = true
		return
	var i := int(a.post); var c := mid(i); var own := int(S().posts[i].own)
	if not G.at_war(int(a.f), own): _call_off(i); S().atk = {}; G.dirty = true; return
	a.t -= dt
	if a.real:
		a.ids = a.ids.filter(func(id): return G.s.members.has(id) and G.s.members[id].status == "ok" and not main.ai.bots.get(id, {}).get("quit", false))
		if a.ids.is_empty() or a.t < -240.0:
			_call_off(i); S().atk = {}; G.dirty = true
			G.say("%s has held off the attack." % site(i).name, own)
			for q in ps: if q.fac == own and Vector2(q.pos.x, q.pos.z).distance_to(c) < 350.0: q.money += 1500; main.honours.add(q, "held"); G.tell(q.id, "You helped to hold %s. $1500." % site(i).name)
		return
	if held.has(i):
		if a.t > 45.0 and ps.any(func(q): return Vector2(q.pos.x, q.pos.z).distance_to(c) < 200.0): a.t = 45.0 # no waiting about for people who are already here
		if a.t > 0.0: return
		a.real = true; a.ids = []
		var from: Vector2 = (D.FACTIONS[int(a.f)].center - c).normalized()
		for j in int(a.n):
			var at := c + from.rotated((j % 2 - 0.5) * 0.5) * (170.0 + j * 5.0) + from.orthogonal() * (j - 2.5) * 5.0
			if W.height(at) < 0.5: at = c + from.rotated(1.2) * 150.0
			var id := _soldier(i, int(a.f), at, true); held[i].bots.append(id); a.ids.append(id)
		G.say("They are here! %s is under attack." % site(i).name, own)
		G.say("The squad is going in at %s!" % site(i).name, int(a.f))
	elif a.t <= 0.0: # nobody came to see it
		var p: Dictionary = S().posts[i]
		if rng.randf() < clampf(0.62 - p.gar * 0.09 + (a.n - 5) * 0.05, 0.1, 0.8): _take(i, int(a.f), [])
		else: p.gar = maxi(1, p.gar - 2); G.say("%s has held off the attack." % site(i).name, own); G.say("The attack on %s failed." % site(i).name, int(a.f))
		S().atk = {}
	else: return
	G.dirty = true

## Attackers who have been held up for too long stop hiding and charge.
func storm(id: String) -> bool: return S().get("atk", {}).get("real", false) and float(S().atk.t) < -60.0 and id in S().atk.ids

func _call_off(i: int) -> void:
	for id in S().atk.get("ids", []): if G.s.members.has(id): _gone(id)

# ------------------------------------------------------------ damage that stays (host)
func blast(p: Vector3, r: float, by: String) -> void:
	if S().is_empty(): return
	who = by; spot3 = p
	var at := Vector2(p.x, p.z)
	for s in W.sites:
		if not s.type in ["base", "airbase", "post"]: continue
		var o: Vector2 = (at - s.c).abs() - s.half
		if maxf(o.x, o.y) > r: continue
		var own := owner_at(s.idx)
		if by != "" and G.s.members.has(by) and G.allied(G.s.members[by].fac, own): continue
		var lp: Vector2 = at - s.c
		var pw := 520.0 if r > 20.0 else (130.0 if r >= 8.0 else (90.0 if r >= 7.0 else (45.0 if r >= 4.5 else 0.0)))
		if pw <= 0.0: continue
		var reach := r * 0.75
		if s.type == "post":
			var i := W.posts.find(s.idx)
			if s.kind != "outpost" and at.distance_to(heart(i)) < 7.0 + reach: _hurt("p%d" % i, 260.0, pw, own, "%s" % s.name)
		else:
			for bi in s.buildings.size():
				var b: Dictionary = s.buildings[bi]
				if b.type.begins_with("house") or absf(b.lp.x - lp.x) > 22.0 + r or absf(b.lp.y - lp.y) > 22.0 + r: continue
				var z: Array = Buildings.SIZE[b.type]
				var l = (lp - b.lp).rotated(b.rot).abs() - Vector2(z[0], z[1]) / 2.0
				if maxf(l.x, l.y) < reach and p.y < s.h + 24.0: _hurt("b%d_%d" % [s.idx, bi], TOUGH.get(b.type, 260.0), pw, own, "the %s at %s" % [NAMES.get(b.type, b.type).to_lower(), s.name])
			if r >= 7.0 and p.y < s.h + 4.0:
				for f in W.fields_of(s):
					var v: Vector2 = W.air_local(f, at)
					if not W.AIR[0].has_point(v): continue
					var H: Dictionary = S().hurt; var k := "r%d" % f
					if not H.has(k): H[k] = {"pits": []}
					if H[k].pits.size() < 14 and not H[k].pits.any(func(x): return x.distance_to(at) < 5.0):
						H[k].pits.append(at); G.dirty = true
						if H[k].pits.size() == SHUT: G.say("The runway at %s is full of holes. No jets can use it until it is mended." % s.name)

var who := ""             # whoever set off the blast being worked out, and where
var spot3 := Vector3.ZERO
func _hurt(key: String, full: float, dmg: float, _own: int, what: String) -> void:
	var H: Dictionary = S().hurt
	if not H.has(key): H[key] = {"hp": 1.0, "down": false}
	var e: Dictionary = H[key]
	var was: float = e.hp
	e.hp = maxf(0.0, e.hp - dmg / full); G.dirty = true
	if e.hp <= 0.0 and not e.down:
		main.duo.struck(who, spot3)
		e.down = true; G.say("%s has been wrecked!" % (what[0].to_upper() + what.substr(1)))
	elif was >= 0.5 and e.hp < 0.5: e.half = true

func key_owner(k: String) -> int:
	if k[0] == "p": return int(S().posts[int(k.substr(1))].own)
	if k[0] == "r": return W.owner_of(int(k.substr(1)))
	return W.sites[int(k.substr(1).get_slice("_", 0))].fac

func title(k: String) -> String:
	if k[0] == "p": return site(int(k.substr(1))).name
	if k[0] == "r": return "Runway at %s" % W.base_of(int(k.substr(1))).name + (" %d" % (int(k.substr(1)) - 4) if int(k.substr(1)) in [5, 6] else "")
	var s: Dictionary = W.sites[int(k.substr(1).get_slice("_", 0))]
	return "%s, %s" % [NAMES.get(s.buildings[int(k.get_slice("_", 1))].type, "Building"), s.name]

func spot_of(k: String) -> Vector2:
	if k[0] == "p": return heart(int(k.substr(1)))
	if k[0] == "r": return S().hurt[k].pits[0]
	var s: Dictionary = W.sites[int(k.substr(1).get_slice("_", 0))]
	return s.c + s.buildings[int(k.get_slice("_", 1))].front

## The engineers mend one hole and one building at a time for each military.
func _mend(dt: float) -> void:
	var H: Dictionary = S().hurt; var busy := {}
	for k in H.keys():
		var f := key_owner(k); var w := "%d%s" % [f, "r" if k[0] == "r" else "b"]
		if busy.has(w): continue
		busy[w] = true
		if k[0] == "r":
			H[k].t = H[k].get("t", 0.0) + dt
			if H[k].t > 45.0: H[k].t = 0.0; _fill_in(k)
		else: _fix(k, dt / 330.0)

func _fill_in(k: String, at := Vector2.INF) -> void:
	var P: Array = S().hurt[k].pits; var was := P.size()
	if at == Vector2.INF: P.pop_front()
	else: for x in P: if x.distance_to(at) < 0.5: P.erase(x); break
	if was == SHUT and P.size() < SHUT: G.say("%s is open again." % title(k), key_owner(k))
	if P.is_empty(): S().hurt.erase(k)
	G.dirty = true

func _fix(k: String, n: float) -> void:
	var e: Dictionary = S().hurt[k]
	e.hp += n
	if e.hp >= 1.0:
		if e.down: G.say("%s is mended." % title(k), key_owner(k))
		S().hurt.erase(k); G.dirty = true
	elif int(e.hp * 20.0) != int((e.hp - n) * 20.0): G.dirty = true

func help(q: Dictionary, k: String, at: Vector2) -> void: # a player lends a hand
	if not S().hurt.has(k) or not G.allied(q.fac, key_owner(k)): return
	if k[0] == "r":
		if at.distance_to(Vector2(q.pos.x, q.pos.z)) > 9.0: return
		_fill_in(k, at)
	else:
		if near_wreck(k, q.pos) > 6.0: return
		_fix(k, 0.4 if q.role == "Engineer" else 0.25)
	q.money += 150; q.fixed_n = q.get("fixed_n", 0) + 1; G.tell(q.id, "Good work. $150."); G.dirty = true

func near_wreck(k: String, pos: Vector3) -> float:
	var p := Vector2(pos.x, pos.z)
	if k[0] == "p": return p.distance_to(heart(int(k.substr(1)))) - 6.0
	var s: Dictionary = W.sites[int(k.substr(1).get_slice("_", 0))]; var b: Dictionary = s.buildings[int(k.get_slice("_", 1))]
	var z: Array = Buildings.SIZE[b.type]; var l = (p - s.c - b.lp).rotated(b.rot).abs() - Vector2(z[0], z[1]) / 2.0
	return Vector2(maxf(l.x, 0.0), maxf(l.y, 0.0)).length()

## What the player standing here could mend.
func use(m: Dictionary, P: Vector3) -> Dictionary:
	for k in S().get("hurt", {}):
		if not G.allied(m.fac, key_owner(k)): continue
		if k[0] == "r":
			for x in S().hurt[k].pits: if x.distance_to(Vector2(P.x, P.z)) < 5.0: return {"key": "fix%s%s" % [k, x], "t": "Hold E to fill in the hole", "hold": 3.5, "run": func(): G.act("mend", {"k": k, "at": x})}
		elif near_wreck(k, P) < 3.5: return {"key": "fix" + k, "t": "Hold E to help mend it   (%d%%)" % int(S().hurt[k].hp * 100.0), "hold": 3.5, "run": func(): G.act("mend", {"k": k, "at": Vector2.ZERO})}
	return {}

# ------------------------------------------------------------ what everybody sees
func fx(k: String, d: Dictionary) -> void:
	var i := int(d.i)
	if k == "taken":
		if hearts.has(i): hearts[i].own = -9
		if int(d.f) == G.m().get("fac", -1): main.hud.big("%s IS OURS" % site(i).name.to_upper())
		bar_t = 0.0; return
	if mid(i).distance_to(Vector2(main.player.global_position.x, main.player.global_position.z)) > 260.0: return
	if bar == null:
		bar = PanelContainer.new(); bar.add_theme_stylebox_override("panel", main.hud._sb(Color(Hud.INK, 0.86), 8, 10)); main.hud.root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); bar.offset_top = 118; bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		var v := VBoxContainer.new(); bar.add_child(v)
		bar_l = Label.new(); bar_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bar_l.add_theme_font_size_override("font_size", 19); v.add_child(bar_l)
		bar_p = ProgressBar.new(); bar_p.custom_minimum_size = Vector2(320, 14); bar_p.show_percentage = false; bar_p.max_value = 1.0; v.add_child(bar_p)
	bar_t = 1.4
	bar_p.value = d.v; bar_p.modulate = D.FACTIONS[clampi(int(d.f), 0, 4)].col.lightened(0.25)
	bar_l.text = "%s: %d still defending it" % [site(i).name, d.stop] if int(d.stop) > 0 else "%s is taking %s" % [D.FACTIONS[clampi(int(d.f), 0, 4)].name, site(i).name]

func _show_hearts() -> void:
	var f: Vector3 = main.scenery.focus
	for i in W.posts.size():
		var s := site(i); var near: bool = main.scenery.live.has(s.idx)
		var own := int(S().posts[i].own); var dn := down("p%d" % i)
		if hearts.has(i) and (not near or hearts[i].own != own or hearts[i].dn != dn): hearts[i].node.queue_free(); hearts.erase(i)
		if not near or hearts.has(i): continue
		var n := Node3D.new(); add_child(n); n.position = Vector3(s.c.x, s.h, s.c.y)
		var hp := W.turn(W.HEART, s.q); var fp := W.turn(W.FLAG, s.q); var r := RandomNumberGenerator.new(); r.seed = i
		var k := Kit.new(); var spin := Node3D.new(); n.add_child(spin); spin.position = Vector3(hp.x, 0, hp.y)
		k.cyl(Vector3(fp.x, 0.16, fp.y), 1.6, 0.32, Color("a5a397"), Vector3.UP, 16); main.scenery._flag(k, n, Vector3(fp.x, 0.2, fp.y), own, 10.0)
		for a in 40: # the ring to stand in
			k.xf = Transform3D(Basis(Vector3.UP, TAU * a / 40), Vector3(fp.x, 0.13, fp.y)); if a % 2 == 0: k.box(Vector3(11.5, 0, 0), Vector3(0.25, 0.03, 1.5), D.FACTIONS[own].col, false)
		k.xf = Transform3D(Basis(Vector3.UP, -s.q * PI / 2), Vector3(hp.x, 0, hp.y))
		if s.kind == "radar":
			k.box(Vector3(0, 0.08, 0), Vector3(11, 0.16, 11), Color("8d8f8a")); k.box(Vector3(0, 1.6, 0), Vector3(4.4, 3.0, 4.4), D.FACTIONS[own].camo.lightened(0.12))
			k.box(Vector3(0, 3.2, 0), Vector3(4.8, 0.2, 4.8), Color("4b5053")); k.box(Vector3(1.2, 1.1, 2.22), Vector3(1.0, 2.0, 0.06), Color("3b4043"), false)
			for x in [-2.0, 2.0]: for z in [-2.0, 2.0]: k.cyl(Vector3(x, 4.6, z), 0.09, 2.8, Color("8f9598"), Vector3.UP, 6)
			k.cyl(Vector3(0, 4.7, 0), 0.45, 3.0, Color("9aa0a3"), Vector3.UP, 10)
			if not dn:
				var h := Kit.new() # a wide curved dish that turns
				for a in range(-6, 7):
					var an := a * 0.13; h.xf = Transform3D(Basis(Vector3.UP, an), Vector3(sin(an) * 5.0, 7.4, 5.0 - cos(an) * 5.0))
					h.box(Vector3.ZERO, Vector3(0.68, 2.9, 0.12), Color("dfe2e2"), false); h.box(Vector3(0, 0, -0.1), Vector3(0.06, 2.9, 0.12), Color("8f9598"), false)
				h.xf = Transform3D.IDENTITY; h.box(Vector3(0, 7.4, 0.25), Vector3(7.0, 0.16, 0.16), Color("8f9598"), false); h.box(Vector3(0, 6.7, 1.1), Vector3(0.14, 0.14, 2.4), Color("8f9598"), false); h.box(Vector3(0, 7.1, 2.3), Vector3(0.5, 0.9, 0.4), Color("5a6064"), false); h.cyl(Vector3(0, 6.1, 0), 0.35, 0.7, Color("6b7174"), Vector3.UP, 10)
				main.scenery._mesh(h, spin, false)
		elif s.kind == "fuel": k.xf = k.xf.translated_local(Vector3(0, 0, 0)); BaseKit.draw(k, "fuel", own, r)
		else: k.box(Vector3(0, 0.05, 0), Vector3(9, 0.1, 7), Color("7d6f55")); BaseKit.draw(k, "bunker", own, r)
		var mi: MeshInstance3D = main.scenery._mesh(k, n)
		hearts[i] = {"node": n, "own": own, "dn": dn, "spin": spin}
		if dn: mi.material_overlay = _char(); _burn(n, Vector3(hp.x, 0, hp.y), 5.0, 4.0, r, s.kind == "fuel")
	if f == Vector3.INF: return

static var _ch: StandardMaterial3D
static func _char() -> StandardMaterial3D:
	if _ch == null: _ch = StandardMaterial3D.new(); _ch.albedo_color = Color(0.03, 0.028, 0.025, 0.72); _ch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _ch.roughness = 1.0
	return _ch

static var _soft: GradientTexture2D
static func puff(c: Color, glow := false) -> StandardMaterial3D:
	if _soft == null:
		_soft = GradientTexture2D.new(); _soft.width = 64; _soft.height = 64; _soft.fill = GradientTexture2D.FILL_RADIAL; _soft.fill_from = Vector2(0.5, 0.5); _soft.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); _soft.gradient = g
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.albedo_texture = _soft; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

## Rubble, scorch marks, fire and a column of smoke.
func _burn(n: Node3D, at: Vector3, hx: float, hz: float, r: RandomNumberGenerator, big := false, rot := 0.0) -> void:
	var k := Kit.new(); k.xf = Transform3D(Basis(Vector3.UP, rot), at)
	var base := k.xf
	for i in int(8 + (hx + hz) * 1.1):
		var side := r.randf() < 0.5; var x := r.randf_range(-hx, hx) if side else (hx + r.randf_range(0.2, 1.8)) * (1.0 if r.randf() < 0.5 else -1.0)
		var z := (hz + r.randf_range(0.2, 1.8)) * (1.0 if r.randf() < 0.5 else -1.0) if side else r.randf_range(-hz, hz)
		var s := r.randf_range(0.35, 1.2); k.xf = base * Transform3D(Basis.from_euler(Vector3(r.randf() * 0.7, r.randf() * TAU, r.randf() * 0.7)), Vector3(x, s * 0.22, z))
		k.box(Vector3.ZERO, Vector3(s * 1.5, s * 0.5, s), [Color("5c5a55"), Color("3a3835"), Color("6f6a60"), Color("4a3a30")][i % 4], false)
	for i in 4: k.xf = base * Transform3D(Basis.from_euler(Vector3(r.randf_range(0.3, 0.9), r.randf() * TAU, 0)), Vector3(r.randf_range(-hx, hx), 0.9, hz + 0.8)); k.box(Vector3.ZERO, Vector3(0.22, 0.22, 4.0), Color("2a2623"), false)
	main.scenery._mesh(k, n, false)
	var sm := CPUParticles3D.new(); sm.amount = 46; sm.lifetime = 9.0; sm.preprocess = 9.0; sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; sm.emission_box_extents = Vector3(hx * 0.5, 0.5, hz * 0.5)
	sm.direction = Vector3(0.25, 1, 0); sm.spread = 9.0; sm.initial_velocity_min = 2.6; sm.initial_velocity_max = 4.4; sm.gravity = Vector3(0.25, 0.1, 0); sm.scale_amount_min = 3.0; sm.scale_amount_max = 6.5
	var qm := QuadMesh.new(); qm.material = puff(Color(0.1, 0.095, 0.09, 0.5)); sm.mesh = qm
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.9)); g.set_color(1, Color(1.6, 1.6, 1.6, 0)); sm.color_ramp = g
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.35)); cv.add_point(Vector2(1, 1)); sm.scale_amount_curve = cv
	n.add_child(sm); sm.position = at + Vector3(0, 3.0, 0); sm.visibility_range_end = 1400.0
	var fi := CPUParticles3D.new(); fi.amount = 60 if big else 26; fi.lifetime = 0.9; fi.preprocess = 1.0; fi.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; fi.emission_box_extents = Vector3(hx * 0.6, 0.3, hz * 0.6)
	fi.direction = Vector3.UP; fi.spread = 12.0; fi.initial_velocity_min = 2.0; fi.initial_velocity_max = 4.5; fi.gravity = Vector3(0, 1.5, 0); fi.scale_amount_min = 1.0; fi.scale_amount_max = 2.6
	var fm := QuadMesh.new(); fm.material = puff(Color(1.0, 0.5, 0.14, 0.75), true); fi.mesh = fm
	var fc := Curve.new(); fc.add_point(Vector2(0, 1)); fc.add_point(Vector2(1, 0.1)); fi.scale_amount_curve = fc
	n.add_child(fi); fi.position = at + Vector3(0, 1.0 if not big else 2.4, 0); fi.visibility_range_end = 700.0
	var l := OmniLight3D.new(); l.omni_range = 22.0; l.light_energy = 2.2; l.light_color = Color("ff9a48"); l.distance_fade_enabled = true; l.distance_fade_begin = 120.0; n.add_child(l); l.position = at + Vector3(0, 3.5, 0)

func _show_wrecks() -> void:
	var H: Dictionary = S().hurt; var want := {}
	for k in H:
		if k[0] == "r":
			for x in H[k].pits: if x.distance_to(Vector2(main.scenery.focus.x, main.scenery.focus.z)) < 1500.0: want["%s|%s" % [k, x]] = x
		elif k[0] == "b" and H[k].down and main.scenery.live.has(int(k.substr(1).get_slice("_", 0))): want[k] = null
	for k in wrecks.keys():
		if want.has(k) and is_instance_valid(wrecks[k].node) and (wrecks[k].get("of") == null or is_instance_valid(wrecks[k].of)): continue
		if is_instance_valid(wrecks[k].node): wrecks[k].node.queue_free()
		if wrecks[k].get("mi") != null and is_instance_valid(wrecks[k].mi): wrecks[k].mi.material_overlay = null
		wrecks.erase(k)
	for k in want:
		if wrecks.has(k): continue
		if want[k] is Vector2: wrecks[k] = {"node": _pit(want[k])}; continue
		var si := int(k.substr(1).get_slice("_", 0)); var bi := int(k.get_slice("_", 1)); var s: Dictionary = W.sites[si]; var b: Dictionary = s.buildings[bi]; var root: Node3D = main.scenery.live[si]
		if not is_instance_valid(root): continue
		var n := Node3D.new(); add_child(n); n.position = Vector3(s.c.x, s.h, s.c.y)
		var z: Array = Buildings.SIZE[b.type]; var r := RandomNumberGenerator.new(); r.seed = bi
		_burn(n, Vector3(b.lp.x, 0.1, b.lp.y), z[0] / 2.0, z[1] / 2.0, r, false, b.rot)
		wrecks[k] = {"node": n, "of": root, "mi": null}
		for c in root.get_children(): if c.has_meta("b") and int(c.get_meta("b")) == bi: wrecks[k].mi = c.get_child(0); c.get_child(0).material_overlay = _char()

func _pit(p: Vector2) -> Node3D:
	var k := Kit.new(); var r := RandomNumberGenerator.new(); r.seed = hash(p)
	k.cyl(Vector3(0, 0.1, 0), 3.4, 0.04, Color("33312e"), Vector3.UP, 14); k.cyl(Vector3(0, 0.13, 0), 2.1, 0.04, Color("191715"), Vector3.UP, 12)
	for i in 16: var a := TAU * i / 16.0 + r.randf() * 0.3; var s := r.randf_range(0.3, 0.9); k.xf = Transform3D(Basis.from_euler(Vector3(r.randf(), a, r.randf() * 0.5)), Vector3(cos(a), 0.0, sin(a)) * r.randf_range(2.1, 3.3) + Vector3(0, 0.18, 0)); k.box(Vector3.ZERO, Vector3(s, s * 0.35, s * 0.7), Color("4f4e4a") if i % 3 else Color("6b5a45"), false)
	var n := Node3D.new(); add_child(n); n.position = W.at(p); main.scenery._mesh(k, n, false)
	return n

## A jet that rolls through a hole gets hurt.
func _potholes(dt: float) -> void:
	bump -= dt
	var v: Vehicle = main.player.veh
	if bump > 0 or v == null or main.player.seat != 0 or not v.on_ground or v.velocity.length() < 9.0: return
	var p := Vector2(v.global_position.x, v.global_position.z)
	for f in 8:
		for x in holes(f):
			if x.distance_to(p) > 2.8: continue
			bump = 1.5; main.player.kick = 9.0; main._sound("boom", v.global_position, -8, 200)
			G.act("pothole", {"veh": v.vid}); G.toast.emit("You hit a hole in the runway!"); return

# ------------------------------------------------------------ the map
static func anchors() -> Array:
	var l := []
	for s in W.sites: if s.type in ["base", "town"]: l.append([s.c, s.fac])
	for i in W.posts.size(): l.append([site(i).c, int(S().posts[i].own)])
	return l
static var _land_key := ""
static var _land: ImageTexture
## The land in the colours of whoever holds the closest place.
static func land() -> ImageTexture:
	var key := str(S().posts.map(func(p): return int(p.own)))
	if key == _land_key and _land: return _land
	_land_key = key
	var n := 96; var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var a := anchors()
	for y in n:
		for x in n:
			var p := (Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE) * W.HALF; var b := INF; var f := 0
			for e in a: var d: float = p.distance_squared_to(e[0]); if d < b: b = d; f = e[1]
			im.set_pixel(x, y, Color(D.FACTIONS[f].col, 0.3))
	_land = ImageTexture.create_from_image(im)
	return _land
