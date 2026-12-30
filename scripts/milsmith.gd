class_name Milsmith
extends RefCounted
## Army vehicles, the motorbike and the planes. Like the helicopters, the seats come first: the wheel is where the hands are, and the body goes round the people.

## seats: floor point under each person. box: hitboxes [width, bottom, top, length, middle z].
const S := {
	"Patrol 4x4": {"seats": [Vector3(-0.41, 0.35, 0.08), Vector3(0.41, 0.35, 0.08), Vector3(-0.41, 0.35, 0.99), Vector3(0.41, 0.35, 0.99)], "box": [[1.9, 0.42, 1.16, 4.5, 0.0], [1.76, 1.16, 1.96, 2.8, 0.75]]},
	"Supply truck": {"seats": [Vector3(-0.66, 1.06, -2.3), Vector3(0.66, 1.06, -2.3)], "box": [[2.4, 0.55, 1.2, 7.1, 0.0], [2.3, 1.2, 2.68, 1.75, -2.65], [2.5, 1.2, 2.95, 5.2, 0.95]]},
	"Ambulance": {"seats": [Vector3(-0.5, 0.56, -1.0), Vector3(0.5, 0.56, -1.0), Vector3(-0.72, 0.62, 0.35), Vector3(0.72, 0.62, 0.35)], "box": [[2.1, 0.35, 1.15, 5.5, 0.0], [2.1, 1.15, 2.05, 1.0, -1.0], [2.2, 1.15, 2.55, 3.3, 1.1]]},
	"Kestrel 600": {"seats": [Vector3(0, 0.40, 0.2), Vector3(0, 0.5, 0.62)], "box": [[0.36, 0.3, 1.05, 2.0, 0.0]]},
	"Outrider": {"seats": [Vector3(0, 0.26, 0.24), Vector3(0, 0.34, 0.66)], "box": [[0.4, 0.25, 0.95, 2.3, -0.1]]},
	"Mudlark 250": {"seats": [Vector3(0, 0.52, 0.12), Vector3(0, 0.52, 0.5)], "box": [[0.34, 0.4, 1.15, 2.0, 0.0]]},
	"Dash 50": {"seats": [Vector3(0, 0.36, 0.30), Vector3(0, 0.38, 0.66)], "box": [[0.4, 0.22, 0.95, 1.7, 0.0]]},
	"Streak 1000": {"seats": [Vector3(0, 0.42, 0.2), Vector3(0, 0.56, 0.62)], "box": [[0.4, 0.28, 1.08, 2.0, 0.0]]},
	"Trailhand quad": {"seats": [Vector3(0, 0.48, 0.12), Vector3(0, 0.50, 0.52)], "box": [[1.1, 0.35, 0.95, 1.9, 0.0]]},
	"Sandflea": {"seats": [Vector3(-0.33, 0.30, 0.05), Vector3(0.33, 0.30, 0.05)], "box": [[1.35, 0.32, 0.95, 3.2, 0.0], [1.2, 0.95, 1.7, 1.5, 0.05]]},
	"Parcel van": {"seats": [Vector3(-0.5, 0.56, -1.0), Vector3(0.5, 0.56, -1.0)], "box": [[2.1, 0.35, 1.15, 5.5, 0.0], [2.1, 1.15, 2.05, 1.0, -1.0], [2.2, 1.15, 2.55, 3.3, 1.1]]},
	"Ice cream van": {"seats": [Vector3(-0.5, 0.56, -1.0), Vector3(0.5, 0.56, -1.0)], "box": [[2.1, 0.35, 1.15, 5.5, 0.0], [2.1, 1.15, 2.05, 1.0, -1.0], [2.2, 1.15, 2.55, 3.3, 1.1]]},
	"City bus": {"seats": [Vector3(-0.78, 0.62, -3.55), Vector3(-0.95, 0.62, -1.70), Vector3(0.95, 0.62, -1.70), Vector3(-0.48, 0.62, -1.70), Vector3(-0.95, 0.62, -0.85), Vector3(0.95, 0.62, -0.85), Vector3(-0.48, 0.62, -0.85), Vector3(-0.95, 0.62, 0.00), Vector3(0.95, 0.62, 0.00), Vector3(-0.48, 0.62, 0.00), Vector3(-0.95, 0.62, 0.85), Vector3(0.95, 0.62, 0.85), Vector3(-0.48, 0.62, 0.85), Vector3(-0.95, 0.62, 1.70), Vector3(0.95, 0.62, 1.70), Vector3(-0.48, 0.62, 1.70)], "box": [[2.5, 0.4, 2.95, 9.4, 0.0]]},
	"Hauler lorry": {"seats": [Vector3(-0.62, 1.10, -2.55), Vector3(0.62, 1.10, -2.55)], "box": [[2.4, 0.55, 1.1, 7.3, 0.0], [2.3, 1.1, 2.75, 1.7, -2.8], [2.5, 1.1, 3.3, 5.3, 0.95]]},
	"Fire engine": {"seats": [Vector3(-0.62, 0.98, -2.95), Vector3(0.62, 0.98, -2.95), Vector3(-0.8, 0.98, -1.75), Vector3(0.8, 0.98, -1.75), Vector3(-0.27, 0.98, -1.75), Vector3(0.27, 0.98, -1.75)], "box": [[2.45, 0.5, 2.65, 7.8, 0.0]]},
	"Main battle tank": {"box": [[3.6, 0.35, 1.35, 7.1, 0.0], [2.5, 1.35, 2.28, 3.6, 0.2]], "k": 1.0},
	"Light tank": {"box": [[2.84, 0.3, 1.07, 5.6, 0.0], [1.95, 1.07, 1.8, 2.7, 0.15]], "k": 0.79},
	"Fighter jet": {}, "Cargo plane": {},
	"Viper light fighter": {"box": [[1.4, 0.8, 2.4, 11.0, -0.3], [8.0, 1.68, 1.84, 2.2, 2.0], [0.3, 2.2, 4.7, 1.8, 4.9]]},
	"Viper twin-seat": {"box": [[1.4, 0.8, 2.6, 11.0, -0.3], [8.0, 1.68, 1.84, 2.2, 2.0], [0.3, 2.2, 4.7, 1.8, 4.9]]},
	"Arrow interceptor": {"box": [[2.0, 1.2, 2.4, 14.0, -0.6], [8.6, 1.5, 1.68, 2.6, 4.0], [0.3, 2.2, 5.0, 2.0, 5.3]]},
	"Titan heavy fighter": {"box": [[2.8, 1.1, 2.4, 13.6, 0.2], [12.0, 1.8, 1.98, 2.6, 2.4], [3.4, 2.0, 4.6, 1.8, 6.0]]},
	"Shade stealth jet": {"box": [[2.4, 1.2, 2.4, 12.4, 0.0], [8.8, 1.68, 1.84, 2.4, 2.0], [3.4, 2.0, 3.5, 1.4, 5.0]]},
	"Boar ground attacker": {"box": [[1.5, 1.1, 2.4, 13.6, 0.7], [14.0, 1.45, 1.85, 2.0, 1.2], [3.6, 2.3, 3.6, 2.8, 3.0], [5.4, 2.0, 3.7, 1.4, 7.0]]},
	"Island airliner": {"box": [[2.4, 1.6, 4.2, 23.0, 0.0], [23.0, 1.9, 2.2, 3.4, 1.0]]}, "Wren two-seater": {"box": [[1.1, 0.7, 2.2, 6.6, 0.0], [10.0, 2.2, 2.4, 1.4, -0.6]]},
}
const DARK := Color("1f2326"); const STEEL := Color("7d868b"); const RUB := Color("1d1e20"); const LAMP := Color("fff7d880"); const RED := Color("d02a2080")

static func _bar(k: Kit, a: Vector3, b: Vector3, t: float, c: Color) -> void: Helismith._bar(k, a, b, t, c)

## A flat convex face that always looks towards `out`.
static func _poly(k: Kit, p: Array, out: Vector3, c: Color) -> void:
	var n := Vector3.ZERO
	for i in range(1, p.size() - 1): n += (p[i + 1] - p[0]).cross(p[i] - p[0])
	if n.dot(out) < 0: p = p.duplicate(); p.reverse()
	for i in range(1, p.size() - 1): k.quad(p[0], p[i], p[i + 1], p[i + 1], c)

## A convex side outline (z, y) given thickness from xa to xb, leaning inwards by `lean` per metre of height. Drawn on both sides of the vehicle.
static func _slab(k: Kit, o: Array, xa: float, xb: float, c: Color, lean := 0.0, both := true) -> void:
	var y0 := INF
	var mid := Vector2.ZERO
	for q in o: y0 = minf(y0, q.y); mid += q / o.size()
	for sx in ([-1.0, 1.0] if both else [1.0]):
		var at := func(q: Vector2, x: float) -> Vector3: return Vector3(sx * (x - lean * (q.y - y0)), q.y, q.x)
		_poly(k, o.map(func(q): return at.call(q, xa)), Vector3(-sx * signf(xb - xa), 0, 0), c)
		_poly(k, o.map(func(q): return at.call(q, xb)), Vector3(sx * signf(xb - xa), 0, 0), c)
		for i in o.size():
			var a: Vector2 = o[i]; var b: Vector2 = o[(i + 1) % o.size()]
			var m := (a + b) / 2 - mid
			var e := Vector2(b.y - a.y, a.x - b.x) # square to the edge, as (z, y)
			if e.dot(m) < 0: e = -e
			_poly(k, [at.call(a, xa), at.call(b, xa), at.call(b, xb), at.call(a, xb)], Vector3(0, e.y, e.x), c)

static func _glass(k: Kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: k.glass_v.append_array([a, b, c, a, c, d])

static func _tyre(r: float, w: float, side: float) -> ArrayMesh:
	var k := Kit.new()
	k.cyl(Vector3.ZERO, r, w * 0.8, RUB, Vector3.RIGHT, 18)
	for i in 18: # chunky tread
		k.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / 18), Vector3.ZERO)
		k.box(Vector3(-w * 0.22, r, 0), Vector3(w * 0.5, 0.05, 0.075), Color("26282a"), false); k.box(Vector3(w * 0.22, r, r * 0.17), Vector3(w * 0.5, 0.05, 0.075), Color("26282a"), false)
	k.xf = Transform3D.IDENTITY
	k.cyl(Vector3(side * w * 0.36, 0, 0), r * 0.62, w * 0.14, Color("4b5248"), Vector3.RIGHT, 14); k.cyl(Vector3(side * w * 0.44, 0, 0), r * 0.3, w * 0.12, STEEL, Vector3.RIGHT, 10)
	for i in 6: k.cyl(Vector3(side * w * 0.45, sin(TAU * i / 6) * r * 0.45, cos(TAU * i / 6) * r * 0.45), 0.022, 0.03, STEEL, Vector3.RIGHT, 5)
	return k.mesh()

static func _wheels(out: Dictionary, r: float, w: float, x: float, zs: Array) -> void:
	for i in zs.size() * 2: var s := -1.0 if i % 2 == 0 else 1.0; out["w%d" % i] = [_tyre(r, w, s), Vector3(s * x, r, zs[i / 2])]

## Dashboard, instruments, pedals and a steering wheel right where the driver's hands go.
static func _dash(k: Kit, out: Dictionary, p: Vector3, half: float, front: float, col: Color) -> void:
	var y := p.y + 0.74; var z := p.z - 0.62
	_slab(k, [Vector2(z, y - 0.06), Vector2(z - 0.05, y + 0.05), Vector2(front, y + 0.07), Vector2(front, y - 0.24), Vector2(z - 0.03, y - 0.24)], 0.0, half, col.darkened(0.15))
	_slab(k, [Vector2(z + 0.03, y + 0.06), Vector2(z - 0.1, y + 0.13), Vector2(z - 0.24, y + 0.07)], 0.0, 0.2, DARK, 0.0, true) if absf(p.x) < 0.01 else k.taper(Vector3(p.x, y + 0.08, z - 0.09), Vector3(0.44, 0.08, 0.2), Vector2(0.9, 0.7), DARK, false)
	k.xf = Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(p.x, y + 0.055, z + 0.012))
	k.box(Vector3.ZERO, Vector3(0.4, 0.1, 0.012), Color("0f1213"), false)
	for g in [-0.125, 0.0, 0.125]: # dim dials with lit needles
		k.cyl(Vector3(g, 0, 0.008), 0.045, 0.006, Color("2e3437"), Vector3.BACK, 14); k.cyl(Vector3(g, 0, 0.0115), 0.038, 0.004, Color("14181a"), Vector3.BACK, 14)
		k.box(Vector3(g - 0.008, 0.012, 0.0145), Vector3(0.005, 0.036, 0.002), Color(0.75, 0.3, 0.12, 0.5), false)
		for i in 5: var a := PI * i / 4; k.box(Vector3(g + cos(a) * 0.032, sin(a) * 0.032, 0.0145), Vector3(0.006, 0.006, 0.002), Color("8d9a8c"), false)
	k.xf = Transform3D.IDENTITY
	k.box(Vector3(0, y - 0.02, z - 0.0), Vector3(0.2, 0.14, 0.05), DARK, false) # radio set
	for i in 4: k.box(Vector3(-0.066 + i * 0.044, y - 0.055, z + 0.028), Vector3(0.026, 0.026, 0.01), [Color("8a9094"), Color("a8322a"), Color("8a9094"), Color("4f8a4a")][i], false)
	k.box(Vector3(0, y + 0.005, z + 0.027), Vector3(0.15, 0.05, 0.006), Color(0.22, 0.5, 0.3, 0.5), false)
	k.box(Vector3(-p.x, y - 0.03, z + 0.0), Vector3(0.36, 0.14, 0.03), col.darkened(0.28), false); k.box(Vector3(-p.x, y + 0.0, z + 0.022), Vector3(0.1, 0.016, 0.014), STEEL, false) # glove box
	for x in [-0.13, 0.0, 0.13]: k.box(Vector3(p.x + x, p.y + 0.12, front + 0.2), Vector3(0.07, 0.1, 0.02), DARK, false)
	_bar(k, Vector3(0.0, p.y + 0.05, z + 0.32), Vector3(0.02, p.y + 0.4, z + 0.28), 0.022, STEEL); k.box(Vector3(0.02, p.y + 0.43, z + 0.28), Vector3(0.05, 0.06, 0.05), DARK, false) # gear stick
	var hub := Vector3(p.x, p.y + 0.70, p.z - 0.45)
	_bar(k, hub, Vector3(p.x, p.y + 0.5, z - 0.12), 0.05, DARK)
	var w := Kit.new()
	for i in 20: w.xf = Transform3D(Basis(Vector3.BACK, TAU * i / 20), Vector3.ZERO); w.box(Vector3(0.175, 0, 0), Vector3(0.026, 0.058, 0.026), Color("292c2e"), false)
	w.xf = Transform3D.IDENTITY
	w.box(Vector3.ZERO, Vector3(0.33, 0.032, 0.014), Color("4a4e52"), false); w.box(Vector3(0, -0.08, 0), Vector3(0.032, 0.16, 0.014), Color("4a4e52"), false); w.cyl(Vector3(0, 0, 0.004), 0.05, 0.03, DARK, Vector3.BACK, 12)
	out["sw"] = [w.mesh(), hub]

## Bench or bucket seat matched to how people sit.
static func _seat(k: Kit, p: Vector3, c: Color) -> void: Helismith._seat(k, p, c, true)

static func _lights(k: Kit, x: float, y: float, z0: float, z1: float) -> void:
	for s in [-1.0, 1.0]:
		k.cyl(Vector3(s * x, y, z0), 0.105, 0.06, DARK, Vector3.FORWARD, 14); k.cyl(Vector3(s * x, y, z0 - 0.025), 0.085, 0.03, LAMP, Vector3.FORWARD, 14)
		k.box(Vector3(s * x, y, z1), Vector3(0.13, 0.2, 0.04), DARK, false); k.box(Vector3(s * x, y + 0.045, z1 + 0.016), Vector3(0.1, 0.08, 0.02), RED, false); k.box(Vector3(s * x, y - 0.05, z1 + 0.016), Vector3(0.1, 0.06, 0.02), Color("d98a20"), false)

static func _mirror(k: Kit, x: float, y: float, z: float, c: Color, h := 0.24) -> void:
	for s in [-1.0, 1.0]: _bar(k, Vector3(s * x, y, z), Vector3(s * (x + 0.2), y + 0.05, z - 0.03), 0.022, DARK); k.box(Vector3(s * (x + 0.24), y + 0.05, z - 0.03), Vector3(0.15, h, 0.05), c, false); k.box(Vector3(s * (x + 0.24), y + 0.05, z - 0.002), Vector3(0.125, h - 0.04, 0.008), Color("aebcc6"), false)

static func build(m: String, col: Color, c2: Color, own := false) -> Dictionary:
	var out := {}
	match m:
		"Patrol 4x4": _patrol(out, col, c2)
		"Supply truck": _truck(out, col, c2)
		"Ambulance": _ambulance(out, col)
		"Kestrel 600": _bike(out, col)
		"Main battle tank", "Light tank": _tank(out, col, c2, S[m].k)
		"Fighter jet": _fighter(out, col, c2)
		"Viper light fighter", "Viper twin-seat", "Arrow interceptor", "Titan heavy fighter", "Shade stealth jet", "Boar ground attacker": Jetsmith.build(m, out, col, c2, own)
		"Cargo plane": _cargo(out, col, c2)
		"Island airliner": _airliner(out)
		"Wren two-seater": _wren(out)
		_: Roadsmith.build(m, out, col)
	return out

static func _patrol(out: Dictionary, col: Color, c2: Color) -> void:
	var k := Kit.new(); var g := Kit.new(); var d: Array = S["Patrol 4x4"].seats
	var inn := Color("4c5046"); var W := 1.0
	k.box(Vector3(0, 0.44, 0), Vector3(1.5, 0.14, 4.3), DARK, false)                                                    # chassis
	k.box(Vector3(0, 0.5, 0.05), Vector3(1.94, 0.04, 2.3), Color("2d302f"), false)                                      # cabin floor
	for z in [-0.75, 0.15]: k.box(Vector3(d[0].x, 0.526, z), Vector3(0.55, 0.012, 0.6), RUB, false); k.box(Vector3(-d[0].x, 0.526, z), Vector3(0.55, 0.012, 0.6), RUB, false) # mats
	_slab(k, [Vector2(-2.2, 0.75), Vector2(-2.24, 1.05), Vector2(-2.12, 1.14), Vector2(-1.12, 1.22), Vector2(-1.12, 0.75)], 0.0, 0.8, col) # engine and bonnet
	_slab(k, [Vector2(-2.14, 1.1), Vector2(-2.1, 1.16), Vector2(-1.14, 1.245), Vector2(-1.14, 1.15)], 0.0, 0.62, col.lightened(0.05))
	for i in 4: k.box(Vector3(0, 1.232 - i * 0.012, -1.32 - i * 0.12), Vector3(0.5, 0.012, 0.05), DARK, false)
	for z in [-1.47, 1.47]: # wings and flares over each wheel
		_slab(k, [Vector2(z - 0.62, 0.72), Vector2(z - 0.5, 1.0), Vector2(z - 0.38, 1.1), Vector2(z + 0.38, 1.1), Vector2(z + 0.5, 1.0), Vector2(z + 0.62, 0.72), Vector2(z + 0.52, 0.72), Vector2(z + 0.4, 0.96), Vector2(z - 0.4, 0.96), Vector2(z - 0.52, 0.72)].slice(1, 5), 0.72, 1.05, c2)
		for e in [-1.0, 1.0]: _slab(k, [Vector2(z + e * 0.5, 1.0), Vector2(z + e * 0.62, 0.68), Vector2(z + e * 0.55, 0.68), Vector2(z + e * 0.42, 1.0)], 0.72, 1.05, c2)
	_slab(k, [Vector2(-2.24, 0.68), Vector2(-2.24, 1.03), Vector2(-1.98, 1.09), Vector2(-1.98, 0.68)], 0.7, 1.0, col)
	k.box(Vector3(0, 0.92, -2.25), Vector3(1.05, 0.34, 0.03), DARK, false)
	for i in 8: k.box(Vector3(-0.455 + i * 0.13, 0.92, -2.265), Vector3(0.05, 0.32, 0.03), col, false)
	_lights(k, 0.76, 0.93, -2.27, 2.29)
	k.box(Vector3(0, 0.6, -2.34), Vector3(2.0, 0.17, 0.14), DARK, false); k.box(Vector3(0, 0.6, 2.3), Vector3(2.0, 0.15, 0.12), DARK, false)
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(s * 0.55, 0.62, -2.4), Vector3(s * 0.55, 1.08, -2.42), 0.06, DARK); k.cyl(Vector3(s * 0.4, 0.56, -2.44), 0.05, 0.05, Color("c0392b"), Vector3.FORWARD, 8)
		k.box(Vector3(s * 0.98, 0.42, 0.0), Vector3(0.16, 0.05, 1.75), DARK, false)                                       # step
	_bar(k, Vector3(-0.55, 1.05, -2.42), Vector3(0.55, 1.05, -2.42), 0.06, DARK); k.cyl(Vector3(0, 0.62, -2.42), 0.08, 0.36, STEEL, Vector3.RIGHT, 10) # bull bar, winch
	# doors: two each side, with handles, hinges and an inner lining
	for q in [[-0.98, 0.1], [0.12, 0.98]]:
		_slab(k, [Vector2(q[0], 0.52), Vector2(q[0], 1.24), Vector2(q[1], 1.24), Vector2(q[1], 0.52)], W - 0.05, W, col); _slab(k, [Vector2(q[0] + 0.05, 0.6), Vector2(q[0] + 0.05, 1.18), Vector2(q[1] - 0.05, 1.18), Vector2(q[1] - 0.05, 0.6)], W - 0.075, W - 0.05, inn)
		for s in [-1.0, 1.0]: k.box(Vector3(s * (W + 0.015), 1.1, q[1] - 0.13), Vector3(0.03, 0.03, 0.13), DARK, false); k.box(Vector3(s * (W - 0.09), 1.0, (q[0] + q[1]) / 2), Vector3(0.05, 0.05, 0.3), DARK, false); for y in [0.7, 1.08]: k.box(Vector3(s * (W + 0.01), y, q[0] + 0.03), Vector3(0.025, 0.06, 0.07), DARK, false)
	_slab(k, [Vector2(-1.14, 0.52), Vector2(-1.14, 1.24), Vector2(-0.99, 1.24), Vector2(-0.99, 0.52)], 0.0, W, col)        # bulkhead
	# posts, roof and glass
	var T := 2.0
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(s * 0.95, 1.22, -1.05), Vector3(s * 0.88, T, -0.76), 0.07, col); _bar(k, Vector3(s * 0.96, 1.22, 0.11), Vector3(s * 0.88, T, 0.11), 0.09, col); _bar(k, Vector3(s * 0.96, 1.22, 1.03), Vector3(s * 0.88, T, 0.98), 0.1, col)
		_glass(g, Vector3(s * 0.96, 1.24, -0.98), Vector3(s * 0.96, 1.24, 0.08), Vector3(s * 0.89, T - 0.03, 0.08), Vector3(s * 0.89, T - 0.03, -0.72)); _glass(g, Vector3(s * 0.96, 1.24, 0.15), Vector3(s * 0.96, 1.24, 1.0), Vector3(s * 0.89, T - 0.03, 0.96), Vector3(s * 0.89, T - 0.03, 0.15))
		_bar(k, Vector3(s * 0.52, 1.25, -1.1), Vector3(s * 0.12, 1.36, -1.05), 0.015, DARK)
	_bar(k, Vector3(0, 1.22, -1.05), Vector3(0, T, -0.76), 0.045, col)
	_glass(g, Vector3(-0.93, 1.24, -1.05), Vector3(0.93, 1.24, -1.05), Vector3(0.87, T - 0.02, -0.77), Vector3(-0.87, T - 0.02, -0.77))
	k.box(Vector3(0, T + 0.02, 0.12), Vector3(1.86, 0.07, 1.86), col, false); k.box(Vector3(0, T - 0.02, 0.12), Vector3(1.78, 0.02, 1.8), Color("6e7264"), false)
	k.cyl(Vector3(0, T + 0.075, 0.2), 0.42, 0.05, c2, Vector3.UP, 16); k.cyl(Vector3(0, T + 0.11, 0.2), 0.34, 0.04, col.darkened(0.15), Vector3.UP, 16) # roof hatch
	k.box(Vector3(0, 1.0, 1.06), Vector3(1.92, 1.0, 0.05), col, false); k.box(Vector3(0, 1.75, 1.03), Vector3(1.76, 0.5, 0.04), col, false)
	_dash(k, out, d[0], 0.94, -1.0, Color("4a4d46"))
	for p in d: _seat(k, p, Color("5a5540"))
	k.box(Vector3(0, 0.72, 0.0), Vector3(0.24, 0.36, 0.7), Color("3b3e3a"), false)
	# load bed with kit strapped in
	k.box(Vector3(0, 0.78, 1.68), Vector3(1.5, 0.06, 1.2), Color("33382f"), false)
	_slab(k, [Vector2(1.08, 1.04), Vector2(1.08, 1.24), Vector2(2.26, 1.2), Vector2(2.26, 1.04)], 0.94, 1.0, col); _slab(k, [Vector2(2.0, 0.72), Vector2(2.0, 1.05), Vector2(2.26, 1.05), Vector2(2.26, 0.72)], 0.7, 1.0, col); _slab(k, [Vector2(1.0, 0.72), Vector2(1.0, 1.05), Vector2(2.2, 1.05), Vector2(2.2, 0.72)], 0.68, 0.7, DARK); k.box(Vector3(0, 0.98, 2.24), Vector3(1.94, 0.5, 0.05), col, false)
	for x in [-0.55, -0.3]: k.box(Vector3(x, 1.05, 1.95), Vector3(0.2, 0.48, 0.36), Color("4d5a34"), false); k.box(Vector3(x, 1.31, 1.95), Vector3(0.1, 0.05, 0.2), DARK, false)
	k.box(Vector3(0.35, 1.0, 1.7), Vector3(0.7, 0.36, 0.5), Color("6d6a48"), false); k.cyl(Vector3(0, 1.36, 1.35), 0.13, 1.5, Color("6b6a4c"), Vector3.RIGHT, 10)
	k.cyl(Vector3(0.45, 0.98, 2.36), 0.36, 0.2, RUB, Vector3.BACK, 16); k.cyl(Vector3(0.45, 0.98, 2.38), 0.2, 0.2, Color("4b5248"), Vector3.BACK, 12) # spare
	_bar(k, Vector3(-0.92, 1.2, 1.2), Vector3(-0.92, 3.0, 1.5), 0.016, DARK)
	_mirror(k, 0.95, 1.36, -0.9, col)
	g.box(Vector3(0, T - 0.01, -0.77), Vector3(1.7, 0.02, 0.02), DARK, false)
	_wheels(out, 0.45, 0.3, 0.88, [-1.47, 1.47]); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

static func _truck(out: Dictionary, col: Color, c2: Color) -> void:
	var k := Kit.new(); var g := Kit.new(); var d: Array = S["Supply truck"].seats; var inn := Color("4c5046")
	for s in [-1.0, 1.0]: k.box(Vector3(s * 0.42, 0.86, 0.1), Vector3(0.14, 0.24, 6.7), DARK, false)
	for z in [-2.35, 1.3, 2.45]: k.cyl(Vector3(0, 0.52, z), 0.08, 1.9, DARK, Vector3.RIGHT, 8); k.cyl(Vector3(0, 0.52, z), 0.19, 0.3, DARK, Vector3.RIGHT, 10)
	# cab over the front wheels
	k.box(Vector3(0, 1.02, -2.6), Vector3(2.3, 0.07, 1.7), Color("2d302f"), false)
	_slab(k, [Vector2(-3.5, 0.8), Vector2(-3.54, 1.75), Vector2(-3.46, 1.78), Vector2(-3.42, 0.8)], 0.0, 1.17, col)
	for i in 5: k.box(Vector3(0, 1.12 + i * 0.09, -3.55), Vector3(1.2, 0.045, 0.03), DARK, false)
	_slab(k, [Vector2(-3.45, 1.0), Vector2(-3.47, 1.78), Vector2(-1.78, 1.78), Vector2(-1.78, 1.0)], 1.12, 1.17, col); _slab(k, [Vector2(-3.3, 1.1), Vector2(-3.3, 1.72), Vector2(-1.95, 1.72), Vector2(-1.95, 1.1)], 1.095, 1.12, inn)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 1.185, 1.62, -2.1), Vector3(0.03, 0.035, 0.15), DARK, false)
		for z in [-3.12, -1.98]: k.box(Vector3(s * 1.175, 1.38, z), Vector3(0.012, 0.76, 0.015), col.darkened(0.45), false)
		_slab(k, [Vector2(-3.0, 0.72), Vector2(-2.85, 1.06), Vector2(-1.85, 1.06), Vector2(-1.7, 0.72), Vector2(-1.78, 0.72)].slice(0, 4), 1.16, 1.24, c2) if s > 0 else null
		k.box(Vector3(s * 1.08, 0.66, -3.2), Vector3(0.24, 0.05, 0.36), DARK, false); k.box(Vector3(s * 1.08, 0.88, -3.24), Vector3(0.2, 0.04, 0.3), DARK, false) # steps
		_bar(k, Vector3(s * 1.12, 1.76, -3.44), Vector3(s * 1.06, 2.6, -3.3), 0.08, col); _bar(k, Vector3(s * 1.12, 1.76, -1.84), Vector3(s * 1.08, 2.6, -1.84), 0.12, col)
		_glass(g, Vector3(s * 1.13, 1.78, -3.38), Vector3(s * 1.13, 1.78, -1.9), Vector3(s * 1.07, 2.57, -1.9), Vector3(s * 1.07, 2.57, -3.26))
		k.box(Vector3(s * 0.92, 2.78, -3.22), Vector3(0.12, 0.07, 0.06), Color("e08a2080"), false)
	_bar(k, Vector3(0, 1.78, -3.47), Vector3(0, 2.6, -3.32), 0.05, col); _glass(g, Vector3(-1.1, 1.79, -3.47), Vector3(1.1, 1.79, -3.47), Vector3(1.04, 2.58, -3.32), Vector3(-1.04, 2.58, -3.32))
	k.box(Vector3(0, 2.66, -2.56), Vector3(2.2, 0.12, 1.56), col, false); k.box(Vector3(0, 2.59, -2.56), Vector3(2.1, 0.02, 1.48), Color("6e7264"), false)
	k.box(Vector3(0, 1.8, -1.79), Vector3(2.28, 1.6, 0.07), col, false); k.box(Vector3(0, 2.2, -1.75), Vector3(0.9, 0.4, 0.02), DARK, false)
	_dash(k, out, d[0], 1.08, -3.4, Color("4a4d46"))
	for p in d: _seat(k, p, Color("5a5540"))
	k.box(Vector3(0, 1.3, -2.3), Vector3(0.5, 0.5, 0.95), Color("3b3e3a"), false) # engine cover between the seats
	_lights(k, 0.86, 0.98, -3.56, 3.62); k.box(Vector3(0, 0.72, -3.58), Vector3(2.36, 0.24, 0.16), DARK, false); k.box(Vector3(0, 0.72, 3.58), Vector3(2.3, 0.14, 0.1), DARK, false)
	_mirror(k, 1.1, 2.05, -3.3, DARK, 0.4)
	# load bed, drop sides and a canvas top over hoops
	k.box(Vector3(0, 1.1, 0.95), Vector3(2.44, 0.12, 5.2), Color("4a4438"), false)
	for i in 5: _slab(k, [Vector2(-1.62 + i * 1.03, 1.16), Vector2(-1.62 + i * 1.03, 1.72), Vector2(-0.64 + i * 1.03, 1.72), Vector2(-0.64 + i * 1.03, 1.16)], 1.18, 1.25, col)
	for y in [1.3, 1.45, 1.6]: k.box(Vector3(0, y, 0.95), Vector3(2.515, 0.025, 5.1), col.darkened(0.25), false) if false else _slab(k, [Vector2(-1.6, y), Vector2(-1.6, y + 0.03), Vector2(3.5, y + 0.03), Vector2(3.5, y)], 1.25, 1.262, col.darkened(0.25))
	k.box(Vector3(0, 1.45, 3.53), Vector3(2.44, 0.56, 0.06), col, false)
	var hoop := [Vector2(1.2, 1.7), Vector2(1.18, 2.5), Vector2(0.95, 2.82), Vector2(0.5, 2.95), Vector2(-0.5, 2.95), Vector2(-0.95, 2.82), Vector2(-1.18, 2.5), Vector2(-1.2, 1.7)]
	var cv := c2.lightened(0.04)
	for j in 5:
		var z0 := -1.64 + j * 1.03; var z1 := z0 + 1.03
		for i in 7:
			var a: Vector2 = hoop[i]; var b: Vector2 = hoop[i + 1]; var n := Vector3(a.x + b.x, (a.y + b.y - 4.2) * 1.5, 0)
			var sg := 0.985
			for h in 2: # the cloth sags a little between hoops
				var ka := 1.0 if h == 0 else sg; var kb := sg if h == 0 else 1.0; var za := z0 + h * 0.515; var zb := za + 0.515
				var p := [Vector3(a.x * ka, 1.7 + (a.y - 1.7) * ka, za), Vector3(b.x * ka, 1.7 + (b.y - 1.7) * ka, za), Vector3(b.x * kb, 1.7 + (b.y - 1.7) * kb, zb), Vector3(a.x * kb, 1.7 + (a.y - 1.7) * kb, zb)]
				_poly(k, p, n, cv.darkened(0.05 * h)); _poly(k, p, -n, cv.darkened(0.4))
	for z in [-1.63]: _poly(k, hoop.map(func(q): return Vector3(q.x, q.y, z)), Vector3.FORWARD, cv.darkened(0.1))
	for x in [-0.75, 0.0, 0.75]: for z in [0.3, 1.5, 2.6]: k.box(Vector3(x * 0.95, 1.42, z), Vector3(0.62, 0.52, 0.85), Color("6d6a48") if (x + z) < 1.9 else Color("7a5f3c"), false) # crates
	k.box(Vector3(1.0, 0.82, -0.75), Vector3(0.42, 0.46, 1.0), DARK.lightened(0.08), false); k.cyl(Vector3(-0.98, 0.82, -0.75), 0.25, 1.0, STEEL.darkened(0.2), Vector3.BACK, 12)
	k.cyl(Vector3(-1.05, 2.3, -1.64), 0.07, 1.5, DARK, Vector3.UP, 10) # exhaust
	for s in [-1.0, 1.0]: k.box(Vector3(s * 0.98, 0.55, 3.15), Vector3(0.44, 0.5, 0.02), RUB, false)
	g.box(Vector3(0, 2.585, -3.33), Vector3(2.0, 0.02, 0.02), DARK, false)
	_wheels(out, 0.52, 0.34, 1.0, [-2.35, 1.3, 2.45]); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

static func _ambulance(out: Dictionary, col: Color) -> void:
	var k := Kit.new(); var g := Kit.new(); var d: Array = S["Ambulance"].seats; var red := Color("c0392b"); var inn := Color("8f9698")
	k.box(Vector3(0, 0.42, 0), Vector3(1.6, 0.16, 5.2), DARK, false); k.box(Vector3(0, 0.53, 0.55), Vector3(2.0, 0.05, 4.2), Color("33383a"), false)
	_slab(k, [Vector2(-2.72, 0.5), Vector2(-2.78, 0.85), Vector2(-2.6, 1.08), Vector2(-1.9, 1.28), Vector2(-1.9, 0.5)], 0.0, 0.74, col)
	_slab(k, [Vector2(-2.7, 0.86), Vector2(-2.6, 1.04), Vector2(-1.9, 1.24), Vector2(-1.9, 0.9)], 0.72, 1.0, col); _slab(k, [Vector2(-2.7, 0.5), Vector2(-2.72, 0.88), Vector2(-2.3, 0.88), Vector2(-2.36, 0.5)], 0.72, 1.0, col)
	k.box(Vector3(0, 0.8, -2.76), Vector3(1.0, 0.2, 0.04), DARK, false); for i in 3: k.box(Vector3(0, 0.74 + i * 0.06, -2.785), Vector3(0.96, 0.02, 0.02), STEEL, false)
	k.box(Vector3(0, 0.52, -2.76), Vector3(2.0, 0.2, 0.14), Color("9aa0a4"), false); k.box(Vector3(0, 0.5, 2.76), Vector3(2.1, 0.16, 0.14), DARK, false); _lights(k, 0.82, 0.86, -2.76, 2.76)
	_slab(k, [Vector2(-1.9, 0.5), Vector2(-1.9, 1.26), Vector2(-0.62, 1.26), Vector2(-0.62, 0.5)], 0.97, 1.02, col); _slab(k, [Vector2(-1.8, 0.62), Vector2(-1.8, 1.2), Vector2(-0.7, 1.2), Vector2(-0.7, 0.62)], 0.945, 0.97, inn.darkened(0.3))
	_slab(k, [Vector2(-1.96, 0.5), Vector2(-1.96, 1.26), Vector2(-1.84, 1.26), Vector2(-1.84, 0.5)], 0.0, 0.98, col)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 1.03, 1.12, -0.8), Vector3(0.03, 0.03, 0.14), DARK, false)
		_bar(k, Vector3(s * 0.96, 1.26, -1.88), Vector3(s * 0.88, 2.06, -1.36), 0.07, col); _bar(k, Vector3(s * 0.98, 1.26, -0.62), Vector3(s * 0.9, 2.06, -0.62), 0.09, col)
		_glass(g, Vector3(s * 0.98, 1.27, -1.8), Vector3(s * 0.98, 1.27, -0.66), Vector3(s * 0.9, 2.03, -0.66), Vector3(s * 0.9, 2.03, -1.33))
	_glass(g, Vector3(-0.94, 1.27, -1.9), Vector3(0.94, 1.27, -1.9), Vector3(0.87, 2.05, -1.38), Vector3(-0.87, 2.05, -1.38))
	k.box(Vector3(0, 2.08, -0.98), Vector3(1.86, 0.07, 0.84), col, false); k.box(Vector3(0, 2.04, -0.98), Vector3(1.78, 0.02, 0.8), inn, false)
	_dash(k, out, d[0], 0.93, -1.86, Color("5a6062"))
	for i in 4: _seat(k, d[i], Color("3b4a58") if i < 2 else Color("4a6a78"))
	# treatment room: walls with real thickness, windows, shelves and a stretcher
	var a := -0.56; var b := 2.72; var T := 2.55
	for q in [[a, 0.5, b, 1.5], [a, 2.05, b, T], [a, 1.5, 0.5, 2.05], [1.4, 1.5, b, 2.05]]: _slab(k, [Vector2(q[0], q[1]), Vector2(q[0], q[3]), Vector2(q[2], q[3]), Vector2(q[2], q[1])], 1.04, 1.1, col); _slab(k, [Vector2(q[0], q[1] + 0.02), Vector2(q[0], q[3]), Vector2(q[2], q[3]), Vector2(q[2], q[1] + 0.02)], 1.02, 1.04, Color("dfe5e6"))
	for s in [-1.0, 1.0]: _glass(g, Vector3(s * 1.08, 1.5, 0.5), Vector3(s * 1.08, 1.5, 1.4), Vector3(s * 1.08, 2.05, 1.4), Vector3(s * 1.08, 2.05, 0.5))
	_slab(k, [Vector2(a, 2.0), Vector2(a, T), Vector2(a + 0.06, T), Vector2(a + 0.06, 2.0)], 0.0, 1.1, col); _slab(k, [Vector2(a - 0.5, 2.1), Vector2(a, T), Vector2(a, 2.1)], 0.0, 1.0, col)
	k.box(Vector3(0, T + 0.02, (a + b) / 2), Vector3(2.2, 0.07, b - a), col, false); k.box(Vector3(0, T - 0.03, (a + b) / 2), Vector3(2.06, 0.02, b - a - 0.05), Color("eef2f2"), false); k.box(Vector3(0, T - 0.05, 1.0), Vector3(0.3, 0.02, 1.6), Color("f4fbff80"), false)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.545, 1.52, b), Vector3(1.05, 2.0, 0.05), col, false); k.box(Vector3(s * 0.52, 2.0, b + 0.03), Vector3(0.6, 0.5, 0.012), Color("33454f"), false); k.box(Vector3(s * 0.1, 1.3, b + 0.045), Vector3(0.04, 0.3, 0.04), DARK, false)
		for z in [-0.4, 2.1]: k.box(Vector3(s * 1.106, 1.86, z), Vector3(0.012, 0.13, 0.42), red, false); k.box(Vector3(s * 1.106, 1.86, z), Vector3(0.012, 0.42, 0.13), red, false)
		for i in 22: k.box(Vector3(s * 1.106, 1.12, -0.48 + i * 0.148), Vector3(0.012, 0.16, 0.074), red if i % 2 else Color("e9c22e"), false)
		k.box(Vector3(s * 0.52, 0.74, b + 0.03), Vector3(0.9, 0.12, 0.012), Color("e9c22e"), false)
	k.box(Vector3(0, 0.95, 1.65), Vector3(0.6, 0.12, 1.9), Color("d8dfe2"), false); k.box(Vector3(0, 1.04, 0.86), Vector3(0.5, 0.08, 0.3), Color("ffffff"), false); k.box(Vector3(0, 0.75, 1.65), Vector3(0.5, 0.3, 1.6), STEEL, false); k.box(Vector3(0, 1.02, 1.9), Vector3(0.62, 0.02, 1.2), red, false)
	k.box(Vector3(-0.85, 1.75, 2.0), Vector3(0.32, 0.8, 1.2), Color("c9d2d4"), false); for i in 3: k.box(Vector3(-0.68, 1.5 + i * 0.25, 2.0), Vector3(0.012, 0.2, 1.1), Color("9fb0b6"), false)
	k.cyl(Vector3(0.85, 1.1, 2.4), 0.09, 0.8, Color("3f7f5a"), Vector3.UP, 10)
	k.box(Vector3(0, T + 0.09, -0.36), Vector3(1.6, 0.06, 0.3), DARK, false)
	for s in [-1.0, 1.0]: k.box(Vector3(s * 0.5, T + 0.18, -0.36), Vector3(0.56, 0.14, 0.26), Color("2f7dff80"), false); k.box(Vector3(s * 0.8, T + 0.12, b - 0.1), Vector3(0.3, 0.12, 0.14), Color("2f7dff80"), false)
	for z in [-1.98, 1.72]: _slab(k, [Vector2(z - 0.52, 0.5), Vector2(z - 0.36, 0.84), Vector2(z + 0.36, 0.84), Vector2(z + 0.52, 0.5)], 1.0, 1.112, DARK)
	_mirror(k, 0.96, 1.42, -1.75, col, 0.3)
	g.box(Vector3(0, 2.05, -1.38), Vector3(1.6, 0.02, 0.02), DARK, false)
	_wheels(out, 0.39, 0.25, 0.9, [-1.98, 1.72]); out["hull"] = [k.mesh(), Vector3.ZERO]; out["glass"] = [g.mesh(), Vector3.ZERO]

static func _bike(out: Dictionary, col: Color) -> void:
	var k := Kit.new(); var al := Color("9aa0a4")
	_slab(k, [Vector2(-0.34, 0.98), Vector2(-0.42, 0.86), Vector2(-0.26, 0.8), Vector2(0.12, 0.76), Vector2(0.16, 0.84), Vector2(-0.12, 1.02)], 0.0, 0.15, col, 0.15)      # tank
	_slab(k, [Vector2(0.06, 0.74), Vector2(0.1, 0.82), Vector2(0.44, 0.8), Vector2(0.5, 0.73)], 0.0, 0.14, Color("26211f")); _slab(k, [Vector2(0.44, 0.78), Vector2(0.48, 0.9), Vector2(0.86, 0.96), Vector2(0.88, 0.9)], 0.0, 0.11, Color("26211f"))
	_slab(k, [Vector2(0.4, 0.72), Vector2(0.46, 0.86), Vector2(0.98, 0.98), Vector2(0.92, 0.88)], 0.02, 0.13, col); k.box(Vector3(0, 0.92, 0.97), Vector3(0.16, 0.05, 0.03), RED, false)
	_slab(k, [Vector2(-0.3, 0.36), Vector2(-0.34, 0.7), Vector2(0.14, 0.72), Vector2(0.18, 0.36)], 0.0, 0.14, Color("3a3e40"))                                         # engine
	for i in 5: k.box(Vector3(0, 0.5 + i * 0.04, -0.12), Vector3(0.32, 0.014, 0.34), al, false)
	k.cyl(Vector3(0.15, 0.46, 0.02), 0.1, 0.05, al, Vector3.RIGHT, 12)
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(s * 0.11, 0.33, -0.76), Vector3(s * 0.11, 1.0, -0.4), 0.05, al); _bar(k, Vector3(s * 0.13, 0.7, -0.35), Vector3(s * 0.13, 0.5, 0.12), 0.045, DARK); _bar(k, Vector3(s * 0.1, 0.42, 0.14), Vector3(s * 0.1, 0.34, 0.68), 0.05, DARK)
		_bar(k, Vector3(s * 0.05, 1.05, -0.36), Vector3(s * 0.26, 1.15, -0.28), 0.026, DARK); k.cyl(Vector3(s * 0.2, 1.145, -0.28), 0.02, 0.13, RUB, Vector3(s, 0.12, 0.45).normalized(), 8)
		_bar(k, Vector3(s * 0.2, 1.1, -0.32), Vector3(s * 0.3, 1.24, -0.36), 0.014, DARK); k.box(Vector3(s * 0.32, 1.27, -0.36), Vector3(0.12, 0.08, 0.025), DARK, false)
		k.box(Vector3(s * 0.2, 0.4, 0.1), Vector3(0.14, 0.03, 0.05), DARK, false); k.box(Vector3(s * 0.17, 0.5, 0.52), Vector3(0.1, 0.025, 0.04), DARK, false)
		_slab(k, [Vector2(-0.52, 0.5), Vector2(-0.6, 0.86), Vector2(-0.36, 0.86), Vector2(-0.14, 0.46)], 0.14, 0.17, col) if s > 0 else null
	_slab(k, [Vector2(-0.74, 0.88), Vector2(-0.66, 1.08), Vector2(-0.4, 1.12), Vector2(-0.42, 0.86)], 0.0, 0.15, col, 0.2); k.box(Vector3(0, 0.98, -0.735), Vector3(0.2, 0.09, 0.05), LAMP, false)
	k.glass_v.append_array([Vector3(-0.14, 1.09, -0.66), Vector3(0.14, 1.09, -0.66), Vector3(0.1, 1.28, -0.5), Vector3(-0.14, 1.09, -0.66), Vector3(0.1, 1.28, -0.5), Vector3(-0.1, 1.28, -0.5)])
	k.box(Vector3(0, 1.13, -0.42), Vector3(0.16, 0.05, 0.03), Color(0.3, 0.6, 0.7, 0.5), false)
	k.cyl(Vector3(0.17, 0.44, 0.5), 0.055, 0.52, al, Vector3(0.05, 0.2, 1).normalized(), 10); k.cyl(Vector3(0.18, 0.5, 0.78), 0.035, 0.03, DARK, Vector3(0.05, 0.2, 1).normalized(), 8)
	_slab(k, [Vector2(-0.98, 0.62), Vector2(-0.8, 0.7), Vector2(-0.6, 0.66), Vector2(-0.8, 0.64)], 0.0, 0.08, col)
	var wh := func(w: float) -> ArrayMesh:
		var q := Kit.new()
		for i in 22: q.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / 22), Vector3.ZERO); q.box(Vector3(0, 0.285, 0), Vector3(w, 0.09, 0.085), RUB, false); q.box(Vector3(0, 0.235, 0), Vector3(w * 0.6, 0.025, 0.07), Color("b9913a"), false)
		for i in 5: q.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / 5), Vector3.ZERO); q.box(Vector3(0, 0.12, 0), Vector3(0.035, 0.24, 0.04), Color("b9913a"), false)
		q.xf = Transform3D.IDENTITY; q.cyl(Vector3.ZERO, 0.05, w, al, Vector3.RIGHT, 10); q.cyl(Vector3(w * 0.42, 0, 0), 0.13, 0.012, al, Vector3.RIGHT, 14); return q.mesh()
	out["w0"] = [wh.call(0.12), Vector3(0, 0.33, -0.76)]; out["w2"] = [wh.call(0.17), Vector3(0, 0.33, 0.68)]; out["hull"] = [k.mesh(), Vector3.ZERO]

## u: overall size. The light tank is smaller, has no side skirts and a rounder turret.
static func _tank(out: Dictionary, col: Color, c2: Color, u: float) -> void:
	var k := Kit.new(); var big := u > 0.9
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO)
	_slab(k, [Vector2(-3.05, 0.62), Vector2(-3.55, 0.98), Vector2(-3.45, 1.08), Vector2(3.4, 1.08), Vector2(3.5, 0.95), Vector2(3.1, 0.45), Vector2(-2.7, 0.42)], 0.0, 1.12, col.darkened(0.12))
	_slab(k, [Vector2(-3.5, 1.04), Vector2(-1.9, 1.35), Vector2(3.45, 1.35), Vector2(3.5, 1.04)], 0.0, 1.74, col)       # deck with a sloped front
	for s in [-1.0, 1.0]:
		for i in 7: k.box(Vector3(s * 0.6, 1.36, 2.0 + i * 0.18), Vector3(0.95, 0.03, 0.09), DARK, false)
		k.box(Vector3(s * 1.42, 1.44, 2.6), Vector3(0.5, 0.16, 1.3), c2, false); k.box(Vector3(s * 1.42, 1.44, 0.95), Vector3(0.42, 0.18, 1.4), c2, false)
		k.xf = Transform3D(Basis(Vector3.RIGHT, 0.19).scaled(Vector3.ONE * u), Vector3(s * 1.32, 1.2, -3.02) * u); k.cyl(Vector3(0, 0.06, -0.12), 0.12, 0.14, DARK, Vector3.FORWARD, 12); k.cyl(Vector3(0, 0.06, -0.2), 0.1, 0.02, LAMP, Vector3.FORWARD, 12)
		k.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO)
		k.box(Vector3(s * 1.5, 1.2, 3.52), Vector3(0.2, 0.1, 0.03), RED, false); k.cyl(Vector3(s * 0.7, 0.72, -3.42), 0.08, 0.12, STEEL, Vector3.FORWARD, 8); k.cyl(Vector3(s * 0.8, 0.95, 3.52), 0.13, 0.12, DARK, Vector3.BACK, 10)
	for i in 5: k.xf = Transform3D(Basis(Vector3.RIGHT, 0.19).scaled(Vector3.ONE * u), Vector3(-0.5 + i * 0.25, 1.175, -2.9) * u); k.box(Vector3(0, 0.03, 0), Vector3(0.22, 0.07, 0.34), RUB, false) # spare track links
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO)
	k.cyl(Vector3(0, 1.36, -1.75), 0.33, 0.06, c2, Vector3.UP, 14); for x in [-0.18, 0.0, 0.18]: k.box(Vector3(x, 1.4, -2.05), Vector3(0.14, 0.08, 0.05), Color("3d5a66"), false) # driver's hatch
	if big: # hung skirts
		for i in 7: _slab(k, [Vector2(-3.1 + i * 0.9, 0.62), Vector2(-3.1 + i * 0.9, 1.14), Vector2(-2.24 + i * 0.9, 1.14), Vector2(-2.24 + i * 0.9, 0.62)], 1.75, 1.79, c2 if i % 2 else col)
	else: _slab(k, [Vector2(-3.35, 1.04), Vector2(-3.35, 1.1), Vector2(3.4, 1.1), Vector2(3.4, 1.04)], 1.7, 1.8, c2)
	# tracks: separate links all the way round
	var path := [Vector2(-2.55, 0.05), Vector2(2.5, 0.05), Vector2(3.32, 0.55), Vector2(3.42, 0.8), Vector2(3.2, 1.0), Vector2(-3.05, 1.0), Vector2(-3.35, 0.82), Vector2(-3.28, 0.58)]
	var tk := Kit.new()
	for i in path.size():
		var a: Vector2 = path[i]; var b: Vector2 = path[(i + 1) % path.size()]; var n := maxi(1, roundi(a.distance_to(b) / 0.19)); var dir := (b - a).normalized()
		for j in n:
			var p := a.lerp(b, (j + 0.5) / n)
			for s in [-1.0, 1.0]:
				tk.xf = Transform3D(Basis(Vector3.RIGHT, -atan2(dir.y, dir.x)).scaled(Vector3.ONE * u), Vector3(s * 1.43, p.y, p.x) * u)
				tk.box(Vector3.ZERO, Vector3(0.6, 0.055, 0.16), Color("34373a"), false); tk.box(Vector3(0, -0.035 if dir.x > 0.3 else 0.035, 0), Vector3(0.52, 0.03, 0.09), Color("24272a"), false)
	out["tracks"] = [tk.mesh(), Vector3.ZERO]
	var rw := func(r: float, teeth: bool) -> ArrayMesh:
		var q := Kit.new(); q.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO)
		q.cyl(Vector3.ZERO, r, 0.44, RUB, Vector3.RIGHT, 14); q.cyl(Vector3.ZERO, r * 0.78, 0.47, col.darkened(0.1), Vector3.RIGHT, 14); q.cyl(Vector3.ZERO, r * 0.3, 0.53, STEEL.darkened(0.3), Vector3.RIGHT, 8)
		for i in 6: q.cyl(Vector3(0, sin(TAU * i / 6) * r * 0.54, cos(TAU * i / 6) * r * 0.54), 0.03, 0.5, DARK, Vector3.RIGHT, 5)
		if teeth: for i in 11: q.xf = Transform3D(Basis(Vector3.RIGHT, TAU * i / 11).scaled(Vector3.ONE * u), Vector3.ZERO); q.box(Vector3(0, r, 0), Vector3(0.4, 0.09, 0.07), STEEL.darkened(0.3), false)
		return q.mesh()
	var road: ArrayMesh = rw.call(0.35, false); var end: ArrayMesh = rw.call(0.24, true); var n := 0
	for s in [-1.0, 1.0]:
		for i in 7: out["k%d" % n] = [road, Vector3(s * 1.43, 0.43, -2.4 + i * 0.8) * u]; n += 1
		for q in [[-3.1, 0.76], [3.15, 0.76]]: out["k%d" % n] = [end, Vector3(s * 1.43, q[1], q[0]) * u]; n += 1
	# turret, turning about its own ring
	var t := Kit.new(); t.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO); var tc := col.lightened(0.05)
	t.cyl(Vector3(0, 0.04, 0.1), 1.12, 0.1, DARK, Vector3.UP, 20)
	if big:
		_slab(t, [Vector2(-1.75, 0.3), Vector2(-1.55, 0.62), Vector2(-0.6, 0.93), Vector2(1.6, 0.93), Vector2(1.6, 0.14), Vector2(-1.5, 0.1)], 0.0, 0.62, tc)
		for s in [-1.0, 1.0]:
			_poly(t, [Vector3(s * 0.62, 0.62, -1.55), Vector3(s * 0.62, 0.93, -0.6), Vector3(s * 1.05, 0.9, -0.2), Vector3(s * 1.36, 0.5, -0.85)], Vector3(s, 1, -0.6), tc); _poly(t, [Vector3(s * 0.62, 0.62, -1.55), Vector3(s * 1.36, 0.5, -0.85), Vector3(s * 1.3, 0.12, -0.8), Vector3(s * 0.62, 0.1, -1.5)], Vector3(s * 0.7, 0, -1), tc.darkened(0.06))
			_poly(t, [Vector3(s * 1.05, 0.9, -0.2), Vector3(s * 1.05, 0.9, 1.6), Vector3(s * 1.36, 0.5, 1.6), Vector3(s * 1.36, 0.5, -0.85)], Vector3(s, 1, 0), tc); _poly(t, [Vector3(s * 1.36, 0.5, -0.85), Vector3(s * 1.36, 0.5, 1.6), Vector3(s * 1.3, 0.12, 1.6), Vector3(s * 1.3, 0.12, -0.8)], Vector3(s, 0, 0), tc.darkened(0.06))
			_poly(t, [Vector3(s * 0.62, 0.93, -0.6), Vector3(s * 0.62, 0.93, 1.6), Vector3(s * 1.05, 0.9, 1.6), Vector3(s * 1.05, 0.9, -0.2)], Vector3.UP, tc); _poly(t, [Vector3(s * 0.62, 0.93, 1.6), Vector3(s * 1.05, 0.9, 1.6), Vector3(s * 1.36, 0.5, 1.6), Vector3(s * 1.3, 0.12, 1.6), Vector3(s * 0.62, 0.14, 1.6)], Vector3.BACK, tc)
	else:
		for i in 14:
			var a0 := TAU * i / 14; var a1 := TAU * (i + 1) / 14; var pt := func(a: float, r: float, y: float) -> Vector3: return Vector3(sin(a) * r * 1.16, y, 0.1 - cos(a) * r * 1.4)
			_poly(t, [pt.call(a0, 1.05, 0.08), pt.call(a1, 1.05, 0.08), pt.call(a1, 1.0, 0.5), pt.call(a0, 1.0, 0.5)], pt.call((a0 + a1) / 2, 1.0, 0.0), tc.darkened(0.05)); _poly(t, [pt.call(a0, 1.0, 0.5), pt.call(a1, 1.0, 0.5), pt.call(a1, 0.86, 0.92), pt.call(a0, 0.86, 0.92)], pt.call((a0 + a1) / 2, 0.6, 1.0), tc); _poly(t, [pt.call(a0, 0.86, 0.92), pt.call(a1, 0.86, 0.92), Vector3(0, 0.95, 0.1)], Vector3.UP, tc)
	for s in [-1.0, 1.0]:
		t.cyl(Vector3(s * 0.48, 0.99, 0.35), 0.38, 0.14, c2, Vector3.UP, 16); t.cyl(Vector3(s * 0.48, 1.065, 0.35), 0.3, 0.012, Color("15181a"), Vector3.UP, 16) # open hatches people sit in
		for i in 6: var an := TAU * i / 6; t.box(Vector3(s * 0.48 + sin(an) * 0.36, 1.05, 0.35 + cos(an) * 0.36), Vector3(0.12, 0.09, 0.06), Color("3d5a66"), false)
		t.xf = Transform3D((Basis(Vector3.RIGHT, 1.25)).scaled(Vector3.ONE * u), Vector3(s * 0.48, 1.12, 0.82) * u); t.cyl(Vector3.ZERO, 0.34, 0.05, tc.darkened(0.1), Vector3.UP, 16); t.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO)
		for i in 4: t.cyl(Vector3(s * (1.28 + i * 0.03), 0.62, -0.3 + i * 0.17), 0.05, 0.24, DARK, Vector3(s * 0.7, 0.5, -0.6).normalized(), 8) # smoke launchers
		_bar(t, Vector3(s * 0.95, 0.95, 1.45), Vector3(s * 1.0, 2.7, 1.75), 0.016, DARK)
	_bar(t, Vector3(0.9, 0.95, 0.2), Vector3(0.9, 1.14, 0.1), 0.05, DARK); t.box(Vector3(0.9, 1.18, 0.0), Vector3(0.1, 0.12, 0.5), DARK, false); t.cyl(Vector3(0.9, 1.2, -0.62), 0.022, 0.8, DARK, Vector3.FORWARD, 8); t.box(Vector3(1.03, 1.15, 0.05), Vector3(0.15, 0.16, 0.24), Color("4d5a34"), false) # machine gun
	t.box(Vector3(-0.42, 1.02, -0.45), Vector3(0.3, 0.22, 0.32), c2, false); t.box(Vector3(-0.42, 1.04, -0.62), Vector3(0.2, 0.12, 0.02), Color("3b6a7c"), false)
	if big: # stowage basket at the back
		for y in [0.25, 0.5, 0.75]: _bar(t, Vector3(-1.2, y, 2.25), Vector3(1.2, y, 2.25), 0.03, DARK); for s in [-1.0, 1.0]: _bar(t, Vector3(s * 1.2, y, 1.6), Vector3(s * 1.2, y, 2.25), 0.03, DARK)
		t.box(Vector3(-0.5, 0.45, 1.93), Vector3(1.2, 0.4, 0.5), Color("6b6a4c"), false); t.cyl(Vector3(0.65, 0.42, 1.93), 0.18, 0.9, Color("55613c"), Vector3.RIGHT, 10)
	out["turret"] = [t.mesh(), Vector3(0, 1.35, 0) * u]
	var b := Kit.new(); b.xf = Transform3D(Basis.from_scale(Vector3.ONE * u), Vector3.ZERO); var L := 4.4 if big else 3.6; var r := 0.1 if big else 0.08
	_slab(b, [Vector2(-0.55, -0.16), Vector2(-0.55, 0.16), Vector2(0.1, 0.25), Vector2(0.1, -0.22)], 0.0, 0.42, tc.darkened(0.1)); b.cyl(Vector3(0, 0, -0.75), r * 1.7, 0.5, c2, Vector3.FORWARD, 14, r * 1.3)
	b.cyl(Vector3(0, 0, -0.5 - L / 2), r * 1.12, L, col.darkened(0.12), Vector3.FORWARD, 16, r); b.cyl(Vector3(0, 0, -0.5 - L * 0.52), r * 1.75, 0.62, c2, Vector3.FORWARD, 16)
	for i in 4: b.cyl(Vector3(0, 0, -1.2 - i * (L - 1.4) / 3.4), r * 1.25, 0.05, DARK, Vector3.FORWARD, 14)
	if big: b.cyl(Vector3(0, 0, -0.5 - L), r * 1.25, 0.12, DARK, Vector3.FORWARD, 14)
	else: b.box(Vector3(0, 0, -0.5 - L), Vector3(0.34, 0.15, 0.36), DARK, false)
	b.cyl(Vector3(0, 0, -0.565 - L), r * 0.7, 0.01, Color("050505"), Vector3.FORWARD, 12); b.cyl(Vector3(0.28, 0.02, -0.65), 0.03, 0.3, DARK, Vector3.FORWARD, 8)
	out["barrel"] = [b.mesh(), Vector3(0, 0.42, -1.45 if big else -1.2) * u]; out["hull"] = [k.mesh(), Vector3.ZERO]

## A body made of rings. Each ring is [z, half width, half height, middle y]. `paint` picks the colour of a panel, or null for glass.
static func _loft(k: Kit, g: Kit, rings: Array, n: int, paint: Callable, turn := 0.5) -> void:
	var at := func(r: Array, i: int) -> Vector3: var a := TAU * (i + turn) / n; return Vector3(cos(a) * r[1], r[3] + sin(a) * r[2], r[0])
	for j in rings.size() - 1:
		var a: Array = rings[j]; var b: Array = rings[j + 1]
		for i in n:
			var p := [at.call(a, i), at.call(a, i + 1), at.call(b, i + 1), at.call(b, i)]
			var mid: Vector3 = (p[0] + p[2]) / 2
			var c = paint.call(j, i, mid)
			if c == null: _glass(g, p[0], p[1], p[2], p[3])
			else: _poly(k, p, Vector3(mid.x, mid.y - (a[3] + b[3]) / 2, 0), c)

## A wing panel: root and tip as [x, y, front z, back z, thickness], mirrored.
static func _wing(k: Kit, r: Array, t: Array, c: Color, sides := [-1.0, 1.0]) -> void:
	for s in sides:
		var p := []
		for e in [r, t]: for q in [Vector3(0, 0, e[2]), Vector3(0, e[4] / 2, lerpf(e[2], e[3], 0.35)), Vector3(0, 0, e[3]), Vector3(0, -e[4] / 2, lerpf(e[2], e[3], 0.35))]: p.append(Vector3(s * e[0], e[1], 0) + q)
		var span := Vector3(s * (t[0] - r[0]), t[1] - r[1], 0).normalized(); var up = Vector3(-span.y, span.x, 0) * s
		_poly(k, [p[0], p[1], p[5], p[4]], up, c); _poly(k, [p[1], p[2], p[6], p[5]], up, c.darkened(0.03)); _poly(k, [p[0], p[3], p[7], p[4]], -up, c.darkened(0.12)); _poly(k, [p[3], p[2], p[6], p[7]], -up, c.darkened(0.12)); _poly(k, [p[4], p[5], p[6], p[7]], span, c); _poly(k, [p[0], p[1], p[2], p[3]], -span, c)

static func missile() -> ArrayMesh:
	var q := Kit.new(); q.cyl(Vector3.ZERO, 0.075, 2.3, Color("d5d9da"), Vector3.FORWARD, 10); q.cyl(Vector3(0, 0, -1.28), 0.075, 0.26, Color("3b4043"), Vector3.FORWARD, 10, 0.02)
	q.cyl(Vector3(0, 0, -0.7), 0.078, 0.07, Color("d9a520"), Vector3.FORWARD, 10)
	for i in 4: q.xf = Transform3D(Basis(Vector3.BACK, PI / 4 + TAU * i / 4), Vector3.ZERO); q.taper(Vector3(0, 0.17, 0.98), Vector3(0.014, 0.2, 0.34), Vector2(1, 0.6), Color("b4babc"), false); q.taper(Vector3(0, 0.13, -0.85), Vector3(0.014, 0.12, 0.2), Vector2(1, 0.5), Color("b4babc"), false)
	return q.mesh()

static func _fighter(out: Dictionary, col: Color, c2: Color) -> void:
	var k := Kit.new(); var cn := Kit.new(); var gl := Kit.new(); var gk := Kit.new(); var lo := col.lightened(0.18)
	var skin := func(_j, i, m: Vector3): return lo if m.y < 1.62 else (c2 if int(floor(m.z * 0.8) + i) % 5 == 0 else col)
	_loft(cn, gl, [[-6.45, 0.03, 0.03, 1.7], [-6.0, 0.17, 0.16, 1.71], [-5.2, 0.34, 0.33, 1.73], [-4.4, 0.47, 0.46, 1.75], [-3.4, 0.6, 0.6, 1.76], [-2.2, 0.72, 0.66, 1.75], [-0.8, 0.82, 0.68, 1.76]], 14, func(j, i, m): return Color("2c3032") if j < 2 else skin.call(j, i, m))
	_bar(cn, Vector3(0, 1.7, -6.4), Vector3(0, 1.7, -7.0), 0.025, STEEL)
	_loft(k, gl, [[-0.8, 0.82, 0.68, 1.76], [1.0, 0.98, 0.64, 1.75], [3.2, 1.0, 0.6, 1.75], [5.0, 0.92, 0.5, 1.75]], 14, skin)
	_loft(k, gl, [[-1.05, 0.3, 0.32, 2.36], [-0.2, 0.36, 0.42, 2.3], [2.4, 0.3, 0.34, 2.18], [4.7, 0.08, 0.1, 2.05]], 10, func(_j, _i, _m): return col) # spine
	k.quad(Vector3(0.3, 2.05, -1.04), Vector3(-0.3, 2.05, -1.04), Vector3(-0.26, 2.66, -1.04), Vector3(0.26, 2.66, -1.04), DARK)
	# bubble canopy round the pilot's head
	_loft(cn, gl, [[-3.55, 0.16, 0.05, 2.28], [-3.05, 0.36, 0.42, 2.26], [-2.4, 0.43, 0.72, 2.28], [-1.7, 0.42, 0.72, 2.3], [-1.05, 0.31, 0.44, 2.36]], 12, func(_j, i, _m): return null if i < 5 or i == 11 else DARK, 0.0)
	for q in [[-3.05, 0.36, 0.42, 2.26], [-1.05, 0.31, 0.44, 2.36]]:
		for i in 6: var a0 := PI * i / 6; var a1 := PI * (i + 1) / 6; _bar(cn, Vector3(cos(a0) * q[1], q[3] + sin(a0) * q[2], q[0]), Vector3(cos(a1) * q[1], q[3] + sin(a1) * q[2], q[0]), 0.035, DARK)
	var sk := Kit.new(); sk.box(Vector3(0, 2.3, -1.78), Vector3(0.36, 0.7, 0.12), Color("3a3f35"), false); sk.box(Vector3(0, 2.72, -1.8), Vector3(0.24, 0.14, 0.12), Color("a8322a"), false); out["seat0"] = [sk.mesh(), Vector3.ZERO] # ejection seat
	for s in [-1.0, 1.0]:
		# side intakes
		var o := [Vector3(s * 0.74, 2.15, -1.9), Vector3(s * 1.28, 2.08, -1.62), Vector3(s * 1.28, 1.3, -1.45), Vector3(s * 0.74, 1.24, -1.7)]
		var b := [Vector3(s * 0.7, 2.2, 1.6), Vector3(s * 1.2, 2.0, 1.6), Vector3(s * 1.2, 1.32, 1.6), Vector3(s * 0.7, 1.25, 1.6)]
		_poly(k, o.map(func(p): return p + Vector3(0, 0, 0.08)), Vector3.FORWARD, Color("0d0f10"))
		for i in 4: _poly(k, [o[i], o[(i + 1) % 4], b[(i + 1) % 4], b[i]], [Vector3.UP, Vector3(s, 0, 0), Vector3.DOWN, Vector3(-s, 0, 0)][i], [col, col, lo, col][i])
		for i in 4: _bar(k, o[i], o[(i + 1) % 4], 0.04, c2)
		# engines and nozzles
		_loft(k, gl, [[3.0, 0.5, 0.5, 1.75], [4.9, 0.5, 0.5, 1.75], [5.5, 0.47, 0.47, 1.75]].map(func(r): return r), 14, func(_j, _i, _m): return col) if false else null
		k.cyl(Vector3(s * 0.48, 1.75, 5.0), 0.47, 1.0, Color("5a5f62"), Vector3.BACK, 16, 0.45); k.cyl(Vector3(s * 0.48, 1.75, 5.72), 0.45, 0.46, Color("3a3d3f"), Vector3.BACK, 16, 0.36); k.cyl(Vector3(s * 0.48, 1.75, 5.955), 0.31, 0.012, Color("140c08"), Vector3.BACK, 16)
		for i in 12: var a := TAU * i / 12; _bar(k, Vector3(s * 0.48 + cos(a) * 0.45, 1.75 + sin(a) * 0.45, 5.5), Vector3(s * 0.48 + cos(a) * 0.36, 1.75 + sin(a) * 0.36, 5.95), 0.03, Color("26282a"))
		k.box(Vector3(s * 4.53, 1.76, 2.05), Vector3(0.06, 0.1, 2.0), STEEL, false); k.box(Vector3(s * 4.55, 1.76, 1.1), Vector3(0.07, 0.07, 0.12), Color("ff3a2c80") if s < 0 else Color("36e06080"), false)
		for x in [2.3, 3.4]: _slab(k, [Vector2(0.9 + x * 0.12, 1.38), Vector2(0.6 + x * 0.12, 1.72), Vector2(2.6, 1.72), Vector2(2.2, 1.38)], x - 0.04, x + 0.04, c2, 0.0, false) if s > 0 else _slab(k, [Vector2(0.9 + x * 0.12, 1.38), Vector2(0.6 + x * 0.12, 1.72), Vector2(2.6, 1.72), Vector2(2.2, 1.38)], -x - 0.04, -x + 0.04, c2, 0.0, false)
	_wing(k, [0.85, 1.8, -1.0, 3.9, 0.2], [4.5, 1.76, 2.05, 3.35, 0.06], col); _wing(k, [0.7, 1.95, -2.7, -0.6, 0.06], [1.25, 1.86, -0.9, -0.55, 0.04], col)
	_wing(k, [0.8, 1.72, 4.3, 5.9, 0.12], [2.75, 1.66, 5.5, 6.35, 0.04], col); _wing(k, [0.72, 2.05, 2.9, 5.3, 0.12], [1.25, 3.72, 4.6, 5.65, 0.05], col)
	_wing(k, [1.04, 3.05, 3.95, 5.43, 0.1], [1.27, 3.74, 4.58, 5.67, 0.055], c2)
	for s in [-1.0, 1.0]: for z in [[1.2, 3.3], [2.7, 3.15]]: k.box(Vector3(s * (2.0 + z[0] * 0.5), 1.87, z[1]), Vector3(1.1, 0.008, 0.03), col.darkened(0.4), false)
	k.cyl(Vector3(-0.62, 2.12, -2.6), 0.05, 0.6, DARK, Vector3.FORWARD, 8) # cannon
	for q in [Vector3(-0.9, 0.34, 2.0), Vector3(0.9, 0.34, 2.0), Vector3(0, 0.34, -3.6)]:
		var nose: bool = q.x == 0; gk.cyl(q, 0.34 if not nose else 0.33, 0.2, RUB, Vector3.RIGHT, 14); gk.cyl(q, 0.18, 0.22, STEEL, Vector3.RIGHT, 10); _bar(gk, q + Vector3(signf(q.x) * -0.13, 0, 0), q + Vector3(signf(q.x) * -0.13, 1.05, 0.1), 0.09, Color("c9ced0")); _bar(gk, q + Vector3(signf(q.x) * -0.13, 0.4, 0), q + Vector3(signf(q.x) * -0.13, 1.0, -0.6 if not nose else 0.7), 0.05, STEEL); gk.box(q + Vector3(0.24 * (signf(q.x) if not nose else 1.0), 0.72, 0), Vector3(0.02, 0.5, 0.7), lo, false)
	var ms := missile()
	for i in 6: var s := -1.0 if i % 2 == 0 else 1.0; out["m%d" % i] = [ms, [Vector3(s * 4.64, 1.76, 1.9), Vector3(s * 3.4, 1.29, 1.7), Vector3(s * 2.3, 1.29, 1.5)][i / 2]]
	var f := Kit.new(); for s in [-1.0, 1.0]: f.cyl(Vector3(s * 0.48, 1.75, 6.9), 0.28, 1.9, Color(1.0, 0.55, 0.18, 0.5), Vector3.BACK, 10, 0.03); f.cyl(Vector3(s * 0.48, 1.75, 6.5), 0.17, 1.2, Color(0.75, 0.85, 1.0, 0.5), Vector3.BACK, 8, 0.02)
	out["flame"] = [f.mesh(), Vector3.ZERO]
	gl.V = PackedVector3Array(); gl.box(Vector3(0, 2.7, -3.05), Vector3(0.02, 0.02, 0.02), DARK, false)
	out["gear"] = [gk.mesh(), Vector3.ZERO]; cn.glass_v = gl.glass_v; out["canopy"] = [cn.mesh(), Vector3.ZERO]; out["hull"] = [k.mesh(), Vector3.ZERO]

static func _cargo(out: Dictionary, col: Color, c2: Color) -> void:
	var k := Kit.new(); var cn := Kit.new(); var gl := Kit.new(); var gk := Kit.new(); var lo := col.lightened(0.16)
	var skin := func(_j, i, m: Vector3): return lo if m.y < 1.7 else (c2 if int(floor(m.z * 0.45) + i / 2) % 4 == 0 else col)
	_loft(cn, gl, [[-9.0, 0.12, 0.12, 2.0], [-8.75, 0.62, 0.6, 2.05], [-8.3, 1.05, 1.02, 2.15]], 16, func(j, i, m): return Color("2c3032") if j == 0 else skin.call(j, i, m))
	_loft(cn, gl, [[-8.3, 1.05, 1.02, 2.15], [-7.55, 1.45, 1.52, 2.32], [-6.7, 1.68, 1.68, 2.4], [-5.6, 1.72, 1.72, 2.4]], 16, func(j, i, m): return null if (j == 0 and i in range(1, 7)) or (j == 1 and i in [0, 1, 6, 7]) else skin.call(j, i, m))
	for i in range(1, 8): var a := TAU * (i + 0.5) / 16; _bar(cn, Vector3(cos(a) * 1.05, 2.15 + sin(a) * 1.02, -8.3), Vector3(cos(a) * 1.45, 2.32 + sin(a) * 1.52, -7.55), 0.06, col)
	_loft(k, gl, [[-5.6, 1.72, 1.72, 2.4], [-1.0, 1.72, 1.72, 2.4], [3.4, 1.72, 1.72, 2.4], [6.2, 1.3, 1.25, 2.85], [8.9, 0.42, 0.5, 3.45]], 16, skin)
	k.quad(Vector3(0.4, 3.0, 8.9), Vector3(-0.4, 3.0, 8.9), Vector3(-0.3, 3.9, 8.9), Vector3(0.3, 3.9, 8.9), col); k.quad(Vector3(-0.4, 3.0, 8.9), Vector3(0.4, 3.0, 8.9), Vector3(0.3, 3.9, 8.9), Vector3(-0.3, 3.9, 8.9), col)
	for s in [-1.0, 1.0]:
		for z in [-4.6, -3.4, 1.8, 2.8]: k.cyl(Vector3(s * 1.7, 2.8, z), 0.17, 0.06, Color("33454f"), Vector3.RIGHT, 12)
		k.box(Vector3(s * 1.735, 2.1, -4.9), Vector3(0.02, 1.7, 0.03), DARK, false); k.box(Vector3(s * 1.735, 2.1, -4.0), Vector3(0.02, 1.7, 0.03), DARK, false)
	_slab(k, [Vector2(-1.4, 0.95), Vector2(-0.6, 1.75), Vector2(1.9, 1.75), Vector2(2.7, 1.2), Vector2(1.9, 0.72), Vector2(-0.8, 0.72)], 1.2, 1.95, lo)     # wheel pods
	_slab(k, [Vector2(3.4, 0.7), Vector2(3.4, 0.76), Vector2(6.6, 2.05), Vector2(6.6, 1.98)], 0.0, 1.0, DARK) # ramp line
	k.taper(Vector3(0, 4.12, -0.6), Vector3(2.4, 0.5, 4.2), Vector2(0.75, 0.8), col, false)
	_wing(k, [0.4, 4.15, -2.1, 1.2, 0.5], [10.0, 4.05, -1.3, 0.55, 0.16], col); _wing(k, [1.6, 4.13, 0.75, 1.32, 0.1], [9.0, 4.05, 0.35, 0.72, 0.06], c2)
	_wing(k, [0.2, 3.85, 6.7, 8.7, 0.24], [3.9, 3.95, 7.7, 8.9, 0.1], col); k.box(Vector3(0, 3.95, 6.0), Vector3(0.24, 0.5, 2.4), col, false)
	_slab(k, [Vector2(5.4, 3.95), Vector2(7.4, 6.75), Vector2(8.9, 6.75), Vector2(8.9, 3.6)], 0.0, 0.14, col); _slab(k, [Vector2(7.05, 6.2), Vector2(7.4, 6.78), Vector2(8.92, 6.78), Vector2(8.92, 6.2)], 0.0, 0.15, c2)
	for i in 4:
		var x: float = [-6.6, -3.5, 3.5, 6.6][i]
		_loft(k, gl, [[-3.35, 0.2, 0.2, 3.72], [-2.9, 0.42, 0.44, 3.7], [-1.0, 0.48, 0.5, 3.75], [0.6, 0.16, 0.2, 3.95]], 10, func(_j, _i, _m): return col.darkened(0.08)) if false else null
		var e := Kit.new(); _loft(e, gl, [[-3.35, 0.24, 0.24, 3.72], [-2.9, 0.42, 0.44, 3.7], [-1.0, 0.48, 0.5, 3.75], [0.7, 0.14, 0.18, 3.95]], 12, func(_j, _i, _m): return col.darkened(0.08))
		var bs := k.V.size(); for v in e.V: k.V.append(v + Vector3(x, 0, 0))
		k.N.append_array(e.N); k.C.append_array(e.C); for ix in e.I: k.I.append(ix + bs)
		k.box(Vector3(x, 3.42, -3.0), Vector3(0.36, 0.16, 0.12), Color("0d0f10"), false); k.cyl(Vector3(x + 0.42, 3.6, -0.6), 0.09, 0.5, DARK, Vector3(0.4, -0.1, 1).normalized(), 8)
		var p := Kit.new(); p.cyl(Vector3(0, 0, -0.18), 0.22, 0.42, STEEL, Vector3.FORWARD, 12, 0.04)
		for b in 6: p.xf = Transform3D(Basis(Vector3.BACK, TAU * b / 6), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, 0.5), Vector3.ZERO); p.taper(Vector3(0, 0.78, 0), Vector3(0.2, 1.2, 0.04), Vector2(0.7, 0.7), Color("26292b"), false); p.box(Vector3(0, 1.35, 0), Vector3(0.15, 0.08, 0.035), Color("d9a520"), false)
		out["p%d" % i] = [p.mesh(), Vector3(x, 3.72, -3.4)]
	for q in [Vector3(-1.4, 0.42, -0.1), Vector3(1.4, 0.42, -0.1), Vector3(-1.4, 0.42, 1.25), Vector3(1.4, 0.42, 1.25), Vector3(-0.2, 0.42, -5.94), Vector3(0.2, 0.42, -5.94)]: gk.cyl(q, 0.42, 0.34 if absf(q.x) > 1 else 0.2, RUB, Vector3.RIGHT, 14); gk.cyl(q, 0.2, 0.36 if absf(q.x) > 1 else 0.22, STEEL, Vector3.RIGHT, 10); _bar(gk, q, q + Vector3(0, 1.0, 0), 0.12, Color("c9ced0"))
	out["gear"] = [gk.mesh(), Vector3.ZERO]; cn.glass_v = gl.glass_v; out["canopy"] = [cn.mesh(), Vector3.ZERO]; out["hull"] = [k.mesh(), Vector3.ZERO]

static func _airliner(out: Dictionary) -> void:
	var k := Kit.new(); var gl := Kit.new(); var white := Color("eef1f3"); var blue := Color("2367b0"); var gk := Kit.new()
	_loft(k, gl, [[-12.4, 0.1, 0.1, 2.6], [-12.0, 0.6, 0.55, 2.65], [-11.1, 1.05, 1.05, 2.8], [-9.8, 1.35, 1.4, 2.95], [6.0, 1.35, 1.4, 2.95], [9.5, 0.9, 0.95, 3.25], [12.4, 0.2, 0.25, 3.6]], 16, func(_j, _i, m): return blue if m.y < 2.3 else white)
	for s in [-1.0, 1.0]:
		for i in 24: k.box(Vector3(s * 1.36, 3.2, -8.6 + i * 0.62), Vector3(0.03, 0.28, 0.2), Color("2b3944"), false)
		k.box(Vector3(s * 1.37, 2.72, -1.6), Vector3(0.02, 0.1, 15.4), Color("d9a520"), false)
		k.box(Vector3(s * 0.42, 3.55, -11.0), Vector3(0.7, 0.3, 0.5), Color("2b3944"), false)
		k.cyl(Vector3(s * 4.1, 1.62, -0.7), 0.72, 2.9, white, Vector3.FORWARD, 14, 0.62); k.cyl(Vector3(s * 4.1, 1.62, -2.17), 0.6, 0.04, DARK, Vector3.FORWARD, 14); k.box(Vector3(s * 4.1, 2.25, 0.0), Vector3(0.2, 0.5, 2.0), white, false)
		for q in [Vector3(s * 1.6, 0.45, 1.5), Vector3(s * 0.2, 0.4, -9.2)]: gk.cyl(q, 0.42, 0.3, RUB, Vector3.RIGHT, 12); _bar(gk, q, q + Vector3(0, 1.5, 0), 0.13, STEEL)
	_wing(k, [1.0, 2.15, -2.4, 2.6, 0.45], [12.0, 2.95, 2.0, 3.4, 0.12], Color("d5dadd")); _wing(k, [0.3, 3.7, 9.4, 11.8, 0.22], [4.2, 4.0, 11.2, 12.4, 0.08], white)
	_slab(k, [Vector2(7.9, 4.0), Vector2(11.0, 7.4), Vector2(12.6, 7.4), Vector2(12.0, 3.7)], 0.0, 0.14, blue); _slab(k, [Vector2(10.1, 6.3), Vector2(11.05, 7.42), Vector2(12.62, 7.42), Vector2(12.45, 6.3)], 0.0, 0.15, Color("d9a520"))
	out["gear"] = [gk.mesh(), Vector3.ZERO]; out["hull"] = [k.mesh(), Vector3.ZERO]

static func _wren(out: Dictionary) -> void:
	var k := Kit.new(); var gl := Kit.new(); var gk := Kit.new(); var c := Color("f3efe4"); var red := Color("b8322a")
	_loft(k, gl, [[-3.2, 0.3, 0.3, 1.35], [-2.9, 0.48, 0.46, 1.35], [-1.6, 0.55, 0.55, 1.4], [0.6, 0.55, 0.62, 1.5], [2.2, 0.28, 0.34, 1.6], [4.0, 0.08, 0.12, 1.72]], 12, func(_j, _i, m): return red if m.y < 1.32 else c)
	_glass(gl, Vector3(-0.5, 1.75, -1.6), Vector3(0.5, 1.75, -1.6), Vector3(0.45, 2.25, -1.0), Vector3(-0.45, 2.25, -1.0))
	for s in [-1.0, 1.0]: _glass(gl, Vector3(s * 0.53, 1.75, -1.5), Vector3(s * 0.53, 1.75, 0.6), Vector3(s * 0.46, 2.25, 0.4), Vector3(s * 0.46, 2.25, -1.0)); _bar(k, Vector3(s * 0.52, 1.1, -0.5), Vector3(s * 2.4, 2.26, -0.5), 0.07, c); _bar(k, Vector3(s * 0.5, 1.75, 0.6), Vector3(s * 0.46, 2.25, 0.4), 0.06, c); gk.cyl(Vector3(s * 1.1, 0.25, 0.1), 0.25, 0.14, RUB, Vector3.RIGHT, 12); _bar(gk, Vector3(s * 1.1, 0.25, 0.1), Vector3(s * 0.4, 1.0, 0.0), 0.08, c)
	gk.cyl(Vector3(0, 0.22, -2.6), 0.22, 0.12, RUB, Vector3.RIGHT, 12); _bar(gk, Vector3(0, 0.22, -2.6), Vector3(0, 1.0, -2.5), 0.07, STEEL)
	_wing(k, [0.0, 2.3, -1.3, 0.25, 0.2], [5.0, 2.36, -1.15, 0.1, 0.1], c); _wing(k, [4.2, 2.36, -1.17, 0.12, 0.13], [5.02, 2.37, -1.15, 0.1, 0.12], red)
	_wing(k, [0.05, 1.75, 3.1, 4.1, 0.08], [1.7, 1.75, 3.4, 4.1, 0.05], c); _slab(k, [Vector2(2.6, 1.8), Vector2(3.5, 2.75), Vector2(4.2, 2.75), Vector2(4.1, 1.7)], 0.0, 0.05, red)
	var p := Kit.new(); p.cyl(Vector3(0, 0, -0.08), 0.13, 0.25, STEEL, Vector3.FORWARD, 10, 0.03); p.box(Vector3.ZERO, Vector3(0.12, 1.8, 0.03), DARK, false)
	for i in 4: out["p%d" % i] = [p.mesh() if i < 2 else p.mesh(), Vector3(0, 1.35, -3.3)]
	k.glass_v = gl.glass_v; out["gear"] = [gk.mesh(), Vector3.ZERO]; out["hull"] = [k.mesh(), Vector3.ZERO]
