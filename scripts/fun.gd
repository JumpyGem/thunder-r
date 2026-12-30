class_name Fun
extends Node3D
## Street races, drift contests, dogfight training and parties at the mansion.
## The host runs them. Everyone else is told how it is going a few times a second and draws it.
var main: Node
var ev := {}            # what is on: {k, tr, lv, team, st, t, clock, who: {id: {...}}}
var party := {}         # {by, left}
const OWN := "ev"       # vehicles lent out for an event
const TRACKS := [
	{"name": "Fourtrees Ring", "road": 28, "laps": 2, "info": "Two laps round the town. Wide, fast bends."},
	{"name": "Sunningrocks Ring", "road": 31, "laps": 2, "info": "Two laps with more hills."},
	{"name": "Border Trail", "road": 18, "laps": 1, "dirt": true, "from": 500.0, "len": 3600.0, "info": "Dirt, dips and bends. Bring something tough."},
	{"name": "Long Road Sprint", "road": 10, "laps": 1, "from": 700.0, "len": 5200.0, "info": "Flat out down the main road, start to finish."}]
const LEVEL := ["Easy", "Normal", "Hard"]
const FAST_CARS := ["Hopper RS", "Cielo Spyder", "Brawler 70", "Vantiro GT", "Manta 427", "Corsa Nera S", "Toro Furia", "Zenith", "Streak 1000", "Astore V12"]
const ROUGH := ["Ridgeback", "Drover", "Sandflea", "Mudlark 250", "Trailhand quad"]
const RIVALS := ["Jet Marlow", "Cricket Vale", "Dusty Rook", "Sable Quinn", "Pepper Lane"]
const DRIFT_SITE := 16
const DRIFT_TIME := 90.0
const DUEL_AT := Vector2(-2600, 2900)
const DUEL_GOAL := 3
const FLOOR := Vector2(0, -21.5) # the dance floor, behind the mansion
const PARTY_COST := 1500
const PARTY_TIME := 300.0
const CP := 160.0       # metres between checkpoints
static var tracks := {}
var rng := RandomNumberGenerator.new()
var tell_t := 0.0
var foes := {}          # computer racers and pilots, on the host
var beep := 99
var shown := ""         # what the drawn posts belong to
var posts: Array = []
var stage: Node3D
var tiles: MultiMeshInstance3D
var beams: Array = []
var tune: AudioStreamPlayer3D
var tune_job := -1
var tile_t := 0.0
var dancing := false
var combo := 0.0        # the slide you are in the middle of
var last_drift := 0.0
var asked := 0.0
var still := 0.0
var last_party := -1
var school = School.new()

func _ready() -> void: rng.randomize(); school.fun = self
func _exit_tree() -> void:
	school.ended()
	if tune_job >= 0: WorkerThreadPool.wait_for_task_completion(tune_job); tune_job = -1

# ------------------------------------------------------------ tracks
static func track(i: int) -> Dictionary:
	if tracks.has(i): return tracks[i]
	var T: Dictionary = TRACKS[i]
	var pts: PackedVector2Array = W.roads[T.road].pts.duplicate()
	var loop: bool = W.roads[T.road].loop
	if loop and pts[0].distance_to(pts[-1]) > 0.5: pts.append(pts[0])
	var cum := PackedFloat32Array([0.0])
	for j in range(1, pts.size()): cum.append(cum[j - 1] + pts[j].distance_to(pts[j - 1]))
	var L: float = float(T.get("len", cum[-1]))
	var o := {"pts": pts, "cum": cum, "loop": loop, "L": L, "from": float(T.get("from", 260.0)), "laps": int(T.laps), "all": cum[-1]}
	o.n = maxi(3, roundi(L / CP))
	tracks[i] = o
	return o

## A place s metres after the start: x and z, then which way the road goes.
static func at(T: Dictionary, s: float) -> Array:
	var d: float = T.from + s
	d = fposmod(d, T.all) if T.loop else clampf(d, 0.0, T.all - 0.1)
	var i: int = clampi(T.cum.bsearch(d, false) - 1, 0, T.pts.size() - 2)
	var a: Vector2 = T.pts[i]; var b: Vector2 = T.pts[i + 1]
	return [a.lerp(b, (d - T.cum[i]) / maxf(T.cum[i + 1] - T.cum[i], 0.01)), (b - a).normalized()]

## Checkpoint number c, counted from the start. The last one is the finish.
static func gate(T: Dictionary, c: int) -> Array: return at(T, (c + 1) * T.L / T.n)
static func gates(T: Dictionary) -> int: return T.n * T.laps

# ------------------------------------------------------------ asking about it
func mine() -> bool: return not ev.is_empty() and ev.who.has(G.me)
func on() -> bool: return mine() and ev.st == "go"
func held() -> bool: return mine() and ev.st in ["load", "count"]
func racing() -> bool: return mine() and ev.k == "race"
func duel() -> bool: return mine() and (ev.k == "duel" or ev.k == "school" and ev.les == 3)
func lesson() -> bool: return mine() and ev.k == "school"
## Roads closed to everyday traffic near here.
func closed(p: Vector2) -> bool:
	if ev.is_empty() or ev.k in ["duel", "school"] or ev.st == "join": return false
	var c: Vector2 = W.sites[DRIFT_SITE].c if ev.k == "drift" else at(track(ev.tr), track(ev.tr).L * 0.5)[0]
	return p.distance_to(c) < (500.0 if ev.k == "drift" else 3600.0)
func foe(vid: String) -> bool:
	if vid.begins_with("tr"): return ev.who.has(vid)
	return not ev.team and vid != ev.who[G.me].get("veh", "") and ev.who.values().any(func(w): return w.get("veh", "") == vid)
func title(e := ev) -> String: return School.title(e) if e.k == "school" else {"race": TRACKS[e.tr].name, "drift": "Drift contest", "duel": "Dogfight training"}[e.k]

func table() -> Array:
	var l: Array = ev.who.keys()
	l.sort_custom(func(a, b):
		var x: Dictionary = ev.who[a]; var y: Dictionary = ev.who[b]
		if ev.k != "race": return x.pts > y.pts
		if x.time > 0 or y.time > 0: return x.time > 0 and (y.time <= 0 or x.time < y.time)
		return x.s > y.s)
	return l

# ------------------------------------------------------------ host: starting and stopping
func ask(q: Dictionary, a: String, d: Dictionary) -> void:
	match a:
		"fun_start": _open(q, d)
		"fun_join": _join(q, str(d.get("car", "")))
		"fun_quit": _drop(q.id)
		"fun_now": if not ev.is_empty() and ev.st == "join" and ev.by == q.id: ev.t = 0.0
		"fun_ready": if not ev.is_empty() and ev.who.has(q.id): ev.who[q.id].ready = true
		"fun_reset": _reset(q.id)
		"fun_drift":
			if ev.is_empty() or ev.k != "drift" or ev.st != "go" or not ev.who.has(q.id): return
			var n := clampi(int(d.get("n", 0)), 0, 4000)
			var w: Dictionary = ev.who[q.id]
			w.pts += n; w.best = maxi(w.best, n); tell_t = 0.0
		"fun_party": _throw(q)
		"school_done": _learned(q)
		"fun_end": if not party.is_empty() and (party.by == q.id or q.rank >= 5): party.left = 0.0
		"fun_cake":
			if party.is_empty(): return
			q.food = minf(100.0, q.food + 25.0); q.rest = minf(100.0, q.rest + 10.0); G.dirty = true
			G.tell(q.id, ["That cake is really good.", "You grab a slice before Bramblestar eats it all.", "Best cake in all five militaries."][rng.randi() % 3])

func _why_not(q: Dictionary) -> String:
	if q.status != "ok": return "You cannot do that right now."
	if main.seats.has(q.id):
		var v: Dictionary = G.s.vehicles.get(main.seats[q.id][0], {})
		if not v.is_empty() and Falls.flying(v): return "Land first, then try again."
	return ""

func _car_ok(m: String, tr: int) -> String:
	var l: Array = ROUGH if TRACKS[tr].has("dirt") else FAST_CARS
	if D.VEHICLES.has(m) and D.VEHICLES[m].kind in ["car", "bike"] and not D.VEHICLES[m].has("mil"): return m
	return l[0]

func _open(q: Dictionary, d: Dictionary) -> void:
	if not ev.is_empty(): G.tell(q.id, "Something is already on. Join that one, or wait for it to end."); return
	var no := _why_not(q)
	if no != "": G.tell(q.id, no); return
	var k := str(d.get("k", "race"))
	if not k in ["race", "drift", "duel", "school"]: return
	var tr := clampi(int(d.get("tr", 0)), 0, TRACKS.size() - 1) if k == "race" else 0
	ev = {"k": k, "tr": tr, "lv": clampi(int(d.get("lv", 1)), 0, 2), "team": bool(d.get("team", true)), "by": q.id, "st": "join", "t": 25.0, "clock": 0.0, "who": {}, "les": clampi(int(d.get("les", 0)), 0, School.LESSONS.size() - 1)}
	var others: Array = main.ai.players().filter(func(o): return o.id != q.id)
	if others.is_empty(): ev.t = 0.5
	else: for o in others: G.tell(o.id, "%s is starting: %s. Press J to join in." % [D.full_name(q), title()])
	_join(q, str(d.get("car", "")))

func _join(q: Dictionary, car: String) -> void:
	if ev.is_empty() or ev.st != "join": G.tell(q.id, "It has already started. Catch the next one."); return
	var no := _why_not(q)
	if no != "": G.tell(q.id, no); return
	if ev.who.size() >= 8: G.tell(q.id, "It is full."); return
	ev.who[q.id] = _row(D.full_name(q), "Fighter jet" if ev.k == "duel" else (School.LESSONS[ev.les].car if ev.k == "school" else _car_ok(car, ev.tr)))
	tell_t = 0.0

func _row(nm: String, model: String) -> Dictionary: return {"nm": nm, "car": model, "pts": 0, "best": 0, "cp": 0, "s": 0.0, "time": 0.0, "hp": 100.0, "veh": "", "ready": false}

func _load_up() -> void:
	ev.st = "load"; ev.t = 25.0
	foes.clear()
	var humans: Array = ev.who.keys()
	var n := 0
	if ev.k == "race":
		var l: Array = (ROUGH if TRACKS[ev.tr].has("dirt") else FAST_CARS).duplicate(); l.shuffle()
		for j in clampi(6 - humans.size(), 3, 5):
			var id := "tr%d" % j
			ev.who[id] = _row(RIVALS[j], l[j % l.size()]); ev.who[id].veh = id
			foes[id] = {"s": -6.0 - 7.0 * (j / 2), "lane": -2.0 if j % 2 == 0 else 2.0, "want": -2.0 if j % 2 == 0 else 2.0, "v": 0.0, "yaw": 0.0, "skill": rng.randf_range(0.93, 1.04), "wob": rng.randf() * 9.0}
			n = j / 2 + 1
	elif ev.k == "drift":
		for j in 3:
			var id := "x%d" % j
			ev.who[id] = _row(RIVALS[j], FAST_CARS[2 + j]); ev.who[id].pts = int([300.0, 700.0, 1400.0][ev.lv] * rng.randf_range(0.6, 1.0 + j * 0.15)); ev.who[id].best = int(ev.who[id].pts * 0.4)
	elif ev.k == "school":
		if ev.les == 3: for j in 2: var id := "tr%d" % j; ev.who[id] = _row(["Target One", "Target Two"][j], "Fighter jet"); ev.who[id].veh = id; foes[id] = {}; _air_foe(id, j)
	else:
		for j in (maxi(1, humans.size()) if ev.team else 2):
			var id := "tr%d" % j
			ev.who[id] = _row(["Vex", "Havoc", "Comet", "Ember", "Wisp", "Tango", "Rook", "Dart"][j], "Fighter jet"); ev.who[id].veh = id
			foes[id] = {}; _air_foe(id, j)
	for j in humans.size():
		var id: String = humans[j]
		var q: Dictionary = G.s.members[id]
		if main.seats.has(id): main._seat(id, "")
		q.evb = q.pos + Vector3(0, 0.3, 0)
		var sp := _spot(j, n)
		if ev.k == "school": sp = School.spot(ev.les, j)
		var v: String = G.add_vehicle(ev.who[id].car, q.fac, "", sp[0], sp[1])
		G.s.vehicles[v].ev = true
		ev.who[id].veh = v; ev.who[id].say = 1.4
		q.pos = sp[0]
		G.send_fx("teleport", {"id": id, "pos": sp[0]})
	if ev.k != "duel" and main.ai: for c in main.ai.cars.keys(): if closed(Vector2(main.ai.cars[c].pos.x, main.ai.cars[c].pos.z)): main.ai.cars.erase(c)
	tell_t = 0.0

## Where a player starts: place and direction.
func _spot(j: int, rows: int) -> Array:
	if ev.k == "race":
		var g := at(track(ev.tr), -6.0 - 7.0 * (rows + j / 2))
		var p: Vector2 = g[0] + Vector2(-g[1].y, g[1].x) * (2.0 if j % 2 == 0 else -2.0)
		return [W.at(p, 0.15), atan2(-g[1].x, -g[1].y)]
	if ev.k == "drift":
		var s: Dictionary = W.sites[DRIFT_SITE]
		return [W.at(s.c + Vector2(-64.0, -26.0 + 9.0 * j), 0.15), -PI / 2]
	var a := TAU * j / 8.0
	var c := DUEL_AT + Vector2.from_angle(a) * 1500.0
	return [Vector3(c.x, _ground(c) + 750.0, c.y), atan2(c.x - DUEL_AT.x, c.y - DUEL_AT.y)]

func _ground(p: Vector2) -> float: return maxf(W.height(p), 0.0)

func _reset(id: String) -> void:
	if ev.is_empty() or ev.st != "go" or not ev.who.has(id) or ev.k == "duel": return
	var w: Dictionary = ev.who[id]
	var sp := _spot(0, 0)
	if ev.k == "race":
		var g := at(track(ev.tr), w.cp * track(ev.tr).L / track(ev.tr).n)
		sp = [W.at(g[0], 0.3), atan2(-g[1].x, -g[1].y)]
	G.send_fx("fun_put", {"id": id, "pos": sp[0], "yaw": sp[1], "v": 0.0})

func _drop(id: String) -> void:
	if ev.is_empty() or not ev.who.has(id): return
	var w: Dictionary = ev.who[id]
	ev.who.erase(id)
	_home(id, w)
	if not ev.who.keys().any(func(x): return G.s.members.has(x)): _close()
	tell_t = 0.0

## Back to where they were, and the borrowed vehicle goes away.
func _home(id: String, w: Dictionary) -> void:
	if w.veh == "" or not G.s.vehicles.has(w.veh): return
	if main.seats.has(id): main.seats.erase(id); G.send_fx("seat", {"id": id, "veh": "", "seat": 0})
	G.s.vehicles.erase(w.veh); main.falls.loose.erase(w.veh)
	var q: Dictionary = G.s.members.get(id, {})
	if q.has("evb"):
		q.pos = q.evb; G.send_fx("teleport", {"id": id, "pos": q.evb}); q.erase("evb")
	G.dirty = true

func _close() -> void:
	for id in ev.get("who", {}).keys(): if G.s.members.has(id): _home(id, ev.who[id])
	ev = {}; foes.clear()
	G.send_fx("fun", {"ev": {}})

func _learned(q: Dictionary) -> void:
	if ev.is_empty() or ev.k != "school" or ev.st != "go" or not ev.who.has(q.id): return
	var w: Dictionary = ev.who[q.id]
	if w.time > 0: return
	w.time = ev.clock; w.prize = 0
	var l: Array = q.get("school", [])
	if not ev.les in l: l.append(ev.les); w.prize = School.PRIZE; q.money += School.PRIZE
	q.school = l
	if l.size() == School.LESSONS.size() and w.prize > 0: G.say("%s has passed flying school and earned their wings!" % D.full_name(q), q.fac); G.tell(q.id, "You have your wings! You may now fly your military's planes and helicopters.")
	G.dirty = true; tell_t = 0.0
	if ev.who.keys().all(func(x): return not G.s.members.has(x) or ev.who[x].time > 0): ev.st = "done"; ev.t = 7.0

func _finish() -> void:
	if ev.k == "school": ev.st = "done"; ev.t = 3.0; tell_t = 0.0; return
	ev.st = "done"; ev.t = 12.0
	var l := table()
	var humans := l.filter(func(x): return G.s.members.has(x))
	if ev.k == "duel" and ev.team:
		var us := 0; var them := 0
		for id in l:
			if G.s.members.has(id): us += ev.who[id].pts
			else: them += ev.who[id].pts
		ev.won = us > them
	for id in humans:
		var w: Dictionary = ev.who[id]
		var q: Dictionary = G.s.members[id]
		var place: int = l.find(id)
		var good: bool = ev.won if ev.has("won") else place == 0
		if ev.k == "race" and w.time <= 0: w.prize = 50
		else: w.prize = int(([800, 400, 200, 100][mini(place, 3)] if not ev.has("won") else (700 if good else 150)) * [0.6, 1.0, 1.5][ev.lv])
		q.money += w.prize
		q.fun = q.get("fun", {}); if good: q.fun[ev.k] = q.fun.get(ev.k, 0) + 1
		var key: String = "race%d" % ev.tr if ev.k == "race" else ev.k
		if ev.k == "duel": continue
		var v: float = w.time if ev.k == "race" else float(w.pts)
		if v <= 0: continue
		var b: Dictionary = G.s.get("best", {}); G.s.best = b
		if not b.has(key) or (v < b[key][0] if ev.k == "race" else v > b[key][0]): b[key] = [v, w.nm]; w.rec = true
	if humans.size() > 0 and l[0] in humans and ev.k != "duel": G.say("%s won the %s!" % [ev.who[l[0]].nm, title().to_lower() if ev.k == "drift" else title() + " race"], G.s.members[l[0]].fac)
	G.dirty = true; tell_t = 0.0

# ------------------------------------------------------------ host: while it runs
func tick(dt: float) -> void:
	_party(dt)
	if ev.is_empty(): return
	for id in ev.who.keys(): # someone left the game or was taken away
		if id.begins_with("tr") or id.begins_with("x"): continue
		var q: Dictionary = G.s.members.get(id, {})
		if q.is_empty() or not q.on and id != G.me: _drop(id)
		if ev.is_empty(): return
	ev.t -= dt
	match ev.st:
		"join": if ev.t <= 0: _load_up()
		"load":
			var all := true
			for id in ev.who:
				var w: Dictionary = ev.who[id]
				if not G.s.members.has(id): continue
				if w.ready: continue
				all = false
				w.say -= dt
				if w.say <= 0: # they need to have heard about the vehicle first, so keep offering the seat
					w.say = 1.5; main.seats[id] = [w.veh, 0]
					G.send_fx("seat", {"id": id, "veh": w.veh, "seat": 0})
			if all or ev.t <= 0: ev.st = "count"; ev.t = 4.0; tell_t = 0.0
		"count": if ev.t <= 0: ev.st = "go"; ev.clock = 0.0; ev.t = {"race": 600.0, "drift": DRIFT_TIME, "duel": 300.0, "school": 900.0}[ev.k]; tell_t = 0.0
		"go":
			ev.clock += dt
			for id in ev.who.keys():
				if G.s.members.has(id) and main.seats.get(id, ["", 0])[0] != ev.who[id].veh: _drop(id) # climbed out
				if ev.is_empty(): return
			if ev.k == "race": _race(dt)
			elif ev.k == "duel": _duel()
			elif ev.k == "school":
				for id in ev.who: if G.s.vehicles.has(ev.who[id].veh): G.s.vehicles[ev.who[id].veh].ammo = Arsenal.full(ev.who[id].car); G.s.vehicles[ev.who[id].veh].fuel = 1.0
			if ev.t <= 0: _finish()
		"done": if ev.t <= 0: _close(); return
	for id in foes: if ev.who.has(id): (_racer if ev.k == "race" else _pilot).call(id, foes[id], dt)
	tell_t -= dt
	if tell_t <= 0: tell_t = 0.2; G.send_fx("fun", {"ev": ev.duplicate(true)})

func _race(_dt: float) -> void:
	var T := track(ev.tr); var all := gates(T); var left := 0
	for id in ev.who:
		if not G.s.members.has(id): continue
		var w: Dictionary = ev.who[id]
		if w.time > 0: continue
		var v: Dictionary = G.s.vehicles.get(w.veh, {})
		if v.is_empty(): continue
		var p := Vector2(v.pos.x, v.pos.z)
		var g := gate(T, w.cp)
		var d: float = (p - g[0]).dot(g[1]); var side: float = absf((p - g[0]).cross(g[1]))
		if d > -3.0 and d < 45.0 and side < 16.0: w.cp += 1; tell_t = 0.0; g = gate(T, mini(w.cp, all - 1)); d = (p - g[0]).dot(g[1])
		if w.cp >= all: w.time = ev.clock; w.s = all * T.L / T.n
		else: w.s = (w.cp + 1) * T.L / T.n - minf(p.distance_to(g[0]), T.L / T.n * 1.5); left += 1
	if left == 0: ev.t = minf(ev.t, 1.0)
	elif ev.who.keys().any(func(x): return G.s.members.has(x) and ev.who[x].time > 0): ev.t = minf(ev.t, 45.0) # do not keep the others waiting for ever

func _racer(id: String, r: Dictionary, dt: float) -> void:
	var T := track(ev.tr); var w: Dictionary = ev.who[id]
	var sp: Dictionary = D.VEHICLES[w.car]
	var rough: bool = TRACKS[ev.tr].has("dirt")
	var end: float = gates(T) * T.L / T.n
	if ev.st in ["go", "done"]:
		var skill: float = [0.55, 0.72, 0.92][ev.lv] * r.skill
		var top: float = lerpf(sp.top, 42.0 if rough else 75.0, 0.6) * 0.92 * skill
		for ah in [0.0, 18.0, 40.0, 70.0, 110.0]: # slow down in time for the bends
			var a: Vector2 = at(T, r.s + ah)[1]; var b: Vector2 = at(T, r.s + ah + 26.0)[1]
			var bend := absf(a.angle_to(b)) / 26.0
			var ok := sqrt((9.0 if rough else 15.0) * skill / maxf(bend, 0.0006))
			top = minf(top, sqrt(ok * ok + 2.0 * 9.0 * ah))
		var lead := -INF
		for x in ev.who: if G.s.members.has(x) and ev.who[x].time <= 0: lead = maxf(lead, ev.who[x].s)
		if lead > -INF: top *= clampf(1.0 - (r.s - lead) / 300.0 * 0.22, 0.72, 1.15) # keeps it close
		if w.time > 0: top = 9.0 if r.s < end + 260.0 else 0.0
		r.wob -= dt
		if r.wob <= 0: r.wob = rng.randf_range(3, 8); r.want = rng.randf_range(-2.4, 2.4)
		for o in foes.values() + ev.who.keys().filter(func(x): return G.s.members.has(x)).map(func(x): return _near(x, T)): # goes round slower cars
			if o == r: continue
			var gap: float = o.s - r.s
			if gap > 0.0 and gap < 16.0 and absf(o.lane - r.lane) < 2.1: r.want = 2.5 if o.lane < 0 else -2.5; if gap < 7.0: top = minf(top, o.v * 0.96)
		r.v = move_toward(r.v, top, dt * (sp.acc * 0.75 if top > r.v else 14.0))
		r.lane = move_toward(r.lane, r.want, dt * minf(2.4, r.v * 0.15))
		r.s += r.v * dt
		w.s = r.s
		if w.time <= 0 and r.s >= end and ev.st == "go": w.time = ev.clock; tell_t = 0.0
	var g := at(T, r.s); var g2 := at(T, r.s + 9.0)
	var d: Vector2 = (g[1] + g2[1]).normalized()
	var p: Vector2 = g[0] + Vector2(-d.y, d.x) * r.lane
	var want := atan2(-d.x, -d.y)
	r.yaw = want if ev.st in ["load", "count"] else lerp_angle(r.yaw, want, minf(1.0, dt * 6.0))
	var f := Vector2(-sin(r.yaw), -cos(r.yaw)); var h: float = sp.size.z * 0.3
	var ha := W.height(p + f * h); var hb := W.height(p - f * h)
	main._put_vehicle(id, Vector3(p.x, (ha + hb) / 2.0 + 0.1, p.y), Basis.from_euler(Vector3(atan2(ha - hb, h * 2.0), r.yaw, 0)).get_rotation_quaternion(), w.car, 0.0)
	r.pos = Vector3(p.x, (ha + hb) / 2.0 + 0.1, p.y)

## Where a player is along the track, for the computer drivers to steer round.
func _near(id: String, T: Dictionary) -> Dictionary:
	var w: Dictionary = ev.who[id]; var v: Dictionary = G.s.vehicles.get(w.veh, {})
	if v.is_empty(): return {"s": -999.0, "lane": 0.0, "v": 0.0}
	var g := at(T, w.s)
	return {"s": w.s, "lane": (Vector2(v.pos.x, v.pos.z) - g[0]).dot(Vector2(-g[1].y, g[1].x)), "v": 12.0}

# ------------------------------------------------------------ dogfights
func _air_foe(id: String, j: int) -> void:
	var a := TAU * (j + 0.5) / 8.0 + PI
	var c := DUEL_AT + Vector2.from_angle(a) * 2000.0
	var to := (DUEL_AT - c).normalized()
	foes[id] = {"pos": Vector3(c.x, _ground(c) + 800.0 + j * 60.0, c.y), "dir": Vector3(to.x, 0, to.y), "v": 130.0, "roll": 0.0, "gun": 0.0, "dodge": 0.0, "brk": Vector3.UP, "calm": 4.0}
	if ev.k == "school": foes[id].tame = TAU * j / 2.0

func _duel() -> void:
	var us := 0; var most := 0; var them := 0
	for id in ev.who:
		most = maxi(most, ev.who[id].pts)
		if G.s.members.has(id): us += ev.who[id].pts
		else: them += ev.who[id].pts
	var goal := DUEL_GOAL if not ev.team else DUEL_GOAL * maxi(1, foes.size())
	if (maxi(us, them) if ev.team else most) >= goal: ev.t = 0.0

func _where(id: String) -> Array: # place, speed and nose of anyone in the arena
	if foes.has(id): return [foes[id].pos, foes[id].dir * foes[id].v, foes[id].dir]
	var n: Vehicle = main.vehicles.get(ev.who[id].veh)
	if n == null: return []
	return [n.global_position, n.velocity if n.driven else n.tv, -n.global_basis.z]

func _pilot(id: String, r: Dictionary, dt: float) -> void:
	var p: Vector3 = r.pos
	if ev.st in ["go", "done"]:
		var turn: float = [0.3, 0.42, 0.58][ev.lv]
		var best := ""; var far := INF
		var want := Vector3(DUEL_AT.x - p.x, 0, DUEL_AT.y - p.z)
		r.gun -= dt; r.dodge -= dt; r.calm -= dt
		for x in ev.who:
			if x == id or ev.team and foes.has(x) or r.has("tame"): continue
			var o := _where(x)
			if o.is_empty(): continue
			var L: float = p.distance_to(o[0])
			if L < far: far = L; best = x
			if r.dodge <= -1.5 and L < 900.0 and o[2].angle_to(p - o[0]) < 0.3 and r.dir.dot(o[0] - p) < 0: # someone is right behind: break away
				r.dodge = [1.2, 2.2, 3.2][ev.lv]
				r.brk = (r.dir.cross(Vector3.UP).normalized() * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.UP * rng.randf_range(-0.4, 0.6)).normalized()
		var top := 135.0
		if best != "" and ev.st == "go":
			var o := _where(best)
			want = o[0] + o[1] * minf(far / 850.0, 2.0) - p
			top = clampf(o[1].length() + (far - 400.0) * 0.08, 95.0, 185.0)
			if far < 170.0: want += Vector3.UP * 240.0
			var an: float = r.dir.angle_to(o[0] - p)
			if an < 0.12 and far < 850.0 and r.gun <= 0 and r.calm <= 0:
				r.gun = 0.17
				main.send_shot(p + r.dir * 8.0, o[0] + Vector3(rng.randf_range(-6, 6), rng.randf_range(-5, 5), rng.randf_range(-6, 6)), "rifle")
				if rng.randf() < [0.1, 0.18, 0.28][ev.lv]: _hurt(best, id, 11.0)
		if r.has("tame"): top = 105.0; var rd := Vector2(p.x, p.z) - DUEL_AT; var go := rd.orthogonal().normalized() * 500.0 - rd.normalized() * (rd.length() - 1100.0); want = Vector3(go.x, (_ground(DUEL_AT) + 800.0 - p.y) * 0.4, go.y) # a gentle circle
		if r.dodge > 0: want = r.brk * 100.0 + r.dir * 30.0
		var out := Vector2(p.x, p.z).distance_to(DUEL_AT)
		if out > 4200.0: want = Vector3(DUEL_AT.x - p.x, 0, DUEL_AT.y - p.z)
		want = want.normalized(); want.y = clampf(want.y, -0.6, 0.65)
		var floor_y := -INF
		for ah in [0.0, 2.0, 4.5]: var q: Vector3 = p + r.dir * r.v * ah; floor_y = maxf(floor_y, _ground(Vector2(q.x, q.z)))
		if p.y + r.dir.y * r.v * 3.0 < floor_y + 260.0: want.y = maxf(want.y, 0.45); turn = 0.7
		if p.y > floor_y + 2400.0: want.y = minf(want.y, -0.1)
		want = want.normalized()
		var before: Vector3 = r.dir
		var ang: float = r.dir.angle_to(want)
		if ang > 3.1: r.dir = r.dir.rotated(Vector3.UP, turn * dt)
		elif ang > 0.0005: r.dir = r.dir.slerp(want, minf(1.0, turn * dt / ang)).normalized()
		r.v = move_toward(r.v, top, dt * 14.0)
		p += r.dir * r.v * dt; r.pos = p
		var rate := angle_difference(atan2(-before.x, -before.z), atan2(-r.dir.x, -r.dir.z)) / maxf(dt, 0.001)
		r.roll = lerpf(r.roll, clampf(rate * 5.0, -1.35, 1.35), minf(1.0, dt * 2.6))
	main._put_vehicle(id, p, Basis.from_euler(Vector3(asin(clampf(r.dir.y, -1, 1)) + 0.03, atan2(-r.dir.x, -r.dir.z), r.roll)).get_rotation_quaternion(), "Fighter jet", 0.0)

## Everything that hits a borrowed vehicle, or someone in one, ends up here. Returns true when the normal damage should not happen.
func takes(by: String, target: String, vid: String, dmg: float) -> bool:
	if ev.is_empty(): return false
	if target != "" and ev.who.has(target) and ev.st != "join": return true
	if vid == "" or not vid.begins_with("tr") and not G.s.vehicles.get(vid, {}).has("ev"): return false
	if ev.k == "school" and ev.st == "go" and by == "" and dmg >= 100.0:
		for id in ev.who: if ev.who[id].veh == vid and G.s.members.has(id) and ev.clock - ev.who[id].get("oops", -9.0) > 3.0:
			var sp = School.spot(ev.les, 0); ev.who[id].oops = ev.clock
			if sp[2] == 0.0 and ev.les != 4: sp = [sp[0] + Vector3(0, 500, 0), sp[1], 140.0]
			G.tell(id, "Oops! No harm done, that is what school is for. Have another go."); G.send_fx("fun_put", {"id": id, "pos": sp[0], "yaw": sp[1], "v": sp[2]})
		return true
	if not (ev.k == "duel" or ev.k == "school" and ev.les == 3) or ev.st != "go": return true
	for id in ev.who:
		if ev.who[id].veh != vid: continue
		if by == "" or by == id:
			if dmg >= 200.0: # flew into the ground
				ev.who[id].pts = maxi(0, ev.who[id].pts - 1); G.tell(id, "You crashed! That costs a point."); _again(id)
		elif ev.who.has(by) and not (ev.team and G.s.members.has(by) and G.s.members.has(id)): _hurt(id, by, dmg * 0.8)
		return true
	return true

## A missile went off next to it.
func struck(by: String, vid: String) -> void:
	for id in ev.get("who", {}): if ev.who[id].veh == vid and ev.who.has(by) and ev.st == "go": _hurt(id, by, 100.0); return

func _hurt(id: String, by: String, dmg: float) -> void:
	var w: Dictionary = ev.who[id]
	w.hp -= dmg
	if G.s.members.has(id): G.send_fx("hurt", {"id": id, "by": _where(by)[0]})
	if w.hp > 0: return
	ev.who[by].pts += 1
	G.send_fx("fun_splash", {"pos": _where(id)[0], "by": by, "who": id, "a": ev.who[by].nm, "b": w.nm})
	_again(id)

func _again(id: String) -> void:
	ev.who[id].hp = 100.0; tell_t = 0.0
	if foes.has(id): _air_foe(id, rng.randi() % 8); return
	var j := rng.randi() % 8; var sp := _spot(j, 0)
	G.send_fx("fun_put", {"id": id, "pos": sp[0], "yaw": sp[1], "v": 140.0})

# ------------------------------------------------------------ parties
func _mansion() -> Dictionary: return W.sites[15]
func _throw(q: Dictionary, free := false) -> void:
	if not party.is_empty(): G.tell(q.id, "The party is already going. Get over there!"); return
	if not free:
		if q.fac != 0 and q.rank < 5: G.tell(q.id, "Only the commander of Thunder's allies can book the mansion."); return
		if q.money < PARTY_COST: G.tell(q.id, "A party costs $%d." % PARTY_COST); return
		q.money -= PARTY_COST
	party = {"by": q.id, "left": PARTY_TIME, "cheer": 25.0}
	var l: Array = []
	for m in G.s.members.values():
		if not m.bot or not m.named or m.status != "ok" or m.fac != 0 and not G.allied(0, m.fac): continue
		var b: Dictionary = main.ai.bots.get(m.id, {})
		if b.is_empty() or b.veh != "" or b.tgt != "" or b.has("op") or b.has("ride") or b.has("chute") or b.raid or m.has("sq") or m.has("squad") or m.has("post") or not m.job.is_empty(): continue
		if m.fac == 0 or l.filter(func(x): return G.s.members[x].fac != 0).size() < 6: l.append(m.id)
	l.sort_custom(func(a, b): return G.s.members[a].rank > G.s.members[b].rank)
	var s := _mansion()
	for i in mini(l.size(), 26):
		var b: Dictionary = main.ai.bots[l[i]]
		b.party = i; b.pt = 0.0; b.talk = 0.0; b.goal = ""; b.path = PackedVector2Array(); b.i = 0
		var c := Vector2((37.0 if i % 2 == 0 else -37.0), -26.0 + (i % 3) * 2.0) # in through the back garden, a few at a time
		b.come = 1.0 + i * 0.9; b.gate = s.c + c
	G.say("%s is throwing a party at the mansion!%s" % [D.full_name(q), "" if free else " Press J to go."], 0)
	G.send_fx("party", {"left": party.left})
	G.dirty = true

func _party(dt: float) -> void:
	if party.is_empty():
		var host: Dictionary = G.s.members.host # every third evening there is one anyway
		if G.s.auto and G.s.day % 3 == 0 and G.s.day != last_party and G.s.hour >= 19.0 and G.s.hour < 20.0:
			last_party = G.s.day
			for m in G.s.members.values(): if m.bot and m.fac == 0 and m.rank == 4: _throw(m, true); return
			_throw(host, true)
		return
	party.left -= dt; party.cheer -= dt
	if party.cheer <= 0:
		party.cheer = rng.randf_range(16, 28)
		var l: Array = main.ai.bots.values().filter(func(b): return b.has("party") and b.come <= -999.0)
		if l.size() > 0: G.send_fx("shout", {"id": l[rng.randi() % l.size()].id, "t": ["Turn it up!", "Who made this cake?", "Best night all week!", "Come and dance!", "To Thunder!", "Nobody tell the enemy we're all here.", "I love this song!", "Is that a new hat?"][rng.randi() % 8]})
	party.tell = party.get("tell", 0.0) - dt
	if party.tell <= 0: party.tell = 3.0; G.send_fx("party", {"left": party.left})
	if party.left > 0: return
	for b in main.ai.bots.values(): if b.has("party"): b.erase("party"); b.goal = ""; b.t = 3.0; b.anim = 0; b.path = PackedVector2Array(); b.i = 0
	for q in main.ai.players(): if q.pos.distance_to(W.at(_mansion().c + FLOOR)) < 45: q.rest = minf(100.0, q.rest + 20.0); G.tell(q.id, "The party winds down. You feel great.")
	for f in range(1, 5): if G.allied(0, f): G._rel(0, f, 3)
	party = {}
	G.send_fx("party", {"left": 0.0}); G.dirty = true

## What a guest does. Called for every guest while the party lasts.
func guest(b: Dictionary, dt: float) -> void:
	var s := _mansion(); var y: float = s.h + 0.12
	if b.come > -999.0:
		b.come -= dt
		if b.come > 0: return
		b.come = -1000.0; b.pos = Vector3(b.gate.x, y, b.gate.y); b.flat = s.h; b.spot = b.gate; b.pt = 0.0
	if b.talk > 0: main.ai._chat(b, dt); return
	b.pt -= dt
	if b.pt <= 0: # what next: dance, chat or have something to eat
		var i: int = b.party
		b.pt = rng.randf_range(25, 60); b.dance = (i + int(party.left / 45.0)) % 3 != 0
		if b.dance: b.spot = s.c + FLOOR + Vector2(-3.9 + (i % 5) * 1.95, -2.6 + (i / 5) % 4 * 1.75) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)); b.face = FLOOR + Vector2(0, -9.0)
		else:
			var g := i / 2 # stand about in pairs, facing each other
			var c := Vector2(7.6 + (g % 3) * 2.6, -18.6 - (g / 3 % 3) * 3.0) if g % 2 == 0 else Vector2(-7.4 - (g % 3) * 2.6, -26.0 + (g / 3 % 3) * 2.6)
			if c.x < 0 and c.x < -14.0: c.x = -13.0
			var sd := 0.62 if i % 2 == 0 else -0.62
			b.spot = s.c + c + Vector2(sd, 0); b.face = c - Vector2(sd, 0)
	var p := Vector2(b.pos.x, b.pos.z)
	var to: Vector2 = b.spot - p
	if to.length() > 0.15:
		p += to.normalized() * minf(1.7 * dt, to.length()); b.yaw = atan2(-to.x, -to.y); b.anim = Person.WALK
	else:
		var f: Vector2 = s.c + b.face - p
		b.yaw = atan2(-f.x, -f.y); b.anim = Person.DANCE if b.dance else (Person.TALK if (b.party + int(party.left / 5.0)) % 2 == 0 else Person.CHEER)
	b.pos = Vector3(p.x, y, p.y)

# ------------------------------------------------------------ everyone: what the host tells us, and what we draw
func fx(k: String, d: Dictionary) -> void:
	match k:
		"fun":
			if not G.is_host:
				var was: String = ev.get("st", "")
				var t: float = ev.get("t", 0.0)
				ev = d.ev
				if not ev.is_empty() and ev.st == was and absf(ev.t - t) < 0.6: ev.t = t # smooth between messages
		"fun_put":
			var p = main.player
			if d.id != G.me or p.veh == null: return
			_put(p.veh, d.pos, d.yaw, d.v)
			if d.v > 0: main.hud.note("Back in the air. Go again!")
		"fun_splash":
			main._boom(d.pos, 4.0)
			if d.by == G.me: main.hud.note("Splash! You got %s." % d.b); main._play_ui("fanfare")
			elif d.who == G.me: main.hud.note("%s got you." % d.a)
			elif mine(): main.hud.note("%s got %s." % [d.a, d.b])
		"party":
			if not G.is_host: party = {} if d.left <= 0 else {"left": d.left, "by": party.get("by", "")}

func _put(v: Vehicle, pos: Vector3, yw: float, sp: float) -> void:
	v.global_position = pos; v.basis = Basis(Vector3.UP, yw); v.t_pos = pos; v.t_rot = v.quaternion; v.velocity = Vector3.ZERO; v.crash = 0.0
	v.speed = 0.0; v.throttle = 0.0; v.slide = 0.0; v.yr = 0.0
	if v.kind == "jet" and sp > 1.0:
		v.air = {"v": -v.basis.z * sp, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "landed": 0.0}
		v.throttle = 0.8; v.on_ground = false; main.atc.state = "away"
	var p = main.player
	p.aim_d = Vector2(yw, 0); p.aim_idle = 9.0; p.lead = Vector2.ZERO; p.chase_yaw = yw; combo = 0.0; last_drift = 0.0

func _process(dt: float) -> void:
	if not main.in_world or main.player == null: return
	if not ev.is_empty() and not G.is_host: ev.t -= dt; if ev.st == "go": ev.clock += dt
	_me(dt)
	_gates()
	_stage(dt)

func _me(dt: float) -> void:
	var p = main.player
	if p.veh or Input.get_vector("left", "right", "fwd", "back").length() > 0.2 or not p.is_on_floor(): dancing = false
	if not lesson() or ev.st == "done": school.ended()
	if not mine(): beep = 99; return
	var w: Dictionary = ev.who[G.me]
	var in_it: bool = p.veh != null and p.veh.vid == w.veh
	if ev.st == "load":
		asked -= dt
		if in_it and p.placed and not w.ready and asked <= 0:
			asked = 0.5; G.act("fun_ready")
			if ev.k == "duel": p.ars.load = {"Cannon": 9999}; p.ars.sel = 0
	if ev.st in ["load", "count"] and in_it and p.veh.kind == "jet": var v: Dictionary = G.s.vehicles.get(w.veh, {}); if not v.is_empty() and not (lesson() and ev.les == 0): _put(p.veh, v.home, v.hyaw, 140.0)
	if ev.st == "count":
		var n := ceili(ev.t)
		if n != beep and n <= 3: beep = n; main._play_ui("beep")
	if ev.st == "go" and beep != 0 and lesson() and ev.les == 0 and in_it: main.atc.veh = p.veh; main.atc.fac = 5; main.atc.state = "lineup"
	if ev.st == "go" and beep != 0:
		beep = 0; main._play_ui("beepgo"); combo = 0.0; last_drift = p.veh.drift if p.veh else 0.0
	if not on() or not in_it: return
	if ev.k == "school":
		if ev.les == 3 and p.ars.load.get("Missiles", 1) <= 0: p.ars.refill()
		if w.time <= 0: school.tick(dt)
		return
	if ev.k == "drift":
		var c: Vector2 = W.sites[DRIFT_SITE].c
		var here: bool = Vector2(p.global_position.x, p.global_position.z).distance_to(c) < 110.0
		if p.veh.drift < last_drift: # the slide is over: it counts, unless it ended in a wall
			if last_drift >= 50.0 and here: G.act("fun_drift", {"n": int(last_drift)}); main.hud.note("+%d" % int(last_drift) + ("   Huge!" if last_drift > 600 else "   Lovely!" if last_drift > 250 else ""))
		last_drift = p.veh.drift
		if ev.t < 0.35 and last_drift >= 50.0 and here: G.act("fun_drift", {"n": int(last_drift)}); p.veh.drift = 0.0; last_drift = 0.0
	if p.veh.kind != "jet":
		still = still + dt if absf(p.veh.speed) < 1.0 and ev.clock > 5.0 else 0.0
		if still > 5.0: still = -20.0; main.hud.note("Stuck? Press J and choose Put me back on the road.")

## Coloured posts either side of the road at the next two checkpoints, and a banner over the start.
func _gates() -> void:
	var key := "" 
	if racing() and ev.st != "join": key = "%d_%d" % [ev.tr, ev.who[G.me].cp]
	if key == shown: return
	shown = key
	for n in posts: n.queue_free()
	posts.clear()
	if key == "": if main.gps_event: main.gps = Vector2.INF; main.gps_event = false
	if key == "": return
	var T := track(ev.tr); var all := gates(T); var cp: int = ev.who[G.me].cp
	if cp >= all: main.gps = Vector2.INF; main.gps_event = false; return
	for j in 3:
		if cp + j >= all: break
		_arch(gate(T, cp + j), Color("ffd23c") if j == 0 else Color(1, 0.82, 0.24, 0.3), cp + j == all - 1)
	if cp == 0: _arch(at(T, 0.0), Color("ffffff"), true)
	main.gps = gate(T, cp)[0]; main.gps_path = PackedVector2Array(); main.gps_event = true
	var g := gate(T, cp)
	for j in 22: main.gps_path.append(at(T, (cp + 1) * T.L / T.n - (21 - j) * T.L / T.n / 21.0)[0])
	if g.is_empty(): return
	if cp > 0: main._play_ui("beep")

func _arch(g: Array, c: Color, big: bool) -> void:
	var n := Node3D.new(); add_child(n); posts.append(n)
	var side := Vector2(-g[1].y, g[1].x)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = c
	if c.a < 1.0: mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var hs := []
	for s in [-1.0, 1.0]:
		var p: Vector3 = W.at(g[0] + side * 7.5 * s)
		var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.16; cy.bottom_radius = 0.22; cy.height = 6.0; cy.radial_segments = 8; cy.material = mt; m.mesh = cy; n.add_child(m); m.global_position = p + Vector3(0, 3.0, 0); hs.append(p)
	var b := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(15.2, 1.4 if big else 0.3, 0.14); b.mesh = bx
	var bm := mt
	if big: bm = StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_texture = _chequer(); bm.uv1_scale = Vector3(18, 2, 1); bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bx.material = bm; n.add_child(b)
	b.global_transform = Transform3D(Basis(Vector3.UP, atan2(-g[1].x, -g[1].y)), (hs[0] + hs[1]) / 2.0 + Vector3(0, 6.2, 0))

static var chq: ImageTexture
static func _chequer() -> ImageTexture:
	if chq: return chq
	var i := Image.create(2, 2, false, Image.FORMAT_RGB8)
	i.set_pixel(0, 0, Color.WHITE); i.set_pixel(1, 1, Color.WHITE); i.set_pixel(1, 0, Color("15171a")); i.set_pixel(0, 1, Color("15171a"))
	chq = ImageTexture.create_from_image(i)
	return chq

# ------------------------------------------------------------ the party itself
func _stage(dt: float) -> void:
	var go: bool = not party.is_empty() and party.left > 0
	if go and stage == null: _build()
	if not go:
		if stage: stage.queue_free(); stage = null; tiles = null; tune = null; beams.clear()
		return
	if not G.is_host: party.left -= dt
	if tune and tune.stream == null and tune_job >= 0 and WorkerThreadPool.is_task_completed(tune_job):
		WorkerThreadPool.wait_for_task_completion(tune_job); tune_job = -1
		tune.stream = Sfx.get_sound("party"); tune.play()
	if stage.global_position.distance_squared_to(main.player.global_position) > 90000: return
	var t := Time.get_ticks_msec() / 1000.0
	for i in beams.size(): beams[i].position = Vector3(sin(t * (0.7 + i * 0.2) + i * 2.1) * 4.0, 3.6, cos(t * (0.6 + i * 0.15) + i * 1.4) * 3.0); beams[i].light_color = Color.from_hsv(fposmod(t * 0.11 + i / 3.0, 1.0), 0.75, 1.0)
	tile_t -= dt
	if tile_t > 0: return
	tile_t = 0.5
	for i in tiles.multimesh.instance_count: tiles.multimesh.set_instance_color(i, Color.from_hsv(fposmod(i * 0.381 + int(t * 2.0) * 0.17, 1.0), 0.72, 0.95 if (i + int(t * 2.0)) % 3 != 0 else 0.35))

func _build() -> void:
	var s := _mansion()
	stage = Node3D.new(); add_child(stage); stage.global_position = Vector3(s.c.x + FLOOR.x, s.h, s.c.y + FLOOR.y)
	var k := Kit.new()
	k.box(Vector3(0, 0.03, 0), Vector3(10.4, 0.06, 8.4), Color("22262b"), false)
	# the DJ's desk, speakers and a banner
	k.box(Vector3(0, 0.55, -5.6), Vector3(3.4, 1.1, 0.9), Color("20242a"), false); k.box(Vector3(0, 0.6, -5.13), Vector3(3.2, 0.7, 0.05), Color("d9a520"), false)
	for x in [-0.8, 0.8]: k.cyl(Vector3(x, 1.13, -5.6), 0.32, 0.05, Color("101215"), Vector3.UP, 16); k.cyl(Vector3(x, 1.165, -5.6), 0.09, 0.02, Color("d8492f"), Vector3.UP, 10)
	k.box(Vector3(0, 1.17, -5.6), Vector3(0.6, 0.12, 0.5), Color("3a4047"), false)
	for x in [-3.4, 3.4]:
		k.box(Vector3(x, 1.1, -5.7), Vector3(1.1, 2.2, 0.9), Color("17191c"), false)
		for y in [0.6, 1.55]: k.cyl(Vector3(x, y, -5.24), 0.36, 0.06, Color("34393f"), Vector3.BACK, 16); k.cyl(Vector3(x, y, -5.2), 0.13, 0.05, Color("8b9298"), Vector3.BACK, 12)
	# food and a cake
	var tx := 6.9
	for z in [1.0, 3.4]: k.box(Vector3(tx, 0.74, z), Vector3(1.0, 0.08, 2.3), Color("f0ece0"), false); k.box(Vector3(tx, 0.5, z), Vector3(0.94, 0.45, 2.24), Color("e8e2d2"), false)
	for x in [-0.4, 0.4]: for z in [0.0, 2.1, 2.4, 4.4]: k.box(Vector3(tx + x, 0.36, z), Vector3(0.07, 0.72, 0.07), Color("6b4a30"), false)
	for a in [[0.40, 0.16, "f7f1e6", 0.0], [0.29, 0.14, "f2b8c6", 0.15], [0.18, 0.12, "f7f1e6", 0.28]]: k.cyl(Vector3(tx, 0.78 + a[1] / 2 + a[3], 2.2), a[0], a[1], Color(a[2]), Vector3.UP, 18)
	for i in 6: var an := TAU * i / 6; k.cyl(Vector3(tx + cos(an) * 0.13, 1.23, 2.2 + sin(an) * 0.13), 0.012, 0.1, Color("5fb7e8"), Vector3.UP, 5); k.box(Vector3(tx + cos(an) * 0.13, 1.3, 2.2 + sin(an) * 0.13), Vector3(0.02, 0.04, 0.02), Color("ffce4a"), false)
	for i in 10: k.cyl(Vector3(tx - 0.3 + (i % 3) * 0.22, 0.85, 0.2 + i * 0.13), 0.04, 0.13, [Color("d8492f"), Color("e9b03a"), Color("4a9a5a")][i % 3], Vector3.UP, 8)
	for i in 3: k.cyl(Vector3(tx, 0.79, 3.0 + i * 0.55), 0.2, 0.03, Color("ffffff"), Vector3.UP, 14); for j in 4: k.box(Vector3(tx - 0.08 + (j % 2) * 0.16, 0.84, 2.92 + i * 0.55 + (j / 2) * 0.16), Vector3(0.1, 0.07, 0.1), [Color("c98f4e"), Color("b5533a"), Color("e3c46a")][i], false)
	# poles with strings of lights between them, and balloons
	var ps := [Vector3(-6.2, 0, -4.6), Vector3(6.2, 0, -4.6), Vector3(6.2, 0, 4.9), Vector3(-6.2, 0, 4.9)]
	var glow := Kit.new()
	for i in 4:
		k.cyl(ps[i] + Vector3(0, 2.1, 0), 0.05, 4.2, Color("4a4f55"), Vector3.UP, 8)
		for e in [[ps[i], ps[(i + 1) % 4]], [ps[i], Vector3(0, 0.9, 0)]]:
			for j in range(1, 14):
				var u := j / 14.0; var q: Vector3 = e[0].lerp(e[1], u) + Vector3(0, 4.1 - sin(u * PI) * 0.7, 0)
				glow.box(q, Vector3(0.11, 0.15, 0.11), [Color("ffe2a0"), Color("ff8f6b"), Color("8fd4ff"), Color("b7f08f")][j % 4], false)
		for j in 3:
			var b: Vector3 = ps[i] + Vector3(-0.35 + j * 0.35, 1.75 + (j % 2) * 0.3, 0.15)
			k.cyl(b, 0.2, 0.3, [Color("d8492f"), Color("e9b03a"), Color("3f7fd0"), Color("4a9a5a")][(i + j) % 4], Vector3.UP, 12, 0.12); k.cyl(b + Vector3(0, 0.2, 0), 0.12, 0.1, [Color("d8492f"), Color("e9b03a"), Color("3f7fd0"), Color("4a9a5a")][(i + j) % 4], Vector3.UP, 12, 0.03)
			k.cyl(b.lerp(ps[i] + Vector3(0, 0.9, 0), 0.5), 0.006, 0.9, Color("d8d4c6"), Vector3.UP, 3)
	var m := MeshInstance3D.new(); m.mesh = k.mesh(); stage.add_child(m)
	var gm := MeshInstance3D.new(); gm.mesh = glow.mesh(); var gt := StandardMaterial3D.new(); gt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gt.vertex_color_use_as_albedo = true; gt.vertex_color_is_srgb = true; gm.material_override = gt; stage.add_child(gm)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	var bx := BoxMesh.new(); bx.size = Vector3(0.94, 0.03, 0.94); var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tm.vertex_color_use_as_albedo = true; bx.material = tm; mm.mesh = bx; mm.instance_count = 80
	for i in 80: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(-4.5 + i % 10, 0.075, -3.5 + i / 10))); mm.set_instance_color(i, Color.WHITE)
	tiles = MultiMeshInstance3D.new(); tiles.multimesh = mm; stage.add_child(tiles)
	for i in 3: var l := OmniLight3D.new(); l.omni_range = 13.0; l.light_energy = 3.2; stage.add_child(l); beams.append(l)
	for x in [-7.5, 7.5]: var l := OmniLight3D.new(); l.omni_range = 13.0; l.light_energy = 1.8; l.light_color = Color("ffdca8"); l.position = Vector3(x, 4.2, 1.5); stage.add_child(l)
	var lb := Label3D.new(); lb.text = "PARTY AT BRAMBLESTAR'S"; lb.font_size = 96; lb.pixel_size = 0.0075; lb.outline_size = 22; lb.modulate = Color("ffd76a"); lb.position = Vector3(0, 3.1, -5.6); stage.add_child(lb)
	tune = AudioStreamPlayer3D.new(); tune.bus = "Music"; tune.unit_size = 14.0; tune.max_distance = 160.0; tune.volume_db = -4.0; tune.position = Vector3(0, 1.5, -5.4); stage.add_child(tune)
	if tune_job < 0: tune_job = WorkerThreadPool.add_task(func(): Sfx.get_sound("party"))

## What E does at a party.
func use() -> Dictionary:
	if stage == null: return {}
	var d: Vector3 = main.player.global_position - stage.global_position
	if absf(d.y) > 3.0: return {}
	if absf(d.x - 6.9) < 2.0 and d.z > -1.0 and d.z < 5.6: return {"key": "cake", "t": "Have some cake", "run": func(): G.act("fun_cake")}
	if absf(d.x) < 5.4 and absf(d.z) < 4.6: return {"key": "dance", "t": "Stop dancing" if dancing else "Dance", "run": func(): dancing = not dancing; main.player.velocity = Vector3.ZERO}
	return {}

# ------------------------------------------------------------ on the screen
func draw(o: Control, f: Font, S: Vector2) -> void:
	if ev.is_empty(): return
	var C := S / 2; var white := Color.WHITE; var gold := Color("d9a520")
	if not mine():
		if ev.st == "join": o._out(f, Vector2(C.x - 300, 60), "%s starts soon. Press J to join" % title(), HORIZONTAL_ALIGNMENT_CENTER, 600, 20, gold)
		return
	var w: Dictionary = ev.who[G.me]
	var p = main.player
	match ev.st:
		"join": o._out(f, Vector2(C.x - 300, C.y - 120), "%s starts in %d" % [title(), maxi(0, ceili(ev.t))], HORIZONTAL_ALIGNMENT_CENTER, 600, 30, gold)
		"load": o._out(f, Vector2(C.x - 300, C.y - 120), "Getting everyone ready...", HORIZONTAL_ALIGNMENT_CENTER, 600, 30, white)
		"count":
			o._out(f, Vector2(C.x - 300, C.y - 60), str(clampi(ceili(ev.t), 1, 3)) if ev.t <= 3 else "Ready", HORIZONTAL_ALIGNMENT_CENTER, 600, 110, gold)
			o._out(f, Vector2(C.x - 400, C.y - 190), {"race": "Drive through the yellow gates", "drift": "Hold Space in the bends. Longer slides score more", "duel": "Put the red dot in the middle and shoot", "school": "Follow the green writing. Take your time"}[ev.k], HORIZONTAL_ALIGNMENT_CENTER, 800, 24, white)
		"go": if ev.clock < 1.2: o._out(f, Vector2(C.x - 300, C.y - 60), "GO!", HORIZONTAL_ALIGNMENT_CENTER, 600, 120, Color("6fe08a"))
	if ev.st in ["join", "load"]: return
	var l := table()
	if ev.k == "school":
		if ev.st == "done" or w.time > 0:
			o._out(f, Vector2(C.x - 400, C.y - 150), "Lesson passed!" if w.time > 0 else "Out of time", HORIZONTAL_ALIGNMENT_CENTER, 800, 54, gold)
			if w.get("prize", 0) > 0: o._out(f, Vector2(C.x - 400, C.y - 100), "You earned $%d" % w.prize, HORIZONTAL_ALIGNMENT_CENTER, 800, 24, Color("6fe08a"))
			return
		var tx: String = school.say(); var N: int = School.LESSONS[ev.les].steps.size()
		if tx == "": return
		var wd := maxf(f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, 320.0) + 48.0
		o.draw_style_box(main.hud._sb(Color(Hud.INK, 0.85), 12), Rect2(C.x - wd / 2, 84, wd, 74))
		o.draw_string(f, Vector2(C.x - wd / 2, 108), "%s   step %d of %d" % [School.LESSONS[ev.les].name, mini(school.step + 1, N), N], HORIZONTAL_ALIGNMENT_CENTER, wd, 15, Color("6fe08a"))
		o.draw_string(f, Vector2(C.x - wd / 2, 140), tx, HORIZONTAL_ALIGNMENT_CENTER, wd, 22, white)
		if school.mark != Vector3.INF and p.veh: _point(o, f, S, school.mark, Color("5fe08a"))
		if ev.les != 3: return
	elif ev.st == "done":
		o.draw_style_box(main.hud._sb(Color(Hud.INK, 0.9), 14), Rect2(C.x - 300, C.y - 210, 600, 130 + l.size() * 34))
		var won: bool = ev.get("won", l[0] == G.me)
		o._out(f, Vector2(C.x - 280, C.y - 165), ("You won!" if won else "%s wins" % (ev.who[l[0]].nm if not ev.has("won") else "The other side")), HORIZONTAL_ALIGNMENT_CENTER, 560, 36, gold)
		for i in l.size(): _line(o, f, C + Vector2(-260, -120 + i * 34), 520, i, l[i], 21)
		o._out(f, Vector2(C.x - 280, C.y - 105 + l.size() * 34), "Prize $%d%s" % [w.get("prize", 0), "    New record!" if w.has("rec") else ""], HORIZONTAL_ALIGNMENT_CENTER, 560, 22, Color("6fe08a"))
		return
	# standings on the left
	if ev.k != "school": o.draw_style_box(main.hud._sb(Color(Hud.INK, 0.74), 10), Rect2(16, 130, 292, 46 + l.size() * 25))
	var top: String = clock(ev.clock) if ev.k == "race" else clock(maxf(0, ev.t))
	if ev.k != "school": o.draw_string(f, Vector2(30, 156), title(), HORIZONTAL_ALIGNMENT_LEFT, 180, 17, gold); o.draw_string(f, Vector2(200, 156), top, HORIZONTAL_ALIGNMENT_RIGHT, 94, 17)
	if ev.k != "school": for i in l.size(): _line(o, f, Vector2(30, 184 + i * 25), 264, i, l[i], 16)
	if ev.k == "race":
		var T := track(ev.tr); var n := gates(T)
		var t: String = "Finished!" if w.time > 0 else "%s   %s" % [["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"][mini(l.find(G.me), 7)], "Lap %d of %d" % [mini(w.cp / T.n + 1, T.laps), T.laps] if T.laps > 1 else "%d%%" % int(100.0 * w.cp / n)]
		o._out(f, Vector2(C.x - 300, 96), t, HORIZONTAL_ALIGNMENT_CENTER, 600, 34, white)
		if w.time <= 0 and p.veh: # which way the next gate is, when it is not in front of you
			var g := gate(T, w.cp); var to: Vector2 = g[0] - Vector2(p.global_position.x, p.global_position.z)
			var ang := angle_difference(p.veh._yaw(), atan2(-to.x, -to.y))
			if absf(ang) > 0.9: o._out(f, Vector2(C.x - 300, 134), "Next gate is %s" % ("behind you" if absf(ang) > 2.3 else ("on your left" if ang > 0 else "on your right")), HORIZONTAL_ALIGNMENT_CENTER, 600, 20, Color("ff9a6b"))
	elif ev.k == "drift":
		o._out(f, Vector2(C.x - 300, 96), "%d points" % w.pts, HORIZONTAL_ALIGNMENT_CENTER, 600, 34, white)
		if Vector2(p.global_position.x, p.global_position.z).distance_to(W.sites[DRIFT_SITE].c) >= 110.0: o._out(f, Vector2(C.x - 300, 134), "Go back to the drift park. Slides out here do not count", HORIZONTAL_ALIGNMENT_CENTER, 600, 20, Color("ff9a6b"))
	elif p.veh:
		if ev.k == "duel": o._out(f, Vector2(C.x - 300, 96), "%d hits     Plane %d%%" % [w.pts, int(maxf(0, w.hp))], HORIZONTAL_ALIGNMENT_CENTER, 600, 28, white)
		for id in ev.who:
			var x: Dictionary = ev.who[id]
			if id == G.me or not main.vehicles.has(x.veh): continue
			var q: Vector3 = main.vehicles[x.veh].global_position; var c := Color("ff5a40") if foe(x.veh) else Color("7dff9a")
			var far: float = q.distance_to(p.global_position)
			var behind: bool = p.cam.is_position_behind(q)
			var s: Vector2 = p.cam.unproject_position(q)
			if not behind and Rect2(Vector2.ZERO, S).has_point(s):
				o.draw_rect(Rect2(s - Vector2(14, 14), Vector2(28, 28)), c, false, 2); o._out(f, s + Vector2(-90, 32), "%s  %.1f km" % [x.nm, far / 1000.0], HORIZONTAL_ALIGNMENT_CENTER, 180, 14, c)
				o.draw_rect(Rect2(s + Vector2(-20, -24), Vector2(40 * clampf(x.hp / 100.0, 0, 1), 4)), c)
			elif foe(x.veh): _point(o, f, S, q, c)

## An arrow at the edge of the screen towards something out of view, or how far it is when it is in view.
func _point(o: Control, f: Font, S: Vector2, q: Vector3, c: Color) -> void:
				var C := S / 2; var p = main.player
				if not p.cam.is_position_behind(q):
					var at_: Vector2 = p.cam.unproject_position(q)
					if Rect2(Vector2.ZERO, S).has_point(at_): if ev.k == "school" and q == school.mark:
						o.draw_arc(at_, clampf(school.big / maxf(q.distance_to(p.global_position), 1.0) * S.y * 0.7, 20.0, S.y), 0, TAU, 40, c, 4.0, true); o._out(f, at_ + Vector2(-60, -30), "%d m" % int(q.distance_to(p.global_position)), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, c)
					if Rect2(Vector2.ZERO, S).has_point(at_): return
				var lc: Vector3 = p.cam.global_transform.affine_inverse() * q
				var dr := Vector2(lc.x, -lc.y).normalized(); if dr == Vector2.ZERO: dr = Vector2.DOWN
				var e := C + dr * minf(S.y * 0.36, 320.0); var sd := dr.orthogonal() * 9.0
				o.draw_colored_polygon(PackedVector2Array([e + dr * 22.0, e + sd, e - sd]), c)

func _line(o: Control, f: Font, at_: Vector2, wide: float, i: int, id: String, sz: int) -> void:
	var x: Dictionary = ev.who[id]
	var c := Color("ffd76a") if id == G.me else (Color("8fd4ff") if G.s.members.has(id) else Color("d8dde0"))
	o.draw_string(f, at_, "%d  %s" % [i + 1, x.nm], HORIZONTAL_ALIGNMENT_LEFT, wide - 90, sz, c)
	var t := str(int(x.pts))
	if ev.k == "race":
		if x.time > 0: t = clock(x.time)
		elif ev.st == "done": t = "Not finished"
		else: var d: float = x.s - ev.who[G.me].s; t = "" if id == G.me else "%+d m" % int(d)
	o.draw_string(f, at_, t, HORIZONTAL_ALIGNMENT_RIGHT, wide, sz, c)

static func clock(t: float) -> String: return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]
