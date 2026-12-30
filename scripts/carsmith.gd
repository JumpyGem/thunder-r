class_name Carsmith
extends RefCounted
## Real-looking cars. A body is a row of cross sections from nose (-Z) to tail; panels, glass, lights and trim are then laid onto that skin.

## body: [z, half width, underside, shoulder height, deck half width, deck height at the centre]
## cab: windscreen base z, windscreen top z, roof end z, rear glass end z, roof height, roof half width, z where the side glass ends
const S := {
	"Corsa Nera S": {"look": "wedge", "ax": [-1.38, 1.36], "r": [0.35, 0.365], "tw": [0.25, 0.33], "cab": [-1.12, -0.1, 0.42, 1.95, 1.14, 0.56, 0.62], "seat": 0.12, "accent": Color("d8dadc"), "caliper": Color("e0a010"), "body": [
		[-2.38, 0.60, 0.19, 0.40, 0.50, 0.42], [-2.22, 0.86, 0.13, 0.50, 0.72, 0.49], [-1.85, 0.98, 0.12, 0.70, 0.78, 0.60], [-1.38, 1.0, 0.12, 0.79, 0.78, 0.71], [-1.0, 0.985, 0.12, 0.77, 0.76, 0.79], [-0.4, 0.95, 0.12, 0.80, 0.76, 0.85],
		[0.3, 0.965, 0.12, 0.85, 0.78, 0.88], [0.8, 1.0, 0.12, 0.90, 0.80, 0.92], [1.36, 1.02, 0.12, 0.92, 0.80, 0.93], [1.95, 1.01, 0.20, 0.90, 0.80, 0.91], [2.38, 0.93, 0.36, 0.84, 0.78, 0.87]]},
	"Toro Furia": {"like": "Corsa Nera S", "wing": true, "accent": Color("17181a"), "caliper": Color("d8331f")},
	"Vantiro GT": {"look": "curve", "ax": [-1.36, 1.36], "r": [0.345, 0.36], "tw": [0.25, 0.32], "cab": [-0.98, -0.02, 0.45, 1.75, 1.20, 0.57, 0.74], "seat": 0.16, "accent": Color("17181a"), "caliper": Color("d8331f"), "smooth": true, "body": [
		[-2.32, 0.52, 0.22, 0.44, 0.40, 0.47], [-2.16, 0.80, 0.14, 0.56, 0.64, 0.57], [-1.8, 0.95, 0.12, 0.74, 0.72, 0.68], [-1.36, 0.985, 0.12, 0.84, 0.72, 0.76], [-0.95, 0.96, 0.12, 0.81, 0.74, 0.83], [-0.4, 0.92, 0.12, 0.83, 0.75, 0.88],
		[0.25, 0.93, 0.12, 0.87, 0.77, 0.90], [0.8, 0.985, 0.12, 0.93, 0.78, 0.95], [1.36, 1.005, 0.12, 0.97, 0.78, 0.98], [1.9, 0.99, 0.18, 0.96, 0.80, 0.99], [2.2, 0.94, 0.30, 0.95, 0.82, 0.99], [2.32, 0.88, 0.36, 0.90, 0.80, 0.94]]},
	"Manta 427": {"look": "long", "ax": [-1.40, 1.32], "r": [0.345, 0.355], "tw": [0.25, 0.31], "cab": [-0.42, 0.34, 0.80, 1.72, 1.23, 0.55, 1.12], "seat": 0.62, "accent": Color("eef0f0"), "caliper": Color("d8331f"), "smooth": true, "body": [
		[-2.30, 0.56, 0.24, 0.46, 0.44, 0.50], [-2.14, 0.82, 0.15, 0.60, 0.62, 0.61], [-1.82, 0.94, 0.13, 0.78, 0.66, 0.74], [-1.40, 0.97, 0.13, 0.88, 0.64, 0.84], [-0.95, 0.945, 0.13, 0.86, 0.66, 0.90], [-0.42, 0.90, 0.13, 0.86, 0.72, 0.93],
		[0.3, 0.89, 0.13, 0.88, 0.74, 0.93], [0.85, 0.95, 0.13, 0.93, 0.74, 0.95], [1.32, 0.985, 0.13, 0.97, 0.74, 0.97], [1.75, 0.965, 0.18, 0.95, 0.76, 0.97], [2.12, 0.91, 0.28, 0.93, 0.78, 0.97], [2.26, 0.86, 0.34, 0.88, 0.76, 0.92]]},
	"Hopper": {"look": "road", "ax": [-1.22, 1.22], "r": [0.31, 0.31], "tw": [0.2, 0.2], "cab": [-0.98, -0.28, 1.20, 1.72, 1.47, 0.60, 9.0], "seat": 0.1, "rear": 0.92, "accent": Color("b9bdc0"), "caliper": Color("555a5e"), "smooth": true, "body": [
		[-1.90, 0.62, 0.26, 0.62, 0.52, 0.66], [-1.76, 0.78, 0.18, 0.74, 0.64, 0.77], [-1.22, 0.84, 0.17, 0.86, 0.68, 0.90], [-0.9, 0.845, 0.17, 0.90, 0.70, 0.97], [0.4, 0.85, 0.17, 0.94, 0.74, 0.98], [1.22, 0.85, 0.18, 0.96, 0.74, 0.99], [1.72, 0.82, 0.24, 0.96, 0.72, 0.99], [1.90, 0.76, 0.30, 0.90, 0.68, 0.93]]},
	"Marlowe Estate": {"look": "road", "ax": [-1.42, 1.40], "r": [0.335, 0.335], "tw": [0.22, 0.22], "cab": [-0.92, -0.18, 1.72, 2.22, 1.50, 0.62, 9.0], "seat": 0.25, "rear": 1.15, "accent": Color("c9cdd0"), "caliper": Color("555a5e"), "smooth": true, "body": [
		[-2.36, 0.68, 0.26, 0.62, 0.56, 0.66], [-2.2, 0.84, 0.18, 0.74, 0.68, 0.77], [-1.42, 0.915, 0.17, 0.87, 0.72, 0.89], [-0.9, 0.92, 0.17, 0.91, 0.76, 0.96], [0.4, 0.925, 0.17, 0.95, 0.78, 0.98], [1.40, 0.925, 0.18, 0.97, 0.78, 1.0], [2.15, 0.89, 0.24, 0.97, 0.77, 1.0], [2.36, 0.83, 0.32, 0.90, 0.72, 0.94]]},
	"Hopper RS": {"like": "Hopper", "rs": true, "sporty": true, "accent": Color("17181a"), "caliper": Color("d8331f")},
	"Taxi": {"like": "Marlowe Estate", "taxi": true, "accent": Color("26292c"), "rear": 0.96, "cab": [-0.92, -0.18, 1.14, 1.80, 1.50, 0.62, 9.0]},
	"Pip": {"look": "cute", "ax": [-1.05, 1.05], "r": [0.27, 0.27], "tw": [0.17, 0.17], "cab": [-0.72, -0.30, 0.85, 1.50, 1.42, 0.55, 9.0], "seat": 0.02, "rear": 0.66, "roof": Color("f3efe2"), "accent": Color("d5d8da"), "caliper": Color("555a5e"), "smooth": true, "body": [
		[-1.66, 0.50, 0.26, 0.56, 0.40, 0.62], [-1.5, 0.66, 0.20, 0.70, 0.50, 0.76], [-1.05, 0.74, 0.18, 0.80, 0.56, 0.86], [-0.7, 0.755, 0.17, 0.84, 0.60, 0.92], [0.4, 0.76, 0.17, 0.88, 0.63, 0.93], [1.05, 0.755, 0.18, 0.90, 0.62, 0.93], [1.5, 0.70, 0.24, 0.86, 0.56, 0.90], [1.66, 0.60, 0.30, 0.76, 0.48, 0.80]]},
	"Cielo Spyder": {"look": "cute", "open": true, "ax": [-1.22, 1.20], "r": [0.32, 0.32], "tw": [0.21, 0.22], "cab": [-0.62, -0.14, 0.72, 0.95, 1.20, 0.58, 0.0], "seat": 0.30, "accent": Color("d5d8da"), "caliper": Color("555a5e"), "smooth": true, "body": [
		[-2.02, 0.66, 0.24, 0.50, 0.50, 0.54], [-1.88, 0.80, 0.16, 0.62, 0.60, 0.65], [-1.22, 0.865, 0.15, 0.78, 0.64, 0.82], [-0.62, 0.85, 0.15, 0.81, 0.70, 0.88], [0.3, 0.85, 0.15, 0.84, 0.72, 0.87], [1.20, 0.875, 0.16, 0.88, 0.70, 0.91], [1.75, 0.84, 0.22, 0.85, 0.68, 0.89], [2.0, 0.78, 0.30, 0.78, 0.64, 0.82]]},
	"Brawler 70": {"look": "muscle", "ax": [-1.50, 1.45], "r": [0.345, 0.365], "tw": [0.24, 0.31], "cab": [-0.62, 0.02, 0.75, 1.85, 1.32, 0.58, 1.05], "seat": 0.42, "accent": Color("17181a"), "caliper": Color("555a5e"), "smooth": true, "body": [
		[-2.42, 0.80, 0.28, 0.72, 0.66, 0.76], [-2.32, 0.90, 0.22, 0.80, 0.70, 0.84], [-1.5, 0.94, 0.20, 0.88, 0.72, 0.92], [-0.62, 0.935, 0.19, 0.90, 0.74, 0.96], [0.4, 0.935, 0.19, 0.93, 0.76, 0.96], [1.0, 0.955, 0.19, 0.97, 0.77, 0.98], [1.45, 0.965, 0.20, 0.99, 0.77, 1.0], [2.1, 0.94, 0.26, 0.97, 0.77, 1.0], [2.42, 0.90, 0.34, 0.92, 0.74, 0.95]]},
	"Volta": {"look": "sleek", "ax": [-1.45, 1.42], "r": [0.35, 0.35], "tw": [0.23, 0.23], "cab": [-1.20, -0.30, 1.10, 2.20, 1.45, 0.60, 9.0], "seat": 0.08, "rear": 0.90, "sporty": true, "roof": Color("15181b"), "accent": Color("15181b"), "caliper": Color("2f9ec4"), "smooth": true, "body": [
		[-2.38, 0.66, 0.24, 0.56, 0.54, 0.60], [-2.2, 0.86, 0.16, 0.70, 0.66, 0.72], [-1.45, 0.935, 0.15, 0.84, 0.70, 0.83], [-1.1, 0.935, 0.15, 0.88, 0.72, 0.90], [0.4, 0.94, 0.15, 0.93, 0.76, 0.96], [1.42, 0.95, 0.16, 0.98, 0.76, 1.0], [2.1, 0.91, 0.22, 1.0, 0.76, 1.03], [2.38, 0.84, 0.32, 0.95, 0.72, 1.0]]},
	"Regent": {"look": "royal", "ax": [-1.75, 1.75], "r": [0.39, 0.39], "tw": [0.25, 0.25], "cab": [-0.72, -0.10, 1.60, 2.25, 1.66, 0.64, 9.0], "lift": 0.17, "seat": 0.28, "rear": 1.30, "two_tone": Color("8b9196"), "accent": Color("c4c8cb"), "caliper": Color("555a5e"), "smooth": true, "body": [
		[-2.8, 0.80, 0.30, 0.86, 0.60, 0.98], [-2.68, 0.90, 0.22, 0.92, 0.62, 1.02], [-1.75, 0.97, 0.20, 1.0, 0.66, 1.07], [-0.72, 0.98, 0.20, 1.04, 0.76, 1.10], [0.5, 0.98, 0.20, 1.07, 0.80, 1.10], [1.75, 0.975, 0.21, 1.08, 0.80, 1.10], [2.55, 0.93, 0.28, 1.02, 0.76, 1.06], [2.8, 0.88, 0.36, 0.94, 0.70, 0.98]]},
	"Ridgeback": {"look": "boxy", "spare": true, "rack": true, "ax": [-1.42, 1.42], "r": [0.41, 0.41], "tw": [0.27, 0.27], "cab": [-0.95, -0.62, 1.95, 2.18, 1.92, 0.74, 9.0], "lift": 0.45, "seat": 0.05, "rear": 0.98, "accent": Color("1d2022"), "caliper": Color("555a5e"), "body": [
		[-2.25, 0.84, 0.48, 1.06, 0.74, 1.10], [-2.2, 0.90, 0.44, 1.12, 0.78, 1.16], [-1.42, 0.94, 0.42, 1.15, 0.80, 1.19], [-0.9, 0.95, 0.42, 1.18, 0.82, 1.22], [1.42, 0.95, 0.42, 1.18, 0.84, 1.20], [2.2, 0.95, 0.46, 1.18, 0.84, 1.20], [2.25, 0.93, 0.48, 1.16, 0.82, 1.18]]},
	"Drover": {"look": "boxy", "bed": [1.22, 2.62, 0.96], "ax": [-1.65, 1.72], "r": [0.42, 0.42], "tw": [0.27, 0.27], "cab": [-1.05, -0.50, 1.02, 1.14, 1.86, 0.70, 9.0], "lift": 0.39, "seat": -0.10, "rear": 0.62, "accent": Color("c9cdd0"), "caliper": Color("555a5e"), "body": [
		[-2.7, 0.86, 0.46, 1.02, 0.74, 1.08], [-2.62, 0.93, 0.42, 1.08, 0.78, 1.14], [-1.65, 0.97, 0.40, 1.12, 0.80, 1.18], [-1.0, 0.97, 0.40, 1.14, 0.82, 1.20], [1.1, 0.97, 0.40, 1.20, 0.84, 1.22], [2.6, 0.96, 0.46, 1.20, 0.84, 1.22], [2.7, 0.94, 0.48, 1.18, 0.82, 1.20]]},
	"Astore V12": {"look": "hyper", "ax": [-1.35, 1.35], "r": [0.335, 0.35], "tw": [0.24, 0.24], "cab": [-1.05, -0.12, 0.45, 1.95, 1.08, 0.54, 0.62], "seat": 0.31, "accent": Color("17181a"), "caliper": Color("e0511e"), "smooth": true, "body": [
		[-2.35, 0.60, 0.16, 0.40, 0.46, 0.42], [-2.1, 0.91, 0.12, 0.52, 0.66, 0.52], [-1.8, 0.98, 0.11, 0.68, 0.70, 0.62], [-1.35, 0.98, 0.11, 0.78, 0.70, 0.68], [-0.9, 0.96, 0.11, 0.76, 0.72, 0.74], [-0.3, 0.93, 0.11, 0.76, 0.74, 0.80], [0.3, 0.94, 0.11, 0.80, 0.76, 0.84], [0.9, 1.01, 0.11, 0.92, 0.78, 0.94], [1.35, 1.02, 0.11, 0.94, 0.78, 0.96], [1.9, 1.01, 0.16, 0.90, 0.78, 0.90], [2.33, 0.95, 0.24, 0.86, 0.74, 0.86]]},
	"Zenith": {"look": "hyper", "ax": [-1.34, 1.34], "r": [0.35, 0.37], "tw": [0.26, 0.34], "cab": [-1.25, -0.20, 0.35, 2.05, 1.12, 0.54, 0.55], "seat": 0.04, "accent": Color("17181a"), "roof": Color("15181b"), "caliper": Color("2fc4d8"), "smooth": true, "body": [
		[-2.28, 0.60, 0.16, 0.40, 0.46, 0.42], [-2.1, 0.88, 0.11, 0.54, 0.66, 0.54], [-1.7, 0.985, 0.10, 0.76, 0.70, 0.62], [-1.34, 1.0, 0.10, 0.84, 0.68, 0.68], [-0.95, 0.96, 0.10, 0.78, 0.70, 0.76], [-0.3, 0.90, 0.10, 0.78, 0.72, 0.84], [0.35, 0.92, 0.10, 0.84, 0.74, 0.87], [0.85, 0.99, 0.10, 0.91, 0.76, 0.92], [1.34, 1.02, 0.10, 0.95, 0.76, 0.93], [1.9, 1.0, 0.18, 0.92, 0.76, 0.92], [2.25, 0.93, 0.34, 0.86, 0.72, 0.88]]},
	"Police car": {"like": "Marlowe Estate", "accent": Color("26292c"), "rear": 0.96, "cab": [-0.92, -0.18, 1.14, 1.80, 1.50, 0.62, 9.0]},
}
static var mats := {}
var st := {}
var g := {}
var body: Array = []

static func style(model: String) -> Dictionary:
	if not S.has(model): return {}
	var d: Dictionary = S[model].duplicate()
	if d.has("like"): d.merge(S[d.like])
	return d

static func mat(n: String) -> Material:
	if mats.has(n): return mats[n]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	match n:
		"paint": m.metallic = 0.35; m.roughness = 0.24; m.metallic_specular = 0.7
		"trim": m.roughness = 0.62; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"metal": m.metallic = 0.75; m.roughness = 0.32; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"light": m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"glass": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.06; m.metallic = 0.3; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats[n] = m
	return m

# ------------------------------------------------------------ surface
## The cross section at z, by smooth or straight blending of the stations.
func sec(z: float) -> PackedFloat32Array:
	var o := PackedFloat32Array(); o.resize(5)
	var i := 0
	while i < body.size() - 2 and z > body[i + 1][0]: i += 1
	var a: Array = body[i]
	var b: Array = body[i + 1]
	var t := clampf((z - a[0]) / (b[0] - a[0]), 0, 1)
	for k in 5:
		if st.has("smooth"):
			var p: Array = body[maxi(i - 1, 0)]
			var n: Array = body[mini(i + 2, body.size() - 1)]
			o[k] = cubic_interpolate_in_time(a[k + 1], b[k + 1], p[k + 1], n[k + 1], t, b[0] - a[0], (p[0] - a[0]) if i > 0 else -0.1, (n[0] - a[0]) if i + 2 < body.size() else b[0] - a[0] + 0.1)
		else: o[k] = lerpf(a[k + 1], b[k + 1], t)
	return o

## Half width of the flank at height y.
func side_x(z: float, y: float) -> float:
	var s := sec(z)
	var ym := lerpf(s[1], s[2], 0.5)
	if y >= s[2]: return lerpf(s[0] - 0.05, s[3], clampf((y - s[2]) / 0.03, 0, 1))
	if y > ym: return lerpf(s[0], s[0] - 0.05, pow((y - ym) / (s[2] - ym), 2.0))
	return lerpf(s[0] - 0.07, s[0], clampf((y - s[1]) / (ym - s[1]), 0, 1))

func deck_y(z: float, x: float) -> float:
	var s := sec(z)
	x = absf(x)
	if x > s[3]: return lerpf(s[2] + 0.02, s[2], clampf((x - s[3]) / maxf(s[0] - 0.05 - s[3], 0.01), 0, 1))
	var u := x / s[3]
	return lerpf(s[4], s[2] + 0.02, u * u)

func arch(z: float) -> float:
	var h := 0.0
	for i in 2:
		var r: float = st.r[i] + 0.055
		var d: float = absf(z - st.ax[i])
		if d < r: h = maxf(h, st.r[i] + sqrt(r * r - d * d))
	return h

func roof_y(z: float) -> float:
	var c: Array = st.cab
	if z < c[1]: var t: float = (z - c[0]) / (c[1] - c[0]); return lerpf(deck_y(c[0], 0), c[4], t if not st.has("smooth") else t * (1.12 - 0.12 * t))
	if z <= c[2]: return c[4] + 0.025 * sin(PI * (z - c[1]) / (c[2] - c[1]))
	var t: float = clampf((z - c[2]) / (c[3] - c[2]), 0, 1)
	return lerpf(c[4], deck_y(c[3], 0) + 0.004, t if not st.look in ["curve", "long", "hyper"] else t * t * 0.45 + t * 0.55)

func roof_x(z: float) -> float:
	var s := sec(z)
	var y := roof_y(z)
	var b: float = s[2] + 0.02
	return lerpf(s[3], st.cab[5], clampf((y - b) / (st.cab[4] - b), 0, 1))

# ------------------------------------------------------------ mesh pieces
func face(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	if not g.has(m): g[m] = [PackedVector3Array(), PackedColorArray()]
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14: n = (d - a).cross(c - a)
	if n.dot(out) < 0: var t := b; b = d; d = t
	for q in [[a, b, c], [a, c, d]]:
		if (q[1] - q[0]).cross(q[2] - q[0]).length_squared() < 1e-13: continue
		g[m][0].append_array(PackedVector3Array(q)); g[m][1].append_array([col, col, col])

func both(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	var f := Vector3(-1, 1, 1)
	face(m, a, b, c, d, col, out); face(m, a * f, b * f, c * f, d * f, col, out * f)

func box(m: String, c: Vector3, s: Vector3, col: Color, xf := Transform3D.IDENTITY) -> void:
	var h := s / 2
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO; n[ax] = sg
			var u := Vector3.ZERO; u[(ax + 1) % 3] = h[(ax + 1) % 3]
			var v := Vector3.ZERO; v[(ax + 2) % 3] = h[(ax + 2) % 3]
			var o := c + n * h[ax]
			face(m, xf * (o - u - v), xf * (o + u - v), xf * (o + u + v), xf * (o - u + v), col, xf.basis * n)

func box2(m: String, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	for sx in [1.0, -1.0]: box(m, Vector3.ZERO, s, col, Transform3D(Basis.from_euler(rot * Vector3(1, sx, sx)), Vector3(c.x * sx, c.y, c.z)))

func ring(m: String, c: Vector3, ax: Vector3, r0: float, r1: float, w0: float, w1: float, col: Color, n := 20) -> void:
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	for i in n:
		var a := u * cos(TAU * i / n) + v * sin(TAU * i / n)
		var b := u * cos(TAU * (i + 1) / n) + v * sin(TAU * (i + 1) / n)
		face(m, c + a * r0 + ax * w0, c + b * r0 + ax * w0, c + b * r1 + ax * w1, c + a * r1 + ax * w1, col, (a + b) * absf(w1 - w0) + ax * signf(w0 + w1 + 1e-6) * absf(r1 - r0))

## Quads laid on the skin, given as four corners. Flank: (z, y). Deck: (x, z). Ends: (x, y).
func flank(m: String, p: Array, col: Color, lift := 0.005, n := 5) -> void:
	_lay(m, p, col, n, func(q: Vector2): return Vector3(side_x(q.x, q.y) + lift, q.y, q.x), Vector3(1, 0.1, 0))
func deck(m: String, p: Array, col: Color, lift := 0.005, n := 5) -> void:
	_lay(m, p, col, n, func(q: Vector2): return Vector3(q.x, deck_y(q.y, q.x) + lift, q.y), Vector3(0, 1, 0))
func nose(m: String, p: Array, col: Color, back := false, lift := 0.008, n := 5) -> void:
	_lay(m, p, col, n * 2, func(q: Vector2): return Vector3(q.x, q.y, _end(q.x, q.y, back) + ((lift if back else -lift - 0.010))), Vector3(0, 0, 1 if back else -1), 6)
func _lay(m: String, p: Array, col: Color, n: int, fn: Callable, out: Vector3, rows := 2) -> void:
	var P := func(u: float, v: float) -> Vector3: return fn.call(p[0].lerp(p[1], u).lerp(p[3].lerp(p[2], u), v))
	var f := 1.0 / rows
	for j in rows:
		for i in n: both(m, P.call(float(i) / n, j * f), P.call(float(i + 1) / n, j * f), P.call(float(i + 1) / n, (j + 1) * f), P.call(float(i) / n, (j + 1) * f), col, out)
func _end(x: float, y: float, back: bool) -> float:
	var z0: float = body[0][0]
	var z1: float = body[-1][0]
	for i in 160:
		var z := z1 - i * 0.006 if back else z0 + i * 0.006
		var s := sec(z)
		if side_x(z, clampf(y, s[1], s[2])) >= absf(x) and y <= deck_y(z, x) and y >= s[1] - 0.05: return z
	return z1 if back else z0

func mesh(only: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	for m in only:
		if not g.has(m): continue
		var V: PackedVector3Array = g[m][0]
		var N := PackedVector3Array(); N.resize(V.size())
		var at := {}
		var fn := PackedVector3Array()
		for i in range(0, V.size(), 3):
			var n := (V[i + 2] - V[i]).cross(V[i + 1] - V[i])
			for k in 3:
				fn.append(n)
				var key := Vector3i((V[i + k] * 2000.0).round())
				if at.has(key): at[key].append(i + k)
				else: at[key] = [i + k]
		var lim := cos(deg_to_rad(34.0 if st.has("smooth") else 16.0))
		for key in at:
			for i in at[key]:
				var s := Vector3.ZERO
				var me := fn[i].normalized()
				for j in at[key]: if me.dot(fn[j].normalized()) > lim: s += fn[j]
				N[i] = s.normalized()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = g[m][1]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, mat(m))
	return out

# ------------------------------------------------------------ hitbox
## Two solid shapes that follow the real outline: the body and the cabin.
static func hulls(model: String) -> Array:
	var c := Carsmith.new()
	c.st = style(model); c.body = c.st.body
	var lo := PackedVector3Array()
	for b in c.body:
		var s := c.sec(b[0])
		for x in [-1.0, 1.0]:
			lo.append(Vector3(x * (s[0] - 0.03), maxf(s[1], 0.27), b[0])); lo.append(Vector3(x * (s[0] - 0.03), s[2], b[0])); lo.append(Vector3(x * s[3], maxf(s[2], s[4]), b[0]))
	var hi := PackedVector3Array()
	var k: Array = c.st.cab
	for x in [-1.0, 1.0]:
		for z in [k[0], k[3]]: hi.append(Vector3(x * c.sec(z)[3], c.sec(z)[2] - 0.1, z)); hi.append(Vector3(x * c.sec(z)[3], c.sec(z)[2] + 0.02, z))
		for z in [k[1], k[2]]: hi.append(Vector3(x * k[5], k[4], z))
	return [lo, hi]

# ------------------------------------------------------------ the car
static func build(model: String, col: Color) -> Dictionary:
	var c := Carsmith.new()
	c.st = style(model)
	c.body = c.st.body
	return c._car(model, col)

func _car(model: String, col: Color) -> Dictionary:
	var c: Array = st.cab
	var z0: float = body[0][0]
	var z1: float = body[-1][0]
	var blk := Color("141618")
	var inr := Color("26282b")
	var L: float = st.get("lift", 0.0) # tall cars carry their seats and floor higher
	var out := {}
	# --- skin
	var zs := []
	var n := int((z1 - z0) / 0.055)
	for i in n + 1: zs.append(lerpf(z0, z1, float(i) / n))
	for i in 2:
		var r: float = st.r[i] + 0.055
		for a in 13: zs.append(st.ax[i] - r * cos(PI * a / 12.0) * 0.9999)
	for v in [c[0], c[1], c[2], c[3], c[6]]: if v < z1: zs.append(v)
	zs.sort()
	var zz := [zs[0]]
	for v in zs: if v - zz[-1] > 0.006: zz.append(v)
	zs = zz
	var rows := []
	for z in zs:
		var s := sec(z)
		var lo := maxf(s[1], arch(z))
		var R := []
		for k in 7: var y := lerpf(lo, s[2], k / 6.0); R.append(Vector3(side_x(z, y), y, z))
		R.append(Vector3(s[3], s[2] + 0.02, z))
		var D := []
		for k in 5: var x: float = s[3] * (1.0 - k / 4.0); D.append(Vector3(x, deck_y(z, x), z))
		rows.append([R, D, lo])
	for i in rows.size() - 1:
		var A: Array = rows[i]
		var B: Array = rows[i + 1]
		var z: float = (zs[i] + zs[i + 1]) / 2
		for k in 7: both("paint", A[0][k], B[0][k], B[0][k + 1], A[0][k + 1], col, Vector3(1, 0.3 if k < 6 else 3.0, 0))
		if st.has("bed") and z > c[3]: _bed(A[0][7], B[0][7], z, col)
		elif z < c[0] or z > c[3]:
			for k in 4: both("paint", A[1][k], B[1][k], B[1][k + 1], A[1][k + 1], col if not st.has("two_tone") or z > c[0] else st.two_tone, Vector3.UP)
		# wheel wells and the floor
		var p: Vector3 = A[0][0]
		var q: Vector3 = B[0][0]
		if arch(z) > 0: both("trim", p, q, Vector3(q.x - 0.42, q.y, q.z), Vector3(p.x - 0.42, p.y, p.z), Color("0b0c0d"), Vector3.DOWN)
		else: both("trim", p, q, Vector3(0, q.y, q.z), Vector3(0, p.y, p.z), Color("0b0c0d"), Vector3.DOWN)
	for i in 2: # inner walls so nothing shows through behind the wheels
		var x: float = side_x(st.ax[i], 0.5) - 0.40
		box2("trim", Vector3(x, 0.42 + L * 0.4, st.ax[i]), Vector3(0.02, 0.6, 0.86 + L * 0.3), Color("0b0c0d"))
	for e in [0, rows.size() - 1]:
		var R: Array = rows[e][0]
		var top: float = rows[e][1][4].y
		for k in 7: both("paint", R[k], R[k + 1], Vector3(0, lerpf(rows[e][2], top, (k + 1) / 7.0), R[0].z), Vector3(0, lerpf(rows[e][2], top, k / 7.0), R[0].z), col, Vector3(0, 0, -1 if e == 0 else 1))
	# --- cabin
	var cz := []
	for z in zs: if z >= c[0] - 0.001 and z <= c[3] + 0.001: cz.append(z)
	var tint := Color(0.05, 0.07, 0.08, 0.72)
	var roofc: Color = col if not st.has("roof") else st.roof
	for i in cz.size() - 1:
		var a: float = cz[i]
		var b: float = cz[i + 1]
		var m := (a + b) / 2
		var ba := Vector3(sec(a)[3], sec(a)[2] + 0.02, a)
		var bb := Vector3(sec(b)[3], sec(b)[2] + 0.02, b)
		var ra := Vector3(roof_x(a), maxf(roof_y(a) - 0.02, ba.y), a)
		var rb := Vector3(roof_x(b), maxf(roof_y(b) - 0.02, bb.y), b)
		if st.has("open") and m > c[1]:
			if m > c[2] - 0.02: both("paint", ba, bb, Vector3(0, deck_y(b, 0) + 0.01, b), Vector3(0, deck_y(a, 0) + 0.01, a), col, Vector3.UP)
			both("trim", ba - Vector3(0.03, 0, 0), bb - Vector3(0.03, 0, 0), Vector3(bb.x - 0.05, 0.2, b), Vector3(ba.x - 0.05, 0.2, a), inr, Vector3.LEFT)
			both("trim", ba, bb, bb - Vector3(0.05, 0, 0), ba - Vector3(0.05, 0, 0), blk, Vector3.UP)
			continue
		if m < c[6]: both("glass", ba, bb, rb, ra, tint, Vector3(1, 0.4, 0))
		else: both("paint", ba, bb, rb, ra, col, Vector3(1, 0.4, 0))
		var glass: bool = m < c[1] or m > c[2]
		var ta := Vector3(ra.x * 0.55, lerpf(ra.y, roof_y(a) + 0.012, 0.75), a)
		var tb := Vector3(rb.x * 0.55, lerpf(rb.y, roof_y(b) + 0.012, 0.75), b)
		var ca := Vector3(0, roof_y(a) + 0.012, a)
		var cb := Vector3(0, roof_y(b) + 0.012, b)
		var k := "glass" if glass else "paint"
		var kc := tint if glass else roofc
		both(k, ra, rb, tb, ta, kc, Vector3.UP); both(k, ta, tb, cb, ca, kc, Vector3.UP)
		if not glass: both("trim", ra - Vector3(0.02, 0.03, 0), rb - Vector3(0.02, 0.03, 0), cb - Vector3(0, 0.035, 0), ca - Vector3(0, 0.035, 0), Color("8b8780"), Vector3.DOWN)
		# painted roof edge, running down as the front and rear pillars
		var w := 0.055 if m < c[1] else 0.075
		for h in [0.0]:
			both("paint", ra + Vector3(0.004, -w * 0.8, 0), rb + Vector3(0.004, -w * 0.8, 0), rb + Vector3(0.004, 0.006, 0), ra + Vector3(0.004, 0.006, 0), roofc, Vector3(1, 0.3, 0))
			both("paint", ra + Vector3(0.004, 0.006, 0), rb + Vector3(0.004, 0.006, 0), rb + Vector3(-w, 0.022, 0), ra + Vector3(-w, 0.022, 0), roofc, Vector3.UP)
			both("trim", ra + Vector3(-0.012, -w * 0.8, 0), rb + Vector3(-0.012, -w * 0.8, 0), rb + Vector3(-w, 0.0, 0), ra + Vector3(-w, 0.0, 0), inr, Vector3(-1, 0, 0))
		# door cards inside, and the shelf behind the seats
		both("trim", ba - Vector3(0.03, 0, 0), bb - Vector3(0.03, 0, 0), Vector3(bb.x - 0.05, 0.2, b), Vector3(ba.x - 0.05, 0.2, a), inr, Vector3.LEFT)
		both("trim", ba, bb, bb - Vector3(0.035, 0, 0), ba - Vector3(0.035, 0, 0), blk, Vector3.UP)
	var seat: float = st.seat
	var two: bool = not st.has("rear")
	var bulk: float = seat + 0.42 if two else c[2] - 0.05
	var by: float = sec(bulk)[2] + 0.02
	box("trim", Vector3(0, (by + 0.2 + L) / 2, bulk), Vector3(sec(bulk)[3] * 2 - 0.08, by - 0.2 - L, 0.05), inr)
	box("trim", Vector3(0, by - 0.02, (bulk + c[3]) / 2), Vector3(minf(sec(bulk)[3], sec(c[3])[3]) * 2 - 0.02, 0.03, c[3] - bulk), blk)
	var mid: float = (c[0] + bulk) / 2
	box("trim", Vector3(0, 0.2 + L, mid), Vector3(sec(mid)[3] * 2 - 0.06, 0.03, bulk - c[0]), Color("1b1c1e"))
	box("trim", Vector3(0, (deck_y(c[0], 0.6) + 0.16) / 2, c[0] + 0.02), Vector3(sec(c[0])[3] * 2 - 0.02, deck_y(c[0], 0.6) - 0.18, 0.03), inr)
	# dashboard, wheel, console and seats
	var dz: float = seat - 0.72
	var dy: float = sec(dz)[2] - 0.0
	box("trim", Vector3(0, dy - 0.10, (c[0] + dz) / 2), Vector3(sec(dz)[3] * 2 - 0.1, 0.16, absf(dz - c[0]) + 0.1), inr)
	box("trim", Vector3(-0.36, dy + 0.0, dz - 0.03), Vector3(0.36, 0.07, 0.16), blk)
	box("light", Vector3(-0.36, dy - 0.03, dz + 0.055), Vector3(0.26, 0.07, 0.006), Color("2d6f86"))
	box("light", Vector3(0.02, dy - 0.075, dz + 0.055), Vector3(0.2, 0.1, 0.006), Color("27465a"))
	box("trim", Vector3(0, 0.42 + L, (dz + bulk) / 2), Vector3(0.22, 0.34, bulk - dz), blk)
	var wx := Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-0.36, dy - 0.075, dz + 0.17))
	for i in 18: box("trim", Vector3(0.165, 0, 0), Vector3(0.026, 0.06, 0.026), Color("303337"), wx * Transform3D(Basis(Vector3.BACK, TAU * i / 18), Vector3.ZERO))
	box("trim", Vector3.ZERO, Vector3(0.31, 0.035, 0.018), Color("4a4e52"), wx); box("trim", Vector3.ZERO, Vector3(0.09, 0.08, 0.03), blk, wx); box("trim", Vector3(0, -0.08, 0), Vector3(0.035, 0.14, 0.018), Color("4a4e52"), wx)
	var lea := Color("6b2a20") if two else Color("4b4540")
	for sz in ([seat] if two else [seat, st.rear]):
		for sx in [-0.36, 0.36]:
			box("trim", Vector3(sx, 0.36 + L, sz - 0.05), Vector3(0.46, 0.14, 0.46), lea)
			box("trim", Vector3(sx, 0.62 + L, sz + 0.22), Vector3(0.44, 0.52, 0.11), lea, Transform3D(Basis.IDENTITY, Vector3.ZERO))
			box("trim", Vector3(sx, minf(0.96 + L, c[4] - 0.2), sz + 0.25), Vector3(0.24, 0.16, 0.08), lea)
	# --- shared trim
	for p in ([[c[0] + 0.12, seat + 0.42]] if two else [[c[0] + 0.12, 0.5 * (seat + st.rear) - 0.02], [0.5 * (seat + st.rear) - 0.02, st.rear + 0.42]]): _door(p[0], p[1])
	if not two:
		var bz: float = 0.5 * (seat + st.rear) - 0.02
		both("trim", Vector3(sec(bz)[3] + 0.004, sec(bz)[2] + 0.02, bz - 0.045), Vector3(sec(bz)[3] + 0.004, sec(bz)[2] + 0.02, bz + 0.045), Vector3(roof_x(bz) + 0.004, roof_y(bz) - 0.05, bz + 0.045), Vector3(roof_x(bz) + 0.004, roof_y(bz) - 0.05, bz - 0.045), blk, Vector3.RIGHT)
	var mz: float = c[0] + (0.42 if two else 0.34)
	var mx: float = sec(mz)[3]
	box2("trim", Vector3(mx + 0.07, sec(mz)[2] + 0.07, mz), Vector3(0.16, 0.03, 0.05), blk)
	box2("paint", Vector3(mx + 0.19, sec(mz)[2] + 0.12, mz), Vector3(0.19, 0.12, 0.1), col, Vector3(0, -0.15, 0)); box2("metal", Vector3(mx + 0.19, sec(mz)[2] + 0.12, mz + 0.053), Vector3(0.16, 0.09, 0.006), Color("aebcc6"), Vector3(0, -0.15, 0))
	call("_" + st.look, col, blk)
	# --- wheels
	for i in 4:
		var e := i / 2
		out["w%d" % i] = [_wheel(st.r[e], st.tw[e], st.get("sporty", two and st.look != "cute")), Vector3((side_x(st.ax[e], 0.4) - st.tw[e] / 2 - 0.005) * (-1 if i % 2 == 0 else 1), st.r[e], st.ax[e])]
		if i < 2: box2("paint", Vector3(side_x(st.ax[e], 0.4) - st.tw[e] / 2 + 0.02, st.r[e] + 0.02, st.ax[e] + st.r[e] * 0.5), Vector3(0.09, 0.2, 0.08), st.caliper)
	out["hull"] = [mesh(["paint", "trim", "metal", "light"]), Vector3.ZERO]
	out["glass"] = [mesh(["glass"]), Vector3.ZERO]
	return out

func _door(a: float, b: float) -> void:
	var y0: float = sec(a)[1] + 0.13
	var ln := Color("0c0d0e")
	var w := 0.004
	for z in [a, b]:
		var y1: float = sec(z)[2]
		var lo := maxf(y0, arch(z) + 0.02)
		flank("trim", [Vector2(z - w, lo), Vector2(z + w, lo), Vector2(z + w, y1), Vector2(z - w, y1)], ln, 0.003, 1)
	flank("trim", [Vector2(a, y0 - w), Vector2(b, y0 - w), Vector2(b, y0 + w), Vector2(a, y0 + w)], ln, 0.003, 8)
	var h: float = sec(b)[2] - 0.13
	flank("metal", [Vector2(b - 0.24, h), Vector2(b - 0.07, h), Vector2(b - 0.07, h + 0.026), Vector2(b - 0.24, h + 0.026)], Color("8d9296"), 0.014, 1)

func _plate(y: float) -> void:
	box("trim", Vector3(0, y, body[-1][0] + 0.012), Vector3(0.5, 0.12, 0.012), Color("e8e3c0"))
	for i in 6: box("trim", Vector3(-0.17 + i * 0.068, y, body[-1][0] + 0.02), Vector3(0.036, 0.066, 0.004), Color("24282b"))

func _splitter(blk: Color, d := 0.05, st_x := 0.088) -> void:
	for i in 10:
		var x0 := i * st_x
		var a := Vector3(x0, body[1][2] + 0.005, _end(x0, body[1][2] + 0.09, false) - d)
		var b := Vector3(x0 + st_x, a.y, _end(x0 + st_x, body[1][2] + 0.09, false) - d)
		var k := Vector3(0, 0, 0.3)
		both("trim", a, b, b + k, a + k, blk, Vector3.UP); both("trim", a, b, b - Vector3(0, 0.03, 0), a - Vector3(0, 0.03, 0), blk, Vector3.FORWARD)

func _skirt(blk: Color) -> void:
	var a: float = st.ax[0] + st.r[0] + 0.07
	var b: float = st.ax[1] - st.r[1] - 0.07
	var y: float = sec(0)[1]
	flank("trim", [Vector2(a, y), Vector2(b, y), Vector2(b, y + 0.10), Vector2(a, y + 0.07)], blk, 0.02, 10)

func _diffuser(blk: Color) -> void:
	var y: float = body[-1][2]
	nose("trim", [Vector2(0, y - 0.05), Vector2(0.80, y - 0.05), Vector2(0.72, y + 0.14), Vector2(0, y + 0.14)], blk, true, 0.012, 6)
	for x in [0.13, 0.36, 0.59]: box2("trim", Vector3(x, y - 0.03, body[-1][0] - 0.06), Vector3(0.018, 0.17, 0.32), blk)
	box("trim", Vector3(0, y - 0.05, body[-1][0] - 0.12), Vector3(1.5, 0.02, 0.4), blk)

func _pipe(x: float, y: float, r: float) -> void:
	for s in ([1.0, -1.0] if x > 0 else [1.0]):
		var c := Vector3(x * s, y, body[-1][0] + 0.02)
		ring("metal", c, Vector3.BACK, r, r, -0.08, 0.04, Color("b9bec2"), 14); ring("metal", c, Vector3.BACK, r, r * 0.8, 0.04, 0.04, Color("d5d9db"), 14); ring("trim", c, Vector3.BACK, r * 0.8, 0.0, 0.01, 0.01, Color("050505"), 14)

## Low, sharp and mid-engined.
func _wedge(col: Color, blk: Color) -> void:
	var wh := Color("f4f8ff")
	var red := Color("ff2a1c")
	_splitter(blk, 0.07); _skirt(blk); _diffuser(blk)
	# nose intakes split by painted blades
	nose("trim", [Vector2(0.30, 0.17), Vector2(0.88, 0.17), Vector2(0.84, 0.36), Vector2(0.42, 0.30)], blk, false, 0.01, 6)
	nose("trim", [Vector2(0.0, 0.17), Vector2(0.27, 0.17), Vector2(0.36, 0.26), Vector2(0.0, 0.26)], blk, false, 0.01, 3)
	nose("paint", [Vector2(0.50, 0.17), Vector2(0.54, 0.17), Vector2(0.72, 0.35), Vector2(0.68, 0.35)], col, false, 0.025, 2)
	# headlamps: dark arrow housings holding a Y of light
	deck("trim", [Vector2(0.50, -2.19), Vector2(0.80, -2.02), Vector2(0.885, -1.70), Vector2(0.62, -1.96)], blk, 0.006)
	deck("light", [Vector2(0.56, -2.13), Vector2(0.72, -2.0), Vector2(0.72, -1.975), Vector2(0.56, -2.10)], wh, 0.012, 3)
	deck("light", [Vector2(0.70, -2.0), Vector2(0.855, -1.78), Vector2(0.84, -1.76), Vector2(0.69, -1.97)], wh, 0.012, 3)
	deck("light", [Vector2(0.70, -2.0), Vector2(0.80, -1.985), Vector2(0.80, -1.965), Vector2(0.70, -1.975)], wh, 0.012, 2)
	# bonnet creases
	deck("trim", [Vector2(0.30, -2.15), Vector2(0.306, -2.15), Vector2(0.52, -1.2), Vector2(0.512, -1.2)], Color("0c0d0e"), 0.003, 6)
	deck("trim", [Vector2(0.46, -1.52), Vector2(0.66, -1.44), Vector2(0.64, -1.24), Vector2(0.52, -1.26)], blk, 0.005, 3)
	# flank intake and the blade behind the door
	flank("trim", [Vector2(0.55, 0.30), Vector2(0.92, 0.34), Vector2(0.90, 0.72), Vector2(0.72, 0.68)], blk, 0.006)
	flank("trim", [Vector2(-0.75, 0.26), Vector2(0.52, 0.29), Vector2(0.60, 0.40), Vector2(-0.45, 0.31)], blk, 0.005, 8)
	flank("paint", [Vector2(0.72, 0.32), Vector2(0.76, 0.32), Vector2(0.84, 0.70), Vector2(0.80, 0.70)], col, 0.03, 2)
	box2("trim", Vector3(0.80, 0.985, 0.92), Vector3(0.07, 0.13, 0.36), blk, Vector3(0.1, 0, -0.35))
	# slatted engine cover
	var c: Array = st.cab
	for i in 6:
		var z: float = lerpf(c[2] + 0.22, c[3] - 0.1, i / 5.0)
		box("trim", Vector3(0, 0, 0), Vector3(roof_x(z) * 1.62, 0.018, 0.17), blk, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, roof_y(z) + 0.035, z)))
	# tail
	nose("trim", [Vector2(0, 0.56), Vector2(0.88, 0.60), Vector2(0.90, 0.79), Vector2(0, 0.74)], blk, true, 0.01, 7)
	for q in [[0.42, 0.68, 0.60, 0.68], [0.60, 0.68, 0.78, 0.755], [0.60, 0.68, 0.76, 0.625]]: nose("light", [Vector2(q[0], q[1] - 0.012), Vector2(q[2], q[3] - 0.012), Vector2(q[2], q[3] + 0.012), Vector2(q[0], q[1] + 0.012)], red, true, 0.02, 3)
	for i in 5: box("trim", Vector3(0, 0.60 + i * 0.032, body[-1][0] + 0.016), Vector3(0.7, 0.008, 0.01), Color("3a3e42"))
	_pipe(0.10, 0.525, 0.056); _plate(0.40)
	if st.has("wing"):
		box("paint", Vector3(0, 1.24, 2.12), Vector3(1.82, 0.03, 0.34), blk, Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3.ZERO)); box("trim", Vector3(0, 1.275, 2.28), Vector3(1.82, 0.05, 0.02), blk)
		box2("paint", Vector3(0.92, 1.22, 2.12), Vector3(0.02, 0.17, 0.42), col); box2("trim", Vector3(0.44, 1.06, 2.05), Vector3(0.03, 0.36, 0.2), blk, Vector3(0.2, 0, 0))
	else: box("paint", Vector3(0, 0.915, 2.30), Vector3(1.60, 0.022, 0.22), blk, Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3.ZERO))

func _lamps_front(a: Array, inner: Array, blk: Color) -> void:
	deck("trim", a, blk, 0.006)
	for i in inner: deck("light", i, Color("f4f8ff"), 0.012, 4)

## Curvy mid-engined American style.
func _curve(col: Color, blk: Color) -> void:
	var red := Color("ff2a1c")
	_splitter(blk, 0.05); _skirt(blk); _diffuser(blk)
	nose("trim", [Vector2(0, 0.20), Vector2(0.40, 0.20), Vector2(0.46, 0.38), Vector2(0, 0.36)], blk, false, 0.01, 5)
	nose("trim", [Vector2(0.52, 0.20), Vector2(0.84, 0.22), Vector2(0.80, 0.44), Vector2(0.58, 0.38)], blk, false, 0.01, 5)
	_lamps_front([Vector2(0.56, -2.06), Vector2(0.74, -1.98), Vector2(0.86, -1.52), Vector2(0.70, -1.72)], [[Vector2(0.60, -2.02), Vector2(0.72, -1.97), Vector2(0.715, -1.945), Vector2(0.605, -1.99)], [Vector2(0.72, -1.96), Vector2(0.845, -1.56), Vector2(0.825, -1.56), Vector2(0.70, -1.93)]], blk)
	deck("trim", [Vector2(0.22, -2.1), Vector2(0.226, -2.1), Vector2(0.56, -1.05), Vector2(0.552, -1.05)], Color("0c0d0e"), 0.003, 8)
	# boomerang intake behind the door
	flank("trim", [Vector2(0.62, 0.30), Vector2(0.96, 0.40), Vector2(0.93, 0.80), Vector2(0.80, 0.86)], blk, 0.006)
	flank("trim", [Vector2(0.52, 0.89), Vector2(0.80, 0.80), Vector2(0.86, 0.84), Vector2(0.62, 0.91)], blk, 0.006, 4)
	flank("trim", [Vector2(-0.7, 0.24), Vector2(0.6, 0.28), Vector2(0.66, 0.36), Vector2(-0.4, 0.28)], blk, 0.005, 8)
	var c: Array = st.cab
	for i in 4: box("trim", Vector3.ZERO, Vector3(roof_x(1.0 + i * 0.17) * 1.3, 0.012, 0.05), blk, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, roof_y(1.0 + i * 0.17) + 0.022, 1.0 + i * 0.17)))
	# four angular tail lamps
	nose("trim", [Vector2(0.26, 0.64), Vector2(0.86, 0.64), Vector2(0.85, 0.86), Vector2(0.24, 0.84)], blk, true, 0.008, 6)
	for x in [0.34, 0.61]: nose("light", [Vector2(x, 0.69), Vector2(x + 0.20, 0.69), Vector2(x + 0.22, 0.80), Vector2(x + 0.02, 0.80)], red, true, 0.018, 3); nose("trim", [Vector2(x + 0.035, 0.715), Vector2(x + 0.17, 0.715), Vector2(x + 0.185, 0.775), Vector2(x + 0.05, 0.775)], Color("3a0906"), true, 0.024, 2)
	for x in [0.52, 0.67]: _pipe(x, 0.42, 0.052)
	_plate(0.52)
	box("paint", Vector3(0, 1.045, 2.2), Vector3(1.66, 0.024, 0.2), blk); box2("trim", Vector3(0.6, 1.01, 2.18), Vector3(0.03, 0.07, 0.12), blk)

## Long bonnet, cabin set back, twin stripes and round lamps.
func _long(col: Color, blk: Color) -> void:
	var red := Color("ff2a1c")
	_splitter(blk, 0.04); _skirt(blk); _diffuser(blk)
	nose("trim", [Vector2(0, 0.22), Vector2(0.66, 0.22), Vector2(0.60, 0.42), Vector2(0, 0.42)], blk, false, 0.01, 7)
	for i in 4: nose("metal", [Vector2(0, 0.25 + i * 0.045), Vector2(0.6, 0.25 + i * 0.045), Vector2(0.6, 0.256 + i * 0.045), Vector2(0, 0.256 + i * 0.045)], Color("6b7074"), false, 0.016, 7)
	_lamps_front([Vector2(0.54, -2.05), Vector2(0.72, -1.96), Vector2(0.83, -1.58), Vector2(0.66, -1.72)], [[Vector2(0.60, -1.98), Vector2(0.70, -1.93), Vector2(0.73, -1.84), Vector2(0.63, -1.88)], [Vector2(0.65, -1.85), Vector2(0.75, -1.80), Vector2(0.785, -1.68), Vector2(0.69, -1.74)]], blk)
	# bonnet bulge vent, stripes over the whole car
	deck("trim", [Vector2(0, -1.42), Vector2(0.24, -1.42), Vector2(0.20, -1.16), Vector2(0, -1.16)], blk, 0.012, 2)
	for i in 3: box("trim", Vector3(0, deck_y(-1.36 + i * 0.075, 0) + 0.022, -1.36 + i * 0.075), Vector3(0.40, 0.012, 0.035), Color("34383b"))
	var w: Color = st.accent
	for q in [[body[0][0] + 0.03, -1.44], [-1.14, st.cab[0]], [st.cab[3], body[-1][0]]]: deck("paint", [Vector2(0.09, q[0]), Vector2(0.27, q[0]), Vector2(0.27, q[1]), Vector2(0.09, q[1])], w, 0.012, 24)
	for i in 6:
		var a: float = lerpf(st.cab[1], st.cab[2], i / 6.0)
		var b: float = lerpf(st.cab[1], st.cab[2], (i + 1) / 6.0)
		both("paint", Vector3(0.09, roof_y(a) + 0.018, a), Vector3(0.27, roof_y(a) + 0.010, a), Vector3(0.27, roof_y(b) + 0.010, b), Vector3(0.09, roof_y(b) + 0.018, b), w, Vector3.UP)
	# side gills behind the front wheel
	flank("trim", [Vector2(-0.94, 0.34), Vector2(-0.66, 0.38), Vector2(-0.56, 0.72), Vector2(-0.90, 0.74)], blk, 0.006)
	for i in 2: flank("paint", [Vector2(-0.84 + i * 0.11, 0.38), Vector2(-0.81 + i * 0.11, 0.38), Vector2(-0.77 + i * 0.11, 0.72), Vector2(-0.80 + i * 0.11, 0.72)], col, 0.02, 1)
	flank("trim", [Vector2(1.12, 0.985), Vector2(1.3, 0.985), Vector2(1.3, 0.992), Vector2(1.12, 0.992)], blk, 0.0, 1)
	# four round tail lamps
	nose("trim", [Vector2(0, 0.60), Vector2(0.80, 0.60), Vector2(0.78, 0.84), Vector2(0, 0.84)], blk, true, 0.008, 6)
	for x in [0.40, 0.66]:
		for s in [1, -1]:
			var p := Vector3(x * s, 0.72, _end(x, 0.72, true) + 0.03)
			ring("light", p, Vector3.BACK, 0.088, 0.045, 0, 0, red, 18); ring("metal", p, Vector3.BACK, 0.098, 0.088, 0.004, 0.004, Color("8d9296"), 18); ring("trim", p, Vector3.BACK, 0.045, 0, 0, 0, Color("3a0906"), 14); ring("trim", p, Vector3.BACK, 0.098, 0.098, -0.05, 0.004, blk, 18)
	for x in [0.08, 0.21]: _pipe(x, 0.42, 0.05)
	_plate(0.54)
	box("paint", Vector3(0, 1.0, 2.14), Vector3(1.5, 0.022, 0.16), col)

## Everyday hatchbacks, estates and the police car.
func _road(col: Color, blk: Color) -> void:
	var W: float = body[1][1]
	var h: float = body[1][3]
	var zf: float = body[1][0]
	nose("trim", [Vector2(0, h - 0.20), Vector2(W * 0.55, h - 0.20), Vector2(W * 0.5, h - 0.06), Vector2(0, h - 0.06)], blk, false, 0.01, 6)
	for i in 3: nose("metal", [Vector2(0, h - 0.17 + i * 0.04), Vector2(W * 0.5, h - 0.17 + i * 0.04), Vector2(W * 0.5, h - 0.16 + i * 0.04), Vector2(0, h - 0.16 + i * 0.04)], st.accent, false, 0.016, 6)
	nose("trim", [Vector2(0, 0.24), Vector2(W * 0.8, 0.24), Vector2(W * 0.72, 0.38), Vector2(0, 0.38)], blk, false, 0.01, 6)
	nose("light", [Vector2(W * 0.60, h - 0.18), Vector2(W * 0.97, h - 0.15), Vector2(W * 0.90, h - 0.03), Vector2(W * 0.60, h - 0.06)], Color("eef3f6"), false, 0.012, 5)
	nose("trim", [Vector2(W * 0.58, h - 0.20), Vector2(W * 0.99, h - 0.17), Vector2(W * 0.92, h - 0.01), Vector2(W * 0.58, h - 0.04)], blk, false, 0.007, 5)
	var B: float = body[-1][1]
	var bh: float = body[-1][3]
	nose("light", [Vector2(B * 0.66, bh - 0.22), Vector2(B * 1.05, bh - 0.22), Vector2(B * 1.03, bh - 0.04), Vector2(B * 0.70, bh - 0.04)], Color("d8261b"), true, 0.012, 5)
	nose("trim", [Vector2(0, 0.32), Vector2(B * 0.98, 0.32), Vector2(B * 0.98, 0.44), Vector2(0, 0.44)], blk, true, 0.012, 6)
	_plate(bh - 0.24); _skirt(blk); _pipe(0.5, 0.31, 0.035)
	flank("metal", [Vector2(st.cab[0] + 0.1, sec(0)[2] - 0.004), Vector2(st.rear + 0.4, sec(st.rear)[2] - 0.004), Vector2(st.rear + 0.4, sec(st.rear)[2] + 0.012), Vector2(st.cab[0] + 0.1, sec(0)[2] + 0.012)], st.accent, 0.004, 10)
	if st.has("rs"): # hot hatch: scoop, big roof wing, stripe and arches
		box("paint", Vector3(0, st.cab[4] + 0.05, st.cab[2] + 0.22), Vector3(1.24, 0.03, 0.34), blk); box2("paint", Vector3(0.62, st.cab[4] + 0.02, st.cab[2] + 0.2), Vector3(0.03, 0.16, 0.36), blk)
		var y := deck_y(-1.25, 0.0); box("trim", Vector3(0, y + 0.03, -1.25), Vector3(0.44, 0.06, 0.24), blk); box("trim", Vector3(0, y + 0.035, -1.372), Vector3(0.38, 0.035, 0.01), Color("050505"))
		flank("paint", [Vector2(-0.80, 0.36), Vector2(0.80, 0.36), Vector2(0.80, 0.46), Vector2(-0.80, 0.42)], Color("f2f2ee"), 0.006, 10)
		_splitter(blk, 0.04, 0.074); _pipe(0.30, 0.34, 0.05); _lamp(0.24, 0.31, 0.055, Color("fff0b8"), blk)
	if st.has("taxi"):
		box("trim", Vector3(0, 1.56, 0.25), Vector3(0.62, 0.05, 0.2), blk); box("light", Vector3(0, 1.66, 0.25), Vector3(0.56, 0.16, 0.16), Color("fff2b0"))
		var ink := Color("1b1b1b") # T A X I
		for sz in [-1.0, 1.0]:
			for q in [[-0.19, 1.70, 0.08, 0.018], [-0.19, 1.655, 0.018, 0.09], [-0.09, 1.655, 0.018, 0.09], [-0.03, 1.655, 0.018, 0.09], [-0.06, 1.70, 0.07, 0.018], [-0.06, 1.655, 0.06, 0.014], [0.19, 1.655, 0.02, 0.10]]: box("trim", Vector3(q[0] * sz, q[1], 0.25 + sz * 0.082), Vector3(q[2], q[3], 0.004), ink)
			box("trim", Vector3.ZERO, Vector3(0.018, 0.12, 0.004), ink, Transform3D(Basis(Vector3.BACK, 0.7), Vector3(0.075 * sz, 1.655, 0.25 + sz * 0.082))); box("trim", Vector3.ZERO, Vector3(0.018, 0.12, 0.004), ink, Transform3D(Basis(Vector3.BACK, -0.7), Vector3(0.075 * sz, 1.655, 0.25 + sz * 0.082)))
		for j in 2: for i in 26: if (i + j) % 2: flank("trim", [Vector2(-0.95 + i * 0.075, 0.66 + j * 0.06), Vector2(-0.875 + i * 0.075, 0.66 + j * 0.06), Vector2(-0.875 + i * 0.075, 0.72 + j * 0.06), Vector2(-0.95 + i * 0.075, 0.72 + j * 0.06)], Color("1b1b1b"), 0.006, 1)

## The load bed of a pickup: a floor with walls round it instead of a boot lid.
func _bed(a: Vector3, b: Vector3, z: float, col: Color) -> void:
	var e: Array = st.bed; var t := 0.07; var i := Vector3(t, 0, 0); var y: float = e[2]
	both("paint", a, b, b - i, a - i, col, Vector3.UP)
	if z < e[0] or z > e[1]: both("paint", a - i, b - i, Vector3(0, b.y, b.z), Vector3(0, a.y, a.z), col, Vector3.UP); return
	both("trim", a - i, b - i, Vector3(b.x - t, y, b.z), Vector3(a.x - t, y, a.z), Color("26292b"), Vector3.LEFT)
	both("trim", Vector3(a.x - t, y, a.z), Vector3(b.x - t, y, b.z), Vector3(0, y, b.z), Vector3(0, y, a.z), Color("2b2e30") if int(z * 14.0) % 2 else Color("353a3c"), Vector3.UP)

## A round lamp set into the skin. back: at the tail.
func _lamp(x: float, y: float, r: float, c: Color, rim: Color, back := false) -> void:
	var o := Vector3.BACK if back else Vector3.FORWARD
	for s in [1.0, -1.0]:
		var p := Vector3(x * s, y, _end(x, y, back)) + o * 0.035
		ring("light", p, o, r * 0.84, 0.0, 0.0, 0.0, c, 20); ring("metal", p, o, r, r * 0.84, 0.0, 0.006, rim, 20); ring("metal", p, o, r, r, -0.12, 0.0, rim, 20)

func _bumper(y: float, h: float, c: Color, back: bool, w := 0.96) -> void:
	var X: float = body[-2 if back else 1][1] * w
	nose("metal", [Vector2(0, y), Vector2(X, y), Vector2(X, y + h), Vector2(0, y + h)], c, back, 0.05, 6); nose("metal", [Vector2(0, y + h), Vector2(X, y + h), Vector2(X, y + h + 0.004), Vector2(0, y + h + 0.004)], c, back, 0.03, 6)

## Big square-jawed coupe with a bonnet scoop and twin stripes.
func _muscle(col: Color, blk: Color) -> void:
	var red := Color("ff2a1c"); var w: Color = st.accent; var ch := Color("c9cdd0")
	nose("trim", [Vector2(0, 0.46), Vector2(0.84, 0.46), Vector2(0.82, 0.71), Vector2(0, 0.71)], blk, false, 0.012, 8)
	for i in 5: nose("metal", [Vector2(0, 0.49 + i * 0.045), Vector2(0.52, 0.49 + i * 0.045), Vector2(0.52, 0.497 + i * 0.045), Vector2(0, 0.497 + i * 0.045)], Color("565b5f"), false, 0.02, 6)
	_lamp(0.62, 0.585, 0.088, Color("fff6dc"), ch); _bumper(0.34, 0.075, ch, false); _bumper(0.44, 0.075, ch, true)
	nose("trim", [Vector2(0, 0.23), Vector2(0.78, 0.23), Vector2(0.80, 0.32), Vector2(0, 0.32)], blk, false, 0.012, 7)
	for q in [[body[0][0] + 0.03, st.cab[0]], [st.cab[3], body[-1][0]]]: deck("paint", [Vector2(0.10, q[0]), Vector2(0.34, q[0]), Vector2(0.34, q[1]), Vector2(0.10, q[1])], w, 0.010, 24)
	for i in 8:
		var a: float = lerpf(st.cab[1], st.cab[2], i / 8.0); var b: float = lerpf(st.cab[1], st.cab[2], (i + 1) / 8.0)
		both("paint", Vector3(0.10, roof_y(a) + 0.019, a), Vector3(0.30, roof_y(a) + 0.012, a), Vector3(0.30, roof_y(b) + 0.012, b), Vector3(0.10, roof_y(b) + 0.019, b), w, Vector3.UP)
	# scoop
	var y := deck_y(-1.35, 0.0)
	for q in [[Vector3(0, y + 0.10, -1.62), Vector3(0.24, y + 0.09, -1.62), Vector3(0.28, y + 0.05, -0.85), Vector3(0, y + 0.06, -0.85), Vector3.UP], [Vector3(0.24, y + 0.09, -1.62), Vector3(0.27, y - 0.03, -1.62), Vector3(0.31, y - 0.02, -0.85), Vector3(0.28, y + 0.05, -0.85), Vector3.RIGHT]]: both("paint", q[0], q[1], q[2], q[3], w, q[4])
	both("trim", Vector3(0, y - 0.03, -1.60), Vector3(0.25, y - 0.03, -1.60), Vector3(0.22, y + 0.085, -1.60), Vector3(0, y + 0.095, -1.60), Color("050505"), Vector3.FORWARD)
	nose("trim", [Vector2(0, 0.62), Vector2(0.86, 0.62), Vector2(0.85, 0.86), Vector2(0, 0.86)], blk, true, 0.010, 7)
	for i in 3: var x := 0.36 + i * 0.165; nose("light", [Vector2(x, 0.65), Vector2(x + 0.125, 0.65), Vector2(x + 0.125, 0.83), Vector2(x, 0.83)], red, true, 0.018, 2)
	box("paint", Vector3(0, 1.075, 2.28), Vector3(1.62, 0.028, 0.24), w); box2("paint", Vector3(0.72, 1.02, 2.26), Vector3(0.05, 0.10, 0.18), w)
	flank("trim", [Vector2(0.85, 0.72), Vector2(1.12, 0.74), Vector2(1.08, 0.86), Vector2(0.92, 0.86)], blk, 0.006, 3)
	flank("paint", [Vector2(-1.0, 0.27), Vector2(1.0, 0.27), Vector2(1.0, 0.36), Vector2(-1.0, 0.36)], w, 0.006, 10)
	_pipe(0.56, 0.33, 0.05); _plate(0.55)

## Upright off-roader and pickup.
func _boxy(col: Color, blk: Color) -> void:
	var W: float = body[1][1]; var h: float = body[1][3]; var ac: Color = st.accent; var red := Color("e02a1e")
	nose("trim", [Vector2(0, h - 0.33), Vector2(W * 0.94, h - 0.33), Vector2(W * 0.94, h - 0.06), Vector2(0, h - 0.06)], blk, false, 0.012, 7)
	for i in 7: nose("metal", [Vector2(0.035 + i * 0.075, h - 0.30), Vector2(0.07 + i * 0.075, h - 0.30), Vector2(0.07 + i * 0.075, h - 0.09), Vector2(0.035 + i * 0.075, h - 0.09)], ac if ac.v > 0.5 else Color("6d7276"), false, 0.02, 1)
	if st.has("bed"): nose("light", [Vector2(W * 0.66, h - 0.29), Vector2(W * 0.93, h - 0.29), Vector2(W * 0.93, h - 0.10), Vector2(W * 0.66, h - 0.10)], Color("f4f6f2"), false, 0.02, 2)
	else: _lamp(W * 0.80, h - 0.195, 0.095, Color("fff6dc"), Color("9aa0a4"))
	for bk in [false, true]:
		var z: float = body[-1][0] + 0.08 if bk else body[0][0] - 0.08
		box("trim", Vector3(0, 0.56, z), Vector3(W * 2.02, 0.17, 0.2), blk if not st.has("bed") else ac)
	box2("light", Vector3(0.62, 0.57, body[0][0] - 0.185), Vector3(0.12, 0.07, 0.01), Color("ffe9b8")); box2("metal", Vector3(0.34, 0.50, body[0][0] - 0.2), Vector3(0.05, 0.09, 0.05), Color("c0392b"))
	var B: float = body[-1][1]; var by: float = body[-1][3]
	nose("light", [Vector2(B * 0.84, by - 0.36), Vector2(B * 0.985, by - 0.36), Vector2(B * 0.985, by - 0.06), Vector2(B * 0.84, by - 0.06)], red, true, 0.014, 1)
	for i in 2: # chunky black arches
		var r: float = st.r[i] + 0.06
		for q in 10:
			var a := PI * q / 10.0; var b := PI * (q + 1) / 10.0
			var P := func(t: float, k: float) -> Vector3: var z: float = st.ax[i] - cos(t) * k; var y: float = st.r[i] + sin(t) * k; return Vector3(side_x(z, y) + 0.05, y, z)
			var i0: Vector3 = P.call(a, r); var i1: Vector3 = P.call(b, r); var o0: Vector3 = P.call(a, r + 0.09); var o1: Vector3 = P.call(b, r + 0.09)
			both("trim", i0, i1, o1, o0, blk, Vector3.RIGHT); both("trim", o0, o1, o1 - Vector3(0.09, 0, 0), o0 - Vector3(0.09, 0, 0), blk, (o0 + o1) / 2 - Vector3(o0.x, st.r[i], st.ax[i]))
	var za: float = st.ax[0] + st.r[0] + 0.18; var zb: float = st.ax[1] - st.r[1] - 0.18
	box2("trim", Vector3(sec(0)[0] + 0.03, 0.40, (za + zb) / 2), Vector3(0.16, 0.05, zb - za), blk)
	if st.has("rack"):
		var y: float = st.cab[4] + 0.10
		box2("trim", Vector3(0.66, y, 0.65), Vector3(0.04, 0.04, 2.4), blk)
		for i in 7: box("trim", Vector3(0, y, -0.5 + i * 0.385), Vector3(1.32, 0.03, 0.05), blk)
		for z in [-0.4, 1.7]: box2("trim", Vector3(0.66, y - 0.05, z), Vector3(0.04, 0.1, 0.06), blk)
		for i in 4: box("light", Vector3(-0.45 + i * 0.3, y + 0.05, -0.57), Vector3(0.16, 0.1, 0.02), Color("fff2cc")); box("trim", Vector3(-0.45 + i * 0.3, y + 0.05, -0.53), Vector3(0.19, 0.13, 0.06), blk)
		box("trim", Vector3(-0.2, y + 0.14, 1.0), Vector3(0.7, 0.24, 0.8), Color("5b6b45")); box("trim", Vector3(0.36, y + 0.13, 1.1), Vector3(0.24, 0.22, 0.5), Color("a8322a"))
	if st.has("spare"):
		var p := Vector3(0.18, 0.98, body[-1][0] + 0.14)
		ring("trim", p, Vector3.BACK, 0.37, 0.37, -0.12, 0.10, Color("17181a"), 24); ring("trim", p, Vector3.BACK, 0.37, 0.24, 0.10, 0.11, Color("17181a"), 24); ring("metal", p, Vector3.BACK, 0.24, 0.0, 0.08, 0.06, Color("a9aeb2"), 20)
	if st.has("bed"):
		var e: Array = st.bed
		for z in [e[0], e[1]]: box("paint", Vector3(0, (e[2] + 1.21) / 2, z), Vector3(1.54, 1.21 - e[2], 0.04), col)
		var y: float = body[4][5]
		box("trim", Vector3(0, y + 0.36, e[0] + 0.1), Vector3(1.40, 0.06, 0.06), blk); box2("trim", Vector3(0.68, y + 0.18, e[0] + 0.1), Vector3(0.06, 0.38, 0.06), blk) # headboard
		box("trim", Vector3(-0.35, 1.10, 1.75), Vector3(0.55, 0.30, 0.55), Color("8b6f45")); box("trim", Vector3(0.35, 1.08, 1.65), Vector3(0.45, 0.24, 0.5), Color("a58a58"))
		nose("metal", [Vector2(0, by - 0.13), Vector2(0.12, by - 0.13), Vector2(0.12, by - 0.09), Vector2(0, by - 0.09)], Color("8d9296"), true, 0.02, 1)
	_plate(0.72 if st.has("bed") else 0.60); _pipe(0.55, 0.42, 0.035)

## Smooth electric saloon with one thin line of light at each end.
func _sleek(col: Color, blk: Color) -> void:
	nose("light", [Vector2(0, 0.605), Vector2(0.84, 0.64), Vector2(0.83, 0.665), Vector2(0, 0.622)], Color("eef8ff"), false, 0.014, 12)
	nose("trim", [Vector2(0.60, 0.50), Vector2(0.88, 0.54), Vector2(0.87, 0.63), Vector2(0.62, 0.60)], blk, false, 0.010, 5)
	nose("trim", [Vector2(0, 0.24), Vector2(0.72, 0.24), Vector2(0.62, 0.36), Vector2(0, 0.34)], blk, false, 0.010, 7)
	nose("light", [Vector2(0, 0.895), Vector2(0.86, 0.87), Vector2(0.86, 0.90), Vector2(0, 0.92)], Color("ff2a1c"), true, 0.016, 12)
	nose("trim", [Vector2(0, 0.33), Vector2(0.82, 0.33), Vector2(0.80, 0.50), Vector2(0, 0.50)], blk, true, 0.012, 8)
	_splitter(blk, 0.03); _skirt(blk); _plate(0.62)
	box("paint", Vector3(0, 1.045, 2.34), Vector3(1.36, 0.02, 0.12), col)
	deck("trim", [Vector2(0.36, -2.05), Vector2(0.366, -2.05), Vector2(0.56, -1.25), Vector2(0.552, -1.25)], Color("0c0d0e"), 0.003, 6)

## Long and stately, with an upright grille and a silver bonnet.
func _royal(col: Color, blk: Color) -> void:
	var ch := Color("d8dcde"); var z: float = body[0][0]
	box("metal", Vector3(0, 0.73, z - 0.03), Vector3(0.74, 0.56, 0.10), ch); box("metal", Vector3(0, 1.02, z - 0.02), Vector3(0.66, 0.05, 0.12), ch)
	box("trim", Vector3(0, 0.72, z - 0.083), Vector3(0.66, 0.46, 0.01), Color("08090a")); for i in 13: box("metal", Vector3(-0.30 + i * 0.05, 0.72, z - 0.092), Vector3(0.016, 0.46, 0.012), ch)
	box("metal", Vector3(0, 1.09, z - 0.02), Vector3(0.025, 0.09, 0.025), Color("e8c860")); box("metal", Vector3(0, 1.125, z + 0.015), Vector3(0.10, 0.015, 0.06), Color("e8c860"))
	_lamp(0.62, 0.74, 0.085, Color("fffaf0"), ch); _lamp(0.62, 0.55, 0.05, Color("fff0c8"), ch); _bumper(0.36, 0.07, ch, false); _bumper(0.42, 0.07, ch, true)
	nose("light", [Vector2(0.70, 0.56), Vector2(0.84, 0.56), Vector2(0.83, 0.86), Vector2(0.70, 0.86)], Color("d8261b"), true, 0.014, 2)
	for k in [[-2.45, 2.55, 0.0], [-1.25, 1.25, -0.62]]:
		var n := 14
		for i in n:
			var a := lerpf(k[0], k[1], float(i) / n); var b := lerpf(k[0], k[1], float(i + 1) / n)
			var ya: float = sec(a)[2] - 0.03 + k[2]; var yb: float = sec(b)[2] - 0.03 + k[2]
			flank("metal", [Vector2(a, ya), Vector2(b, yb), Vector2(b, yb + 0.02), Vector2(a, ya + 0.02)], ch, 0.008, 1)
	box("paint", Vector3(0, 0.9, body[-1][0] - 0.01), Vector3(0.2, 0.03, 0.05), ch); _plate(0.66); _pipe(0.6, 0.34, 0.045)

## Small and round, with big eyes and chrome bumpers.
func _cute(col: Color, blk: Color) -> void:
	var ch: Color = st.accent; var W: float = body[1][1]; var h: float = body[1][3]; var open: bool = st.has("open")
	_lamp(W * 0.80, h - 0.10, 0.095, Color("fff6dc"), ch)
	var gw := 0.40 if open else 0.26
	nose("metal", [Vector2(0, h - 0.27), Vector2(gw, h - 0.25), Vector2(gw * 0.9, h - 0.09), Vector2(0, h - 0.07)], ch, false, 0.010, 5); nose("trim", [Vector2(0, h - 0.255), Vector2(gw * 0.92, h - 0.235), Vector2(gw * 0.82, h - 0.105), Vector2(0, h - 0.085)], blk, false, 0.016, 5)
	for i in 3: nose("metal", [Vector2(0, h - 0.225 + i * 0.04), Vector2(gw * 0.86, h - 0.22 + i * 0.04), Vector2(gw * 0.86, h - 0.21 + i * 0.04), Vector2(0, h - 0.215 + i * 0.04)], ch, false, 0.02, 4)
	_bumper(0.30, 0.06, ch, false); _bumper(0.36, 0.06, ch, true)
	_lamp(body[-1][1] * 0.86, body[-1][3] - 0.12, 0.062, Color("e02a1e"), ch, true)
	flank("metal", [Vector2(-0.6, h - 0.10), Vector2(0.9, h - 0.08), Vector2(0.9, h - 0.066), Vector2(-0.6, h - 0.086)], ch, 0.008, 10)
	_plate(0.50); _pipe(0.36, 0.27, 0.028)
	if open: # frame round the windscreen, hoops behind the heads
		var c: Array = st.cab
		box("metal", Vector3(0, c[4], c[1]), Vector3(c[5] * 2, 0.03, 0.03), ch)
		for sx in [-0.36, 0.36]:
			for i in 8:
				var a := PI * i / 8; var b := PI * (i + 1) / 8
				var p := Vector3(sx + cos(a) * 0.17, 0.92 + sin(a) * 0.22, c[2] + 0.06); var q := Vector3(sx + cos(b) * 0.17, 0.92 + sin(b) * 0.22, c[2] + 0.06)
				box("metal", Vector3.ZERO, Vector3(0.03, 0.03, p.distance_to(q) + 0.01), ch, Transform3D(Basis.looking_at(q - p, Vector3.BACK), (p + q) / 2))
		box("trim", Vector3(0, 0.935, 0.88), Vector3(1.24, 0.06, 0.22), Color("4a3326")) # folded roof

## Teardrop hypercar: glass nose to tail, a fin down the spine.
func _hyper(col: Color, blk: Color) -> void:
	var cy := Color("bff4ff")
	_splitter(blk, 0.08); _skirt(blk); _diffuser(blk)
	nose("trim", [Vector2(0, 0.15), Vector2(0.90, 0.15), Vector2(0.80, 0.33), Vector2(0, 0.28)], blk, false, 0.010, 9)
	nose("light", [Vector2(0.42, 0.40), Vector2(0.86, 0.475), Vector2(0.86, 0.495), Vector2(0.42, 0.415)], cy, false, 0.02, 8)
	for x in [0.52, 0.64, 0.76]: deck("light", [Vector2(x, -1.98 + (x - 0.52) * 0.6), Vector2(x + 0.05, -1.96 + (x - 0.52) * 0.6), Vector2(x + 0.05, -1.90 + (x - 0.52) * 0.6), Vector2(x, -1.92 + (x - 0.52) * 0.6)], cy, 0.012, 1)
	deck("trim", [Vector2(0.18, -1.95), Vector2(0.50, -1.80), Vector2(0.44, -1.35), Vector2(0.24, -1.40)], blk, 0.006, 4)
	flank("trim", [Vector2(-0.55, 0.24), Vector2(0.80, 0.24), Vector2(0.95, 0.80), Vector2(0.45, 0.66)], blk, 0.006, 10)
	flank("paint", [Vector2(-0.10, 0.36), Vector2(0.86, 0.60), Vector2(0.86, 0.64), Vector2(-0.10, 0.39)], st.caliper, 0.02, 8)
	for i in 14: # fin
		var a := lerpf(0.2, 2.1, i / 14.0); var b := lerpf(0.2, 2.1, (i + 1) / 14.0)
		var ha := 0.02 + 0.20 * pow(i / 14.0, 1.5); var hb := 0.02 + 0.20 * pow((i + 1) / 14.0, 1.5)
		both("paint", Vector3(0.012, roof_y(a), a), Vector3(0.012, roof_y(b), b), Vector3(0.008, roof_y(b) + hb, b), Vector3(0.008, roof_y(a) + ha, a), col, Vector3.RIGHT)
	nose("trim", [Vector2(0, 0.52), Vector2(0.90, 0.52), Vector2(0.88, 0.80), Vector2(0, 0.80)], blk, true, 0.010, 9)
	nose("light", [Vector2(0, 0.735), Vector2(0.88, 0.75), Vector2(0.88, 0.77), Vector2(0, 0.752)], Color("ff2a1c"), true, 0.02, 10)
	box("paint", Vector3(0, 1.10, 2.16), Vector3(1.9, 0.026, 0.30), blk); box2("paint", Vector3(0.95, 1.06, 2.14), Vector3(0.02, 0.16, 0.36), col); box2("trim", Vector3(0.66, 1.0, 2.08), Vector3(0.025, 0.2, 0.16), blk)
	_pipe(0.0, 0.62, 0.075); _plate(0.42)

static func _wheel(r: float, w: float, sport: bool) -> ArrayMesh:
	var c := Carsmith.new()
	c.st = {"smooth": true}
	var R := Vector3.RIGHT
	var rim := r * (0.76 if sport else 0.68)
	var tyre := Color("17181a")
	var al := Color("4a4e53") if sport else Color("a9aeb2")
	c.ring("trim", Vector3.ZERO, R, r, r, -w * 0.38, w * 0.38, tyre, 28)
	for s in [-1.0, 1.0]:
		c.ring("trim", Vector3.ZERO, R, r, r * 0.95, s * w * 0.38, s * w * 0.5, tyre, 28); c.ring("trim", Vector3.ZERO, R, r * 0.95, rim, s * w * 0.5, s * w * 0.49, tyre, 28)
		c.ring("metal", Vector3.ZERO, R, rim, rim * 0.93, s * w * 0.50, s * w * 0.47, al.lightened(0.35), 28); c.ring("trim", Vector3.ZERO, R, rim * 0.93, rim * 0.93, s * w * 0.47, s * w * 0.1, Color("0d0e0f"), 28)
		c.ring("metal", Vector3.ZERO, R, rim * 0.80, 0.0, s * w * 0.16, s * w * 0.16, Color("6e7377"), 20)
		c.ring("metal", Vector3.ZERO, R, r * 0.17, r * 0.15, s * w * 0.40, s * w * 0.45, al, 12); c.ring("metal", Vector3.ZERO, R, r * 0.15, 0, s * w * 0.45, s * w * 0.45, al.darkened(0.3), 12)
		var n := 5
		for i in n * 2:
			var a := TAU * (i / 2) / n + (0.17 if i % 2 else -0.17)
			var xf := Transform3D(Basis(R, a), Vector3.ZERO)
			c.box("metal", Vector3(s * w * 0.40, rim * 0.54, 0), Vector3(w * 0.09, rim * 0.86, r * 0.085), al, xf)
	return c.mesh(["trim", "metal"])
