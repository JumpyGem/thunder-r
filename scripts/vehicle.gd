class_name Vehicle
extends CharacterBody3D
## Every car, bike, tank and aircraft. The driver's machine simulates it; everyone else interpolates.

var vid := ""
var model := ""
var spec := {}
var kind := "car"
var driven := false        # simulated on this machine
var riders := {}           # seat -> person id
var t_pos := Vector3.ZERO
var t_rot := Quaternion.IDENTITY
var speed := 0.0
var steer := 0.0
var throttle := 0.0
var vy := 0.0
var parts := {}
var gun_up := 0.0
var left_m := -1
var turret_yaw := 0.0
var up := Vector3.UP
var offroad := false
var on_ground := true
var moving := 0.0
var ai := false
var radio: AudioStreamPlayer3D
var engine: AudioStreamPlayer3D
var box: Gearbox          # cars and bikes
var pedal := 0.0
var lamp: SpotLight3D
var crash := 0.0
static var assist := true # gentle help staying on the road
static var loose := true  # powerful cars step out when floored in a bend
var slide := 0.0           # sideways speed, to the right, m/s
var skid := 0.0            # 0 gripping, 1 rear tyres sliding
var wspin := 0.0           # 0 rolling, 1 rear tyres spinning on the spot
var yr := 0.0              # turning speed while sliding
var slip := 0.0            # what others see: how much the tyres are smoking
var pulled := 0.0
var front := 0.0           # which way the front wheels point, left is positive
var drift := 0.0           # points for the slide going on now
var tyre: Array = []       # smoke from the rear wheels
var squeal: AudioStreamPlayer3D
var mark: Array = [null, null]
var guide := 0.0
var cool := 0.0
static var meshes := {}
static var shapes := {}
var hub := {}              # wheel name -> resting place
var feet: Array = []       # where it stands: front left, front right, rear left, rear right (x, z)
var foot := 0.0            # height of its lowest point
var rest_t := 0.0
var rest_y := NAN
var rest_up := Vector3.UP
var air := {}              # aeroplanes: velocity, power, flaps, gear and so on (see Flight)
var gear_shown := true
var spin := 0.0              # how fast a broken helicopter is turning, rad/s
var tv := Vector3.ZERO       # speed as seen from the snapshots, for machines somebody else moves
var tv_w := 0.0            # and how fast it is turning
var tv_age := 9.0          # seconds since the last snapshot
var hurt_t := 0.0
var lit_up := false
var muck := -1.0             # how much of the countryside is stuck to it
var muck_shown := -1.0
var muck_t := 0.0
var hurt_l := -1             # 0 fine, 1 smoking, 2 burning, 3 wreck
var smoke: CPUParticles3D
var fire: CPUParticles3D
var coat := "Standard"       # the pilot's own colours, and the marks for what they shot down
var tally := 0
var tallies: MeshInstance3D
var glow: OmniLight3D
static var soot: StandardMaterial3D
var stick := Vector2.ZERO    # what the pilot is doing with the stick, for the cockpit

func dress(c: String, f: int) -> void:
	coat = c
	var k := key(model, f) + ("" if c == "Standard" else "|" + c)
	if not meshes.has(k): meshes[k] = _build(model, f, c)
	for nm in meshes[k]:
		if not parts.has(nm) or not parts[nm] is MeshInstance3D: continue
		parts[nm].mesh = meshes[k][nm][0]
		if meshes[k][nm].size() > 2 and lighter.has(nm): for i in 3: if lighter[nm][i] != null: lighter[nm][i].mesh = meshes[k][nm][2][i % 2]

## Further away a vehicle is drawn with much simpler pieces, and those also throw the shadow of the detailed one.
var lighter := {}            # piece: [seen at middle distance, seen far off, only a shadow, how far it can be seen at all]
func _light(mi: MeshInstance3D, far: Array, nm: String) -> void:
	var l := []
	for i in 3:
		if i == 2 and nm == "glass": l.append(null); continue
		var c := MeshInstance3D.new(); c.mesh = far[i % 2]; mi.add_child(c); l.append(c)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if nm == "glass" else (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if i == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	l.append(mi.visibility_range_end); lighter[nm] = l; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## How close the detailed pieces start depends on the graphics setting.
static var magnify := 1.0 # looking through a scope brings far things close, so they get their detail back
static func steps(l: float) -> Vector2: return Vector2([12.0, 18.0, 26.0, 45.0][maxi(Look.quality, 0)] + l * (0.5 if l < 6.5 else 1.2), [40.0, 60.0, 85.0, 140.0][maxi(Look.quality, 0)] + l) * magnify
func reach() -> void:
	var r := steps(spec.size.z); var a := r.x; var b := r.y
	for nm in lighter:
		var l: Array = lighter[nm]; parts[nm].visibility_range_end = a
		l[0].visibility_range_begin = a; l[0].visibility_range_end = minf(b, l[3]); l[1].visibility_range_begin = minf(b, l[3]); l[1].visibility_range_end = l[3] + 1.0
		if l[2] != null: l[2].visibility_range_end = a
func _tell(nm: String, what: String, v: float) -> void:
	if not parts.get(nm) is GeometryInstance3D: return
	parts[nm].set_instance_shader_parameter(what, v)
	if lighter.has(nm): for i in 2: lighter[nm][i].set_instance_shader_parameter(what, v)

static func warm(m: String, f: int) -> void:
	var k := key(m, f)
	if meshes.has(k): return
	if asked.has(k): lock.lock(); var e = ready_made.get(k); ready_made.erase(k); lock.unlock(); if e != null: meshes[k] = e; return
	meshes[k] = _build(m, f)

## Civilian machines look the same whoever owns them.
static func key(m: String, f: int) -> String: return "%s_%d" % [m, f if D.VEHICLES[m].has("mil") else 0]

# --- models built in the background, so that a new kind of car does not stall the game
static var lock := Mutex.new()
static var ready_made := {}
static var asked := {}
static var jobs: Array = []
static var coming := {} # realistic cars on their way from the disk, put together one at a time in tidy()
static func prepare(list: Array, f := 0) -> void:
	Kit.material()
	for n in ["paint", "trim", "metal", "light", "glass"]: Carsmith.mat(n)
	for m in list:
		var k := key(m, f)
		if meshes.has(k) or asked.has(k): continue
		if Realcar.has(m): Realcar.prepare(m); coming[k] = [m, f]; continue
		if Realair.has(m): Realair.prepare(m); coming[k] = [m, f]; continue
		asked[k] = true
		jobs.append(WorkerThreadPool.add_task(func(): var b := _build(m, f); lock.lock(); ready_made[k] = b; lock.unlock()))
static func is_ready(m: String, f := 0) -> bool:
	var k := key(m, f)
	if meshes.has(k): return true
	lock.lock(); var y := ready_made.has(k); lock.unlock()
	return y
static func tidy(all := false) -> void:
	while not jobs.is_empty() and (all or WorkerThreadPool.is_task_completed(jobs[0])): WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	if all: coming.clear(); Realcar.finish(); Realair.finish()
	for k in coming.keys():
		var e: Array = coming[k]
		if meshes.has(k): coming.erase(k)
		elif Realcar.is_loaded(e[0]) if Realcar.has(e[0]) else Realair.is_loaded(e[0]): coming.erase(k); warm(e[0], e[1]); break

func setup(v: Dictionary) -> void:
	vid = v.id
	model = v.model
	spec = D.VEHICLES[model]
	kind = spec.kind
	collision_layer = 8
	collision_mask = 1 | 8
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(52)
	set_meta("vehicle", vid)
	var mk := key(v.model, v.fac)
	warm(v.model, v.fac)
	for nm in meshes[mk]:
		var e: Array = meshes[mk][nm]
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.position = e[1]
		mi.visibility_range_end = 6500 if kind == "jet" else (3200 if kind == "heli" else 1500)
		if nm == "barrel": parts.turret.add_child(mi)
		else: add_child(mi)
		if nm.begins_with("k") or nm in ["sw", "tracks"]: mi.visibility_range_end = 260 if nm != "tracks" else 900
		if nm == "flame": mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nm == "glass": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # clear glass throws no shadow worth drawing
		if nm == "art": mi.visibility_range_end = 40; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nm == "sw": mi.basis = Basis(Vector3.RIGHT, -0.4)
		parts[nm] = mi
		if e.size() > 2: _light(mi, e[2], nm)
	add_to_group("light"); reach()
	if spec.has("mil"):
		for s in [-1, 1]:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.7, 0.7)
			q.mesh = qm
			q.material_override = Scenery.decal(v.fac)
			var z: Vector3 = spec.size
			var off := z.x * 0.5
			if kind == "jet": off = 0.86 if not spec.has("cargo") else 1.72
			if kind == "heli": off = z.x * 0.42
			if kind == "tank": off = z.x * 0.5 
			q.position = Vector3(s * (off + 0.02), 1.15 if kind != "jet" else 1.7, 0.6)
			if kind == "heli": var dp: Vector3 = Helismith.S[model].decal; q.position = Vector3(s * (dp.x + 0.03), dp.y, dp.z)
			if model == "Patrol 4x4": qm.size = Vector2(0.30, 0.30); q.position = Vector3(s * 0.913, 0.86, -0.36)
			q.rotation.y = s * PI / 2
			if Realair.has(model) and kind == "jet" and not spec.has("cargo"): q.transform = Transform3D.IDENTITY; q.mesh = Realair.badge(model, s, [parts.get("canopy"), parts.get("hull")])
			add_child(q)
	if not shapes.has(model): shapes[model] = _shapes()
	for e in shapes[model]:
		var cs := CollisionShape3D.new()
		cs.shape = e[0]; cs.position = e[1]
		add_child(cs)
	foot = INF
	for nm in parts:
		if nm.begins_with("w"): hub[nm] = parts[nm].position
		var bb: AABB = parts[nm].mesh.get_aabb()
		foot = minf(foot, parts[nm].position.y + bb.position.y)
	var z: Vector3 = spec.size
	match kind:
		"car": for i in 4: var h: Vector3 = hub["w%d" % i]; feet.append(Vector2(h.x, h.z))
		"bike": var fz: float = hub.w0.z; var rz: float = hub.w2.z; feet = [Vector2(-0.05, fz), Vector2(0.05, fz), Vector2(-0.05, rz), Vector2(0.05, rz)]
		"tank": feet = [Vector2(-z.x * 0.4, -z.z * 0.38), Vector2(z.x * 0.4, -z.z * 0.38), Vector2(-z.x * 0.4, z.z * 0.38), Vector2(z.x * 0.4, z.z * 0.38)]
		"heli": feet = Helismith.S[model].feet.duplicate()
		"jet":
			var n := -z.z * 0.33 if spec.has("cargo") else -3.6
			var m := Vector2(1.4, 0.6) if spec.has("cargo") else Vector2(0.9, 2.0)
			feet = [Vector2(-0.1, n), Vector2(0.1, n), Vector2(-m.x, m.y), m]
	radio = AudioStreamPlayer3D.new()
	radio.max_distance = 45; radio.unit_size = 5
	add_child(radio)
	engine = AudioStreamPlayer3D.new()
	engine.stream = Sfx.engine(kind)
	if kind in ["car", "bike"]: box = Gearbox.new(spec)
	engine.bus = "Engines"; radio.bus = "Sirens"
	engine.max_distance = 260 if kind in ["jet", "heli"] else 110
	engine.unit_size = 14 if kind in ["jet", "heli", "tank"] else 6
	add_child(engine)
	lamp = SpotLight3D.new()
	lamp.spot_range = 95; lamp.spot_angle = 32; lamp.light_energy = 34; lamp.light_color = Color("fff2d0"); lamp.spot_attenuation = 0.6; lamp.light_specular = 0.0
	lamp.position = Vector3(0, 2.4, -spec.size.z / 2 - 0.3); lamp.rotation.x = -0.16; lamp.visible = false
	add_child(lamp)
	global_position = v.pos
	t_pos = v.pos
	rotation.y = v.yaw
	t_rot = quaternion

## Hitboxes that follow each machine's outline instead of one big box.
func _shapes() -> Array:
	var out := []
	var z: Vector3 = spec.size
	if Carsmith.S.has(model):
		for p in Carsmith.hulls(model):
			var s := ConvexPolygonShape3D.new(); s.points = p; out.append([s, Vector3.ZERO])
		return out
	var L := z.z
	var add := func(x: float, y0: float, y1: float, l: float, at: float, cx := 0.0):
		var s := BoxShape3D.new(); s.size = Vector3(x, y1 - y0, l); out.append([s, Vector3(cx, (y0 + y1) / 2, at)])
	if Milsmith.S.has(model) and Milsmith.S[model].has("box"):
		for b in Milsmith.S[model].box: add.call(b[0], b[1], b[2], b[3], b[4])
		return out
	match kind:
		"car":
			var hood := 1.16
			add.call(z.x, 0.4, hood, L, 0.0)
			if spec.has("truck"): add.call(z.x - 0.1, hood, z.y, L * 0.24, -L * 0.2); add.call(z.x, hood, z.y, L * 0.56, L * 0.2)
			elif spec.has("van"): add.call(z.x - 0.1, hood, z.y, L * 0.2, -L * 0.2); add.call(z.x, hood, z.y, L * 0.62, L * 0.16)
			else: add.call(z.x - 0.12, hood, z.y, L * 0.5, L * 0.08)
		"bike": add.call(0.34, 0.3, 1.05, L * 0.95, 0.0)
		"tank": add.call(z.x, 0.35, 1.3, L * 0.92, 0.0); add.call(z.x * 0.62, 1.3, 2.05, L * 0.4, 0.2)
		"heli": for b in Helismith.S[model].box: add.call(b[0], b[1], b[2], b[3], b[4])
		"jet":
			if spec.has("cargo"): add.call(3.2, 0.85, 4.1, L * 0.68, -L * 0.11); add.call(2.4, 1.9, 4.1, L * 0.24, L * 0.35); add.call(z.x, 3.85, 4.15, 2.6, -0.5); add.call(0.3, 4.1, 6.6, 2.2, L * 0.46)
			else: add.call(1.5, 1.25, 2.4, L * 0.86, 0.0); add.call(z.x, 1.68, 1.84, 2.4, 2.0); add.call(1.7, 2.0, 3.6, 1.5, 4.3)
	return out

static func _wheel(r: float, w: float) -> ArrayMesh:
	var k := Kit.new()
	k.cyl(Vector3.ZERO, r, w, Color("1d1e20"), Vector3.RIGHT, 12); k.cyl(Vector3.ZERO, r * 0.55, w + 0.02, Color("9aa0a4"), Vector3.RIGHT, 8)
	return k.mesh()

static func _build(model: String, f: int, coat := "Standard") -> Dictionary:
	var s: Dictionary = D.VEHICLES[model]
	var z: Vector3 = s.size
	var col: Color = s.get("col", D.FACTIONS[f].camo)
	var c2: Color = D.FACTIONS[f].camo2
	var dark := Color("1f2326")
	var gl := Color("33454f")
	var k := Kit.new()
	var cn := Kit.new() # windows the pilot must see through
	var out := {}
	if s.has("trim"): c2 = s.trim
	if coat != "Standard": col = Color(Honours.PAINT[coat][0]); c2 = Color(Honours.PAINT[coat][1])
	if Helismith.S.has(model): out = Helismith.build(model, col, c2); Realair.build(model, out, col, c2, coat != "Standard"); return out
	if Milsmith.S.has(model):
		out = Milsmith.build(model, col, c2, coat != "Standard")
		if Realair.has(model): Realair.build(model, out, col, c2, coat != "Standard")
		if Realcar.has(model): # new bodywork, wheels and cab; blue lights that flash stay as they were
			for q in out.keys(): if not String(q).begins_with("bar_"): out.erase(q)
			out.merge(Realcar.build(model, col, c2), true)
		return out
	if Realcar.has(model): out = Realcar.build(model, col)
	elif Carsmith.S.has(model): out = Carsmith.build(model, col)
	if Carsmith.S.has(model):
		if s.has("police"): # blue chequers and a light bar
			for sx in [-1, 1]:
				for i in 24: k.box(Vector3(sx * 0.928, 0.70 + (0.07 if i % 2 else 0.0), -0.95 + i * 0.084), Vector3(0.012, 0.07, 0.084), Color("1f4fa8"), false)
			k.box(Vector3(0, 1.53, 0.2), Vector3(1.15, 0.09, 0.3), dark, false)
			var lr := Kit.new(); lr.box(Vector3.ZERO, Vector3(0.5, 0.12, 0.26), Color("ff3a2c80"), false)
			var lb := Kit.new(); lb.box(Vector3.ZERO, Vector3(0.5, 0.12, 0.26), Color("2f7dff80"), false)
			out["bar_r"] = [lr.mesh(), Vector3(-0.3, 1.63, 0.2)]; out["bar_b"] = [lb.mesh(), Vector3(0.3, 1.63, 0.2)]
			out["livery"] = [k.mesh(), Vector3.ZERO]
		return out
	if cn.V.size() > 0: out["canopy"] = [cn.mesh(), Vector3.ZERO]
	out["hull"] = [k.mesh(), Vector3.ZERO]
	return out

func eye(seat: int) -> Vector3:
	var z: Vector3 = spec.size
	if Realcar.has(model): return Realcar.eye(model, seat)
	if Carsmith.S.has(model):
		var c := Carsmith.style(model)
		return Vector3(-0.36 if seat % 2 == 0 else 0.36, c.cab[4] - (0.19 if c.has("rear") and not c.has("lift") else 0.13), (c.seat if seat < 2 else c.rear) + 0.02)
	if Milsmith.S.has(model) and Milsmith.S[model].has("seats"): return Milsmith.S[model].seats[mini(seat, Milsmith.S[model].seats.size() - 1)] + Vector3(0, 1.27, -0.08)
	match kind:
		"car": return Vector3((-0.22 if seat % 2 == 0 else 0.22) * z.x, minf(z.y - 0.2, 2.1), (-z.z * 0.2 if spec.has("van") or spec.has("truck") else z.z * 0.06) + (0.0 if seat < 2 else 0.8))
		"bike": return Vector3(0, 1.6, 0.15 + seat * 0.5)
		"tank": # commander and loader stand in the turret hatches and turn with it
			var u: float = Milsmith.S[model].k
			var o := Vector3([0.48, -0.48][seat % 2] * u, 1.35 * u + 0.95 * u + 0.47, 0.35 * u)
			return o.rotated(Vector3.UP, parts.turret.rotation.y) if parts.has("turret") else o
		"heli": return Helismith.eye(model, seat)
	if spec.has("cargo"): return Vector3(-0.55 if seat % 2 == 0 else 0.55, 3.3, [-7.2, -5.9, -4.9][mini(seat / 2, 2)])
	return Jetsmith.EYE if seat == 0 else Jetsmith.BACK

func seat_pos(seat: int) -> Vector3: return eye(seat) - Vector3(0, 1.27, -0.08)

## Height of the solid surface under p: road, floor or earth. NAN when nothing has been loaded there yet.
func _under(p: Vector3, above := 0.9) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, above, 0), p - Vector3(0, 3.5, 0), 1))
	return h.position.y if h else NAN

## Where the machine should stand with its feet on the surface: [height of its origin, up direction, the four contact heights].
func stance(p: Vector3, yw: float) -> Array:
	var fwd := Vector3(-sin(yw), 0, -cos(yw))
	var rt := Vector3(cos(yw), 0, -sin(yw))
	var h := PackedFloat32Array()
	for f in feet:
		var at = p + rt * f.x - fwd * f.y
		var y := _under(at)
		if is_nan(y): y = W.height(Vector2(at.x, at.z))
		h.append(y)
	var a := (h[0] + h[1]) / 2; var b := (h[2] + h[3]) / 2
	var zf: float = feet[0].y; var zr: float = feet[2].y
	var tr: float = (feet[1].x - feet[0].x + feet[3].x - feet[2].x) / 2
	var n := Vector3.UP
	if tr > 0.3: n = (rt * tr + Vector3(0, (h[1] + h[3] - h[0] - h[2]) / 2, 0)).cross(fwd * (zr - zf) + Vector3(0, a - b, 0)).normalized()
	else: n = (rt).cross(fwd * (zr - zf) + Vector3(0, a - b, 0)).normalized()
	if n.y < 0.0: n = -n
	return [b + (a - b) * zr / (zr - zf) - foot, n, h]

## Springs: each wheel moves up or down until its tyre meets the surface.
func _wheels(h: PackedFloat32Array, dt: float) -> void:
	if hub.is_empty(): return
	var inv := global_transform.affine_inverse()
	for i in 4:
		var nm := "w%d" % i
		if not hub.has(nm): continue
		var o: Vector3 = hub[nm]
		var c := global_transform * Vector3(o.x, 0, o.z)
		var y := o.y - 0.06
		if h.size() > 0: y = o.y + clampf((inv * Vector3(c.x, h[i], c.z)).y, -0.16, 0.13)
		parts[nm].position.y = lerpf(parts[nm].position.y, y, minf(1, dt * 40))
		if i > 1 and parts.has("w%d" % (i + 2)): parts["w%d" % (i + 2)].position.y = parts[nm].position.y

func ground(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.5, 0), p - Vector3(0, 4, 0), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position.y if h else W.height(Vector2(p.x, p.z))

## inp: throttle, steer, up, brake, mx, my
func drive(inp: Dictionary, dt: float, fuel: float) -> float:
	var fail: String = G.s.vehicles.get(vid, {}).get("fail", "")
	if fail == "engine": fuel = 0.0
	var top: float = spec.top
	var acc: float = spec.acc
	var th: float = inp.throttle if fuel > 0 else 0.0
	var before := global_position
	var smp := W.sample(Vector2(global_position.x, global_position.z))
	offroad = smp.y > 0.5 and smp.w < 0
	match kind:
		"car", "bike", "tank":
			var lim := top
			if offroad: lim *= 0.72 if spec.has("offroad") else (0.55 if top < 60 else 0.32)
			if smp.x < -0.8: lim = 2.0
			if smp.z == 2 and smp.y < 0.5 and not spec.has("offroad"): lim *= 0.6
			var tgt := th * (lim if th > 0 else lim * 0.3)
			var rate := acc if signf(th) == signf(speed) or absf(speed) < 1 else acc * 2.6
			var tyres := kind == "car"
			var burn: bool = tyres and inp.brake and th > 0.5 and absf(speed) < 4.0
			if burn: tgt = 0.0; rate = 12.0
			elif inp.brake: tgt = 0; rate = acc * 3.5 if not tyres else (3.0 if skid > 0.5 and absf(slide) > 2.0 else 10.0)
			elif th == 0: rate = 2.2
			if absf(speed) > lim: rate = maxf(rate, 9)
			if th > 0 and speed > 0: rate *= clampf(1.15 - speed / top, 0.12, 1.0)
			if tyres: rate *= _traction(inp, th, burn, dt)
			pedal = absf(th) if th * speed >= -0.5 else 0.0
			if box and box.cut > 0.0 and th > 0: rate *= 0.35 # a short breath as it changes gear
			speed = move_toward(speed, tgt, rate * dt)
			# ease into a turn, straighten up quickly
			steer = move_toward(steer, inp.steer, dt * (2.6 if absf(inp.steer) > absf(steer) and inp.steer * steer >= 0 else 6.0))
			var turn: float
			if kind == "tank": turn = steer * 0.75
			else: turn = steer * clampf(speed / 7.0, -1, 1) * clampf(16.0 / maxf(absf(speed), 9.0), 0.16, 1.25)
			var hy := _yaw()
			var aid := 0.0
			if assist and kind != "tank" and skid < 0.1 and absf(inp.steer) < 0.05 and speed > 4.0: # follow the bend when no key is held
				var fd := Vector2(-sin(hy), -cos(hy))
				var here := W.road_at(Vector2(global_position.x, global_position.z), fd)
				var on := W.road_at(Vector2(global_position.x, global_position.z) + fd * speed * 0.32, fd)
				if not here.is_empty() and not on.is_empty():
					var rd: Vector2 = on.dir * signf(on.dir.dot(fd))
					var off: float = here.off * signf(here.dir.dot(fd)) # to the left is positive
					var lane: float = clampf(off, -here.hw + 2.0, here.hw - 2.0)
					var da := fd.angle_to(rd)
					if absf(da) < 0.6: aid = clampf(-(da * 2.4 + (off - lane) * 0.12), -0.9, 0.9)
			guide = move_toward(guide, aid, dt * 3.0)
			if absf(inp.steer) > 0.05: guide = 0.0
			var yaw := hy + (turn + guide) * dt
			if tyres and on_ground and (skid > 0.02 or absf(slide) > 0.3 or burn): yaw = hy + _slide(turn, th, burn, inp.brake, dt) * dt
			else: slide = 0.0; yr = turn; drift = 0.0; front = steer * 0.42; pulled = turn * absf(speed)
			var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
			var sn := stance(global_position, yaw)
			var n: Vector3 = sn[1]
			var gy: float = sn[0]
			on_ground = global_position.y < gy + 0.35
			up = up.lerp(n if on_ground else Vector3.UP, minf(1, dt * 9)).normalized()
			var fv := Vector3(fwd.x, -(up.x * fwd.x + up.z * fwd.z) / maxf(up.y, 0.2), fwd.z).normalized() # tilts with the ground but keeps its heading, so a side slope cannot turn it
			if on_ground: speed -= fv.y * 9.8 * dt * 0.55
			basis = Basis(fv.cross(up).normalized(), up, -fv).orthonormalized()
			if kind == "bike": rotate_object_local(Vector3.FORWARD, -steer * clampf(speed / 40.0, 0, 0.5))
			if on_ground: vy = 0.0
			else: vy -= 12.0 * dt
			velocity = fv * speed + basis.x * slide + Vector3(0, vy, 0)
			if on_ground: velocity.y += clampf((gy - global_position.y) * 9.0, -7, 9)
			var want := Vector2(velocity.x, velocity.z).length()
			motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
			move_and_slide()
			var got := Vector2(get_real_velocity().x, get_real_velocity().z).length()
			if want > 5 and got < want * 0.6:
				crash = maxf(crash, (want - got) * 5.0 if want > 9 else 0.0)
				speed *= 0.35; slide *= 0.3; drift = 0.0
			sn = stance(global_position, yaw)
			gy = sn[0]
			if global_position.y < gy + 0.35: # planted: follow the surface closely and let the springs do the rest
				global_position.y = gy if global_position.y < gy - 0.8 else lerpf(global_position.y, gy, minf(1, dt * 24))
				_wheels(sn[2], dt)
			else: _wheels(PackedFloat32Array(), dt)
			var locked: bool = tyres and inp.brake and not burn and absf(speed) > 2.0
			var point := front if tyres and skid > 0.12 else steer * 0.42 # in a slide you can see the front wheels steer into it
			for i in 4:
				if not parts.has("w%d" % i): continue
				var roll := speed if i < 2 else (0.0 if locked else speed + wspin * 26.0)
				parts["w%d" % i].rotation = Vector3(parts["w%d" % i].rotation.x - roll * dt / 0.35, point if i < 2 else 0.0, 0)
		"heli" when inp.has("chop") and fail == "" and fuel > 0: Chopper.fly(self, inp.chop, dt)
		"heli" when inp.has("cyc") and fail == "" and fuel > 0: _tilt(inp, dt)
		"heli":
			throttle = move_toward(throttle, 1.0 if fuel > 0 else 0.0, dt * 0.35)
			var gy := ground(global_position) - foot
			on_ground = global_position.y < gy + 0.15
			var lift: float = inp.up * 9.0 if throttle > 0.9 else (-3.0 if not on_ground else 0.0)
			var high := global_position.y - gy
			var broken := not on_ground and (fail != "" or fuel <= 0)
			if on_ground and (fail != "" or fuel <= 0): lift = minf(lift, 0.0) # it is not going up again
			if broken: lift = -4.4 if inp.up > 0 else -13.0 # the rotor keeps turning on the way down: holding Space cushions the fall
			elif lift < 0: lift = maxf(lift, -1.6 - high * 0.55) # settles gently
			vy = move_toward(vy, lift, dt * (6.0 if broken else 9.0))
			spin = move_toward(spin, 5.2 if fail == "tail" and not on_ground else 0.0, dt * (1.3 if fail == "tail" and not on_ground else 5.0))
			steer = move_toward(steer, inp.steer, dt * 3)
			var yaw := _yaw() + (steer * 1.1 + spin) * dt
			if fail == "tail" and not on_ground: th *= 0.3
			var hold := 0.0 if on_ground else 1.0
			speed = move_toward(speed, th * top * hold * (1.0 if th > 0 else 0.35), acc * dt * (1.0 if hold > 0 else 3.0))
			var pit := -speed / top * 0.32 + sin(Time.get_ticks_msec() * 0.0021) * spin * 0.05
			basis = Basis.from_euler(Vector3(lerp_angle(basis.get_euler().x, pit, dt * 3), yaw, lerp_angle(basis.get_euler().z, steer * 0.3 * clampf(speed / 20, 0, 1) + sin(Time.get_ticks_msec() * 0.0017) * spin * 0.07, dt * 3)))
			var go := Vector3(-sin(yaw), 0, -cos(yaw)) * speed
			if spin > 1.0: go = Vector3(velocity.x, 0, velocity.z) * exp(-dt * 0.3) + go * dt # it drifts on while the body whirls round
			velocity = go + Vector3(0, vy, 0)
			if on_ground and vy <= 0:
				if vy < -8.5: crash = Falls.SMASH * 2
				elif vy < -3.2: crash = maxf(crash, (-vy - 3.0) * 60.0)
				velocity.y = maxf(0, (gy - global_position.y) * 8); vy = 0
			motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
			var going := velocity
			move_and_slide()
			for ci in get_slide_collision_count(): # how hard it went into something, not how fast it skimmed past
				var into := -going.dot(get_slide_collision(ci).get_normal())
				if into > 15.0: crash = Falls.SMASH * 2
				elif into > 5.0 and not on_ground: crash = maxf(crash, into * 24.0); speed *= 0.4
			if global_position.y < gy: global_position.y = gy
		"jet": _fly(inp, dt, th, fuel)
	t_pos = global_position
	t_rot = quaternion
	return global_position.distance_to(before)

## Mouse helicopter. The stick tips the body and the tilt is what moves it, so it has weight: it leans to gather speed and has to lean back to stop.
## cyc: x to the right, y nose up. throttle: W cruise, S slow down. steer: pedals. up: straight up and down.
var tipping := Vector3.ZERO # how fast it is tipping over right now
func _tilt(inp: Dictionary, dt: float) -> void:
	var R: Array = FlyHelp.ROTOR.get(model, FlyHelp.ROTOR["Utility helicopter"])
	throttle = move_toward(throttle, 1.0, dt * 0.35)
	spin = move_toward(spin, 0.0, dt * 5.0)
	var gy := ground(global_position) - foot
	var high := global_position.y - gy
	on_ground = high < 0.15
	var y := _yaw()
	var glide := Vector3(velocity.x, 0, velocity.z)
	var f := Vector3(-sin(y), 0, -cos(y)); var r := Vector3(cos(y), 0, -sin(y))
	speed = glide.dot(f); var side := glide.dot(r)
	var c: Vector2 = inp.cyc
	stick = Vector2(c.x, c.y)
	var up: float = inp.up
	var hands: bool = absf(c.x) > 0.01 or absf(c.y) > 0.01 # is the pilot holding the stick over?
	var top: float = spec.top
	var full: float = R[0] * tan(FlyHelp.NOSE)
	var fast := smoothstep(7.0, 24.0, absf(speed))
	# the attitude wanted: (nose up, bank to the right)
	var want := Vector2(c.y * FlyHelp.NOSE, c.x * FlyHelp.BANK)
	if inp.throttle > 0.05 and c.y < 0.35: want.x = minf(want.x, -atan(full / R[0] * pow(clampf(speed / top, 0.0, 1.0), 1.5)) - clampf((top * 0.9 - speed) * 0.02, -0.1, 0.2)) # W: hold cruising speed
	elif inp.throttle < -0.05: want.x = maxf(want.x, clampf((speed + top * 0.18) * 0.03, -0.1, 0.4))
	elif not hands: want.x = clampf(speed * 0.045, -0.34, 0.34) # hands off: leans back until it hovers
	if absf(c.x) < 0.01: want.y = clampf(-side * 0.06, -0.3, 0.3)
	var g := FlyHelp.guard(self, up < -0.05)
	if speed > g.most: want.x = maxf(want.x, 0.32)
	if on_ground or high < 1.0: want = Vector2.ZERO
	var at := basis.get_euler(); var now := Vector2(at.x, -at.z)
	var tip := Vector2(tipping.x, tipping.z)
	tip = tip.lerp((want - now) * R[1], 1.0 - exp(-dt * R[2]))
	tipping = Vector3(tip.x, 0, tip.y)
	now += tip * dt
	# turning: banked over at speed, on the pedals when slow
	var swing: float = -now.y / FlyHelp.BANK * R[3] * fast * signf(speed + 0.01)
	var pedal: float = inp.steer * lerpf(1.5, 0.5, fast)
	steer = move_toward(steer, 0.0 if on_ground else pedal, dt * 4.0)
	y += (swing + steer) * dt
	glide = glide.rotated(Vector3.UP, (swing + steer * 0.4) * dt)
	f = Vector3(-sin(y), 0, -cos(y)); r = Vector3(cos(y), 0, -sin(y))
	speed = glide.dot(f); side = glide.dot(r)
	if on_ground: speed = move_toward(speed, 0.0, dt * 14.0); side = move_toward(side, 0.0, dt * 14.0)
	else:
		var drag := full * pow(absf(speed) / (top if speed > 0 else top * 0.25), 1.5)
		speed += (-R[0] * tan(now.x) - signf(speed) * drag) * dt
		side += R[0] * tan(now.y) * (1.0 - fast) * dt
		side *= exp(-dt * lerpf(0.35, 1.5, fast))
	glide = f * speed + r * side
	if glide.dot(g.dir) > g.most: glide -= g.dir * minf(glide.dot(g.dir) - g.most, dt * 22.0) # the last bit of help before a wall
	# up and down: Space and Ctrl, and wherever the nose is held
	var lift: float = up * (11.0 if up > 0 else 9.0) + c.y * (5.0 + maxf(speed, 0.0) * 0.2)
	if throttle < 0.9: lift = 0.0 if on_ground else -3.0
	else: lift = maxf(lift, g.up)
	if on_ground and up <= 0.05: lift = minf(lift, 0.0)
	if lift < 0: lift = maxf(lift, -1.2 - high * 0.5) # settles gently
	vy += (lift - vy) * (1.0 - exp(-dt * R[2] * 0.4))
	basis = Basis.from_euler(Vector3(now.x, y, -now.y))
	velocity = glide + Vector3(0, vy, 0)
	if on_ground and vy <= 0:
		if vy < -3.2: crash = maxf(crash, (-vy - 3.0) * 60.0)
		velocity.y = maxf(0, (gy - global_position.y) * 8); vy = 0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var going := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var into := -going.dot(get_slide_collision(i).get_normal())
		if into > 15.0: crash = Falls.SMASH * 2
		elif into > 5.0 and not on_ground: crash = maxf(crash, into * 24.0)
	if global_position.y < gy: global_position.y = gy

func _fly(inp: Dictionary, dt: float, th: float, fuel: float) -> void:
	var d := Flight.spec(model)
	if air.is_empty(): air = {"v": -basis.z * speed, "w": Vector3.ZERO, "thr": 0.0, "flap": 1, "gear": true, "n": 1.0, "aoa": 0.0, "stalled": false, "landed": 0.0}
	if fuel <= 0: throttle = 0.0
	elif inp.has("thr"): throttle = move_toward(throttle, inp.thr, dt * 0.9)
	else: throttle = clampf(throttle + th * dt * 0.5, 0, 1)
	air.thr = move_toward(air.thr, throttle, dt / d.spool)
	var stick := Vector2(clampf(inp.mx, -1, 1), clampf(inp.my, -1, 1))
	self.stick = stick; air.gyro = inp.get("gyro", 3)
	var wnd := Flight.wind(G.s.day, G.s.hour, G.s.weather)
	var sn := stance(global_position, _yaw())
	var gy: float = sn[0]
	on_ground = global_position.y < gy + (0.12 if air.v.y > 0.4 else 0.3)
	var v0: Vector3 = air.v
	if on_ground:
		var e := basis.get_euler()
		var fwd := Vector3(-sin(e.y), 0, -cos(e.y))
		var rt := Vector3(cos(e.y), 0, -sin(e.y))
		var along: float = air.v.dot(fwd)
		# nose wheel: tight when slow, gentle at speed
		var lock := deg_to_rad(58.0) / (1.0 + absf(along) * absf(along) / 260.0)
		steer = move_toward(steer, inp.steer, dt * 2.5)
		var yaw: float = e.y + clampf(along * tan(steer * lock) / d.base, -0.7, 0.7) * dt
		var vr := Flight.rotate_speed(d)
		var pit := e.x
		if along > vr * 0.82 and stick.y > 0.05: pit = move_toward(pit, d.tail * stick.y, dt * d.pitch * 0.4)
		else: pit = move_toward(pit, 0.0, dt * 0.25)
		basis = Basis.from_euler(Vector3(clampf(pit, 0, d.tail), yaw, move_toward(e.z, 0, dt * 1.5)))
		var keep := basis
		air.w = Vector3.ZERO
		Flight.step(d, air, basis, Vector2.ZERO, 0.0, inp.brake, wnd, global_position.y, dt)
		basis = keep; air.w = Vector3.ZERO; air.stalled = false; air.v0 = air.v
		fwd = Vector3(-sin(yaw), 0, -cos(yaw)); rt = Vector3(cos(yaw), 0, -sin(yaw))
		along = air.v.dot(fwd)
		var drag: float = 0.35 + (d.brake if inp.brake else 0.0) + (6.0 if not air.gear else 0.0)
		var smp := W.sample(Vector2(global_position.x, global_position.z))
		if smp.y > 0.5 and smp.w < 0: drag += clampf(absf(along) * 0.12, 0, 5) # soft grass
		along = move_toward(along, 0.0, drag * dt)
		if throttle < 0.02 and inp.brake and absf(along) < 0.4: along = 0.0
		if th < 0 and throttle <= 0.0 and absf(along) < 2.5: along = move_toward(along, -2.0, 1.5 * dt) # pushed back by the ground crew
		var side: float = air.v.dot(rt) * exp(-dt * 6.0)
		var vy2: float = air.v.y
		if v0.y < -d.sink or not air.gear and v0.y < -1.0 or basis.y.y < 0.85: crash = maxf(crash, 60.0 + maxf(0.0, -v0.y - d.sink) * 130.0 + (250.0 if basis.y.y < 0.85 else 0.0))
		air.v = fwd * along + rt * side + Vector3(0, maxf(vy2, 0.0), 0)
	else:
		steer = 0.0
		basis = Flight.step(d, air, basis, stick, -inp.steer, inp.brake, wnd, global_position.y, dt)
	velocity = air.v
	if on_ground and air.v.y <= 0.0: velocity.y = clampf((gy - global_position.y) * 10.0, -4, 6) # wheels follow the surface
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var want := velocity.length()
	move_and_slide()
	var got := get_real_velocity().length()
	if want > 12 and got < want * 0.6: crash = maxf(crash, Falls.SMASH * 2 if want > 38 else want * 10); air.v *= 0.25
	elif on_ground and got < want * 0.6: air.v *= maxf(got / maxf(want, 0.01), 0.1) # nose against something
	gy = stance(global_position, _yaw())[0]
	if global_position.y < gy: 
		if air.v.y < -d.sink and not on_ground: crash = maxf(crash, Falls.SMASH * 2 if -air.v.y > d.sink + 7.0 else 60.0 + (-air.v.y - d.sink) * 130.0)
		if not on_ground and (-basis.z.y < -0.3 or basis.y.y < 0.3): crash = maxf(crash, Falls.SMASH * 2)
		global_position.y = gy
	speed = air.v.dot(-basis.z)
	up = basis.y

func toggle_gear() -> String:
	if air.is_empty() or on_ground: return ""
	air.gear = not air.gear
	return "Gear down" if air.gear else "Gear up"
func next_flap() -> String:
	if air.is_empty(): return ""
	air.flap = (air.flap + 1) % 3
	return ["Flaps up", "Flaps for take-off", "Flaps for landing"][air.flap]

func _yaw() -> float: return atan2(basis.z.x, basis.z.z)

## Driving over earth throws up mud, more of it in the wet; rain on the road and a visit to a workshop wash it off. Everyone works it out for themselves from how the car moves.
func _muck(dt: float) -> void:
	muck_t += dt
	if muck_t < 0.5 or kind not in ["car", "bike", "tank"]: return
	var t := muck_t; muck_t = 0.0; var sp := absf(speed) if driven else moving
	if muck < 0.0: muck = 0.10 + 0.30 * float(absi(hash(vid + "muck")) % 100) / 100.0 + (0.18 if spec.has("mil") else 0.0) # no two have had the same week
	if sp > 1.5:
		var smp := W.sample(Vector2(global_position.x, global_position.z)); var wet_: bool = G.s.weather in [2, 3]
		if smp.y > 0.5 and smp.w < 0: muck += minf(sp, 22.0) * t * (0.0011 if wet_ else 0.0005)
		elif wet_: muck -= t * 0.004
	elif G.s.weather in [2, 3]: muck -= t * 0.001
	elif muck > 0.02 and Engine.get_process_frames() % 4 == 0 and not W.nearest_point(["service"], global_position, 14).is_empty(): muck -= t * 0.4
	muck = clampf(muck, 0.0, 1.0)
	if absf(muck - muck_shown) < 0.02: return
	muck_shown = muck
	for k in parts: _tell(k, "muck", muck * (0.35 if k in ["turret", "barrel"] else 1.0))

## Bodywork folds and glass cracks as the shared condition drops.
var dented := 0.0
func _dents(h: float) -> void:
	if not Realcar.has(model) or absf(h - dented) < 0.02: return
	dented = h
	for k in ["hull", "glass"]: _tell(k, "hurt", smoothstep(0.08, 1.0, h))
	if parts.has("art"): parts.art.visible = h < 0.3 # a hard crash kills the screens, which would otherwise float off the bent dashboard

## Smoke, fire and soot, worked out from the shared condition so every player sees the same.
func _injuries(dt: float) -> void:
	hurt_t -= dt
	if hurt_t > 0: return
	hurt_t = 0.25
	var v: Dictionary = G.s.vehicles.get(vid, {}) if G.s.has("vehicles") else {}
	if v.is_empty(): return
	var part: float = v.hp / float(spec.hp)
	_dents(clampf(1.0 - part, 0.0, 1.0))
	var l := 3 if v.hp <= 0 else (2 if v.has("fail") or part < 0.15 else (1 if part < 0.4 else 0))
	if l == hurt_l: return
	if hurt_l < 0 and l == 0: hurt_l = 0; return
	hurt_l = l
	if smoke == null:
		smoke = _puffs(60, 5.0, Color(0.05, 0.047, 0.045, 0.75), Color(0.22, 0.21, 0.20, 0.0), 1.0); fire = _puffs(34, 0.9, Color(0.05, 0.04, 0.035, 0.9), Color(0.05, 0.045, 0.04, 0.0), 0.55, 1.0)
		glow = OmniLight3D.new(); glow.light_color = Color("ff9a40"); glow.omni_range = 14; glow.light_energy = 3.0; glow.position.y = 2.0; add_child(glow)
	smoke.emitting = l > 0; fire.emitting = l > 1; glow.visible = l > 1
	smoke.amount = 22 if l == 1 else 60
	if soot == null:
		soot = StandardMaterial3D.new(); soot.albedo_color = Color(0.03, 0.028, 0.026, 0.88); soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; soot.roughness = 1.0
	for c in get_children(): if c is MeshInstance3D: c.material_overlay = soot if l == 3 else null
	for nm in lighter: for i in 2: lighter[nm][i].material_overlay = soot if l == 3 else null
	if l == 3: engine.stop(); if box: box.hush()
	if l == 3: speed = 0.0; spin = 0.0

## Soft smoke, steam or fire coming off the vehicle.
func _puffs(n: int, life: float, a: Color, b: Color, sz: float, heat := 0.0) -> CPUParticles3D:
	var mid := a.lerp(b, 0.5); mid.a = a.a * 0.6
	var c := Blast.cloud({"n": n, "life": life, "size": sz, "heat": heat, "v": [1.0, 2.6], "spread": 25.0, "g": Vector3(0.4, 1.6, 0.2), "r": 0.55, "cols": [[0.0, Color(a, 0.0)], [0.12, a], [0.55, mid], [1.0, b]]})
	c.position = Vector3(0, spec.size.y * 0.45, spec.size.z * 0.12); add_child(c); return c

## It has just hit something: sparks and glass at the end that was leading.
func crunch(h: float) -> void:
	if not is_inside_tree() or get_parent() == null: return
	var ahead := -1.0 if speed >= -0.5 else 1.0
	Blast.crunch(get_parent(), to_global(Vector3(0, spec.size.y * 0.3, ahead * spec.size.z * 0.48)), global_basis.z * -ahead, h)

## How well the rear tyres bite. Says how much of the engine's push gets to the road.
func _traction(inp: Dictionary, th: float, burn: bool, dt: float) -> float:
	var pw: float = 1.0 if spec.has("sport") else (0.4 if not spec.has("mil") else 0.15)
	var v := Vector2(speed, slide).length()
	var wet: float = (1.4 if G.s.weather >= 2 else 1.0) * (1.5 if offroad else 1.0)
	var beta := absf(atan2(slide, maxf(absf(speed), 0.5)))
	# spinning on the spot: held on the handbrake, or floored from a standstill in something quick
	var w := 0.0
	if burn: w = 1.0
	elif loose and th > 0.9 and speed > -1.0 and speed < 4.0 * pw * wet and pw > 0.3 and not inp.brake: w = 0.4 # just a chirp as it pulls away
	elif th > 0.5 and skid > 0.4 and v > 3.0: w = 0.55 * pw + 0.2
	wspin = move_toward(wspin, w, dt * (3.5 if w > wspin else 2.2))
	# sliding: handbrake in a bend, or too much power in one
	var k := 0.0; var up_rate := 1.0
	yanked = yanked + dt if inp.brake else maxf(0.0, yanked - dt * 3.0)
	var hard: bool = loose and th > 0.9 and absf(steer) > 0.95 and speed > 12.0 and speed < 48.0 * pw * wet and pw > 0.3
	strain = strain + dt * wet * wet if hard else maxf(0.0, strain - dt * 3.0)
	if inp.brake and v > 6.0 and (absf(steer) > 0.3 or beta > 0.15): k = 1.0; up_rate = 4.0
	elif burn: k = 0.6; up_rate = 4.0
	elif strain > 1.2: k = 0.6; up_rate = 0.8 * pw # only after leaning on it for a good while
	elif beta > 0.09 and v > 4.0 and skid > 0.1: k = clampf(0.3 + beta * 1.6, 0.0, 1.0); up_rate = 2.0
	skid = move_toward(skid, k, dt * (up_rate if k > skid else (0.9 if th > 0.6 and inp.steer * slide <= 0.0 or absf(inp.steer) < 0.05 and th > 0.6 else 2.2))) # power keeps the tail loose a little longer
	return (1.0 - 0.3 * wspin) * (1.0 - 0.5 * skid)

## The tail is out. Each end of the car has tyres that push back against the way they are sliding, up to what the road can hold.
## Those pushes turn the car and bend its path, so it swings, bites and settles with some weight. Returns how fast it turns.
var lean_to := 0.0    # the angle the driver is asking for, which builds up and dies away gently
var strain := 0.0     # seconds of flat out power on full steering
var yanked := 0.0     # seconds on the handbrake
const AXLE := 1.32    # middle of the car to each axle
const SWING := 2.1    # how hard it is to start or stop the car turning round
func _slide(turn: float, th: float, burn: bool, brake: bool, dt: float) -> float:
	var v := Vector2(speed, slide).length()
	if burn or v < 3.5 or speed < 0.5 and absf(slide) < 2.0: # nearly standing still: donuts, or just rolling
		yr = move_toward(yr, steer * 1.9 if burn else turn, dt * (5.5 if burn else 9.0))
		_carry(yr * dt); slide = move_toward(slide, 0.0, (6.0 if burn else 16.0) * dt); front = steer * 0.42; drift = 0.0
		return yr
	if skid < 0.12: # gripping again
		yr = move_toward(yr, turn, dt * 7.0); _carry(yr * dt); slide = move_toward(slide, 0.0, 26.0 * dt); front = steer * 0.42; lean_to = 0.0
		var now := Vector2(speed, slide).length()
		if now > 1.0: speed = sqrt(maxf(v * v - slide * slide, 0.0)) if now < v else speed # tyres that grip turn the slide back into speed
		drift = 0.0
		return yr
	var pw: float = 1.0 if spec.has("sport") else 0.7
	var road := 15.0 * (0.72 if G.s.weather >= 2 else 1.0) * (0.68 if offroad else 1.0)
	var h := dt / 2.0
	var push0 := pulled # sideways push of the last moment, which bends the path
	for n in 2:
		var beta := atan2(slide, maxf(speed, 0.1)) # nose to the left of the way it is going is positive
		var swing := yr - (push0 / maxf(v, 4.0)) # how fast the angle itself is growing
		# the driver's hands: steering into the bend asks for more angle, letting go lets the front wheels follow the road, steering out catches it
		var ask := signf(steer) * pow(absf(steer), 0.7) * ((0.62 if yanked < 0.9 else 1.6) if brake else 0.2 + 0.36 * clampf(th, 0.0, 1.0))
		if ask * beta < 0.0 and absf(beta) > 0.12: ask = 0.0 # steering out of it catches the car before anything else
		lean_to = move_toward(lean_to, ask, h * (1.1 if absf(ask) > absf(lean_to) and ask * lean_to >= 0.0 else (0.5 if th > 0.6 and steer * beta >= -0.05 else 1.5)) * (1.8 if brake else 1.0)); ask = lean_to
		var trust := 1.0 - smoothstep(0.95, 1.4, absf(beta)) # too far round and nothing the driver does will save it
		var go := -atan2(slide - yr * AXLE, maxf(absf(speed), 1.0)) # where the front wheels are really heading, to the left
		var hands := clampf(go * trust + clampf((ask - beta) * 1.0 - swing * 0.3, -0.6, 0.6), -0.68, 0.68)
		front = move_toward(front, hands, h * 7.0)
		# tyres
		var fs := (slide - yr * AXLE) * cos(front) + speed * sin(front) # sideways speed of the front tyres
		var push := -road * 0.5 * _bite(atan2(fs, absf(speed) + 0.5), 9.0)
		var used: float = 0.93 if brake else clampf(th, 0.0, 1.0) * (0.5 + 0.26 * pw) * clampf(1.0 - (absf(beta) - absf(ask) - 0.05) * 2.2, 0.35, 1.0) # wheels that spin or lock hold less sideways
		var back := -road * 0.52 * sqrt(1.0 - used * used) * _bite(atan2(slide + yr * AXLE, absf(speed) + 0.5), 7.0)
		yr += (back - push * cos(front)) * AXLE / SWING * h
		yr += ((ask - beta) * 7.0 - swing * 4.5) * (0.0 if brake and yanked > 0.9 else trust) * h # the car helps to hold the angle that was asked for
		yr -= yr * 0.35 * h
		speed += push * sin(front) * h
		slide += (push * cos(front) + back) * h; push0 = -(push * cos(front) + back) * cos(beta); pulled = push0
		_carry(yr * h)
	if absf(slide) > 1.5 and v > 6.0 and absf(atan2(slide, absf(speed))) > 0.2: drift += absf(atan2(slide, absf(speed))) * v * dt * 7.0
	return yr

## The body turns under the car's own movement, which keeps going the way it was.
func _carry(a: float) -> void:
	var was := speed
	speed = was * cos(a) - slide * sin(a); slide = slide * cos(a) + was * sin(a)

## How hard a tyre pushes for how far sideways it is slipping: quickly up to its best, then a little less.
static func _bite(slipping: float, sharp: float) -> float: return sin(1.45 * atan(sharp * slipping))

## Smoke, squeal and black marks. Works for cars other people drive as well.
func _tyres(dt: float) -> void:
	if kind != "car" or not hub.has("w2"): return
	if driven: slip = clampf(maxf(wspin * (1.0 if absf(speed) < 12 else 0.6), absf(slide) / 7.0) if on_ground else 0.0, 0.0, 1.0); turret_yaw = slip
	else: slip = turret_yaw if not riders.is_empty() else 0.0
	var on := slip > 0.12
	if on and tyre.is_empty():
		for i in 2:
			var c := _puffs(90, 1.4, Color(0.93, 0.93, 0.94, 0.5), Color(0.9, 0.9, 0.92, 0.0), 0.55)
			c.position = hub["w%d" % (i + 2)] * Vector3(1, 0, 1) + Vector3(0, 0.12, 0.2); c.emitting = false; tyre.append(c)
		squeal = AudioStreamPlayer3D.new(); squeal.stream = Sfx.get_sound("squeal"); squeal.bus = "Engines"; squeal.max_distance = 170; squeal.unit_size = 9; add_child(squeal)
	if tyre.is_empty(): return
	for c in tyre:
		c.emitting = slip > 0.25
	if on and not offroad:
		if not squeal.playing: squeal.play()
		squeal.volume_db = lerpf(-20.0, -3.0, slip); squeal.pitch_scale = 0.85 + slip * 0.25
	elif squeal.playing: squeal.stop()
	for i in 2:
		if not on: mark[i] = null; continue
		var p: Vector3 = global_transform * (hub["w%d" % (i + 2)] * Vector3(1, 0, 1) + Vector3(0, foot + 0.02, 0))
		if mark[i] == null: mark[i] = p; continue
		if p.distance_squared_to(mark[i]) > 0.09:
			if p.distance_squared_to(mark[i]) < 9.0: Skids.lay(self, mark[i], p, up if driven else rest_up, 0.24, slip)
			mark[i] = p

## A parked vehicle rests, and only looks up now and then. Anything that moves it, or anyone getting in, wakes it at once.
var steered := 0.0
var distant := false
var nap := 0.0
var napped := 0.0
var slept_at := Vector3.INF
var slept_rot := Quaternion.IDENTITY
func _rest() -> void:
	if driven or ai or not riders.is_empty() or hurt_l in [1, 2] or moving > 0.02 or tv_age < 0.7 or not rest_t > 0.0: return
	if parts.has("turret") and absf(angle_difference(parts.turret.rotation.y, turret_yaw)) > 0.01 or parts.has("gear") and parts.gear.position.y > 0.001 or global_position.distance_squared_to(t_pos) > 1.5: return
	nap = minf(rest_t, 0.45); slept_at = t_pos; slept_rot = t_rot

func _process(dt: float) -> void:
	if not G.s.has("hour"): return # the host has just left
	if nap > 0.0:
		nap -= dt; napped += dt
		if nap > 0.0 and not driven and not ai and riders.is_empty() and t_pos == slept_at and t_rot == slept_rot: return
		dt = minf(napped, 1.0); nap = 0.0; napped = 0.0
	elif not driven and kind in ["car", "bike", "tank"] and distant: # a car a long way off moves in slightly longer steps
		napped += dt
		if napped < 0.045: return
		dt = napped; napped = 0.0
	_injuries(dt)
	_muck(dt)
	_tyres(dt)
	if not driven:
		var land := kind in ["car", "bike", "tank"]
		var flying := not land and hurt_l < 3 and (ai or not riders.is_empty())
		var sunk := 0.35 if hurt_l == 3 and not land else 0.0 # a wreck settles into the ground
		if flying: rest_y = NAN
		tv_age += dt
		var on := minf(tv_age, 0.25) if tv_age < 0.7 and tv.length() > 0.5 and tv.length() < 350 else 0.0 # carries on between snapshots
		var goal := t_pos + tv * on
		var t_rot := Quaternion(Vector3.UP, tv_w * on) * self.t_rot
		if not is_nan(rest_y) and absf(t_pos.y - rest_y) < 0.75: goal.y = rest_y - sunk # standing on the ground
		var d := global_position.distance_to(goal)
		moving = lerpf(moving, d / maxf(dt, 0.001) * minf(1, dt * 10), 0.1)
		if d > 60: global_position = goal; rest_y = NAN; rest_t = 0.0
		elif d > 0.002:
			global_position = global_position.lerp(goal, minf(1, dt * 10))
			for i in 4: if parts.has("w%d" % i): parts["w%d" % i].rotation.x -= moving * dt / 0.35
		rest_t -= dt
		var fast := moving > 0.3 and d > 0.002
		if not flying and (rest_t <= 0 or (land and fast)):
			var far := global_position.distance_squared_to(get_viewport().get_camera_3d().global_position)
			rest_t = randf_range(0.4, 0.7) if far < 62500 else 0.9; distant = far > 40000.0
			if fast and far > 3600.0 and rest_y == rest_y and (Engine.get_process_frames() + get_index()) % 3 != 0: pass # further off, feeling for the road every third frame is plenty
			elif far < 160000 and (not fast or far < 62500):
				var yw := t_rot.get_euler().y
				var sn := stance(global_position, yw)
				if land or absf(t_pos.y - sn[0]) < 0.75:
					if absf(global_position.y - sn[0]) < 1.2:
						if land or is_nan(rest_y) or not fast: global_position.y = sn[0] - sunk
						rest_y = sn[0]; rest_up = sn[1]
						_wheels(sn[2], 1.0)
					else: rest_y = NAN
				else: rest_y = NAN
		if is_nan(rest_y): quaternion = quaternion.slerp(t_rot, minf(1, dt * 10))
		else:
			var yw := t_rot.get_euler().y
			var fd := Vector3(-sin(yw), 0, -cos(yw))
			var fv := (fd - rest_up * fd.dot(rest_up)).normalized()
			var lie := Basis(fv.cross(rest_up).normalized(), rest_up, -fv).get_rotation_quaternion()
			if hurt_l == 3 and not land: lie = lie * Quaternion.from_euler(Vector3(-0.16, 0, 0.3)) # a crashed aircraft lies on its side
			quaternion = quaternion.slerp(lie, minf(1, dt * (10 if fast else 60)))
	else: rest_y = NAN; rest_t = 0.0
	var occupied := hurt_l < 3 and (driven or ai or not riders.is_empty())
	if parts.has("gear"):
		var show: bool = air.gear if driven and not air.is_empty() else global_position.y - W.height(Vector2(global_position.x, global_position.z)) < 90.0
		if show != gear_shown: gear_shown = show
		parts.gear.position.y = move_toward(parts.gear.position.y, 0.0 if gear_shown else 1.1, dt * 0.7); parts.gear.visible = parts.gear.position.y < 1.0
	if parts.has("rotor") and occupied: parts.rotor.rotation.y += dt * (26.0 * throttle if driven else 26.0); parts.tail.rotation.x += dt * 30
	if parts.has("turret"): parts.turret.rotation.y = lerp_angle(parts.turret.rotation.y, turret_yaw, dt * 4)
	if parts.has("barrel"): parts.barrel.rotation.x = lerp_angle(parts.barrel.rotation.x, gun_up, dt * 4)
	if parts.has("k0") and moving + absf(speed) > 0.1:
		var tw := absf(speed) * signf(speed) if driven else moving
		for i in 18: if parts.has("k%d" % i): parts["k%d" % i].rotation.x -= tw * dt / 0.3
	if parts.has("m0"): # missiles leave the wings as they are used
		var am: int = G.s.vehicles.get(vid, {}).get("ammo", {}).get("Missiles", 6) if G.s.has("vehicles") else 6
		if am != left_m: left_m = am; for i in 10: if parts.has("m%d" % i): parts["m%d" % i].visible = i < am
	if parts.has("w4"): for i in 2: parts["w%d" % (4 + i)].rotation = parts["w%d" % (2 + i)].rotation
	if parts.has("sw") and steer != steered: steered = steer; parts.sw.basis = Basis(Vector3.RIGHT, -0.4) * Basis(Vector3.BACK, steer * 1.6)
	if parts.has("p0") and occupied: for i in 4: parts["p%d" % i].rotation.z += dt * 38.0
	if parts.has("flame"):
		var burn := throttle if driven else (1.0 if moving > 60 and occupied else 0.0)
		parts.flame.visible = burn > 0.8 and hurt_l < 2; parts.flame.scale.z = 1.0 + randf() * 0.12; parts.flame.position.z = 6.0 * (1.0 - parts.flame.scale.z)
	if parts.has("bar_r"):
		var odd := (Time.get_ticks_msec() / 160) % 2 == 0
		var on: bool = ai or occupied and spec.has("lights")
		parts.bar_r.visible = not on or odd; parts.bar_b.visible = not on or not odd
		if ai and not radio.playing: radio.stream = Sfx.get_sound("siren"); radio.max_distance = 260; radio.unit_size = 9; radio.volume_db = -9; radio.play()
	lamp.visible = occupied and (G.s.hour > 18.6 or G.s.hour < 6.2 or G.s.weather >= 2) and global_position.distance_squared_to(get_viewport().get_camera_3d().global_position) < 6400
	if Realcar.has(model) and lamp.visible != lit_up: lit_up = lamp.visible; _tell("hull", "lit", 1.0 if lit_up else 0.0)
	if occupied:
		var sp := absf(speed) if driven else moving
		if box: box.tick(sp / spec.top, pedal if driven else -1.0, wspin, dt, driven and speed < -0.3)
		if box and box.kind != "": box.sing(self)
		else:
			if not engine.playing: engine.play()
			if box and box.n > 1: engine.pitch_scale = clampf(0.6 + box.rev * 1.25 - (0.12 if box.cut > 0.0 else 0.0), 0.4, 2.4)
			else: engine.pitch_scale = clampf(0.6 + sp / spec.top * 1.3 + wspin * 0.7 + (throttle * 0.3 if kind == "jet" else 0.0), 0.4, 2.4)
	else:
		if engine.playing: engine.stop()
		if box: box.hush(); box.rev = 0.0; box.g = 1
		_rest()
