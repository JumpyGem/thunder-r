extends SceneTree
## Sews a jacket onto the bodies in assets/people: waist, button strip, chest pockets, collar and a loose hem, fitted to the shirt underneath.
## godot --headless --path . -s art/jacket_out.gd     Run it after art/people_out.gd. It can be run again.
const OURS := ["jacket", "collar", "hem"]
var P: PackedVector3Array; var T: PackedInt32Array   # the shirt without its sleeves
var patch: Rect2; var st: SurfaceTool; var k := 1.0; var axis := Vector3.ZERO

func _init() -> void:
	for who in ["man", "woman"]: for lv in ["near", "far"]: _one(who, lv)
	quit()

## A clean piece of cloth in the picture, with no background and no kit in it.
func _patch(who: String, lv: String) -> Rect2:
	var p := "res://assets/people/%s%s_%%s.webp" % [who, "_far" if lv == "far" else ""]; var im: Image = load(p % "multi").get_image(); if im.is_compressed(): im.decompress()
	im.resize(512, 512, Image.INTERPOLATE_BILINEAR); var bad := PackedInt32Array(); bad.resize(513 * 513); var bg := im.get_pixel(511, 1)
	for y in 512: for x in 512:
		var c := im.get_pixel(x, y); var dull := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) < 0.05
		bad[(y + 1) * 513 + x + 1] = bad[y * 513 + x + 1] + bad[(y + 1) * 513 + x] - bad[y * 513 + x] + int(dull)
	var best := Rect2(); var top := -1.0
	for w in [72, 64, 56, 48, 40, 32]: for h in [36, 30, 24, 18]:
		if top > w * h * 1.0: continue
		for y in range(0, 512 - h, 2): for x in range(0, 512 - w, 2):
			if bad[(y + h) * 513 + x + w] - bad[y * 513 + x + w] - bad[(y + h) * 513 + x] + bad[y * 513 + x] > w * h * .02: continue
			var gr := 0; var br := 0; var lt := 0 # it must have the pattern's green, brown and tan
			for j in 6: for i in 10: var c := im.get_pixel(x + int((i + .5) * w / 10), y + int((j + .5) * h / 6)); gr += int(c.g > c.r * 1.01); br += int(c.r > c.g * 1.15 and c.v < .48); lt += int(c.v > .46 and c.r >= c.g)
			if gr < 5 or br < 3 or lt < 4 or gr + br + lt < 18: continue
			if w * h > top: top = w * h; best = Rect2(x + 1, y + 1, w - 2, h - 2)
	print(who, " ", lv, " cloth patch ", best); return Rect2(best.position / 512.0, best.size / 512.0)

## How far out from the middle the shirt is, in a direction, at a height.
func _out(o: Vector3, d: Vector3) -> float:
	var far := 0.0
	for t in range(0, T.size(), 3):
		var a := P[T[t]]; var b := P[T[t + 1]]; var c := P[T[t + 2]]
		if (a.y - o.y > .05 and b.y - o.y > .05 and c.y - o.y > .05) or (o.y - a.y > .05 and o.y - b.y > .05 and o.y - c.y > .05): continue
		var h = Geometry3D.ray_intersects_triangle(o, d, a, b, c)
		if h != null: far = maxf(far, o.distance_to(h))
	return far

func _v(p: Vector3, m: Vector2, w: Array) -> void: # m: metres along the cloth
	var u := Vector2(pingpong(m.x / .36, 1.0), pingpong(m.y / .22, 1.0)); st.set_uv(patch.position + patch.size * u)
	var b := PackedInt32Array(); var ww := PackedFloat32Array(); for e in w: b.append(e[0]); ww.append(e[1])
	while b.size() < 4: b.append(0); ww.append(0.0)
	st.set_bones(b); st.set_weights(ww); st.add_vertex(p)

func _sheet(g: Array, loop: bool, both := false) -> void: # rows of [place, metres, weights]
	for r in g.size() - 1:
		for i in (g[r].size() if loop else g[r].size() - 1):
			var j: int = (i + 1) % g[r].size(); var q := [g[r][i], g[r + 1][i], g[r][j], g[r][j], g[r + 1][i], g[r + 1][j]]; var mj: Vector2 = g[r][j][1]; var fix := Vector2(g[r][i][1].x - mj.x + .02, 0) if loop and j == 0 else Vector2.ZERO
			for pass_ in (2 if both else 1):
				var l := q.duplicate(); if pass_ == 0: l.reverse(); st.set_smooth_group(pass_)
				for e in l: _v(e[0], e[1] + (fix if is_same(e, g[r][j]) or is_same(e, g[r + 1][j]) else Vector2.ZERO), e[2])

func _torso(y: float) -> Array: var c := smoothstep(.98, 1.14, y / k); return [[1, c], [0, 1.0 - c]]

func _add(m: ArrayMesh, n: String) -> void:
	st.generate_normals(); st.index(); st.generate_tangents(); var a := st.commit_to_arrays()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(m.get_surface_count() - 1, n); print("  ", n, " ", a[Mesh.ARRAY_INDEX].size() / 3, " triangles")

func _one(who: String, lv: String) -> void:
	var file := "res://assets/people/%s_%s.res" % [who, lv]; var src: ArrayMesh = load(file); var m := ArrayMesh.new(); k = Soldier.AT[who].k; patch = _patch(who, lv); P = []; T = []
	for i in src.get_surface_count():
		var g := src.surface_get_name(i); if g in OURS: continue
		var a := src.surface_get_arrays(i); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(m.get_surface_count() - 1, g)
		if g == "wear":
			P = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var ok := PackedByteArray(); ok.resize(P.size())
			for q in P.size(): var arm := 0.0; for e in 4: arm += w[q * 4 + e] if b[q * 4 + e] in [3, 4, 5, 6, 7, 8] else 0.0; ok[q] = int(arm < .45)
			for t in range(0, ix.size(), 3): if ok[ix[t]] and ok[ix[t + 1]] and ok[ix[t + 2]] and P[ix[t]].y > .82 * k: T.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	var N := 40 if lv == "near" else 18; var mid := Vector3(0, 0, .005); var rng := RandomNumberGenerator.new(); rng.seed = 5
	var ring := func(y: float, grow: float, folds: float) -> Array:
		var r := []; var o := Vector3(mid.x, y, mid.z)
		for i in N:
			var an := TAU * i / N; var d := Vector3(sin(an), 0, -cos(an)); var f := folds * (sin(an * 7 + 1.3) * .6 + sin(an * 11 + y * 9) * .4); r.append(maxf(_out(o, d), .09 * k) + grow + f)
		var s := [] # no dents
		for i in N: s.append(maxf(r[i], (r[(i + 1) % N] + r[i - 1]) * .5))
		return s
	var tour := func(rows: Array, w: Callable) -> Array:
		var g := []
		for e in rows:
			var r: Array = ring.call(e[0] * k, e[1] * k, e[2] * k); var l := []
			for i in N: var an := TAU * i / N; l.append([Vector3(mid.x + sin(an) * r[i], e[0] * k, mid.z - cos(an) * r[i]), Vector2(an * .19 * k, e[0] * k), w.call(e[0] * k, an)])
			g.append(l)
		return g
	# the jacket: from the ribs down over the waist, where the shirt underneath has no proper cloth
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	_sheet(tour.call([[1.02, .007, .002], [1.05, .011, .003], [1.09, .013, .004], [1.13, .012, .0045], [1.17, .009, .003], [1.21, .006, .002], [1.25, .0005, .0]], func(y, _a): return _torso(y)), true)
	if lv == "near":
		var front := func(x: float, y: float, off: float) -> Vector3: var o := Vector3(x, y, mid.z); return Vector3(x, y, mid.z - maxf(_out(o, Vector3.FORWARD), .08 * k) - off)
		var strip := [] # the button strip
		for i in 12: var y := lerpf(1.05, 1.47, i / 11.0) * k; var l := []; for e in [[-.019, .001], [-.017, .0165], [.017, .0165], [.019, .001]]: l.append([front.call(e[0] * k, y, (e[1] if i < 11 else .004) * k), Vector2(e[0] + .3, y + .1), _torso(y)]); strip.append(l)
		_sheet(strip, false)
		for sx in [-1.0, 1.0]: # pockets with flaps
			for e in [[1.255, 1.365, .052, .008], [1.335, 1.372, .055, .012]]:
				var g := []
				for r in 6:
					var v: float = [0.0, .06, .35, .65, .94, 1.0][r]; var y := lerpf(e[0], e[1], v) * k; var l := []
					for c in 6: var u: float = [0.0, .05, .3, .7, .95, 1.0][c]; var edge := r in [0, 5] or c in [0, 5]; l.append([front.call((sx * .094 + (u * 2 - 1) * e[2]) * k, y, (.0 if edge else e[3]) * k), Vector2(u * .11 + sx * .2 + .3, y + .05), [[1, 1.0]]])
					g.append(l)
				_sheet(g, false)
	_add(m, "jacket")
	# the hem hangs loose over the trousers and moves a little with the thighs
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	_sheet(tour.call([[1.05, .009, .003], [1.0, .014, .004], [.955, .017, .006], [.91, .022, .009], [.875, .026, .011]], func(y, an): var th := .42 * smoothstep(1.0, .88, y / k) * (.35 + .65 * absf(sin(an))); var c := smoothstep(.98, 1.14, y / k) * (1.0 - th); return [[1, c], [0, 1.0 - th - c], [12 if sin(an) > 0 else 9, th]]), true, true)
	_add(m, "hem")
	# the collar: stands up round the neck and folds over, open at the front
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var lo := Vector3(9, 9, 9); var hi := -lo; var top := 0.0
	for q in T: if P[q].y > top: top = P[q].y
	for q in T: if P[q].y > top - .02 * k: lo = lo.min(P[q]); hi = hi.max(P[q])
	print("  neck ", lo, " ", hi); var c := (lo + hi) / 2; var rx := maxf((hi.x - lo.x) / 2, .055 * k); var rz := maxf((hi.z - lo.z) / 2, .055 * k); var g := []
	for e in [[-.040, 1.12], [-.018, 1.02], [.006, .96], [.017, .97], [.018, 1.04], [.002, 1.15], [-.022, 1.30], [-.023, 1.27]]:
		var l := []; var M := N * 3 / 4
		for i in M + 1:
			var u := i / float(M) * 2 - 1; var an := PI + u * 2.86; var f: float = smoothstep(.72, 1.0, absf(u)); var y: float = top + (e[0] - f * (.030 if e[0] > -.03 else .02)) * k # it drops towards the front
			l.append([Vector3(c.x + sin(an) * rx * e[1], y, c.z - cos(an) * rz * (e[1] + f * .10)), Vector2(u * .2 + .3, e[0] + e[1] * .1), [[1, 1.0]]])
		g.append(l)
	_sheet(g, false, true); _add(m, "collar")
	print("SAVED ", who, " ", lv, " ", ResourceSaver.save(m, file, ResourceSaver.FLAG_COMPRESS))
