extends Node
## Deterministic description of the whole world. Every peer computes the same land from the same seed.

const CELL := 100.0
const HALF := 24000.0
const R_HIGH := 0
const R_ROAD := 1
const R_DIRT := 2
const WIDTH := [15.0, 12.0, 6.5]
var sites: Array = []
var roads: Array = []
var checkpoints: Array = []   # {pos, dir, a, b}
var points: Array = []        # {kind, site, b, pos}
var cells := {}               # Vector2i -> {r: PackedInt32Array(road, seg pairs), s: PackedInt32Array}
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var n3 := FastNoiseLite.new()
var ready_done := false

func _ready() -> void:
	n1.seed = 11; n1.frequency = 0.00055; n1.fractal_octaves = 4
	n2.seed = 23; n2.frequency = 0.004; n2.fractal_octaves = 3
	n3.seed = 37; n3.frequency = 0.00028; n3.fractal_octaves = 2
	_make_sites()
	_make_roads()
	for si in sites.size(): _site_graph(sites[si])
	_build_nav()
	_find_joints()
	ready_done = true

# ------------------------------------------------------------ land shape
func weights(p: Vector2) -> PackedFloat32Array:
	var w := PackedFloat32Array([0, 0, 0, 0, 0])
	var t := 0.0
	for i in 5:
		var d: float = p.distance_squared_to(D.FACTIONS[i].center) / 1e6 + 1.0
		w[i] = 1.0 / (d * d * d)
		t += w[i]
	for i in 5: w[i] /= t
	return w

func territory(p: Vector2) -> int:
	var b := 0
	var bd := INF
	for i in 5:
		var d: float = p.distance_squared_to(D.FACTIONS[i].center)
		if d < bd: bd = d; b = i
	return b

func raw(p: Vector2, w := PackedFloat32Array()) -> float:
	if w.is_empty(): w = weights(p)
	var a := n1.get_noise_2dv(p)
	var b := n2.get_noise_2dv(p)
	var c := n3.get_noise_2dv(p)
	var h := 0.0
	if w[0] > 0.01: h += w[0] * (30.0 + a * 58.0 + b * 7.0)
	if w[1] > 0.01:
		var g := smoothstep(0.02, 0.075, absf(c))
		h += w[1] * (lerpf(5.0, 62.0 + a * 40.0, g) + roundf(b * 6.0) * 2.2)
	if w[2] > 0.01: h += w[2] * (48.0 + a * 85.0 + b * 3.0)
	if w[3] > 0.01:
		var g := smoothstep(0.012, 0.07, absf(c))
		h += w[3] * (lerpf(-5.0, 16.0 + a * 24.0, g) + b * 3.0)
	if w[4] > 0.01: h += w[4] * (6.0 + a * 14.0 + b * 9.0)
	return h

## The hills as they are seen and walked on. raw() also plans the roads, so its shape must never change; the desert's sharp steps are worn down here.
func land(p: Vector2, w := PackedFloat32Array()) -> float:
	if w.is_empty(): w = weights(p)
	var h := raw(p, w)
	if w[1] > 0.01: var x := n2.get_noise_2dv(p) * 6.0; h += w[1] * 2.2 * (x - 0.22 * sin(TAU * x) / TAU - roundf(x))
	return h

## How thick the woods are here: 0 open country, 1 deep in a wood.
func wood(p: Vector2, w := PackedFloat32Array()) -> float:
	if w.is_empty(): w = weights(p)
	if w[1] > 0.6: return 0.0
	return smoothstep(-0.02, 0.07, n2.get_noise_2dv(p * 0.42 + Vector2(3000, -1700)) + w[0] * 0.07 - w[1] - w[2] * 0.22 - w[3] * 0.05 + w[4] * 0.06)

## Hills are cut back below the path aircraft take on to the newer runways.
func _way_in(p: Vector2, h: float) -> float:
	if sites.size() < 19: return h
	for f in [5, 6, 7]:
		var l := air_local(f, p); var o := absf(l.x) - 512.0; var w := absf(l.y + 330.0)
		if o > 0.0 and o < 1700.0 and w < 260.0: h = minf(h, lerpf(base_of(f).h + maxf(0.0, o - 60.0) * 0.03 + maxf(0.0, w - 50.0) * 0.4, h, smoothstep(1300.0, 1700.0, o)))
	return h

## x height, y distance outside the nearest road edge, z road kind, w site index (or -1)
func sample(p: Vector2, wt := PackedFloat32Array()) -> Vector4:
	var h := land(p, wt)
	if p.distance_squared_to(STATION) < 4.8e6 or p.distance_squared_to(AIRPORT) < 4.8e6: h = _way_in(p, h)
	var rd := 999.0
	var kind := -1
	var site := -1
	var cell: Variant = cells.get(Vector2i((p / CELL).floor()))
	if cell != null:
		var flat := h; var near := 999.0
		for si in cell.s:
			var s: Dictionary = sites[si]
			var q: Vector2 = (p - s.c).abs() - s.half
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length()
			if d < 110.0:
				h = lerpf(s.h, h, smoothstep(6.0, 110.0, d))
				if d < near: near = d; flat = s.h
				if d <= 0.0: site = si
		var tw := 0.0
		var th := 0.0
		var mx := 0.0
		var ditch := 0.0
		var rr: PackedInt32Array = cell.r
		for i in range(0, rr.size(), 2):
			var r: Dictionary = roads[rr[i]]
			var j := rr[i + 1]
			var a: Vector2 = r.pts[j]
			var ab: Vector2 = r.pts[j + 1] - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d: float = p.distance_to(a + ab * t) - WIDTH[r.kind] / 2.0
			if d < rd: rd = d; kind = r.kind
			if d < 26.0:
				var bw := 1.0 - smoothstep(2.0, 26.0, d)
				var ww := bw * bw * bw / (0.06 + maxf(d, 0.0)) # on a road, that road decides
				tw += ww
				th += ww * lerpf(r.hs[j], r.hs[j + 1], t)
				mx = maxf(mx, bw)
		if tw > 0.0:
			h = lerpf(h, th / tw, mx)
			if kind == R_DIRT and rd > 0.6 and rd < 4.0: ditch = 0.8 * sin((rd - 0.6) / 3.4 * PI)
			h -= ditch
		if near < 12.0: h = lerpf(flat, h, smoothstep(2.0, 12.0, near))
	return Vector4(h, rd, kind, site)

func height(p: Vector2) -> float: return sample(p).x
func at(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, height(p) + up, p.y)

const LAND: Array[Color] = [Color("4e6b35"), Color("c2a068"), Color("8c9450"), Color("5d8544"), Color("46503a")]
const HEATH := Color("7d6480"); const CLIFF := Color("a8734a"); const STONE := Color("77756c"); const SHORE := Color("8a7d5a")
const STRAW := Color("8f8650"); const LUSH := Color("48682c"); const FLOOR := Color("37422a")
const YARD := Color("6f7a4c"); const SAND := Color("b59a68"); const MUD := Color("7b6245"); const TAR := Color("55564f")
func color(p: Vector2, s: Vector4, slope: float, w := PackedFloat32Array(), wd := -1.0) -> Color:
	if s.y < 1.4: return MUD if s.z == R_DIRT else TAR
	if w.is_empty(): w = weights(p)
	var c := Color(0, 0, 0)
	for i in 5: c += LAND[i] * w[i]
	var v := n2.get_noise_2dv(p * 6.0)
	c = c.lightened(clampf(v * 0.14, 0, 0.2)) if v > 0 else c.darkened(clampf(-v * 0.2, 0, 0.25))
	var green := w[0] + w[3]
	if green > 0.05: # sun-dried slopes and lush hollows
		var m := n2.get_noise_2dv(p * 0.55 + Vector2(-2100, 400)); c = c.lerp(STRAW, clampf(m * 1.7, 0.0, 0.42) * green) if m > 0 else c.lerp(LUSH, clampf(-m * 1.4, 0.0, 0.35) * green)
	c = c.lerp(FLOOR, (wood(p, w) if wd < 0.0 else wd) * 0.42)
	if w[2] > 0.5 and n2.get_noise_2dv(p * 2.0 + Vector2(900, 0)) > 0.25: c = c.lerp(HEATH, 0.45)
	if slope > 0.55: c = c.lerp(CLIFF * w[1] + STONE * (1.0 - w[1]), clampf((slope - 0.55) * 3.0, 0, 1))
	if s.x < 1.2: c = c.lerp(SHORE, 0.7)
	if s.w >= 0: c = c.lerp(YARD * (1.0 - w[1]) + SAND * w[1], 0.6)
	c.a = 1.0
	return c

# ------------------------------------------------------------ sites
func _make_sites() -> void:
	for f in 5:
		var c: Vector2 = D.FACTIONS[f].center
		_site("%s Base" % D.FACTIONS[f].name, f, "base", c, f % 4)
		var u := Vector2(1, 0) if f == 0 else -c.normalized()
		var v := Vector2(-u.y, u.x)
		_site(D.FACTIONS[f].towns[0], f, "town", c + u * 3600 + v * 800, 0 if absf(u.x) > 0.5 else 1)
		_site(D.FACTIONS[f].towns[1], f, "town", c - u * 3300 - v * 900, 2 if absf(u.x) > 0.5 else 3)
	_site("Bramblestar's Mansion", 0, "mansion", MANSION, 0)
	_site("Bramblestar's Drift Park", 0, "park", PARK, 0)
	_site("Stormwing Air Station", 0, "airbase", STATION, 1)
	_site("Thunder Island Airport", 0, "airport", AIRPORT, 0)
	for si in sites.size():
		var s: Dictionary = sites[si]
		var r := Rect2(s.c - s.half, s.half * 2).grow(115)
		_each_cell(r, func(cell): cell.s.append(si))

func _each_cell(r: Rect2, fn: Callable) -> void:
	var a := Vector2i((r.position / CELL).floor())
	var b := Vector2i((r.end / CELL).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var k := Vector2i(x, y)
			if not cells.has(k): cells[k] = {"r": PackedInt32Array(), "s": PackedInt32Array()}
			fn.call(cells[k])

static func turn(v: Vector2, q: int) -> Vector2:
	match q % 4:
		1: return Vector2(-v.y, v.x)
		2: return -v
		3: return Vector2(v.y, -v.x)
	return v

var towns := 0
func _site(nm: String, f: int, type: String, c: Vector2, q: int) -> void:
	var idx := sites.size()
	var s := {"name": nm, "fac": f, "type": type, "c": c, "q": q, "idx": idx, "buildings": [], "streets": [], "half": Vector2.ZERO}
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + idx
	var bl: Array = []
	var half: Vector2
	if type == "base":
		half = Vector2(620, 430)
		var add := func(t: String, x: Variant, street: float, south: bool):
			if x == null: bl.append([t, null]); return # finds its own spot beside a road
			var dd: float = Buildings.SIZE[t][1]
			var off := 11.0 + dd / 2.0
			bl.append([t, Vector2(x, street + (off if south else -off)), 180 if south else 0, street])
		for e in [["hq", -40], ["mess", -85], ["armoury", -125], ["hospital", 40], ["missile", 85], ["silo", 118], ["silo", 142], ["brig", 190], ["storehouse", null], ["barracks", null], ["barracks", null]]: add.call(e[0], e[1], 0.0, false)
		for e in [["storehouse", -40], ["garage", -85], ["garage", -125], ["range", -190], ["yard", 180], ["barracks", 40], ["barracks", 75], ["barracks", 110], ["barracks", null], ["storehouse", null]]: add.call(e[0], e[1], 0.0, true)
		for t in ["house", "house", "", "house"]:
			if t == "": for i in 14: bl.append(["house_l", null])
			else: for i in 9: bl.append([t, null])
		for i in 4: bl.append(["hangar", Vector2(-190 + i * 46, -226), 180, -260.0]); bl.append(["hangar", Vector2(52 + i * 46, -226), 180, -260.0])
		bl.append(["tower", Vector2(280, -240), 180, -260.0])
		if f != 0: # the same key buildings, standing where this military puts them
			for i in bl.size():
				var b: Array = bl[i]
				if b[1] == null: continue
				var part: String = "air" if b[0] in ["hangar", "tower"] else ("range" if b[0] == "range" else "core")
				var n := turn(Vector2.DOWN if b[2] == 0 else Vector2.UP, PLAN[f][part][2])
				bl[i] = [b[0], spot(f, part, b[1]), n, spot(f, part, Vector2(b[1].x, b[3])), true]
		_fill_base(s, bl, f)
	elif type == "mansion":
		half = Vector2(40, 30)
		s.streets = [[Vector2(0, 30), Vector2(0, 17.5), 9.0], [Vector2(-13, 17.5), Vector2(13, 17.5), 14.0]]
		bl.append(["mansion", Vector2(0, -4), 0, 22.0])
	elif type == "airbase":
		half = Vector2(620, 290)
		_fill_station(s, bl)
	elif type == "airport":
		half = Vector2(620, 240)
		_fill_airport(s, bl)
	elif type == "post":
		half = Vector2(36, 30)
		_fill_post(s, bl, q, POSTS[posts.size() - 1][2])
	elif type == "park":
		half = Vector2(84, 58)
		s.streets = [[Vector2(-76, 2), Vector2(76, 2), 96.0], [Vector2(0, -58), Vector2(0, -44), 9.0]]
		s.gates = [Vector2(0, -58), Vector2(0, -58)]
	else:
		half = Vector2(200, 150)
		_fill_town(s, bl, f, towns); towns += 1
	s.half = half if q % 2 == 0 else Vector2(half.y, half.x)
	for st in s.streets: st[0] = turn(st[0], q); st[1] = turn(st[1], q)
	if not s.has("gates"): s.gates = [s.streets[0][0], s.streets[0][1]]
	else: s.gates = s.gates.map(func(g): return turn(g, q))
	if s.has("lanes"):
		for l in s.lanes:
			for i in l.pts.size(): l.pts[i] = turn(l.pts[i], q)
		for i in s.circles.size(): s.circles[i] = turn(s.circles[i], q)
		if s.has("lots"): for l in s.lots: l.lp = turn(l.lp, q)
	_street_grid(s)
	for b in bl:
		var lp: Vector2 = turn(b[1], q)
		var fd := Vector2(0, 1) if b.size() > 4 or b[2] == 0 else Vector2(0, -1)
		var dep: float = Buildings.SIZE[b[0]][1] / 2.0
		var rot := deg_to_rad(b[2]) - q * PI / 2 if b.size() < 5 else 0.0
		var v: int = b[5] if b.size() > 5 else rng.randi() % 5
		var kd: Array = Buildings.get_kit(b[0], f, v).doors
		var dx: float = (kd[0].pos.x + kd[0].w / 2.0) if kd.size() > 0 and kd[0].axis == 0 else 0.0
		if b.size() > 4: # set at an angle beside a curved road: b[2] is the way the front faces, b[3] the road point
			var n: Vector2 = b[2]
			var ax := Vector2(n.y, -n.x)
			var fr: Vector2 = b[1] + ax * dx + n * (dep + 1.2)
			var din := dep - 1.4 - (8.2 if b[0] == "petrol" else 0.0)
			s.buildings.append({"type": b[0], "lp": lp, "rot": atan2(n.x, n.y) - q * PI / 2, "v": v, "front": turn(fr, q), "door": turn(b[1] + ax * dx + n * din, q), "street": _on_street(s, turn(fr, q))})
			continue
		if b[2] == 180: dx = -dx
		var o := Vector2(dx, 0)
		var sub := -4.0 + (-7.0 + 2.8) if b[0] == "petrol" else 0.0
		s.buildings.append({"type": b[0], "lp": lp, "rot": rot, "v": v, "front": turn(b[1] + o + fd * (dep + 1.2 if b[0] != "petrol" else 1.0), q), "door": turn(b[1] + o + fd * (dep - 1.4 + sub), q), "street": turn(Vector2(b[1].x + dx, b[3]), q) if type != "base" else _on_street(s, turn(b[1] + o + fd * (dep + 1.2), q))})
	s.h = maxf(raw(c), 6.0)
	if type == "airbase": s.h = 24.0 # close to the highway's level, so the way in is not a steep hill
	sites.append(s)
	for bi in s.buildings.size():
		var b: Dictionary = s.buildings[bi]
		var k := Buildings.get_kit(b.type, f, b.v)
		var xf := building_xf(s, b)
		for pt in k.points: points.append({"kind": pt.kind, "site": idx, "b": bi, "pos": xf * pt.pos})

# ------------------------------------------------------------ filling a base with roads, buildings and gear
## Ground that must stay open: runway, taxiways, helipads, motor pool, firing range, gates, flagpole.
const KEEP := [Rect2(-512, -358, 1024, 56), Rect2(-259, -310, 18, 54), Rect2(241, -310, 18, 54), Rect2(-434, -123, 128, 27), Rect2(-163, 43, 116, 34), Rect2(-227, 0, 74, 150),
	Rect2(-320, -262, 640, 14), Rect2(585, -24, 35, 48), Rect2(-620, -24, 35, 48), Rect2(-24, 398, 48, 32), Rect2(-24, -430, 48, 32), Rect2(-27, -31, 14, 14), Rect2(-494, -312, 988, 48)]

const KEEP_PART := ["air", "air", "air", "heli", "core", "range", "air", "", "", "", "", "core", "air"]

## Winding roads through control points: [width, points, zone]. Zone says what gets built along it.
const LANES := [
	[10.0, [[-620, 0], [-560, 0], [-480, 22], [-400, 30], [-320, 12], [-240, 0], [-160, 0], [0, 0], [160, 0], [205, 0], [290, -18], [380, -30], [470, -12], [560, 0], [620, 0]], "work"],
	[9.0, [[-300, -260], [-150, -260], [0, -260], [150, -260], [300, -260]], ""],
	[7.0, [[-300, -260], [-390, -264], [-490, -240], [-556, -170], [-572, -80], [-545, 2], [-565, 90], [-580, 190], [-540, 290], [-450, 350], [-330, 374], [-200, 345], [-100, 365], [-10, 340], [100, 372], [220, 350], [340, 384], [460, 360], [550, 290], [575, 180], [550, 90], [550, 0], [575, -90], [555, -190], [480, -250], [390, -266], [300, -260]], "home"],
	[9.0, [[0, 0], [0, 60], [14, 130], [40, 200], [30, 270], [-10, 340], [0, 400], [0, 430]], "home"],
	[7.0, [[0, -430], [0, -360], [0, -260], [8, -200], [0, -135], [-4, -70], [0, 0]], "work"],
	[7.0, [[-250, -260], [-264, -200], [-238, -140], [-258, -70], [-242, 0], [-250, 80], [-275, 150], [-250, 215], [-290, 290], [-200, 345]], "work"],
	[7.0, [[250, -260], [232, -200], [262, -130], [235, -60], [246, -8], [225, 60], [262, 130], [240, 200], [275, 270], [220, 350]], "work"],
	[7.0, [[-250, -100], [-180, -130], [-90, -110], [0, -135], [80, -160], [160, -125], [260, -135]], "work"],
	[7.0, [[-572, -80], [-500, -50], [-420, -66], [-340, -50], [-256, -72]], "work"],
	[7.0, [[-540, -196], [-470, -190], [-380, -160], [-300, -192], [-250, -168]], "work"],
	[7.0, [[262, -130], [340, -106], [430, -140], [500, -100], [574, -100]], "work"],
	[7.0, [[238, -190], [320, -195], [400, -218], [470, -186], [556, -188]], "work"],
	[7.0, [[226, 60], [330, 56], [410, 92], [480, 60], [552, 84]], "work"],
	[7.0, [[-272, 145], [-180, 188], [-90, 166], [26, 165]], "home"],
	[7.0, [[28, 168], [110, 138], [180, 168], [260, 128]], "home"],
	[7.0, [[258, 140], [340, 168], [430, 146], [500, 188], [575, 180]], "home"],
	[7.0, [[-268, 140], [-360, 126], [-440, 168], [-510, 140], [-576, 165]], "home"],
	[7.0, [[-268, 250], [-190, 268], [-110, 244], [-40, 276], [30, 268]], "home"],
	[7.0, [[30, 262], [110, 268], [180, 246], [258, 238]], "home"],
	[7.0, [[264, 250], [350, 246], [430, 292], [500, 262], [568, 230]], "home"],
	[7.0, [[-270, 256], [-360, 238], [-430, 282], [-500, 246], [-572, 235]], "home"],
	[6.0, [[-440, 168], [-425, 205], [-385, 212]], "home"], [6.0, [[430, 146], [448, 105], [500, 118]], "home"], [6.0, [[-420, -66], [-450, -15], [-515, -22]], "work"], [6.0, [[350, 246], [365, 312], [330, 332]], "home"], [6.0, [[-360, 238], [-372, 304], [-330, 322]], "home"],
]

## Where each part of a base stands, per military: centre x, y and quarter turns. Thunder's is the reference plan.
const ORIGIN := {"core": Vector2(22, 0), "air": Vector2.ZERO, "heli": Vector2(-370, -110), "range": Vector2(-190, 0)}
const PLAN := [
	{"core": [22, 0, 0], "air": [0, 0, 0], "heli": [-370, -110, 0], "range": [-190, 0, 0]},
	{"core": [0, 60, 0], "air": [0, 0, 0], "heli": [-475, -60, 0], "range": [-480, 0, 0], "gear": {"radar": 8, "fuel": 8, "containers": 7, "court": 3}, "work": ["office", "garage", "storehouse", "office", "classroom", "garage", "barracks"]},
	{"core": [120, -60, 2], "air": [0, 0, 2], "heli": [-450, 70, 0], "range": [-480, 0, 2], "gear": {"tents": 24, "trailers": 16, "obstacle": 7, "parking": 8, "containers": 5}, "work": ["barracks", "rec", "barracks", "storehouse", "classroom"]},
	{"core": [-330, 90, 1], "air": [0, 0, 0], "heli": [-455, -145, 0], "range": [568, 100, 1], "gear": {"containers": 22, "supply": 26, "watertower": 6, "fuel": 6, "bunker": 6}, "work": ["storehouse", "storehouse", "office", "garage", "barracks", "rec"]},
	{"core": [250, -90, 3], "air": [0, 0, 2], "heli": [482, 60, 0], "range": [-490, -378, 0], "gear": {"bunker": 28, "mast": 7, "tents": 4, "court": 2, "picnic": 6, "substation": 8}, "work": ["barracks", "office", "storehouse", "barracks", "classroom", "garage"]},
	{"air": [0, 80, 0], "heli": [-400, -52, 0]}, {"air": [0, -80, 2], "heli": [-400, -52, 0]}, {"air": [0, 150, 0], "heli": [-390, 8, 0]},
]
## Moves a point from Thunder's plan to where the same part stands in another military's base (before the base itself is turned).
func spot(f: int, part: String, v: Vector2) -> Vector2:
	var e: Array = PLAN[f][part]
	return turn(v - ORIGIN[part], e[2]) + Vector2(e[0], e[1])
## True where the runway, helipads, vehicle park, firing range or gates need open ground. p is measured before the base is turned.
func keep_clear(f: int, p: Vector2, m := 3.0) -> bool:
	for i in KEEP.size():
		var part: String = KEEP_PART[i]
		var v := p
		if part != "": var e: Array = PLAN[f][part]; v = turn(p - Vector2(e[0], e[1]), (4 - e[2]) % 4) + ORIGIN[part]
		if KEEP[i].grow(m).has_point(v) or (part == "air" and v.y < -246): return true
	return false
## Airfield paving on Thunder's plan: runway, taxiway Alpha, its four links to the runway, and the apron by the hangars.
const AIR := [Rect2(-512, -352, 1024, 44), Rect2(-478, -288, 956, 16), Rect2(-478, -308, 16, 20), Rect2(-258, -308, 16, 20), Rect2(242, -308, 16, 20), Rect2(462, -308, 16, 20), Rect2(-215, -272, 430, 26)]
## World position to airfield plan.
func air_local(f: int, p: Vector2) -> Vector2:
	var b := base_of(f)
	var e: Array = PLAN[f].air
	return turn(turn(p - b.c, (4 - b.q % 4) % 4) - Vector2(e[0], e[1]), (4 - e[2]) % 4) + ORIGIN.air
## Is a spot in a base (measured from its middle) on airfield paving?
func paved(s: Dictionary, lp: Vector2, m := 0.0) -> bool:
	for f in fields_of(s):
		var v := air_local(f, s.c + lp)
		for r in air_rects(f): if r.grow(m).has_point(v): return true
	return false
func fields_of(s: Dictionary) -> Array: return {"base": [s.fac], "airbase": [5, 6], "airport": [7]}.get(s.type, [])
## Wider aprons where bigger or more aircraft stand.
const MORE := {5: [Rect2(275, -272, 165, 62), Rect2(-440, -272, 210, 62)], 6: [Rect2(230, -272, 210, 62), Rect2(-440, -272, 210, 62)], 7: [Rect2(-215, -246, 430, 56), Rect2(262, -272, 190, 70)]}
func air_rects(f: int) -> Array: return AIR + MORE.get(f, [])
func in_base(f: int, part: String, v: Vector2) -> Vector2: return turn(spot(f, part, v), base_of(f).q)
func base_turn(f: int, part: String, q: int) -> int: return (PLAN[f][part][2] + q) % 4

## Road plans for the other militaries. A point may name a part ("core", "range"), measured on Thunder's plan.
const TAXI := [9.0, [["air", -300, -260], ["air", -150, -260], ["air", 0, -260], ["air", 150, -260], ["air", 300, -260]], ""]
const C := "core"
const RIVALS := {
	1: [ # Sky: rings and spokes around the command centre
		[10.0, [[-620, 0], [-560, 0], [-520, 0], [-480, 0], [-430, 0], [-320, 42], [C, -195, 0], [C, -130, 0], [C, 0, 0], [C, 200, 0], [C, 235, 0], [330, 40], [450, 0], [560, 0], [620, 0]], "work"], TAXI,
		[7.0, [[-300, -260], [-430, -238], [-535, -140], [-562, 0], [-545, 160], [-440, 295], [-230, 365], [0, 385], [230, 365], [440, 295], [545, 160], [562, 0], [535, -140], [430, -238], [300, -260]], "home"],
		[7.0, [[-395, 40], [-350, 190], [-210, 280], [0, 305], [210, 280], [350, 190], [400, 40], [390, -70], [300, -165], [160, -172], [0, -172], [-160, -172], [-300, -165], [-390, -70], [-395, 40]], "home"],
		[7.0, [[-290, 55], [-265, 160], [-140, 215], [0, 228], [140, 215], [265, 160], [295, 55], [260, -50], [140, -98], [0, -106], [-140, -98], [-260, -50], [-290, 55]], "work"],
		[7.0, [[0, -430], [0, -360], [0, -260], [0, -170], [-12, -60], [C, 0, 0], [C, 0, 60], [-12, 170], [0, 230], [0, 305], [0, 400], [0, 430]], "work"],
		[7.0, [[-262, 155], [-350, 210], [-440, 290]], "home"], [7.0, [[262, 155], [350, 210], [440, 290]], "home"], [7.0, [[-140, 215], [-190, 285], [-230, 362]], "home"], [7.0, [[140, 215], [190, 285], [230, 362]], "home"],
		[7.0, [[258, -52], [390, -95], [538, -130]], "work"], [7.0, [[-258, -52], [-385, -112], [-538, -130]], "work"], [7.0, [[-545, 175], [-450, 190], [-352, 185]], "home"], [7.0, [[545, 175], [450, 180], [352, 185]], "home"], [7.0, [[395, -20], [470, -60], [556, -50]], "work"],
	],
	2: [ # Wind: a few long roads that follow the lie of the moor
		[10.0, [[-620, 0], [-560, 0], [-520, 0], [-480, 0], [-435, 0], [-330, -40], [-190, -62], [C, 235, 0], [C, 200, 0], [C, 0, 0], [C, -130, 0], [C, -180, 0], [400, -76], [490, -30], [560, 0], [620, 0]], "work"], TAXI,
		[7.0, [[-556, 0], [-576, -130], [-520, -270], [-360, -335], [-170, -295], [20, -340], [200, -385], [380, -335], [520, -275], [578, -130], [560, 0]], "home"],
		[7.0, [[-385, -20], [-400, -150], [-290, -215], [-130, -185], [40, -215], [200, -245], [360, -195], [455, -130], [405, -76]], "home"],
		[7.0, [[-556, 0], [-566, 90], [-480, 152], [-330, 108], [-180, 152], [-30, 128], [120, 95], [280, 140], [420, 105], [545, 145], [560, 0]], "work"],
		[7.0, [[0, -430], [0, -360], [-30, -280], [-55, -200], [-125, -130], [-140, -62]], "home"],
		[7.0, [[142, -230], [142, -150], [C, 0, 0], [142, 30], [115, 100], [55, 170], [0, 260], [0, 360], [0, 430]], "work"],
		[7.0, [[-300, 260], [-420, 256], [-540, 205], [-566, 90]], "work"], [7.0, [[300, 260], [430, 256], [560, 215], [545, 145]], "work"],
		[7.0, [[-250, -54], [-225, 40], [-250, 130]], "work"], [7.0, [[-290, -215], [-265, -270], [-280, -325]], "home"], [7.0, [[450, -140], [510, -160], [576, -140]], "home"], [7.0, [[405, -76], [370, 20], [400, 105]], "work"], [7.0, [[300, -222], [330, -290], [300, -368]], "home"], [7.0, [[-20, -58], [-45, 40], [-30, 128]], "work"], [6.0, [[-400, -150], [-450, -205], [-430, -250]], "home"], [6.0, [[100, -228], [80, -285], [120, -300]], "home"],
	],
	3: [ # River: roads that meander side by side like a stream
		[10.0, [[-620, 0], [-560, 0], [-490, 40], [-410, 68], [C, 0, 0], [-250, 68], [-150, 20], [-20, 60], [110, 10], [240, 60], [370, 5], [480, 12], [560, 0], [620, 0]], "work"], TAXI,
		[9.0, [["air", -300, -260], [-322, -170], [C, -190, 0], [C, -130, 0], [C, 0, 0], [C, 200, 0], [C, 222, 0], [-322, 352]], "work"],
		[7.0, [[-300, -260], [-430, -242], [-545, -165], [-566, 0], [-562, 150], [-535, 290], [-430, 372], [-320, 350], [-200, 385], [-60, 350], [0, 370], [120, 388], [260, 340], [400, 382], [520, 318], [568, 210], ["range", -235, 0], ["range", -190, 0], ["range", -145, 0], [562, 0], [572, -130], [500, -235], [300, -260]], "home"],
		[7.0, [[0, -430], [0, -360], [0, -260], [20, -190], [-20, -90], [-15, 58], [30, 160], [-20, 260], [0, 370], [0, 400], [0, 430]], "work"],
		[7.0, [[-324, -165], [-220, -130], [-110, -172], [0, -120], [120, -168], [240, -120], [350, -168], [460, -112], [570, -130]], "work"],
		[7.0, [[-326, 325], [-230, 292], [-120, 232], [0, 215], [110, 255], [230, 200], [350, 250], [440, 205], [566, 215]], "home"],
		[7.0, [[-150, 20], [-175, 130], [-120, 232]], "home"], [7.0, [[240, 60], [215, 130], [230, 200]], "home"], [7.0, [[368, 5], [345, -80], [350, -168]], "work"], [7.0, [[120, -168], [90, -80], [110, 10]], "work"], [7.0, [[110, 255], [85, 320], [120, 388]], "home"], [7.0, [[350, 250], [325, 300], [345, 368]], "home"], [7.0, [[-220, -130], [-245, -40], [-215, 52]], "work"], [7.0, [[460, -112], [485, -50], [475, 12]], "work"], [7.0, [[-230, 292], [-190, 335], [-200, 385]], "home"], [6.0, [[-534, 290], [-470, 270], [-430, 300]], "home"], [6.0, [[350, 230], [365, 160], [345, 95]], "home"],
	],
	4: [ # Shadow: a tangle of loops, with a spiral only locals can follow
		[10.0, [[-620, 0], [-560, 0], [-470, -40], [-360, -10], [-250, -60], [-130, -40], [0, -80], [130, -68], [C, 0, 0], [350, -68], [440, -40], [560, 0], [620, 0]], "work"], TAXI,
		[9.0, [[242, -350], [C, 225, 0], [C, 200, 0], [C, 0, 0], [C, -130, 0], [C, -190, 0], [266, 180], [300, 260]], "work"],
		[7.0, [[300, 260], [440, 245], [560, 165], [564, 0], [578, -150], [530, -300], [400, -372], [240, -350], [100, -388], [0, -362], [-150, -392], [-300, -350], [-400, -378], ["range", -145, 0], ["range", -190, 0], ["range", -235, 0], [-578, -330], [-582, -240], [-548, -130], [-564, 0], [-578, 110], [-480, 215], [-300, 260]], "home"],
		[7.0, [[0, -430], [0, -362], [-20, -270], [20, -180], [0, -80], [-30, 40], [20, 140], [0, 260], [0, 360], [0, 430]], "work"],
		[7.0, [[-250, -60], [-150, -120], [-125, -220], [-200, -305], [-330, -300], [-415, -220], [-400, -125], [-310, -105], [-240, -165], [-262, -215], [-300, -205]], "home"],
		[7.0, [[-412, -190], [-480, -180], [-560, -170]], "home"], [7.0, [[-125, -220], [-60, -250], [-5, -232]], "home"],
		[7.0, [[-360, -10], [-385, 90], [-290, 150], [-170, 105], [-30, 40]], "work"], [7.0, [[-385, 90], [-480, 70], [-574, 90]], "work"], [7.0, [[-290, 150], [-335, 195], [-370, 246]], "work"],
		[7.0, [[8, 110], [100, 150], [175, 80], [130, -68]], "work"], [7.0, [[14, -195], [120, -230], [135, -310], [100, -388]], "home"],
		[7.0, [[440, -40], [480, -150], [420, -250], [400, -372]], "home"], [7.0, [[480, -150], [530, -165], [578, -150]], "home"], [7.0, [[440, -40], [385, 40], [395, 140], [430, 246]], "work"], [6.0, [[-170, 105], [-120, 150], [-60, 160]], "work"], [6.0, [[420, -250], [360, -300], [330, -250]], "home"],
	],
}
func _lanes_of(f: int) -> Array:
	if f == 0: return LANES
	return RIVALS[f].map(func(l): return [l[0], l[1].map(func(p):
		if p.size() == 2: return p
		var v := spot(f, p[0], Vector2(p[1], p[2]))
		return [v.x, v.y]), l[2]])

static func _curve(pts: Array, closed := false) -> PackedVector2Array:
	var c := Curve2D.new()
	c.bake_interval = 9.0
	for i in pts.size():
		var p := Vector2(pts[i][0], pts[i][1])
		var a := Vector2(pts[maxi(i - 1, 0)][0], pts[maxi(i - 1, 0)][1])
		var b := Vector2(pts[mini(i + 1, pts.size() - 1)][0], pts[mini(i + 1, pts.size() - 1)][1])
		var d := (b - a).normalized() if i > 0 and i < pts.size() - 1 else Vector2.ZERO
		c.add_point(p, -d * p.distance_to(a) * 0.35, d * p.distance_to(b) * 0.35)
	var raw_pts := c.get_baked_points() # keep a point every 9 m or so
	var out := PackedVector2Array([raw_pts[0]])
	for i in range(1, raw_pts.size() - 1): if raw_pts[i].distance_to(out[-1]) >= 8.0 and raw_pts[i].distance_to(raw_pts[-1]) > 5.0: out.append(raw_pts[i])
	out.append(raw_pts[-1])
	return out

## Corners of a rotated rectangle whose front (+z side) faces n.
static func ob(c: Vector2, w: float, d: float, n: Vector2) -> PackedVector2Array:
	var x := Vector2(n.y, -n.x) * w / 2.0
	var y := n * d / 2.0
	return PackedVector2Array([c - x - y, c + x - y, c + x + y, c - x + y])

## Finds overlaps between rotated shapes quickly.
class Shapes:
	var g := {}
	const S := 32.0
	static func box(p: PackedVector2Array) -> Rect2:
		var r := Rect2(p[0], Vector2.ZERO)
		for v in p: r = r.expand(v)
		return r
	func add(p: PackedVector2Array, tag: Variant = true) -> void:
		var r := box(p)
		for y in range(floori(r.position.y / S), floori(r.end.y / S) + 1):
			for x in range(floori(r.position.x / S), floori(r.end.x / S) + 1):
				var k := Vector2i(x, y)
				if not g.has(k): g[k] = []
				g[k].append([r, p, tag])
	func hit(p: PackedVector2Array) -> Variant:
		var r := box(p)
		for y in range(floori(r.position.y / S), floori(r.end.y / S) + 1):
			for x in range(floori(r.position.x / S), floori(r.end.x / S) + 1):
				for e in g.get(Vector2i(x, y), []):
					if e[0].intersects(r) and Geometry2D.intersect_polygons(e[1], p).size() > 0: return e[2]
		return null

func _street_grid(s: Dictionary) -> void:
	s.sg = {}
	for i in s.streets.size():
		var st: Array = s.streets[i]
		var r := Rect2(st[0], Vector2.ZERO).expand(st[1]).grow(16)
		for y in range(floori(r.position.y / 40), floori(r.end.y / 40) + 1):
			for x in range(floori(r.position.x / 40), floori(r.end.x / 40) + 1):
				var k := Vector2i(x, y)
				if not s.sg.has(k): s.sg[k] = PackedInt32Array()
				s.sg[k].append(i)

## The road or street under a point: {dir, off (sideways distance from the middle), hw (half width)}, or empty.
## along: only roads heading roughly that way.
func road_at(p: Vector2, along := Vector2.ZERO) -> Dictionary:
	var best := 1.5
	var out := {}
	var cell: Variant = cells.get(Vector2i((p / CELL).floor()))
	if cell == null: return out
	var try := func(a: Vector2, b: Vector2, hw: float) -> float:
		var d := (b - a).normalized()
		if along != Vector2.ZERO and absf(d.dot(along)) < 0.75: return best
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) - hw < best:
			best = c.distance_to(p) - hw
			out.dir = d; out.off = (p - c).dot(d.orthogonal()); out.hw = hw
		return best
	for i in range(0, cell.r.size(), 2):
		var r: Dictionary = roads[cell.r[i]]
		best = try.call(r.pts[cell.r[i + 1]], r.pts[cell.r[i + 1] + 1], r.w[cell.r[i + 1]] if r.has("w") else WIDTH[r.kind] / 2.0)
	for si in cell.s:
		var s: Dictionary = sites[si]
		if not s.has("sg"): continue
		for i in s.sg.get(Vector2i(((p - s.c) / 40.0).floor()), PackedInt32Array()): best = try.call(s.c + s.streets[i][0], s.c + s.streets[i][1], s.streets[i][2] / 2.0)
	return out

## Distance from a site-local point to the edge of the nearest road (99 when none is near). skip: a lane to ignore.
func street_gap(s: Dictionary, p: Vector2, skip := -1) -> float:
	var best := 99.0
	for i in s.sg.get(Vector2i((p / 40.0).floor()), PackedInt32Array()):
		var st: Array = s.streets[i]
		if skip >= 0 and st.size() > 3 and st[3] == skip: continue
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, st[0], st[1]).distance_to(p) - st[2] / 2.0)
	return best

func _on_street(s: Dictionary, p: Vector2) -> Vector2:
	var best := p
	var bd := 1e9
	for st in s.streets:
		var c := Geometry2D.get_closest_point_to_segment(p, st[0], st[1])
		if c.distance_squared_to(p) < bd: bd = c.distance_squared_to(p); best = c
	return best

## Roads that stop in the middle of nowhere run on to the nearest other road. Where there is none, they get a turning circle.
func _join_stubs(s: Dictionary, f: int, LN: Array) -> void:
	s.circles = []
	for li in s.lanes.size():
		for e in 2:
			var P: PackedVector2Array = s.lanes[li].pts
			var p: Vector2 = P[0] if e == 0 else P[-1]
			if absf(p.x) > 615 or absf(p.y) > 425: continue # a gate
			var out: Vector2 = (p - (P[1] if e == 0 else P[-2])).normalized()
			var best := INF; var to := Vector2.INF; var gap := INF
			for st in s.streets:
				if st[3] == li: continue
				var c := Geometry2D.get_closest_point_to_segment(p, st[0], st[1])
				gap = minf(gap, c.distance_to(p))
				for t in [st[0], c]:
					var d: float = t.distance_to(p)
					if d > 95.0: continue
					var cost: float = d * (1.7 - out.dot((t - p).normalized()))
					if cost >= best: continue
					var ok := true
					for k in range(1, 8): if keep_clear(f, p.lerp(t, k / 8.0), 6.0): ok = false; break
					if ok: best = cost; to = t
			if gap < 1.0: continue
			if to == Vector2.INF: s.circles.append(p); continue
			var ctl: Array = LN[li][1].duplicate()
			var add := [to.x, to.y]
			if e == 0: ctl.push_front(add)
			else: ctl.append(add)
			var pts := _curve(ctl)
			var other := 0 if e == 1 else pts.size() - 1
			pts[other] = P[0] if e == 1 else P[-1]
			s.lanes[li].pts = pts
			s.streets = s.streets.filter(func(st): return st[3] != li)
			for i in pts.size() - 1: if pts[i].distance_to(pts[i + 1]) > 0.05: s.streets.append([pts[i], pts[i + 1], LN[li][0], li])

## Town streets: [width, points, zone]. "main" is lined with shops near the middle; houses stand along the rest.
const TOWNS := [
	[ # a crossroads with crescents round it
		[10.0, [[-200, 0], [-140, -6], [-70, 8], [0, 0], [70, -8], [140, 6], [200, 0]], "main"],
		[8.0, [[0, -150], [-6, -90], [0, 0], [8, 80], [0, 150]], "main"],
		[7.0, [[-140, -6], [-152, -60], [-120, -104], [-62, -110], [-6, -90]], "home"], [7.0, [[-6, -90], [58, -100], [120, -96], [152, -50], [140, 6]], "home"],
		[7.0, [[140, 6], [156, 60], [118, 106], [60, 102], [8, 80]], "home"], [7.0, [[8, 80], [-50, 94], [-116, 106], [-156, 60], [-140, -6]], "home"],
	],
	[ # a village square
		[10.0, [[-200, 0], [-130, 8], [-62, -22], [0, -28], [62, -22], [130, 8], [200, 0]], "main"],
		[8.0, [[-62, -22], [-68, 8], [-46, 32], [0, 36], [46, 32], [68, 8], [62, -22]], "main"],
		[8.0, [[0, -150], [12, -92], [0, -28]], "main"], [8.0, [[0, 36], [-10, 90], [0, 150]], "main"],
		[7.0, [[-130, 8], [-160, -44], [-126, -102], [-50, -112], [12, -92]], "home"], [7.0, [[12, -92], [70, -108], [134, -98], [160, -40], [130, 8]], "home"],
		[7.0, [[130, 8], [150, 66], [104, 110], [40, 106], [-10, 90]], "home"], [7.0, [[-10, 90], [-70, 104], [-132, 104], [-158, 60], [-130, 8]], "home"],
	],
	[ # an old town whose streets never met at right angles
		[10.0, [[-200, 0], [-130, -20], [-60, -12], [0, 0], [60, 14], [130, 20], [200, 0]], "main"],
		[8.0, [[0, -150], [22, -94], [0, 0], [-22, 72], [0, 150]], "main"],
		[7.0, [[-130, -20], [-156, -72], [-100, -116], [-36, -100], [22, -94]], "home"], [7.0, [[22, -94], [84, -112], [146, -84], [162, -30], [130, 20]], "home"],
		[7.0, [[130, 20], [128, 78], [70, 106], [20, 84], [-22, 72]], "home"], [7.0, [[-22, 72], [-80, 112], [-148, 98], [-160, 36], [-130, -20]], "home"],
	],
]
func _fill_town(s: Dictionary, bl: Array, f: int, n: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7000 + n
	var mir := Vector2(-1 if n % 4 in [1, 2] else 1, -1 if (n / 2) % 2 else 1) # no two towns the same way round
	s.gates = [Vector2(-200, 0), Vector2(200, 0)]
	s.lanes = []; s.lots = []; s.props = []; s.circles = []
	for l in TOWNS[n % 3]:
		var pts := _curve(l[1].map(func(p): return [p[0] * mir.x, p[1] * mir.y]))
		for e in [0, pts.size() - 1]:
			if absf(pts[e].x) > 199 or absf(pts[e].y) > 149: continue
			var bd := 12.0; var to := pts[e]
			for st in s.streets:
				var c := Geometry2D.get_closest_point_to_segment(pts[e], st[0], st[1])
				if c.distance_to(pts[e]) < bd: bd = c.distance_to(pts[e]); to = c
			pts[e] = to
		for i in pts.size() - 1: if pts[i].distance_to(pts[i + 1]) > 0.05: s.streets.append([pts[i], pts[i + 1], l[0], s.lanes.size()])
		s.lanes.append({"pts": pts, "w": l[0], "zone": l[2]})
	var T := Shapes.new()
	for st in s.streets: T.add(ob((st[0] + st[1]) / 2, st[2] + 4.7, st[0].distance_to(st[1]) + 1.0, (st[1] - st[0]).normalized()))
	var free := func(p: PackedVector2Array) -> bool:
		for v in p: if absf(v.x) > 196 or absf(v.y) > 146: return false
		return T.hit(p) == null
	# places beside a road: [point on its middle, way out from the road, half width]
	var spots := func(zone: String, step: float, lo: float, hi: float) -> Array:
		var out := []
		for l in s.lanes:
			if zone != "" and l.zone != zone: continue
			var gone := 0.0
			for i in l.pts.size() - 1:
				var L: float = l.pts[i].distance_to(l.pts[i + 1]); var d: Vector2 = (l.pts[i + 1] - l.pts[i]) / maxf(L, 0.01)
				while gone < L:
					var p: Vector2 = l.pts[i] + d * gone
					if p.length() >= lo and p.length() <= hi: for sd in [1.0, -1.0]: out.append([p, d.orthogonal() * sd, l.w / 2.0])
					gone += step
				gone -= L
		out.sort_custom(func(a, b): return a[0].length_squared() < b[0].length_squared())
		return out
	var centre: Array = spots.call("main", 2.0, 8.0, 118.0)
	var at := {}
	var build := func(t: String, l: Array, from: int, back: float, v: int) -> int:
		var z: Array = Buildings.SIZE[t]
		for i in range(from, l.size()):
			var sp: Array = l[i]
			var c: Vector2 = sp[0] + sp[1] * (sp[2] + back + z[1] / 2.0)
			if not free.call(ob(c, z[0] + 1.9, z[1] + 1.9, -sp[1])): continue
			T.add(ob(c, z[0], z[1], -sp[1]))
			var ax := Vector2(-sp[1].y, sp[1].x)
			if back > 2.6: T.add(ob(sp[0] + ax * Buildings.DOOR_X.get(t, 0.0) + sp[1] * (sp[2] + back / 2.0), 3.0, back, -sp[1]))
			bl.append([t, c, -sp[1], sp[0], true, v])
			return i + 1
		return -1
	var big := ["store", "gunshop", "bank", "diner", "police", "furniture", "cinema", "flats", "flats"]
	for i in range(big.size() - 1, 0, -1): var j := r.randi_range(0, i); var t0: String = big[i]; big[i] = big[j]; big[j] = t0
	big.push_front("townhall")
	var small := r.randi() % 5
	for t in big: # a big building, then a little shop, then the next
		at[t] = build.call(t, centre, at.get(t, 0), 4.6, r.randi() % 5)
		if at[t] < 0: push_error("no room for %s in %s" % [t, s.name])
		if at.get("s", 0) >= 0: at.s = build.call("shopflat", centre, at.get("s", 0), 4.6, small % 5); small += 1
	var wide: Array = spots.call("", 5.0, 50.0, 190.0)
	for t in ["dealer", "petrol", "firehouse", "church", "school"]:
		if build.call(t, wide, 0, 3.4 if t == "petrol" else 6.0, r.randi() % 5) < 0: push_error("no room for %s in %s" % [t, s.name])
	var put := func(k: String, p: Vector2, nn: Vector2, m := 0.4) -> bool:
		var z: Array = BaseKit.F[k]
		if not free.call(ob(p, z[0] + m, z[1] + m, nn)): return false
		T.add(ob(p, z[0], z[1], nn)); s.props.append({"k": k, "lp": turn(p, s.q), "rot": atan2(nn.x, nn.y) - s.q * PI / 2})
		return true
	if n % 3 == 1: # the square
		for e in [["fountain", 0, 4], ["bandstand", -26, 4], ["stall", 14, 0], ["stall", 20, 0], ["stall", 26, 0], ["stall", 17, 9], ["stall", 23, 9], ["bench", -7, 4], ["bench", 7, 4], ["streettree", -14, -8], ["streettree", -14, 14], ["streettree", 34, 5], ["streettree", -38, 5], ["flowerbed", 0, 13], ["flowerbed", 0, -6]]:
			put.call(e[0], Vector2(e[1] * mir.x, e[2] * mir.y), Vector2.DOWN)
	var beside: Array = spots.call("", 4.0, 25.0, 175.0)
	for e in [["parking", 2, 20.0], ["park", 1, 40.0], ["playground", 1, 60.0], ["court", 1, 90.0]]:
		var left: int = e[1]
		for sp in beside:
			if left == 0: break
			if sp[0].length() < e[2]: continue
			for far in [2.7, 5.0, 8.0]: if put.call(e[0], sp[0] + sp[1] * (sp[2] + far + BaseKit.F[e[0]][1] / 2.0), -sp[1]): left -= 1; break
	for i in 30: # more small shops until the high street is full, up to a point
		if at.s < 0 or i > 13: break
		at.s = build.call("shopflat", centre, at.s, 4.6, small % 5); small += 1
	# houses, each with its own garden and drive
	for sp in spots.call("", 3.0, 40.0, 300.0):
		if r.randf() < 0.12: continue
		var t := "estate" if r.randf() < 0.35 else "townhouse"
		var z: Array = Buildings.SIZE[t]
		var w: float = z[0] + 8.0; var d: float = 5.3 + z[1] + 9.0
		var c := Vector2.INF; var far := 0.0
		for o in [2.4, 3.6, 5.2]: # further back on the inside of a bend
			var cc: Vector2 = sp[0] + sp[1] * (sp[2] + o + d / 2.0)
			if free.call(ob(cc, w, d, -sp[1])): c = cc; far = o - 2.4; break
		if c == Vector2.INF: continue
		T.add(ob(c, w, d, -sp[1]))
		var side := 1.0 if r.randf() < 0.5 else -1.0
		var ax := Vector2(-sp[1].y, sp[1].x)
		s.lots.append({"lp": c, "rot": atan2(-sp[1].x, -sp[1].y) - s.q * PI / 2, "w": w, "d": d, "side": side, "door": Buildings.DOOR_X[t] - side * 2.0, "seed": r.randi(), "far": far, "car": r.randf() < 0.55})
		bl.append([t, c - ax * side * 2.0 - sp[1] * (d / 2.0 - 5.3 - z[1] / 2.0), -sp[1], sp[0], true])
	# lamps, trees, benches and the rest between the kerb and the shop fronts
	for li in s.lanes.size():
		var l: Dictionary = s.lanes[li]
		var gone := 7.0; var c = li
		for i in l.pts.size() - 1:
			var L: float = l.pts[i].distance_to(l.pts[i + 1]); var dd: Vector2 = (l.pts[i + 1] - l.pts[i]) / maxf(L, 0.01)
			while gone < L:
				var p: Vector2 = l.pts[i] + dd * gone
				var town: bool = l.zone == "main" and p.length() < 118.0
				for sd in [1.0, -1.0]:
					var o: Vector2 = dd.orthogonal() * sd
					var k: String = ["lamp", "streettree", "bench", "lamp", "bin", "streettree", "cafeset", "planter", "lamp", "postbox", "bikes", "planter", "busstop"][c % 13] if town else ["lamp", "", "streettree", "", "", "streettree", "", "bin"][c % 8]
					c += 1
					if k != "": put.call(k, p + o * (l.w / 2.0 + 2.55 + BaseKit.F[k][1] / 2.0), -o, 0.1)
				gone += 6.5 if town else 9.0
			gone -= L
	for b in bl.duplicate(): # yards behind the shops
		if b[0] in ["townhouse", "estate"]: continue
		var z: Array = Buildings.SIZE[b[0]]; var ax := Vector2(b[2].y, -b[2].x)
		for i in 3: put.call(["bin", "crates", "acunit", "pallets", "genset"][r.randi() % 5], b[1] - b[2] * (z[1] / 2.0 + 1.9) + ax * r.randf_range(-0.4, 0.4) * z[0], -b[2])

# ------------------------------------------------------------ the air station and the airport
func _lay(s: Dictionary, l: Array) -> void:
	s.lanes = []; s.circles = []
	for li in l.size():
		var pts := _curve(l[li][1])
		for i in pts.size() - 1: s.streets.append([pts[i], pts[i + 1], l[li][0], li])
		s.lanes.append({"pts": pts, "w": l[li][0], "zone": "work"})

## Marks everything already placed, then sets out gear: want is [[kind, x, y, facing y]], more is [[kind, how many]] found places for.
func _dress(s: Dictionary, bl: Array, half: Vector2, want: Array, more: Array, seed_: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed_
	var T := Shapes.new()
	for f in ([5, 6] if s.type == "airbase" else [7]):
		for a in air_rects(f): var c := spot(f, "air", a.get_center()); T.add(ob(c, a.size.x + 14, a.size.y + 14, Vector2.DOWN))
		T.add(ob(spot(f, "air", Vector2(0, -312)), 1010, 100, Vector2.DOWN))
		T.add(ob(spot(f, "heli", Vector2(-372, -110)), 128, 27, Vector2.DOWN))
	for st in s.streets: T.add(ob((st[0] + st[1]) / 2, st[2] + 6.2, st[0].distance_to(st[1]) + 1.0, (st[1] - st[0]).normalized()))
	for b in bl:
		var z: Array = Buildings.SIZE[b[0]]
		T.add(ob(b[1], z[0] + 3, z[1] + 3, Vector2.DOWN)); T.add(ob(Vector2(b[1].x, (b[1].y + b[3]) / 2.0), 6 if b[0] != "hangar" else 26, absf(b[1].y - b[3]), Vector2.DOWN))
	s.props = []
	var put := func(k: String, p: Vector2, n: Vector2) -> bool:
		var z: Array = BaseKit.F[k]
		if absf(p.x) > half.x - 9.0 or absf(p.y) > half.y - 9.0 or T.hit(ob(p, z[0] + 0.5, z[1] + 0.5, n)) != null: return false
		T.add(ob(p, z[0], z[1], n))
		s.props.append({"k": k, "lp": turn(p, s.q), "rot": atan2(n.x, n.y) - s.q * PI / 2}); return true
	for e in want: if not put.call(e[0], Vector2(e[1], e[2]), Vector2(0, e[3])): push_error("no room for %s at %s, %s in %s" % [e[0], e[1], e[2], s.name])
	for b in bl:
		var l: Array = BaseKit.BESIDE.get(b[0], [])
		var z: Array = Buildings.SIZE[b[0]]; var n := Vector2.DOWN if b[2] == 0 else Vector2.UP
		if l.is_empty(): continue
		for i in 8:
			var k: String = l[r.randi() % l.size()]; var gap: float = 1.9 + BaseKit.F[k][1] / 2.0
			if i % 3 == 0: put.call(k, b[1] + Vector2(r.randf_range(-0.42, 0.42) * z[0], 0) - n * (z[1] / 2.0 + gap), -n)
			elif b[0] != "terminal" and b[0] != "hangar": var sd := -1.0 if r.randf() < 0.5 else 1.0; put.call(k, b[1] + Vector2(sd * (z[0] / 2.0 + gap), r.randf_range(-0.4, 0.4) * z[1]), Vector2(sd, 0))
	for e in more:
		var left: int = e[1]
		for i in 200:
			if left == 0: break
			if put.call(e[0], Vector2(r.randf_range(-half.x, half.x), r.randf_range(-half.y, half.y)), [Vector2.DOWN, Vector2.UP][r.randi() % 2]): left -= 1

## Two parallel runways with the hangars back to back, and a street of workshops and barracks down the middle.
func _fill_station(s: Dictionary, bl: Array) -> void:
	s.gates = [Vector2(-620, 0), Vector2(620, 0)]
	_lay(s, [[10.0, [[-620, 0], [-300, 0], [0, 0], [300, 0], [620, 0]]], [9.0, [[0, 0], [0, -84], [0, -180]]], [9.0, [[0, 0], [0, 84], [0, 180]]],
		[7.0, [[-230, 0], [-230, -60], [-230, -84], [-206, -100], [-120, -100], [0, -100]]], [7.0, [[230, 0], [230, -60], [230, -84], [206, -100], [120, -100], [0, -100]]],
		[7.0, [[-230, 0], [-230, 60], [-230, 84], [-206, 100], [-120, 100], [0, 100]]], [7.0, [[230, 0], [230, 60], [230, 84], [206, 100], [120, 100], [0, 100]]],
		[9.0, [[-216, -180], [-100, -180], [0, -180], [100, -180], [280, -180]]], [9.0, [[-280, 180], [-100, 180], [0, 180], [100, 180], [216, 180]]]])
	for i in 8:
		var x: float = -190.0 + i * 46 if i < 4 else 52.0 + (i - 4) * 46
		bl.append(["hangar", Vector2(x, -146), 180, -180.0]); bl.append(["hangar", Vector2(-x, 146), 0, 180.0])
	bl.append(["tower", Vector2(252, -160), 180, -180.0])
	for e in [["office", -40], ["mess", -80], ["barracks", -125], ["barracks", -165], ["hospital", 45], ["garage", 90], ["storehouse", 130], ["firehouse", 170]]: bl.append([e[0], Vector2(e[1], -12.0 - Buildings.SIZE[e[0]][1] / 2.0), 0, 0.0])
	for e in [["office", 40], ["classroom", 80], ["barracks", 125], ["barracks", 165], ["rec", -40], ["armoury", -80], ["storehouse", -125], ["garage", -165]]: bl.append([e[0], Vector2(e[1], 12.0 + Buildings.SIZE[e[0]][1] / 2.0), 180, 0.0])
	_dress(s, bl, Vector2(620, 290), [["parade", -320, 40, -1], ["parking", 300, 24, -1], ["parking", 300, -24, 1], ["fuel", 400, -60, 1], ["fuel", 430, -60, 1], ["fuel", 400, 60, -1], ["fuel", 430, 60, -1], ["radar", 520, -70, 1], ["radar", 545, 70, -1], ["watertower", -530, 60, 1], ["monument", -265, -30, 1]],
		[["bunker", 10], ["supply", 16], ["containers", 10], ["tents", 8], ["trailers", 8], ["mast", 3], ["court", 2], ["substation", 3], ["picnic", 4], ["obstacle", 1]], 7117)

func _fill_airport(s: Dictionary, bl: Array) -> void:
	s.gates = [Vector2(0, 240)]
	_lay(s, [[10.0, [[0, 240], [0, 180], [0, 120], [0, 16]]], [9.0, [[-250, 16], [-120, 16], [0, 16], [120, 16], [360, 16]]], [7.0, [[-250, 16], [-250, 60], [-250, 104], [-230, 120], [-120, 120], [0, 120]]], [7.0, [[230, 16], [230, 60], [230, 104], [210, 120], [120, 120], [0, 120]]], [8.0, [[360, 16], [410, 12], [430, -30], [420, -64], [392, -70], [346, -70], [300, -70], [236, -52]]]])
	bl.append(["terminal", Vector2(0, -8 - Buildings.SIZE.terminal[1] / 2.0), 0, 16.0])
	bl.append(["tower", Vector2(236, -24), 180, -52.0])
	for x in [300, 346, 392]: bl.append(["hangar", Vector2(x, -36), 180, -70.0])
	for e in [["firehouse", -150], ["storehouse", -190], ["petrol", 270]]: bl.append([e[0], Vector2(e[1], 16.0 + (11.0 + Buildings.SIZE[e[0]][1] / 2.0) * (-1 if e[0] != "petrol" else 1)), 0 if e[0] != "petrol" else 180, 16.0])
	for e in [["flats", -60], ["flats", -100], ["diner", 60], ["store", 100], ["office", 140]]: bl.append([e[0], Vector2(e[1], 120.0 + 10.0 + Buildings.SIZE[e[0]][1] / 2.0), 180, 120.0])
	var w := [["fountain", 0, 6.4, 1]] if false else []
	for y in [44, 66, 88]: for x in [-200, -165, -130, -95, -60, -28, 28, 60, 95, 130, 165, 198]: w.append(["parking", x, y, -1 if y == 44 else 1])
	for x in [-70, -40, 40, 70]: w.append(["busstop", x, 3.0, 1])
	_dress(s, bl, Vector2(620, 240), w, [["containers", 4], ["fuel", 3], ["picnic", 3], ["radar", 2], ["substation", 1], ["streettree", 60], ["flowerbed", 14], ["hedge", 30]], 7118)

## Where town buildings stood before the towns were rebuilt, so that homes bought in an old save can be moved across.
func old_town(si: int) -> Array:
	var s: Dictionary = sites[si]; var out := []
	var rng := RandomNumberGenerator.new(); rng.seed = 100 + si
	for i in 6: rng.randi_range(0, 6 - i)
	for i in 7: out.append(["shop", Vector2.ZERO, 0])
	for x in [-60, -20, 85, 125]: out.append(["townhouse", Vector2(x, 17), 180])
	for st in [-80.0, 80.0]:
		for i in 12:
			var x: float = -145.0 + i * 26.0
			if absf(x) < 13: continue
			out.append(["estate" if rng.randf() < 0.35 else "townhouse", Vector2(x, st + signf(st) * 13.0), 180 if st > 0 else 0])
	return out.map(func(e): var p := turn(e[1], s.q); return {"type": e[0], "xf": Transform3D(Basis(Vector3.UP, deg_to_rad(e[2]) - s.q * PI / 2), Vector3(s.c.x + p.x, s.h + 0.12, s.c.y + p.y))})

func _fill_base(s: Dictionary, bl: Array, f: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5000 + f
	s.gates = [Vector2(-620, 0), Vector2(620, 0)]
	s.lanes = []
	var LN := _lanes_of(f)
	for li in LN.size():
		var pts := _curve(LN[li][1])
		for e in [0, pts.size() - 1]: # join each end onto the road it meets
			var bd := 26.0
			var to := pts[e]
			for st in s.streets:
				var c := Geometry2D.get_closest_point_to_segment(pts[e], st[0], st[1])
				if c.distance_to(pts[e]) < bd: bd = c.distance_to(pts[e]); to = c
			pts[e] = to
		for i in pts.size() - 1: if pts[i].distance_to(pts[i + 1]) > 0.05: s.streets.append([pts[i], pts[i + 1], LN[li][0], li])
		s.lanes.append({"pts": pts, "w": LN[li][0], "zone": LN[li][2]})
	_join_stubs(s, f, LN)
	var T := Shapes.new()
	for i in KEEP.size():
		var part: String = KEEP_PART[i]
		var k: Rect2 = KEEP[i]
		T.add(ob(k.get_center() if part == "" else spot(f, part, k.get_center()), k.size.x, k.size.y, Vector2.DOWN if part == "" else turn(Vector2.DOWN, PLAN[f][part][2])))
	for c in s.circles: T.add(ob(c, 24, 24, Vector2.DOWN))
	for st in s.streets: T.add(ob((st[0] + st[1]) / 2, st[2] + 6.2, st[0].distance_to(st[1]) + 1.0, (st[1] - st[0]).normalized()))
	for b in bl:
		if b[1] == null: continue
		var z: Array = Buildings.SIZE[b[0]]
		var n: Vector2 = b[2] if b.size() > 4 else Vector2.DOWN
		var road: Vector2 = b[3] if b.size() > 4 else Vector2(b[1].x, b[3])
		T.add(ob(b[1], z[0] + 3, z[1] + 3, n))
		T.add(ob((b[1] + road) / 2, 6, b[1].distance_to(road), n))
	var free := func(p: PackedVector2Array) -> bool:
		for v in p: if absf(v.x) > 606 or absf(v.y) > 418: return false
		return T.hit(p) == null
	# every place along a road where something could stand
	var spots := {"work": [], "home": []}
	for l in s.lanes:
		if l.zone == "": continue
		for side in [1.0, -1.0]:
			for i in l.pts.size() - 1:
				var n: Vector2 = (l.pts[i + 1] - l.pts[i]).orthogonal().normalized() * side
				for h in [0.0, 0.5]: spots[l.zone].append([l.pts[i].lerp(l.pts[i + 1], h), n, l.w / 2.0])
	var place := func(t: String, sp: Array) -> Variant:
		var z: Array = Buildings.SIZE[t]
		var gap: float = sp[2] + r.randf_range(6.0, 9.5)
		var c: Vector2 = sp[0] + sp[1] * (gap + z[1] / 2.0)
		if not free.call(ob(c, z[0] + 4.5, z[1] + 4.0, -sp[1])): return null
		T.add(ob(c, z[0] + 3, z[1] + 3, -sp[1]))
		T.add(ob(sp[0] + sp[1] * (sp[2] + gap) / 2, 5, gap - sp[2], -sp[1]))
		return [t, c, -sp[1], sp[0], true]
	var used := {}
	for bi in bl.size(): # the original houses, barracks and stores find a spot first
		if bl[bi][1] != null: continue
		var zone := "home" if bl[bi][0].begins_with("house") else "work"
		var from: int = used.get(zone, 0)
		for i in range(from, spots[zone].size()):
			var got: Variant = place.call(bl[bi][0], spots[zone][i])
			if got != null: bl[bi] = got; used[zone] = i + 1; break
		if bl[bi][1] == null: push_error("no room for " + bl[bi][0])
	var kinds := {"work": ["office", "barracks", "storehouse", "classroom", "garage", "rec", "office", "storehouse"], "home": ["house", "house", "house_l", "house", "house_l", "rec"]}
	if PLAN[f].has("work"): kinds.work = PLAN[f].work
	var shop := false
	for zone in ["work", "home"]:
		for sp in spots[zone]:
			if r.randf() < 0.6: continue # leaves gardens, trees and gear between buildings
			var t: String = kinds[zone][r.randi() % kinds[zone].size()]
			if zone == "home" and not shop: t = "store"
			var got: Variant = place.call(t, sp)
			if got != null: bl.append(got); shop = shop or t == "store"
	# gear and set pieces
	s.props = []
	var put := func(k: String, p: Vector2, n: Vector2) -> bool:
		var z: Array = BaseKit.F[k]
		if not free.call(ob(p, z[0] + 0.5, z[1] + 0.5, n)): return false
		T.add(ob(p, z[0], z[1], n))
		s.props.append({"k": k, "lp": turn(p, s.q), "rot": atan2(n.x, n.y) - s.q * PI / 2})
		return true
	for c in [Vector2(-600, -410), Vector2(600, -410), Vector2(-600, 410), Vector2(600, 410), Vector2(-600, 210), Vector2(600, 210), Vector2(-600, -200), Vector2(600, -200), Vector2(-300, 412), Vector2(300, 412), Vector2(-40, 412), Vector2(40, 412)]: put.call("tower", c, Vector2.DOWN)
	put.call("parade", Vector2(-60, 122), Vector2.DOWN); put.call("monument", Vector2(16, -20), Vector2.DOWN)
	for e in [["parade", 1], ["parking", 14], ["court", 6], ["tents", 9], ["obstacle", 4], ["trailers", 9], ["containers", 11], ["fuel", 4], ["supply", 16], ["substation", 5], ["picnic", 18], ["radar", 4], ["monument", 3], ["watertower", 3], ["mast", 3], ["bunker", 14]]:
		var left: int = PLAN[f].get("gear", {}).get(e[0], e[1])
		for i in 260:
			if left == 0: break
			var p := Vector2(r.randf_range(-600, 600), r.randf_range(-300, 412))
			var st: Array = s.streets[r.randi() % s.streets.size()]
			if put.call(e[0], p, (st[1] - st[0]).normalized().rotated(PI / 2 * (r.randi() % 4))): left -= 1
	for b in bl:
		if not BaseKit.BESIDE.has(b[0]): continue
		var l: Array = BaseKit.BESIDE[b[0]]
		var z: Array = Buildings.SIZE[b[0]]
		var n: Vector2 = b[2] if b.size() > 4 else (Vector2.DOWN if b[2] == 0 else Vector2.UP)
		var ax := Vector2(n.y, -n.x)
		for i in 9:
			var k: String = l[r.randi() % l.size()]
			var gap: float = 1.9 + BaseKit.F[k][1] / 2.0
			var along := r.randf_range(-1, 1)
			if r.randf() < 0.42: put.call(k, b[1] + ax * along * (z[0] / 2.0 - 1) + n * (z[1] / 2.0 + gap), n)
			elif r.randf() < 0.7:
				var sd := -1.0 if r.randf() < 0.5 else 1.0
				put.call(k, b[1] + ax * sd * (z[0] / 2.0 + gap) + n * along * (z[1] / 2.0 - 1), ax * sd)
			else: put.call(k, b[1] + ax * along * (z[0] / 2.0 - 1) - n * (z[1] / 2.0 + gap), -n)

func building_xf(s: Dictionary, b: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, b.rot), Vector3(s.c.x + b.lp.x, s.h + 0.12, s.c.y + b.lp.y))

## Whether a vehicle of radius r fits at p: dry, fairly level and clear of buildings, props and the mansion's helipad.
func open_spot(p: Vector2, r: float) -> bool:
	var h := height(p)
	if h < 0.6: return false
	for o in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]: if absf(height(p + o) - h) > 0.12 * r + 0.3: return false
	for s in sites:
		var l: Vector2 = p - s.c
		if absf(l.x) > s.half.x + 20 or absf(l.y) > s.half.y + 20: continue
		for b in s.buildings:
			var z: Array = Buildings.SIZE[b.type]
			var q: Vector2 = (l - b.lp).rotated(b.rot)
			if absf(q.x) < z[0] / 2.0 + r + 1.0 and absf(q.y) < z[1] / 2.0 + r + (4.0 if s.type == "mansion" else 1.0): return false
		if s.has("lots"): for o in s.lots: if o.lp.distance_to(l) < minf(o.w, o.d) / 2.0 + r: return false
		for o in s.get("props", []): if o.lp.distance_to(l) < Vector2(BaseKit.F[o.k][0], BaseKit.F[o.k][1]).length() / 2.0 + r: return false
		if s.type == "base" and (absf(absf(l.x) - s.half.x) < r + 2 or absf(absf(l.y) - s.half.y) < r + 2): return false
	return true

const PAD := Vector2(-28, -8) # Bramblestar's helipad, measured from the middle of the mansion's grounds
## Where Bramblestar's own machines are kept: [model, position, yaw].
func garage() -> Array:
	var s: Dictionary = sites[15]
	var out := []
	var i := 0
	for m in ["Corsa Nera S", "Toro Furia", "Vantiro GT", "Manta 427", "Marlowe Estate"]: out.append([m, Vector3(s.c.x + [-6.5, 6.5, 11.5, -11.5, -16.5][i], s.h + 0.2, s.c.y + 14.6), PI]); i += 1
	out.append(["Executive helicopter", Vector3(s.c.x + PAD.x, s.h + 0.25, s.c.y + PAD.y), PI])
	return out

## Airfields count on past the five militaries: 5 and 6 are the two sides of the air station, 7 is the island's airport.
const FIELDS := 8
func base_of(f: int) -> Dictionary: return sites[f * 3] if f < 5 else sites[17 if f < 7 else 18]
func air_name(f: int) -> String: return D.FACTIONS[f].name if f < 5 else ("Stormwing" if f < 7 else "Island")
## Whose airfield it is. The airport belongs to nobody and takes everyone.
func owner_of(f: int) -> int: return f if f < 5 else (0 if f < 7 else -1)
func welcome(f: int, fac: int) -> bool: return owner_of(f) < 0 or G.allied(owner_of(f), fac)
## Middle of an airfield's flight line, for working out which one is closest.
func field_mid(f: int) -> Vector2: return base_of(f).c + (Vector2.ZERO if f < 5 else in_base(f, "air", Vector2(0, -262)))
## The airfield a machine belongs to, from where it is parked.
func field_at(p: Vector2, fac: int) -> int:
	for f in [5, 6, 7]:
		var l := air_local(f, p)
		if absf(l.x) < 560.0 and l.y > -360.0 and l.y < -200.0: return f
	return fac

func find_points(kind: String, site := -1) -> Array:
	return points.filter(func(p): return p.kind == kind and (site < 0 or p.site == site))

func nearest_point(kinds: Array, pos: Vector3, r: float) -> Dictionary:
	var best := {}
	var bd := r
	for p in points:
		if kinds.is_empty() or p.kind in kinds:
			var d: float = p.pos.distance_to(pos)
			if d < bd: bd = d; best = p
	return best

## The mansion stands on its own hill outside Thunder's base.
const MANSION := Vector2(-900, 760)
## A wide open patch of tarmac down the drive from the mansion, for sliding cars about. One very wide street, to everything else.
const PARK := Vector2(-738, 996)
## Thunder's big air station, just south-east of the base, and the airport outside Fourtrees.
const STATION := Vector2(1250, 1000)
const AIRPORT := Vector2(3250, 0)

# ------------------------------------------------------------ roads
func _gate(s: Dictionary, dir: Vector2) -> Array:
	var o := Vector2(signf(dir.x), 0) if absf(dir.x) > absf(dir.y) else Vector2(0, signf(dir.y))
	return [s.c + o * s.half, o]

func _road(a: Vector2, da: Vector2, b: Vector2, db: Vector2, kind: int, ha: float, hb: float, amp: float) -> int:
	var p := PackedVector2Array([a, a + da * 60])
	var s := a + da * 130
	var e := b + db * 130
	var L := s.distance_to(e)
	var n := maxi(2, int(L / 45.0))
	var sweep := minf(L * 0.2, 900.0) if absf(da.angle_to(e - s)) > 0.4 else 0.0
	var side := (e - s).normalized().orthogonal()
	for i in n + 1:
		var t := float(i) / n
		var env := smoothstep(0.0, 0.18, t) * smoothstep(1.0, 0.82, t)
		var q := s.lerp(e, t) if sweep == 0.0 else s.bezier_interpolate(s + da * sweep, e + db * sweep, e, t)
		var bend := sin(t * PI * maxf(1.0, roundf(L / 1500.0)) + ha) * amp * 0.45 + n1.get_noise_2d(t * L * 0.9, ha * 31.0 + b.x) * amp * 0.8
		p.append(q + side * bend * env)
	p.append(b + db * 60); p.append(b)
	return _add_road(p, kind, ha, hb, false)

func _add_road(p: PackedVector2Array, kind: int, ha: float, hb: float, loop: bool, lie := false) -> int:
	var hs := PackedFloat32Array()
	for q in p: hs.append(maxf(height(q) if kind == R_DIRT or lie else raw(q), 3.0))
	var n := hs.size()
	if not loop: hs[0] = ha; hs[1] = ha; hs[n - 1] = hb; hs[n - 2] = hb
	for k in (24 if kind != R_DIRT else 8):
		var o := hs.duplicate()
		for i in range(0 if loop else 2, n if loop else n - 2): hs[i] = (o[(i - 1 + n) % n] + o[i] * 2.0 + o[(i + 1) % n]) / 4.0
	if loop: p.append(p[0]); hs.append(hs[0])
	if kind != R_DIRT: # round off the corners: a point every 15 m or so along a smooth curve
		var sp := PackedVector2Array([p[0]])
		var sh := PackedFloat32Array([hs[0]])
		for i in p.size() - 1:
			var j := maxi(i - 1, 0)
			var k := mini(i + 2, p.size() - 1)
			var m := maxi(1, ceili(p[i].distance_to(p[i + 1]) / 15.0))
			var ta := (p[i + 1] - p[j]).normalized() * p[i].distance_to(p[i + 1])
			var tb := (p[k] - p[i]).normalized() * p[i].distance_to(p[i + 1])
			for q in range(1, m + 1):
				var t := float(q) / m
				sp.append(p[i].bezier_interpolate(p[i] + ta / 3.0, p[i + 1] - tb / 3.0, p[i + 1], t)); sh.append(cubic_interpolate(hs[i], hs[i + 1], hs[j], hs[k], t))
		p = sp; hs = sh
	var ri := roads.size()
	roads.append({"pts": p, "hs": hs, "kind": kind, "loop": loop})
	for i in p.size() - 1:
		var r := Rect2(p[i], Vector2.ZERO).expand(p[i + 1]).grow(36)
		_each_cell(r, func(cell): cell.r.append_array(PackedInt32Array([ri, i])))
	return ri

func _link(sa: Dictionary, sb: Dictionary, kind: int, amp: float, da := Vector2.ZERO, db := Vector2.ZERO) -> int:
	var ga := _gate(sa, da if da != Vector2.ZERO else sb.c - sa.c)
	var gb := _gate(sb, db if db != Vector2.ZERO else sa.c - sb.c)
	return _road(ga[0], ga[1], gb[0], gb[1], kind, sa.h, sb.h, amp)

func _make_roads() -> void:
	var th: Dictionary = sites[0]
	var X := Vector2(1, 0)
	_link(th, sites[1], R_HIGH, 160, X, -X); _link(th, sites[2], R_HIGH, 160, -X, X)
	var border := []
	for f in range(1, 5):
		var b: Dictionary = sites[f * 3]
		var t1: Dictionary = sites[f * 3 + 1]
		var t2: Dictionary = sites[f * 3 + 2]
		var u: Vector2 = -b.c.normalized()
		_link(b, t1, R_HIGH, 170, u, -u); _link(b, t2, R_ROAD, 200, -u, u)
		var from: Dictionary = sites[1] if f == 1 else (sites[2] if f == 2 else th)
		border.append([_link(from, t1, R_HIGH, 420, -u, u), f])
	for pr in [[1, 3], [3, 2], [2, 4], [4, 1]]:
		var a: Dictionary = sites[pr[0] * 3]
		var b: Dictionary = sites[pr[1] * 3]
		var da := Vector2(0, signf(b.c.y)) if a.c.y == 0 else Vector2(signf(b.c.x), 0)
		var db := Vector2(0, signf(a.c.y)) if b.c.y == 0 else Vector2(signf(a.c.x), 0)
		_link(a, b, R_ROAD, 420, da, db)
	for f in 5:
		for ring in [2250.0, 6400.0]:
			var p := PackedVector2Array()
			var n := int(TAU * ring / 42.0)
			for i in n:
				var a := TAU * i / n
				var d := Vector2(cos(a), sin(a))
				var wob: float = n1.get_noise_2dv(d * 2600.0 + Vector2(f * 5000, ring)) * ring * 0.16 + sin(a * (9 if ring < 3000 else 23)) * ring * 0.022
				p.append(D.FACTIONS[f].center + d * (ring + wob))
			_add_road(p, R_DIRT, 0, 0, true)
			if ring < 3000: patrol.append(roads.size() - 1)
			else: border_track.append(roads.size() - 1)
	_town_exits()
	# the mansion's drive turns off the south road
	var sr: Dictionary = roads[border[1][0]] if roads[border[1][0]].pts[0].distance_to(Vector2(0, 430)) < 1.0 else {}
	for r in roads: if r.pts[0].distance_to(Vector2(0, 430)) < 1.0: sr = r
	var ti := 0
	while sr.pts[ti].distance_to(sr.pts[0]) < 215.0: ti += 1
	var tp: Vector2 = sr.pts[ti]; var tn: Vector2 = (sr.pts[ti + 1] - sr.pts[ti - 1]).normalized().orthogonal()
	if tn.x > 0: tn = -tn
	_add_road(PackedVector2Array([tp - tn * 2.0, tp + tn * 45.0, tp + tn * 110.0 + Vector2(0, 14), Vector2(-240, 760), Vector2(-500, 800), Vector2(-740, 850), Vector2(-860, 860), Vector2(-900, 830), Vector2(-900, 790)]), R_ROAD, sr.hs[ti], sites[15].h, false)
	var dr: Dictionary = roads[-1]; var di := 0
	for i in dr.pts.size(): if absf(dr.pts[i].x - PARK.x) < absf(dr.pts[di].x - PARK.x): di = i
	var dp: Vector2 = dr.pts[di]
	_add_road(PackedVector2Array([dp, dp.lerp(PARK + Vector2(0, -90), 0.5), PARK + Vector2(0, -90), PARK + Vector2(0, -58)]), R_ROAD, dr.hs[di], sites[16].h, false, true)
	_air_roads()
	_make_posts()
	_knit()
	for br in border:
		var r: Dictionary = roads[br[0]]
		var best := 0
		for i in r.pts.size() - 1:
			if territory(r.pts[i]) == 0: best = i
		checkpoints.append({"pos": r.pts[best], "dir": (r.pts[best + 1] - r.pts[best]).normalized(), "h": r.hs[best], "a": 0, "b": br[1]})
## A ring road round every town, with exits on to the main road and a way in from every street.
func _town_exits() -> void:
	for s in sites:
		if s.type != "town": continue
		var ring := PackedVector2Array()
		for i in 28: # a rounded oblong
			var a := TAU * i / 28.0; var c := cos(a); var n := sin(a)
			ring.append(s.c + turn(Vector2(signf(c) * pow(absf(c), 0.55) * 372.0, signf(n) * pow(absf(n), 0.55) * 290.0), s.q))
		_add_road(ring, R_ROAD, 0, 0, true, true)
		var R: Dictionary = roads[-1]
		for i in R.hs.size(): R.hs[i] = clampf(R.hs[i], s.h - 6.0, s.h + 6.0) # near enough the town's own level for easy ramps
		for g in [Vector2(200, 0), Vector2(-200, 0), Vector2(0, 150), Vector2(0, -150)]:
			var from: Vector2 = s.c + turn(g, s.q)
			if roads.any(func(r): return r.kind < R_DIRT and (r.pts[0].distance_to(from) < 2.0 or r.pts[-1].distance_to(from) < 2.0)): continue
			var d: Vector2 = turn(g, s.q).normalized()
			var hit := Vector2.INF; var hh := 0.0
			for i in R.pts.size() - 1:
				var x: Variant = Geometry2D.segment_intersects_segment(from, from + d * 260.0, R.pts[i], R.pts[i + 1])
				if x != null: hit = x; hh = R.hs[i]
			var L := from.distance_to(hit)
			_add_road(PackedVector2Array([from, from + d * 30.0, from + d * L * 0.5, hit - d * 28.0, hit + d * 2.0]), R_ROAD, s.h, hh, false, true)

## Joins each airfield's gates to the nearest proper road straight ahead.
func _air_roads() -> void:
	for s in [sites[17], sites[18]]:
		for g in s.gates:
			var from: Vector2 = s.c + g
			var d := Vector2(signf(g.x), 0) if absf(absf(g.x) - s.half.x) < 1.0 else Vector2(0, signf(g.y))
			var hit := Vector2.INF; var hh := 0.0
			for r in roads:
				if r.kind == R_DIRT: continue
				for i in r.pts.size() - 1:
					var x: Variant = Geometry2D.segment_intersects_segment(from + d * 40.0, from + d * 1800.0, r.pts[i], r.pts[i + 1])
					if x != null and x.distance_to(from) < hit.distance_to(from): hit = x; hh = r.hs[i]
			if hit == Vector2.INF: continue
			var L := from.distance_to(hit)
			var pts := PackedVector2Array([from, from + d * 30.0])
			for i in range(1, int(L / 45.0)): if i * 45.0 < L - 40.0: pts.append(from + d * (30.0 + i * 45.0 * (L - 70.0) / L))
			pts.append(hit - d * 28.0); pts.append(hit + d * 2.0)
			_add_road(pts, R_ROAD, s.h, hh, false, true)

# ------------------------------------------------------------ the war map: outposts, radar sites and fuel depots
## Which border it stands on, whose it is to begin with, what it is, its name, and roughly where.
const POSTS := [
	[1, 0, "outpost", "Eastwatch", Vector2(6900, 250)], [1, 0, "radar", "Highfield Radar", Vector2(5900, 2500)], [1, 0, "fuel", "Eastfield Depot", Vector2(5900, -2500)],
	[1, 1, "outpost", "Redrock Post", Vector2(9100, -250)], [1, 1, "radar", "Canyon Radar", Vector2(10100, -2500)], [1, 1, "fuel", "Dustbowl Depot", Vector2(10100, 2500)],
	[2, 0, "outpost", "Westwatch", Vector2(-6900, 250)], [2, 2, "outpost", "Moor Post", Vector2(-9100, -250)],
	[3, 0, "outpost", "Southwatch", Vector2(250, 6900)], [3, 3, "outpost", "Riverbank Post", Vector2(-250, 9100)],
	[4, 0, "outpost", "Northwatch", Vector2(250, -6900)], [4, 4, "outpost", "Pinewood Post", Vector2(-250, -9100)],
]
var posts: Array = [] # site index of each
func _make_posts() -> void:
	for e in POSTS:
		var near: Array = []
		for r in roads:
			for i in r.pts.size() - 1: if r.pts[i].distance_squared_to(e[4]) < 4.0e6: near.append([r.pts[i], r.pts[i + 1], r.hs[i], r.kind])
		var best := INF; var bc := Vector2.ZERO; var bq := 0; var bx := []
		for gy in range(-7, 8):
			for gx in range(-7, 8):
				var c: Vector2 = e[4] + Vector2(gx, gy) * 110.0
				var cost := c.distance_to(e[4]) * 0.05
				if cost >= best: continue
				var lo := INF; var hi := -INF
				for o in [Vector2.ZERO, Vector2(50, 50), Vector2(-50, 50), Vector2(50, -50), Vector2(-50, -50), Vector2(60, 0), Vector2(-60, 0), Vector2(0, 60), Vector2(0, -60)]:
					var h := raw(c + o); lo = minf(lo, h); hi = maxf(hi, h)
				if lo < 5.0: continue
				cost += (hi - lo) * 6.0
				if cost >= best: continue
				var gap := INF
				for n in near: gap = minf(gap, Geometry2D.get_closest_point_to_segment(c, n[0], n[1]).distance_to(c))
				if gap < 72.0: continue
				for q in 4:
					var d := turn(Vector2(0, 1), q); var hit := []
					for n in near:
						var x: Variant = Geometry2D.segment_intersects_segment(c + d * 34.0, c + d * 520.0, n[0], n[1])
						if x != null and absf((n[1] - n[0]).normalized().dot(d)) < 0.75 and (hit.is_empty() or x.distance_to(c) < hit[0].distance_to(c)): hit = [x, n[2]]
					if hit.is_empty(): continue
					var k: float = cost + hit[0].distance_to(c) * 0.12 + absf(hit[1] - raw(c)) * 1.5 + maxf(0.0, absf(hit[1] - maxf(raw(c), 6.0)) / maxf(hit[0].distance_to(c) - 95.0, 1.0) - 0.09) * 900.0
					if k < best: best = k; bc = c; bq = q; bx = hit
		posts.append(sites.size())
		_site(e[3], e[1], "post", bc if best < INF else e[4], bq)
		var s: Dictionary = sites[-1]; s.kind = e[2]; s.border = e[0]
		_each_cell(Rect2(s.c - s.half, s.half * 2).grow(115), func(cell): cell.s.append(s.idx))
		if bx.is_empty(): continue
		var from: Vector2 = s.c + s.gates[0]; var d := turn(Vector2(0, 1), bq); var L := from.distance_to(bx[0]); var pts := PackedVector2Array([from, from + d * minf(14.0, L * 0.25)])
		for i in range(1, int(L / 45.0)): if i * 45.0 < L - 30.0 and i * 45.0 > 20.0: pts.append(from + d * i * 45.0)
		pts.append(bx[0] - d * minf(16.0, L * 0.25)); pts.append(bx[0] + d * 2.0)
		_add_road(pts, R_ROAD, s.h, bx[1], false, true)

## The yard of one of those places. The thing it is there for stands at HEART and is drawn by Front, because it can be knocked out.
const HEART := Vector2(-15, -4)
const FLAG := Vector2(8, -6)
func _fill_post(s: Dictionary, bl: Array, q: int, kind: String) -> void:
	s.streets = [[Vector2(0, 30), Vector2(0, 13), 7.0], [Vector2(-14, 13), Vector2(16, 13), 8.0], [Vector2(0, 13), Vector2(0, -9), 3.4]]
	s.gates = [Vector2(0, 30), Vector2(0, 30)]
	bl.append(["barracks", Vector2(4, -20), Vector2(0, 1), Vector2(0, -9), true, 1])
	s.props = []
	var put := func(k: String, x: float, y: float, r: float): s.props.append({"k": k, "lp": turn(Vector2(x, y), q), "rot": deg_to_rad(r) - q * PI / 2})
	put.call("bunker", -26, 22, 180); put.call("bunker", 27, 22, 180); put.call("bunker", 29, -20, -90); put.call("bunker", -28, -21, 0)
	for e in [[-9, 27, 0], [9, 27, 0], [-14, 27, 0], [14, 27, 0], [-33, 4, 90], [-33, -6, 90], [33, 4, 90], [33, -4, 90], [16, -7, 90], [17, 1, 90], [-4, 5, 90], [-10, -29, 0], [18, -28, 0]]: put.call("sandbags", e[0], e[1], e[2])
	put.call("crates", 21, 3, 0); put.call("crates", 24, 5, 40); put.call("barrels", 21, 8, 0); put.call("genset", -8, -22, 90); put.call("pallets", 25, 0, 0)
	if kind == "outpost": put.call("mast", 24, -10, 0)

## Every place where two roads outside the bases and towns meet. main is the one with right of way.
var joins: Array = []      # {p, main, side, dm, ds, tee}
func _knit() -> void:
	var grid := {}
	for ri in roads.size():
		for i in roads[ri].pts.size() - 1:
			var r := Rect2(roads[ri].pts[i], Vector2.ZERO).expand(roads[ri].pts[i + 1])
			for y in range(floori(r.position.y / 60), floori(r.end.y / 60) + 1):
				for x in range(floori(r.position.x / 60), floori(r.end.x / 60) + 1):
					var k := Vector2i(x, y)
					if not grid.has(k): grid[k] = []
					grid[k].append(Vector2i(ri, i))
	var seen := {}
	var hits := {} # side road -> [[segment, t, point, height]]
	for l in grid.values():
		for m in l:
			for n in l:
				if m.x == n.x: continue
				var a: Dictionary = roads[m.x]; var b: Dictionary = roads[n.x]
				if a.kind > b.kind or a.kind == b.kind and m.x > n.x: continue
				var key := Vector4i(m.x, m.y, n.x, n.y)
				if seen.has(key): continue
				seen[key] = true
				var x: Variant = Geometry2D.segment_intersects_segment(a.pts[m.y], a.pts[m.y + 1], b.pts[n.y], b.pts[n.y + 1])
				if x == null or joins.any(func(j): return j.p.distance_to(x) < 3.0): continue
				if not a.loop and minf(x.distance_to(a.pts[0]), x.distance_to(a.pts[-1])) < 1.0: continue
				if not hits.has(n.x): hits[n.x] = []
				hits[n.x].append([n.y, b.pts[n.y].distance_to(x), x, m.x])
				if not hits.has(m.x): hits[m.x] = []
				hits[m.x].append([m.y, a.pts[m.y].distance_to(x), x, -1])
				joins.append({"p": x, "main": m.x, "side": n.x, "dm": (a.pts[m.y + 1] - a.pts[m.y]).normalized(), "ds": (b.pts[n.y + 1] - b.pts[n.y]).normalized(), "tee": not b.loop and minf(x.distance_to(b.pts[0]), x.distance_to(b.pts[-1])) < 6.0, "h": 0.0})
	var order := range(roads.size())
	order.sort_custom(func(a, b): return roads[a].kind < roads[b].kind or roads[a].kind == roads[b].kind and a < b)
	for ri in order: # main roads first; a side road rises or dips to meet the surface of the road it joins
		var r: Dictionary = roads[ri]
		var l: Array = hits.get(ri, [])
		l.sort_custom(func(a, b): return a[0] > b[0] or a[0] == b[0] and a[1] > b[1])
		var pins := {} # point -> height it must have
		var marks := []
		for e in l: # points of its own on both edges of the main road, so it lies flat across
			var seg: Vector2 = r.pts[e[0] + 1] - r.pts[e[0]]; var L := seg.length(); var u := seg / L; var h1: float = r.hs[e[0] + 1]
			for o in [13.0, 0.0, -13.0]:
				var t: float = e[1] + o
				if t < 0.6 or t > L - 0.6: continue
				var hh: float = lerpf(r.hs[e[0]], h1, t / L)
				r.pts.insert(e[0] + 1, r.pts[e[0]] + u * t); r.hs.insert(e[0] + 1, hh)
			if e[3] >= 0: marks.append([e[2], _surface(roads[e[3]], e[2]).x])
			else: marks.append([e[2], _surface(r, e[2]).x]) # the main road levels out where it is crossed
			for j in joins: if j.p == e[2]: j.h = marks[-1][1]
		for i in r.pts.size():
			for m in marks:
				if r.pts[i].distance_to(m[0]) < 14.5: pins[i] = m[1]
			if not r.loop and r.kind != R_DIRT and not pins.has(i):
				if r.pts[i].distance_to(r.pts[0]) < 40.0: pins[i] = r.hs[0]
				elif r.pts[i].distance_to(r.pts[-1]) < 40.0: pins[i] = r.hs[-1]
		_grade(r, pins)
	for r in roads: # half widths: roads narrow down to the street they become at a gate
		r.w = PackedFloat32Array(); r.w.resize(r.pts.size()); r.w.fill(WIDTH[r.kind] / 2.0); r.joins = []
		if r.kind == R_DIRT or r.loop: continue
		for e in [0, r.pts.size() - 1]:
			for s in sites:
				if (s.c - r.pts[e]).length() > 900.0: continue
				for st in s.streets:
					if Geometry2D.get_closest_point_to_segment(r.pts[e] - s.c, st[0], st[1]).distance_to(r.pts[e] - s.c) > 1.0: continue
					for i in r.pts.size(): var d: float = r.pts[i].distance_to(r.pts[e]); if d < 50.0: r.w[i] = lerpf(st[2] / 2.0, r.w[i], smoothstep(2.0, 50.0, d))
					break
	for j in joins: roads[j.main].joins.append(j); roads[j.side].joins.append(j)
	for c in cells.values(): c.r = PackedInt32Array()
	for ri in roads.size():
		var p: PackedVector2Array = roads[ri].pts
		for i in p.size() - 1: _each_cell(Rect2(p[i], Vector2.ZERO).expand(p[i + 1]).grow(36), func(cell): cell.r.append_array(PackedInt32Array([ri, i])))
## Height of a road's surface at a point, its slope, and the way it runs.
func _surface(r: Dictionary, p: Vector2) -> Vector4:
	var bd := INF; var out := Vector4.ZERO
	for i in r.pts.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, r.pts[i], r.pts[i + 1])
		var d := c.distance_squared_to(p)
		var L: float = r.pts[i].distance_to(r.pts[i + 1])
		if d < bd and L > 0.05:
			bd = d; var u: Vector2 = (r.pts[i + 1] - r.pts[i]) / L
			out = Vector4(lerpf(r.hs[i], r.hs[i + 1], r.pts[i].distance_to(c) / L), (r.hs[i + 1] - r.hs[i]) / L, u.x, u.y)
	return out
## Keeps a road from being steeper than a car likes, while it still meets its pinned heights.
func _grade(r: Dictionary, pins: Dictionary) -> void:
	var n: int = r.pts.size(); var hs: PackedFloat32Array = r.hs
	var ds := PackedFloat32Array(); for i in n: ds.append(r.pts[i].distance_to(r.pts[(i + 1) % n]) if i < n - 1 else 0.0)
	var top := 0.085 if r.kind != R_DIRT else 0.2
	var pk := pins.keys(); pk.sort()
	for i in pk.size() - 1:
		var L := 0.0; for k in range(pk[i], pk[i + 1]): L += ds[k]
		if L > 0.5: top = maxf(top, absf(pins[pk[i + 1]] - pins[pk[i]]) / L * 1.03)
	for k in pins: hs[k] = pins[k]
	var env := func(src: PackedFloat32Array, only: Dictionary, sg: float) -> PackedFloat32Array: # the steepest line up or down from every point
		var o := src.duplicate()
		if not only.is_empty(): for i in n: if not only.has(i): o[i] = 1e6 * sg
		for lap in (2 if r.loop else 1):
			for i in range(1, n): o[i] = minf(o[i] * sg, o[i - 1] * sg + top * ds[i - 1]) * sg
			for i in range(n - 2, -1, -1): o[i] = minf(o[i] * sg, o[i + 1] * sg + top * ds[i]) * sg
			if r.loop: var e := minf(o[0] * sg, o[n - 1] * sg) * sg; o[0] = e; o[n - 1] = e
		return o
	if not pins.is_empty():
		var hi: PackedFloat32Array = env.call(hs, pins, 1.0); var lo: PackedFloat32Array = env.call(hs, pins, -1.0)
		for i in n: hs[i] = clampf(hs[i], minf(lo[i], hi[i]), maxf(lo[i], hi[i]))
	for k in 5: # even out what is left
		var o := hs.duplicate()
		for i in range(1, n - 1):
			if pins.has(i): continue
			var w := ds[i - 1] + ds[i]
			if w > 0.1: hs[i] = lerpf(o[i], (o[i - 1] * ds[i] + o[i + 1] * ds[i - 1]) / w, 0.6)
	var hi2: PackedFloat32Array = env.call(hs, {}, 1.0); var lo2: PackedFloat32Array = env.call(hs, {}, -1.0)
	for i in n: hs[i] = (hi2[i] + lo2[i]) / 2.0
	r.hs = hs

var patrol: Array = []
var border_track: Array = []

# ------------------------------------------------------------ footpaths inside a site
func _site_graph(s: Dictionary) -> void:
	var a := AStar2D.new()
	var on: Array = []
	s.meet = PackedVector2Array()
	for st in s.streets: on.append([])
	var add := func(p: Vector2) -> int:
		var id := a.get_point_count()
		if id > 0:
			var c := a.get_closest_point(p)
			if a.get_point_position(c).distance_to(p) < 0.6: return c
		a.add_point(id, p)
		return id
	for i in s.streets.size():
		var p: Array = s.streets[i]
		for e in [p[0], p[1]]: on[i].append(add.call(e))
		var bx := Rect2(p[0], Vector2.ZERO).expand(p[1]).grow(1.0)
		var near_by := {} # only roads that share a grid square can touch
		for gy in range(floori(bx.position.y / 40), floori(bx.end.y / 40) + 1):
			for gx in range(floori(bx.position.x / 40), floori(bx.end.x / 40) + 1):
				for j in s.sg.get(Vector2i(gx, gy), PackedInt32Array()): near_by[j] = true
		for j in near_by:
			var q: Array = s.streets[j]
			if maxf(q[0].x, q[1].x) < bx.position.x or minf(q[0].x, q[1].x) > bx.end.x or maxf(q[0].y, q[1].y) < bx.position.y or minf(q[0].y, q[1].y) > bx.end.y: continue
			var hit: Variant = Geometry2D.segment_intersects_segment(p[0], p[1], q[0], q[1])
			if hit != null: on[i].append(add.call(hit))
			if j > i and hit != null: s.meet.append(hit)
			if j != i:
				for e in [p[0], p[1], q[0], q[1]]: # ends that just touch the other road
					if Geometry2D.get_closest_point_to_segment(e, p[0], p[1]).distance_to(e) < 0.6 and Geometry2D.get_closest_point_to_segment(e, q[0], q[1]).distance_to(e) < 0.6: on[i].append(add.call(e)); s.meet.append(e)
	for b in s.buildings:
		var id: int = add.call(b.street)
		b.node = id
		for i in s.sg.get(Vector2i((b.street / 40.0).floor()), PackedInt32Array()):
			var p: Array = s.streets[i]
			if Geometry2D.get_closest_point_to_segment(b.street, p[0], p[1]).distance_to(b.street) < 0.6: on[i].append(id)
	for i in on.size():
		var o: Vector2 = s.streets[i][0]
		var l: Array = on[i]
		l.sort_custom(func(m, n): return a.get_point_position(m).distance_to(o) < a.get_point_position(n).distance_to(o))
		for k in l.size() - 1:
			if l[k] != l[k + 1]: a.connect_points(l[k], l[k + 1])
	s.graph = a

## World-space walking route from a position to the front (and optionally inside) of a building.
func route(s: Dictionary, from: Vector2, bi: int, inside := true) -> PackedVector2Array:
	var g: AStar2D = s.graph
	var out := PackedVector2Array()
	var lp: Vector2 = from - s.c
	for b in s.buildings:
		if lp.distance_to(b.lp) < maxf(Buildings.SIZE[b.type][0], Buildings.SIZE[b.type][1]) * 0.62:
			if lp.distance_to(b.front) > 1.0: out.append(s.c + b.door)
			out.append(s.c + b.front); out.append(s.c + b.street); lp = b.street; break
	var b: Dictionary = s.buildings[bi]
	var mid := g.get_point_path(g.get_closest_point(lp), b.node)
	out.append_array(pavement(s, mid, b.front))
	out.append(s.c + b.front)
	if inside and not b.type in ["silo"]: out.append(s.c + b.door)
	return out

## Moves a walk along the middle of the roads over to the pavement, on the side where it is going. Site-local in, world out.
func pavement(s: Dictionary, line: PackedVector2Array, toward: Vector2) -> PackedVector2Array:
	var P := PackedVector2Array()
	for p in line: if P.is_empty() or P[P.size() - 1].distance_to(p) > 0.7: P.append(p)
	var out := PackedVector2Array()
	var n := P.size()
	if n < 2:
		for p in P: out.append(s.c + p)
		return out
	var side := 1.0 if (toward - P[n - 1]).dot((P[n - 1] - P[n - 2]).orthogonal()) > 0 else -1.0
	var off := PackedFloat32Array() # how far out the pavement is on each stretch
	for i in n - 1:
		var m := (P[i] + P[i + 1]) / 2.0
		var hw := 0.0
		for j in s.sg.get(Vector2i((m / 40.0).floor()), PackedInt32Array()):
			var st: Array = s.streets[j]
			if Geometry2D.get_closest_point_to_segment(m, st[0], st[1]).distance_to(m) < 0.7: hw = maxf(hw, st[2] / 2.0)
		off.append(hw + 1.2 if hw > 0 else (off[i - 1] if i > 0 else 0.0))
	for i in n:
		var d0 := (P[i] - P[i - 1]).normalized() if i > 0 else (P[1] - P[0]).normalized()
		var d1 := (P[i + 1] - P[i]).normalized() if i < n - 1 else d0
		var o0 := off[i - 1] if i > 0 else off[0]
		var o1 := off[i] if i < n - 1 else off[n - 2]
		var a := P[i] + d0.orthogonal() * side * o0
		var b := P[i] + d1.orthogonal() * side * o1
		var x: Variant = Geometry2D.line_intersects_line(a, d0, b, d1) if absf(d0.cross(d1)) > 0.12 else null
		if x != null and x.distance_to(P[i]) < maxf(o0, o1) * 2.4: out.append(s.c + x)
		else:
			out.append(s.c + a)
			if a.distance_to(b) > 0.6: out.append(s.c + b)
	return out

## Flat segment-vs-building test used for line of sight on the host.
func blocked(a: Vector2, b: Vector2) -> bool:
	for s in sites:
		if Geometry2D.get_closest_point_to_segment(s.c, a, b).distance_to(s.c) > 800: continue
		for q in s.buildings:
			if q.type in ["range", "yard", "silo"]: continue
			var sz: Array = Buildings.SIZE[q.type]
			var c: Vector2 = s.c + q.lp
			if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > maxf(sz[0], sz[1]): continue
			var la := (a - c).rotated(q.rot)
			var lb := (b - c).rotated(q.rot)
			var r := Rect2(-sz[0] / 2.0, -sz[1] / 2.0, sz[0], sz[1])
			if r.has_point(la) and r.has_point(lb): continue
			var cs := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			for i in 4:
				if Geometry2D.segment_intersects_segment(la, lb, cs[i], cs[(i + 1) % 4]) != null: return true
	return false

# ------------------------------------------------------------ junctions
var joints: Array = []   # {p, arms: [[direction, half width]], site}
var joint_g := {}
## Every junction with three arms or more, inside the sites and out, for drawing the corners and for drivers who have to take turns.
func _find_joints() -> void:
	for j in joins: _joint(j.p, -1)
	for s in sites:
		for m in s.meet: _joint(s.c + m, s.idx)
		s.erase("meet")
func _joint(p: Vector2, si: int) -> void:
	if not joint_near(p, 7.0).is_empty(): return
	var arms: Array = []
	var try := func(a: Vector2, b: Vector2, hw: float):
		var R := 13.0; var d := b - a; var f := a - p
		var A := d.dot(d); var B := 2.0 * f.dot(d); var C := f.dot(f) - R * R; var q := B * B - 4.0 * A * C
		if q < 0 or A < 0.01: return
		for sg in [-1.0, 1.0]:
			var t: float = (-B + sg * sqrt(q)) / (2.0 * A)
			if t < 0 or t > 1: continue
			var u := (a + d * t - p) / R
			if not arms.any(func(e): return e[0].dot(u) > 0.94): arms.append([u, hw])
	var cell: Variant = cells.get(Vector2i((p / CELL).floor()))
	for i in range(0, cell.r.size(), 2): var r: Dictionary = roads[cell.r[i]]; var j: int = cell.r[i + 1]; try.call(r.pts[j], r.pts[j + 1], r.w[j])
	for x in cell.s:
		var s: Dictionary = sites[x]
		for i in s.sg.get(Vector2i(((p - s.c) / 40.0).floor()), PackedInt32Array()): try.call(s.c + s.streets[i][0], s.c + s.streets[i][1], s.streets[i][2] / 2.0)
	if arms.size() < 3: return
	arms.sort_custom(func(a, b): return a[0].angle() < b[0].angle())
	var k := Vector2i((p / 60.0).floor())
	if not joint_g.has(k): joint_g[k] = PackedInt32Array()
	joint_g[k].append(joints.size())
	joints.append({"p": p, "arms": arms, "site": si})
## The nearest junction within r metres.
func joint_near(p: Vector2, r: float) -> Dictionary:
	var best := r; var out := {}
	var k := Vector2i((p / 60.0).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			for i in joint_g.get(k + Vector2i(x, y), PackedInt32Array()):
				var d: float = joints[i].p.distance_to(p)
				if d < best: best = d; out = joints[i]
	return out
## Rounded corners of a junction as fans of points: [corner, curve...].
func corners(j: Dictionary, R := 6.0) -> Array:
	var out := []
	for i in j.arms.size():
		var a: Array = j.arms[i]; var b: Array = j.arms[(i + 1) % j.arms.size()]
		var an := fposmod(a[0].angle_to(b[0]), TAU)
		if an < 0.35 or an > 2.7: continue
		var na: Vector2 = a[0].rotated(PI / 2) * a[1]; var nb: Vector2 = b[0].rotated(-PI / 2) * b[1]
		var x: Variant = Geometry2D.line_intersects_line(na, a[0], nb, b[0])
		if x == null or x.length() > 30.0: continue
		var c: Vector2 = j.p + x; var f := PackedVector2Array([c])
		for q in 7: var t := q / 6.0; f.append((c + a[0] * R).lerp(c, t).lerp(c.lerp(c + b[0] * R, t), t))
		out.append(f)
	return out

# ------------------------------------------------------------ one navigation graph for GPS and bot drivers
var nav := AStar2D.new()

func _build_nav() -> void:
	var base := []
	for r in roads:
		var b := nav.get_point_count()
		base.append(b)
		var wgt: float = [1.0, 1.25, 1.9][r.kind]
		for i in r.pts.size():
			nav.add_point(b + i, r.pts[i], wgt)
			if i > 0: nav.connect_points(b + i - 1, b + i)
	var seen := {}
	for c in cells.values():
		var rr: PackedInt32Array = c.r
		for i in range(0, rr.size(), 2):
			for j in range(i + 2, rr.size(), 2):
				if rr[i] == rr[j]: continue
				var key := Vector4i(rr[i], rr[i + 1], rr[j], rr[j + 1])
				if seen.has(key): continue
				seen[key] = true
				var a0 := base[rr[i]] + rr[i + 1] as int
				var b0 := base[rr[j]] + rr[j + 1] as int
				var hit: Variant = Geometry2D.segment_intersects_segment(nav.get_point_position(a0), nav.get_point_position(a0 + 1), nav.get_point_position(b0), nav.get_point_position(b0 + 1))
				if hit != null:
					var id := nav.get_point_count()
					nav.add_point(id, hit)
					for q in [a0, a0 + 1, b0, b0 + 1]: nav.connect_points(id, q)
	for s in sites:
		var g: AStar2D = s.graph
		var off := nav.get_point_count()
		for i in g.get_point_count(): nav.add_point(off + i, s.c + g.get_point_position(i), 1.3)
		for i in g.get_point_count():
			for j in g.get_point_connections(i): if j > i: nav.connect_points(off + i, off + j)
		s.nav = off
	for ri in roads.size():
		if roads[ri].kind == R_DIRT: continue
		for i in [base[ri], base[ri] + roads[ri].pts.size() - 1]:
			var p := nav.get_point_position(i)
			for s in sites:
				var g: AStar2D = s.graph
				var c := g.get_closest_point(p - s.c)
				if (g.get_point_position(c) + s.c).distance_to(p) < 14.0: nav.connect_points(i, s.nav + c)

func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	return nav.get_point_path(nav.get_closest_point(a), nav.get_closest_point(b))
