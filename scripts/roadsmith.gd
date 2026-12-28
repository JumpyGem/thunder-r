class_name Roadsmith
extends RefCounted
## Motorbikes, the quad, the dune buggy, and the big things on the road: vans, lorry, bus and fire engine.

const DARK := Color("1f2326"); const STEEL := Color("8a9297"); const RUB := Color("1d1e20"); const LAMP := Color("fff7d880"); const RED := Color("d02a2080"); const AMBER := Color("e8962080"); const CHROME := Color("a3abb0")

static func _bar(k: Kit, a: Vector3, b: Vector3, t: float, c: Color) -> void: Helismith._bar(k, a, b, t, c)
static func _pair(k: Kit, a: Vector3, b: Vector3, t: float, c: Color) -> void:
	for s in [-1.0, 1.0]: _bar(k, Vector3(a.x * s, a.y, a.z), Vector3(b.x * s, b.y, b.z), t, c)
static func _slab(k: Kit, o: Array, xa: float, xb: float, c: Color, lean := 0.0) -> void: Milsmith._slab(k, o.map(func(p): return Vector2(p[0], p[1])), xa, xb, c, lean)
static func _b(k: Kit, x: float, y: float, z: float, w: float, h: float, l: float, c: Color) -> void: k.box(Vector3(x, y, z), Vector3(w, h, l), c, false)
static func _b2(k: Kit, x: float, y: float, z: float, w: float, h: float, l: float, c: Color) -> void: _b(k, x, y, z, w, h, l, c); _b(k, -x, y, z, w, h, l, c)

static func build(m: String, out: Dictionary, col: Color) -> void:
	var p: Array = Milsmith.S[m].seats
	match m:
		"Outrider": _cruiser(out, col, p)
		"Mudlark 250": _dirt(out, col, p)
		"Dash 50": _scooter(out, col, p)
		"Streak 1000": _racer(out, col, p)
		"Trailhand quad": _quad(out, col, p)
		"Sandflea": _buggy(out, col, p)
		"Parcel van", "Ice cream van": _van(out, col, p, m)
		"City bus": _bus(out, col, p)
		"Hauler lorry": _lorry(out, col, p)
		"Fire engine": _fire(out, col, p)

# ------------------------------------------------------------ two wheels
## rad: tyre radius. knob: blocky tread. spokes: how many (0 = solid disc).
static func _cycle(rad: float, w: float, th: float, rim: Color, spokes: int, sw: float, knob := false) -> ArrayMesh:
	var q := Kit.new(); var n := 24; var seg := TAU * rad / n * 1.06
	for i in n:
		q.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / n), Vector3.ZERO)
		q.box(Vector3(0, rad - th / 2, 0), Vector3(w, th, seg), RUB, false); q.box(Vector3(0, rad - th - 0.012, 0), Vector3(w * 0.62, 0.03, seg * 0.9), rim, false)
		if knob and i % 2 == 0: q.box(Vector3(0, rad + 0.004, 0), Vector3(w * 1.08, 0.03, seg * 0.8), Color("2a2c2e"), false)
	for i in spokes: q.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / spokes), Vector3.ZERO); q.box(Vector3(0, (rad - th) / 2, 0), Vector3(sw, rad - th, sw), rim, false)
	q.xf = Transform3D.IDENTITY
	if spokes == 0: q.cyl(Vector3.ZERO, rad - th, w * 0.55, rim, Vector3.RIGHT, 18)
	q.cyl(Vector3.ZERO, 0.05, w, STEEL, Vector3.RIGHT, 10); q.cyl(Vector3(w * 0.42, 0, 0), rad * 0.4, 0.012, STEEL, Vector3.RIGHT, 16)
	return q.mesh()

## Handlebars that meet the rider's hands. p: the seat point.
static func _bars(k: Kit, p: Vector3, stem: Vector3, c: Color, up := 0.0) -> void:
	var y := p.y + 0.775; var z := p.z - 0.48
	for s in [-1.0, 1.0]:
		_bar(k, stem + Vector3(s * 0.03, 0, 0), Vector3(s * 0.12, y + up, z - 0.04), 0.026, c); _bar(k, Vector3(s * 0.12, y + up, z - 0.04), Vector3(s * 0.15, y, z), 0.026, c)
		k.cyl(Vector3(s * 0.24, y, z + 0.015), 0.021, 0.2, RUB, Vector3(s, 0, 0.15).normalized(), 10); _bar(k, Vector3(s * 0.16, y + 0.005, z - 0.06), Vector3(s * 0.31, y, z - 0.055), 0.012, STEEL)
static func _mirrors(k: Kit, x: float, y: float, z: float, c: Color) -> void:
	for s in [-1.0, 1.0]: _bar(k, Vector3(s * x * 0.7, y - 0.15, z + 0.03), Vector3(s * x, y, z), 0.012, c); k.cyl(Vector3(s * x, y + 0.02, z), 0.05, 0.02, c, Vector3.BACK, 12)
static func _guard(k: Kit, at: Vector3, r: float, a0: float, a1: float, w: float, c: Color) -> void:
	for i in 8:
		var a := deg_to_rad(lerpf(a0, a1, i / 8.0)); var b := deg_to_rad(lerpf(a0, a1, (i + 1) / 8.0))
		var p := at + Vector3(0, sin(a), -cos(a)) * r; var q := at + Vector3(0, sin(b), -cos(b)) * r
		k.xf = Transform3D(Basis.looking_at(q - p, Vector3.UP if absf((q - p).normalized().y) < 0.9 else Vector3.BACK), (p + q) / 2); k.box(Vector3.ZERO, Vector3(w, 0.02, p.distance_to(q) + 0.012), c, false)
	k.xf = Transform3D.IDENTITY

## Long, low and loud.
static func _cruiser(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var f := Vector3(0, 0.34, -1.0); var r := Vector3(0, 0.33, 0.74); var lea := Color("33241c")
	_pair(k, Vector3(0.095, 0.34, -1.0), Vector3(0.095, 0.95, -0.52), 0.045, CHROME); _b(k, 0, 0.88, -0.56, 0.24, 0.04, 0.08, CHROME)
	_bar(k, Vector3(0, 0.84, -0.50), Vector3(0, 0.62, 0.30), 0.06, DARK); _pair(k, Vector3(0.10, 0.30, -0.42), Vector3(0.10, 0.28, 0.50), 0.04, DARK); _bar(k, Vector3(0, 0.80, -0.50), Vector3(0, 0.30, -0.42), 0.05, DARK); _pair(k, Vector3(0.12, 0.32, 0.30), Vector3(0.12, 0.33, 0.74), 0.05, DARK); _pair(k, Vector3(0.14, 0.62, 0.50), Vector3(0.14, 0.34, 0.74), 0.045, CHROME)
	_slab(k, [[-0.46, 0.80], [-0.40, 0.92], [-0.20, 0.95], [0.02, 0.80], [0.04, 0.70], [-0.30, 0.70]], 0.0, 0.15, col, 0.10); _b2(k, 0.152, 0.81, -0.22, 0.006, 0.05, 0.26, Color("c9a24a")); k.cyl(Vector3(0, 0.96, -0.24), 0.04, 0.03, CHROME, Vector3.UP, 12)
	_slab(k, [[0.02, 0.62], [0.06, 0.68], [0.42, 0.68], [0.50, 0.80], [0.54, 0.78], [0.50, 0.60]], 0.0, 0.17, lea); _slab(k, [[0.50, 0.70], [0.52, 0.765], [0.84, 0.77], [0.86, 0.72]], 0.0, 0.11, lea); _bar(k, Vector3(0, 0.72, 0.84), Vector3(0, 1.12, 0.96), 0.04, CHROME); _b(k, 0, 1.06, 0.95, 0.22, 0.2, 0.05, lea)
	for z in [-0.30, 0.06]: # V twin
		var t := -0.35 if z < 0 else 0.35
		for i in 6: k.xf = Transform3D(Basis(Vector3.RIGHT, t), Vector3(0, 0.50, -0.12)); k.cyl(Vector3(0, 0.04 + i * 0.032, 0), 0.095 - (0.01 if i % 2 else 0.0), 0.022, CHROME if i % 2 else STEEL, Vector3.UP, 14)
		k.box(Vector3(0, 0.235, 0), Vector3(0.15, 0.05, 0.17), CHROME, false); k.xf = Transform3D.IDENTITY
	k.cyl(Vector3(0, 0.40, -0.12), 0.15, 0.24, STEEL, Vector3.RIGHT, 16); k.cyl(Vector3(0.13, 0.40, -0.10), 0.10, 0.03, CHROME, Vector3.RIGHT, 16); _b(k, 0, 0.38, 0.20, 0.2, 0.2, 0.3, STEEL)
	k.cyl(Vector3(0.14, 0.62, -0.10), 0.065, 0.05, CHROME, Vector3.RIGHT, 14)
	for y in [0.30, 0.40]: k.cyl(Vector3(0.19, y, 0.45), 0.042, 1.0, CHROME, Vector3.BACK, 12); k.cyl(Vector3(0.19, y, 0.955), 0.032, 0.01, Color("050505"), Vector3.BACK, 12); _bar(k, Vector3(0.12, 0.50, -0.2), Vector3(0.19, y, 0.0), 0.05, CHROME)
	_guard(k, f, 0.385, 20, 165, 0.17, col); _guard(k, r, 0.385, 35, 185, 0.24, col)
	k.cyl(Vector3(0, 0.90, -0.72), 0.11, 0.14, CHROME, Vector3.FORWARD, 18); k.cyl(Vector3(0, 0.90, -0.80), 0.095, 0.02, LAMP, Vector3.FORWARD, 18); _b(k, 0, 0.66, 1.13, 0.12, 0.07, 0.04, RED)
	_b2(k, 0.22, 0.27, -0.20, 0.14, 0.03, 0.26, DARK) # footboards
	for s in [-1.0, 1.0]: _b(k, s * 0.24, 0.55, 0.72, 0.13, 0.28, 0.44, lea); _b(k, s * 0.245, 0.66, 0.72, 0.145, 0.08, 0.46, lea.lightened(0.08)); _b(k, s * 0.32, 0.58, 0.72, 0.01, 0.06, 0.05, Color("c9a24a"))
	_bars(k, p[0], Vector3(0, 0.96, -0.50), CHROME, 0.06); _mirrors(k, 0.36, 1.18, -0.28, CHROME)
	out["w0"] = [_cycle(0.34, 0.12, 0.10, CHROME, 16, 0.010), f]; out["w2"] = [_cycle(0.33, 0.19, 0.13, CHROME, 16, 0.010), r]; out["hull"] = [k.mesh(), Vector3.ZERO]

## Tall and skinny with knobbly tyres and a high front mudguard.
static func _dirt(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var f := Vector3(0, 0.36, -0.78); var r := Vector3(0, 0.34, 0.66); var wh := Color("f0f0ea")
	_pair(k, Vector3(0.10, 0.36, -0.78), Vector3(0.10, 1.12, -0.44), 0.045, Color("c9a24a")); _pair(k, Vector3(0.10, 0.40, -0.76), Vector3(0.10, 0.72, -0.62), 0.06, DARK); _b(k, 0, 1.08, -0.46, 0.26, 0.05, 0.07, DARK)
	_bar(k, Vector3(0, 1.02, -0.42), Vector3(0, 0.42, -0.26), 0.05, STEEL); _bar(k, Vector3(0, 1.0, -0.40), Vector3(0, 0.84, 0.30), 0.05, STEEL); _pair(k, Vector3(0.10, 0.42, 0.12), Vector3(0.10, 0.34, 0.66), 0.05, STEEL); _bar(k, Vector3(0, 0.84, 0.22), Vector3(0, 0.44, 0.24), 0.07, Color("e8c21e"))
	_slab(k, [[-0.40, 0.96], [-0.20, 1.02], [0.06, 0.94], [0.06, 0.84], [-0.20, 0.76], [-0.50, 0.82]], 0.0, 0.15, col, 0.06); _slab(k, [[-0.52, 0.74], [-0.50, 0.90], [-0.24, 0.86], [-0.16, 0.66]], 0.14, 0.19, col) # tank and scoops
	_slab(k, [[-0.14, 0.94], [-0.10, 1.0], [0.70, 0.98], [0.72, 0.92]], 0.0, 0.10, Color("222426")); _slab(k, [[0.60, 0.90], [0.62, 0.95], [1.06, 1.08], [1.08, 1.04]], 0.0, 0.10, col); _slab(k, [[0.24, 0.72], [0.28, 0.90], [0.66, 0.92], [0.58, 0.76]], 0.08, 0.14, wh)
	_slab(k, [[-1.12, 0.80], [-1.0, 0.86], [-0.50, 0.88], [-0.50, 0.85]], 0.0, 0.08, col)
	_slab(k, [[-0.26, 0.38], [-0.30, 0.62], [-0.06, 0.74], [0.12, 0.62], [0.14, 0.38]], 0.0, 0.11, Color("4a4e50")); for i in 4: _b(k, 0, 0.60 + i * 0.035, -0.12, 0.2, 0.012, 0.2, STEEL)
	k.cyl(Vector3(0.12, 0.48, 0.0), 0.08, 0.03, STEEL, Vector3.RIGHT, 14)
	_bar(k, Vector3(0.05, 0.66, -0.26), Vector3(0.15, 0.62, 0.14), 0.04, STEEL); k.cyl(Vector3(0.16, 0.78, 0.50), 0.05, 0.46, STEEL, Vector3(0, 0.3, 1).normalized(), 12)
	_slab(k, [[-0.70, 0.96], [-0.62, 1.22], [-0.56, 1.22], [-0.60, 0.96]], 0.0, 0.12, wh); _b(k, 0, 1.02, -0.70, 0.13, 0.08, 0.03, LAMP)
	for s in [-1.0, 1.0]: _b(k, s * 0.125, 1.10, -0.61, 0.006, 0.12, 0.03, col); _b(k, s * 0.19, 0.50, 0.02, 0.13, 0.025, 0.05, STEEL)
	_b(k, 0, 1.03, 1.07, 0.09, 0.05, 0.03, RED); _bars(k, p[0], Vector3(0, 1.12, -0.44), DARK); _b(k, 0, 1.245, -0.40, 0.2, 0.05, 0.05, col); _b2(k, 0.30, 1.25, -0.44, 0.10, 0.10, 0.03, wh)
	out["w0"] = [_cycle(0.36, 0.09, 0.09, Color("26282b"), 18, 0.008, true), f]; out["w2"] = [_cycle(0.34, 0.12, 0.10, Color("26282b"), 18, 0.008, true), r]; out["hull"] = [k.mesh(), Vector3.ZERO]

## Step-through town scooter.
static func _scooter(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var f := Vector3(0, 0.23, -0.66); var r := Vector3(0, 0.23, 0.56); var cr := Color("f1ead8")
	_slab(k, [[-0.50, 0.34], [-0.60, 0.80], [-0.44, 1.02], [-0.38, 1.02], [-0.42, 0.40]], 0.0, 0.14, col); _slab(k, [[-0.50, 0.36], [-0.54, 0.76], [-0.44, 0.94], [-0.40, 0.94], [-0.42, 0.36]], 0.13, 0.25, col) # leg shield
	_slab(k, [[-0.415, 0.40], [-0.40, 0.90], [-0.38, 0.90], [-0.395, 0.40]], 0.0, 0.23, cr)
	_b(k, 0, 0.32, -0.18, 0.44, 0.06, 0.56, col); for i in 4: _b(k, -0.12 + i * 0.08, 0.355, -0.18, 0.025, 0.012, 0.48, DARK)
	_slab(k, [[0.06, 0.34], [0.10, 0.70], [0.24, 0.76], [0.80, 0.70], [0.92, 0.56], [0.80, 0.42], [0.60, 0.44], [0.40, 0.30]], 0.0, 0.17, col, 0.05); _slab(k, [[0.24, 0.42], [0.26, 0.62], [0.72, 0.62], [0.82, 0.50], [0.60, 0.44]], 0.165, 0.23, col); _slab(k, [[0.32, 0.50], [0.34, 0.55], [0.70, 0.55], [0.70, 0.52]], 0.23, 0.236, CHROME)
	_slab(k, [[0.08, 0.74], [0.12, 0.80], [0.42, 0.79], [0.80, 0.81], [0.82, 0.75]], 0.0, 0.15, Color("6e4a30")); _pair(k, Vector3(0.12, 0.76, 0.80), Vector3(0.12, 0.80, 1.02), 0.02, CHROME); _b(k, 0, 0.80, 0.93, 0.28, 0.02, 0.2, CHROME)
	_guard(k, f, 0.275, 5, 175, 0.15, col); _pair(k, Vector3(0.075, 0.23, -0.66), Vector3(0.06, 0.50, -0.55), 0.035, CHROME)
	_slab(k, [[-0.56, 1.00], [-0.58, 1.12], [-0.40, 1.14], [-0.38, 1.02]], 0.0, 0.10, col); k.cyl(Vector3(0, 1.075, -0.58), 0.075, 0.05, CHROME, Vector3.FORWARD, 16); k.cyl(Vector3(0, 1.075, -0.61), 0.064, 0.02, LAMP, Vector3.FORWARD, 16)
	_b(k, 0, 0.60, 0.925, 0.13, 0.08, 0.03, RED); k.cyl(Vector3(0.17, 0.26, 0.62), 0.045, 0.34, CHROME, Vector3.BACK, 12); _b(k, 0, 0.46, -0.595, 0.08, 0.3, 0.02, CHROME)
	_bars(k, p[0], Vector3(0, 1.08, -0.44), CHROME); _mirrors(k, 0.30, 1.34, -0.26, CHROME)
	out["w0"] = [_cycle(0.23, 0.10, 0.085, cr, 0, 0.0), f]; out["w2"] = [_cycle(0.23, 0.11, 0.085, cr, 0, 0.0), r]; out["hull"] = [k.mesh(), Vector3.ZERO]

## Full fairing, clip-on bars, tail in the air.
static func _racer(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var f := Vector3(0, 0.33, -0.76); var r := Vector3(0, 0.33, 0.68); var wh := Color("f3f3f0"); var gold := Color("c9a24a")
	_pair(k, Vector3(0.10, 0.33, -0.76), Vector3(0.10, 0.98, -0.44), 0.05, gold)
	_slab(k, [[-0.92, 0.84], [-0.86, 0.98], [-0.60, 1.10], [-0.36, 1.04], [-0.40, 0.76], [-0.76, 0.74]], 0.0, 0.17, col, 0.22); _slab(k, [[-0.72, 0.60], [-0.70, 0.98], [-0.30, 0.98], [0.06, 0.66], [0.22, 0.34], [0.02, 0.24], [-0.40, 0.26], [-0.56, 0.44]], 0.10, 0.19, col, 0.04)
	_slab(k, [[-0.44, 0.40], [-0.52, 0.56], [-0.16, 0.76], [-0.06, 0.70]], 0.19, 0.196, wh); _slab(k, [[-0.40, 0.29], [-0.44, 0.36], [0.10, 0.42], [0.10, 0.36]], 0.19, 0.196, DARK); _slab(k, [[-0.34, 0.56], [-0.30, 0.64], [-0.14, 0.66], [-0.16, 0.58]], 0.19, 0.2, DARK)
	_slab(k, [[-0.36, 0.92], [-0.26, 1.04], [-0.08, 1.04], [0.12, 0.86], [0.10, 0.76], [-0.30, 0.76]], 0.0, 0.15, col, 0.16); _slab(k, [[0.06, 0.78], [0.10, 0.84], [0.40, 0.84], [0.44, 0.76]], 0.0, 0.13, Color("222222")); _slab(k, [[0.40, 0.78], [0.44, 0.94], [0.90, 1.10], [1.0, 1.08], [0.86, 0.94], [0.50, 0.76]], 0.0, 0.12, col, 0.12); _slab(k, [[0.48, 0.975], [0.50, 1.0], [0.84, 1.10], [0.84, 1.07]], 0.0, 0.08, Color("222222"))
	_slab(k, [[0.56, 0.86], [0.58, 0.93], [0.88, 1.03], [0.84, 0.96]], 0.118, 0.124, wh)
	_slab(k, [[-0.28, 0.34], [-0.30, 0.72], [0.14, 0.72], [0.18, 0.34]], 0.0, 0.11, Color("34383a")); _pair(k, Vector3(0.10, 0.50, 0.12), Vector3(0.10, 0.34, 0.68), 0.06, STEEL); _pair(k, Vector3(0.12, 0.92, -0.36), Vector3(0.12, 0.52, 0.12), 0.05, STEEL)
	for s in [-1.0, 1.0]:
		k.xf = Transform3D(Basis(Vector3.UP, s * 0.35) * Basis(Vector3.RIGHT, 0.3), Vector3(s * 0.085, 0.88, -0.885)); k.box(Vector3.ZERO, Vector3(0.11, 0.045, 0.02), LAMP, false); k.xf = Transform3D.IDENTITY
		_b(k, s * 0.17, 0.42, 0.22, 0.12, 0.025, 0.05, STEEL)
	k.glass_v.append_array([Vector3(-0.12, 1.06, -0.72), Vector3(0.12, 1.06, -0.72), Vector3(0.08, 1.26, -0.50), Vector3(-0.12, 1.06, -0.72), Vector3(0.08, 1.26, -0.50), Vector3(-0.08, 1.26, -0.50)])
	_b(k, 0, 1.08, -0.42, 0.15, 0.07, 0.02, Color(0.3, 0.6, 0.7, 0.5)); _b(k, 0, 1.03, 0.985, 0.13, 0.035, 0.03, RED)
	for s in [-1.0, 1.0]: k.cyl(Vector3(s * 0.07, 0.86, 0.72), 0.045, 0.34, STEEL, Vector3(0, 0.33, 1).normalized(), 12)
	_guard(k, f, 0.37, 30, 150, 0.13, col); _guard(k, r, 0.37, 60, 150, 0.12, DARK); _pair(k, Vector3(0.07, 0.36, 0.5), Vector3(0.06, 0.68, 0.62), 0.02, DARK)
	_bars(k, p[0], Vector3(0, 1.02, -0.42), DARK, -0.02); _mirrors(k, 0.32, 1.22, -0.52, col)
	out["w0"] = [_cycle(0.33, 0.12, 0.085, gold, 5, 0.04), f]; out["w2"] = [_cycle(0.33, 0.19, 0.10, gold, 5, 0.04), r]; out["hull"] = [k.mesh(), Vector3.ZERO]

# ------------------------------------------------------------ open four wheelers
static func _quad(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var zs := [-0.66, 0.60]
	_b(k, 0, 0.42, 0, 0.36, 0.12, 1.5, DARK); _b(k, 0, 0.58, -0.02, 0.32, 0.26, 0.5, Color("4a4e50")); for i in 4: _b(k, 0, 0.52 + i * 0.05, -0.02, 0.36, 0.014, 0.4, STEEL)
	_slab(k, [[-0.50, 0.80], [-0.44, 0.98], [-0.18, 0.98], [0.0, 0.86], [0.0, 0.74], [-0.44, 0.72]], 0.0, 0.16, col, 0.12); _slab(k, [[-0.06, 0.84], [-0.02, 0.91], [0.34, 0.90], [0.80, 0.93], [0.82, 0.84]], 0.0, 0.15, Color("222426"))
	for z in zs: # swept mudguards over each pair of wheels
		_slab(k, [[z - 0.38, 0.66], [z - 0.26, 0.80], [z + 0.26, 0.80], [z + 0.38, 0.66], [z + 0.34, 0.65], [z + 0.24, 0.765], [z - 0.24, 0.765], [z - 0.34, 0.65]].slice(1, 3) + [[z + 0.24, 0.765], [z - 0.24, 0.765]], 0.12, 0.58, col)
		for e in [-1.0, 1.0]: _slab(k, [[z + e * 0.26, 0.80], [z + e * 0.40, 0.64], [z + e * 0.37, 0.62], [z + e * 0.24, 0.765]], 0.12, 0.58, col)
		_pair(k, Vector3(0.12, 0.44, z), Vector3(0.46, 0.30, z), 0.05, STEEL); _pair(k, Vector3(0.16, 0.68, z), Vector3(0.38, 0.34, z), 0.05, Color("e8c21e"))
	_slab(k, [[-0.94, 0.52], [-0.96, 0.72], [-0.62, 0.84], [-0.50, 0.82], [-0.50, 0.50]], 0.0, 0.20, col, 0.1)
	for z in [[-0.98, -0.52], [0.40, 0.98]]: # racks
		for i in 5: _b(k, -0.36 + i * 0.18, 0.92 if z[0] < 0 else 0.98, (z[0] + z[1]) / 2, 0.022, 0.022, z[1] - z[0], DARK)
		for q in z: _b(k, 0, 0.92 if z[0] < 0 else 0.98, q, 0.76, 0.024, 0.024, DARK); _pair(k, Vector3(0.30, 0.78, q * 0.94), Vector3(0.30, 0.92 if z[0] < 0 else 0.98, q), 0.022, DARK)
	_b(k, 0, 0.56, -1.0, 0.62, 0.05, 0.05, DARK); _pair(k, Vector3(0.28, 0.56, -1.0), Vector3(0.24, 0.80, -0.96), 0.035, DARK)
	_b2(k, 0.155, 0.70, -0.955, 0.12, 0.08, 0.03, LAMP); _b2(k, 0.44, 0.70, 0.96, 0.10, 0.06, 0.04, RED); _b2(k, 0.32, 0.44, 0.0, 0.26, 0.03, 0.44, DARK)
	k.cyl(Vector3(0.24, 0.60, 0.74), 0.06, 0.40, STEEL, Vector3.BACK, 12); _bars(k, p[0], Vector3(0, 0.98, -0.42), DARK); _b(k, 0, 1.10, -0.42, 0.14, 0.05, 0.10, DARK)
	for i in 4: out["w%d" % i] = [_fat(0.29, 0.26, -1.0 if i % 2 == 0 else 1.0, STEEL), Vector3((-1.0 if i % 2 == 0 else 1.0) * 0.45, 0.29, zs[i / 2])]
	out["hull"] = [k.mesh(), Vector3.ZERO]

static func _fat(r: float, w: float, s: float, c: Color) -> ArrayMesh:
	var k := Kit.new(); k.cyl(Vector3.ZERO, r - 0.02, w, RUB, Vector3.RIGHT, 20)
	for i in 20:
		k.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / 20), Vector3.ZERO)
		k.box(Vector3((w * 0.25) * (1 if i % 2 else -1), r - 0.015, 0), Vector3(w * 0.48, 0.03, r * 0.17), Color("2a2c2e"), false)
	k.xf = Transform3D.IDENTITY; k.cyl(Vector3(s * w * 0.46, 0, 0), r * 0.56, w * 0.10, c, Vector3.RIGHT, 16); k.cyl(Vector3(s * w * 0.50, 0, 0), r * 0.42, w * 0.06, DARK, Vector3.RIGHT, 16); k.cyl(Vector3(s * w * 0.52, 0, 0), r * 0.18, w * 0.08, c, Vector3.RIGHT, 10)
	return k.mesh()

static func _buggy(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var t := 0.05; var W := 0.62; var zs := [-1.22, 1.18]
	_b(k, 0, 0.30, 0.0, 1.16, 0.04, 2.1, Color("35393b")); _slab(k, [[-1.62, 0.44], [-1.60, 0.54], [-0.86, 0.90], [-0.80, 0.90], [-0.80, 0.34], [-1.5, 0.34]], 0.0, 0.40, col, 0.10) # nose
	_b(k, 0, 0.66, -1.28, 0.24, 0.02, 0.02, DARK)
	_slab(k, [[-0.84, 0.32], [-0.84, 0.62], [0.72, 0.58], [0.72, 0.32]], W - 0.03, W, col)
	for q in [[Vector3(W, 0.32, -0.84), Vector3(W, 0.32, 0.86)], [Vector3(W, 0.92, -0.80), Vector3(W, 0.80, 0.70)], [Vector3(W, 0.32, -0.84), Vector3(W, 0.92, -0.80)], [Vector3(W, 0.92, -0.80), Vector3(W - 0.08, 1.72, -0.28)], [Vector3(W - 0.08, 1.72, -0.28), Vector3(W - 0.08, 1.74, 0.62)], [Vector3(W - 0.08, 1.74, 0.62), Vector3(W, 0.32, 0.72)], [Vector3(W - 0.08, 1.74, 0.62), Vector3(0.36, 0.72, 1.62)], [Vector3(W, 0.34, 0.80), Vector3(0.36, 0.42, 1.60)], [Vector3(0.36, 0.42, 1.60), Vector3(0.36, 0.72, 1.62)], [Vector3(W, 0.36, -0.84), Vector3(0.36, 0.40, -1.58)]]: _pair(k, q[0], q[1], t, col.darkened(0.15))
	for q in [[1.72, -0.28, W - 0.08], [1.74, 0.62, W - 0.08], [0.92, -0.80, W], [0.72, 1.62, 0.36], [0.42, 1.60, 0.36]]: _b(k, 0, q[0], q[1], q[2] * 2, t, t, col.darkened(0.15))
	_bar(k, Vector3(-0.52, 1.72, -0.26), Vector3(0.52, 1.74, 0.60), 0.035, DARK); _b(k, 0, 1.775, 0.18, 1.06, 0.02, 0.86, DARK)
	for i in 4: k.cyl(Vector3(-0.39 + i * 0.26, 1.83, -0.30), 0.085, 0.08, DARK, Vector3.FORWARD, 14); k.cyl(Vector3(-0.39 + i * 0.26, 1.83, -0.35), 0.07, 0.02, LAMP, Vector3.FORWARD, 14)
	for s in [-1.0, 1.0]: k.cyl(Vector3(s * 0.30, 0.74, -1.40), 0.095, 0.10, DARK, Vector3.FORWARD, 16); k.cyl(Vector3(s * 0.30, 0.74, -1.46), 0.08, 0.02, LAMP, Vector3.FORWARD, 16); _b(k, s * 0.36, 0.80, 1.64, 0.10, 0.07, 0.03, RED)
	for q in p: Helismith._seat(k, q, Color("202326"), true)
	Milsmith._dash(k, out, p[0], W - 0.06, -0.80, Color("4a4f52"))
	_b(k, 0, 0.62, 1.12, 0.46, 0.34, 0.50, Color("565c60")); for i in 5: _b2(k, 0.30, 0.52 + i * 0.05, 1.10, 0.16, 0.02, 0.36, STEEL) # flat four engine
	k.cyl(Vector3(0, 0.88, 1.30), 0.15, 0.08, STEEL, Vector3.BACK, 16); k.cyl(Vector3(0, 0.90, 1.06), 0.10, 0.12, col, Vector3.UP, 14); for s in [-1.0, 1.0]: _bar(k, Vector3(s * 0.34, 0.50, 1.20), Vector3(s * 0.20, 0.62, 1.62), 0.05, CHROME); k.cyl(Vector3(s * 0.20, 0.70, 1.66), 0.045, 0.34, CHROME, Vector3(0, 0.9, 0.4).normalized(), 12)
	for z in zs: _pair(k, Vector3(0.30, 0.44, z), Vector3(0.72, 0.40, z), 0.06, STEEL); _pair(k, Vector3(0.40, 0.92 if z < 0 else 0.78, z * 0.92), Vector3(0.62, 0.42, z), 0.06, Color("d23a2a"))
	_bar(k, Vector3(-0.55, 1.74, 0.60), Vector3(-0.62, 2.35, 0.72), 0.012, DARK); _b(k, -0.62, 2.30, 0.86, 0.01, 0.16, 0.26, Color("e8641b"))
	for i in 4: var s := -1.0 if i % 2 == 0 else 1.0; var rr := 0.35 if i < 2 else 0.40; var ww := 0.22 if i < 2 else 0.32; out["w%d" % i] = [_fat(rr, ww, s, Color("d9dcdd")), Vector3(s * (0.80 if i < 2 else 0.76), rr, zs[i / 2])]
	out["hull"] = [k.mesh(), Vector3.ZERO]

# ------------------------------------------------------------ big bodies
## A side wall at +x and -x with cut-outs for the wheels. ar: [z, radius].
static func _side(k: Kit, x: float, z0: float, z1: float, y0: float, y1: float, ar: Array, col: Color, t := 0.05) -> void:
	var cur := z0
	for a in ar:
		var h: float = a[1] + 0.12; var top: float = a[1] * 2 + 0.10; var c := 0.24
		_slab(k, [[cur, y0], [cur, y1], [a[0] - h, y1], [a[0] - h, y0]], x - t, x, col); _slab(k, [[a[0] - h, top], [a[0] - h, y1], [a[0] + h, y1], [a[0] + h, top]], x - t, x, col)
		for e in [-1.0, 1.0]: _slab(k, [[a[0] + e * h, top - c], [a[0] + e * h, top], [a[0] + e * (h - c), top]], x - t, x, col); _slab(k, [[a[0] + e * h, top - c], [a[0] + e * (h - c), top], [a[0] + e * (h - c - 0.03), top - 0.03], [a[0] + e * (h - 0.03), top - c - 0.02]], x - 0.02, x + 0.015, DARK)
		_b2(k, x - 0.40, top - 0.03, a[0], 0.72, 0.03, h * 2, Color("0e0f10")); _b2(k, x - 0.42, a[1], a[0], 0.03, a[1] * 2, h * 2, Color("0e0f10"))
		cur = a[0] + h
	_slab(k, [[cur, y0], [cur, y1], [z1, y1], [z1, y0]], x - t, x, col)

static func _pane(g: Kit, x: float, z0: float, z1: float, y0: float, y1: float) -> void:
	for s in [-1.0, 1.0]: Milsmith._glass(g, Vector3(s * x, y0, z0), Vector3(s * x, y0, z1), Vector3(s * x, y1, z1), Vector3(s * x, y1, z0))
static func _wheels(out: Dictionary, r: float, w: float, x: float, zs: Array) -> void:
	for i in 4: var s := -1.0 if i % 2 == 0 else 1.0; out["w%d" % i] = [Carsmith._wheel(r, w, false), Vector3(s * x, r, zs[i / 2])]
static func _lights(k: Kit, x: float, yf: float, yr: float, z0: float, z1: float) -> void:
	_b2(k, x, yf, z0 - 0.01, 0.34, 0.17, 0.04, DARK); _b2(k, x - 0.05, yf, z0 - 0.03, 0.18, 0.12, 0.03, LAMP); _b2(k, x + 0.10, yf, z0 - 0.03, 0.07, 0.12, 0.03, AMBER)
	_b2(k, x + 0.06, yr, z1 + 0.01, 0.13, 0.40, 0.03, DARK); _b2(k, x + 0.06, yr + 0.10, z1 + 0.03, 0.10, 0.15, 0.02, RED); _b2(k, x + 0.06, yr - 0.07, z1 + 0.03, 0.10, 0.10, 0.02, AMBER)

## The flat front of a lorry, bus or fire engine, with a full cab behind it. o: z0 front, z1 back of the cab, W half width, y0 bottom, yw window sill, yt roof.
static func _cab(k: Kit, g: Kit, out: Dictionary, d: Vector3, z0: float, z1: float, W: float, y0: float, yw: float, yt: float, col: Color, door: float) -> void:
	var inn := Color("5a6062")
	_slab(k, [[z0, y0], [z0 + 0.02, yw], [z0 + 0.10, yw], [z0 + 0.10, y0]], 0.0, W - 0.02, col)
	_pair(k, Vector3(W - 0.05, yw, z0 + 0.06), Vector3(W - 0.09, yt - 0.06, z0 + 0.22), 0.09, col); _pair(k, Vector3(W - 0.05, yw, door), Vector3(W - 0.07, yt - 0.06, door), 0.09, col)
	_b(k, 0, yt - 0.03, (z0 + 0.14 + z1) / 2, W * 2 - 0.06, 0.09, z1 - z0 - 0.10, col); _b(k, 0, yt - 0.085, (z0 + 0.2 + z1) / 2, W * 2 - 0.16, 0.02, z1 - z0 - 0.2, Color("9aa0a0")); _b(k, 0, yt - 0.12, z0 + 0.20, W * 2 - 0.2, 0.14, 0.06, col)
	Milsmith._glass(g, Vector3(-W + 0.08, yw, z0 + 0.05), Vector3(W - 0.08, yw, z0 + 0.05), Vector3(W - 0.12, yt - 0.18, z0 + 0.19), Vector3(-W + 0.12, yt - 0.18, z0 + 0.19)); _pane(g, W - 0.05, z0 + 0.12, door, yw, yt - 0.08)
	_b(k, 0, d.y - 0.03, (z0 + z1) / 2, W * 2 - 0.12, 0.05, z1 - z0 - 0.1, Color("2b2e2f")); Milsmith._dash(k, out, d, W - 0.08, z0 + 0.10, inn)
	_slab(k, [[z0 + 0.2, d.y + 0.06], [z0 + 0.2, yw - 0.02], [door - 0.04, yw - 0.02], [door - 0.04, d.y + 0.06]], W - 0.09, W - 0.05, inn.darkened(0.3))
	for s in [-1.0, 1.0]: _bar(k, Vector3(s * (W - 0.03), yw + 0.75, z0 + 0.14), Vector3(s * (W + 0.20), yw + 0.72, z0 - 0.04), 0.03, DARK); _b(k, s * (W + 0.20), yw + 0.46, z0 - 0.02, 0.17, 0.46, 0.07, DARK); _b(k, s * (W + 0.20), yw + 0.46, z0 + 0.018, 0.14, 0.42, 0.006, Color("aebcc6"))
	for s in [-1.0, 1.0]: _bar(k, Vector3(s * 0.12, yw + 0.03, z0 + 0.02), Vector3(s * 0.60, yw + 0.34, z0 + 0.075), 0.018, DARK) # wipers

static func _bus(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var g := Kit.new(); var W := 1.25; var a := -4.75; var b := 4.70; var ar := [[-2.65, 0.47], [2.35, 0.47]]; var cr := Color("efe7d3"); var yw := 1.30; var yt := 2.92
	_side(k, W, a + 0.05, b, 0.36, yw, ar, col); _slab(k, [[a + 0.06, yw - 0.12], [a + 0.06, yw], [b, yw], [b, yw - 0.12]], W - 0.02, W + 0.012, cr); _slab(k, [[a + 0.3, yt - 0.38], [a + 0.2, yt], [b, yt], [b, yt - 0.38]], W - 0.07, W, cr)
	_b(k, 0, yt + 0.02, (a + b) / 2 + 0.1, W * 2 - 0.12, 0.08, b - a - 0.3, cr); _b(k, 0, yt - 0.06, (a + b) / 2 + 0.1, W * 2 - 0.2, 0.03, b - a - 0.4, Color("d9dcd8")); _b(k, 0, yt + 0.13, 2.6, 1.5, 0.18, 1.8, cr.darkened(0.08))
	_slab(k, [[a, 0.36], [a + 0.02, yw], [a + 0.10, yw], [a + 0.10, 0.36]], 0.0, W - 0.01, col); _b(k, 0, yw - 0.06, a + 0.0, W * 2, 0.12, 0.06, cr)
	Milsmith._glass(g, Vector3(-W + 0.06, yw, a + 0.04), Vector3(W - 0.06, yw, a + 0.04), Vector3(W - 0.10, yt - 0.42, a + 0.18), Vector3(-W + 0.10, yt - 0.42, a + 0.18)); _pair(k, Vector3(W - 0.04, yw, a + 0.05), Vector3(W - 0.07, yt - 0.3, a + 0.20), 0.09, cr)
	_b(k, 0, yt - 0.20, a + 0.20, W * 2 - 0.1, 0.42, 0.12, cr); _b(k, 0, yt - 0.20, a + 0.13, 1.9, 0.28, 0.03, Color("101214"))
	var num := {"1": [[0, 0, 0.03, 0.18]], "2": [[0, 0.08, 0.11, 0.025], [0, 0, 0.11, 0.025], [0, -0.08, 0.11, 0.025], [0.045, 0.04, 0.025, 0.08], [-0.045, -0.04, 0.025, 0.08]]}; var x := 0.72
	for n in ["1", "2"]:
		for q in num[n]: _b(k, x - q[0], yt - 0.20 + q[1], a + 0.11, q[2], q[3], 0.01, Color("ffb52a80"))
		x -= 0.17
	for i in 9: _b(k, 0.30 - i * 0.12, yt - 0.20 + (0.02 if i % 3 else 0.0), a + 0.11, 0.08, 0.12 - (i % 3) * 0.02, 0.01, Color("ffb52a80"))
	for z in [-3.55, -2.45, -1.35, -0.25, 0.85, 1.95, 3.05, 4.15, b - 0.05]: _b2(k, W - 0.045, (yw + yt - 0.38) / 2, z, 0.05, yt - 0.38 - yw, 0.08, Color("26292c"))
	_pane(g, W - 0.03, a + 0.12, b, yw, yt - 0.36)
	_b(k, 0, 0.83, b - 0.02, W * 2, 0.94, 0.06, col); _b(k, 0, yt - 0.20, b - 0.02, W * 2, 0.40, 0.06, cr); _b2(k, W - 0.08, 1.9, b - 0.02, 0.16, 1.3, 0.06, col); Milsmith._glass(g, Vector3(-1.1, yw, b), Vector3(1.1, yw, b), Vector3(1.1, yt - 0.38, b), Vector3(-1.1, yt - 0.38, b))
	for i in 5: _b(k, 0, 0.62 + i * 0.07, b + 0.015, 1.4, 0.025, 0.02, DARK)
	_b(k, 0, 0.57, 0, W * 2 - 0.1, 0.06, b - a - 0.2, Color("4b5257")); _b(k, 0.1, 0.605, 0.3, 0.42, 0.012, 7.4, Color("6d767c")); _slab(k, [[a + 0.3, 1.05], [a + 0.3, yw - 0.02], [b - 0.05, yw - 0.02], [b - 0.05, 1.05]], W - 0.09, W - 0.06, Color("a9b0aa")); for q in [[a + 0.3, -3.26], [-2.04, 1.74], [2.96, b - 0.05]]: _slab(k, [[q[0], 0.62], [q[0], 1.05], [q[1], 1.05], [q[1], 0.62]], W - 0.09, W - 0.06, Color("a9b0aa"))
	# double doors by the driver
	_b(k, W + 0.008, 1.48, -3.85, 0.014, 2.06, 1.12, DARK); for z in [-4.12, -3.58]: _b(k, W + 0.018, 1.50, z, 0.014, 1.90, 0.46, col.darkened(0.1)); _b(k, W + 0.028, 1.72, z, 0.012, 1.2, 0.36, Color("33454f")); _b(k, W + 0.028, 0.86, z, 0.012, 0.36, 0.36, Color("33454f"))
	Milsmith._dash(k, out, p[0], W - 0.1, a + 0.10, Color("565c5e")); Helismith._seat(k, p[0], Color("2c3a4a"), true); _b(k, -0.72, 1.3, -2.95, 0.95, 1.4, 0.04, Color("8f979a")); _b(k, 0.15, 1.05, -3.75, 0.24, 0.9, 0.24, Color("c8a01e")) # ticket machine
	for i in range(1, p.size()):
		var q: Vector3 = p[i]; _b(k, q.x, q.y + 0.36, q.z + 0.02, 0.44, 0.10, 0.44, Color("28508c")); k.xf = Transform3D(Basis(Vector3.RIGHT, 0.1), q + Vector3(0, 0.74, 0.27)); k.box(Vector3.ZERO, Vector3(0.44, 0.70, 0.07), Color("28508c"), false); k.box(Vector3(0, 0.36, 0), Vector3(0.44, 0.04, 0.08), Color("e8c21e"), false); k.xf = Transform3D.IDENTITY; _b(k, q.x, q.y + 0.15, q.z + 0.05, 0.08, 0.32, 0.3, STEEL)
	for z in [-2.4, -0.9, 0.8, 2.5]: k.cyl(Vector3(0.24, 1.72, z), 0.018, 2.3, Color("e8c21e"), Vector3.UP, 8)
	for s in [-0.24, 0.55]: _b(k, s, 2.52, 0.4, 0.025, 0.025, 6.6, Color("e8c21e")); for i in 9: _b(k, s, 2.44, -2.6 + i * 0.72, 0.02, 0.14, 0.05, DARK)
	_b(k, 0, yt - 0.08, 0.2, 0.3, 0.02, 7.0, Color("f4fbff80"))
	_b(k, 0, 0.42, a - 0.04, W * 2, 0.24, 0.14, DARK); _b(k, 0, 0.42, b + 0.05, W * 2, 0.20, 0.12, DARK); _lights(k, 0.90, 0.74, 1.0, a, b)
	for s in [-1.0, 1.0]: _bar(k, Vector3(s * (W - 0.05), yt - 0.3, a + 0.16), Vector3(s * (W + 0.16), yt - 0.38, a - 0.16), 0.03, DARK); _b(k, s * (W + 0.16), yt - 0.64, a - 0.16, 0.18, 0.46, 0.07, DARK)
	for s in [-1.0, 1.0]: _b(k, s * (W + 0.006), 0.95, 0.0, 0.012, 0.34, 2.6, cr); for i in 4: _b(k, s * (W + 0.014), 0.95, -0.96 + i * 0.64, 0.012, 0.2, 0.44, [Color("2a6f78"), Color("e8641b"), Color("2a6f78"), Color("e8a51e")][i])
	_wheels(out, 0.47, 0.28, 1.06, [-2.65, 2.35]); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

static func _lorry(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var g := Kit.new(); var W := 1.16; var a := -3.70; var e := -1.92; var cr := Color("e9ebe8")
	_cab(k, g, out, p[0], a, e, W, 0.62, 1.70, 2.76, col, e - 0.10); _side(k, W, a + 0.06, e, 0.62, 1.70, [[-2.72, 0.48]], col); _slab(k, [[e - 0.05, 0.62], [e - 0.05, 2.7], [e, 2.7], [e, 0.62]], 0.0, W - 0.02, col)
	for q in p: Helismith._seat(k, q, Color("30363a"), true)
	_b(k, 0, 1.28, a - 0.01, 1.7, 0.44, 0.04, DARK); for i in 4: _b(k, 0, 1.12 + i * 0.11, a - 0.035, 1.64, 0.03, 0.02, CHROME)
	_b(k, 0, 0.60, a - 0.03, W * 2 + 0.06, 0.34, 0.20, Color("2a2d30")); _lights(k, 0.84, 0.90, 0.75, a - 0.0, 3.62); _b(k, 0, 0.60, a - 0.14, 0.5, 0.11, 0.01, Color("e8e3c0"))
	_slab(k, [[a + 0.5, 2.78], [e - 0.35, 3.22], [e, 3.26], [e, 2.78]], 0.0, W - 0.14, col); for s in [-0.7, 0.0, 0.7]: _b(k, s, 2.84, a + 0.42, 0.14, 0.05, 0.05, AMBER) # wind deflector
	_b2(k, W + 0.012, 1.50, -2.10, 0.02, 0.03, 0.18, DARK); _b2(k, W - 0.03, 0.52, -3.34, 0.14, 0.05, 0.42, DARK)
	_b(k, 0, 0.72, 0.85, 0.9, 0.18, 5.6, DARK) # chassis
	var z0 := -1.72; var z1 := 3.62; var B := 1.25
	_b(k, 0, 1.06, (z0 + z1) / 2, B * 2, 0.14, z1 - z0, Color("3a3f42")); _b(k, 0, 2.20, (z0 + z1) / 2, B * 2 - 0.02, 2.14, z1 - z0 - 0.02, cr); _b(k, 0, 3.27, (z0 + z1) / 2, B * 2 + 0.02, 0.06, z1 - z0, STEEL)
	for x in [-1.0, 1.0]: for z in [z0 + 0.02, z1 - 0.02]: _b(k, x * (B - 0.02), 2.20, z, 0.09, 2.16, 0.09, STEEL)
	_b2(k, B, 1.62, 0.95, 0.014, 0.34, 5.2, col); _b2(k, B, 1.90, 0.95, 0.014, 0.08, 5.2, Color("e8a51e"))
	for s in [-1.0, 1.0]: # a cube-shaped badge
		for q in [[0.0, 0.0, 0.5, 0.5, col], [0.09, 0.09, 0.32, 0.32, Color("e8a51e")]]: _b(k, s * (B + 0.004 + q[0] * 0.1), 2.55, 0.95, 0.014, q[2], q[3], q[4])
	for s in [-1.0, 1.0]: _b(k, s * 0.60, 2.18, z1 + 0.01, 1.14, 2.0, 0.03, Color("dcdfdc")); _b(k, s * 0.10, 2.1, z1 + 0.04, 0.03, 1.9, 0.03, STEEL); _b(k, s * 0.10, 1.7, z1 + 0.06, 0.05, 0.2, 0.04, DARK); for y in [1.4, 2.2, 3.0]: _b(k, s * 1.14, y, z1 + 0.03, 0.12, 0.06, 0.03, STEEL)
	_b(k, 0, 0.56, z1 - 0.05, 2.2, 0.12, 0.10, Color("d23a2a")); _pair(k, Vector3(0.8, 1.0, z1 - 0.1), Vector3(0.8, 0.56, z1 - 0.05), 0.06, DARK)
	_b2(k, 1.12, 0.72, 0.20, 0.05, 0.42, 1.7, STEEL); k.cyl(Vector3(-0.85, 0.72, -1.1), 0.26, 0.8, STEEL, Vector3.BACK, 16); _b2(k, 0.95, 1.00, 2.10, 0.42, 0.04, 1.2, DARK); _b2(k, 0.95, 0.62, 2.74, 0.40, 0.6, 0.03, DARK)
	_wheels(out, 0.48, 0.30, 0.98, [-2.72, 2.10]); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

static func _fire(out: Dictionary, col: Color, p: Array) -> void:
	var k := Kit.new(); var g := Kit.new(); var W := 1.22; var a := -3.92; var e := -1.22; var b := 3.92; var ye := Color("f0dc3c"); var wh := Color("eef0ee"); var ar := [[-2.55, 0.48], [2.15, 0.48]]
	_cab(k, g, out, p[0], a, e, W, 0.50, 1.58, 2.66, col, -2.32); _side(k, W, a + 0.06, e, 0.50, 1.58, [ar[0]], col); _pane(g, W - 0.05, -2.32, e, 1.58, 2.58); _pair(k, Vector3(W - 0.05, 1.58, e - 0.05), Vector3(W - 0.07, 2.6, e - 0.05), 0.10, col)
	for i in p.size(): Helismith._seat(k, p[i], Color("30363a"), true)
	_slab(k, [[e - 0.05, 0.5], [e - 0.05, 2.62], [e, 2.62], [e, 0.5]], 0.0, W - 0.03, col)
	_b(k, 0, 1.16, a - 0.01, 1.5, 0.36, 0.04, DARK); for i in 3: _b(k, 0, 1.05 + i * 0.11, a - 0.035, 1.44, 0.03, 0.02, CHROME)
	_b(k, 0, 0.56, a - 0.06, W * 2 + 0.06, 0.34, 0.26, wh); _lights(k, 0.88, 0.90, 1.0, a, b); _b(k, 0, 1.46, a - 0.01, 1.9, 0.10, 0.02, wh)
	_side(k, W, e, b, 0.50, 1.10, [ar[1]], col); _b(k, 0, 1.80, (e + b) / 2, W * 2 - 0.10, 1.50, b - e - 0.04, col.darkened(0.15)); _b(k, 0, 2.58, (e + b) / 2, W * 2, 0.10, b - e, col); _slab(k, [[e, 2.38], [e, 2.60], [b, 2.60], [b, 2.38]], W - 0.05, W, col)
	for q in [[-0.62, 0.98], [0.52, 0.98], [1.66, 0.98], [2.80, 1.0]]: # roller shutters
		for i in 12: _b2(k, W - 0.035, 1.17 + i * 0.10, q[0] + 0.10, 0.03, 0.085, q[1], Color("b9bfc3") if i % 2 else Color("c6ccd0"))
		_b2(k, W - 0.01, 1.18, q[0] + 0.10, 0.03, 0.03, 0.30, DARK)
	for z in [e + 0.03, -0.0, 1.14, 2.28, b - 0.05]: _b2(k, W - 0.02, 1.74, z, 0.05, 1.30, 0.10, col)
	for s in [-1.0, 1.0]: for i in 26: _b(k, s * (W + 0.006), 0.92 if i % 2 else 1.02, -1.10 + i * 0.19, 0.012, 0.10, 0.19, ye)
	_b2(k, W + 0.006, 1.46, (a + e) / 2 + 0.1, 0.012, 0.10, e - a - 0.3, wh)
	for i in 8: k.xf = Transform3D(Basis(Vector3.BACK, 0.7), Vector3(-0.98 + i * 0.28, 1.0, b + 0.012)); k.box(Vector3.ZERO, Vector3(0.10, 0.62, 0.01), ye, false); k.xf = Transform3D.IDENTITY
	_b(k, 0, 1.85, b - 0.0, 1.5, 0.95, 0.03, Color("c6ccd0")); for i in 9: _b(k, 0, 1.42 + i * 0.105, b + 0.02, 1.5, 0.012, 0.01, Color("8d9498")); _b(k, 0, 0.50, b + 0.06, W * 2, 0.16, 0.2, DARK)
	# ladder, hose reel and lockers on the roof
	for s in [-1.0, 1.0]: _b(k, 0.42 + s * 0.24, 2.86, 0.55, 0.05, 0.09, 6.2, STEEL); _b(k, 0.42 + s * 0.19, 2.95, 0.85, 0.04, 0.08, 5.6, Color("aab1b5"))
	for i in 18: _b(k, 0.42, 2.88, -2.4 + i * 0.35, 0.46, 0.03, 0.04, STEEL)
	for z in [-0.9, 2.9]: _b(k, 0.42, 2.72, z, 0.7, 0.14, 0.10, DARK)
	_b(k, -0.62, 2.76, 0.6, 0.62, 0.26, 2.4, STEEL); k.cyl(Vector3(-0.62, 2.84, 2.8), 0.24, 0.5, Color("c9402a"), Vector3.RIGHT, 16); _b2(k, W - 0.06, 2.70, (e + b) / 2, 0.04, 0.12, b - e - 0.2, STEEL)
	_b(k, 0, 2.72, -3.25, 1.9, 0.07, 0.36, DARK)
	for n in [["bar_r", -0.5], ["bar_b", 0.5]]:
		var q := Kit.new(); q.box(Vector3.ZERO, Vector3(0.84, 0.17, 0.30), Color("2f7dff80"), false); q.box(Vector3(n[1] * 0.6, -1.62, -0.72), Vector3(0.16, 0.07, 0.03), Color("2f7dff80"), false); out[n[0]] = [q.mesh(), Vector3(n[1], 2.83, -3.25)]
	_wheels(out, 0.48, 0.30, 1.04, [ar[0][0], ar[1][0]]); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

## One van, two jobs: parcels or ice cream.
static func _van(out: Dictionary, col: Color, d: Array, m: String) -> void:
	var k := Kit.new(); var g := Kit.new(); var ice := m == "Ice cream van"; var inn := Color("8f9698"); var ac := Color("e87fa6") if ice else Color("f0b429"); var zs := [-1.98, 1.72]
	_b(k, 0, 0.42, 0, 1.6, 0.16, 5.2, DARK); _b(k, 0, 0.53, 0.40, 2.0, 0.05, 4.5, Color("33383a"))
	_slab(k, [[-2.72, 0.5], [-2.78, 0.85], [-2.6, 1.08], [-1.9, 1.28], [-1.9, 0.5]], 0.0, 0.76, col)
	_slab(k, [[-2.70, 0.86], [-2.6, 1.05], [-1.9, 1.25], [-1.9, 0.9]], 0.74, 1.0, col); _slab(k, [[-2.7, 0.5], [-2.72, 0.88], [-2.40, 0.88], [-2.44, 0.5]], 0.74, 1.0, col)
	_b(k, 0, 0.82, -2.77, 1.0, 0.18, 0.04, DARK); for i in 3: _b(k, 0, 0.77 + i * 0.05, -2.795, 0.96, 0.016, 0.02, CHROME)
	_b(k, 0, 0.50, -2.76, 2.02, 0.2, 0.16, CHROME if ice else DARK); _b(k, 0, 0.50, 2.76, 2.1, 0.16, 0.14, CHROME if ice else DARK); _b(k, 0, 0.68, 2.755, 0.5, 0.11, 0.02, Color("e8e3c0"))
	if ice:
		for s in [-1.0, 1.0]: k.cyl(Vector3(s * 0.78, 0.86, -2.77), 0.12, 0.08, CHROME, Vector3.FORWARD, 18); k.cyl(Vector3(s * 0.78, 0.86, -2.82), 0.10, 0.02, LAMP, Vector3.FORWARD, 18); _b(k, s * 0.98, 0.95, 2.76, 0.12, 0.34, 0.04, RED)
	else: _lights(k, 0.80, 0.86, 1.05, -2.74, 2.74)
	_slab(k, [[-1.46, 0.5], [-1.9, 0.9], [-1.9, 1.27], [-0.60, 1.27], [-0.60, 0.5]], 0.97, 1.02, col); _slab(k, [[-1.75, 0.95], [-1.75, 1.2], [-0.7, 1.2], [-0.7, 0.62], [-1.4, 0.62]], 0.945, 0.97, inn.darkened(0.3)); _slab(k, [[-1.96, 0.5], [-1.96, 1.26], [-1.86, 1.26], [-1.86, 0.5]], 0.0, 0.98, col)
	for s in [-1.0, 1.0]:
		_b(k, s * 1.03, 1.12, -0.8, 0.03, 0.03, 0.14, DARK); _bar(k, Vector3(s * 0.96, 1.26, -1.88), Vector3(s * 0.88, 2.06, -1.36), 0.07, col); _bar(k, Vector3(s * 0.98, 1.26, -0.62), Vector3(s * 0.9, 2.06, -0.62), 0.09, col)
		Milsmith._glass(g, Vector3(s * 0.98, 1.27, -1.8), Vector3(s * 0.98, 1.27, -0.66), Vector3(s * 0.9, 2.03, -0.66), Vector3(s * 0.9, 2.03, -1.33))
	Milsmith._glass(g, Vector3(-0.94, 1.27, -1.9), Vector3(0.94, 1.27, -1.9), Vector3(0.87, 2.05, -1.38), Vector3(-0.87, 2.05, -1.38))
	_b(k, 0, 2.08, -0.98, 1.86, 0.07, 0.84, col); _b(k, 0, 2.04, -0.98, 1.78, 0.02, 0.8, inn); Milsmith._dash(k, out, d[0], 0.93, -1.86, Color("5a6062")); for q in d: Helismith._seat(k, q, Color("3b4a58"), true)
	var a := -0.58; var b := 2.72; var T := 2.52; var W := 1.09
	_side(k, W, a, b, 0.5, 1.30, [[1.72, 0.39]], col); _slab(k, [[a - 0.5, 2.08], [a, T], [a, 2.08]], 0.0, 1.0, col); _b(k, 0, T + 0.02, (a + b) / 2, W * 2, 0.07, b - a, col); _slab(k, [[a, 1.95], [a, T], [a + 0.05, T], [a + 0.05, 1.95]], 0.0, W - 0.02, col)
	for s in [-1.0, 1.0]: _b(k, s * 0.54, 1.52, b, 1.04, 2.0, 0.05, col); _b(k, s * 0.52, 2.05, b + 0.03, 0.56, 0.42, 0.012, Color("33454f")); _b(k, s * 0.09, 1.3, b + 0.045, 0.04, 0.3, 0.04, DARK); _b(k, 0, 1.52, b + 0.028, 0.012, 1.96, 0.006, DARK)
	Milsmith._mirror(k, 0.96, 1.42, -1.75, col, 0.3)
	if not ice:
		_slab(k, [[a, 1.30], [a, T], [b, T], [b, 1.30]], W - 0.05, W, col); _b2(k, W + 0.004, 1.02, 0.55, 0.01, 0.10, 2.2, ac); _b2(k, W + 0.004, 1.50, 0.62, 0.008, 1.7, 0.012, DARK); _b2(k, W + 0.012, 1.95, 1.0, 0.02, 0.05, 3.2, col.darkened(0.25))
		for s in [-1.0, 1.0]: # a parcel with a ribbon
			_b(k, s * (W + 0.006), 1.68, 1.55, 0.012, 0.62, 0.72, Color("c79a5e")); _b(k, s * (W + 0.014), 1.68, 1.55, 0.012, 0.62, 0.09, ac); _b(k, s * (W + 0.014), 1.68, 1.55, 0.012, 0.09, 0.72, ac)
			for e in [-1.0, 1.0]: k.xf = Transform3D(Basis(Vector3.RIGHT, e * 0.6), Vector3(s * (W + 0.010), 2.06, 1.55 + e * 0.10)); k.box(Vector3.ZERO, Vector3(0.012, 0.10, 0.20), ac, false); k.xf = Transform3D.IDENTITY
		for s in [-1.0, 1.0]: for y in [0.95, 1.45, 1.95]: _b(k, s * 0.80, y, 1.1, 0.44, 0.03, 3.0, STEEL); for i in 5: _b(k, s * 0.80, y + 0.14 + 0.03 * (i % 2), -0.1 + i * 0.58, 0.36, 0.26 + 0.06 * (i % 2), 0.42, [Color("b98a52"), Color("c79a5e"), Color("a87a45")][(i + int(y * 4)) % 3])
	else:
		_slab(k, [[a, 1.30], [a, T], [-0.10, T], [-0.10, 1.30]], W - 0.05, W, col); _slab(k, [[1.60, 1.30], [1.60, T], [b, T], [b, 1.30]], W - 0.05, W, col); _slab(k, [[-0.10, 2.20], [-0.10, T], [1.60, T], [1.60, 2.20]], W - 0.05, W, col)
		Milsmith._glass(g, Vector3(-W + 0.02, 1.30, -0.1), Vector3(-W + 0.02, 1.30, 1.6), Vector3(-W + 0.02, 2.2, 1.6), Vector3(-W + 0.02, 2.2, -0.1)) # window one side, hatch the other
		_b(k, W + 0.10, 1.29, 0.75, 0.34, 0.04, 1.8, wh_()); for i in 9: k.xf = Transform3D(Basis(Vector3.BACK, -0.45), Vector3(W + 0.26, 2.20, -0.05 + i * 0.20)); k.box(Vector3.ZERO, Vector3(0.62, 0.03, 0.20), ac if i % 2 else wh_(), false); k.xf = Transform3D.IDENTITY
		_b(k, -0.70, 1.0, 0.8, 0.6, 0.9, 1.8, Color("dfe5e6")); _b(k, 0.72, 0.90, 0.8, 0.5, 0.7, 1.7, Color("c9d2d4")); for i in 4: k.cyl(Vector3(0.72, 1.27, 0.2 + i * 0.36), 0.13, 0.05, [Color("f7c6d6"), Color("f6eccb"), Color("7a4a2c"), Color("bfe6c4")][i], Vector3.UP, 14)
		for q in [[0.62, 0.10], [1.16, 0.06]]: _slab(k, [[a, q[0]], [a, q[0] + q[1]], [1.16, q[0] + q[1]], [1.16, q[0]]], W, W + 0.006, ac)
		var cs := [Color("e87fa6"), Color("6fc4d8"), Color("f0c22e"), Color("8fcf7a"), Color("b48ad8")]
		for s in [-1.0, 1.0]:
			for i in 22: k.xf = Transform3D(Basis(Vector3.RIGHT, i * 1.3), Vector3(s * (W + 0.006), 1.40 + fmod(i * 0.37, 0.95) if i % 2 else 0.80 + fmod(i * 0.13, 0.3), -0.50 + fmod(i * 0.17, 0.34) if i < 8 else 1.72 + fmod(i * 0.29, 0.92))); k.box(Vector3.ZERO, Vector3(0.01, 0.035, 0.11), cs[i % 5], false)
			k.xf = Transform3D.IDENTITY
		for z in [-0.45, 2.55]: for i in 9: k.cyl(Vector3(-0.96 + i * 0.24, T + 0.09, z), 0.05, 0.06, [Color("ffd25a80"), Color("ff8fb680")][i % 2], Vector3.UP, 8)
		# the cone
		var c := Vector3(0, T + 0.05, 1.05); var waf := Color("d79a4e")
		k.cyl(c + Vector3(0, 0.22, 0), 0.05, 0.44, waf, Vector3.UP, 14, 0.24); for i in 3: k.cyl(c + Vector3(0, 0.10 + i * 0.13, 0), 0.10 + i * 0.062, 0.02, waf.darkened(0.25), Vector3.UP, 14)
		for q in [[0.46, 0.27, 0.25], [0.55, 0.26, 0.19], [0.64, 0.20, 0.13], [0.73, 0.14, 0.05]]: k.cyl(c + Vector3(0, q[0], 0), q[1], 0.10, Color("fff3ea") if int(q[0] * 100) % 2 else Color("f9dbe6"), Vector3.UP, 16, q[2])
		_bar(k, c + Vector3(0.10, 0.62, 0), c + Vector3(0.24, 0.98, 0), 0.07, Color("6b4126"))
	_wheels(out, 0.39, 0.24, 0.94, zs); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

static func wh_() -> Color: return Color("f8f6f0")
