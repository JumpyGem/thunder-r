class_name Helismith
extends RefCounted
## Helicopters built around the people inside. Seats come first: every seat is a real place on the cabin floor, and the body goes round them.

## seats: where each person sits (x, floor height, z). eye height follows from the sitting pose.
const S := {
	"Utility helicopter": {"seats": [Vector3(-0.52, 0.78, -3.15), Vector3(0.52, 0.78, -3.15), Vector3(-0.62, 0.78, -0.35), Vector3(0.62, 0.78, -0.35), Vector3(-0.62, 0.78, 0.75), Vector3(0.62, 0.78, 0.75)],
		"feet": [Vector2(-1.2, -2.3), Vector2(1.2, -2.3), Vector2(-0.12, 5.9), Vector2(0.12, 5.9)], "rotor": Vector3(0, 3.62, -0.55), "R": 6.9, "blades": 4, "tail": Vector3(0.24, 3.35, 7.35), "tr": 1.35, "decal": Vector3(0.52, 1.95, 3.0),
		"box": [[2.5, 0.55, 3.2, 6.6, -1.5], [0.9, 1.35, 2.4, 5.6, 4.4], [0.3, 1.6, 4.1, 1.3, 7.1]]},
	"Attack helicopter": {"seats": [Vector3(0, 1.02, -1.55), Vector3(0, 0.62, -3.0)],
		"feet": [Vector2(-1.05, -1.5), Vector2(1.05, -1.5), Vector2(-0.12, 5.6), Vector2(0.12, 5.6)], "rotor": Vector3(0, 3.45, -0.1), "R": 6.3, "blades": 4, "tail": Vector3(0.24, 3.05, 6.6), "tr": 1.25, "decal": Vector3(0.42, 1.75, 2.9),
		"box": [[1.25, 0.5, 2.9, 6.6, -1.3], [0.75, 1.25, 2.2, 4.8, 4.2], [4.4, 1.25, 1.55, 1.1, -0.1], [0.3, 1.5, 3.8, 1.2, 6.4]]},
	"Executive helicopter": {"seats": [Vector3(-0.46, 0.68, -2.55), Vector3(0.46, 0.68, -2.55), Vector3(-0.52, 0.68, -0.85), Vector3(0.52, 0.68, -0.85), Vector3(-0.52, 0.68, 0.3), Vector3(0.52, 0.68, 0.3)],
		"feet": [Vector2(-0.12, -3.0), Vector2(0.12, -3.0), Vector2(-1.0, 0.3), Vector2(1.0, 0.3)], "rotor": Vector3(0, 3.1, -0.5), "R": 5.7, "blades": 5, "tail": Vector3(0.2, 2.75, 6.1), "tr": 0.8, "decal": Vector3(0.4, 1.6, 2.6),
		"box": [[2.05, 0.5, 2.6, 5.6, -1.2], [0.7, 1.2, 2.1, 4.8, 3.8], [0.3, 1.4, 3.6, 1.2, 5.9]]},
}
const EYE := 1.27

static func eye(m: String, seat: int) -> Vector3: return S[m].seats[mini(seat, S[m].seats.size() - 1)] + Vector3(0, EYE, -0.08)

static func _bar(k: Kit, a: Vector3, b: Vector3, t: float, c: Color) -> void:
	k.xf = Transform3D(Basis.looking_at(b - a, Vector3.BACK if absf((b - a).normalized().y) > 0.8 else Vector3.UP), (a + b) / 2)
	k.box(Vector3.ZERO, Vector3(t, t, a.distance_to(b) + t * 0.6), c, false); k.xf = Transform3D.IDENTITY

static func _pane(k: Kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: k.glass_v.append_array([a, b, c, a, c, d])

## A length of fuselage between two cross sections. Each is [z, half width at the floor, half width at the shoulder, half width at the top, floor y, shoulder y, top y].
static func _tube(k: Kit, a: Array, b: Array, col: Color, low: Color) -> void:
	var pt := func(s: Array, i: int, sx: float) -> Vector3: return Vector3(sx * s[1 + i], s[4 + i], s[0])
	for sx in [-1.0, 1.0]:
		for i in 2:
			var q := [pt.call(a, i, sx), pt.call(b, i, sx), pt.call(b, i + 1, sx), pt.call(a, i + 1, sx)]
			var c := low if i == 0 else col
			if sx < 0: k.quad(q[1], q[0], q[3], q[2], c)
			else: k.quad(q[0], q[1], q[2], q[3], c)
			if sx < 0: k.quad(q[0], q[1], q[2], q[3], c.darkened(0.3))
			else: k.quad(q[1], q[0], q[3], q[2], c.darkened(0.3))
	for i in [0, 2]:
		var q := [pt.call(a, i, -1.0), pt.call(a, i, 1.0), pt.call(b, i, 1.0), pt.call(b, i, -1.0)]
		var c := low if i == 0 else col.lightened(0.05)
		k.quad(q[0], q[1], q[2], q[3], c); k.quad(q[3], q[2], q[1], q[0], c)

static func _seat(k: Kit, p: Vector3, col: Color, crew: bool) -> void:
	k.box(p + Vector3(0, 0.31, 0.02), Vector3(0.48, 0.1, 0.48), col, false)
	k.xf = Transform3D(Basis(Vector3.RIGHT, 0.1), p + Vector3(0, 0.68, 0.29)); k.box(Vector3.ZERO, Vector3(0.48, 0.72, 0.08), col, false)
	if crew: k.box(Vector3(0, 0.47, 0), Vector3(0.28, 0.2, 0.08), col, false)
	for x in [-0.13, 0.13]: k.box(Vector3(x, 0.05, -0.045), Vector3(0.045, 0.6, 0.012), Color("8a7f5a"), false) # harness
	k.xf = Transform3D.IDENTITY
	for x in [-0.2, 0.2]: k.box(p + Vector3(x, 0.13, 0.02), Vector3(0.04, 0.26, 0.4), Color("4a5053"), false)

static func _wheel(k: Kit, p: Vector3, r: float, w := 0.2) -> void:
	k.cyl(p, r, w, Color("1d1e20"), Vector3.RIGHT, 14); k.cyl(p, r * 0.5, w + 0.02, Color("8d949a"), Vector3.RIGHT, 8)

static func build(m: String, col: Color, c2: Color) -> Dictionary:
	var d: Dictionary = S[m]
	var k := Kit.new(); var cn := Kit.new()
	var dark := Color("202427"); var steel := Color("7d868b"); var inn := Color("4b5352")
	var out := {}
	match m:
		"Utility helicopter":
			var fl := 0.76
			_tube(k, [-4.75, 0.2, 0.34, 0.3, 0.82, 1.0, 1.12], [-4.1, 0.72, 0.9, 0.8, 0.58, 1.05, 1.36], col, c2)  # nose
			_tube(k, [-4.1, 0.72, 0.9, 0.8, 0.58, 1.05, 1.36], [-3.55, 0.9, 1.12, 1.08, 0.5, 1.1, 1.5], col, c2)
			k.quad(Vector3(0.2, 0.82, -4.75), Vector3(-0.2, 0.82, -4.75), Vector3(-0.3, 1.12, -4.75), Vector3(0.3, 1.12, -4.75), dark)
			k.box(Vector3(0, 0.64, -0.95), Vector3(2.2, 0.24, 5.3), c2, false); k.box(Vector3(0, 0.77, -0.95), Vector3(2.1, 0.02, 5.3), Color("33393a"), false) # floor
			k.box(Vector3(0, 2.36, -0.65), Vector3(2.1, 0.12, 4.5), col, false); k.box(Vector3(0, 2.29, -0.65), Vector3(2.0, 0.02, 4.4), inn, false) # roof
			for sx in [-1.0, 1.0]:
				k.box(Vector3(sx * 1.09, 1.02, -2.72), Vector3(0.07, 0.56, 1.62), col, false)          # cockpit door, lower half
				for z in [-3.5, -1.9]: _bar(cn if z < -3 else k, Vector3(sx * 1.1, 1.3, z), Vector3(sx * 1.02, 2.33, z + (0.55 if z < -3 else 0.0)), 0.09, col)
				_pane(cn, Vector3(sx * 1.1, 1.3, -3.45), Vector3(sx * 1.1, 1.3, -1.95), Vector3(sx * 1.03, 2.3, -1.95), Vector3(sx * 1.03, 2.3, -2.95))
				k.box(Vector3(sx * 1.07, 1.55, -1.72), Vector3(0.09, 1.6, 0.4), col, false)             # post behind the crew
				k.box(Vector3(sx * 1.12, 2.3, 0.3), Vector3(0.06, 0.06, 4.2), steel, false)              # door rail
				k.box(Vector3(sx * 1.16, 1.52, 2.25), Vector3(0.06, 1.46, 1.5), col, false)              # cabin door, slid back
				for z in [1.92, 2.58]: k.box(Vector3(sx * 1.195, 1.78, z), Vector3(0.012, 0.5, 0.5), dark, false)
				k.box(Vector3(sx * 1.08, 1.55, 1.6), Vector3(0.09, 1.6, 0.14), col, false)
				k.box(Vector3(sx * 1.2, 0.42, -0.3), Vector3(0.3, 0.06, 2.0), dark, false)               # step
				for z in [-1.1, 0.5]: k.box(Vector3(sx * 1.08, 0.5, z), Vector3(0.05, 0.2, 0.05), dark, false)
				k.taper(Vector3(sx * 0.62, 2.72, -0.1), Vector3(0.72, 0.66, 2.9), Vector2(0.72, 0.86), c2, false) # engines
				k.cyl(Vector3(sx * 0.62, 2.7, -1.6), 0.24, 0.2, dark, Vector3.FORWARD, 10); k.cyl(Vector3(sx * 0.85, 2.72, 1.5), 0.19, 0.5, dark, Vector3(sx * 0.4, 0, 1).normalized(), 10)
				_bar(k, Vector3(sx * 0.95, 0.7, -2.3), Vector3(sx * 1.15, 0.36, -2.3), 0.12, steel); _wheel(k, Vector3(sx * 1.25, 0.34, -2.3), 0.34)
			for z in [-0.68, 0.42]: pass
			for x in [-0.52, 0.0, 0.52]: _bar(cn, Vector3(x * 2.0, 1.48, -3.62), Vector3(x * 1.85, 2.34, -2.88), 0.055, col)
			_pane(cn, Vector3(-1.06, 1.46, -3.64), Vector3(1.06, 1.46, -3.64), Vector3(0.98, 2.33, -2.9), Vector3(-0.98, 2.33, -2.9))
			k.box(Vector3(0, 1.28, -3.6), Vector3(1.9, 0.42, 0.16), inn.darkened(0.2), false); cn.box(Vector3(0, 1.5, -3.45), Vector3(1.8, 0.04, 0.4), dark, false) # instruments
			for i in 6: k.box(Vector3(-0.7 + i * 0.28, 1.32, -3.51), Vector3(0.2, 0.16, 0.012), Color(0.3, 0.85, 0.5, 0.5) if i % 2 else dark, false)
			k.box(Vector3(0, 1.0, -3.1), Vector3(0.26, 0.42, 0.8), inn.darkened(0.25), false)
			k.box(Vector3(0, 1.52, 1.68), Vector3(2.0, 1.52, 0.08), inn, false)                             # back wall of the cabin
			k.taper(Vector3(0, 2.72, -0.3), Vector3(0.7, 0.72, 3.4), Vector2(0.7, 0.7), col, false)
			_tube(k, [1.7, 0.95, 1.12, 1.0, 0.56, 1.3, 2.4], [3.2, 0.5, 0.56, 0.46, 1.1, 1.6, 2.3], col, c2); _tube(k, [3.2, 0.5, 0.56, 0.46, 1.1, 1.6, 2.3], [6.8, 0.17, 0.22, 0.18, 1.55, 1.8, 2.12], col, c2)
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 2.6, 7.05)); k.taper(Vector3.ZERO, Vector3(0.2, 2.3, 0.95), Vector2(0.7, 0.62), col, false); k.xf = Transform3D.IDENTITY
			k.box(Vector3(0, 1.95, 6.95), Vector3(3.6, 0.08, 0.8), c2, false)
			_bar(k, Vector3(0, 1.6, 5.9), Vector3(0, 0.36, 5.95), 0.09, steel); _wheel(k, Vector3(0, 0.22, 5.95), 0.22, 0.14)
			for i in 6: _seat(k, d.seats[i], Color("33393b") if i < 2 else Color("6b6a4c"), i < 2)
			k.box(Vector3(0, 2.2, 0.2), Vector3(0.3, 0.05, 0.3), Color("ffd9a080"), false)
		"Attack helicopter":
			_tube(k, [-4.9, 0.2, 0.3, 0.24, 0.72, 0.95, 1.15], [-4.0, 0.36, 0.48, 0.44, 0.5, 0.95, 1.36], col, c2)
			k.quad(Vector3(0.2, 0.72, -4.9), Vector3(-0.2, 0.72, -4.9), Vector3(-0.24, 1.15, -4.9), Vector3(0.24, 1.15, -4.9), dark)
			_tube(k, [-4.0, 0.36, 0.48, 0.44, 0.5, 0.95, 1.36], [-2.2, 0.42, 0.55, 0.5, 0.46, 0.98, 1.42], col, c2)
			_tube(k, [-2.2, 0.42, 0.55, 0.5, 0.46, 0.98, 1.82], [-0.7, 0.45, 0.6, 0.52, 0.46, 1.0, 1.86], col, c2)
			_tube(k, [-0.7, 0.45, 0.6, 0.5, 0.46, 1.0, 2.62], [2.0, 0.4, 0.55, 0.36, 0.72, 1.3, 2.55], col, c2)
			_tube(k, [2.0, 0.4, 0.55, 0.36, 0.72, 1.3, 2.55], [6.2, 0.13, 0.18, 0.14, 1.4, 1.62, 1.95], col, c2)
			k.quad(Vector3(-0.5, 0.5, -0.7), Vector3(0.5, 0.5, -0.7), Vector3(0.5, 2.62, -0.7), Vector3(-0.5, 2.62, -0.7), inn)
			k.quad(Vector3(0.5, 0.5, -0.71), Vector3(-0.5, 0.5, -0.71), Vector3(-0.5, 2.62, -0.71), Vector3(0.5, 2.62, -0.71), inn)
			# stepped canopy: gunner low in front, pilot high behind
			var rib := [[-4.0, 0.44, 1.36, 0.3, 1.4], [-3.45, 0.47, 1.38, 0.34, 2.06], [-2.25, 0.5, 1.42, 0.36, 2.14], [-1.95, 0.51, 1.82, 0.36, 2.5], [-0.72, 0.52, 1.86, 0.36, 2.58]]
			for i in rib.size():
				var a: Array = rib[i]
				_bar(cn, Vector3(-a[3], a[4], a[0]), Vector3(a[3], a[4], a[0]), 0.05, col)
				for sx in [-1.0, 1.0]:
					_bar(cn, Vector3(sx * a[1], a[2], a[0]), Vector3(sx * a[3], a[4], a[0]), 0.05, col)
					if i > 0:
						var b: Array = rib[i - 1]
						_bar(cn, Vector3(sx * b[3], b[4], b[0]), Vector3(sx * a[3], a[4], a[0]), 0.045, col)
						_pane(cn, Vector3(sx * b[1], b[2], b[0]), Vector3(sx * a[1], a[2], a[0]), Vector3(sx * a[3], a[4], a[0]), Vector3(sx * b[3], b[4], b[0]))
				if i > 0: var b: Array = rib[i - 1]; _pane(cn, Vector3(-b[3], b[4], b[0]), Vector3(b[3], b[4], b[0]), Vector3(a[3], a[4], a[0]), Vector3(-a[3], a[4], a[0]))
			for q in [[-3.72, 1.3], [-2.2, 1.72]]: k.box(Vector3(0, q[1], q[0]), Vector3(0.72, 0.3, 0.1), inn.darkened(0.3), false); k.box(Vector3(0, q[1], q[0] + 0.056), Vector3(0.4, 0.2, 0.012), Color(0.3, 0.85, 0.5, 0.5), false)
			for i in 2: _seat(k, d.seats[i], Color("33393b"), true)
			for sx in [-1.0, 1.0]:
				k.taper(Vector3(sx * 1.35, 1.42, -0.1), Vector3(1.75, 0.11, 0.85), Vector2(1, 0.8), c2, false)
				k.cyl(Vector3(sx * 1.35, 1.1, -0.15), 0.24, 1.45, Color("4b5148"), Vector3.FORWARD, 12)
				for a in 7: var o := Vector2.ZERO if a == 6 else Vector2.from_angle(a * TAU / 6) * 0.15; k.cyl(Vector3(sx * 1.35 + o.x, 1.1 + o.y, -0.885), 0.05, 0.02, dark, Vector3.FORWARD, 8)
				for a in [Vector2(-0.12, 0.0), Vector2(0.12, 0.0), Vector2(-0.12, -0.24), Vector2(0.12, -0.24)]: k.cyl(Vector3(sx * 2.0 + a.x, 1.2 + a.y, -0.15), 0.08, 1.4, Color("565d50"), Vector3.FORWARD, 8); k.cyl(Vector3(sx * 2.0 + a.x, 1.2 + a.y, -0.92), 0.08, 0.16, dark, Vector3.BACK, 8, 0.03)
				for x in [1.35, 2.0]: k.box(Vector3(sx * x, 1.33, -0.1), Vector3(0.08, 0.14, 0.6), dark, false)
				k.taper(Vector3(sx * 0.68, 2.36, 0.4), Vector3(0.62, 0.62, 2.3), Vector2(0.8, 0.85), c2, false); k.cyl(Vector3(sx * 0.68, 2.36, -0.8), 0.22, 0.16, dark, Vector3.FORWARD, 10); k.cyl(Vector3(sx * 0.8, 2.36, 1.65), 0.19, 0.4, dark, Vector3(sx * 0.3, 0.2, 1).normalized(), 10)
				_bar(k, Vector3(sx * 0.45, 0.8, -1.4), Vector3(sx * 0.98, 0.4, -1.5), 0.12, steel); _wheel(k, Vector3(sx * 1.07, 0.34, -1.5), 0.34)
			k.taper(Vector3(0, 2.85, 0.1), Vector3(0.6, 0.5, 2.0), Vector2(0.6, 0.6), col, false)
			k.cyl(Vector3(0, 0.42, -3.6), 0.2, 0.2, dark, Vector3.UP, 12); k.cyl(Vector3(0, 0.36, -4.25), 0.05, 1.5, Color("33383a"), Vector3.FORWARD, 8)        # chin gun
			k.cyl(Vector3(0, 0.92, -4.98), 0.17, 0.26, dark, Vector3.UP, 12); k.box(Vector3(0, 0.95, -5.13), Vector3(0.16, 0.1, 0.05), Color("6fb7d8"), false) # sensor turret
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 2.4, 6.35)); k.taper(Vector3.ZERO, Vector3(0.18, 2.1, 0.9), Vector2(0.7, 0.62), col, false); k.xf = Transform3D.IDENTITY
			k.box(Vector3(0, 1.75, 6.1), Vector3(2.9, 0.07, 0.7), c2, false)
			_bar(k, Vector3(0, 1.45, 5.55), Vector3(0, 0.34, 5.6), 0.08, steel); _wheel(k, Vector3(0, 0.2, 5.6), 0.2, 0.12)
		"Executive helicopter":
			_tube(k, [-4.35, 0.12, 0.22, 0.16, 0.86, 1.0, 1.12], [-3.7, 0.6, 0.76, 0.66, 0.6, 1.0, 1.36], col, col)
			_tube(k, [-3.7, 0.6, 0.76, 0.66, 0.6, 1.0, 1.36], [-3.0, 0.78, 0.98, 0.93, 0.48, 1.05, 1.52], col, col)
			_tube(k, [-3.0, 0.78, 0.98, 0.97, 0.48, 1.05, 1.42], [1.1, 0.8, 1.02, 1.0, 0.48, 1.05, 1.42], col, col) # sides up to the windows
			k.box(Vector3(0, 0.665, -0.95), Vector3(1.8, 0.03, 4.1), Color("8c7a5e"), false)                             # carpet
			k.taper(Vector3(0, 2.32, -0.7), Vector3(1.84, 0.16, 3.7), Vector2(0.86, 0.94), col, false); k.box(Vector3(0, 2.235, -0.7), Vector3(1.7, 0.02, 3.5), Color("d9d2c2"), false)
			for sx in [-1.0, 1.0]:
				var zs := [-2.95, -1.75, -0.3, 1.1]
				for i in 4: _bar(cn if i == 0 else k, Vector3(sx * 0.97, 1.42, zs[i]), Vector3(sx * 0.88, 2.26, zs[i] + (0.75 if i == 0 else 0.0)), 0.1, col)
				_pane(cn, Vector3(sx * 0.98, 1.42, -2.95), Vector3(sx * 0.99, 1.42, -1.75), Vector3(sx * 0.89, 2.26, -1.75), Vector3(sx * 0.89, 2.26, -2.2))
				for i in [1, 2]: _pane(k, Vector3(sx * 0.99, 1.42, zs[i]), Vector3(sx * 0.99, 1.42, zs[i + 1]), Vector3(sx * 0.89, 2.26, zs[i + 1]), Vector3(sx * 0.89, 2.26, zs[i]))
				k.box(Vector3(sx * 1.015, 1.3, -0.95), Vector3(0.025, 0.06, 4.1), c2, false); k.box(Vector3(sx * 1.02, 1.16, -0.5), Vector3(0.03, 0.03, 0.18), Color("c9ced1"), false)
				k.box(Vector3(sx * 1.02, 0.95, -1.72), Vector3(0.012, 0.86, 0.015), col.darkened(0.5), false); k.box(Vector3(sx * 1.02, 0.95, -0.28), Vector3(0.012, 0.86, 0.015), col.darkened(0.5), false)
				k.taper(Vector3(sx * 0.98, 0.62, 0.35), Vector3(0.5, 0.42, 1.7), Vector2(0.7, 0.7), col, false); _wheel(k, Vector3(sx * 1.0, 0.26, 0.3), 0.26, 0.16)
				k.cyl(Vector3(sx * 0.42, 2.62, 1.35), 0.14, 0.4, steel, Vector3.BACK, 10)
			_pane(cn, Vector3(-0.95, 1.46, -3.05), Vector3(0.95, 1.46, -3.05), Vector3(0.86, 2.27, -2.25), Vector3(-0.86, 2.27, -2.25)); _bar(cn, Vector3(0, 1.47, -3.05), Vector3(0, 2.28, -2.25), 0.05, col)
			k.box(Vector3(0, 1.22, -3.05), Vector3(1.5, 0.4, 0.14), Color("3a322a"), false); cn.box(Vector3(0, 1.43, -2.95), Vector3(1.5, 0.03, 0.3), dark, false)
			for i in 4: k.box(Vector3(-0.54 + i * 0.36, 1.24, -2.975), Vector3(0.28, 0.2, 0.012), Color(0.35, 0.7, 0.95, 0.5) if i % 3 else Color(0.3, 0.85, 0.5, 0.5), false)
			k.box(Vector3(0, 0.9, -2.55), Vector3(0.22, 0.42, 0.7), Color("3a322a"), false)
			k.box(Vector3(0, 1.45, 0.98), Vector3(1.7, 1.56, 0.08), Color("cbbf9f"), false)
			k.taper(Vector3(0, 2.62, -0.1), Vector3(1.2, 0.5, 3.0), Vector2(0.62, 0.7), col, false); k.box(Vector3(0, 2.66, -1.52), Vector3(0.7, 0.2, 0.06), dark, false)
			_tube(k, [1.1, 0.8, 1.02, 0.86, 0.48, 1.2, 2.36], [2.6, 0.36, 0.44, 0.34, 1.05, 1.5, 2.06], col, col); _tube(k, [2.6, 0.36, 0.44, 0.34, 1.05, 1.5, 2.06], [5.6, 0.13, 0.17, 0.13, 1.45, 1.66, 1.9], col, col)
			for sx in [-1.0, 1.0]: _bar(k, Vector3(sx * 0.99, 1.32, 1.12), Vector3(sx * 0.43, 1.56, 2.62), 0.05, c2); _bar(k, Vector3(sx * 0.43, 1.56, 2.62), Vector3(sx * 0.17, 1.68, 5.6), 0.05, c2)
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 2.25, 5.95)); k.taper(Vector3.ZERO, Vector3(0.16, 1.8, 0.8), Vector2(0.7, 0.6), col, false); k.xf = Transform3D.IDENTITY
			k.box(Vector3(0, 1.8, 5.3), Vector3(2.4, 0.06, 0.55), c2, false)
			_bar(k, Vector3(0, 0.75, -3.0), Vector3(0, 0.28, -3.0), 0.08, steel); _wheel(k, Vector3(0, 0.2, -3.0), 0.2, 0.18)
			for i in 6: _seat(k, d.seats[i], Color("d8c9a6") if i > 1 else Color("4a3b30"), true)
	var hub: Vector3 = d.rotor
	k.cyl(Vector3(0, hub.y - 0.32, hub.z), 0.12, 0.75, dark, Vector3.UP, 10)
	var r := Kit.new()
	r.cyl(Vector3.ZERO, 0.24, 0.16, steel, Vector3.UP, 12)
	for i in d.blades:
		r.xf = Transform3D(Basis(Vector3.UP, i * TAU / d.blades), Vector3.ZERO)
		r.box(Vector3(0, 0, -0.5), Vector3(0.12, 0.08, 0.9), steel, false)
		r.hexa([Vector3(-0.2, 0.0, -d.R), Vector3(0.24, -0.03, -d.R), Vector3(0.24, -0.02, -0.8), Vector3(-0.2, 0.02, -0.8), Vector3(-0.2, 0.05, -d.R), Vector3(0.24, 0.0, -d.R), Vector3(0.24, 0.02, -0.8), Vector3(-0.2, 0.07, -0.8)], dark, false)
		r.box(Vector3(0.02, 0.012, -d.R + 0.2), Vector3(0.45, 0.07, 0.3), Color("d8b23a"), false)
	out["rotor"] = [r.mesh(), hub]
	var tr := Kit.new()
	tr.cyl(Vector3.ZERO, 0.1, 0.2, steel, Vector3.RIGHT, 8)
	for i in 4: tr.xf = Transform3D(Basis(Vector3.RIGHT, i * TAU / 4), Vector3.ZERO); tr.box(Vector3(0, d.tr / 2, 0), Vector3(0.03, d.tr, 0.17), dark, false); tr.box(Vector3(0, d.tr - 0.08, 0), Vector3(0.032, 0.12, 0.172), Color("c0392b"), false)
	out["tail"] = [tr.mesh(), d.tail]
	out["canopy"] = [cn.mesh(), Vector3.ZERO]
	out["hull"] = [k.mesh(), Vector3.ZERO]
	return out
