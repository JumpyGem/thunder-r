class_name Terrain
extends Node3D
## Quadtree terrain built on worker threads around the viewer.

const LEAF := 128.0
const ROOT := 2048.0
const N := 64
const VIEW := 4600.0
var chunks := {}      # key -> {node, ready}
var pending := {}
var done: Array = []
var lock := Mutex.new()
var want := {}
var focus := Vector3.ZERO
var timer := 0.0
var cur := {}         # the piece of land being put in place: {k, ops, i}
var old: Array = []
var shader_mat: ShaderMaterial
static var tree_meshes: Array = []

var tris := PackedInt32Array() # the same for every piece

func _ready() -> void:
	for z in N + 2:
		for x in N + 2:
			var i := z * (N + 3) + x
			tris.append_array([i, i + 1, i + N + 4, i, i + N + 4, i + N + 3])
	shader_mat = Look.mat("ground")
	if tree_meshes.is_empty(): _trees()

const PLANTS := ["pine", "oak", "bush", "rock", "dead", "reeds", "spire", "heather", "tallfir", "birch", "fern", "sapling"]
const GROVE := 12 # a handful of flat trees, for woods on the far hills
const HARD := [0, 1, 3, 4, 6, 8, 9] # what stops you
static var cards := {}    # flat pictures of the big trees for far away
## The plants are modelled by art/blender/trees.py.
static func _trees() -> void:
	var s: Node = load("res://assets/world/plants.glb").instantiate(); var got := {}
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): got[str(m.name)] = m.mesh
	s.free()
	for n in PLANTS:
		var m: ArrayMesh = got[n]
		for i in m.get_surface_count(): m.surface_set_material(i, _bark_or_leaf(n, i))
		tree_meshes.append(m)
	var flat := {}
	for e in [[0, "pine", 14.8, TINT.needle, 0.5], [1, "oak", 13.4, TINT.leaf, 1.0], [8, "tallfir", 18.8, TINT.needle, 0.5], [9, "birch", 14.0, TINT.birch, 0.5]]:
		var c := ArrayMesh.new()
		for q in 2:
			var b := Basis(Vector3.UP, q * PI / 2 + 0.3 + PI / 2); var r: float = e[2] / 2.0; var a := []; a.resize(Mesh.ARRAY_MAX); var x := b.x * float(e[4]); var nn := b.z
			a[Mesh.ARRAY_VERTEX] = PackedVector3Array([-x * r + Vector3(0, e[2] - 0.05, 0), x * r + Vector3(0, e[2] - 0.05, 0), x * r - Vector3(0, 0.05, 0), -x * r - Vector3(0, 0.05, 0)]); a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			a[Mesh.ARRAY_NORMAL] = PackedVector3Array([nn, nn, nn, nn]); var tg := PackedFloat32Array(); for i in 4: tg.append_array([b.x.x, b.x.y, b.x.z, 1.0])
			a[Mesh.ARRAY_TANGENT] = tg; a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3]); c.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			c.surface_set_material(q, Look.mat("card", {"tex": Look.pic("%s%d_col.png" % [e[1], q]), "nor": Look.pic("%s%d_nor.png" % [e[1], q]), "young": e[3][0], "old": e[3][1], "bark": Vector3(1.7, 1.75, 1.8) if e[1] == "birch" else Vector3(0.30, 0.31, 0.32)}, e[1] + str(q))); flat[e[1] + str(q)] = [a, c.surface_get_material(q)]
		cards[e[0]] = c
	var g := ArrayMesh.new(); var r2 := RandomNumberGenerator.new(); r2.seed = 9
	for k in ["pine0", "tallfir1", "oak0", "birch0"]: # one picture of each is enough from so far away
		var a: Array = flat[k][0]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in ({"pine0": 4, "tallfir1": 4, "oak0": 4, "birch0": 1}[k]):
			var x := Transform3D(Basis(Vector3.UP, r2.randf() * TAU).scaled(Vector3.ONE * r2.randf_range(0.75, 1.1)), Vector3(r2.randf_range(-13, 13), 0, r2.randf_range(-13, 13)))
			for j in a[Mesh.ARRAY_INDEX]: st.set_normal((x.basis * a[Mesh.ARRAY_NORMAL][j]).normalized()); var tn := (x.basis * Vector3(a[Mesh.ARRAY_TANGENT][j * 4], 0, a[Mesh.ARRAY_TANGENT][j * 4 + 2])).normalized(); st.set_tangent(Plane(tn, 1.0)); st.set_uv(a[Mesh.ARRAY_TEX_UV][j]); st.add_vertex(x * a[Mesh.ARRAY_VERTEX][j])
		st.index(); st.commit(g); g.surface_set_material(g.get_surface_count() - 1, flat[k][1])
	tree_meshes.append(g)

const TINT := {"needle": [Vector3(0.95, 1.05, 0.85), Vector3(1.35, 1.30, 0.95)], "leaf": [Vector3(0.52, 0.62, 0.44), Vector3(0.86, 0.80, 0.42)], "birch": [Vector3(0.78, 0.86, 0.50), Vector3(1.20, 1.00, 0.42)], "fern": [Vector3(0.80, 0.92, 0.50), Vector3(1.25, 1.05, 0.52)]}
static func _bark_or_leaf(n: String, i: int) -> Material:
	if n in ["reeds", "heather"]: return Look.mat("blade")
	if n in ["rock", "spire"]: return Look.mat("stone", {"tint": Vector3(1.1, 1.1, 1.1)}, "rock")
	if i == 0 and n not in ["fern", "sapling"]: return Look.mat("stone", {"layer": Look.BARK, "mapped": true, "birch": n == "birch", "tint": Vector3.ONE if n == "birch" else Vector3(0.44, 0.47, 0.50)}, "birchbark" if n == "birch" else "bark")
	var k := "needle" if n in ["pine", "tallfir", "fern", "sapling"] else "leaf"; var tn: String = n if TINT.has(n) else k
	return Look.mat("leaf", {"tex": Look.pic(k + "_col.png"), "nor": Look.pic(k + "_nor.png"), "young": TINT[tn][0], "old": TINT[tn][1]}, tn)

func _process(dt: float) -> void:
	timer -= dt
	if timer <= 0:
		timer = 0.1
		_update()
	drain(3000)

## Turn finished worker results into nodes, spending at most this many microseconds.
func drain(budget: int) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < budget:
		if cur.is_empty():
			lock.lock()
			var d: Variant = done.pop_front() if done.size() > 0 else null
			lock.unlock()
			if d == null: break
			_finish(d)
		elif cur.i < cur.ops.size(): cur.ops[cur.i].call(); cur.i += 1
		else: pending.erase(cur.k); chunks[cur.k] = cur.root; cur.root.visible = not _under(cur.k); cur = {}
	while old.size() > 0 and Time.get_ticks_usec() - t0 < budget:
		var n: Node = old[0]
		if n.get_child_count() > 0: n.get_child(n.get_child_count() - 1).free()
		else: n.free(); old.pop_front()

func loaded(p: Vector3) -> bool:
	var k := Vector3i(int(floor(p.x / LEAF)), int(floor(p.z / LEAF)), int(LEAF))
	return chunks.has(k)

func busy() -> int: return pending.size()

func _update() -> void:
	want.clear()
	var r := int(ceil(VIEW / ROOT))
	var cx := int(floor(focus.x / ROOT))
	var cz := int(floor(focus.z / ROOT))
	for z in range(cz - r, cz + r + 1):
		for x in range(cx - r, cx + r + 1): _split(x, z, ROOT)
	var miss := want.keys().filter(func(k): return not chunks.has(k) and not pending.has(k))
	miss.sort_custom(func(a, b): return _dist(a) < _dist(b))
	var far := miss.filter(func(k): return k.z == int(ROOT)) # bare land ahead goes in front of polishing what is near
	for i in mini(2, far.size()): miss.erase(far[i]); miss.insert(i, far[i])
	for k in miss:
		if pending.size() >= 8: break
		pending[k] = true
		WorkerThreadPool.add_task(_build.bind(k))
	var gone := false
	for k in chunks.keys(): # old land goes as soon as its replacement is in place
		if not want.has(k) and _replaced(k): chunks[k].visible = false; old.append(chunks[k]); chunks.erase(k); gone = true
	if gone: for k in chunks: if not chunks[k].visible: chunks[k].visible = not _under(k)

func _has(k: Vector3i) -> bool:
	if chunks.has(k): return true
	if k.z <= int(LEAF): return false
	for j in 2:
		for i in 2: if not _has(Vector3i(k.x * 2 + i, k.y * 2 + j, k.z / 2)): return false
	return true

func _replaced(k: Vector3i) -> bool:
	var u := k
	while u.z < int(ROOT):
		u = Vector3i(floori(u.x / 2.0), floori(u.y / 2.0), u.z * 2)
		if want.has(u): return chunks.has(u)
	return _covered(k)
func _covered(k: Vector3i) -> bool:
	if want.has(k): return chunks.has(k)
	if k.z <= int(LEAF) or _dist(k) > VIEW: return true
	for j in 2:
		for i in 2:
			var c := Vector3i(k.x * 2 + i, k.y * 2 + j, k.z / 2)
			if not _has(c) and _dist(c) <= VIEW: return false
	return true

## Finer pieces wait out of sight until all four are in and the rough one under them goes.
func _under(k: Vector3i) -> bool:
	var u := k
	while u.z < int(ROOT):
		u = Vector3i(floori(u.x / 2.0), floori(u.y / 2.0), u.z * 2)
		if chunks.has(u): return true
	return false

func _dist(k: Vector3i) -> float:
	var s := float(k.z)
	var q := Vector2(focus.x, focus.z)
	var r := Rect2(k.x * s, k.y * s, s, s)
	return q.distance_to(q.clamp(r.position, r.end))

func _split(x: int, z: int, s: float) -> void:
	var k := Vector3i(x, z, int(s))
	var d := _dist(k)
	if d > VIEW: return
	if s > LEAF and d < s * 0.95 and _has(k): # something rougher is always there before the finer pieces come
		for j in 2:
			for i in 2: _split(x * 2 + i, z * 2 + j, s / 2)
	else: want[k] = true

const CANOPY := Color("27331f")
func _build(k: Vector3i) -> void:
	var s := float(k.z)
	var o := Vector2(k.x * s, k.y * s)
	var q := s / N
	var M := N + 3
	var V := PackedVector3Array(); V.resize(M * M)
	var C := PackedColorArray(); C.resize(M * M)
	var NN := PackedVector3Array(); NN.resize(M * M); var U1 := PackedVector2Array(); U1.resize(M * M); var U2 := PackedVector2Array(); U2.resize(M * M)
	var sm: Array[Vector4] = []; sm.resize(M * M)
	var wt: Array[PackedFloat32Array] = []; wt.resize(M * M)
	for z in range(1, M - 1):
		for x in range(1, M - 1):
			var p := o + Vector2(x - 1, z - 1) * q
			var w: PackedFloat32Array = W.weights(p)
			wt[z * M + x] = w; sm[z * M + x] = W.sample(p, w)
	for z in M:
		for x in M:
			var ix := clampi(x - 1, 0, N)
			var iz := clampi(z - 1, 0, N)
			var skirt := x == 0 or z == 0 or x == M - 1 or z == M - 1
			var i0 := (iz + 1) * M + ix + 1
			var a: Vector4 = sm[i0]
			V[z * M + x] = Vector3(ix * q, a.x - (q * 2.0 if skirt else 0.0) - (0.13 if a.y < -0.6 and a.w < 0 else 0.0), iz * q)
			var ax: Vector4 = sm[i0 + 1] if ix < N else sm[i0 - 1]
			var az: Vector4 = sm[i0 + M] if iz < N else sm[i0 - M]
			var bx: Vector4 = sm[i0 - 1] if ix > 0 else a; var bz: Vector4 = sm[i0 - M] if iz > 0 else a
			var cx: Vector4 = ax if ix < N else a; var cz: Vector4 = az if iz < N else a
			NN[z * M + x] = Vector3(-(cx.x - bx.x) / (q * (int(ix > 0) + int(ix < N))), 1.0, -(cz.x - bz.x) / (q * (int(iz > 0) + int(iz < N)))).normalized()
			var ww := wt[i0]; var wd: float = W.wood(o + Vector2(ix, iz) * q, ww); U1[z * M + x] = Vector2(wd * 0.95 + ww[0] * 0.18 if a.w < 0 else 0.0, clampf(ww[1] * 1.1 + (0.8 if a.x < 1.2 else 0.0), 0.0, 1.0))
			U2[z * M + x] = Vector2(1.0 if a.y < 1.4 and a.z == W.R_DIRT else 0.0, maxf(1.0 - smoothstep(0.6, 3.6, a.y) if a.z != W.R_DIRT else 0.0, (0.46 if W.sites[int(a.w)].type == "base" else 0.30) if a.w >= 0 else 0.0))
			if not skirt: C[z * M + x] = W.color(o + Vector2(ix, iz) * q, a, maxf(absf(ax.x - a.x), absf(az.x - a.x)) / q, wt[i0], wd); if s > 512.0 and a.w < 0: C[z * M + x] = C[z * M + x].lerp(CANOPY, wd * 0.6)
	for i in M: # the skirts take the colour of the edge
		C[i] = C[clampi(i, 1, M - 2) + M]; C[(M - 1) * M + i] = C[(M - 2) * M + clampi(i, 1, M - 2)]
		C[i * M] = C[clampi(i, 1, M - 2) * M + 1]; C[i * M + M - 1] = C[clampi(i, 1, M - 2) * M + M - 2]
	var faces: Array = [] # solid ground, in sixteen squares
	if s == LEAF:
		for bz in 4:
			for bx in 4:
				var fs := PackedVector3Array()
				for z in range(1 + bz * 16, 17 + bz * 16):
					for x in range(1 + bx * 16, 17 + bx * 16):
						var i := z * M + x
						fs.append_array([V[i], V[i + 1], V[i + M + 1], V[i], V[i + M + 1], V[i + M]])
				faces.append(fs)
	var trees := []
	var stand: Array = []
	if true:
		var l := _scatter(o, s)
		for t in l.size():
			trees.append(buffer(l[t]))
			if s == LEAF and t in HARD:
				for x in l[t]:
					var sc: float = x.basis.x.length()
					stand.append([x.origin + Vector3(0, (2.5 if t != 3 else 0.2) * sc, 0), (0.8 if t in [3, 6] else (0.14 if t == 9 else 0.3)) * sc, (5.0 if t != 3 else 2.0) * sc])
	lock.lock()
	done.append({"k": k, "V": V, "C": C, "N": NN, "U1": U1, "U2": U2, "I": tris, "f": faces, "t": trees, "p": stand})
	lock.unlock()

func _scatter(o: Vector2, s: float) -> Array:
	var out: Array = []; out.resize(PLANTS.size() + 1)
	for i in out.size(): out[i] = []
	var n := int(s / LEAF); var far := s > 512.0
	for cz in n:
		for cx in n:
			var co := o + Vector2(cx, cz) * LEAF
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector2i(co))
			var w := W.weights(co + Vector2(64, 64))
			if w[1] > 0.95 and s > 256.0: continue
			var count := int(540 * (1.0 - w[1]) + w[1] * 30)
			if far: count = 11 if s < ROOT else 8
			elif s > 128.0: count = int(count * (0.75 if s < 512.0 else 0.42)) # the first ones stay where they were
			for i in count:
				var p := co + Vector2(rng.randf(), rng.randf()) * LEAF
				var pick := rng.randf(); var sz := rng.randf(); var rot := rng.randf() * TAU; var fr := rng.randf(); var chance := rng.randf()
				var acc := 0.0; var f := 0
				for j in 5:
					acc += w[j]
					if fr <= acc: f = j; break
				var wd: float = W.wood(p, w)
				if far:
					if chance > wd: continue
				elif f != 1 and chance > lerpf([0.042, 1.0, 0.09, 0.06, 0.075][f], 1.0, wd): continue
				var sp := W.sample(p)
				if sp.w >= 0 or sp.y < (6.5 if wd > 0.3 else 3.5): continue
				var deep := wd > 0.55; var t := 0
				if sp.x < 0.6:
					if sp.x < -1.2 or f == 0 or far: continue
					t = 5
				elif far: t = GROVE
				else:
					match f:
						0: t = (8 if pick < 0.42 else (0 if pick < 0.68 else (9 if pick < 0.80 else (1 if pick < 0.88 else (11 if pick < 0.96 else 4))))) if deep else (1 if pick < 0.30 else (9 if pick < 0.45 else (0 if pick < 0.58 else (2 if pick < 0.84 else (11 if pick < 0.93 else 3)))))
						1: t = 6 if pick < 0.12 else (3 if pick < 0.6 else 2)
						2: t = (0 if pick < 0.5 else (9 if pick < 0.75 else 11)) if deep else (7 if pick < 0.7 else (3 if pick < 0.9 else 2))
						3: t = (1 if pick < 0.42 else (9 if pick < 0.80 else 2)) if deep else (1 if pick < 0.28 else (9 if pick < 0.42 else (2 if pick < 0.75 else 5)))
						4: t = (8 if pick < 0.45 else (0 if pick < 0.75 else (4 if pick < 0.87 else 11))) if deep else (0 if pick < 0.30 else (4 if pick < 0.55 else (5 if pick < 0.8 else 2)))
				if s > 256.0 and t in [2, 5, 7, 11]: continue
				if t in [0, 8] and _near_site(p): t = 11 # nothing tall at the end of a runway
				sz = lerpf(0.66, 1.12, sz) if t in [0, 1, 8, 9] else (lerpf(0.6, 1.5, sz) if t == 11 else lerpf(0.75, 1.45, sz))
				out[t].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * sz), Vector3(p.x - o.x, sp.x - (1.5 if far else 0.15), p.y - o.y)))
			if s == LEAF and w[0] + w[3] + w[4] > 0.4: # ferns on the floor of the wood
				for i in 1100:
					var p := co + Vector2(rng.randf(), rng.randf()) * LEAF; var sz := rng.randf_range(0.6, 1.25); var rot := rng.randf() * TAU; var chance := rng.randf()
					if chance > W.wood(p, w) or W.n2.get_noise_2dv(p * 4.0) < -0.22: continue
					var sp := W.sample(p); if sp.w >= 0 or sp.y < 3.0 or sp.x < 0.8: continue
					out[10].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * sz), Vector3(p.x - o.x, sp.x - 0.04, p.y - o.y)))
	return out

static func _near_site(p: Vector2) -> bool:
	var c: Variant = W.cells.get(Vector2i((p / W.CELL).floor()))
	return c != null and Array(c.s).any(func(i): return W.sites[i].type in ["base", "airbase", "airport"])

## The layout MultiMesh wants: twelve numbers for each tree.
static func buffer(l: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array(); b.resize(l.size() * 12)
	for i in l.size():
		var x: Transform3D = l[i]
		for r in 3:
			b[i * 12 + r * 4] = x.basis.x[r]; b[i * 12 + r * 4 + 1] = x.basis.y[r]; b[i * 12 + r * 4 + 2] = x.basis.z[r]; b[i * 12 + r * 4 + 3] = x.origin[r]
	return b

static var _posts := {}
## Tree trunks to bump into: [middle, radius, height]. Sizes are rounded so the shapes can be shared.
static func posts(root: Node3D, l: Array) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	for e in l:
		var key := Vector2i(roundi(e[1] * 20), roundi(e[2] * 2))
		if not _posts.has(key): var cy := CylinderShape3D.new(); cy.radius = key.x / 20.0; cy.height = key.y / 2.0; _posts[key] = cy
		var o := body.create_shape_owner(body)
		body.shape_owner_set_transform(o, Transform3D(Basis.IDENTITY, e[0]))
		body.shape_owner_add_shape(o, _posts[key])
	root.add_child(body)

func _finish(d: Dictionary) -> void:
	if not want.has(d.k): pending.erase(d.k); return
	var s := float(d.k.z)
	var root := Node3D.new()
	root.position = Vector3(d.k.x * s, 0, d.k.y * s)
	root.visible = false
	add_child(root)
	var ops: Array = [_ground.bind(root, d)]
	for f in d.f: ops.append(_solid.bind(root, f))
	for i in range(0, d.p.size(), 24): ops.append(posts.bind(root, d.p.slice(i, i + 24)))
	for t in d.t.size(): if d.t[t].size() > 0: ops.append(Scenery._plant.bind(root, t, d.t[t], s <= LEAF))
	cur = {"k": d.k, "ops": ops, "i": 0, "root": root}

func _ground(root: Node3D, d: Dictionary) -> void:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d.V; a[Mesh.ARRAY_COLOR] = d.C; a[Mesh.ARRAY_NORMAL] = d.N; a[Mesh.ARRAY_TEX_UV] = d.U1; a[Mesh.ARRAY_TEX_UV2] = d.U2; a[Mesh.ARRAY_INDEX] = d.I
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, shader_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

func _solid(root: Node3D, f: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)

func _exit_tree() -> void:
	if not cur.is_empty(): pending.erase(cur.k)
	while pending.size() > 0:
		OS.delay_msec(5)
		lock.lock()
		for d in done: pending.erase(d.k)
		done.clear()
		lock.unlock()
