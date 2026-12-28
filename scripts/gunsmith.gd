class_name Gunsmith
extends RefCounted
## Detailed weapon models in real-world sizes (metres). Barrel points to -Z, up is +Y.
## Built from side outlines with bevelled, worn edges plus turned (round) parts.

## Height of the sight line and how far the gun sits from the eye when aiming.
const SIGHT := {"M4A1": [0.0665, -0.2], "AK-47": [0.0435, -0.24], "MP5": [0.0665, -0.22], "M249": [0.1, -0.24], "M24": [0.078, -0.2], "M9": [0.0235, -0.42], "Glock 17": [0.0235, -0.42], "Sword": [0.0, -0.5],
	"SCAR-H": [0.0985, -0.23], "P90": [0.123, -0.2], "M1014": [0.061, -0.24], "M82": [0.0945, -0.2], "Desert Eagle": [0.0535, -0.44]}
const HIP := {"M4A1": Vector3(0.115, -0.155, -0.33), "AK-47": Vector3(0.115, -0.145, -0.34), "MP5": Vector3(0.115, -0.15, -0.34), "M249": Vector3(0.135, -0.185, -0.36), "M24": Vector3(0.12, -0.165, -0.36), "M9": Vector3(0.11, -0.125, -0.4), "Glock 17": Vector3(0.11, -0.125, -0.4), "Sword": Vector3(0.26, -0.28, -0.5),
	"SCAR-H": Vector3(0.115, -0.155, -0.33), "P90": Vector3(0.12, -0.165, -0.34), "M1014": Vector3(0.12, -0.15, -0.34), "M82": Vector3(0.145, -0.185, -0.33), "Desert Eagle": Vector3(0.11, -0.13, -0.42)}
## Where the bullet leaves: z and height.
const MUZ := {"M4A1": [-0.56, 0.0], "AK-47": [-0.483, 0.0], "MP5": [-0.32, 0.0], "M249": [-0.605, 0.034], "M24": [-0.726, 0.0], "M9": [-0.147, 0.003], "Glock 17": [-0.147, 0.003],
	"SCAR-H": [-0.548, 0.03], "P90": [-0.245, 0.03], "M1014": [-0.53, 0.0], "M82": [-0.815, 0.026], "Desert Eagle": [-0.166, 0.024]}
const LOUD := ["M1014", "M82", "Desert Eagle", "Sword"]   # nothing fits on the end of these
const TRAVEL := {"M9": 0.036, "Glock 17": 0.036, "Desert Eagle": 0.042, "AK-47": 0.055, "SCAR-H": 0.05, "P90": 0.03, "M1014": 0.07, "M82": 0.07, "M24": 0.075}
const FINISHES := {"Standard": 0, "Midnight and gold": 1500, "Solid gold": 5000, "Chrome": 1200, "Crimson": 900, "Desert": 600, "Arctic": 600, "Woodland camo": 800}

static var cache := {}
static var mats := {}
var S := {}                      # material -> [verts, normals, colours, uvs]
var xf := Transform3D.IDENTITY
var tint := Color.WHITE
var log: Array = []              # every part, for the "is anything floating?" check
var keep_log := false
var cur := "body"                # which moving piece is being built: "body", "mag" or "left" (the free hand)
var hq := false                  # rounded edges, for the gun in your own hands
var fin := ""                    # paint
var only := ""                   # build just this piece, or everything when empty
## Where the free hand takes hold of the magazine.
const MAG := {"M4A1": Vector3(0, -0.17, -0.09), "AK-47": Vector3(0, -0.16, -0.1), "MP5": Vector3(0, -0.16, -0.09), "M249": Vector3(-0.014, -0.15, -0.065), "M24": Vector3(0.0, 0.03, -0.02), "M9": Vector3(0, -0.13, 0.066), "Glock 17": Vector3(0, -0.13, 0.066),
	"SCAR-H": Vector3(0, -0.16, -0.074), "P90": Vector3(-0.03, 0.07, 0.15), "M1014": Vector3(0, -0.03, -0.01), "M82": Vector3(0, -0.11, -0.056), "Desert Eagle": Vector3(0, -0.135, 0.062)}

static func _noise(freq: float, normal: bool, ramp: Gradient = null, bump := 6.0) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.frequency = freq
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	t.noise = n; t.width = 256; t.height = 256; t.seamless = true
	t.as_normal_map = normal; t.bump_strength = bump
	t.generate_mipmaps = true
	if ramp: t.color_ramp = ramp
	return t

static func mat(k: String) -> StandardMaterial3D:
	if mats.has(k): return mats[k]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.uv1_triplanar = true
	match k:
		"metal": # hard-anodised or parkerised gunmetal
			m.metallic = 0.45; m.roughness = 0.42; m.metallic_specular = 0.5
			m.normal_enabled = true; m.normal_texture = _noise(0.25, true, null, 2.0); m.normal_scale = 0.12; m.uv1_scale = Vector3.ONE * 14
		"steel": # bare or polished steel
			m.metallic = 0.85; m.roughness = 0.27
		"poly": # moulded polymer with a fine grain
			m.metallic = 0.0; m.roughness = 0.72; m.metallic_specular = 0.35
			m.normal_enabled = true; m.normal_texture = _noise(0.35, true, null, 5.0); m.normal_scale = 0.35; m.uv1_scale = Vector3.ONE * 22
		"grip": # stippled grip panels
			m.metallic = 0.0; m.roughness = 0.88; m.metallic_specular = 0.25
			m.normal_enabled = true; m.normal_texture = _noise(0.3, true, null, 16.0); m.normal_scale = 1.0; m.uv1_scale = Vector3.ONE * 38
		"wood": # oiled wood with grain running along the gun
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.35, 0.5, 0.62, 1.0])
			g.colors = PackedColorArray([Color("3a1f10"), Color("65391d"), Color("4a2815"), Color("744524"), Color("573019")])
			m.albedo_texture = _noise(0.035, false, g); m.uv1_scale = Vector3(34, 34, 3.2)
			m.roughness = 0.42; m.metallic_specular = 0.45
		"cloth": # woven sleeve with camouflage patches
			var cg := Gradient.new()
			cg.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			cg.offsets = PackedFloat32Array([0.0, 0.42, 0.58]); cg.colors = PackedColorArray([Color(0.62, 0.62, 0.6), Color(0.86, 0.86, 0.84), Color(1, 1, 1)])
			m.albedo_texture = _noise(0.03, false, cg); m.uv1_scale = Vector3.ONE * 6; m.roughness = 0.95; m.metallic_specular = 0.15
		"skin": m.roughness = 0.65; m.metallic_specular = 0.3
		"brass": m.metallic = 0.8; m.roughness = 0.3
		"glass": m.metallic = 0.2; m.roughness = 0.04; m.metallic_specular = 0.9; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"gold": m.metallic = 0.42; m.roughness = 0.26; m.metallic_specular = 0.8
		"smoke": m.metallic = 0.1; m.roughness = 0.12; m.metallic_specular = 0.7; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"camo":
			var wg := Gradient.new(); wg.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			wg.offsets = PackedFloat32Array([0.0, 0.36, 0.5, 0.64]); wg.colors = PackedColorArray([Color("23271c"), Color("4c5a32"), Color("7a6a45"), Color("35432a")])
			m.albedo_texture = _noise(0.022, false, wg); m.uv1_scale = Vector3.ONE * 5; m.roughness = 0.6; m.metallic_specular = 0.35
		"glow": m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats[k] = m
	return m

# ------------------------------------------------------------ building blocks
func _face(m: String, p: Array, hint: Vector3, col: Color, ns: Array = []) -> void:
	if only != "" and only != cur: return
	if not S.has(m): S[m] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length_squared() < 1e-16 and p.size() > 3: n = (p[3] - p[0]).cross(p[2] - p[0])
	if n.length_squared() < 1e-16: return
	n = n.normalized()
	var ix := range(p.size())
	if n.dot(hint) < 0: n = -n; ix.reverse()
	for t in range(1, ix.size() - 1):
		for i in [ix[0], ix[t], ix[t + 1]]:
			S[m][0].append(xf * p[i]); S[m][1].append((xf.basis * (ns[i] if ns.size() > 0 else n)).normalized()); S[m][2].append(col * tint); S[m][3].append(Vector2(p[i].z, p[i].y))

## Paint: which material and colour a part really gets.
func _paint(m: String, c: Color) -> Array:
	if fin == "" or fin == "Standard" or not m in ["metal", "steel", "poly", "grip", "wood"] or c.v < 0.06: return [m, c]
	var k := clampf(c.v / 0.24, 0.72, 1.3)
	var hard := m in ["metal", "steel"]
	match fin:
		"Midnight and gold": return ["gold", Color("d8a93c")] if m == "steel" and not c.is_equal_approx(Color("b4b8bb")) else (["metal", Color(0.075, 0.077, 0.085) * k] if hard else ["poly" if m == "wood" else m, Color(0.085, 0.087, 0.096) * k])
		"Solid gold": return ["gold", Color("f0b93c") * clampf(k, 0.8, 1.05)] if hard else ["poly" if m == "wood" else m, Color(0.07, 0.065, 0.06) * k]
		"Chrome": return ["steel", Color("c4c9cd") * clampf(k, 0.7, 1.05)] if hard else ["poly" if m == "wood" else m, Color(0.09, 0.092, 0.1) * k]
		"Crimson": return ["metal", Color("a01d23") * k] if m == "metal" else (["steel", c] if m == "steel" else ["poly" if m == "wood" else m, Color(0.1, 0.1, 0.108) * k])
		"Desert": return ["metal" if hard else "poly", (Color("a08a60") if hard else Color("8d7750")) * clampf(k, 0.7, 1.1)] if m != "grip" else [m, Color("6b5a3d")]
		"Arctic": return ["metal" if hard else "poly", (Color("e3e8ea") if k > 0.95 else Color("a9b4bb"))] if m != "grip" else [m, Color("5d676e")]
		"Woodland camo": return ["camo", Color(1, 1, 1) * clampf(k, 0.85, 1.1)] if m != "grip" and m != "steel" else [m, c]
	return [m, c]

## Rounded version of pr for guns seen close up: soft corners and edges with smooth shading.
func _soft(m: String, P: PackedVector2Array, w: float, col: Color, x: float, bev: float, sg: float) -> bool:
	var n := P.size()
	var rad: float = {"poly": 0.007, "grip": 0.008, "wood": 0.01}.get(m, 0.0022)
	var R := PackedVector2Array()
	for i in n:
		var a := P[(i + n - 1) % n]; var b := P[i]; var c := P[(i + 1) % n]
		var u := (a - b).normalized(); var v := (c - b).normalized()
		var turn := PI - absf(u.angle_to(v))
		if turn < 0.12: R.append(b); continue
		var cut := minf(rad * tan(turn / 2.0) + 0.0005, minf(a.distance_to(b), c.distance_to(b)) * 0.38)
		var q := 4 if turn > 0.9 else 3
		for t in q: var f := float(t) / (q - 1); R.append((b + u * cut).lerp(b, f).lerp(b.lerp(b + v * cut, f), f))
	n = R.size()
	var N := PackedVector2Array() # outward direction at each point
	for i in n:
		var a := (R[i] - R[(i + n - 1) % n]).normalized().orthogonal() * sg; var b := (R[(i + 1) % n] - R[i]).normalized().orthogonal() * sg
		N.append((a + b).normalized())
	var rings := []
	for st in 3:
		var an := PI / 2 * st / 2.0
		var Q := PackedVector2Array()
		for i in n: Q.append(R[i] - N[i] * bev * (1.0 - cos(an)))
		if st > 0:
			for i in n: if (Q[(i + 1) % n] - Q[i]).dot(R[(i + 1) % n] - R[i]) <= 0: return false
		rings.append([Q, w / 2 - bev * (1.0 - sin(an)), an])
	var big := PackedVector2Array()
	for v in rings[2][0]: big.append(v * 1000.0)
	var tr := Geometry2D.triangulate_polygon(big)
	if tr.is_empty(): return false
	var wear := col.lightened(0.13) if m in ["metal", "steel"] else col.lightened(0.04)
	var L: PackedVector2Array = rings[2][0]
	for i in n: # around the outside
		var j := (i + 1) % n
		var en := (R[j] - R[i]).normalized().orthogonal() * sg
		var ni := N[i] if N[i].dot(en) > 0.8 else en; var nj := N[j] if N[j].dot(en) > 0.8 else en
		var h: float = rings[0][1]
		var a3 := Vector3(0, ni.y, ni.x); var b3 := Vector3(0, nj.y, nj.x)
		_face(m, [Vector3(x - h, R[i].y, R[i].x), Vector3(x - h, R[j].y, R[j].x), Vector3(x + h, R[j].y, R[j].x), Vector3(x + h, R[i].y, R[i].x)], a3 + b3, col, [a3, b3, b3, a3])
		for s in [-1.0, 1.0]:
			for st in 2:
				var A: Array = rings[st]; var B: Array = rings[st + 1]
				var na := Vector3(s * sin(A[2]), 0, 0); var nb := Vector3(s * sin(B[2]), 0, 0)
				var v := [na + a3 * cos(A[2]), na + b3 * cos(A[2]), nb + b3 * cos(B[2]), nb + a3 * cos(B[2])]
				_face(m, [Vector3(x + s * A[1], A[0][i].y, A[0][i].x), Vector3(x + s * A[1], A[0][j].y, A[0][j].x), Vector3(x + s * B[1], B[0][j].y, B[0][j].x), Vector3(x + s * B[1], B[0][i].y, B[0][i].x)], v[0] + v[2], wear if st == 0 else col, v)
	for s in [-1.0, 1.0]:
		for t in range(0, tr.size(), 3):
			_face(m, [Vector3(x + s * w / 2, L[tr[t]].y, L[tr[t]].x), Vector3(x + s * w / 2, L[tr[t + 1]].y, L[tr[t + 1]].x), Vector3(x + s * w / 2, L[tr[t + 2]].y, L[tr[t + 2]].x)], Vector3(s, 0, 0), col)
	return true

## Side outline (list of z, y pairs) pushed out to width w, with bevelled edges that show wear.
func pr(m: String, zy: Array, w: float, col: Color, x := 0.0, bev := 0.0016) -> void:
	var P := PackedVector2Array()
	for i in range(0, zy.size(), 2): P.append(Vector2(zy[i], zy[i + 1]))
	var n := P.size()
	if keep_log: log.append(["pr", P, x, w, xf, m])
	var ar := 0.0
	for i in n: ar += P[i].cross(P[(i + 1) % n])
	var sg := 1.0 if ar > 0 else -1.0
	if only != "" and only != cur: return
	var pt := _paint(m, col); m = pt[0]; col = pt[1]
	bev = minf(bev, w * 0.35)
	if hq and absf(ar) > 0.00025 and _soft(m, P, w, col, x, bev, sg): return
	var Q := PackedVector2Array()
	for tries in 6: # shrink the bevel if it would fold a short edge over itself
		Q.clear()
		for i in n:
			var a := (P[i] - P[(i + n - 1) % n]).normalized().orthogonal() * sg
			var b := (P[(i + 1) % n] - P[i]).normalized().orthogonal() * sg
			var mt := (a + b).normalized()
			Q.append(P[i] - mt * bev / maxf(mt.dot(a), 0.45))
		var fine := true
		for i in n: if (Q[(i + 1) % n] - Q[i]).dot(P[(i + 1) % n] - P[i]) <= 0: fine = false; break
		if fine: break
		bev *= 0.55
	var wear := col.lightened(0.16) if m in ["metal", "steel"] else col.lightened(0.05)
	var big := PackedVector2Array() # tiny parts are below the triangulator's precision
	for v in Q: big.append(v * 1000.0)
	var tr := Geometry2D.triangulate_polygon(big)
	if tr.is_empty(): push_error("gun part could not be filled")
	for s in [-1.0, 1.0]:
		var xo: float = x + s * w / 2
		var xi: float = x + s * (w / 2 - bev)
		for t in range(0, tr.size(), 3):
			_face(m, [Vector3(xo, Q[tr[t]].y, Q[tr[t]].x), Vector3(xo, Q[tr[t + 1]].y, Q[tr[t + 1]].x), Vector3(xo, Q[tr[t + 2]].y, Q[tr[t + 2]].x)], Vector3(s, 0, 0), col)
		for i in n:
			var j := (i + 1) % n
			var o := (P[j] - P[i]).orthogonal() * sg
			_face(m, [Vector3(xo, Q[i].y, Q[i].x), Vector3(xo, Q[j].y, Q[j].x), Vector3(xi, P[j].y, P[j].x), Vector3(xi, P[i].y, P[i].x)], Vector3(s * 0.7 * o.length(), o.y, o.x), wear)
	for i in n:
		var j := (i + 1) % n
		var o := (P[j] - P[i]).orthogonal() * sg
		var h := w / 2 - bev
		_face(m, [Vector3(x - h, P[i].y, P[i].x), Vector3(x - h, P[j].y, P[j].x), Vector3(x + h, P[j].y, P[j].x), Vector3(x + h, P[i].y, P[i].x)], Vector3(0, o.y, o.x), col)

func bx(m: String, c: Vector3, s: Vector3, col: Color, bev := 0.0012) -> void:
	var z := s.z / 2
	var y := s.y / 2
	pr(m, [c.z - z, c.y - y, c.z + z, c.y - y, c.z + z, c.y + y, c.z - z, c.y + y], s.x, col, c.x, minf(bev, minf(s.y, s.z) * 0.3))

## Turned part along Z at (x, y): list of z, radius pairs.
func la(m: String, zr: Array, y: float, col: Color, x := 0.0, n := 20) -> void:
	if keep_log: log.append(["la", zr, x, y, xf, m])
	if only != "" and only != cur: return
	var pt := _paint(m, col); m = pt[0]; col = pt[1]
	if hq and n >= 18: n = 32
	for k in range(0, zr.size() - 2, 2):
		var z0: float = zr[k]; var r0: float = zr[k + 1]; var z1: float = zr[k + 2]; var r1: float = zr[k + 3]
		var d := Vector2(z1 - z0, r1 - r0)
		if d.length() < 1e-6: continue
		var out := signf(z1 - z0) if absf(z1 - z0) > 1e-6 else 1.0
		var nr := d.x * out / d.length()
		var nz := -d.y * out / d.length()
		if absf(z1 - z0) <= 1e-6: nr = 0.0; nz = (1.0 if r1 < r0 else -1.0) * (1.0 if z0 >= zr[0] else -1.0)
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var u := Vector3(cos(a), sin(a), 0)
			var v := Vector3(cos(b), sin(b), 0)
			var c := Vector3(x, y, 0)
			var na := u * nr + Vector3(0, 0, nz)
			var nb := v * nr + Vector3(0, 0, nz)
			_face(m, [c + u * r0 + Vector3(0, 0, z0), c + v * r0 + Vector3(0, 0, z0), c + v * r1 + Vector3(0, 0, z1), c + u * r1 + Vector3(0, 0, z1)], na + nb, col, [na, nb, nb, na])

## Solid rod between two z positions, with small chamfers.
func rod(m: String, z0: float, z1: float, r: float, y: float, col: Color, x := 0.0, n := 20) -> void:
	var c := minf(r * 0.18, 0.0015)
	la(m, [z0, 0.0, z0, r - c, z0 + c, r, z1 - c, r, z1, r - c, z1, 0.0], y, col, x, n)

## Pin or knob along X.
func pin(m: String, c: Vector3, r: float, l: float, col: Color, n := 12) -> void:
	var k := xf
	xf = k * Transform3D(Basis(Vector3.UP, PI / 2), c)
	rod(m, -l / 2, l / 2, r, 0, col, 0, n)
	xf = k
## Upright knob or post.
func post(m: String, c: Vector3, r: float, l: float, col: Color, n := 14) -> void:
	var k := xf
	xf = k * Transform3D(Basis(Vector3.RIGHT, PI / 2), c)
	rod(m, -l / 2, l / 2, r, 0, col, 0, n)
	xf = k

## Bent strip (trigger guards, loops): z, y pairs.
func band(m: String, zy: Array, t: float, w: float, col: Color, x := 0.0) -> void:
	for i in range(0, zy.size() - 2, 2):
		var a := Vector2(zy[i], zy[i + 1])
		var b := Vector2(zy[i + 2], zy[i + 3])
		var d := (b - a).normalized()
		var o := d.orthogonal() * t / 2
		a -= d * t * 0.3; b += d * t * 0.3
		pr(m, [a.x + o.x, a.y + o.y, b.x + o.x, b.y + o.y, b.x - o.x, b.y - o.y, a.x - o.x, a.y - o.y], w, col, x, 0.0006)

## Picatinny rail between two z positions; face is the direction the teeth point.
func rail(z0: float, z1: float, at: Vector3, face: float, col: Color) -> void:
	var k := xf
	xf = k * Transform3D(Basis(Vector3.BACK, face), at)
	bx("metal", Vector3(0, 0.0015, (z0 + z1) / 2), Vector3(0.0156, 0.003, z1 - z0), col, 0.0004)
	var z := z0 + 0.0035
	while z < z1 - 0.002:
		bx("metal", Vector3(0, 0.0048, z), Vector3(0.0212, 0.004, 0.0052), col, 0.0009)
		z += 0.01
	xf = k

func mark(f: int, c: Vector3, s: float, side := -1.0) -> void:
	if only != "" and only != cur: return
	if not S.has("mark"): S["mark"] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	for i in [0, 1, 2, 0, 2, 3]:
		var q: Vector2 = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)][i]
		S["mark"][0].append(c + Vector3(0, q.y * s / 2, q.x * s / 2 * -side * -1.0)); S["mark"][1].append(Vector3(side, 0, 0)); S["mark"][2].append(Color.WHITE)
		S["mark"][3].append(Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))

func build(f: int) -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in S:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = S[k][0]; a[Mesh.ARRAY_NORMAL] = S[k][1]; a[Mesh.ARRAY_COLOR] = S[k][2]; a[Mesh.ARRAY_TEX_UV] = S[k][3]
		if k in ["metal", "poly", "grip"]: # tangents for the grain
			var tg := PackedFloat32Array()
			for n in S[k][1]:
				var t: Vector3 = Vector3.UP.cross(n) if absf(n.y) < 0.9 else Vector3.RIGHT
				t = t.normalized(); tg.append_array([t.x, t.y, t.z, 1.0])
			a[Mesh.ARRAY_TANGENT] = tg
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, Scenery.decal(f) if k == "mark" else mat(k))
	return m

static func _key(w: String, f: int, part: String, fi: String, sil: bool) -> String: return "%s_%d%s%s%s" % [w, f, part, "" if fi == "Standard" else fi, "s" if sil else ""]

## Has a realistic model. The loose rounds for guns loaded one at a time are still made here.
static func real(w: String, part: String) -> bool: return RealGuns.has(w) and not (part == "mag" and D.WEAPONS[w].get("single", false))

static func _forge(w: String, f: int, part: String, fi: String, sil: bool) -> Gunsmith:
	var g := Gunsmith.new()
	g.only = part; g.fin = fi; g.hq = part != ""
	g._make(w, f)
	if sil and not w in LOUD: g.cur = "body"; g.silencer(w)
	return g

static func get_mesh(w: String, f: int, part := "", fi := "", sil := false) -> ArrayMesh:
	var key := _key(w, f, part, fi, sil)
	if not cache.has(key) and real(w, part): cache[key] = RealGuns.mesh(w, f, part, fi, sil)
	if not cache.has(key):
		lock.lock()
		var g: Gunsmith = ready_made.get(key); ready_made.erase(key)
		lock.unlock()
		cache[key] = (g if g else _forge(w, f, part, fi, sil)).build(f)
	return cache[key]

static var lock := Mutex.new()
static var ready_made := {}
static var jobs: Array = []
## Works out the player's guns in the background so that drawing one for the first time does not stall the game.
static func prepare(list: Array, f: int, parts := ["body", "mag", "slide"]) -> void: # [[weapon, finish, silencer]]
	for e in list:
		for part in parts:
			var key := _key(e[0], f, part, e[1], e[2])
			if cache.has(key): continue
			if real(e[0], part): RealGuns.prepare(e[0], part == ""); continue
			jobs.append(WorkerThreadPool.add_task(func():
				var g := _forge(e[0], f, part, e[1], e[2])
				lock.lock(); ready_made[key] = g; lock.unlock()))
static func tidy(all := false) -> void:
	while not jobs.is_empty() and (all or WorkerThreadPool.is_task_completed(jobs[0])): WorkerThreadPool.wait_for_task_completion(jobs.pop_front())

func silencer(w: String) -> void:
	var at: Array = RealGuns.THREAD.get(w, MUZ[w]); var z: float = at[0]; var y: float = at[1]
	var p: bool = D.WEAPONS[w].slot == 1
	var r := 0.0152 if p else 0.0178
	var l := 0.115 if p else 0.15
	var c := Color("2b2d2f")
	la("metal", [z - l, 0.0055, z - l, r - 0.003, z - l + 0.004, r, z + 0.02, r, z + 0.026, r - 0.004, z + 0.026, 0.0], y, c, 0, 32)
	la("metal", [z - l + 0.0002, 0.0055, z - l + 0.03, 0.0055, z - l + 0.03, 0.0], y, Color("0b0b0c"), 0, 16)
	for i in 5: la("metal", [z - l + 0.018 + i * 0.007, r - 0.001, z - l + 0.018 + i * 0.007, r + 0.0006, z - l + 0.021 + i * 0.007, r + 0.0006, z - l + 0.021 + i * 0.007, r - 0.001], y, c.darkened(0.3), 0, 32)
	la("metal", [z + 0.004, r - 0.001, z + 0.004, r + 0.001, z + 0.016, r + 0.001, z + 0.016, r - 0.001], y, c.lightened(0.08), 0, 32)

# ------------------------------------------------------------ connection check
## Where the free hand rests while holding the gun normally.
static func rest(w: String) -> Vector3:
	if RealGuns.LEFT.has(w): return RealGuns.rest(w)
	if w == "M4A1": return Vector3(0, -0.08, -0.242)
	if CRADLE.has(w): return Vector3(0, CRADLE[w][1], CRADLE[w][0])
	return Vector3(0, GRIP[w][1] - 0.03, GRIP[w][0])

static func _radius(zr: Array, z: float) -> float:
	var r := -1.0
	for k in range(0, zr.size() - 2, 2):
		var a: float = minf(zr[k], zr[k + 2]); var b: float = maxf(zr[k], zr[k + 2])
		if z < a - 0.0003 or z > b + 0.0003: continue
		r = maxf(r, maxf(zr[k + 1], zr[k + 3]) if b - a < 1e-5 else lerpf(zr[k + 1], zr[k + 3], clampf((z - zr[k]) / (zr[k + 2] - zr[k]), 0, 1)))
	return r
static func _in(e: Array, w: Vector3) -> bool:
	var p: Vector3 = e[4].affine_inverse() * w
	if e[0] == "la": return Vector2(p.x - e[2], p.y - e[3]).length() <= _radius(e[1], p.z) + 0.0003
	return absf(p.x - e[2]) <= e[3] / 2 + 0.0003 and Geometry2D.is_point_in_polygon(Vector2(p.z, p.y) * 1000.0, e[6])
static func _pts(e: Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	if e[0] == "la":
		for k in range(0, e[1].size() - 2, 2):
			for i in 9:
				var z := lerpf(e[1][k], e[1][k + 2], i / 8.0); var r := lerpf(e[1][k + 1], e[1][k + 3], i / 8.0)
				for a in 12: o.append(e[4] * Vector3(e[2] + cos(TAU * a / 12) * r, e[3] + sin(TAU * a / 12) * r, z))
	else:
		var n: int = e[1].size()
		for i in n:
			var a: Vector2 = e[1][i]; var b: Vector2 = e[1][(i + 1) % n]
			var c := maxi(2, int(a.distance_to(b) / 0.002))
			for q in c: for x in [-0.5, -0.25, 0.0, 0.25, 0.5]: var v := a.lerp(b, float(q) / c); o.append(e[4] * Vector3(e[2] + x * e[3], v.y, v.x))
	return o
## Lists groups of parts that touch nothing else on the gun.
static func floating(w: String) -> Array:
	var g := Gunsmith.new()
	g.keep_log = true
	g._make(w, 0)
	var n := g.log.size()
	var pts := []; var box := []; var grp := range(n)
	for e in g.log:
		if e[0] == "pr": var big := PackedVector2Array(); for v in e[1]: big.append(v * 1000.0); e.append(big)
		var p := _pts(e); pts.append(p)
		var b := AABB(p[0], Vector3.ZERO); for v in p: b = b.expand(v)
		box.append(b.grow(0.0004))
	for i in n:
		for j in range(i + 1, n):
			if grp[i] == grp[j] or not box[i].intersects(box[j]): continue
			var hit := false
			for v in pts[i]: if box[j].has_point(v) and _in(g.log[j], v): hit = true; break
			if not hit: for v in pts[j]: if box[i].has_point(v) and _in(g.log[i], v): hit = true; break
			if hit: var a = grp[i]; var b = grp[j]; for q in n: if grp[q] == b: grp[q] = a
	var count := {}
	for q in grp: count[q] = count.get(q, 0) + 1
	var main_g = grp[0]
	for q in count: if count[q] > count[main_g]: main_g = q
	var out := []
	for i in n: if grp[i] != main_g: out.append("%s %s group %d centre %s size %s" % [w, g.log[i][5], grp[i], box[i].get_center().snapped(Vector3.ONE * 0.001), box[i].size.snapped(Vector3.ONE * 0.001)])
	return out

# ------------------------------------------------------------ shared assemblies
func trigger(z: float, y: float, col: Color, w := 0.007) -> void:
	pr("steel", [z - 0.004, y, z + 0.006, y, z + 0.004, y - 0.010, z + 0.001, y - 0.018, z - 0.006, y - 0.024, z - 0.0085, y - 0.0235, z - 0.0035, y - 0.015], w, col, 0, 0.0012)

func bullet_belt(z: float) -> void:
	var c := Vector3(-0.012, 0.042, z)
	for i in 11: # linked rounds curving from the feed tray down into the box
		var bend := minf(1.55, 0.1 + i * 0.28)
		c += Vector3(-cos(bend), -sin(bend), 0) * 0.0100
		la("brass", [z - 0.005, 0.0, z - 0.005, 0.0046, z + 0.034, 0.0048, z + 0.036, 0.0048, z + 0.036, 0.0], c.y, Color("c79a4a"), c.x, 10)
		la("brass", [z - 0.024, 0.0, z - 0.018, 0.0018, z - 0.01, 0.0028, z - 0.005, 0.0029], c.y, Color("b06a3c"), c.x, 10)
		bx("metal", Vector3(c.x, c.y, z + 0.012), Vector3(0.0108, 0.0104, 0.009), Color("3a3c3e"), 0.001)

func _make(w: String, f: int) -> void:
	var blk := Color("323335")
	var dark := Color("26282a")
	var gun := Color("3b3c3e")
	var stl := Color("a9adb0")
	var pol := Color("2b2d2e")
	var fur: Color = Color("2b2d2c").lerp(D.FACTIONS[f].camo.darkened(0.1), 0.5) # stock and handguard carry a little of the military's colour
	match w:
		"SCAR-H", "P90", "M1014", "M82", "Desert Eagle": Newguns.make(self, w, f)
		"M4A1":
			# upper receiver
			pr("metal", [-0.128, 0.008, 0.088, 0.008, 0.088, 0.044, 0.078, 0.051, -0.122, 0.051, -0.128, 0.046], 0.030, blk, 0, 0.004)
			rail(-0.126, 0.076, Vector3(0, 0.051, 0), 0, blk)
			bx("metal", Vector3(0.0148, 0.029, -0.022), Vector3(0.0022, 0.021, 0.062), blk.lightened(0.05)); bx("steel", Vector3(0.0156, 0.0295, -0.02), Vector3(0.0014, 0.0135, 0.052), Color("7d8285"), 0.0004)
			pr("metal", [-0.053, 0.0175, 0.011, 0.0175, 0.011, 0.0055, -0.053, 0.0055], 0.002, blk.darkened(0.15), 0.0172, 0.0004); pin("metal", Vector3(0.0165, 0.019, -0.021), 0.0018, 0.004, dark)
			pr("metal", [0.014, 0.04, 0.034, 0.034, 0.034, 0.022, 0.02, 0.024], 0.006, blk, 0.0165); pin("metal", Vector3(0.0205, 0.031, 0.043), 0.0062, 0.013, blk) # brass deflector, forward assist
			pr("metal", [0.079, 0.0425, 0.106, 0.0425, 0.106, 0.0495, 0.079, 0.0495], 0.018, dark); bx("metal", Vector3(0, 0.046, 0.1005), Vector3(0.044, 0.0075, 0.009), dark); bx("metal", Vector3(-0.019, 0.046, 0.092), Vector3(0.007, 0.006, 0.012), dark)
			# lower receiver with magazine well
			pr("metal", [-0.120, 0.0085, 0.092, 0.0085, 0.092, 0.018, 0.099, 0.018, 0.1, -0.006, 0.086, -0.016, 0.052, -0.022, -0.028, -0.022, -0.03, -0.047, -0.098, -0.053, -0.1, -0.012, -0.12, -0.004], 0.0245, blk, 0, 0.0025)
			pr("metal", [-0.099, -0.010, -0.031, -0.010, -0.031, -0.0475, -0.0975, -0.0535], 0.0298, blk, 0, 0.003)
			for z in [-0.088, -0.074, -0.06, -0.046]: pr("metal", [z, -0.018, z + 0.004, -0.018, z + 0.004, -0.043, z, -0.0445], 0.0312, blk.darkened(0.12), 0, 0.0006)
			for z in [-0.108, 0.076]: pin("steel", Vector3(0, 0.002, z), 0.0042, 0.0285, Color("55595c"))
			for q in [Vector2(0.004, -0.004), Vector2(0.036, -0.004)]: pin("steel", Vector3(0, q.y, q.x), 0.0022, 0.0258, Color("55595c"))
			pin("metal", Vector3(-0.0135, -0.004, 0.056), 0.0052, 0.004, dark); pr("metal", [0.052, -0.001, 0.058, 0.0, 0.043, 0.0095, 0.039, 0.0065], 0.004, dark, -0.0158) # selector
			bx("metal", Vector3(0.0142, -0.006, -0.021), Vector3(0.005, 0.012, 0.009), dark); pr("metal", [-0.036, 0.004, -0.018, 0.005, -0.018, -0.002, -0.024, -0.016, -0.031, -0.016, -0.031, -0.004], 0.003, dark, -0.0142) # mag release, bolt catch
			trigger(0.014, -0.02, Color("6a6e71"))
			band("metal", [-0.03, -0.047, -0.022, -0.05, 0.03, -0.05, 0.045, -0.034], 0.0028, 0.012, blk)
			# grip
			pr("grip", [0.038, -0.02, 0.078, -0.018, 0.081, -0.034, 0.088, -0.062, 0.1, -0.098, 0.097, -0.108, 0.066, -0.112, 0.058, -0.09, 0.054, -0.074, 0.056, -0.066, 0.045, -0.045], 0.0275, pol, 0, 0.006)
			for i in 5: bx("poly", Vector3(0, -0.044 - i * 0.012, 0.0815 + i * 0.0043), Vector3(0.018, 0.003, 0.006), pol.darkened(0.2), 0.0005)
			# magazine: 30 rounds, curved, ribbed
			cur = "mag"
			pr("metal", [-0.0945, -0.03, -0.0345, -0.03, -0.0355, -0.098, -0.043, -0.146, -0.054, -0.187, -0.114, -0.17, -0.1005, -0.128, -0.0955, -0.09], 0.0225, Color("4b4e50"), 0, 0.0025)
			for q in [[-0.084, -0.079], [-0.071, -0.066], [-0.058, -0.053]]: pr("metal", [q[0], -0.058, q[1], -0.058, q[1] - 0.003, -0.1, q[1] - 0.016, -0.158, q[0] - 0.016, -0.156, q[0] - 0.003, -0.1], 0.0242, Color("44474a"), 0, 0.0008)
			pr("metal", [-0.1165, -0.169, -0.0525, -0.187, -0.054, -0.193, -0.118, -0.175], 0.0265, dark, 0, 0.0014)
			cur = "body"
			# handguard with four rails
			pr("metal", [-0.318, 0.004, -0.129, 0.004, -0.129, 0.052, -0.318, 0.052], 0.038, blk, 0, 0.007)
			rail(-0.316, -0.131, Vector3(0, 0.051, 0), 0, blk); rail(-0.316, -0.131, Vector3(0, 0.005, 0), PI, blk); rail(-0.316, -0.131, Vector3(0.0188, 0.028, 0), -PI / 2, blk); rail(-0.316, -0.131, Vector3(-0.0188, 0.028, 0), PI / 2, blk)
			for i in 6:
				for s in [-1, 1]:
					for y in [0.0125, 0.0435]: pin("metal", Vector3(s * 0.0187, y, -0.295 + i * 0.029), 0.0026, 0.0012, Color("111213"), 10)
			for s in [-1, 1]: pr("poly", [-0.3, 0.0195, -0.2, 0.0195, -0.2, 0.0365, -0.3, 0.0365], 0.005, fur, s * 0.0262, 0.0018) # rail covers
			la("metal", [-0.134, 0.0, -0.134, 0.019, -0.13, 0.0215, -0.121, 0.0215, -0.119, 0.0], 0.028, dark)
			pr("grip", [-0.258, 0.004, -0.226, 0.004, -0.228, -0.02, -0.230, -0.082, -0.254, -0.082, -0.256, -0.02], 0.028, fur.darkened(0.12), 0, 0.007) # vertical foregrip
			for i in 5: bx("poly", Vector3(0, -0.026 - i * 0.0105, -0.242), Vector3(0.0295, 0.003, 0.0285), fur.darkened(0.3), 0.0008)
			# barrel, gas block sight, flash hider
			la("metal", [-0.318, 0.0, -0.318, 0.0088, -0.336, 0.0088, -0.336, 0.0078, -0.405, 0.0078, -0.405, 0.0095, -0.462, 0.0095], 0.028, gun)
			pr("metal", [-0.357, 0.02, -0.329, 0.02, -0.329, 0.045, -0.34, 0.088, -0.349, 0.088, -0.357, 0.045], 0.012, dark); la("metal", [-0.358, 0.0, -0.358, 0.0125, -0.328, 0.0125, -0.328, 0.0], 0.028, dark)
			for s in [-1, 1]: pr("metal", [-0.351, 0.085, -0.338, 0.085, -0.340, 0.101, -0.349, 0.101], 0.0022, dark, s * 0.0062, 0.0005)
			post("steel", Vector3(0, 0.092, -0.3445), 0.0011, 0.012, dark, 8)
			band("steel", [-0.352, 0.017, -0.354, 0.004, -0.336, 0.004, -0.336, 0.017], 0.0022, 0.004, dark)
			la("metal", [-0.505, 0.0045, -0.505, 0.0095, -0.503, 0.0108, -0.466, 0.0108, -0.462, 0.0095, -0.462, 0.0], 0.028, dark); la("metal", [-0.504, 0.0044, -0.478, 0.0044, -0.478, 0.0], 0.028, Color("0b0b0c"), 0, 14)
			for i in 5: var a := PI * i / 4.0; var kx := xf; xf = Transform3D(Basis(Vector3.BACK, a - PI / 2), Vector3(0, 0.028, 0)); bx("metal", Vector3(0, 0.0104, -0.486), Vector3(0.0022, 0.0012, 0.024), Color("0b0b0c"), 0.0001); xf = kx
			# buffer tube and collapsing stock
			la("metal", [0.09, 0.0, 0.09, 0.0168, 0.099, 0.0168, 0.0992, 0.0145, 0.255, 0.0145, 0.257, 0.0], 0.026, blk)
			pr("poly", [0.152, 0.045, 0.262, 0.046, 0.268, 0.05, 0.312, 0.05, 0.318, 0.044, 0.319, -0.078, 0.312, -0.084, 0.296, -0.082, 0.285, -0.06, 0.215, -0.002, 0.152, 0.004], 0.034, fur, 0, 0.007)
			pr("poly", [0.225, 0.004, 0.285, -0.046, 0.295, -0.046, 0.295, 0.004], 0.0352, fur.darkened(0.35), 0, 0.0015)
			pr("grip", [0.318, 0.05, 0.328, 0.046, 0.329, -0.08, 0.318, -0.084], 0.036, Color("1c1d1e"), 0, 0.003)
			for i in 9: bx("grip", Vector3(0, 0.036 - i * 0.0135, 0.3292), Vector3(0.031, 0.004, 0.0024), Color("151617"), 0.0004)
			pr("poly", [0.168, 0.004, 0.21, -0.002, 0.206, -0.014, 0.176, -0.006], 0.013, dark); pin("steel", Vector3(0, 0.03, 0.30), 0.004, 0.0355, dark)
			# red dot sight on a riser
			_red_dot(Vector3(0, 0.057, -0.01), 0.048)
			mark(f, Vector3(-0.0152, -0.031, -0.065), 0.026); mark(f, Vector3(0.0152, -0.031, -0.065), 0.026, 1.0)
		"AK-47":
			var st := Color("37383a")
			pr("metal", [-0.105, -0.028, 0.118, -0.028, 0.122, -0.02, 0.122, 0.018, -0.105, 0.018], 0.031, st, 0, 0.002)
			pr("metal", [-0.072, 0.017, 0.118, 0.017, 0.119, 0.034, 0.108, 0.044, 0.09, 0.047, -0.066, 0.047, -0.072, 0.042], 0.029, st.lightened(0.04), 0, 0.007) # ribbed top cover
			for i in 7: pr("metal", [-0.05 + i * 0.021, 0.02, -0.044 + i * 0.021, 0.02, -0.044 + i * 0.021, 0.0465, -0.05 + i * 0.021, 0.0465], 0.0305, st, 0, 0.004)
			bx("steel", Vector3(0.0148, 0.026, -0.022), Vector3(0.002, 0.014, 0.07), Color("8b9094"), 0.0005); cur = "slide"; pin("steel", Vector3(0.025, 0.026, -0.04), 0.0046, 0.022, Color("9a9ea1")); cur = "body" # bolt and handle
			pr("metal", [0.052, 0.008, 0.066, 0.004, 0.064, -0.006, -0.03, 0.008, -0.038, 0.014, -0.03, 0.018], 0.0022, dark, 0.0172, 0.0005); pin("metal", Vector3(0.017, 0.0, 0.058), 0.006, 0.004, dark) # selector lever
			for q in [Vector2(-0.092, -0.018), Vector2(-0.092, 0.006), Vector2(-0.078, -0.006), Vector2(0.108, -0.016), Vector2(0.108, 0.006), Vector2(0.094, -0.005), Vector2(0.018, -0.008), Vector2(0.042, -0.008)]: pin("steel", Vector3(0, q.y, q.x), 0.0031, 0.0332, Color("6d7174"))
			for s in [-1, 1]: pr("metal", [-0.062, -0.012, -0.034, -0.012, -0.034, -0.022, -0.062, -0.022], 0.0008, st.darkened(0.3), s * 0.0157, 0.0002)
			# front trunnion, rear sight, gas system
			pr("metal", [-0.142, -0.006, -0.1, -0.006, -0.1, 0.044, -0.112, 0.055, -0.142, 0.052], 0.025, dark, 0, 0.003)
			pr("metal", [-0.138, 0.046, -0.112, 0.046, -0.078, 0.062, -0.078, 0.067, -0.138, 0.058], 0.013, st, 0, 0.0008)
			for s in [-1, 1]: bx("metal", Vector3(s * 0.0047, 0.0725, -0.081), Vector3(0.005, 0.012, 0.004), dark, 0.0005)
			bx("metal", Vector3(0, 0.0645, -0.1), Vector3(0.018, 0.006, 0.01), dark)
			pr("wood", [-0.302, -0.012, -0.29, -0.021, -0.19, -0.026, -0.142, -0.022, -0.142, 0.012, -0.302, 0.012], 0.038, Color.WHITE, 0, 0.009) # lower handguard
			pr("wood", [-0.292, 0.026, -0.146, 0.026, -0.146, 0.05, -0.29, 0.048], 0.031, Color.WHITE, 0, 0.01)
			for s in [-1, 1]: pr("wood", [-0.28, -0.001, -0.17, -0.001, -0.17, -0.006, -0.28, -0.006], 0.001, Color(0.5, 0.45, 0.42), s * 0.0192, 0.0003)
			for z in [-0.306, -0.144]: pr("metal", [z - 0.006, -0.018, z + 0.006, -0.021, z + 0.006, 0.05, z - 0.006, 0.048], 0.034, dark, 0, 0.006)
			pr("metal", [-0.302, 0.008, -0.142, 0.008, -0.142, 0.03, -0.302, 0.03], 0.021, dark, 0, 0.004) # barrel and gas tube between the handguards
			la("metal", [-0.396, 0.0, -0.396, 0.0088, -0.305, 0.0088, -0.305, 0.0], 0.038, gun)
			pr("metal", [-0.406, 0.004, -0.38, 0.004, -0.372, 0.03, -0.38, 0.05, -0.402, 0.05, -0.408, 0.03], 0.019, dark, 0, 0.004)
			la("metal", [-0.545, 0.0, -0.545, 0.0074, -0.30, 0.0078, -0.30, 0.0], 0.012, gun)
			pr("metal", [-0.512, 0.0, -0.482, 0.0, -0.484, 0.03, -0.489, 0.055, -0.505, 0.055, -0.51, 0.03], 0.017, dark, 0, 0.003)
			for s in [-1, 1]: pr("metal", [-0.505, 0.053, -0.489, 0.053, -0.492, 0.087, -0.502, 0.087], 0.0028, dark, s * 0.0086, 0.0006)
			post("steel", Vector3(0, 0.066, -0.497), 0.0014, 0.027, dark, 8)
			la("metal", [-0.572, 0.0046, -0.566, 0.0112, -0.546, 0.0112, -0.544, 0.0], 0.012, dark); la("metal", [-0.571, 0.0045, -0.55, 0.0045, -0.55, 0.0], 0.012, Color("0b0b0c"), 0, 14)
			rod("steel", -0.53, -0.3, 0.0025, -0.005, Color("777b7e"))
			# curved, ribbed magazine
			cur = "mag"
			pr("metal", [-0.098, -0.022, -0.03, -0.022, -0.0325, -0.06, -0.042, -0.108, -0.06, -0.152, -0.087, -0.196, -0.146, -0.166, -0.124, -0.13, -0.107, -0.088, -0.099, -0.05], 0.0255, Color("393c3f"), 0, 0.003)
			for q in [0.2, 0.42, 0.64]:
				var fr := [[-0.099, -0.05], [-0.107, -0.088], [-0.124, -0.13], [-0.14, -0.158]]; var bk := [[-0.0325, -0.06], [-0.042, -0.108], [-0.06, -0.152], [-0.08, -0.186]]
				var up := []; var dn := []
				for i in 4: var c: Vector2 = Vector2(fr[i][0], fr[i][1]).lerp(Vector2(bk[i][0], bk[i][1]), q); var cc: Vector2 = Vector2(fr[i][0], fr[i][1]).lerp(Vector2(bk[i][0], bk[i][1]), q + 0.09); up.append_array([c.x, c.y]); dn.push_front(cc.y); dn.push_front(cc.x)
				pr("metal", up + dn, 0.0285, Color("43474a"), 0, 0.0014)
			pr("metal", [-0.1465, -0.162, -0.084, -0.193, -0.0875, -0.2015, -0.15, -0.1705], 0.0285, dark, 0, 0.0012)
			cur = "body"
			pr("metal", [-0.028, -0.026, -0.018, -0.028, -0.02, -0.052, -0.027, -0.05], 0.012, dark)
			trigger(0.012, -0.026, Color("6a6e71")); band("metal", [-0.024, -0.029, -0.022, -0.054, 0.034, -0.056, 0.042, -0.032], 0.0022, 0.013, st)
			pr("wood", [0.04, -0.027, 0.076, -0.027, 0.084, -0.052, 0.101, -0.108, 0.096, -0.117, 0.068, -0.117, 0.06, -0.09, 0.048, -0.056], 0.029, Color(0.82, 0.78, 0.76), 0, 0.007)
			pin("steel", Vector3(0, -0.1175, 0.082), 0.003, 0.012, stl)
			pr("wood", [0.12, 0.016, 0.165, 0.012, 0.34, -0.012, 0.352, -0.127, 0.31, -0.112, 0.175, -0.034, 0.12, -0.027], 0.037, Color.WHITE, 0, 0.009)
			pr("steel", [0.337, -0.011, 0.342, -0.013, 0.355, -0.125, 0.349, -0.129], 0.038, Color("64686b"), 0, 0.002); pr("metal", [0.115, 0.018, 0.142, 0.016, 0.142, 0.009, 0.115, 0.01], 0.015, st)
			band("steel", [0.26, -0.08, 0.262, -0.094, 0.282, -0.104, 0.288, -0.094], 0.003, 0.005, dark)
			mark(f, Vector3(-0.0167, -0.004, 0.0), 0.026); mark(f, Vector3(0.0194, -0.045, 0.27), 0.03, 1.0)
		"MP5":
			var sm := Color("393b3e")
			pr("metal", [-0.12, 0.004, 0.13, 0.004, 0.134, 0.012, 0.134, 0.044, 0.122, 0.054, -0.12, 0.054], 0.031, sm, 0, 0.01)
			for s in [-1, 1]: pr("metal", [-0.11, 0.013, 0.12, 0.013, 0.12, 0.019, -0.11, 0.019], 0.0016, sm.lightened(0.07), s * 0.0158, 0.0006); pr("metal", [-0.06, 0.036, 0.11, 0.036, 0.11, 0.041, -0.06, 0.041], 0.0016, sm.darkened(0.15), s * 0.0154, 0.0006)
			bx("steel", Vector3(0.0152, 0.028, -0.03), Vector3(0.0016, 0.014, 0.05), Color("878c8f"), 0.0004)
			pr("metal", [-0.084, 0.008, -0.036, 0.008, -0.036, -0.026, -0.082, -0.026], 0.0265, sm, 0, 0.003)
			la("metal", [-0.325, 0.0, -0.325, 0.0102, -0.322, 0.0112, -0.12, 0.0112, -0.12, 0.0], 0.05, sm) # cocking tube
			pr("metal", [-0.285, 0.046, -0.274, 0.046, -0.27, 0.054, -0.284, 0.054], 0.03, dark, -0.02, 0.002); pin("metal", Vector3(-0.034, 0.05, -0.279), 0.0055, 0.014, dark)
			pr("poly", [-0.296, 0.008, -0.286, -0.012, -0.15, -0.017, -0.12, -0.006, -0.12, 0.036, -0.29, 0.036], 0.046, fur, 0, 0.012)
			for i in 9: pr("grip", [-0.276 + i * 0.016, -0.006, -0.268 + i * 0.016, -0.006, -0.268 + i * 0.016, 0.026, -0.276 + i * 0.016, 0.026], 0.0475, fur.darkened(0.2), 0, 0.0014)
			la("metal", [-0.375, 0.0045, -0.375, 0.0078, -0.29, 0.0082, -0.29, 0.0], 0.022, gun); la("metal", [-0.374, 0.0045, -0.35, 0.0045, -0.35, 0.0], 0.022, Color("0b0b0c"), 0, 14)
			for i in 3: var kx := xf; xf = Transform3D(Basis(Vector3.BACK, TAU * i / 3), Vector3(0, 0.022, 0)); bx("metal", Vector3(0, 0.0088, -0.352), Vector3(0.004, 0.003, 0.008), dark, 0.0006); xf = kx
			la("metal", [-0.322, 0.0125, -0.322, 0.0142, -0.304, 0.0142, -0.304, 0.0125, -0.322, 0.0125], 0.083, dark, 0, 24); pr("metal", [-0.32, 0.056, -0.305, 0.056, -0.306, 0.071, -0.319, 0.071], 0.009, dark); post("steel", Vector3(0, 0.076, -0.313), 0.0012, 0.014, dark, 8)
			pr("metal", [0.05, 0.052, 0.084, 0.052, 0.08, 0.062, 0.054, 0.062], 0.02, dark); post("metal", Vector3(0, 0.069, 0.067), 0.0125, 0.016, sm)
			for s in [-1, 1]: pr("metal", [0.056, 0.074, 0.078, 0.074, 0.074, 0.09, 0.06, 0.09], 0.004, sm, s * 0.0085)
			# polymer trigger housing
			pr("poly", [-0.03, 0.006, 0.11, 0.006, 0.11, -0.012, 0.088, -0.02, -0.022, -0.02, -0.03, -0.01], 0.0305, pol, 0, 0.004)
			pr("grip", [0.032, -0.018, 0.078, -0.018, 0.078, -0.034, 0.088, -0.062, 0.1, -0.1, 0.095, -0.108, 0.064, -0.11, 0.056, -0.085, 0.044, -0.05], 0.029, pol, 0, 0.008)
			for i in 3: pin("glow", Vector3(-0.0156, 0.0 - i * 0.0055, 0.052 - i * 0.002), 0.0012, 0.0006, [Color("c9c9c4"), Color("b5342a"), Color("b5342a")][i])
			pr("metal", [0.04, -0.001, 0.066, -0.006, 0.066, -0.011, 0.04, -0.007], 0.004, dark, -0.017); pin("metal", Vector3(0, -0.008, 0.063), 0.005, 0.036, dark)
			trigger(0.012, -0.018, Color("55595c")); band("poly", [-0.024, -0.018, -0.02, -0.048, 0.032, -0.05, 0.044, -0.034], 0.004, 0.016, pol); pr("metal", [-0.036, -0.006, -0.024, -0.006, -0.024, -0.042, -0.034, -0.038], 0.014, dark)
			for z in [-0.112, 0.118, -0.024]: pin("steel", Vector3(0, 0.011, z) if z < -0.05 else Vector3(0, 0.0 if z < 0 else 0.012, z), 0.0036, 0.033, Color("55595c"))
			cur = "mag"
			pr("metal", [-0.08, -0.01, -0.04, -0.01, -0.042, -0.08, -0.052, -0.14, -0.066, -0.19, -0.105, -0.18, -0.092, -0.135, -0.083, -0.08], 0.0205, Color("33363a"), 0, 0.0025)
			for q in [0.012, 0.024]: pr("metal", [-0.08 + q, -0.04, -0.077 + q, -0.04, -0.08 + q, -0.09, -0.099 + q, -0.172, -0.102 + q, -0.172, -0.083 + q, -0.09], 0.0218, Color("2a2c2e"), 0, 0.0005)
			pr("metal", [-0.107, -0.179, -0.0645, -0.19, -0.066, -0.1955, -0.1085, -0.1845], 0.0235, dark)
			cur = "body"
			pr("poly", [0.132, 0.046, 0.2, 0.04, 0.33, 0.034, 0.338, 0.028, 0.34, -0.082, 0.33, -0.088, 0.312, -0.082, 0.21, -0.002, 0.132, 0.004], 0.033, fur, 0, 0.009)
			pr("grip", [0.337, 0.032, 0.347, 0.028, 0.349, -0.084, 0.338, -0.088], 0.035, Color("1a1b1c"), 0, 0.003)
			mark(f, Vector3(-0.0135, -0.01, -0.06), 0.026); mark(f, Vector3(0.0135, -0.01, -0.06), 0.026, 1.0)
		"M249":
			var g := Color("3c3f41")
			pr("metal", [-0.17, -0.02, 0.135, -0.02, 0.14, -0.012, 0.14, 0.036, -0.17, 0.036], 0.04, g, 0, 0.0025)
			pr("metal", [-0.12, 0.035, 0.1, 0.035, 0.1, 0.052, 0.085, 0.062, -0.1, 0.062, -0.12, 0.052], 0.044, g.lightened(0.04), 0, 0.005) # feed cover
			rail(-0.095, 0.08, Vector3(0, 0.0615, 0), 0, g)
			for s in [-1, 1]:
				for z in [-0.15, -0.1, -0.03, 0.04, 0.11]: pin("steel", Vector3(s * 0.0202, -0.012, z), 0.0032, 0.0025, Color("64686b"))
				pr("metal", [-0.16, 0.008, 0.12, 0.008, 0.12, 0.014, -0.16, 0.014], 0.0016, g.lightened(0.06), s * 0.0205, 0.0006)
			bx("metal", Vector3(-0.026, 0.044, -0.045), Vector3(0.016, 0.006, 0.066), dark)
			cur = "mag"; bullet_belt(-0.052); cur = "body"
			pin("steel", Vector3(0.03, 0.018, 0.02), 0.0045, 0.022, stl); bx("metal", Vector3(0.0215, 0.018, -0.02), Vector3(0.003, 0.008, 0.12), dark)
			cur = "mag"
			pr("poly", [-0.13, -0.03, 0.0, -0.03, 0.004, -0.036, 0.004, -0.142, -0.004, -0.15, -0.126, -0.15, -0.134, -0.142, -0.134, -0.036], 0.088, fur.darkened(0.08), -0.014, 0.006) # ammunition box
			for i in 5: pr("poly", [-0.12 + i * 0.025, -0.044, -0.112 + i * 0.025, -0.044, -0.112 + i * 0.025, -0.136, -0.12 + i * 0.025, -0.136], 0.0905, fur.darkened(0.22), -0.014, 0.0012)
			cur = "body"
			pr("poly", [-0.302, -0.02, -0.17, -0.024, -0.17, 0.018, -0.296, 0.014], 0.046, fur, 0, 0.01)
			for i in 6: pr("poly", [-0.288 + i * 0.019, -0.014, -0.28 + i * 0.019, -0.014, -0.28 + i * 0.019, 0.008, -0.288 + i * 0.019, 0.008], 0.0475, fur.darkened(0.25), 0, 0.0012)
			la("metal", [-0.44, 0.0, -0.44, 0.0105, -0.17, 0.0105, -0.17, 0.0], 0.004, dark) # gas cylinder
			la("metal", [-0.55, 0.0, -0.55, 0.0092, -0.43, 0.0098, -0.43, 0.0125, -0.17, 0.0135, -0.17, 0.0], 0.034, gun)
			pr("metal", [-0.4, 0.036, -0.2, 0.036, -0.2, 0.052, -0.4, 0.05], 0.034, g, 0, 0.006); for i in 8: bx("metal", Vector3(0, 0.0508, -0.385 + i * 0.024), Vector3(0.018, 0.002, 0.012), Color("0c0c0d"), 0.0004)
			pr("metal", [-0.456, -0.006, -0.43, -0.006, -0.43, 0.046, -0.45, 0.05, -0.456, 0.044], 0.022, dark, 0, 0.003); pr("metal", [-0.45, 0.044, -0.436, 0.044, -0.44, 0.092, -0.447, 0.092], 0.008, dark); bx("metal", Vector3(0, 0.0855, -0.444), Vector3(0.0205, 0.006, 0.012), dark); for s in [-1, 1]: pr("metal", [-0.45, 0.084, -0.438, 0.084, -0.44, 0.108, -0.448, 0.108], 0.0025, dark, s * 0.009, 0.0006)
			post("steel", Vector3(0, 0.094, -0.443), 0.0012, 0.016, dark, 8)
			la("metal", [-0.605, 0.005, -0.604, 0.0112, -0.556, 0.0112, -0.55, 0.0092], 0.034, dark); la("metal", [-0.604, 0.005, -0.57, 0.005, -0.57, 0.0], 0.034, Color("0b0b0c"), 0, 14)
			for i in 6: var kx := xf; xf = Transform3D(Basis(Vector3.BACK, TAU * i / 6), Vector3(0, 0.034, 0)); bx("metal", Vector3(0, 0.0108, -0.584), Vector3(0.0024, 0.0012, 0.03), Color("0b0b0c"), 0.0001); xf = kx
			for s in [-1, 1]: # folded bipod
				rod("metal", -0.43, -0.205, 0.0055, -0.018, g, s * 0.021, 12); rod("metal", -0.225, -0.17, 0.0072, -0.018, dark, s * 0.021, 12)
			pr("metal", [-0.44, -0.028, -0.418, -0.028, -0.418, -0.004, -0.44, -0.004], 0.056, dark, 0, 0.004)
			band("metal", [-0.2, 0.05, -0.206, 0.072, -0.196, 0.083], 0.006, 0.01, dark, 0.012); rod("grip", -0.2, -0.105, 0.0105, 0.084, pol, 0.012, 14) # carrying handle
			pr("metal", [0.076, 0.044, 0.1, 0.044, 0.106, 0.066, 0.106, 0.078, 0.082, 0.078], 0.026, dark); for s in [-1, 1]: pr("metal", [0.086, 0.076, 0.102, 0.076, 0.1, 0.105, 0.088, 0.105], 0.004, dark, s * 0.0075, 0.0008)
			pr("grip", [0.048, -0.018, 0.09, -0.018, 0.094, -0.046, 0.108, -0.112, 0.102, -0.12, 0.072, -0.122, 0.064, -0.09, 0.054, -0.05], 0.03, pol, 0, 0.008)
			trigger(0.026, -0.018, Color("6a6e71")); band("metal", [0.004, -0.02, 0.004, -0.052, 0.045, -0.056, 0.058, -0.04], 0.0028, 0.014, g)
			pr("poly", [0.138, 0.034, 0.2, 0.03, 0.352, 0.03, 0.36, 0.022, 0.361, -0.102, 0.35, -0.11, 0.33, -0.104, 0.24, -0.03, 0.138, -0.016], 0.042, fur, 0, 0.01)
			pr("grip", [0.358, 0.028, 0.37, 0.024, 0.371, -0.104, 0.358, -0.11], 0.044, Color("1a1b1c"), 0, 0.003); pr("poly", [0.25, 0.006, 0.33, 0.006, 0.33, -0.07, 0.262, -0.02], 0.0432, fur.darkened(0.25), 0, 0.0012)
			cur = "mag"
			mark(f, Vector3(-0.0594, -0.09, -0.065), 0.05); mark(f, Vector3(0.0314, -0.09, -0.065), 0.05, 1.0)
			cur = "body"
		"M24":
			if only == "mag": # a loose round, held in the fingers while loading
				cur = "mag"; la("brass", [-0.03, 0.0, -0.03, 0.0032, -0.022, 0.0042, -0.018, 0.0062, 0.03, 0.0064, 0.031, 0.0], 0.045, Color("c39a45"), 0, 12); la("brass", [-0.055, 0.0, -0.046, 0.0026, -0.03, 0.0032, -0.03, 0.0], 0.045, Color("a8623a"), 0, 12); cur = "body"
			# one-piece stock
			pr("poly", [-0.335, -0.012, -0.325, -0.024, -0.12, -0.034, -0.03, -0.038, 0.035, -0.036, 0.05, -0.05, 0.072, -0.1, 0.095, -0.108, 0.118, -0.1, 0.122, -0.074, 0.15, -0.052, 0.34, -0.1, 0.352, -0.096, 0.357, 0.008, 0.35, 0.016, 0.16, 0.012, 0.12, -0.008, 0.095, 0.01, -0.33, 0.01], 0.046, fur, 0, 0.011)
			for s in [-1, 1]:
				pr("poly", [-0.29, -0.008, -0.13, -0.012, -0.13, -0.02, -0.29, -0.016], 0.0012, fur.darkened(0.35), s * 0.0232, 0.0003)
				pr("grip", [0.066, -0.06, 0.106, -0.05, 0.114, -0.082, 0.082, -0.094], 0.0015, fur.darkened(0.25), s * 0.0233, 0.0005)
			pr("grip", [0.355, 0.012, 0.374, 0.008, 0.373, -0.094, 0.351, -0.080], 0.047, Color("1a1b1c"), 0, 0.004); pr("metal", [0.35, 0.013, 0.355, 0.012, 0.3515, -0.097, 0.3465, -0.097], 0.0465, dark, 0, 0.002)
			# action, bolt, heavy barrel
			la("metal", [-0.115, 0.0, -0.115, 0.0165, 0.085, 0.0165, 0.088, 0.014, 0.112, 0.013, 0.118, 0.0], 0.022, gun, 0, 28)
			pr("steel", [-0.055, 0.02, 0.015, 0.02, 0.015, 0.036, -0.055, 0.036], 0.012, Color("8c9194"), 0.0085, 0.004)
			la("metal", [-0.60, 0.0042, -0.601, 0.0088, -0.598, 0.0104, -0.22, 0.0122, -0.14, 0.0152, -0.115, 0.0155, -0.115, 0.0], 0.022, gun, 0, 28); la("metal", [-0.6, 0.0042, -0.57, 0.0042, -0.57, 0.0], 0.022, Color("0b0b0c"), 0, 14)
			var kx := xf
			cur = "slide"
			xf = Transform3D(Basis(Vector3.BACK, -0.5), Vector3(0.012, 0.018, 0.078)); pin("steel", Vector3(0.022, 0, 0), 0.0046, 0.044, stl); xf = xf * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.05, 0, 0)); la("steel", [-0.011, 0.0, -0.009, 0.006, -0.004, 0.0095, 0.002, 0.0102, 0.007, 0.0078, 0.0095, 0.0], 0, Color("8c9194"), 0, 18); xf = kx
			cur = "body"
			pr("metal", [-0.075, -0.034, 0.055, -0.034, 0.055, -0.0405, -0.075, -0.0405], 0.022, dark); band("metal", [0.0, -0.04, 0.004, -0.064, 0.042, -0.066, 0.054, -0.042], 0.0026, 0.015, dark); trigger(0.03, -0.034, stl)
			for z in [-0.07, 0.052]: post("steel", Vector3(0, -0.041, z), 0.0038, 0.002, stl)
			# scope: rail, rings, tube, turrets, lenses
			Newguns.scope(self, blk, dark, stl)
			for z in [-0.27, 0.29]: band("steel", [z, -0.018 if z < 0 else -0.088, z + 0.002, -0.042 if z < 0 else -0.102, z + 0.018, -0.042 if z < 0 else -0.106, z + 0.02, -0.02 if z < 0 else -0.092], 0.0026, 0.005, dark)
			mark(f, Vector3(-0.0236, -0.04, 0.25), 0.036); mark(f, Vector3(0.0236, -0.04, 0.25), 0.036, 1.0)
		"M9":
			var sl := Color("3b3e41")
			# open-top slide, showing the barrel
			cur = "slide"
			pr("metal", [-0.132, 0.004, 0.062, 0.004, 0.066, 0.01, 0.066, 0.03, 0.054, 0.034, 0.006, 0.034, 0.0, 0.029, -0.004, 0.018, -0.098, 0.018, -0.104, 0.029, -0.128, 0.031, -0.133, 0.026], 0.0275, sl, 0, 0.0032)
			cur = "body"
			la("steel", [-0.142, 0.0047, -0.142, 0.0072, -0.139, 0.0076, 0.004, 0.0076, 0.004, 0.0], 0.0195, Color("8f9497"), 0, 22); la("metal", [-0.1415, 0.0047, -0.12, 0.0047, -0.12, 0.0], 0.0195, Color("0a0a0b"), 0, 16)
			cur = "slide"
			for s in [-1, 1]:
				for i in 7: pr("metal", [0.032 + i * 0.0042, 0.0085, 0.034 + i * 0.0042, 0.0085, 0.034 + i * 0.0042, 0.026, 0.032 + i * 0.0042, 0.026], 0.0009, sl.darkened(0.35), s * 0.0138, 0.0002)
				pr("metal", [0.012, 0.022, 0.026, 0.018, 0.026, 0.012, 0.016, 0.013], 0.005, dark, s * 0.0155); pin("metal", Vector3(s * 0.0155, 0.0175, 0.022), 0.0045, 0.0035, dark)
			pin("glow", Vector3(-0.0141, 0.0245, 0.0145), 0.0013, 0.0006, Color("c23a2e"))
			cur = "body"
			rod("steel", -0.136, -0.06, 0.0042, 0.006, Color("55595c"), 0, 12)
			# alloy frame
			pr("metal", [-0.12, 0.010, 0.056, 0.010, 0.069, 0.006, 0.073, -0.002, 0.063, -0.012, 0.056, -0.024, 0.0, -0.022, -0.03, -0.011, -0.118, -0.009], 0.0262, blk, 0, 0.003)
			band("metal", [-0.034, -0.01, -0.038, -0.03, -0.03, -0.041, 0.004, -0.043, 0.016, -0.036], 0.0036, 0.011, blk); trigger(-0.004, -0.014, Color("55595c"), 0.0065)
			pr("metal", [0.012, -0.018, 0.058, -0.02, 0.063, -0.04, 0.078, -0.09, 0.079, -0.106, 0.036, -0.108, 0.026, -0.078, 0.016, -0.044], 0.024, blk, 0, 0.004)
			for s in [-1, 1]:
				pr("grip", [0.021, -0.028, 0.054, -0.028, 0.058, -0.044, 0.0715, -0.092, 0.071, -0.102, 0.0405, -0.103, 0.031, -0.076, 0.022, -0.046], 0.0055, Color("232526"), s * 0.0142, 0.002)
				for q in [Vector2(0.036, -0.036), Vector2(0.056, -0.093)]: pin("steel", Vector3(s * 0.0172, q.y, q.x), 0.0028, 0.0012, Color("75797c"))
			cur = "mag"
			if only == "mag": pr("metal", [0.026, -0.03, 0.050, -0.03, 0.0725, -0.107, 0.043, -0.108], 0.017, Color("55595c"), 0, 0.002)
			pr("metal", [0.034, -0.1065, 0.08, -0.1045, 0.081, -0.112, 0.036, -0.114], 0.0268, dark, 0, 0.002)
			cur = "body"
			pr("steel", [0.058, 0.012, 0.066, 0.012, 0.078, 0.027, 0.0755, 0.0315, 0.069, 0.029, 0.062, 0.02], 0.0075, Color("4c5053")) # hammer
			pr("metal", [-0.012, 0.003, 0.018, 0.003, 0.018, -0.002, -0.012, -0.0035], 0.003, dark, -0.0142); pin("metal", Vector3(-0.0142, -0.024, 0.012), 0.0036, 0.004, dark); pin("steel", Vector3(0, -0.004, -0.03), 0.003, 0.0275, Color("55595c"))
			cur = "slide"; _pistol_sights(-0.122, 0.048, 0.031, 0.0425); cur = "body"
			mark(f, Vector3(-0.0172, -0.064, 0.045), 0.019); mark(f, Vector3(0.0172, -0.064, 0.045), 0.019, 1.0)
		"Glock 17":
			var sl := Color("35383b")
			cur = "slide"
			pr("metal", [-0.12, -0.002, 0.066, -0.002, 0.068, 0.03, 0.064, 0.0325, -0.114, 0.0325, -0.12, 0.027], 0.0255, sl, 0, 0.0036)
			pr("steel", [-0.02, 0.018, 0.012, 0.018, 0.012, 0.0329, -0.02, 0.0329], 0.0165, Color("7e8386"), 0.0048, 0.0014)
			for s in [-1, 1]:
				for i in 6: pr("metal", [0.036 + i * 0.0048, 0.006, 0.0382 + i * 0.0048, 0.006, 0.0382 + i * 0.0048, 0.0285, 0.036 + i * 0.0048, 0.0285], 0.0009, sl.darkened(0.4), s * 0.0128, 0.0002)
			cur = "body"
			la("steel", [-0.1245, 0.0045, -0.1245, 0.0068, -0.115, 0.0068, -0.115, 0.0], 0.0205, Color("6d7174"), 0, 22); la("metal", [-0.1243, 0.0045, -0.1, 0.0045, -0.1, 0.0], 0.0205, Color("0a0a0b"), 0, 16); rod("metal", -0.1225, -0.11, 0.0038, 0.0085, dark, 0, 12)
			pr("poly", [-0.117, 0.004, 0.066, 0.004, 0.072, 0.002, 0.075, -0.004, 0.064, -0.014, 0.056, -0.026, 0.004, -0.024, -0.022, -0.011, -0.05, -0.0095, -0.117, -0.0095], 0.0262, pol, 0, 0.003)
			for i in 3: bx("poly", Vector3(0, -0.0095, -0.105 + i * 0.013), Vector3(0.0225, 0.003, 0.0065), pol.darkened(0.15), 0.0006)
			band("poly", [-0.026, -0.01, -0.034, -0.02, -0.034, -0.042, 0.004, -0.043, 0.014, -0.036], 0.0042, 0.012, pol); trigger(-0.006, -0.014, Color("2a2c2e"), 0.0075); bx("poly", Vector3(0, -0.026, -0.0085), Vector3(0.0028, 0.014, 0.003), Color("3c3f41"), 0.0004)
			pr("poly", [0.012, -0.018, 0.06, -0.018, 0.064, -0.036, 0.074, -0.068, 0.084, -0.106, 0.036, -0.108, 0.029, -0.088, 0.031, -0.08, 0.023, -0.068, 0.025, -0.06, 0.017, -0.046], 0.0285, pol, 0, 0.005)
			for s in [-1, 1]: pr("grip", [0.025, -0.032, 0.056, -0.032, 0.066, -0.068, 0.074, -0.1, 0.043, -0.1, 0.033, -0.07], 0.0012, Color("202223"), s * 0.0146, 0.0005)
			for i in 9: bx("grip", Vector3(0, -0.034 - i * 0.0078, 0.0635 + i * 0.0024), Vector3(0.017, 0.0026, 0.003), Color("202223"), 0.0005)
			cur = "mag"
			if only == "mag": pr("metal", [0.027, -0.03, 0.054, -0.03, 0.0785, -0.107, 0.043, -0.108], 0.021, Color("2a2c2e"), 0, 0.002)
			pr("poly", [0.031, -0.1075, 0.086, -0.105, 0.087, -0.111, 0.032, -0.1145], 0.031, Color("1c1d1e"), 0, 0.002)
			cur = "body"
			pr("metal", [-0.004, 0.0015, 0.02, 0.0015, 0.02, -0.0035, -0.004, -0.0035], 0.0026, dark, -0.0138); bx("metal", Vector3(0, -0.001, -0.028), Vector3(0.0285, 0.0032, 0.007), dark); bx("poly", Vector3(-0.0145, -0.028, 0.012), Vector3(0.004, 0.009, 0.006), pol); for z in [0.004, 0.022, 0.058]: pin("steel", Vector3(0, -0.008, z), 0.0018, 0.0268, dark)
			cur = "slide"; _pistol_sights(-0.11, 0.057, 0.0325, 0.0405); cur = "body"
			mark(f, Vector3(-0.0157, -0.06, 0.044), 0.018); mark(f, Vector3(0.0157, -0.06, 0.044), 0.018, 1.0)
		"Sword":
			var bl := Color("c9ced2")
			var L := [[-0.09, 0.021], [-0.62, 0.0165], [-0.74, 0.0145], [-0.82, 0.0]]
			if keep_log: log.append(["pr", PackedVector2Array([Vector2(-0.62, -0.0032), Vector2(-0.09, -0.0032), Vector2(-0.09, 0.0032), Vector2(-0.62, 0.0032)]), 0.0, 0.03, xf, "steel"])
			for i in 3: # diamond-section blade with a ground edge
				var z0: float = L[i][0]; var z1: float = L[i + 1][0]; var w0: float = L[i][1]; var w1: float = L[i + 1][1]
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						var t0 := 0.0032; var t1 := 0.0032 if i < 2 else 0.0004
						_face("steel", [Vector3(0, sy * t0, z0), Vector3(sx * w0 * 0.72, sy * t0 * 0.62, z0), Vector3(sx * w1 * 0.72, sy * t1 * 0.62, z1), Vector3(0, sy * t1, z1)], Vector3(sx * 0.1, sy, 0), bl.darkened(0.12))
						_face("steel", [Vector3(sx * w0 * 0.72, sy * t0 * 0.62, z0), Vector3(sx * w0, 0, z0), Vector3(sx * w1, 0, z1), Vector3(sx * w1 * 0.72, sy * t1 * 0.62, z1)], Vector3(sx * 0.5, sy, 0), bl.lightened(0.3))
			for sy in [-1, 1]: bx("steel", Vector3(0, sy * 0.0031, -0.3), Vector3(0.007, 0.0008, 0.4), Color("71777b"), 0.0002)
			var gd := Color("b08d3c").lerp(D.FACTIONS[f].col, 0.35)
			var k := xf
			xf = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, -0.082)); la("brass", [-0.1, 0.0, -0.098, 0.0085, -0.088, 0.0105, -0.078, 0.007, -0.025, 0.0085, 0.0, 0.012, 0.025, 0.0085, 0.078, 0.007, 0.088, 0.0105, 0.098, 0.0085, 0.1, 0.0], 0, gd); xf = k
			la("grip", [-0.074, 0.0, -0.074, 0.0125, -0.03, 0.0142, 0.02, 0.0125, 0.048, 0.0118, 0.048, 0.0], 0, Color("4a2f1f"))
			for i in 13: la("brass", [-0.071 + i * 0.0092, 0.0128, -0.07 + i * 0.0092, 0.0148, -0.0685 + i * 0.0092, 0.0148, -0.0675 + i * 0.0092, 0.0128], 0, Color("9a8650"), 0, 16)
			la("brass", [0.046, 0.0, 0.047, 0.011, 0.052, 0.0135, 0.058, 0.019, 0.068, 0.0205, 0.077, 0.017, 0.082, 0.009, 0.084, 0.0], 0, gd, 0, 24)

# ------------------------------------------------------------ first-person arms
## Trigger hand: grip centre z, y, lean in degrees, grip width, grip depth.
const GRIP := {"M4A1": [0.072, -0.066, 15.0, 0.0275, 0.036], "AK-47": [0.074, -0.074, 15.5, 0.029, 0.035], "MP5": [0.068, -0.064, 15.0, 0.029, 0.036], "M249": [0.078, -0.068, 11.0, 0.03, 0.036],
	"M24": [0.084, -0.066, 24.0, 0.046, 0.044], "M9": [0.046, -0.062, 14.0, 0.032, 0.037], "Glock 17": [0.049, -0.062, 13.0, 0.0285, 0.037], "Sword": [-0.008, 0.0, 90.0, 0.028, 0.028],
	"SCAR-H": [0.074, -0.066, 15.0, 0.029, 0.036], "P90": [0.044, -0.046, 10.0, 0.033, 0.04], "M1014": [0.078, -0.066, 15.0, 0.031, 0.038], "M82": [0.094, -0.066, 15.0, 0.033, 0.04], "Desert Eagle": [0.05, -0.066, 14.0, 0.036, 0.042]}
## Other hand under the handguard: z, underside y, width. The M4 uses its front grip and pistols use both hands.
const CRADLE := {"AK-47": [-0.225, -0.025, 0.038], "MP5": [-0.212, -0.015, 0.047], "M249": [-0.24, -0.025, 0.056], "M24": [-0.215, -0.028, 0.046],
	"SCAR-H": [-0.225, -0.02, 0.03], "P90": [-0.083, -0.018, 0.033], "M1014": [-0.23, -0.012, 0.046], "M82": [-0.255, -0.006, 0.05]}

## One plain square block from the grip back to the elbow, with a sleeve over most of it. No fingers.
func _arm(tip: Vector3, elbow: Vector3, skin: Color, top: Color) -> void:
	var k := xf
	xf = Transform3D(Basis.looking_at(tip - elbow, Vector3.UP), tip) # +Z runs towards the elbow
	var l := tip.distance_to(elbow) + 0.12
	bx("skin", Vector3(0, 0, 0.02), Vector3(0.082, 0.082, 0.12), skin, 0.0004)
	bx("cloth", Vector3(0, 0, 0.065 + l / 2), Vector3(0.09, 0.09, l), top, 0.0004)
	xf = k

static func get_arms(w: String, f: int, skin: Color, part := "") -> ArrayMesh:
	var key := "arms_%s_%d_%s%s" % [w, f, skin.to_html(), part]
	if not cache.has(key) and RealGuns.LEFT.has(w) and part != "": cache[key] = RealGuns.arms(w, f, part)
	if not cache.has(key):
		var g := Gunsmith.new()
		g.only = part
		g._arms(w, f, skin)
		cache[key] = g.build(f)
	return cache[key]

func _arms(w: String, f: int, skin: Color) -> void:
	var top: Color = D.FACTIONS[f].camo.lightened(0.2)
	var hip: Vector3 = HIP[w]
	var g: Array = GRIP[w]
	_arm(Vector3(0.012, g[1] + (0.014 if w == "Sword" else -0.012), g[0] + 0.012), Vector3(0.30, -0.42, 0.12) - hip, skin, top)
	cur = "left"
	var el := Vector3(-0.30, -0.46, -0.02) - hip # left elbow, below the view
	if w == "M4A1": _arm(Vector3(0, -0.055, -0.242), el, skin, top)
	elif CRADLE.has(w): _arm(Vector3(-0.006, CRADLE[w][1] - 0.038, CRADLE[w][0]), el, skin, top)
	elif w != "Sword": _arm(Vector3(-0.045, g[1] - 0.022, g[0] - 0.006), el, skin, top)

## Front blade (1), rear notch (2) or both (3), with white dots.
func _pistol_sights(zf: float, zr: float, y: float, line: float, which := 3) -> void:
	var d := Color("1f2122")
	var h := line - y
	var k := xf
	if which & 1:
		pr("metal", [zf - 0.004, y - 0.001, zf + 0.004, y - 0.001, zf + 0.003, line, zf - 0.001, line], 0.0036, d, 0, 0.0004)
		xf = Transform3D(Basis.IDENTITY, Vector3(0, line - 0.0024, zf + 0.0034)); rod("glow", -0.003, 0.0004, 0.0012, 0, Color("e8e8e0"), 0, 10); xf = k
	if which & 2:
		pr("metal", [zr - 0.005, y - 0.001, zr + 0.005, y - 0.001, zr + 0.004, y + h * 0.45, zr - 0.002, y + h * 0.45], 0.021, d, 0, 0.0006)
		for s in [-1, 1]:
			pr("metal", [zr - 0.004, y, zr + 0.0045, y, zr + 0.0038, line, zr - 0.0015, line], 0.0074, d, s * 0.0065, 0.0005)
			xf = Transform3D(Basis.IDENTITY, Vector3(s * 0.0065, line - 0.0027, zr + 0.0041)); rod("glow", -0.003, 0.0004, 0.0011, 0, Color("e8e8e0"), 0, 10); xf = k

func _red_dot(b: Vector3, h: float) -> void:
	var d := Color("2a2c2e")
	pr("metal", [b.z - 0.033, b.y, b.z + 0.033, b.y, b.z + 0.028, b.y + 0.031, b.z - 0.028, b.y + 0.031], 0.025, d, 0, 0.003) # mount
	for z in [-0.02, 0.02]: pin("steel", Vector3(0.0155, b.y + 0.007, b.z + z), 0.0052, 0.007, Color("5b5f62"), 10)
	var y := b.y + h
	la("metal", [b.z - 0.034, 0.0182, b.z - 0.034, 0.0215, b.z - 0.026, 0.0222, b.z + 0.026, 0.0215, b.z + 0.032, 0.0205, b.z + 0.032, 0.0182], y, d, 0, 32) # tube
	la("metal", [b.z + 0.032, 0.0182, b.z - 0.034, 0.0181], y, Color("141516"), 0, 32)
	for i in 32: # inside wall, seen when aiming
		var a := TAU * i / 32.0
		var c := TAU * (i + 1) / 32.0
		var u := Vector3(cos(a), sin(a), 0) * 0.018
		var v := Vector3(cos(c), sin(c), 0) * 0.018
		var o := Vector3(0, y, 0)
		_face("poly", [o + u + Vector3(0, 0, b.z - 0.033), o + v + Vector3(0, 0, b.z - 0.033), o + v + Vector3(0, 0, b.z + 0.031), o + u + Vector3(0, 0, b.z + 0.031)], -(u + v), Color("0e0f10"))
	post("metal", Vector3(0, y + 0.0235, b.z), 0.0072, 0.007, d); pin("metal", Vector3(0.0245, y, b.z), 0.0088, 0.008, d); pin("metal", Vector3(0.0285, y, b.z), 0.0074, 0.003, Color("3c3f41"))
	la("glass", [b.z - 0.03, 0.0, b.z - 0.03, 0.018], y, Color(0.75, 0.45, 0.4, 0.16), 0, 28)
	la("glow", [b.z - 0.028, 0.0012, b.z - 0.0278, 0.0], y, Color("ff2a1c"), 0, 10)
