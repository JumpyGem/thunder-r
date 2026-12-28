class_name Jetsmith
extends RefCounted
## The other jets. They all share one cabin and undercarriage, so everything that works in the first fighter works in these too.

const DARK := Color("1f2326"); const STEEL := Color("7d868b"); const RUB := Color("1d1e20")
const EYE := Vector3(0, 2.72, -2.21)
const BACK := Vector3(0, 2.86, -0.85) # the second seat, a little higher so its passenger sees over the pilot
const MODELS := ["Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet", "Boar ground attacker"]
const ALL := ["Fighter jet", "Viper light fighter", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet", "Boar ground attacker"]
const SAY := {
	"Fighter jet": "Good at everything", "Viper light fighter": "Small and nimble, turns tightest, fewer missiles", "Arrow interceptor": "Fastest by far and full of missiles, but wide in a turn",
	"Titan heavy fighter": "Big, tough and heavily armed", "Shade stealth jet": "Slow to lock on to", "Boar ground attacker": "Slow and very tough, huge cannon and rockets"}

static func _bar(k: Kit, a: Vector3, b: Vector3, t: float, c: Color) -> void: Helismith._bar(k, a, b, t, c)

## Canopy, seat and undercarriage.
static func _cabin(out: Dictionary, k: Kit, cn: Kit, gl: Kit, gk: Kit, two := false) -> void:
	var top := [[-3.55, 0.16, 0.05, 2.28], [-3.05, 0.36, 0.42, 2.26], [-2.4, 0.43, 0.72, 2.28], [-1.7, 0.42, 0.72, 2.3], [-1.05, 0.31, 0.44, 2.36]]
	if two: top = [[-3.55, 0.16, 0.05, 2.28], [-3.05, 0.36, 0.42, 2.26], [-2.4, 0.43, 0.74, 2.28], [-1.55, 0.45, 0.88, 2.3], [-0.7, 0.44, 0.88, 2.32], [0.0, 0.38, 0.7, 2.36], [0.5, 0.31, 0.46, 2.38]]
	Milsmith._loft(cn, gl, top, 12, func(_j, i, _m): return null if i < 5 or i == 11 else DARK, 0.0)
	for q in ([top[1], top[-1]] if not two else [top[1], top[3], top[-1]]):
		for i in 6: var a0 := PI * i / 6; var a1 := PI * (i + 1) / 6; _bar(cn, Vector3(cos(a0) * q[1], q[3] + sin(a0) * q[2], q[0]), Vector3(cos(a1) * q[1], q[3] + sin(a1) * q[2], q[0]), 0.035, DARK)
	for i in (2 if two else 1): # each seat is a piece of its own, so nobody's own headrest is in the way when they look back
		var sk := Kit.new(); var o := Vector3(0, i * 0.12, i * 1.36)
		sk.box(Vector3(0, 2.3, -1.78) + o, Vector3(0.36, 0.7, 0.12), Color("3a3f35"), false); sk.box(Vector3(0, 2.72, -1.8) + o, Vector3(0.24, 0.14, 0.12), Color("a8322a"), false); out["seat%d" % i] = [sk.mesh(), Vector3.ZERO]
	var bz := 0.51 if two else -1.04
	k.quad(Vector3(0.3, 2.05, bz), Vector3(-0.3, 2.05, bz), Vector3(-0.26, 2.66, bz), Vector3(0.26, 2.66, bz), DARK)
	for q in [Vector3(-0.9, 0.34, 2.0), Vector3(0.9, 0.34, 2.0), Vector3(0, 0.34, -3.6)]:
		var nose: bool = q.x == 0; var o = q + Vector3(signf(q.x) * -0.13, 0, 0)
		gk.cyl(q, 0.34 if not nose else 0.33, 0.2, RUB, Vector3.RIGHT, 14); gk.cyl(q, 0.18, 0.22, STEEL, Vector3.RIGHT, 10)
		_bar(gk, o, o + Vector3(0, 1.05, 0.1), 0.09, Color("c9ced0")); _bar(gk, o + Vector3(0, 0.4, 0), o + Vector3(0, 1.0, -0.6 if not nose else 0.7), 0.05, STEEL)
		if nose: gk.cyl(q + Vector3(0, 0.62, -0.14), 0.08, 0.05, Color("fff7d880"), Vector3.FORWARD, 10)

static func _nozzle(k: Kit, x: float, y: float, z: float, r: float) -> void:
	k.cyl(Vector3(x, y, z), r, 0.9, Color("5a5f62"), Vector3.BACK, 16, r * 0.95); k.cyl(Vector3(x, y, z + 0.66), r * 0.95, 0.46, Color("3a3d3f"), Vector3.BACK, 16, r * 0.78); k.cyl(Vector3(x, y, z + 0.892), r * 0.66, 0.012, Color("140c08"), Vector3.BACK, 16)
	for i in 12: var a := TAU * i / 12; _bar(k, Vector3(x + cos(a) * r * 0.96, y + sin(a) * r * 0.96, z + 0.44), Vector3(x + cos(a) * r * 0.78, y + sin(a) * r * 0.78, z + 0.89), 0.03, Color("26282a"))

static func _flame(out: Dictionary, at: Array, r: float) -> void:
	var f := Kit.new()
	for p in at: f.cyl(p + Vector3(0, 0, 0.95), r * 0.62, 1.9, Color(1.0, 0.55, 0.18, 0.5), Vector3.BACK, 10, 0.03); f.cyl(p + Vector3(0, 0, 0.55), r * 0.36, 1.2, Color(0.75, 0.85, 1.0, 0.5), Vector3.BACK, 8, 0.02)
	out["flame"] = [f.mesh(), Vector3.ZERO]

## A square intake on each side, running back into the body.
static func _intake(k: Kit, x0: float, x1: float, y0: float, y1: float, z: float, back: float, col: Color, c2: Color) -> void:
	for s in [-1.0, 1.0]:
		var o := [Vector3(s * x0, y1, z - 0.3), Vector3(s * x1, y1 - 0.06, z), Vector3(s * x1, y0, z + 0.15), Vector3(s * x0, y0 - 0.04, z - 0.1)]
		var b := [Vector3(s * x0 * 0.95, y1 + 0.04, back), Vector3(s * x1 * 0.94, y1 - 0.1, back), Vector3(s * x1 * 0.94, y0 + 0.04, back), Vector3(s * x0 * 0.95, y0, back)]
		Milsmith._poly(k, o.map(func(p): return p + Vector3(0, 0, 0.08)), Vector3.FORWARD, Color("0d0f10"))
		for i in 4: Milsmith._poly(k, [o[i], o[(i + 1) % 4], b[(i + 1) % 4], b[i]], [Vector3.UP, Vector3(s, 0, 0), Vector3.DOWN, Vector3(-s, 0, 0)][i], [col, col, col.lightened(0.15), col][i])
		Milsmith._poly(k, b, Vector3.BACK, col)
		for i in 4: _bar(k, o[i], o[(i + 1) % 4], 0.04, c2)

static func _pylon(k: Kit, x: float, z: float, y: float, c: Color) -> void:
	for s in [-1.0, 1.0]: k.taper(Vector3(s * x, y, z), Vector3(0.07, 0.4, 1.1), Vector2(1, 0.7), c, false)

static func _arm(out: Dictionary, spots: Array) -> void:
	var ms := Milsmith.missile()
	for i in spots.size() * 2: var p: Vector3 = spots[i / 2]; out["m%d" % i] = [ms, Vector3(p.x * (-1.0 if i % 2 == 0 else 1.0), p.y, p.z)]

static func _tips(k: Kit, x: float, y: float, z: float) -> void:
	for s in [-1.0, 1.0]: k.box(Vector3(s * x, y, z), Vector3(0.07, 0.07, 0.12), Color("ff3a2c80") if s < 0 else Color("36e06080"), false)

static func build(m: String, out: Dictionary, col: Color, c2: Color, own := false) -> void:
	var k := Kit.new(); var cn := Kit.new(); var gl := Kit.new(); var gk := Kit.new()
	if own: pass # painted to order
	elif m == "Shade stealth jet": col = col.lerp(Color("2b2f33"), 0.78); c2 = col.lightened(0.07)
	elif m == "Boar ground attacker": col = col.lerp(Color("6d7568"), 0.35)
	elif m == "Arrow interceptor": col = col.lerp(Color("aab3b8"), 0.45)
	var lo := col.lightened(0.18)
	var skin := func(_j, i, p: Vector3): return lo if p.y < 1.62 else (c2 if int(floor(p.z * 0.8) + i) % 5 == 0 else col)
	var nose := func(j, i, p): return Color("2c3032") if j < 2 else skin.call(j, i, p)
	var two := m == "Viper twin-seat"
	_cabin(out, k, cn, gl, gk, two)
	match m:
		"Viper light fighter", "Viper twin-seat":
			if not two: Milsmith._loft(cn, gl, [[-6.3, 0.03, 0.03, 1.78], [-5.9, 0.15, 0.14, 1.78], [-5.1, 0.32, 0.31, 1.78], [-4.3, 0.47, 0.46, 1.78], [-3.4, 0.58, 0.58, 1.78], [-2.2, 0.68, 0.64, 1.77], [-0.8, 0.74, 0.68, 1.76]], 14, nose)
			else: # in three pieces, so each seat only hides the part it sits in
				var mk := Kit.new()
				Milsmith._loft(k, gl, [[-6.3, 0.03, 0.03, 1.78], [-5.9, 0.15, 0.14, 1.78], [-5.1, 0.32, 0.31, 1.78], [-4.3, 0.47, 0.46, 1.78], [-3.4, 0.58, 0.58, 1.78], [-3.15, 0.6, 0.592, 1.778]], 14, nose)
				Milsmith._loft(mk, gl, [[-3.15, 0.6, 0.592, 1.778], [-2.2, 0.68, 0.64, 1.77], [-1.75, 0.7, 0.653, 1.767]], 14, skin)
				Milsmith._loft(cn, gl, [[-1.75, 0.7, 0.653, 1.767], [-0.8, 0.74, 0.68, 1.76]], 14, skin); out["mid"] = [mk.mesh(), Vector3.ZERO]
			_bar(k if two else cn, Vector3(0, 1.78, -6.25), Vector3(0, 1.78, -6.85), 0.025, STEEL)
			Milsmith._loft(k, gl, [[-0.8, 0.74, 0.68, 1.76], [1.0, 0.9, 0.7, 1.74], [3.2, 0.82, 0.68, 1.75], [5.0, 0.62, 0.6, 1.78]], 14, skin)
			Milsmith._loft(k, gl, [[-1.05, 0.3, 0.32, 2.36], [-0.2, 0.36, 0.44, 2.3], [2.4, 0.26, 0.36, 2.25], [4.6, 0.1, 0.14, 2.2]] if not two else [[0.5, 0.31, 0.44, 2.38], [1.3, 0.38, 0.52, 2.32], [3.0, 0.32, 0.46, 2.27], [4.6, 0.14, 0.22, 2.24]], 10, func(_j, _i, _p): return col)
			# the big mouth under the belly
			Milsmith._loft(k, gl, [[-2.3, 0.56, 0.3, 1.02], [-1.0, 0.6, 0.36, 1.1], [1.4, 0.56, 0.4, 1.3], [3.0, 0.3, 0.2, 1.4]], 12, func(_j, _i, _p): return lo)
			k.cyl(Vector3(0, 1.02, -2.27), 0.3, 0.02, Color("0d0f10"), Vector3.FORWARD, 14); k.box(Vector3(0, 1.02, -2.28), Vector3(0.74, 0.3, 0.02), Color("0d0f10"), false)
			for i in 12: var a0 := TAU * (i + 0.5) / 12; var a1 := TAU * (i + 1.5) / 12; _bar(k, Vector3(cos(a0) * 0.56, 1.02 + sin(a0) * 0.3, -2.3), Vector3(cos(a1) * 0.56, 1.02 + sin(a1) * 0.3, -2.3), 0.045, c2)
			Milsmith._wing(k, [0.72, 1.78, -0.7, 3.4, 0.17], [4.0, 1.76, 2.05, 3.15, 0.05], col); Milsmith._wing(k, [0.55, 1.95, -2.9, -0.6, 0.06], [0.95, 1.86, -0.9, -0.55, 0.04], col)
			Milsmith._wing(k, [0.6, 1.68, 4.2, 5.7, 0.1], [2.45, 1.56, 5.3, 6.1, 0.04], col)
			Milsmith._slab(k, [Vector2(2.3, 2.3), Vector2(3.2, 2.62), Vector2(4.75, 4.75), Vector2(5.85, 4.75), Vector2(5.75, 2.1)], 0.0, 0.07, col); Milsmith._slab(k, [Vector2(4.6, 4.45), Vector2(4.8, 4.78), Vector2(5.88, 4.78), Vector2(5.86, 4.45)], 0.0, 0.085, c2)
			for s in [-1.0, 1.0]: _bar(k, Vector3(s * 0.45, 1.3, 4.0), Vector3(s * 0.75, 0.85, 4.7), 0.07, c2)
			_nozzle(k, 0, 1.78, 5.3, 0.6); _flame(out, [Vector3(0, 1.78, 6.0)], 0.55); _tips(k, 4.02, 1.76, 1.7)
			k.cyl(Vector3(-0.66, 2.05, -2.5), 0.05, 0.6, DARK, Vector3.FORWARD, 8); _pylon(k, 2.5, 1.9, 1.56, c2)
			_arm(out, [Vector3(4.12, 1.76, 2.2), Vector3(2.5, 1.32, 1.7)])
		"Arrow interceptor":
			Milsmith._loft(cn, gl, [[-8.1, 0.02, 0.02, 1.72], [-7.5, 0.13, 0.13, 1.72], [-6.4, 0.27, 0.27, 1.73], [-5.0, 0.42, 0.42, 1.75], [-3.4, 0.58, 0.59, 1.76], [-2.2, 0.68, 0.65, 1.75], [-0.8, 0.8, 0.68, 1.76]], 14, nose)
			_bar(cn, Vector3(0, 1.72, -8.05), Vector3(0, 1.72, -9.0), 0.025, STEEL)
			Milsmith._loft(k, gl, [[-0.8, 0.8, 0.68, 1.76], [1.5, 1.05, 0.66, 1.75], [4.4, 1.12, 0.6, 1.75], [6.2, 0.98, 0.52, 1.75]], 14, skin)
			Milsmith._loft(k, gl, [[-1.05, 0.3, 0.32, 2.36], [0.5, 0.34, 0.44, 2.28], [3.4, 0.24, 0.34, 2.2], [5.8, 0.08, 0.1, 2.1]], 10, func(_j, _i, _p): return col)
			_intake(k, 0.74, 1.32, 1.2, 2.12, -1.5, 3.0, col, c2)
			for s in [-1.0, 1.0]: k.cyl(Vector3(s * 0.98, 1.68, -1.75), 0.24, 0.7, STEEL, Vector3.FORWARD, 12, 0.02) # shock cones
			Milsmith._wing(k, [0.95, 1.6, -2.2, 5.5, 0.22], [4.6, 1.54, 4.15, 5.35, 0.05], col); Milsmith._wing(k, [0.66, 2.05, -3.3, -2.2, 0.06], [1.75, 2.12, -2.55, -2.1, 0.03], c2)
			for s in [-1.0, 1.0]: k.box(Vector3(s * 2.7, 1.64, 5.42), Vector3(2.8, 0.05, 0.34), c2, false)
			Milsmith._slab(k, [Vector2(1.9, 2.4), Vector2(4.9, 5.0), Vector2(6.3, 5.0), Vector2(6.5, 2.1)], 0.0, 0.08, col); Milsmith._slab(k, [Vector2(4.45, 4.62), Vector2(4.88, 5.03), Vector2(6.33, 5.03), Vector2(6.36, 4.62)], 0.0, 0.095, c2)
			for s in [-1.0, 1.0]: _nozzle(k, s * 0.52, 1.75, 6.35, 0.5)
			_flame(out, [Vector3(-0.52, 1.75, 7.1), Vector3(0.52, 1.75, 7.1)], 0.48); _tips(k, 4.6, 1.54, 4.3)
			for q in [[1.7, 1.6], [2.4, 2.6], [3.1, 3.5], [3.8, 4.3]]: _pylon(k, q[0], q[1], 1.36, c2)
			_arm(out, [Vector3(3.8, 1.1, 4.1), Vector3(3.1, 1.1, 3.3), Vector3(2.4, 1.1, 2.4), Vector3(1.7, 1.1, 1.4)])
		"Titan heavy fighter":
			Milsmith._loft(cn, gl, [[-7.2, 0.03, 0.03, 1.7], [-6.7, 0.2, 0.19, 1.71], [-5.6, 0.41, 0.4, 1.73], [-4.6, 0.55, 0.54, 1.75], [-3.4, 0.68, 0.64, 1.76], [-2.2, 0.8, 0.68, 1.75], [-0.8, 0.95, 0.68, 1.76]], 14, nose)
			_bar(cn, Vector3(0, 1.7, -7.15), Vector3(0, 1.7, -7.9), 0.03, STEEL)
			Milsmith._loft(k, gl, [[-0.8, 0.95, 0.68, 1.76], [1.2, 1.5, 0.52, 1.82], [4.0, 1.62, 0.44, 1.84], [6.4, 1.3, 0.24, 1.9]], 16, skin)
			Milsmith._loft(k, gl, [[-1.05, 0.3, 0.32, 2.36], [0.2, 0.42, 0.44, 2.28], [3.4, 0.36, 0.34, 2.2], [6.2, 0.1, 0.12, 2.0]], 10, func(_j, _i, _p): return col)
			_intake(k, 0.86, 1.72, 1.02, 2.1, -1.5, 3.2, col, c2)
			for s in [-1.0, 1.0]:
				var e := Kit.new(); Milsmith._loft(e, gl, [[2.6, 0.62, 0.6, 1.6], [4.6, 0.64, 0.62, 1.62], [6.6, 0.58, 0.58, 1.68]], 14, func(_j, _i, p): return lo if p.y < 1.5 else col)
				var bs := k.V.size(); for v in e.V: k.V.append(v + Vector3(s * 1.02, 0, 0))
				k.N.append_array(e.N); k.C.append_array(e.C); for ix in e.I: k.I.append(ix + bs)
				_nozzle(k, s * 1.02, 1.68, 6.8, 0.56)
			Milsmith._wing(k, [1.45, 1.92, -1.2, 4.0, 0.25], [6.1, 1.88, 2.5, 4.05, 0.07], col); Milsmith._wing(k, [0.75, 2.05, -3.4, -0.9, 0.07], [1.5, 1.98, -1.2, -0.8, 0.05], col)
			Milsmith._wing(k, [1.6, 1.75, 5.2, 7.3, 0.14], [4.0, 1.68, 6.7, 7.8, 0.05], col)
			Milsmith._wing(k, [1.5, 2.05, 3.7, 6.7, 0.14], [1.75, 4.6, 5.6, 7.1, 0.06], col); Milsmith._wing(k, [1.72, 4.25, 5.36, 7.06, 0.1], [1.76, 4.64, 5.62, 7.13, 0.075], c2)
			_flame(out, [Vector3(-1.02, 1.68, 7.5), Vector3(1.02, 1.68, 7.5)], 0.52); _tips(k, 6.12, 1.88, 2.7)
			k.cyl(Vector3(-0.72, 2.12, -2.6), 0.06, 0.7, DARK, Vector3.FORWARD, 8); k.cyl(Vector3(0.72, 2.12, -2.6), 0.06, 0.7, DARK, Vector3.FORWARD, 8)
			for q in [[2.6, 1.6], [3.6, 2.2], [4.6, 2.8]]: _pylon(k, q[0], q[1], 1.68, c2)
			_arm(out, [Vector3(6.22, 1.88, 3.1), Vector3(4.6, 1.43, 2.6), Vector3(3.6, 1.43, 2.0), Vector3(2.6, 1.43, 1.4), Vector3(1.3, 0.92, 2.9)])
		"Shade stealth jet":
			var flat := func(_j, i, p: Vector3): return c2 if (i + int(floor(p.z * 0.45))) % 3 == 0 else col
			Milsmith._loft(cn, gl, [[-6.6, 0.03, 0.02, 1.72], [-5.4, 0.42, 0.24, 1.76], [-4.2, 0.72, 0.42, 1.8], [-3.2, 0.9, 0.56, 1.8], [-2.0, 1.05, 0.62, 1.78], [-0.8, 1.2, 0.62, 1.76]], 8, flat, 0.0)
			Milsmith._loft(k, gl, [[-0.8, 1.2, 0.62, 1.76], [1.2, 1.5, 0.6, 1.74], [3.6, 1.45, 0.5, 1.74], [5.6, 1.1, 0.3, 1.76]], 8, flat, 0.0)
			Milsmith._loft(k, gl, [[-1.05, 0.31, 0.44, 2.34], [0.4, 0.44, 0.34, 2.2], [3.0, 0.36, 0.2, 2.1], [5.0, 0.1, 0.05, 2.0]], 8, flat, 0.0)
			_intake(k, 0.95, 1.6, 1.3, 2.0, -1.5, 2.2, col, c2)
			Milsmith._wing(k, [1.2, 1.76, -1.7, 4.3, 0.2], [4.55, 1.74, 2.2, 3.1, 0.04], col); Milsmith._wing(k, [1.0, 1.72, 4.0, 5.9, 0.1], [2.9, 1.7, 5.2, 6.2, 0.04], col)
			Milsmith._wing(k, [0.95, 1.95, 3.3, 5.5, 0.1], [2.15, 3.55, 4.9, 6.1, 0.05], col)
			for s in [-1.0, 1.0]:
				k.taper(Vector3(s * 0.45, 1.76, 5.9), Vector3(0.72, 0.36, 0.9), Vector2(1, 0.9), Color("3a3d3f"), false); k.box(Vector3(s * 0.45, 1.76, 6.36), Vector3(0.6, 0.22, 0.02), Color("140c08"), false)
				for z in [0.3, 2.3]: k.box(Vector3(s * 0.4, 1.15, z), Vector3(0.7, 0.012, 1.7), col.darkened(0.3), false) # doors of the missile bay
			_flame(out, [Vector3(-0.45, 1.76, 6.4), Vector3(0.45, 1.76, 6.4)], 0.32); _tips(k, 4.5, 1.76, 2.3)
		"Boar ground attacker":
			Milsmith._loft(cn, gl, [[-6.2, 0.2, 0.2, 1.62], [-5.9, 0.42, 0.42, 1.64], [-5.0, 0.6, 0.6, 1.7], [-3.4, 0.7, 0.68, 1.74], [-2.2, 0.76, 0.7, 1.74], [-0.8, 0.8, 0.72, 1.74]], 14, skin)
			Milsmith._loft(k, gl, [[-0.8, 0.8, 0.72, 1.74], [2.0, 0.8, 0.72, 1.74], [4.6, 0.62, 0.56, 1.86], [7.6, 0.22, 0.24, 2.05]], 14, skin)
			Milsmith._loft(k, gl, [[-1.05, 0.3, 0.32, 2.36], [0.4, 0.4, 0.34, 2.24], [4.0, 0.24, 0.24, 2.18]], 10, func(_j, _i, _p): return col)
			k.cyl(Vector3(0, 1.42, -6.35), 0.2, 0.9, STEEL, Vector3.FORWARD, 12) # the cannon is as long as a car
			for i in 7: var a := TAU * i / 7; k.cyl(Vector3(cos(a) * 0.12, 1.42 + sin(a) * 0.12, -6.95), 0.04, 0.5, DARK, Vector3.FORWARD, 8)
			for s in [-1.0, 1.0]: # shark teeth
				k.box(Vector3(s * 0.56, 1.42, -5.35), Vector3(0.1, 0.24, 0.9), Color("8f2622"), false)
				for i in 5: k.box(Vector3(s * 0.6, 1.5 - (i % 2) * 0.16, -5.7 + i * 0.18), Vector3(0.09, 0.1, 0.1), Color("eceeec"), false)
				k.cyl(Vector3(s * 0.52, 1.86, -5.35), 0.1, 0.1, Color("eceeec"), Vector3(s, 0, 0), 10); k.cyl(Vector3(s * 0.56, 1.86, -5.36), 0.045, 0.1, DARK, Vector3(s, 0, 0), 8)
				var e := Kit.new(); Milsmith._loft(e, gl, [[1.5, 0.6, 0.6, 0.0], [2.1, 0.72, 0.72, 0.0], [3.4, 0.7, 0.7, 0.0], [4.5, 0.5, 0.5, 0.0]], 14, func(_j, _i, _p): return col)
				var bs := k.V.size(); for v in e.V: k.V.append(v + Vector3(s * 1.25, 2.95, 0))
				k.N.append_array(e.N); k.C.append_array(e.C); for ix in e.I: k.I.append(ix + bs)
				k.cyl(Vector3(s * 1.25, 2.95, 1.56), 0.54, 0.02, Color("15181a"), Vector3.FORWARD, 14); k.cyl(Vector3(s * 1.25, 2.95, 1.45), 0.16, 0.3, STEEL, Vector3.FORWARD, 10, 0.03); k.cyl(Vector3(s * 1.25, 2.95, 4.52), 0.4, 0.02, Color("140c08"), Vector3.BACK, 14)
				for i in 10: var a := TAU * i / 10; _bar(k, Vector3(s * 1.25, 2.95, 1.53), Vector3(s * 1.25 + cos(a) * 0.5, 2.95 + sin(a) * 0.5, 1.53), 0.05, STEEL)
				k.taper(Vector3(s * 0.75, 2.45, 2.9), Vector3(0.5, 0.7, 1.6), Vector2(1, 0.8), col, false)
				k.taper(Vector3(s * 0.95, 1.2, 1.5), Vector3(0.5, 0.5, 2.2), Vector2(0.8, 0.8), lo, false) # wheel pods
				for x in [2.6, 3.7]: k.cyl(Vector3(s * x, 1.08, 0.9), 0.23, 1.5, Color("4d5338"), Vector3.FORWARD, 12); for i in 6: var a := TAU * i / 6; k.cyl(Vector3(s * x + cos(a) * 0.13, 1.08 + sin(a) * 0.13, 0.14), 0.045, 0.02, DARK, Vector3.FORWARD, 8)
			Milsmith._wing(k, [0.7, 1.5, -0.1, 2.5, 0.32], [2.6, 1.5, 0.05, 2.4, 0.28], col); Milsmith._wing(k, [2.6, 1.5, 0.05, 2.4, 0.28], [7.1, 1.86, 0.5, 1.95, 0.13], col)
			for s in [-1.0, 1.0]: k.box(Vector3(s * 7.12, 1.8, 1.2), Vector3(0.08, 0.34, 1.5), c2, false)
			Milsmith._wing(k, [0.1, 2.08, 6.3, 7.8, 0.16], [2.75, 2.08, 6.35, 7.75, 0.12], col); Milsmith._wing(k, [2.76, 1.75, 6.1, 7.95, 0.12], [2.78, 3.75, 6.7, 7.85, 0.08], col); Milsmith._wing(k, [2.77, 3.45, 6.6, 7.88, 0.1], [2.79, 3.8, 6.72, 7.87, 0.09], c2)
			_flame(out, [Vector3(-1.25, 2.95, 4.3), Vector3(1.25, 2.95, 4.3)], 0.2); _tips(k, 7.14, 1.9, 0.6)
			for x in [2.6, 3.7, 4.9]: _pylon(k, x, 1.1, 1.36, c2)
			_arm(out, [Vector3(4.9, 1.12, 1.0)])
	gl.V = PackedVector3Array(); gl.box(Vector3(0, 2.7, -3.05), Vector3(0.02, 0.02, 0.02), DARK, false)
	out["gear"] = [gk.mesh(), Vector3.ZERO]; cn.glass_v = gl.glass_v; out["canopy"] = [cn.mesh(), Vector3.ZERO]; out["hull"] = [k.mesh(), Vector3.ZERO]
