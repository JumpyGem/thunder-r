class_name Kit
extends RefCounted
## Collects coloured boxes/prisms into one mesh plus collision, and records furniture footprints so
## interiors can be checked for mistakes.

var V := PackedVector3Array()
var N := PackedVector3Array()
var C := PackedColorArray()
var I := PackedInt32Array()
var glass_v := PackedVector3Array()
var solid := PackedVector3Array()
var indoor: Kit               # when set, furniture is drawn into this separate mesh so it can be hidden from far away
var xf := Transform3D.IDENTITY
var fit: Kit                  # what is fixed to the outside of a base building, drawn near by only
var furn_log: Array = []      # {kind, rect, y0, y1}
var walls: Array = []         # Rect2 of solid wall pieces that reach the floor
var tall_windows: Array = []  # {rect, sill}
var doors: Array = []         # {pos, yaw, w}
var points: Array = []        # {kind, pos}
var lights: Array = []
var plants: Array = []        # places of real trees
var signs: Array = []         # {t, pos, s, c}: words on the front
var size := Vector2.ZERO
var ceiling := 3.0
static var mat: ShaderMaterial
static var gmat: StandardMaterial3D

static func material() -> ShaderMaterial:
	if mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial; void fragment(){ ALBEDO = pow(COLOR.rgb, vec3(1.5)); ROUGHNESS = 0.85; SPECULAR = 0.25; if (COLOR.a < 0.9) EMISSION = ALBEDO * 1.4; }"
		mat = ShaderMaterial.new()
		mat.shader = sh
		gmat = StandardMaterial3D.new()
		gmat.albedo_color = Color(0.6, 0.78, 0.85, 0.28)
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		gmat.roughness = 0.1
	return mat

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, sol := false) -> void:
	a = xf * a; b = xf * b; c = xf * c; d = xf * d
	var n := (c - a).cross(b - a).normalized()
	if n == Vector3.ZERO: n = (d - a).cross(c - a).normalized()
	var i := V.size()
	V.append_array([a, b, c, d]); N.append_array([n, n, n, n]); C.append_array([col, col, col, col])
	I.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	if sol: solid.append_array([a, b, c, a, c, d])

## Eight corners: bottom ring then top ring, each clockwise seen from above.
func hexa(p: Array, col: Color, sol := true) -> void:
	quad(p[4], p[5], p[6], p[7], col, sol)
	quad(p[3], p[2], p[1], p[0], col, sol)
	for i in 4:
		var j := (i + 1) % 4
		quad(p[i], p[j], p[j + 4], p[i + 4], col, sol)

func box(c: Vector3, s: Vector3, col: Color, sol := true) -> void:
	taper(c, s, Vector2.ONE, col, sol)

func taper(c: Vector3, s: Vector3, top: Vector2, col: Color, sol := true, shift := 0.0) -> void:
	var h := s * 0.5
	var a := h.x * top.x
	var b := h.z * top.y
	hexa([c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z),
		c + Vector3(-a, h.y, -b + shift), c + Vector3(a, h.y, -b + shift), c + Vector3(a, h.y, b + shift), c + Vector3(-a, h.y, b + shift)], col, sol)

func cyl(c: Vector3, r: float, h: float, col: Color, axis := Vector3.UP, n := 8, r2 := -1.0, sol := false) -> void:
	if r2 < 0: r2 = r
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	var w := axis.cross(u).normalized()
	var lo := c - axis * h * 0.5
	var hi := c + axis * h * 0.5
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := u * cos(a0) + w * sin(a0)
		var d1 := u * cos(a1) + w * sin(a1)
		quad(lo + d1 * r, lo + d0 * r, hi + d0 * r2, hi + d1 * r2, col, sol)
		quad(hi, hi + d1 * r2, hi + d0 * r2, hi, col, sol)
		quad(lo, lo + d0 * r, lo + d1 * r, lo, col, sol)

func mesh() -> ArrayMesh:
	material()
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_INDEX] = I
	if V.size() > 0: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, mat)
	if glass_v.size() > 0:
		var g := []
		g.resize(Mesh.ARRAY_MAX)
		g[Mesh.ARRAY_VERTEX] = glass_v
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g)
		m.surface_set_material(m.get_surface_count() - 1, gmat)
	return m

func shape() -> ConcavePolygonShape3D:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(solid)
	return s

# ---------------------------------------------------------------- building shell
const T := 0.2

## Wall along x (axis 0) or z (axis 1) at fixed other coordinate. openings: [at, width, y0, y1]
func wall(axis: int, a: float, b: float, at: float, h: float, col: Color, openings: Array = [], y := 0.0) -> void:
	openings.sort_custom(func(p, q): return p[0] < q[0])
	var cur := a
	for o in openings:
		var l: float = o[0] - o[1] / 2.0
		var r: float = o[0] + o[1] / 2.0
		_wseg(axis, cur, l, at, y, y + h, col)
		if o[2] > 0.01:
			_wseg(axis, l, r, at, y, y + o[2], col)
			_glass(axis, l, r, at, y + o[2], y + o[3])
			var trim := Color("e9e4d8")
			_wseg(axis, l, r, at, y + o[2] - 0.06, y + o[2], trim, T + 0.1, false)
			_wseg(axis, (l + r) / 2 - 0.03, (l + r) / 2 + 0.03, at, y + o[2], y + o[3], trim, 0.06, false)
			tall_windows.append({"rect": _wrect(axis, l, r, at), "sill": o[2]})
		elif o.size() > 4:
			doors.append({"pos": (Vector3(l, y, at) if axis == 0 else Vector3(at, y, l)), "axis": axis, "w": o[1], "h": o[3]})
		_wseg(axis, l, r, at, y + o[3], y + h, col)
		cur = r
	_wseg(axis, cur, b, at, y, y + h, col)

## Marks the side of the last box that faces out: plaster cracks and stains there, and stays clean indoors.
func weather(out := Vector3.ZERO) -> void:
	for i in range(C.size() - 24, C.size()):
		if out == Vector3.ZERO and absf(N[i].y) < 0.5 or N[i].dot(out) > 0.9: C[i].a = 0.96

func _wrect(axis: int, l: float, r: float, at: float) -> Rect2:
	return Rect2(l, at - T / 2, r - l, T) if axis == 0 else Rect2(at - T / 2, l, T, r - l)

func _wseg(axis: int, l: float, r: float, at: float, y0: float, y1: float, col: Color, t := T, sol := true) -> void:
	if r - l < 0.01 or y1 - y0 < 0.01: return
	var c := Vector3((l + r) / 2, (y0 + y1) / 2, at)
	var s := Vector3(r - l, y1 - y0, t)
	if axis == 1:
		c = Vector3(at, c.y, (l + r) / 2); s = Vector3(t, s.y, r - l)
	box(c, s, col, sol)
	if sol and absf(absf(at) - (size.y if axis == 0 else size.x) / 2.0) < 0.02: weather((xf.basis * (Vector3(0, 0, signf(at)) if axis == 0 else Vector3(signf(at), 0, 0))))
	if sol and y0 < 0.01: walls.append(_wrect(axis, l, r, at))

func _glass(axis: int, l: float, r: float, at: float, y0: float, y1: float) -> void:
	var p := [Vector3(l, y0, at), Vector3(r, y0, at), Vector3(r, y1, at), Vector3(l, y1, at)]
	if axis == 1: p = p.map(func(q): return Vector3(q.z, q.y, q.x))
	p = p.map(func(q): return xf * q)
	glass_v.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
	solid.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])

func gable(w: float, d: float, y: float, rise: float, col: Color, gcol: Color, over := 0.5) -> void:
	var x := w / 2 + over
	var z := d / 2 + over
	var t := 0.18
	var low := y - rise * over / (d / 2)
	for s in [-1.0, 1.0]:
		var e := [Vector3(-x, low, s * z), Vector3(x, low, s * z), Vector3(x, y + rise, 0), Vector3(-x, y + rise, 0)]
		var up := Vector3(0, t, 0)
		if s > 0: e = [e[1], e[0], e[3], e[2]]
		quad(e[0] + up, e[3] + up, e[2] + up, e[1] + up, col, true)
		quad(e[0], e[1], e[2], e[3], col.darkened(0.3), true)
		quad(e[0], e[0] + up, e[1] + up, e[1], col.darkened(0.2))
		var gx: float = s * (w / 2)
		var tri := [Vector3(gx, y, -d / 2), Vector3(gx, y, d / 2), Vector3(gx, y + rise, 0)]
		quad(tri[0], tri[2], tri[1], tri[0], gcol, true)
		quad(tri[0], tri[1], tri[2], tri[0], gcol)

func point(kind: String, x: float, z: float, y := 1.0) -> void:
	points.append({"kind": kind, "pos": Vector3(x, y, z)})

func lamp(x: float, z: float, h: float) -> void:
	lights.append(Vector3(x, h - 0.35, z))
	box(Vector3(x, h - 0.05, z), Vector3(0.9, 0.08, 0.25), Color("fff6dc80"), false)

# ---------------------------------------------------------------- furniture
## footprint width, depth, height. Back of the item is -z, front is +z.
const F := {
	"bed": [1.1, 2.1, 0.6], "bigbed": [1.8, 2.2, 0.6], "sofa": [2.1, 0.9, 0.85], "armchair": [0.9, 0.9, 0.85], "table": [1.6, 0.9, 0.76],
	"chair": [0.48, 0.5, 0.9], "longtable": [3.2, 0.9, 0.76], "bench": [3.2, 0.4, 0.45], "counter": [1.8, 0.65, 0.92], "sink": [1.0, 0.65, 0.92],
	"stove": [0.8, 0.65, 0.92], "fridge": [0.8, 0.7, 1.85], "wardrobe": [1.2, 0.6, 2.0], "locker": [0.9, 0.5, 1.9], "shelf": [1.4, 0.35, 1.9],
	"desk": [1.4, 0.7, 0.75], "pcdesk": [1.4, 0.7, 1.2], "toilet": [0.5, 0.75, 0.8], "shower": [1.0, 1.0, 2.1], "basin": [0.6, 0.45, 0.88],
	"tv": [1.5, 0.4, 1.2], "coffee": [1.1, 0.6, 0.42], "nightstand": [0.45, 0.4, 0.5], "gunrack": [2.0, 0.45, 1.9], "crate": [1.0, 1.0, 1.0],
	"shopshelf": [2.4, 0.8, 1.7], "till": [1.6, 0.7, 1.05], "hospbed": [1.0, 2.1, 0.8], "monitor": [0.5, 0.45, 1.4], "cabinet": [0.9, 0.45, 1.3],
	"wallscreen": [4.0, 0.25, 2.3], "maptable": [2.6, 1.6, 0.95], "plant": [0.5, 0.5, 1.2], "workbench": [2.4, 0.8, 1.0], "toolchest": [0.9, 0.5, 1.1],
	"piano": [1.5, 0.7, 1.15], "bookcase": [1.6, 0.35, 2.1], "displaycase": [1.8, 0.6, 1.0], "launch": [2.2, 0.9, 1.2], "bunk": [1.05, 2.1, 1.75],
}
## Items people walk up to must keep this much free floor in front.
const FRONT := {"stove": 0.6, "sink": 0.6, "fridge": 0.6, "wardrobe": 0.6, "locker": 0.5, "toilet": 0.5, "shower": 0.4, "basin": 0.5, "gunrack": 0.7,
	"shopshelf": 0.7, "cabinet": 0.5, "workbench": 0.7, "bookcase": 0.5, "shelf": 0.5}

func put(kind: String, x: float, z: float, deg := 0) -> void:
	var f: Array = F[kind]
	var side := absi(deg) % 180 == 90
	var fw: float = f[1] if side else f[0]
	var fd: float = f[0] if side else f[1]
	furn_log.append({"kind": kind, "rect": Rect2(x - fw / 2, z - fd / 2, fw, fd), "h": f[2], "deg": deg, "x": x, "z": z})
	var keep := xf
	xf = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), Vector3(x, 0, z))
	if indoor:
		var sv := V; var sn := N; var sc := C; var si := I
		V = indoor.V; N = indoor.N; C = indoor.C; I = indoor.I
		_draw(kind, f[0], f[1], f[2])
		indoor.V = V; indoor.N = N; indoor.C = C; indoor.I = I
		V = sv; N = sn; C = sc; I = si
	else: _draw(kind, f[0], f[1], f[2])
	xf = keep

func _legs(w: float, d: float, h: float, c: Color, t := 0.07) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(Vector3(sx * (w / 2 - t), h / 2, sz * (d / 2 - t)), Vector3(t, h, t), c, false)

func _draw(k: String, w: float, d: float, h: float) -> void:
	var wood := Color("8a5f3c")
	var dark := Color("4c3626")
	var metal := Color("8d949a")
	var white := Color("eceae4")
	match k:
		"bed", "bigbed", "hospbed":
			var fr := metal if k != "bigbed" else dark
			var y := 0.34 if k != "hospbed" else 0.55
			box(Vector3(0, y - 0.08, 0), Vector3(w, 0.12, d), fr)
			_legs(w, d, y, fr)
			box(Vector3(0, y + 0.1, 0.02), Vector3(w - 0.08, 0.2, d - 0.1), white)
			box(Vector3(0, y + 0.15, 0.3), Vector3(w - 0.02, 0.16, d - 0.75), Color("46614a") if k == "bed" else (Color("7a2f3a") if k == "bigbed" else Color("9fc4c9")), false)
			box(Vector3(0, 0.45 if k != "hospbed" else 0.65, -d / 2 + 0.04), Vector3(w, 0.9 if k != "hospbed" else 0.6, 0.07), fr, false)
			for px in ([0.0] if w < 1.5 else [-0.42, 0.42]): box(Vector3(px, y + 0.25, -d / 2 + 0.32), Vector3(0.62, 0.12, 0.38), Color.WHITE, false)
		"bunk":
			for y in [0.35, 1.35]:
				box(Vector3(0, y, 0), Vector3(w, 0.1, d), metal)
				box(Vector3(0, y + 0.13, 0), Vector3(w - 0.08, 0.16, d - 0.08), white, false)
				box(Vector3(0, y + 0.17, 0.3), Vector3(w - 0.04, 0.12, d - 0.7), Color("46614a"), false)
				box(Vector3(0, y + 0.26, -d / 2 + 0.3), Vector3(0.6, 0.1, 0.34), Color.WHITE, false)
			_legs(w, d, h, metal)
		"sofa", "armchair":
			var c := Color("5b6e7d") if k == "sofa" else Color("9a6a3f")
			box(Vector3(0, 0.22, 0), Vector3(w, 0.28, d), c)
			box(Vector3(0, 0.6, -d / 2 + 0.12), Vector3(w, 0.5, 0.24), c)
			for s in [-1, 1]: box(Vector3(s * (w / 2 - 0.09), 0.45, 0.05), Vector3(0.18, 0.36, d - 0.1), c.darkened(0.12))
			var n := 2 if k == "sofa" else 1
			for i in n: box(Vector3((i - (n - 1) / 2.0) * (w - 0.4) / n, 0.42, 0.1), Vector3((w - 0.42) / n, 0.14, d - 0.34), c.lightened(0.12), false)
		"table", "longtable", "desk", "pcdesk":
			box(Vector3(0, 0.73, 0), Vector3(w, 0.06, d), wood)
			_legs(w, d, 0.7, dark, 0.08)
			if k == "desk" or k == "pcdesk": box(Vector3(w / 2 - 0.25, 0.42, 0), Vector3(0.4, 0.55, d - 0.1), wood.darkened(0.15))
			if k == "pcdesk":
				box(Vector3(-0.1, 1.05, -0.18), Vector3(0.62, 0.36, 0.04), Color("15181b"), false)
				box(Vector3(-0.1, 1.05, -0.157), Vector3(0.57, 0.31, 0.01), Color("4f9fd0"), false)
				box(Vector3(-0.1, 0.81, -0.18), Vector3(0.08, 0.14, 0.05), Color("15181b"), false)
				box(Vector3(-0.1, 0.775, 0.12), Vector3(0.45, 0.025, 0.15), Color("2a2e32"), false)
				box(Vector3(0.24, 0.775, 0.12), Vector3(0.07, 0.03, 0.11), Color("2a2e32"), false)
			if k == "table": box(Vector3(0, 0.8, 0), Vector3(0.28, 0.08, 0.28), Color("c8643c"), false)
			if k == "longtable":
				for i in 4: box(Vector3(-1.2 + i * 0.8, 0.77, 0.2 if i % 2 else -0.2), Vector3(0.32, 0.03, 0.24), Color("b9bdb8"), false)
		"chair":
			box(Vector3(0, 0.45, 0), Vector3(w, 0.05, d), wood, false)
			_legs(w, d, 0.44, dark, 0.05)
			box(Vector3(0, 0.7, -d / 2 + 0.03), Vector3(w, 0.42, 0.04), wood, false)
		"bench":
			box(Vector3(0, 0.43, 0), Vector3(w, 0.06, d), wood)
			for s in [-1, 1]: box(Vector3(s * (w / 2 - 0.3), 0.2, 0), Vector3(0.08, 0.4, d - 0.05), dark, false)
		"counter", "sink", "stove", "till", "displaycase":
			var c := Color("d9d3c4") if k != "stove" else Color("c9ccce")
			box(Vector3(0, h / 2 - 0.03, 0), Vector3(w, h - 0.06, d - 0.05), c if k != "till" else wood)
			box(Vector3(0, h - 0.03, 0), Vector3(w, 0.06, d), Color("5a5651"))
			if k == "counter": 
				for i in 3: box(Vector3(-w / 3 + i * w / 3, 0.62, d / 2 - 0.015), Vector3(0.14, 0.03, 0.03), metal, false)
			if k == "sink":
				box(Vector3(0, h + 0.001, 0.03), Vector3(0.55, 0.012, 0.38), metal, false)
				box(Vector3(0, h + 0.13, -0.22), Vector3(0.04, 0.26, 0.04), metal, false)
				box(Vector3(0, h + 0.25, -0.13), Vector3(0.04, 0.04, 0.2), metal, false)
			if k == "stove":
				for q in [Vector2(-.2, -.14), Vector2(.2, -.14), Vector2(-.2, .14), Vector2(.2, .14)]: cyl(Vector3(q.x, h + 0.01, q.y), 0.1, 0.025, Color("1b1b1b"))
				box(Vector3(0, 0.45, d / 2 - 0.015), Vector3(0.6, 0.42, 0.03), Color("22262a"), false)
			if k == "till":
				box(Vector3(-0.35, h + 0.1, 0), Vector3(0.36, 0.2, 0.36), Color("2b2f33"), false)
				box(Vector3(-0.35, h + 0.3, -0.05), Vector3(0.32, 0.22, 0.04), Color("5cae7a"), false)
			if k == "displaycase":
				for i in 3: box(Vector3(-0.55 + i * 0.55, h + 0.03, 0), Vector3(0.24, 0.05, 0.12), Color("23272b"), false)
		"fridge":
			box(Vector3(0, h / 2, 0), Vector3(w, h, d), white)
			box(Vector3(0, 1.2, d / 2 + 0.002), Vector3(w - 0.04, 0.015, 0.01), Color("9a9a96"), false)
			for y in [0.95, 1.45]: box(Vector3(-w / 2 + 0.08, y, d / 2 + 0.02), Vector3(0.03, 0.3, 0.04), metal, false)
		"wardrobe", "locker", "cabinet":
			var c := wood if k == "wardrobe" else Color("6c7a72")
			box(Vector3(0, h / 2, 0), Vector3(w, h, d), c)
			box(Vector3(0, h / 2, d / 2 + 0.003), Vector3(0.02, h - 0.1, 0.01), c.darkened(0.5), false)
			for s in [-1, 1]: box(Vector3(s * 0.07, h * 0.52, d / 2 + 0.015), Vector3(0.025, 0.14, 0.03), Color("d0c9b5"), false)
		"shelf", "bookcase", "shopshelf", "gunrack":
			var c := wood if k != "shopshelf" else Color("c2c6c4")
			if k == "gunrack": c = Color("3b4246")
			box(Vector3(0, h / 2, -d / 2 + 0.03), Vector3(w, h, 0.05), c)
			for s in [-1, 1]: box(Vector3(s * (w / 2 - 0.03), h / 2, 0), Vector3(0.05, h, d), c)
			var rows := 4 if k != "gunrack" else 1
			for r in rows + 1: box(Vector3(0, 0.08 + r * (h - 0.12) / rows, 0), Vector3(w, 0.04, d), c)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(w * 100) + k.length()
			if k == "gunrack":
				for i in 6:
					var gx := -w / 2 + 0.22 + i * (w - 0.4) / 5
					box(Vector3(gx, 0.85, 0.02), Vector3(0.05, 0.75, 0.05), Color("1d2022"), false)
					box(Vector3(gx, 0.4, 0.04), Vector3(0.05, 0.3, 0.12), Color("5a4330") if i % 2 else Color("26292b"), false)
			else:
				for r in rows:
					var x0 := -w / 2 + 0.1
					var gap := (h - 0.12) / rows
					while x0 < w / 2 - 0.16:
						var bw := rng.randf_range(0.04, 0.08) if k == "bookcase" else rng.randf_range(0.1, 0.24)
						var bh := rng.randf_range(0.55, 0.85) * gap
						box(Vector3(x0 + bw / 2, 0.1 + r * gap + bh / 2, 0.02), Vector3(bw * 0.92, bh, d * 0.6), Color.from_hsv(rng.randf(), 0.45, 0.72), false)
						x0 += bw + (0.005 if k == "bookcase" else 0.05)
		"toilet":
			box(Vector3(0, 0.2, 0.1), Vector3(0.36, 0.4, 0.5), white)
			box(Vector3(0, 0.6, -d / 2 + 0.1), Vector3(0.46, 0.4, 0.19), white)
			box(Vector3(0, 0.42, 0.1), Vector3(0.42, 0.04, 0.54), Color.WHITE, false)
		"shower":
			box(Vector3(0, 0.05, 0), Vector3(w, 0.1, d), white)
			box(Vector3(-w / 2 + 0.02, h / 2, 0), Vector3(0.04, h, d), Color("bcd3d8"))
			box(Vector3(0, h / 2, -d / 2 + 0.02), Vector3(w, h, 0.04), Color("bcd3d8"))
			box(Vector3(0, 1.95, -0.3), Vector3(0.2, 0.04, 0.2), metal, false)
		"basin":
			box(Vector3(0, 0.4, -0.05), Vector3(0.18, 0.8, 0.18), white)
			box(Vector3(0, 0.84, 0), Vector3(w, 0.12, d), white)
			box(Vector3(0, 0.98, -0.16), Vector3(0.03, 0.16, 0.03), metal, false)
			box(Vector3(0, 1.55, -d / 2 + 0.015), Vector3(0.5, 0.65, 0.02), Color("b9d4dc"), false)
		"tv":
			box(Vector3(0, 0.25, 0), Vector3(w, 0.45, d), dark)
			box(Vector3(0, 0.86, 0), Vector3(1.25, 0.7, 0.05), Color("0f1113"), false)
			box(Vector3(0, 0.86, 0.028), Vector3(1.18, 0.63, 0.01), Color("2c4e66"), false)
			box(Vector3(0, 0.5, 0), Vector3(0.4, 0.05, 0.2), Color("0f1113"), false)
		"coffee":
			box(Vector3(0, 0.4, 0), Vector3(w, 0.05, d), wood)
			_legs(w, d, 0.38, dark, 0.05)
			box(Vector3(0.2, 0.44, 0), Vector3(0.26, 0.03, 0.2), Color("7e98a8"), false)
		"nightstand":
			box(Vector3(0, 0.25, 0), Vector3(w, h, d), wood)
			cyl(Vector3(0, 0.6, 0), 0.03, 0.2, dark)
			cyl(Vector3(0, 0.78, 0), 0.14, 0.18, Color("f3e3bb"), Vector3.UP, 8, 0.09)
		"crate":
			box(Vector3(0, 0.5, 0), Vector3(w, h, d), Color("6f6a45"))
			for y in [0.2, 0.8]: box(Vector3(0, y, 0), Vector3(w + 0.03, 0.09, d + 0.03), Color("56522f"), false)
		"monitor":
			box(Vector3(0, 0.05, 0), Vector3(0.4, 0.1, 0.4), metal, false)
			box(Vector3(0, 0.6, 0), Vector3(0.05, 1.1, 0.05), metal)
			box(Vector3(0, 1.2, 0.03), Vector3(0.45, 0.35, 0.1), Color("1a1d20"), false)
			box(Vector3(0, 1.2, 0.085), Vector3(0.4, 0.28, 0.01), Color("3fae72"), false)
		"wallscreen":
			box(Vector3(0, 0.45, 0), Vector3(w, 0.9, d), Color("2c3236"))
			box(Vector3(0, 1.6, -0.05), Vector3(w, 1.35, 0.08), Color("111416"), false)
			for i in 3: box(Vector3(-1.3 + i * 1.3, 1.6, 0.0), Vector3(1.2, 1.2, 0.02), [Color("28536b"), Color("2f6b45"), Color("6b4a28")][i], false)
		"maptable":
			box(Vector3(0, 0.45, 0), Vector3(w - 0.4, 0.88, d - 0.4), Color("3a4247"))
			box(Vector3(0, 0.92, 0), Vector3(w, 0.07, d), Color("272c30"))
			box(Vector3(0, 0.96, 0), Vector3(w - 0.2, 0.012, d - 0.2), Color("6f8f5c"), false)
			for q in [Vector3(-.6, 0.99, .2), Vector3(.3, 0.99, -.3), Vector3(.8, 0.99, .3)]: box(q, Vector3(0.08, 0.06, 0.08), Color("d9a520"), false)
		"plant":
			cyl(Vector3(0, 0.18, 0), 0.16, 0.36, Color("a65f3e"), Vector3.UP, 7, 0.21)
			for i in 5: 
				var a := TAU * i / 5
				taper(Vector3(cos(a) * 0.1, 0.72, sin(a) * 0.1), Vector3(0.2, 0.75, 0.2), Vector2(0.15, 0.15), Color("3f7a44").lightened(i * 0.03), false)
		"workbench", "launch":
			box(Vector3(0, 0.85, 0), Vector3(w, 0.1, d), wood if k == "workbench" else Color("3a4247"))
			for s in [-1, 1]: box(Vector3(s * (w / 2 - 0.1), 0.4, 0), Vector3(0.12, 0.8, d - 0.1), metal)
			if k == "workbench":
				box(Vector3(-0.6, 0.98, 0), Vector3(0.3, 0.16, 0.2), Color("b03a2e"), false)
				box(Vector3(0.3, 0.93, 0.05), Vector3(0.5, 0.05, 0.08), metal, false)
			else:
				hexa([Vector3(-w / 2, .9, -.35), Vector3(w / 2, .9, -.35), Vector3(w / 2, .9, .3), Vector3(-w / 2, .9, .3), Vector3(-w / 2, 1.2, -.35), Vector3(w / 2, 1.2, -.35), Vector3(w / 2, .95, .3), Vector3(-w / 2, .95, .3)], Color("4b555b"), false)
				for i in 7: box(Vector3(-0.8 + i * 0.27, 1.13, -0.08), Vector3(0.09, 0.05, 0.09), Color("c0392b") if i == 3 else Color("5cae7a"), false)
		"toolchest":
			box(Vector3(0, h / 2, 0), Vector3(w, h, d), Color("a93226"))
			for i in 5: box(Vector3(0, 0.2 + i * 0.19, d / 2 + 0.01), Vector3(w - 0.12, 0.02, 0.02), metal, false)
		"piano":
			box(Vector3(0, 0.55, -0.12), Vector3(w, 1.1, 0.42), Color("1b1512"))
			box(Vector3(0, 0.72, 0.2), Vector3(w, 0.08, 0.3), Color("1b1512"))
			box(Vector3(0, 0.765, 0.24), Vector3(w - 0.12, 0.02, 0.18), Color.WHITE, false)

# ---------------------------------------------------------------- checking
## Returns a list of human-readable problems with this interior.
func check() -> Array:
	var bad := []
	var inside := Rect2(-size / 2, size).grow(-T / 2 + 0.011)
	for i in furn_log.size():
		var f: Dictionary = furn_log[i]
		var r: Rect2 = f.rect
		if not inside.encloses(r): bad.append("%s at %.1f,%.1f sticks out of the building" % [f.kind, f.x, f.z])
		for w in walls:
			if r.grow(-0.012).intersects(w): bad.append("%s at %.1f,%.1f is inside a wall" % [f.kind, f.x, f.z]); break
		for j in range(i + 1, furn_log.size()):
			var g: Dictionary = furn_log[j]
			if r.grow(-0.01).intersects(g.rect.grow(-0.01)): bad.append("%s and %s overlap at %.1f,%.1f" % [f.kind, g.kind, f.x, f.z])
		if f.h > 1.45:
			for win in tall_windows:
				if win.sill < f.h - 0.3 and win.rect.grow(0.12).intersects(r): bad.append("%s blocks a window at %.1f,%.1f" % [f.kind, f.x, f.z])
		for d in doors:
			var c: Vector3 = d.pos + (Vector3(d.w / 2, 0, 0) if d.axis == 0 else Vector3(0, 0, d.w / 2))
			if r.intersects(Rect2(c.x - 0.45, c.z - 0.45, 0.9, 0.9)): bad.append("%s blocks a doorway at %.1f,%.1f" % [f.kind, f.x, f.z])
		if FRONT.has(f.kind):
			var dir := Vector2(sin(deg_to_rad(f.deg)), cos(deg_to_rad(f.deg)))
			var need: float = FRONT[f.kind]
			var ctr: Vector2 = Vector2(f.x, f.z) + dir * (F[f.kind][1] / 2 + need / 2)
			var fr := Rect2(ctr - Vector2(need, need) / 2, Vector2(need, need)).grow(-0.03)
			for w in walls:
				if fr.intersects(w): bad.append("%s at %.1f,%.1f faces a wall" % [f.kind, f.x, f.z]); break
			for g in furn_log:
				if g != f and g.kind != "chair" and fr.intersects(g.rect): bad.append("%s at %.1f,%.1f is blocked by %s" % [f.kind, f.x, f.z, g.kind]); break
	bad.append_array(_reach())
	return bad

## Flood fill from the front door to make sure a person can walk to every usable point.
func _reach() -> Array:
	if doors.is_empty(): return []
	var q := 0.1
	var o := -size / 2 - Vector2(1, 1)
	var nx := int((size.x + 2) / q)
	var nz := int((size.y + 2) / q)
	var grid := PackedByteArray()
	grid.resize(nx * nz)
	var blocks: Array = walls.duplicate()
	for f in furn_log: if f.kind != "chair": blocks.append(f.rect)
	for b in blocks:
		var r: Rect2 = b.grow(0.24)
		for z in range(maxi(0, int((r.position.y - o.y) / q)), mini(nz, int((r.end.y - o.y) / q) + 1)):
			for x in range(maxi(0, int((r.position.x - o.x) / q)), mini(nx, int((r.end.x - o.x) / q) + 1)): grid[z * nx + x] = 1
	var d: Dictionary = doors[0]
	var s := Vector2(d.pos.x + (d.w / 2 if d.axis == 0 else 0.0), d.pos.z + (d.w / 2 if d.axis == 1 else 0.0))
	var si := Vector2i((s - o) / q)
	var stack := [si]
	while stack.size() > 0:
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= nx or p.y >= nz or grid[p.y * nx + p.x] != 0: continue
		grid[p.y * nx + p.x] = 2
		stack.append_array([p + Vector2i(1, 0), p + Vector2i(-1, 0), p + Vector2i(0, 1), p + Vector2i(0, -1)])
	var bad := []
	for pt in points:
		var ok := false
		var c := Vector2i((Vector2(pt.pos.x, pt.pos.z) - o) / q)
		for dz in range(-11, 12):
			for dx in range(-11, 12):
				var p := c + Vector2i(dx, dz)
				if p.x >= 0 and p.y >= 0 and p.x < nx and p.y < nz and grid[p.y * nx + p.x] == 2: ok = true
		if not ok: bad.append("cannot walk to %s at %.1f,%.1f" % [pt.kind, pt.pos.x, pt.pos.z])
	return bad
