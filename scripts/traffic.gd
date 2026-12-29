class_name Traffic
extends RefCounted
## Shared road sense for every computer driver: keeping right, following distance, taking turns at junctions, and getting unstuck. Host only.

const G_CELL := 24.0
var main: Node
var mem := {}          # driver id -> what it is up to
var grid := {}         # cell -> [entries], refreshed ten times a second
var queue := {}        # junction -> {driver id: {t, din, dout, go, seen}}
var clock := 0.0
var scan := 0.0

var still := {}
func tick(dt: float) -> void:
	clock += dt; scan -= dt
	if scan > 0: return
	scan = 0.1
	grid.clear()
	for id in mem.keys():
		var m: Dictionary = mem[id]
		if clock - m.seen > 0.6: mem.erase(id)
		else: _put(m.box)
	for id in main.vehicles:
		if mem.has(id): continue
		var v: Vehicle = main.vehicles[id]
		if v.nap > 0.0 and still.has(id) and still[id].at == v.slept_at: _put(still[id]); continue # parked, and noted down last time
		var p := v.global_position
		if v.kind in ["jet", "heli"] and p.y > W.height(Vector2(p.x, p.z)) + 6.0: continue
		var sz: Vector3 = D.VEHICLES[v.model].size; var vel: Vector3 = v.velocity if v.driven else v.tv
		var f := -v.global_basis.z
		var e := {"id": id, "p": Vector2(p.x, p.z), "f": Vector2(f.x, f.z).normalized(), "v": Vector2(vel.x, vel.z).length(), "l": sz.z / 2.0, "w": minf(sz.x, 6.0) / 2.0, "ai": false, "at": v.slept_at}
		_put(e); if v.nap > 0.0: still[id] = e
		else: still.erase(id)
	for q in main.ai.players(): if not main.seats.has(q.id): _put({"id": q.id, "p": Vector2(q.pos.x, q.pos.z), "f": Vector2.UP, "v": 0.0, "l": 0.5, "w": 0.5, "ai": false, "walk": true})
	for c in main.ai.civ.values(): _put({"id": c.id, "p": Vector2(c.pos.x, c.pos.z), "f": Vector2.UP, "v": 0.0, "l": 0.35, "w": 0.35, "ai": false, "walk": true})
	for b in main.ai.bots.values(): if b.active and b.veh == "" and b.get("gap", 0.0) < 160000.0: _put({"id": b.id, "p": Vector2(b.pos.x, b.pos.z), "f": Vector2.UP, "v": 0.0, "l": 0.35, "w": 0.35, "ai": false, "walk": true})
	for j in queue.keys():
		for id in queue[j].keys(): if clock - queue[j][id].seen > 0.5: queue[j].erase(id)
		if queue[j].is_empty(): queue.erase(j)

func _put(e: Dictionary) -> void:
	var k := Vector2i((e.p / G_CELL).floor())
	if not grid.has(k): grid[k] = []
	grid[k].append(e)

func near(p: Vector2, r: float) -> Array:
	var o := []
	var n := ceili(r / G_CELL); var k := Vector2i((p / G_CELL).floor())
	for y in range(-n, n + 1): for x in range(-n, n + 1): for e in grid.get(k + Vector2i(x, y), []): if e.p.distance_to(p) < r + e.l: o.append(e)
	return o
func free_at(p: Vector2, r: float) -> bool: return near(p, r).is_empty()

static func _right(d: Vector2) -> Vector2: return Vector2(-d.y, d.x)

## A path point moved over to the right-hand lane.
func _lane(m: Dictionary, path: PackedVector2Array, i: int) -> Vector2:
	if m.pt.has(i): return m.pt[i]
	var n := path.size(); var p := path[i]
	if i >= n - 1 or n < 3: return p
	var a := (p - path[i - 1]).normalized() if i > 0 else (path[i + 1] - p).normalized()
	var b := (path[i + 1] - p).normalized()
	if a == Vector2.ZERO: a = b
	if b == Vector2.ZERO: b = a
	var at := W.road_at(p + b * 0.5)
	var off: float = clampf(at.hw * 0.54, 1.5, 3.6) if not at.is_empty() else 0.0
	var nn := _right(a) + _right(b)
	var q := p + (_right(b) * off if nn.length() < 0.5 else nn.normalized() * off / maxf(nn.normalized().dot(_right(b)), 0.7))
	m.pt[i] = q
	return q

## Moves a driver along its path. e needs pos, yaw, path, i, vs. opt: siren, skip (a vehicle to drive right up to). Returns true at the end.
func follow(id: String, model: String, e: Dictionary, top: float, dt: float, opt := {}) -> bool:
	var path: PackedVector2Array = e.path
	var n := path.size()
	if e.i >= n: return true
	var p := Vector2(e.pos.x, e.pos.z)
	var key := "%d %s %s" % [n, path[0], path[-1]]
	if not mem.has(id):
		var sz: Vector3 = D.VEHICLES[model].size
		mem[id] = {"key": "", "pt": {}, "jt": {}, "seen": clock, "shift": 0.0, "side": 0.0, "side_t": 0.0, "stuck": 0.0, "back": 0.0, "ghost": 0.0, "lim": 0.0, "aim": Vector2.INF, "acc": 0.0, "n": absi(hash(id)) % 3, "box": {"id": id, "p": p, "f": Vector2.UP, "v": 0.0, "l": sz.z / 2.0, "w": sz.x / 2.0, "ai": true, "siren": false}}
	var m: Dictionary = mem[id]
	m.seen = clock
	if m.key != key:
		m.key = key; m.pt = {}; m.jt = {}; m.a0 = p; m.aim = Vector2.INF
		if e.i == 0: # join the route where we are, not back at its first point
			var bd := INF; var bi := 0
			for k in range(1, mini(n, 5)):
				var c := Geometry2D.get_closest_point_to_segment(p, path[k - 1], path[k])
				if c.distance_to(p) < bd - 0.3: bd = c.distance_to(p); bi = k
			if bd < 6.0: e.i = bi
	var box: Dictionary = m.box
	var fwd := Vector2(-sin(e.yaw), -cos(e.yaw))
	box.siren = opt.get("siren", false)
	# where we are along the lane
	var a: Vector2 = _lane(m, path, e.i - 1) if e.i > 0 else m.a0
	var b: Vector2 = _lane(m, path, e.i)
	while true:
		var ab := b - a
		var done: bool = ab.length_squared() < 0.04 or (p - a).dot(ab) / ab.length_squared() >= 0.999 if e.i < n - 1 else p.distance_to(b) < maxf(2.0, e.vs * 0.2)
		if not done and e.i < n - 1: # swung wide: already closer to the next stretch than to this one
			var c := _lane(m, path, e.i + 1)
			done = p.distance_to(b) < 9.0 and p.distance_to(Geometry2D.get_closest_point_to_segment(p, b, c)) < p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - 0.05
		if not done: break
		e.i += 1
		if e.i >= n: return true
		a = b; b = _lane(m, path, e.i)
	m.acc += dt; m.n += 1
	if m.n % 3 != 0 and m.back <= 0 and m.aim != Vector2.INF: return _move(e, m, box, p, m.lim, m.aim, dt) # looks around on every third frame
	var fdt := dt
	dt = m.acc; m.acc = 0.0
	# the way ahead, a point every 2.5 m
	var reach := clampf(e.vs * 2.6 + 14.0, 20.0, 62.0)
	var way := PackedVector2Array(); var turn_lim := INF
	var ab2 := b - a
	var on := a + ab2 * clampf((p - a).dot(ab2) / maxf(ab2.length_squared(), 0.01), 0.0, 1.0)
	var cur := on; var i: int = e.i; var s := 0.0; var left := 2.5; var node := PackedFloat32Array(); var node_i := PackedInt32Array()
	var d0 := ab2.normalized() if ab2.length() > 0.1 else fwd
	while s < reach and i < n:
		var g := _lane(m, path, i); var L := cur.distance_to(g)
		if L >= left: cur = cur.move_toward(g, left); s += left; left = 2.5; way.append(cur); continue
		s += L; left -= L; cur = g
		node.append(s); node_i.append(i)
		if i < n - 1:
			var nx := _lane(m, path, i + 1); var d1 := (nx - g).normalized()
			var an := absf(d0.angle_to(d1))
			if an > 0.06 and nx.distance_to(g) > 0.3:
				var span := minf(minf(g.distance_to(_lane(m, path, i - 1)) if i > 0 else 12.0, nx.distance_to(g)), 14.0)
				turn_lim = minf(turn_lim, sqrt(3.4 * maxf(span, 3.0) / an + 2.0 * 4.5 * maxf(s - 3.0, 0.0)))
				d0 = d1
		i += 1
	if i >= n: way.append(path[-1]); turn_lim = minf(turn_lim, sqrt(4.0 + 9.0 * s))
	# moving over to pass something, then back again
	m.side_t -= dt
	if m.side_t <= 0: m.side = 0.0
	m.shift = move_toward(m.shift, m.side, dt * clampf(e.vs * 0.5, 1.6, 2.6))
	var lim := minf(top, turn_lim)
	var why := ""; var who := {}
	var hits := near(p + fwd * reach * 0.5, reach * 0.5 + 6.0)
	var others := []
	for o in hits:
		if o.id == id or o.id == opt.get("skip", "") or m.ghost > 0 and not o.get("walk", false): continue
		if o.get("siren", false) and not box.siren and o.p.distance_to(p) < 45.0: lim = minf(lim, 5.0); m.side = 1.6; m.side_t = 1.0 # lets the police by
		others.append(o)
	if box.siren == false: for o in near(p - fwd * 22.0, 24.0): if o.get("siren", false) and o.id != id and o.f.dot(fwd) > 0.3: lim = minf(lim, 5.0); m.side = 1.6; m.side_t = 1.0
	if absf(m.side) > 2.0: # stay out until what we are passing is behind us
		var still := _ahead(p, way.slice(0, 8), 0.0, box, others)
		if not still.is_empty() and still.o.v < 1.0 and still.o.f.dot(fwd) > -0.6 or others.any(func(o): return o.v < 1.0 and absf((o.p - p).dot(fwd)) < o.l + box.l + 1.5 and (o.p - p).cross(fwd) * m.side < 0 and absf((o.p - p).cross(fwd)) < 5.0): m.side_t = maxf(m.side_t, 0.4)
	var bl := _ahead(p, way, m.shift, box, others)
	if not bl.is_empty() and m.side_t <= 0 and bl.gap < 34.0 and bl.o.v < 0.4 and not bl.o.ai and not bl.o.get("walk", false): # something parked in the lane: pull out early, or wait back where there is room to
		m.plan = m.get("plan", 0.0) - dt
		if m.plan <= 0: m.plan = 0.5; _unstick(id, m, p, way, box, others, bl.o)
		if m.side_t <= 0: bl.lim = minf(bl.lim, sqrt(maxf(0.0, 9.0 * (bl.gap - 8.0))))
	if not bl.is_empty() and bl.lim < lim: lim = bl.lim; who = bl.o; why = "car"
	# junctions: whoever comes first goes first, and the main road goes before the side road
	if not box.siren and m.ghost <= 0:
		for k in node.size():
			var jl := _junction(id, m, path, node_i[k], node[k], e.vs, p, fwd)
			if jl < lim: lim = jl; why = "turn"; who = {}
			if node[k] > 40.0: break
	_leave(id, m, path, p, e.i)
	# stuck?
	m.ghost = maxf(0.0, m.ghost - dt)
	if m.back > 0:
		m.back -= dt
		var rear := near(p - fwd * (box.l + 2.5), 2.2).filter(func(o): return o.id != id)
		if rear.is_empty():
			e.vs = 0.0; p -= fwd * 2.4 * dt
		else: m.back = 0.0
		return _place(e, m, box, p, fwd, -2.4)
	if e.vs < 0.5 and lim < 0.8 and top > 0.8: m.stuck += dt
	else: m.stuck = maxf(0.0, m.stuck - dt * 3.0)
	if m.stuck > 2.5 and why == "car" and m.side_t <= 0: _unstick(id, m, p, way, box, others, who)
	if m.stuck > 6.0 and why == "car" and int(m.stuck * 2.0) % 12 == 0 and (not who.get("ai", false) or hash(id) > hash(who.id)): m.back = 2.2; m.stuck += 0.6
	if m.stuck > 22.0 and not main.ai.players().any(func(q): return Vector2(q.pos.x, q.pos.z).distance_to(p) < 30.0): m.ghost = 5.0; m.stuck = 0.0
	# where to steer
	var ld := clampf(e.vs * 0.6, 3.2, 13.0)
	var ai0 := clampi(int(ld / 2.5), 0, way.size() - 1)
	var aim := way[ai0] if way.size() > 0 else b
	if absf(m.shift) > 0.05:
		var da := (way[mini(ai0 + 1, way.size() - 1)] - way[maxi(ai0 - 1, 0)]).normalized(); aim += _right(da) * m.shift
	m.lim = lim; m.aim = aim
	return _move(e, m, box, p, lim, aim, fdt)

func _move(e: Dictionary, m: Dictionary, box: Dictionary, p: Vector2, lim: float, aim: Vector2, dt: float) -> bool:
	e.vs = move_toward(e.vs, maxf(lim, 0.0), dt * (4.5 if lim > e.vs else (14.0 if lim < e.vs * 0.5 else 7.0)))
	var to := aim - p
	var want := atan2(-to.x, -to.y)
	var err := absf(angle_difference(e.yaw, want))
	if to.length() > 0.2: e.yaw = rotate_toward(e.yaw, want, dt * (clampf(e.vs / 4.6, 0.0, 1.7) if err < 1.2 else e.vs / 2.6))
	if err > 0.6: e.vs = minf(e.vs, 4.0 if err < 1.2 else 2.6)
	var fwd := Vector2(-sin(e.yaw), -cos(e.yaw))
	p += fwd * e.vs * dt
	return _place(e, m, box, p, fwd, e.vs)

func _place(e: Dictionary, _m: Dictionary, box: Dictionary, p: Vector2, f: Vector2, v: float) -> bool:
	var h := clampf(box.l * 0.6, 1.0, 2.4)
	var ha := W.height(p + f * h); var hb := W.height(p - f * h)
	e.pos = Vector3(p.x, (ha + hb) / 2 + 0.1, p.y); e.pitch = atan2(ha - hb, h * 2.0)
	box.p = p; box.f = f; box.v = maxf(v, 0.0)
	return false

## The first thing standing or driving in the lane ahead, and how fast we may still go because of it.
func _ahead(p: Vector2, way: PackedVector2Array, shift: float, box: Dictionary, others: Array) -> Dictionary:
	var best := {}
	var lim := INF
	for o in others:
		var prev := p
		for k in way.size():
			var q := way[k]
			if absf(shift) > 0.05 and way.size() > 1: q += _right((way[maxi(k, 1)] - way[maxi(k, 1) - 1]).normalized()) * shift
			var d := (q - prev).normalized()
			if d == Vector2.ZERO: continue
			var r: Vector2 = o.p - q
			var fd := absf(o.f.dot(d)); var fs := absf(o.f.cross(d))
			var ol: float = o.l * fd + o.w * fs; var ow: float = o.w * fd + o.l * fs
			prev = q
			if absf(r.dot(d)) > 1.6 + (0.0 if k > 0 else 1.5) or absf(r.cross(d)) > box.w + ow + 0.35: continue
			if k == 0 and (o.p - p).dot(d) < 0: break
			var gap: float = (k + 1) * 2.5 + r.dot(d) - box.l - ol
			var away: float = maxf(0.0, o.f.dot(d)) * o.v
			var l := sqrt(away * away + 2.0 * 4.5 * (gap - 2.2 - away * 0.35)) if gap > 2.2 + away * 0.35 else (away * 0.7 if gap > 0.8 else 0.0)
			if l < lim: lim = l; best = {"lim": l, "o": o, "gap": gap}
			break
	return best

## Looks for room to one side of whatever is in the way.
func _unstick(id: String, m: Dictionary, p: Vector2, way: PackedVector2Array, box: Dictionary, others: Array, who: Dictionary) -> void:
	if who.is_empty(): return
	if who.get("ai", false) and mem.has(who.id) and mem[who.id].stuck < 15.0 and who.f.dot(box.f) > 0.3: return # it is only queueing
	var oncoming: bool = who.f.dot(box.f) < -0.3 and who.get("ai", false)
	var tries := [1.7, 2.8, -3.6, -5.0] if oncoming else [-3.4, 2.4, -5.2, 3.8, -7.0]
	for o in near(p + box.f * 26.0, 30.0): # not into the path of somebody coming the other way
		if o.id != id and o.f.dot(box.f) < -0.5 and o.v > 0.5 and (o.p - p).dot(box.f) > 0 and absf((o.p - p).cross(box.f)) < 8.0: tries = tries.filter(func(x): return x > 0)
	for sh in tries:
		var short := way.slice(0, mini(way.size(), 9))
		var hit := _ahead(p, short, sh, box, others)
		if not hit.is_empty() and hit.lim < 2.5: continue
		if way.size() > 3 and W.blocked(p, way[3] + _right((way[3] - way[2]).normalized()) * sh): continue
		m.side = sh; m.side_t = 5.5; if oncoming: m.shift = signf(sh) * 0.8
		return

func _junction(id: String, m: Dictionary, path: PackedVector2Array, i: int, dist: float, vs: float, p: Vector2, fwd: Vector2) -> float:
	if not m.jt.has(i):
		var j := W.joint_near(path[i], 2.6)
		if j.is_empty() or i < 1 or i >= path.size() - 1: m.jt[i] = null
		else:
			var din := (path[i] - path[i - 1]).normalized(); var dout := (path[i + 1] - path[i]).normalized()
			if din == Vector2.ZERO: din = dout
			var hw := 3.5; var mainroad := false; var mine := 0.0
			for arm in j.arms:
				if absf(arm[0].dot(din)) < 0.8: hw = maxf(hw, arm[1])
				else: mine = maxf(mine, arm[1])
			mainroad = mine > hw + 0.4
			m.jt[i] = {"k": Vector2i(j.p.round()), "p": j.p, "din": din, "dout": dout, "stop": hw + 5.0, "main": mainroad}
	var J: Variant = m.jt[i]
	if J == null: return INF
	var room: float = dist - J.stop - m.box.l
	if room > maxf(9.0, vs * vs / 8.0 + vs * 0.8 + 3.0): return INF
	if not queue.has(J.k): queue[J.k] = {}
	var Q: Dictionary = queue[J.k]
	if not Q.has(id): Q[id] = {"t": clock - (2.5 if J.main else 0.0), "din": J.din, "dout": J.dout, "go": false, "seen": clock, "i": i}
	var me: Dictionary = Q[id]
	me.seen = clock; me.i = i
	if me.go: return INF
	var ok := true
	var out: Vector2 = J.p + J.dout * (J.stop + m.box.l * 2.0) + _right(J.dout) * 2.5
	me.hold = near(out, 2.5).any(func(o): return o.id != id and o.v < 1.0 and not o.get("walk", false) and o.f.dot(J.dout) > -0.5) # no room on the far side
	if me.hold and clock - me.t < 25.0: ok = false
	for o in Q:
		if o == id: continue
		var u: Dictionary = Q[o]
		if not _cross(me, u): continue
		if not u.go and u.get("hold", false): continue
		if u.go or u.t < me.t or u.t == me.t and o < id: ok = false; break
	if ok: # people driving do not queue: look for them
		for o in near(J.p, 26.0):
			if o.ai or o.get("walk", false) or o.v < 1.5: continue
			var to: Vector2 = J.p - o.p; var L := to.length()
			if L < 5.0 and absf(o.f.dot(J.din)) < 0.8 or L >= 5.0 and to.normalized().dot(o.f) > 0.8 and L / o.v < 2.6 and o.f.dot(J.din) < 0.75: ok = false; break
	if ok or clock - me.t > 25.0: me.go = true; return INF
	return sqrt(2.0 * 4.0 * maxf(room, 0.0)) if room > 0.3 else 0.0

## Would these two get in each other's way?
static func _cross(a: Dictionary, b: Dictionary) -> bool:
	if a.din.dot(b.din) > 0.8: return false
	var ta: float = a.din.cross(a.dout); var tb: float = b.din.cross(b.dout) # below zero turns left
	if a.din.dot(b.din) < -0.8: return ta < -0.4 or tb < -0.4 # coming towards each other: only a left turn cuts across
	if ta > 0.4 and a.dout.dot(b.dout) < 0.8: return false # turning right into a road nobody else is heading for
	if tb > 0.4 and a.dout.dot(b.dout) < 0.8: return false
	return true

func _leave(id: String, m: Dictionary, _path: PackedVector2Array, p: Vector2, i: int) -> void:
	for k in m.jt:
		var J: Variant = m.jt[k]
		if J == null or not queue.has(J.k) or not queue[J.k].has(id): continue
		if queue[J.k][id].go:
			if i > k and p.distance_to(J.p) > J.stop + m.box.l - 1.0: queue[J.k].erase(id)
			else: queue[J.k][id].seen = clock
