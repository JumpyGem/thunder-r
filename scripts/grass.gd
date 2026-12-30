class_name Grass
extends Node3D
## Real blades of grass round the player, made in squares on other threads as you walk.

const CELL := 16.0
const REACH := [15.0, 34.0, 52.0, 75.0]
const THICK := [5.0, 8.0, 11.0, 13.0]    # clumps to the square metre
var focus := Vector3.ZERO
var cells := {}
var making := {}
var done: Array = []
var lock := Mutex.new()
var timer := 0.0
static var blades: ArrayMesh

func _ready() -> void:
	if blades == null: blades = _clump()
	Look.on_change.append(_again)

func _again() -> void:
	for k in cells: if cells[k]: cells[k].queue_free()
	cells.clear()

static func _clump() -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = 5; var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for b in 17:
		var a := r.randf() * TAU; var at := Vector3(cos(a), 0, sin(a)) * sqrt(r.randf()) * 0.27; var h := r.randf_range(0.16, 0.36); var f := r.randf() * TAU; var side := Vector3(cos(f), 0, sin(f)); var lean := Vector3(-side.z, 0, side.x) * r.randf_range(0.05, 0.22) * (1 if r.randf() < 0.5 else -1); var w := r.randf_range(0.0035, 0.0065); var n := V.size()
		for i in 3:
			var t := i / 3.0; var c := at + Vector3(0, h * t, 0) + lean * t * t; var q := w * (1.0 - t * 0.45); V.append_array([c - side * q, c + side * q]); N.append_array([side.cross(Vector3.UP), side.cross(Vector3.UP)]); U.append_array([Vector2(0, t), Vector2(1, t)])
		V.append(at + Vector3(0, h * 0.96, 0) + lean); N.append(side.cross(Vector3.UP)); U.append(Vector2(0.5, 1))
		for i in 2: var k := n + i * 2; I.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
		I.append_array([n + 4, n + 5, n + 6])
	for e in 2: # a wild flower, which only shows in some of the clumps
		var n := V.size(); var d := Vector3(cos(e * 1.57), 0, sin(e * 1.57)) * 0.022; var up := Vector3(0, 0.03, 0); var at := Vector3(0.03, 0.33, 0.02)
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: V.append(at + d * q[0] + up * q[1] * 0.6); N.append(Vector3.UP); U.append(Vector2(3.0 + q[0], 0.5 + q[1] * 0.5))
		I.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = V; g[Mesh.ARRAY_NORMAL] = N; g[Mesh.ARRAY_TEX_UV] = U; g[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); return m

func _process(dt: float) -> void:
	timer -= dt
	lock.lock(); var d: Variant = done.pop_front() if not done.is_empty() else null; lock.unlock()
	if d != null: _place(d)
	if timer > 0: return
	timer = 0.15; Look.start(); var reach: float = REACH[Look.quality]; var f := Vector2(focus.x, focus.z); var c := Vector2i((f / CELL).floor()); var n := ceili(reach / CELL); var near := focus.y - maxf(W.height(f), 0.0) < 40.0
	for k in cells.keys(): if not near or _away(k, f) > reach + CELL: if cells[k]: cells[k].queue_free(); cells.erase(k)
	if not near: return
	var want := []
	for y in range(-n, n + 1): for x in range(-n, n + 1): var k := c + Vector2i(x, y); if _away(k, f) < reach and not cells.has(k) and not making.has(k): want.append(k)
	want.sort_custom(func(a, b): return _away(a, f) < _away(b, f))
	for k in want:
		if making.size() >= 4: break
		making[k] = WorkerThreadPool.add_task(_grow.bind(k, THICK[Look.quality]))

static func _away(k: Vector2i, f: Vector2) -> float: return Rect2(Vector2(k) * CELL, Vector2(CELL, CELL)).grow(0.001).abs().get_center().distance_to(f) - CELL * 0.5

func _grow(k: Vector2i, thick: float) -> void:
	var o := Vector2(k) * CELL; var S: Array[Vector4] = []; var C: Array[Color] = []; var dry: Array[float] = []
	for z in 9:
		for x in 9:
			var p := o + Vector2(x, z) * 2.0; var w: PackedFloat32Array = W.weights(p); var s: Vector4 = W.sample(p, w); S.append(s); C.append(W.color(p, s, 0.0, w)); dry.append(clampf(1.0 - w[1] * 1.5 - w[0] * 0.15, 0.03, 1.0) * (1.0 - 0.68 * W.wood(p, w)))
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var b := PackedFloat32Array(); var n := int(CELL * CELL * thick); b.resize(n * 16); var m := 0
	for i in n:
		var u := r.randf() * 8.0; var v := r.randf() * 8.0; var chance := r.randf(); var a := r.randf() * TAU; var sz := r.randf_range(0.75, 1.3); var tone := r.randf_range(0.8, 1.25); var x := mini(int(u), 7); var z := mini(int(v), 7); var j := z * 9 + x; var fu := u - x; var fv := v - z
		var s0 := S[j]; if s0.w >= 0 or s0.x < 0.5: continue
		var rd := lerpf(lerpf(s0.y, S[j + 1].y, fu), lerpf(S[j + 9].y, S[j + 10].y, fu), fv)
		if rd < 1.5 or rd < 4.0 and chance > (rd - 1.2) / 2.8 or chance > dry[j]: continue
		var p := o + Vector2(u, v) * 2.0; var lush: float = W.n2.get_noise_2dv(p * 3.0); if lush < -0.45 and chance > 0.35: continue
		var h := s0.x + (S[j + 1].x - s0.x) * fu + (S[j + 10].x - S[j + 1].x) * fv if fu > fv else s0.x + (S[j + 10].x - S[j + 9].x) * fu + (S[j + 9].x - s0.x) * fv # the same two triangles as the land
		if absf(S[j + 1].x - s0.x) + absf(S[j + 9].x - s0.x) > 2.4: continue
		var tall := sz * (1.0 + clampf(lush, -0.4, 0.5) * 0.9); var c := C[j].srgb_to_linear(); var g := c.r * 0.3 + c.g * 0.6 + c.b * 0.1; var q := m * 16; m += 1
		b[q] = cos(a) * sz; b[q + 2] = sin(a) * sz; b[q + 3] = p.x - o.x; b[q + 5] = tall; b[q + 7] = h - s0.x * 0.0; b[q + 8] = -sin(a) * sz; b[q + 10] = cos(a) * sz; b[q + 11] = p.y - o.y
		b[q + 12] = lerpf(g, c.r, 0.85) * tone * 0.98; b[q + 13] = lerpf(g, c.g, 0.85) * tone * 0.95; b[q + 14] = lerpf(g, c.b, 0.85) * tone * 0.55; b[q + 15] = 1.0
	b.resize(m * 16); lock.lock(); done.append([k, b]); lock.unlock()

func _place(d: Array) -> void:
	WorkerThreadPool.wait_for_task_completion(making[d[0]]); making.erase(d[0])
	if d[1].is_empty(): cells[d[0]] = null; return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = blades; mm.instance_count = d[1].size() / 16; mm.buffer = d[1]
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = Vector3(d[0].x * CELL, 0, d[0].y * CELL); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = Look.mat("blade", {"lawn": true}, "lawn"); n.material_override.set_shader_parameter("reach", REACH[Look.quality]); add_child(n); cells[d[0]] = n

func _exit_tree() -> void:
	Look.on_change.erase(_again)
	for k in making: WorkerThreadPool.wait_for_task_completion(making[k])
	making.clear()
