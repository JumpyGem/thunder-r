class_name Tactics
extends RefCounted
## How soldiers fight. Everyone near each other forms a team that shares what it has seen. Teams take cover, pin the enemy
## down with one half while the other half works round the side, throw grenades at people who sit still, patch themselves up,
## call for help and pull back when it goes badly. Also the squads that follow a player and their orders. Host only.

const LOW := ["sandbags", "crates", "barrels", "hedge", "planter", "tyres", "genset", "pallets"]
const TALL := ["containers", "fuel", "substation", "trailers", "bunker", "supply", "monument", "tower"]
const SKIP := ["range", "yard", "silo"]
const CELL := 16.0
const RUN := 4.9

## What each gun is for: how close its owner likes to be, rounds per burst, pause between bursts, how accurate, how hard it hits, how much it pins people down.
const ARM := {
	"M249": {"near": 1.3, "burst": [6, 12], "gap": [0.5, 1.0], "p": 0.7, "dmg": 1.0, "pin": 0.24, "mag": 100, "job": -1},
	"M24": {"near": 1.9, "burst": [1, 1], "gap": [1.8, 2.8], "p": 2.6, "dmg": 2.6, "pin": 0.3, "mag": 5, "job": -1},
	"M1014": {"near": 0.45, "burst": [1, 1], "gap": [0.6, 1.0], "p": 1.8, "dmg": 2.2, "pin": 0.2, "mag": 7, "job": 1},
	"P90": {"near": 0.6, "burst": [4, 8], "gap": [0.4, 0.8], "p": 0.9, "dmg": 0.8, "pin": 0.12, "mag": 50, "job": 1},
	"MP5": {"near": 0.65, "burst": [3, 6], "gap": [0.4, 0.9], "p": 0.95, "dmg": 0.8, "pin": 0.12, "mag": 30, "job": 1},
}
const RIFLE := {"near": 1.0, "burst": [2, 5], "gap": [0.45, 1.1], "p": 1.0, "dmg": 1.0, "pin": 0.13, "mag": 30, "job": 0}

var ai: Node
var main: Node
var rng := RandomNumberGenerator.new()
var teams := {}
var n := 0
var grid := {}        # cell -> obstacles
var done := {}        # sites and woods already in the grid
var budget := 0
var count := 0
var lock := Mutex.new()
var grown := []       # patches of wood that have just been worked out
var jobs := []
var quiet := {}       # who is firing with a silencer
var orders := {}      # player id -> {"mode", "at", "look"}
var clock := 0.0

func start() -> void:
	rng.randomize()
	for q in G.s.members.values(): q.erase("sq")
	for s in W.sites: _site(s)

# ------------------------------------------------------------ what can be hidden behind
func _add(c: Vector2, hx: float, hz: float, rot: float, tall: bool, kind := "", exit := PackedVector2Array()) -> void:
	var o := {"c": c, "hx": hx, "hz": hz, "rot": rot, "tall": tall, "k": kind, "n": count, "exit": exit}
	count += 1
	var r := Vector2(hx, hz).length() if hx > 1.0 or hz > 1.0 else maxf(hx, hz)
	for x in range(floori((c.x - r) / CELL), floori((c.x + r) / CELL) + 1):
		for y in range(floori((c.y - r) / CELL), floori((c.y + r) / CELL) + 1):
			var k := Vector2i(x, y)
			if not grid.has(k): grid[k] = []
			grid[k].append(o)

func _site(s: Dictionary) -> void:
	done[s.idx] = true
	for b in s.buildings:
		if b.type in SKIP: continue
		var z: Array = Buildings.SIZE[b.type]
		_add(s.c + b.lp, z[0] / 2.0, z[1] / 2.0, b.rot, true, "house", PackedVector2Array([s.c + b.door, s.c + b.front]))
	for o in s.get("props", []):
		if not (o.k in LOW or o.k in TALL): continue
		var z: Array = BaseKit.F[o.k]
		_add(s.c + o.lp, z[0] / 2.0, z[1] / 2.0, o.rot, o.k in TALL, o.k)

## Trees stand in the same places the ground builder puts them. One patch of wood at a time.
func _woods(p: Vector2) -> void:
	var L := Terrain.LEAF
	for x in [-60.0, 60.0]:
		for y in [-60.0, 60.0]:
			var o := Vector2(floorf((p.x + x) / L), floorf((p.y + y) / L)) * L
			if done.has(o): continue
			done[o] = true
			jobs.append(WorkerThreadPool.add_task(func(): var l: Array = main.terrain._scatter(o, L); lock.lock(); grown.append([o, l]); lock.unlock()))
			return

func stop() -> void:
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	jobs.clear()

## Trees worked out in the background join the grid here.
func _plant() -> void:
	if not jobs.is_empty() and WorkerThreadPool.is_task_completed(jobs[0]): WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	lock.lock()
	var g: Array = grown.pop_back() if not grown.is_empty() else []
	lock.unlock()
	if g.is_empty(): return
	for t in Terrain.HARD:
		for f in g[1][t]: var r: float = f.basis.x.length() * (0.8 if t in [3, 6] else (0.14 if t == 9 else 0.3)); _add(g[0] + Vector2(f.origin.x, f.origin.z), r, r, 0, false, "tree" if t != 3 else "rock")

func learn(p: Vector2) -> void:
	for s in W.sites: if not done.has(s.idx) and p.distance_to(s.c) < s.half.length() + 220: _site(s)
	_woods(p)

func _around(p: Vector2, r: float) -> Array:
	var seen := {}
	var out := []
	for x in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
		for y in range(floori((p.y - r) / CELL), floori((p.y + r) / CELL) + 1):
			for o in grid.get(Vector2i(x, y), []):
				if not seen.has(o.n) and o.c.distance_to(p) < r + maxf(o.hx, o.hz): seen[o.n] = true; out.append(o)
	return out

## How far along a to b (0 to 1) the line enters this box, or INF when it misses or starts inside.
func _hit(o: Dictionary, a: Vector2, b: Vector2, grow := 0.0) -> float:
	var la: Vector2 = (a - o.c).rotated(o.rot)
	var d: Vector2 = (b - o.c).rotated(o.rot) - la
	var h := Vector2(o.hx + grow, o.hz + grow)
	if absf(la.x) < h.x and absf(la.y) < h.y: return INF
	var t0 := 0.0; var t1 := 1.0
	for i in 2:
		if absf(d[i]) < 0.00001:
			if absf(la[i]) > h[i]: return INF
			continue
		var u: float = (-h[i] - la[i]) / d[i]; var v: float = (h[i] - la[i]) / d[i]
		t0 = maxf(t0, minf(u, v)); t1 = minf(t1, maxf(u, v))
	return t0 if t0 <= t1 else INF

func _on_line(a: Vector2, b: Vector2) -> Array:
	var out := []
	var seen := {}
	var got := {}
	var steps := int(a.distance_to(b) / 7.0) + 1
	for i in steps + 1:
		var k := Vector2i((a.lerp(b, float(i) / steps) / CELL).floor())
		if seen.has(k): continue
		seen[k] = true
		for o in grid.get(k, []): if not got.has(o.n): got[o.n] = true; out.append(o)
	return out

## Can someone at a see someone at b? Buildings, tall things and hills get in the way; low things only hide a person kneeling right behind them.
func sees(a: Vector3, b: Vector3, kneel := false, skip: Variant = null) -> bool:
	var p := Vector2(a.x, a.z); var e := Vector2(b.x, b.z)
	var L := p.distance_to(e)
	for o in _on_line(p, e):
		if o.k in ["tree"] or (skip != null and is_same(o, skip)): continue
		var t := _hit(o, p, e)
		if t == INF: continue
		if o.tall: return false
		if kneel and (1.0 - t) * L < 2.6: return false
	var m := int(L / 14.0)
	var top := b.y + (0.9 if kneel else 1.5)
	for i in range(1, m + 1):
		var u := float(i) / (m + 1)
		if W.height(p.lerp(e, u)) > lerpf(a.y + 1.5, top, u): return false
	return true

## How much a shot from a is spoiled by whatever the target is standing behind.
func shelter(at: Vector3, from: Vector3, kneel: bool) -> float:
	var p := Vector2(at.x, at.z)
	var e := p + (Vector2(from.x, from.z) - p).limit_length(2.6)
	for o in _around(p, 3.0): if _hit(o, e, p, 0.15) != INF: return (0.12 if kneel else 0.5) if o.k != "tree" else 0.45
	return 1.0

# ------------------------------------------------------------ getting about
func _yard(p: Vector2) -> int: # which base's fence someone is inside, or -1
	for s in W.sites:
		if s.type != "base": continue
		var d: Vector2 = (p - s.c).abs() - s.half
		if d.x < 0 and d.y < 0: return s.idx
	return -1

func way(a: Vector2, b: Vector2) -> PackedVector2Array:
	for o in _around(a, 0.5): if o.k == "house" and _inside(o, a, 0.0) and not _inside(o, b, 0.0): return (o.exit if a.distance_to(o.exit[1]) > o.exit[0].distance_to(o.exit[1]) + 0.4 else PackedVector2Array([o.exit[1]])) + way(o.exit[1], b) # leave by the door
	var ia := _yard(a); var ib := _yard(b)
	if ia != ib: # through a gate, not the fence
		var s: Dictionary = W.sites[ia if ia >= 0 else ib]
		var g: Vector2 = s.c + s.gates[0]
		for e in s.gates: if a.distance_to(s.c + e) + b.distance_to(s.c + e) < a.distance_to(g) + b.distance_to(g): g = s.c + e
		return _round(a, g, 0) + _round(g, b, 0)
	return _round(a, b, 0)

func _round(a: Vector2, b: Vector2, depth: int) -> PackedVector2Array:
	var first: Variant = null
	var ft := INF
	for o in _on_line(a, b):
		if o.k == "tree": continue
		var t := _hit(o, a, b, 0.4)
		if t < ft and t < 0.999: ft = t; first = o
	if first == null or depth > 4: return PackedVector2Array([b])
	var best := Vector2.INF
	var bd := INF
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var c: Vector2 = first.c + Vector2(sx * (first.hx + 0.75), sy * (first.hz + 0.75)).rotated(-first.rot)
			if c.distance_to(a) < 0.3: continue
			var l := a.distance_to(c) + c.distance_to(b)
			if _hit(first, a, c, 0.4) < 0.99: l += 400.0
			if l < bd: bd = l; best = c
	if best == Vector2.INF: return PackedVector2Array([b])
	return _round(a, best, depth + 1) + _round(best, b, depth + 1)

func _send(b: Dictionary, to: Vector2) -> void:
	b.path = way(Vector2(b.pos.x, b.pos.z), to); b.i = 0; b.erase("flat"); b.goal = ""

# ------------------------------------------------------------ cover
## The best place to fight from: near `want`, hidden from `foe`, with a clear shot when leaning out. Empty when there is none.
func cover(b: Dictionary, foe: Vector2, want: Vector2, r: float, shoot := true) -> Dictionary:
	var me := Vector2(b.pos.x, b.pos.z)
	var yard := _yard(me)
	var list := []
	var obs := _around(want, r)
	for v in G.s.vehicles.values(): # parked vehicles stop bullets too
		if absf(v.pos.x - want.x) > r or absf(v.pos.z - want.y) > r or main.seats.values().any(func(x): return x[0] == v.id): continue
		var z: Vector3 = D.VEHICLES[v.model].size
		if z.y > 1.0 and v.pos.y < W.height(Vector2(v.pos.x, v.pos.z)) + 3.0: obs.append({"c": Vector2(v.pos.x, v.pos.z), "hx": z.x / 2.0, "hz": z.z / 2.0, "rot": v.yaw, "tall": false, "k": "car", "n": -1})
	for o in obs:
		var away: Vector2 = (o.c - foe).normalized()
		if o.c.distance_to(foe) < 5.0 + maxf(o.hx, o.hz): continue
		var spots := []
		if o.k in ["tree", "rock"]:
			var h: Vector2 = o.c + away * (o.hx + 0.5)
			spots.append([h, h + away.orthogonal() * (0.75 if rng.randf() < 0.5 else -0.75) if o.k == "tree" else h])
		elif not o.tall:
			var d := away.rotated(o.rot)
			var t := minf(o.hx / maxf(absf(d.x), 0.001), o.hz / maxf(absf(d.y), 0.001))
			var h: Vector2 = o.c + away * (t + 0.55)
			spots.append([h, h])
		else: # round either corner of something big
			var ax := away.orthogonal()
			for sd in [-1.0, 1.0]:
				var cor := Vector2.ZERO; var far := -INF
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						var c: Vector2 = o.c + Vector2(sx * o.hx, sy * o.hz).rotated(-o.rot)
						var f: float = (c - o.c).dot(ax) * sd + (c - o.c).dot(away) * 0.05
						if f > far: far = f; cor = c
				for k in [0.6, 1.4, 3.0]:
					var h: Vector2 = cor + away * k - ax * sd * 0.45
					if not _inside(o, h, 0.35): spots.append([h, cor + ax * sd * 0.6 + away * minf(k, 0.9)]); break
		for sp in spots:
			var sc: float = me.distance_to(sp[0]) * 0.8 + want.distance_to(sp[0]) + (6.0 if o.k == "tree" else 0.0) + rng.randf() * 3.0
			if (sp[0] - foe).normalized().dot((want - foe).normalized()) < 0.3: sc += 25.0
			list.append([sc, sp[0], sp[1], o])
	list.sort_custom(func(x, y): return x[0] < y[0])
	var tries := 0
	for e in list:
		if W.height(e[1]) < 0.3 or _yard(e[1]) != yard: continue
		if obs.any(func(o): return o.k != "tree" and not is_same(o, e[3]) and (_inside(o, e[1], 0.2) or _inside(o, e[2], 0.1))): continue
		if ai.bots.values().any(func(c): return c.id != b.id and c.has("spot") and c.tgt != "" and c.spot.hide.distance_to(e[1]) < 1.7): continue
		tries += 1
		if tries > 7: break
		if shoot and not sees(W.at(e[2]), W.at(foe), false, e[3] if not e[3].tall else null): continue
		return {"hide": e[1], "peek": e[2], "low": not e[3].tall and e[3].k != "tree"}
	return {}

func _inside(o: Dictionary, p: Vector2, grow: float) -> bool:
	var l: Vector2 = (p - o.c).rotated(o.rot)
	return absf(l.x) < o.hx + grow and absf(l.y) < o.hz + grow

# ------------------------------------------------------------ teams
## A soldier has seen an enemy, or has been shot at and has a fair idea where from.
func spot(b: Dictionary, q: Dictionary, id: String, at: Vector3, sure := true) -> void:
	if b.get("run", 0.0) > 0: return
	learn(Vector2(b.pos.x, b.pos.z))
	var t: Dictionary = teams.get(b.get("tm", -1), {})
	if t.is_empty() or b.tgt == "":
		t = {}
		for x in teams.values(): if x.f == q.fac and x.c.distance_to(b.pos) < 85.0 and x.boss == q.get("sq", ""): t = x; break
		if t.is_empty():
			n += 1
			t = {"id": n, "f": q.fac, "c": b.pos, "known": {}, "peak": 0, "size": 0, "lost": 0, "fell": false, "phase": "set", "t": rng.randf_range(2.5, 4.5), "side": 1.0 if rng.randf() < 0.5 else -1.0, "near": Border.STYLE[q.fac].near, "say": 0.0, "nade": rng.randf_range(4, 9), "help": 0.0, "boss": q.get("sq", ""), "raid": b.raid, "age": 0.0, "list": []}
			teams[n] = t
			_say(t, b, ["Contact!", "Enemy! Over there!", "Contact front!"])
		b.tm = t.id; b.st = ""; b.erase("spot"); b.st_t = 0.0; b.sup = b.get("sup", 0.0); b.aim = 0.0; b.path = PackedVector2Array(); b.i = 0
		if not b.has("rounds"): b.rounds = _arm(b).mag
		if t.phase != "set": b.role = "base"
	var k: Dictionary = t.known.get(id, {"pos": at, "t": clock, "still": clock, "at": at})
	if k.at.distance_to(at) > 3.5: k.at = at; k.still = clock
	if sure or clock - k.t > 6.0: k.pos = at; k.t = clock
	t.known[id] = k
	if b.tgt == "": b.tgt = id

func _say(t: Dictionary, b: Dictionary, l: Array, force := false) -> void:
	if clock < t.say and not force: return
	if not ai._seen(b.pos, 90.0): return
	t.say = clock + rng.randf_range(3.5, 6.0)
	G.send_fx("shout", {"id": b.id, "t": l[rng.randi() % l.size()]})

func _arm(b: Dictionary) -> Dictionary:
	if not b.has("gun"): b.gun = Person.gun_of(b.id, G.s.members[b.id].fac)
	return ARM.get(b.gun, RIFLE)

func hurt(id: String, by: String) -> void:
	var b: Dictionary = ai.bots[id]
	b.sup = minf(b.get("sup", 0.0) + 0.6, 2.0)
	var o: Dictionary = G.s.members.get(by, {})
	if o.is_empty() or b.veh != "" or b.has("ride"): return
	var e := 16.0 if quiet.get(by, false) else 5.0 # a silenced shot could have come from anywhere over there
	spot(b, G.s.members[id], by, o.pos + Vector3(rng.randf_range(-e, e), 0, rng.randf_range(-e, e)), false)

## A bullet went from a to b: anyone it passes close to keeps their head down.
func whizz(a: Vector3, b: Vector3, by: String) -> void:
	var q: Dictionary = G.s.members.get(by, {})
	if q.is_empty(): return
	for c in ai.bots.values():
		if not c.active or c.pos.distance_squared_to(a) > 40000.0 or G.s.members[c.id].fac == q.fac: continue
		if Geometry3D.get_closest_point_to_segment(c.pos + Vector3(0, 1.2, 0), a, b).distance_to(c.pos + Vector3(0, 1.2, 0)) < 2.6: c.sup = minf(c.get("sup", 0.0) + 0.3, 2.0)

func tick(dt: float) -> void:
	clock += dt
	budget = 1
	_plant()
	for id in teams.keys():
		var t: Dictionary = teams[id]
		t.age += dt
		t.next = t.get("next", 0.0) - dt
		if t.next <= 0: t.next = 0.5; _plan(t)
	for g in main.nades: # get away from a live grenade
		if g.t > 2.7: continue
		for b in ai.bots.values():
			if not b.active or b.veh != "" or b.get("run", 0.0) > 0 or b.pos.distance_to(g.node.position) > 7.0 or G.s.members[b.id].status != "ok" or b.has("ride"): continue
			var a: Vector3 = b.pos - g.node.position
			var v := Vector2(a.x, a.z).normalized() if a.length() > 0.3 else Vector2.RIGHT.rotated(rng.randf() * TAU)
			b.run = g.t + 0.3; _send(b, Vector2(b.pos.x, b.pos.z) + v.rotated(rng.randf_range(-0.4, 0.4)) * 9.0); b.st = ""; b.erase("spot")
			var tm: Dictionary = teams.get(b.get("tm", -1), {})
			if not tm.is_empty(): _say(tm, b, ["Grenade!"], true)

func _end(t: Dictionary) -> void:
	for b in t.list:
		if b.get("tm", -1) != t.id: continue
		b.tgt = ""; b.erase("tm"); b.erase("spot"); b.erase("role"); b.st = ""; b.path = PackedVector2Array(); b.i = 0; b.goal = "raid" if b.raid else ""; b.t = 1.0; b.anim = 0
		if b.raid: ai._raid_path(b)
	teams.erase(t.id)

func _plan(t: Dictionary) -> void:
	for b in t.list: if not ai.bots.has(b.id) or G.s.members[b.id].status != "ok": t.lost += 1; t.fell = true
	t.list = []
	var c := Vector3.ZERO
	for b in ai.bots.values():
		if b.get("tm", -1) != t.id: continue
		if b.tgt == "" or b.veh != "" or G.s.members[b.id].status != "ok": b.erase("tm"); b.tgt = ""; continue
		t.list.append(b); c += b.pos
	if t.list.is_empty(): teams.erase(t.id); return
	if t.fell: t.fell = false; _say(t, t.list[0], ["Man down!", "We've lost one!", "They got one of us!"], true)
	t.size = t.list.size(); t.peak = maxi(t.peak, t.size + t.lost)
	t.c = c / t.size
	var foe := ""; var fd := INF; var foes := 0
	for id in t.known.keys():
		var o: Dictionary = G.s.members.get(id, {})
		if o.is_empty() or o.status != "ok" or clock - t.known[id].t > (16.0 if t.boss != "" else 26.0): t.known.erase(id); continue
		foes += 1
		var d: float = t.c.distance_to(t.known[id].pos)
		if d < fd: fd = d; foe = id
	if foe == "":
		if t.age > 6.0: _say(t, t.list[0], ["Clear.", "All clear. Back to it.", "Lost them. Stay sharp."], true)
		_end(t); return
	t.foe = foe
	var at: Vector3 = t.known[foe].pos
	var fp := Vector2(at.x, at.z)
	var seen: float = clock - t.known[foe].t
	for b in t.list: if not t.known.has(b.tgt): b.tgt = foe; b.see = false
	# numbers: bring in help near home, or give ground
	if t.boss == "":
		t.help -= 0.5
		var home: Dictionary = W.base_of(t.f)
		if not t.raid and t.help <= 0 and t.size < foes * 2 + 2 and Vector2(t.c.x, t.c.z).distance_to(home.c) < 900.0: t.help = 7.0; _help(t, foes * 2 + 3 - t.size, foe, at)
		if t.phase != "back" and t.peak >= 3 and t.size <= int(t.peak * 0.45) and t.size <= foes + 1:
			t.phase = "back"; t.t = 9.0
			_say(t, t.list[0], ["Fall back! Fall back!", "Too many of them! Pull back!"], true)
			for b in t.list: b.st = ""; b.erase("spot"); if b.raid: b.quit = true
	t.t -= 0.5
	t.nade -= 0.5
	if t.phase != "back": _grenade(t, foe, at, seen)
	var mode: String = orders.get(t.boss, {}).get("mode", "")
	if t.t > 0: return
	match t.phase:
		"set", "back", "push": # one half keeps them busy while the other half goes round
			if t.size >= 2 and not mode in ["hold", "follow", "back"]:
				t.phase = "flank"; t.t = 11.0
				if rng.randf() < 0.5: t.side = -t.side
				var l: Array = t.list.duplicate()
				l.sort_custom(func(x, y): return x.pos.distance_to(at) + _arm(x).job * 500.0 < y.pos.distance_to(at) + _arm(y).job * 500.0) # short guns go round, machine guns and snipers cover
				var go := clampi(l.filter(func(x): return _arm(x).job >= 0).size(), 1, maxi(1, t.size / 2))
				for i in l.size(): l[i].role = "flank" if i >= l.size() - go else "base"; if l[i].role == "flank": l[i].st = ""; l[i].erase("spot")
				_say(t, l[l.size() - 1], ["Moving %s! Cover me!", "Going %s!", "Flanking %s!"].map(func(x): return x % ("left" if t.side > 0 else "right")), true)
			else: t.phase = "push"; t.t = 9.0; _closer(t); for b in t.list: b.role = "base"; if mode == "": b.st = ""; b.erase("spot")
		"flank": # everyone moves up a bound, starting with those who were firing
			t.phase = "push"; t.t = 6.0; _closer(t)
			for b in t.list: if b.get("role", "") == "base": b.st = ""; b.erase("spot")
			_say(t, t.list[0], ["Move up!", "Push forward!", "Your turn! Go!"])

func _closer(t: Dictionary) -> void: t.near = maxf(t.near * 0.72, 9.0)

func _help(t: Dictionary, want: int, foe: String, at: Vector3) -> void:
	var l := []
	for b in ai.bots.values():
		var q: Dictionary = G.s.members[b.id]
		if q.fac != t.f or not b.active or b.tgt != "" or b.veh != "" or b.raid or b.heal != "" or b.has("op") or b.has("chute") or b.has("ride") or q.has("sq") or q.has("squad") or q.has("post") or q.status != "ok" or q.role == "Medic" or b.goal in ["bed", "sleep"]: continue
		var d: float = b.pos.distance_to(t.c)
		if d < 420.0: l.append([d, b, q])
	if l.is_empty(): return
	l.sort_custom(func(x, y): return x[0] < y[0])
	for i in mini(want, l.size()):
		var b: Dictionary = l[i][1]
		b.tgt = foe; b.tm = t.id; b.st = ""; b.erase("spot"); b.role = "base"; b.see = false; b.sup = 0.0; b.aim = 0.0; b.st_t = 0.0
		if not b.has("rounds"): b.rounds = _arm(b).mag
	_say(t, t.list[0], ["We need backup here!", "Send help! We're under fire!"], true)

func _grenade(t: Dictionary, foe: String, at: Vector3, seen: float) -> void:
	if t.nade > 0 or clock - t.known[foe].still < 4.5 or seen > 12.0: return
	for b in ai.bots.values(): if G.s.members[b.id].fac == t.f and b.pos.distance_to(at) < 10.0: return
	for q in ai.players(): if G.allied(q.fac, t.f) and q.pos.distance_to(at) < 12.0: return
	for b in t.list:
		var d: Vector3 = at - b.pos
		var L := Vector2(d.x, d.z).length()
		if L < 11.0 or L > 32.0 or b.get("bombs", 1) <= 0 or b.st in ["move", "peek"] and b.i < b.path.size(): continue
		b.bombs = b.get("bombs", 1) - 1
		t.nade = rng.randf_range(13, 22)
		var err := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 3.0)
		var h := Vector2(d.x, d.z) + err
		var v := sqrt(maxf(h.length() - 3.0, 4.0) * 9.81) # lands short and rolls in
		h = h.normalized() * v * 0.707
		main.throw_grenade(b.id, b.pos + Vector3(0, 1.9, 0) + Vector3(h.x, 0, h.y).normalized() * 0.6, Vector3(h.x, v * 0.707 + d.y * 0.2, h.y))
		b.yaw = atan2(-d.x, -d.z); b.anim = Person.AIM
		_say(t, b, ["Frag out!", "Throwing a grenade!"], true)
		return

# ------------------------------------------------------------ one soldier in a fight
func fight(b: Dictionary, q: Dictionary, dt: float) -> void:
	if b.get("run", 0.0) > 0: b.run -= dt; ai._walk(b, dt, true); return
	var t: Dictionary = teams.get(b.get("tm", -1), {})
	if t.is_empty():
		var o: Dictionary = G.s.members.get(b.tgt, {})
		if o.is_empty(): b.tgt = ""; return
		var id: String = b.tgt
		b.tgt = ""; spot(b, q, id, o.pos); return
	if b.get("quit", false): _withdraw(b, dt); return
	b.sup = maxf(0.0, b.get("sup", 0.0) - dt * 0.45)
	b.st_t = b.get("st_t", 0.0) - dt
	var k: Dictionary = t.known.get(b.tgt, t.known.get(t.get("foe", ""), {}))
	if k.is_empty(): b.anim = 5; return
	var o: Dictionary = G.s.members.get(b.tgt, {})
	var at: Vector3 = o.pos if b.get("see", false) and not o.is_empty() else k.pos
	var d: Vector3 = at - b.pos
	var dist := Vector2(d.x, d.z).length()
	b.aim = minf(b.get("aim", 0.0) + dt, 2.0) if b.get("see", false) else maxf(0.0, b.get("aim", 0.0) - dt)
	match b.st:
		"":
			if budget <= 0: b.anim = 5; b.yaw = atan2(-d.x, -d.z); return
			budget -= 1
			_choose(b, q, t, Vector2(at.x, at.z), dist)
		"move":
			if ai._walk(b, dt, true): b.st = "hide"; b.st_t = rng.randf_range(0.2, 0.8)
			elif b.get("see", false) and dist < 9.0 and b.sup < 0.6: b.path = PackedVector2Array(); b.i = 0; b.spot = {"hide": Vector2(b.pos.x, b.pos.z), "peek": Vector2(b.pos.x, b.pos.z), "low": false}; b.st = "peek"; b.st_t = 2.5
		"hide":
			b.anim = 5; b.yaw = lerp_angle(b.yaw, atan2(-d.x, -d.z), minf(1.0, dt * 8))
			if b.st_t > 0: return
			if b.rounds <= 0: b.rounds = _arm(b).mag; b.st_t = 2.3; _say(t, b, ["Reloading!", "Changing mags! Cover me!"]); return
			if q.hp < 45 and b.get("fix", 1) > 0: b.fix = 0; b.st_t = 3.5; q.hp = minf(100.0, q.hp + 35.0); _say(t, b, ["I'm hit! Patching up!"]); return
			if b.sup > 0.9: b.st_t = 0.5; return
			if b.get("moved", 0.0) < clock and (b.spot.has("bare") or clock - k.t > 5.0 or dist > 75.0 or dist < 7.0 or rng.randf() < 0.12 or dist > 10.0 and ai.main.front.storm(b.id)): b.st = ""; b.erase("spot"); return # nothing to shoot at from here
			b.st = "peek"; b.st_t = rng.randf_range(1.6, 3.4); b.shots = 0; b.fire = rng.randf_range(0.15, 0.5)
			if b.spot.peek != b.spot.hide: b.path = PackedVector2Array([b.spot.peek]); b.i = 0
		"peek":
			if b.i < b.path.size(): ai._walk(b, dt, false)
			b.yaw = lerp_angle(b.yaw, atan2(-d.x, -d.z), minf(1.0, dt * 10))
			b.anim = Person.AIM if b.spot.low or b.spot.peek != b.spot.hide or dist < 30.0 else 5
			if b.st_t <= 0 or b.sup > 1.0 or b.rounds <= 0:
				b.st = "hide"; b.st_t = rng.randf_range(0.5, 1.5) + b.sup * 0.8
				if b.spot.peek != b.spot.hide: b.path = PackedVector2Array([b.spot.hide]); b.i = 0; b.st = "move"
				return
			_shoot(b, q, t, o, k, at, dist, dt)

func _choose(b: Dictionary, q: Dictionary, t: Dictionary, foe: Vector2, dist: float) -> void:
	var me := Vector2(b.pos.x, b.pos.z)
	var out := (me - foe).normalized() if dist > 0.5 else Vector2.RIGHT
	var want := me
	var r := 24.0
	var near: float = clampf(t.near * _arm(b).near, 7.0, 60.0)
	var shoot := true
	if t.phase == "back": want = me + out * 34.0; r = 30.0; shoot = false
	elif t.boss != "" and orders.has(t.boss): # stay where the player wants us
		var od: Dictionary = orders[t.boss]
		var L: Dictionary = G.s.members.get(t.boss, {})
		var post: Vector2 = od.at if od.mode == "hold" else Vector2(L.pos.x, L.pos.z)
		if od.mode in ["hold", "follow", "back"]: want = post + (foe - post).limit_length(6.0); r = 15.0 if od.mode == "hold" else 20.0; shoot = me.distance_to(post) < 40.0
		elif b.get("role", "base") == "flank": want = foe + out.rotated(t.side * rng.randf_range(0.9, 1.4)) * near; r = 26.0
		else: want = foe + out * near
	elif b.get("role", "base") == "flank": want = foe + out.rotated(t.side * rng.randf_range(0.9, 1.5) * minf(1.0, Border.STYLE[t.f].flank)) * near; r = 26.0
	elif t.phase == "push" or dist > 60.0: want = foe + out * clampf(near, 9.0, maxf(dist, 9.0)); r = 24.0
	var rush: bool = t.phase != "back" and ai.main.front.storm(b.id)
	if rush: want = foe + out * 5.0; r = 9.0 # enough waiting: go in and finish it
	if me.distance_to(want) > 70.0: want = me + (want - me).limit_length(45.0); shoot = false
	var s := cover(b, foe, want, r, shoot)
	if s.is_empty() and t.boss == "": s = cover(b, foe, me.lerp(want, 0.5), 42.0, false) # any shelter at all is better than none
	if s.is_empty():
		var p := want + Vector2.from_angle(rng.randf() * TAU) * 2.5
		if W.height(p) < 0.3 or _yard(p) != _yard(me): p = me
		for i in 6: # never inside something solid
			var bad := false
			for o in _around(p, 2.0): if o.k != "tree" and _inside(o, p, 0.3): bad = true; break
			if not bad: break
			p = me + Vector2.from_angle(rng.randf() * TAU) * (3.0 + i * 3.0)
		s = {"hide": p, "peek": p, "low": false, "bare": true}
	b.spot = s
	b.moved = clock + (rng.randf_range(0.8, 1.6) if s.has("bare") else rng.randf_range(5, 9) * (0.4 if rush else 1.0)) # caught in the open: keep looking for something better
	b.st = "move"
	if me.distance_to(s.hide) < 0.6: b.path = PackedVector2Array(); b.i = 0
	else: _send(b, s.hide)

func _shoot(b: Dictionary, q: Dictionary, t: Dictionary, o: Dictionary, k: Dictionary, at: Vector3, dist: float, dt: float) -> void:
	b.fire -= dt
	if b.fire > 0 or dist > 130.0: return
	var clear: bool = b.get("see", false) and not o.is_empty()
	if not clear and (clock - k.t > 7.0 or rng.randf() < 0.6): b.fire = 0.4; return # a few rounds to keep their heads down
	var A := _arm(b)
	b.shots = b.get("shots", 0) + 1; b.rounds -= 1
	if b.shots >= b.get("burst", mini(3, A.burst[1])): b.shots = 0; b.burst = rng.randi_range(A.burst[0], A.burst[1]) if dist < 45.0 or A.job < 0 else 1; b.fire = rng.randf_range(A.gap[0], A.gap[1])
	else: b.fire = 0.11
	var a: int = o.get("anim", 1)
	var hit := false
	if clear:
		var p = clampf(0.36 - dist / 260.0, 0.04, 0.34) * (0.6 if a == 2 else 1.0) * (0.8 if a == 5 else (0.6 if a == 15 else 1.0)) * lerpf(0.3, 1.0, b.aim / 2.0) * (1.0 - minf(b.sup, 1.0) * 0.5) * A.p
		if A.job == 1 and dist > 28.0: p *= 0.45
		hit = rng.randf() < p * shelter(o.pos, b.pos, a == 5)
	var to: Vector3 = at + Vector3(0, 1.2 if a != 5 else 0.8, 0) + (Vector3.ZERO if hit else Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(-0.5, 1.1), rng.randf_range(-1.4, 1.4)))
	main.net_fx("shot", {"a": b.pos + Vector3(0, 1.4, 0), "b": to, "s": D.WEAPONS[b.gun].get("snd", "rifle")})
	if not clear: return
	if ai.bots.has(o.id): ai.bots[o.id].sup = minf(ai.bots[o.id].get("sup", 0.0) + A.pin, 1.6)
	if hit: main.host_hit(b.id, o.id, "", (11.0 if not o.bot else 24.0) * A.dmg)

## A beaten raiding party goes home the way it came.
func _withdraw(b: Dictionary, dt: float) -> void:
	var s: Dictionary = W.base_of(0)
	var p := Vector2(b.pos.x, b.pos.z)
	if b.st != "out":
		b.st = "out"; b.erase("spot")
		var g: Vector2 = s.c + s.gates[0]
		for e in s.gates: if p.distance_to(s.c + e) < p.distance_to(g): g = s.c + e
		b.path = (way(p, g) if _yard(p) >= 0 else PackedVector2Array()) + PackedVector2Array([g + (g - s.c).normalized() * 420.0]); b.i = 0; b.erase("flat")
	if not ai._walk(b, dt, true) and (_yard(p) >= 0 or ai._seen(b.pos, 220.0)): return
	if ai._seen(b.pos, 140.0): b.anim = 2; return
	var h: Dictionary = W.base_of(G.s.members[b.id].fac)
	var d: Vector2 = h.c + h.buildings[ai._pick(G.s.members[b.id].fac, ["hq", "barracks"])].front
	b.pos = W.at(d, 0.12); b.flat = h.h; b.raid = false; b.quit = false; b.tgt = ""; b.erase("tm"); b.st = ""; b.goal = ""; b.path = PackedVector2Array(); b.t = 5.0

# ------------------------------------------------------------ squads that follow a player
const SLOT := [Vector2(-2.0, 2.6), Vector2(2.0, 2.6), Vector2(-3.6, 5.0), Vector2(3.6, 5.0), Vector2(-1.2, 6.8), Vector2(1.6, 7.6)]
const REPLY := {"follow": ["On you.", "Right behind you."], "hold": ["Holding here.", "We've got this spot."], "attack": ["Moving in!", "On it! Go, go!"], "back": ["Coming to you!", "Falling back!"]}

func squad(pid: String) -> Array: return ai.bots.values().filter(func(b): return G.s.members[b.id].get("sq", "") == pid)

func order(q: Dictionary, d: Dictionary) -> void:
	var mode := str(d.get("o", ""))
	var mine := squad(q.id)
	if mode == "call":
		var cap := 2 if q.rank < 2 else (4 if q.rank < 4 else 6)
		var l := []
		for b in ai.bots.values():
			var o: Dictionary = G.s.members[b.id]
			if o.fac == q.fac and not o.has("sq") and not o.has("squad") and not o.has("post") and o.status == "ok" and o.job.is_empty() and o.rank <= q.rank and b.veh == "" and not b.has("op") and not b.has("chute") and b.heal == "" and b.pos.distance_to(q.pos) < 140.0: l.append([b.pos.distance_to(q.pos), b, o])
		l.sort_custom(func(x, y): return x[0] < y[0])
		var got := 0
		for e in l:
			if mine.size() + got >= cap: break
			if e[1].goal == "meet" or (e[1].goal in ["bed", "sleep"] and e[0] > 30): continue
			if e[1].goal == "bed": var s: Dictionary = W.base_of(q.fac); var p: Vector2 = s.c + s.buildings[e[1].bi].door; e[1].pos = Vector3(p.x, s.h + 0.12, p.y)
			e[2].sq = q.id; e[1].path = PackedVector2Array(); e[1].goal = "squad"; e[1].talk = 0.0; e[1].anim = 0; got += 1
		if got == 0: G.tell(q.id, "Your squad is full." if mine.size() >= cap else "Nobody is free nearby. Try the barracks or the yard."); return
		orders[q.id] = {"mode": "follow", "at": Vector2.ZERO}
		G.tell(q.id, "%d %s with you now. Press Q to give orders." % [got, "soldier is" if got == 1 else "soldiers are"]); G.dirty = true; return
	if mine.is_empty(): G.tell(q.id, "You have no squad yet. Press Q, then 1, near some soldiers."); return
	if mode == "dismiss":
		for b in mine: _leave(b)
		orders.erase(q.id); G.tell(q.id, "Your squad heads back to their duties."); G.dirty = true; return
	if not REPLY.has(mode): return
	var at := Vector2(q.pos.x, q.pos.z)
	if d.get("pos") is Vector3 and d.pos.is_finite() and d.pos.distance_to(q.pos) < 400.0: at = Vector2(d.pos.x, d.pos.z)
	orders[q.id] = {"mode": mode, "at": at}
	var foe: Dictionary = G.s.members.get(str(d.get("foe", "")), {})
	for i in mine.size():
		var b: Dictionary = mine[i]
		b.st = ""; b.erase("spot"); b.path = PackedVector2Array(); b.i = 0; b.sup = 0.0
		if mode == "attack" and not foe.is_empty() and not G.allied(foe.fac, q.fac) and foe.status == "ok": b.aggro[foe.id] = 40.0; spot(b, G.s.members[b.id], foe.id, foe.pos)
		if mode == "back" and b.tgt != "": b.run = minf(b.pos.distance_to(q.pos) / RUN, 7.0); _send(b, Vector2(q.pos.x, q.pos.z) + SLOT[i % 6])
	for t in teams.values(): if t.boss == q.id: t.t = 0.0; t.phase = "set"; t.near = Border.STYLE[t.f].near
	G.send_fx("shout", {"id": mine[0].id, "t": REPLY[mode][rng.randi() % 2]}); G.dirty = true

func _leave(b: Dictionary) -> void:
	if b.has("ride"): _off(b)
	var q: Dictionary = G.s.members[b.id]
	q.erase("sq"); b.goal = ""; b.path = PackedVector2Array(); b.t = 1.5; b.anim = 0; G.dirty = true

func _off(b: Dictionary) -> void:
	var v: Dictionary = G.s.vehicles.get(b.ride, {})
	if main.seats.has(b.id): main.bot_seat(b.id, b.ride, false)
	b.erase("ride")
	if v.is_empty(): return
	var i: int = b.id.hash() % 5
	var p := Vector2(v.pos.x, v.pos.z) + Vector2(D.VEHICLES[v.model].size.x / 2.0 + 1.3, (i - 2) * 1.1).rotated(-v.yaw)
	b.pos = W.at(p, 0.12); b.erase("flat"); b.path = PackedVector2Array(); b.anim = 0

func follow(b: Dictionary, q: Dictionary, dt: float) -> void:
	var L: Dictionary = G.s.members.get(q.sq, {})
	if L.is_empty() or (not L.on and L.id != G.me) or L.fac != q.fac or L.status == "jail": _leave(b); return
	if not orders.has(L.id): orders[L.id] = {"mode": "follow", "at": Vector2.ZERO}
	var od: Dictionary = orders[L.id]
	var car: String = main.seats.get(L.id, ["", 0])[0]
	if b.has("ride"):
		if not main.seats.has(b.id): b.erase("ride"); return
		b.pos = G.s.vehicles[b.ride].pos
		if car != b.ride and Falls.flying(G.s.vehicles[b.ride]) == false: _off(b)
		return
	var me := Vector2(b.pos.x, b.pos.z)
	var mine := squad(L.id)
	var i := 0
	for j in mine.size(): if mine[j].id == b.id: i = j
	var to: Vector2
	var lead := Vector2(L.pos.x, L.pos.z)
	if od.mode in ["hold", "attack"]: to = od.at + SLOT[i % 6].rotated(0.6) * (1.0 if od.mode == "hold" else 1.4)
	else:
		if car != "" and G.s.vehicles.has(car): # climb in if there is room
			var v: Dictionary = G.s.vehicles[car]
			if v.pos.distance_to(b.pos) < D.VEHICLES[v.model].size.length() + 5.0:
				var st := 1
				var used: Array = main.seats.values().filter(func(x): return x[0] == car).map(func(x): return x[1])
				while st in used: st += 1
				if st < D.VEHICLES[v.model].seats and v.hp > 0:
					main.seats[b.id] = [car, st]; b.ride = car; b.anim = 0
					G.send_fx("seat", {"id": b.id, "veh": car, "seat": st, "bot": true}); return
		to = lead + SLOT[i % 6].rotated(-L.get("yaw", 0.0))
		if od.mode == "back" and me.distance_to(lead) < 12.0: od.mode = "follow"
		if me.distance_to(lead) > 110.0 and not ai._seen(b.pos, 40.0) and car == "": # they caught up while nobody was looking
			var p: Vector2 = lead + Vector2(0, 45).rotated(-L.get("yaw", 0.0))
			if W.height(p) > 0.3 and _yard(p) == _yard(lead) and not _around(p, 1.0).any(func(o): return _inside(o, p, 0.5)): b.pos = W.at(p, 0.12); me = p
	var d := me.distance_to(to)
	b.think = b.get("think", 0.0) - dt
	if d > (1.4 if b.i < b.path.size() else 2.4):
		if b.think <= 0:
			b.think = 0.5
			learn(me)
			for o in _around(to, 1.0): if o.k != "tree" and _inside(o, to, 0.5): to = lead; break
			if me.distance_to(to) > 160.0: b.path = W.path(me, to); b.i = 0; b.erase("flat"); b.think = 6.0
			else: _send(b, to)
		var keep: float = b.spd
		b.spd = 1.9
		b.fast = 6.6 if d > 9.0 else 4.6
		ai._walk(b, dt, d > 4.0 or od.mode == "attack")
		b.erase("fast"); b.spd = keep
		return
	b.path = PackedVector2Array(); b.i = 0
	if od.mode == "attack": od.mode = "hold"
	var a = TAU * i / maxf(mine.size(), 1.0) if od.mode == "hold" else L.get("yaw", 0.0) + (0.5 if i % 2 else -0.5)
	b.yaw = lerp_angle(b.yaw, a, minf(1, dt * 3))
	b.anim = Person.CROUCH if (od.mode == "hold" and i % 2 == 0) or L.get("anim", 0) == 5 else Person.IDLE
