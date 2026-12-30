class_name Fort
extends RefCounted
## What makes a base look lived in: fittings on the buildings, the outer wall with its wire, and the gates.
## Nothing here moves a building, a road or a place where somebody stands.

const NAMES := {"barracks": "BARRACKS", "mess": "MESS HALL", "hospital": "", "armoury": "ARMOURY", "hq": "HEADQUARTERS", "hangar": "", "garage": "MOTOR POOL", "brig": "DETENTION", "storehouse": "STORES",
	"office": "OFFICES", "classroom": "TRAINING", "rec": "RECREATION", "missile": "LAUNCH CONTROL", "tower": "TOWER"}
const PITCHED := ["barracks"]
const BARRED := ["armoury", "brig", "hq", "missile", "storehouse"]
const CON := Color("8d8f88")
const STEEL := Color("5c6265")
const DARK := Color("33383a")
const SAND := Color("a79c84")
static var coil_mesh: ArrayMesh
static var lock := Mutex.new()

## Marks everything drawn since the colour count g as painted metal.
static func metal(k: Kit, g: int) -> void:
	for i in range(g, k.C.size()): k.C[i].a = 0.907

static func bar(k: Kit, c: Vector3, s: Vector3, col := STEEL, sol := false) -> void:
	var g := k.C.size(); k.box(c, s, col, sol); metal(k, g)
static func pipe(k: Kit, c: Vector3, r: float, h: float, col := STEEL, axis := Vector3.UP, n := 7, sol := false) -> void:
	var g := k.C.size(); k.cyl(c, r, h, col, axis, n, -1.0, sol); metal(k, g)

## One filled sack, lying along x: round and sagging, pinched at the ends.
static func sack(k: Kit, at: Vector3, yaw: float, dark: float) -> void:
	var o := k.xf * Transform3D(Basis(Vector3.UP, yaw), at); var c := SAND.darkened(dark); c.a = 0.93; var ring := []
	for e in [[-0.37, 0.45], [-0.25, 1.0], [0.25, 1.0], [0.37, 0.45]]:
		var l := []
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0; var n := Vector3(0, sin(a), cos(a)); l.append([o * Vector3(e[0], n.y * 0.112 * lerpf(0.75, 1.0, e[1]), n.z * 0.215 * e[1]), (o.basis * (Vector3(signf(e[0]) * (1.0 - e[1]) * 1.6, n.y * 1.5, n.z))).normalized()])
		ring.append(l)
	for r in 3:
		for i in 6:
			var j := (i + 1) % 6; var b := k.V.size()
			for q in [ring[r][i], ring[r][j], ring[r + 1][j], ring[r + 1][i]]: k.V.append(q[0]); k.N.append(q[1]); k.C.append(c)
			k.I.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	for e in [0, 3]:
		for h in [[0, 1, 2, 3], [3, 4, 5, 0]]:
			var b := k.V.size(); var l: Array = h if e == 3 else [h[3], h[2], h[1], h[0]]
			for q in l: k.V.append(ring[e][q][0]); k.N.append(ring[e][q][1]); k.C.append(c)
			k.I.append_array([b, b + 1, b + 2, b, b + 2, b + 3])

## A straight wall of sacks along x, for looks: what stops you is drawn by the caller.
static func sacks(k: Kit, at: Vector3, yaw: float, length: float, rows: int, rng: RandomNumberGenerator, deep := 1) -> void:
	var o := k.xf; k.xf = o * Transform3D(Basis(Vector3.UP, yaw), at); var n := maxi(1, int(length / 0.68))
	for r in rows:
		var m := n - r % 2
		for i in m:
			for z in deep: sack(k, Vector3((i - (m - 1) / 2.0) * 0.68 + rng.randf_range(-0.03, 0.03), 0.10 + r * 0.19, (z - (deep - 1) / 2.0) * 0.36 + rng.randf_range(-0.03, 0.03)), rng.randf_range(-0.09, 0.09), rng.randf_range(0.0, 0.16))
	k.xf = o

static func _crate(k: Kit, p: Vector3, s: Vector3, col: Color) -> void:
	k.box(p + Vector3(0, s.y / 2, 0), s, col)
	for x in [-1, 1]: k.box(p + Vector3(x * (s.x / 2 - 0.09), s.y / 2, 0), Vector3(0.09, s.y + 0.03, s.z + 0.05), col.darkened(0.25), false)
	for y in [0.07, s.y - 0.07]: k.box(p + Vector3(0, y, 0), Vector3(s.x + 0.04, 0.09, s.z + 0.05), col.darkened(0.18), false)

## Everything fixed to the outside of a base building. k.fit is drawn near by only.
static func fit(k: Kit, t: String, f: int) -> void:
	if not NAMES.has(t): return
	var o := Kit.new(); k.fit = o; var rng := RandomNumberGenerator.new(); rng.seed = hash(t)
	var w := k.size.x; var d := k.size.y; var H := k.ceiling; var camo: Color = D.FACTIONS[f].camo
	k.box(Vector3(0, -0.10, 0.6), Vector3(w + 5.0, 0.08, d + 5.6), Color("85867f"), false); for i in range(k.C.size() - 24, k.C.size()): k.C[i].a = 0.96 # the ground round it is concreted
	for side in 4:
		var L := w if side < 2 else d; var z := (d if side < 2 else w) / 2.0 + 0.1
		o.xf = Transform3D(Basis(Vector3.UP, [0.0, PI, PI / 2, -PI / 2][side]), Vector3.ZERO)
		var to := o.xf.affine_inverse(); var here := func(r: Rect2) -> Array: # where a piece of wall lies along this side, or nothing
			var c := to * Vector3(r.get_center().x, 0, r.get_center().y); var half := maxf(r.size.x, r.size.y) / 2.0
			return [c.x - half, c.x + half] if absf(c.z - (z - 0.1)) < 0.06 and (r.size.x > r.size.y) == (side < 2) else []
		var wins: Array = []; var spans: Array = []
		for q in k.tall_windows: var e: Array = here.call(q.rect); if not e.is_empty(): wins.append([e[0], e[1], q.sill])
		for q in k.walls:
			var e: Array = here.call(q)
			if e.is_empty(): continue
			o.box(Vector3((e[0] + e[1]) / 2, 0.21, z + 0.03), Vector3(e[1] - e[0], 0.42, 0.09), CON.darkened(0.12), false)
			if not wins.any(func(v): return absf(v[0] - e[0]) < 0.05 and absf(v[1] - e[1]) < 0.05): spans.append(e)
		for e in spans: # ribs, with room for the rest between them
			var n := int((e[1] - e[0]) / 4.6)
			for i in range(1, n + 1): o.box(Vector3(lerpf(e[0], e[1], float(i) / (n + 1)), H / 2, z + 0.05), Vector3(0.34, H, 0.12), CON, false)
		for x in [-1, 1]: o.box(Vector3(x * (L / 2 - 0.12), H / 2, z + 0.05), Vector3(0.52, H, 0.14), CON, false)
		for v in wins:
			var m: float = (v[0] + v[1]) / 2; var ww: float = v[1] - v[0]; var y0: float = v[2]
			o.box(Vector3(m, 2.31, z + 0.06), Vector3(ww + 0.4, 0.2, 0.16), CON, false); o.box(Vector3(m, y0 - 0.07, z + 0.08), Vector3(ww + 0.3, 0.12, 0.22), CON, false)
			if t in BARRED:
				for i in range(1, int(ww / 0.17)): bar(o, Vector3(v[0] + i * 0.17, (y0 + 2.2) / 2, z + 0.05), Vector3(0.025, 2.2 - y0, 0.025), DARK)
				for y in [y0 + 0.25, 1.95]: bar(o, Vector3(m, y, z + 0.05), Vector3(ww, 0.035, 0.03), DARK)
		for q in k.doors:
			if q.h <= 0.0: continue
			var a: Vector3 = to * (q.pos + (Vector3(q.w, 0, 0) if q.axis == 0 else Vector3(0, 0, q.w)) / 2.0)
			if absf(a.z - (z - 0.1)) > 0.06 or (q.axis == 0) != (side < 2): continue
			for x in [-1, 1]: o.box(Vector3(a.x + x * (q.w / 2 + 0.11), q.h / 2, z + 0.06), Vector3(0.2, q.h, 0.16), CON, false)
			o.box(Vector3(a.x, q.h + 0.1, z + 0.06), Vector3(q.w + 0.42, 0.2, 0.16), CON, false)
			bar(o, Vector3(a.x, q.h + 0.36, z + 0.62), Vector3(q.w + 1.1, 0.05, 1.25), DARK); bar(o, Vector3(a.x, q.h + 0.33, z + 1.23), Vector3(q.w + 1.1, 0.13, 0.04), camo.darkened(0.25))
			for x in [-1, 1]: bar(o, Vector3(a.x + x * (q.w / 2 + 0.45), q.h + 0.16, z + 0.3), Vector3(0.04, 0.04, 0.6), DARK)
			o.box(Vector3(a.x, q.h + 0.27, z + 0.16), Vector3(0.34, 0.10, 0.14), Color("fff1cf80"), false)
			bar(o, Vector3(a.x + q.w / 2 + 0.42, 1.25, z + 0.04), Vector3(0.12, 0.2, 0.06), DARK)
			if side == 0 and NAMES[t] != "": k.signs.append({"t": NAMES[t], "pos": Vector3(a.x, q.h + 0.36 + (H - q.h - 0.36) / 2 + 0.06, z + 0.04), "s": clampf((H - q.h - 0.5) * 0.62, 0.22, 0.5), "c": Color("e6e2d2")})
		if side == 1: # the back: a ladder to the roof, and rainwater pipes
			for x in [-1, 1]: pipe(o, Vector3(x * (L / 2 - 0.75), H / 2, z + 0.12), 0.055, H, STEEL); bar(o, Vector3(x * (L / 2 - 0.75), H - 0.1, z + 0.12), Vector3(0.24, 0.26, 0.2), STEEL)
			var free := spans.filter(func(e): return e[1] - e[0] > 2.4)
			if not free.is_empty() and not t in PITCHED:
				var x: float = free[0][0] + 1.15
				for q in [-0.24, 0.24]: bar(o, Vector3(x + q, (H + 1.2) / 2 + 0.2, z + 0.2), Vector3(0.05, H + 0.9, 0.05))
				for i in int((H + 0.5) / 0.33): bar(o, Vector3(x, 0.45 + i * 0.33, z + 0.2), Vector3(0.46, 0.03, 0.03))
		if side >= 2: # the ends: cooling, a fuse box, and things left against the wall
			for e in spans:
				if e[1] - e[0] < 3.0: continue
				var x: float = e[0] + 1.3
				bar(o, Vector3(x, 2.15, z + 0.27), Vector3(0.95, 0.68, 0.42), Color("b9bdb8")); pipe(o, Vector3(x - 0.12, 2.15, z + 0.485), 0.27, 0.02, DARK, Vector3.BACK, 14); pipe(o, Vector3(x + 0.55, 1.05, z + 0.07), 0.025, 2.1, DARK)
				bar(o, Vector3(x + 0.95, 1.4, z + 0.09), Vector3(0.42, 0.6, 0.18), Color("7f8886")); bar(o, Vector3(x + 0.95, 1.4, z + 0.185), Vector3(0.14, 0.14, 0.01), Color("d9b23c"))
				if side == 2: _crate(o, Vector3(x + 0.1, -0.06, z + 0.62), Vector3(1.05, 0.62, 0.7), Color("6b6a45")); _crate(o, Vector3(x + 0.05, 0.56, z + 0.6), Vector3(0.85, 0.42, 0.55), Color("5c5f42"))
				else:
					for i in 2: _barrel(o, Vector3(x - 0.2 + i * 0.68, -0.06, z + 0.6 + 0.06 * i), [Color("4d5a45"), Color("7a4233")][i])
				break
	o.xf = Transform3D.IDENTITY
	if t == "garage" or t == "hangar": # the big doors: a shutter box over each, and yellow posts so nobody clips the frame
		for e in ([[0.0, 26.0, 8.0]] if t == "hangar" else [[-7.5, 5.5, 4.0], [0.0, 5.5, 4.0], [7.5, 5.5, 4.0]]):
			bar(o, Vector3(e[0], e[2] + 0.28, d / 2 + 0.26), Vector3(e[1] + 0.3, 0.5, 0.34), STEEL)
			for x in [-1, 1]: pipe(o, Vector3(e[0] + x * (e[1] / 2 + 0.22), 0.5, d / 2 + 0.45), 0.09, 1.15, Color("d0a62c"), Vector3.UP, 10); bar(o, Vector3(e[0] + x * (e[1] / 2 + 0.05), e[2] / 2, d / 2 + 0.13), Vector3(0.12, e[2], 0.08), STEEL)
	var y := H + 0.29
	if t in PITCHED:
		for x in [-w * 0.3, w * 0.3]: pipe(o, Vector3(x, H + 1.7, -d * 0.2), 0.11, 2.6, DARK, Vector3.UP, 9); pipe(o, Vector3(x, H + 3.0, -d * 0.2), 0.19, 0.12, DARK, Vector3.UP, 9)
	elif t != "tower":
		for x in ([-0.28, 0.2] if w > 13 else [0.12]): # cooling plant and ducts
			var p := Vector3(w * x, y, -d * 0.18)
			bar(o, p + Vector3(0, 0.62, 0), Vector3(1.9, 1.05, 1.3), Color("a9ada8")); bar(o, p + Vector3(0, 0.06, 0), Vector3(2.1, 0.1, 1.1), DARK); pipe(o, p + Vector3(0, 1.17, 0), 0.46, 0.07, DARK, Vector3.UP, 16); bar(o, p + Vector3(1.75, 0.4, 0), Vector3(1.7, 0.42, 0.42), Color("9a9f9b"))
			for i in 5: bar(o, p + Vector3(0, 0.3 + i * 0.15, 0.66), Vector3(1.6, 0.04, 0.03), DARK)
		for i in 3: pipe(o, Vector3(w * (-0.1 + i * 0.13), y + 0.35, d * 0.2), 0.08, 0.7, STEEL, Vector3.UP, 8); pipe(o, Vector3(w * (-0.1 + i * 0.13), y + 0.72, d * 0.2), 0.15, 0.08, STEEL, Vector3.UP, 8)
		if t in ["hq", "missile", "brig", "storehouse"]:
			var a := Vector3(w * 0.4, y, d * 0.28); pipe(o, a + Vector3(0, 3.0, 0), 0.045, 6.0, DARK)
			for i in 4: bar(o, a + Vector3(0, 3.6 + i * 0.6, 0), Vector3(1.3 - i * 0.22, 0.025, 0.025), DARK)
			pipe(o, a + Vector3(-1.4, 0.75, 0), 0.5, 0.09, Color("c9ccc8"), Vector3(0.2, 0.5, 1).normalized(), 16); pipe(o, a + Vector3(-1.4, 0.35, -0.1), 0.05, 0.7, DARK)
		if t in ["hq", "armoury"]: # men could hold the roof
			for x in [-1, 1]: sacks(o, Vector3(x * (w / 2 - 1.75), H + 0.75, d / 2 + 0.02), 0.0, 3.0, 3, rng)
	for x in ([-1, 1] if t != "tower" else []): # floodlights on the front corners
		bar(o, Vector3(x * (w / 2 - 0.4), H + 0.98, d / 2 + 0.1), Vector3(0.05, 0.5, 0.05), DARK); bar(o, Vector3(x * (w / 2 - 0.4), H + 1.25, d / 2 + 0.2), Vector3(0.44, 0.3, 0.2), DARK); o.box(Vector3(x * (w / 2 - 0.4), H + 1.25, d / 2 + 0.31), Vector3(0.36, 0.22, 0.02), Color("fff1cf80"), false)
	if t in ["storehouse", "garage", "hangar"]: k.signs.append({"t": {"storehouse": "STORES", "garage": "MOTOR POOL", "hangar": "HANGAR"}[t], "pos": Vector3(0, H + 0.47, d / 2 + 0.17), "s": 0.38 if t != "hangar" else 0.42, "c": Color("23282a")})
	for i in o.C.size(): # bare concrete out here gets rain and dirt like the walls do
		if o.C[i].a > 0.99 and absf(o.C[i].r - o.C[i].g) < 0.02 and absf(o.C[i].g - o.C[i].b) < 0.05: o.C[i].a = 0.96
	k.solid.append_array(o.solid)

static func _barrel(k: Kit, p: Vector3, c: Color) -> void:
	pipe(k, p + Vector3(0, 0.44, 0), 0.285, 0.88, c, Vector3.UP, 14, true)
	for y in [0.02, 0.30, 0.58, 0.86]: pipe(k, p + Vector3(0, y, 0), 0.30, 0.035, c.darkened(0.2), Vector3.UP, 14)

## Ten metres of concrete wall round a base, with its posts and cap. xf lies along x on the ground.
static func wall(k: Kit, at: Transform3D) -> void:
	var o := k.xf; k.xf = o * at
	k.box(Vector3(0, 1.3, 0), Vector3(10, 2.6, 0.12), CON); k.weather(); k.box(Vector3(0, 0.24, 0), Vector3(10, 0.5, 0.36), CON.darkened(0.15), false)
	for x in [-5.0, -2.5, 0.0, 2.5]: k.box(Vector3(x, 1.4, 0), Vector3(0.26, 2.8, 0.30), CON.darkened(0.06), false); k.weather()
	k.box(Vector3(0, 2.68, 0), Vector3(10, 0.14, 0.30), CON.lightened(0.05), false)
	for x in [-5.0, 0.0]:
		for s in [-1, 1]: var q := k.xf; k.xf = q * Transform3D(Basis(Vector3.RIGHT, s * 0.7), Vector3(x, 2.75, 0)); bar(k, Vector3(0, 0.3, 0), Vector3(0.05, 0.62, 0.05), DARK); k.xf = q
	k.xf = o

## Five metres of razor wire in a coil, along x.
static func coil() -> ArrayMesh:
	lock.lock()
	if coil_mesh == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14 * 10; var r := 0.34; var last := Vector3.ZERO
		for i in n + 1:
			var a := TAU * i / 10.0; var p := Vector3(-2.5 + 5.0 * i / n, sin(a) * r, cos(a) * r)
			if i > 0:
				var along := (p - last).normalized(); var out := Vector3(0, p.y, p.z).normalized() * 0.011; var flat := along.cross(out).normalized() * 0.011
				for v in [out, flat]:
					for q in [last - v, last + v, p + v, last - v, p + v, p - v]: st.set_normal(out.normalized()); st.add_vertex(q)
			last = p
		var m := StandardMaterial3D.new(); m.albedo_color = Color("9aa0a3"); m.metallic = 0.7; m.roughness = 0.42; m.cull_mode = BaseMaterial3D.CULL_DISABLED; st.set_material(m); coil_mesh = st.commit()
	lock.unlock(); return coil_mesh

## The pillars, sandbags and stop lines of a gate. at: the middle of the gate, x across the road, -z into the base.
static func gate(k: Kit, at: Transform3D, f: int) -> void:
	var o := k.xf; k.xf = o * at; var camo: Color = D.FACTIONS[f].camo; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for x in [-9.0, 9.0]:
		k.box(Vector3(x, 2.0, 0), Vector3(2.4, 4.0, 2.4), CON); k.weather(); k.box(Vector3(x, 0.3, 0), Vector3(2.75, 0.6, 2.75), CON.darkened(0.15)); k.box(Vector3(x, 4.15, 0), Vector3(2.9, 0.3, 2.9), CON.lightened(0.04)); k.box(Vector3(x, 3.45, 0), Vector3(2.46, 0.5, 2.46), camo.lightened(0.1), false)
		for z in [-1, 1]: bar(k, Vector3(x, 1.9, z * 1.22), Vector3(1.5, 1.5, 0.05), DARK); bar(k, Vector3(x, 4.5, z * 1.25), Vector3(0.6, 0.34, 0.24), DARK); k.box(Vector3(x, 4.5, z * 1.38), Vector3(0.5, 0.25, 0.02), Color("fff1cf80"), false)
		var s := signf(x) # steel gates, folded back against the wall
		for i in 15: bar(k, Vector3(x + s * (1.7 + i * 0.36), 1.45, -0.55), Vector3(0.05, 2.5, 0.05), DARK)
		for y in [0.3, 1.45, 2.65]: bar(k, Vector3(x + s * 4.2, y, -0.55), Vector3(5.4, 0.08, 0.07), DARK)
		for i in 9: k.box(Vector3(s * 7.62, 0.55 + i * 0.3, 0), Vector3(0.05, 0.3, 2.44), Color("d0a62c") if i % 2 else Color("26282a"), false)
	k.xf = o
