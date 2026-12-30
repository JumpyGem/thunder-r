class_name Scenery
extends Node3D
## Streams bases, towns, road surfaces and checkpoints; runs the sky, sun and weather.

var focus := Vector3.ZERO
var deep := 0.0 # how far your eyes have got used to the shade of a wood
var live := {}
var road_chunks: Array = []
var road_live := {}
var timer := 0.0
var making := {}         # key -> {root, ops, i, task}: places being put together a little at a time
var trash: Array = []    # places being taken apart a little at a time
var lock := Mutex.new()
var was_at := Vector3.ZERO
var pace := 0.0          # how fast the viewer travels, so fast aircraft load further ahead
var hurry := false       # behind the loading screen there is nothing to keep smooth
static var door_mesh := {}
var env: Environment
var sky: ShaderMaterial
var grass: Grass
var drift := Vector2.ZERO   # how far the wind has carried the clouds
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var water: MeshInstance3D
var rain: CPUParticles3D
var flash := 0.0
var wet := 0.0
var cloudy := -1.0
var sky_t := 1.0
var was_in := false
var fill: OmniLight3D   # what the bounced light misses in a closed room
var doors: Array = []   # {node, pos, site}
var lamps: Array = []
var cut := {}   # a base with no power

func _ready() -> void:
	for ri in W.roads.size():
		var n: int = W.roads[ri].pts.size() - 1
		var i := 0
		while i < n:
			road_chunks.append([ri, i, mini(i + 14, n)])
			i += 14
	env = Environment.new()
	sky = Look.sky_material()
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12; env.tonemap_white = 8.0
	env.fog_enabled = true
	env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.20; env.fog_aerial_perspective = 0.55
	env.ssao_radius = 1.2; env.ssao_intensity = 2.7; env.ssil_intensity = 0.8; env.ssr_max_steps = 64; env.ssr_fade_in = 0.1
	env.sdfgi_use_occlusion = true; env.sdfgi_min_cell_size = 0.2; env.sdfgi_cascades = 4; env.sdfgi_bounce_feedback = 0.4; env.sdfgi_energy = 1.35; get_tree().node_added.connect(_no_bounce)
	env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.6; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.volumetric_fog_density = 0.0025; env.volumetric_fog_albedo = Color(0.9, 0.92, 0.95); env.volumetric_fog_anisotropy = 0.6; env.volumetric_fog_length = 90.0; env.volumetric_fog_ambient_inject = 0.3; env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.02
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.03; sun.shadow_normal_bias = 2.0; sun.light_angular_distance = 0.0; sun.shadow_blur = 1.3 # a sun with a size let speckled light through every roof
	sun.directional_shadow_split_1 = 0.06; sun.directional_shadow_split_2 = 0.18; sun.directional_shadow_split_3 = 0.45; sun.directional_shadow_blend_splits = true
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color("9fb6e0")
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	moon.rotation_degrees = Vector3(-50, 40, 0); moon.shadow_bias = 0.03; moon.shadow_normal_bias = 2.0; moon.shadow_blur = 1.6; moon.directional_shadow_split_1 = 0.06; moon.directional_shadow_split_2 = 0.18; moon.directional_shadow_split_3 = 0.45; moon.directional_shadow_blend_splits = true
	add_child(moon)
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9600, 9600)
	water.mesh = pm
	water.material_override = Look.mat("water"); water.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; # or it mirrors the sand under it instead of the sky
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	rain = CPUParticles3D.new()
	rain.amount = 1800
	rain.lifetime = 0.8
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(18, 1, 18)
	rain.direction = Vector3(0.1, -1, 0)
	rain.spread = 2
	rain.initial_velocity_min = 22
	rain.initial_velocity_max = 26
	var rm := BoxMesh.new()
	rm.size = Vector3(0.006, 0.5, 0.006)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.7, 0.78, 0.86, 0.4)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.material = rmat
	rain.mesh = rm
	rain.emitting = false
	add_child(rain)
	grass = Grass.new(); add_child(grass)
	Look.apply(get_viewport(), self)

## Light bounces off the land and the buildings. People, cars, guns and plants only receive it: they move or are too fine to count.
func _no_bounce(n: Node) -> void:
	if n is GeometryInstance3D and (n is MultiMeshInstance3D or not is_ancestor_of(n) and not get_parent().terrain.is_ancestor_of(n)): n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

## hour 0..24, weather 0 clear, 1 cloudy, 2 rain, 3 storm, 4 fog
var lamp_i := 0
func set_sky(hour: float, weather: int, dt: float, indoors: bool) -> void:
	# clouds and rain move all the time; light and colours change slowly, so ten times a second is enough
	sky_t += dt; drift += Vector2(9.0, 4.0) * minf(dt, 0.1) * (1.0 + wet)
	sky.set_shader_parameter("wind", drift); sky.set_shader_parameter("eye", Vector2(focus.x, focus.z)); sky.set_shader_parameter("tick", float(Engine.get_frames_drawn() % 64) if Look.quality in [1, 2] else 0.0)
	rain.global_position = focus + Vector3(0, 13, 0); grass.focus = focus
	if fill == null: fill = OmniLight3D.new(); fill.omni_range = 16.0; fill.omni_attenuation = 0.6; fill.light_specular = 0.0; fill.light_energy = 0.0; fill.light_color = Color(1.0, 0.93, 0.84); add_child(fill)
	fill.light_energy = move_toward(fill.light_energy, (lerpf(0.10, 0.42, smoothstep(5.5, 8.0, hour) * smoothstep(20.0, 17.5, hour)) if indoors and env.sdfgi_enabled else 0.0), dt * 1.2); fill.visible = fill.light_energy > 0.0; fill.position = focus + Vector3(0, 0.5, 0)
	if sky_t < 0.1 and flash <= 0.0 and indoors == was_in: return
	dt = sky_t; sky_t = 0.0; was_in = indoors
	var a := (hour - 6.0) / 12.0 * PI
	var el := sin(a)
	sun.rotation = Vector3(-asin(clampf(el, -1, 1) * 0.60), -PI / 2 + (hour - 12.0) * 0.12, 0)
	var day := smoothstep(-0.12, 0.25, el)
	var dusk := clampf(1.0 - absf(el) * 2.1, 0, 1)
	wet = move_toward(wet, 1.0 if weather in [2, 3] else (0.6 if weather == 1 else (0.75 if weather == 4 else 0.0)), dt * 0.1)
	sun.light_energy = 3.8 * smoothstep(-0.02, 0.22, el) * (1.0 - smoothstep(0.45, 1.0, wet) * 0.93)
	sun.light_color = Color(1.0, 0.895, 0.755).lerp(Color(1.0, 0.64, 0.38), dusk)
	sun.visible = el > -0.03; sun.light_volumetric_fog_energy = lerpf(1.0, 0.35, dusk); env.fog_sun_scatter = lerpf(0.20, 0.08, dusk)
	moon.light_energy = 0.42 * (1.0 - day) * (1.0 - wet * 0.6)
	moon.visible = day < 0.9; moon.shadow_enabled = not sun.visible # one of them casts shadows: moonlight stays out of closed rooms
	if weather == 3 and randf() < dt * 0.09: flash = 1.0
	flash = move_toward(flash, 0.0, dt * 4.0)
	# the sky: colours are brightnesses of light, not paint
	var up := Vector3(0.0015, 0.003, 0.008).lerp(Vector3(0.075, 0.175, 0.40), day); var hor := Vector3(0.006, 0.010, 0.020).lerp(Vector3(0.42, 0.54, 0.68), day)
	var warm := dusk * smoothstep(-0.25, 0.0, el) * (1.0 - wet); hor = hor.lerp(Vector3(0.80, 0.40, 0.20) * maxf(day, 0.25), warm * 0.75); up = up.lerp(Vector3(0.10, 0.14, 0.27) * maxf(day, 0.1), warm * 0.6)
	var dull := maxf(day, 0.012); up = up.lerp(Vector3(0.26, 0.29, 0.33) * dull, wet * 0.8); hor = hor.lerp(Vector3(0.40, 0.43, 0.46) * dull, wet * 0.8)
	var by_sun := el > -0.06; var to: Vector3 = (sun if by_sun else moon).basis.z; if by_sun and to.y < 0.03: to = Vector3(to.x, 0.03, to.z).normalized()
	var lit := (Vector3(1.0, 0.86, 0.68).lerp(Vector3(1.0, 0.42, 0.16), dusk) * smoothstep(-0.06, 0.18, el) if by_sun else Vector3(0.012, 0.015, 0.022) * (1.0 - day)) * (1.0 - smoothstep(0.5, 1.0, wet) * 0.8)
	var cover: float = lerpf(cloudy, [0.31, 0.56, 0.80, 0.92, 0.85][weather], 1.0 if dt > 5.0 or cloudy < 0 else 1.0 - exp(-dt * 0.08)); cloudy = cover
	var L := Vector3.ONE * flash * 0.8
	for p in [["sun_dir", to], ["sun_col", lit], ["zenith", up + L * 0.3], ["horizon", hor + L * 0.4], ["shade", (hor * 0.72 + up * 0.35) * (1.0 - wet * 0.35) + L], ["lift", (hor * 0.6 + up * 0.7) * (1.0 - wet * 0.3) + L], ["cover", cover], ["gap", clampf(1.0 - wet * 1.2, 0.0, 1.0)], ["high", 0.42 * (1.0 - wet)], ["stars", (1.0 - smoothstep(0.0, 0.5, day)) * (1.0 - wet)], ["disc", 60.0 if by_sun else 40.0], ["grain", 1.0 if Look.quality in [1, 2] else (0.75 if Look.quality == 3 else 0.22)]]: sky.set_shader_parameter(p[0], p[1])
	env.ambient_light_color = Color(0.30, 0.38, 0.58); env.ambient_light_sky_contribution = lerpf(0.6, 1.0, day)
	env.ambient_light_energy = (lerpf(0.34, 0.86, day) if day < 0.9 else 0.86 + dusk * 0.35) * (1.0 + wet * 0.35 * day) * (0.6 if indoors else 1.0) + flash
	env.fog_light_color = Color(hor.x, hor.y, hor.z) if dull > 0 else Color.BLACK
	env.fog_density = lerpf(0.00012, 0.00047, day * (1.0 - smoothstep(40.0, 700.0, focus.y))) + (0.0007 if weather == 2 else (0.0013 if weather == 3 else (0.011 if weather == 4 else 0.0))) * wet
	env.volumetric_fog_density = (0.0042 + 0.004 * wet) * lerpf(1.0, 0.12, smoothstep(30.0, 220.0, focus.y)); env.volumetric_fog_ambient_inject = 0.3 * day
	Look.set_wet(1.0 if weather in [2, 3] and wet > 0.9 else wet * 0.6 if weather != 0 else wet); (water.material_override as ShaderMaterial).set_shader_parameter("rough_sea", 0.25 + wet * 0.7)
	var at := Vector2(focus.x, focus.z); deep = move_toward(deep, W.wood(at) * day if focus.y - W.height(at) < 12.0 and not indoors else 0.0, dt * 0.35); env.tonemap_exposure = lerpf(1.12, 1.62, deep)
	RenderingServer.global_shader_parameter_set("cloud_patch", clampf(1.0 - wet * 1.3, 0.0, 1.0) * day)
	rain.emitting = weather in [2, 3] and not indoors
	rain.visible = not indoors
	water.global_position = Vector3(snappedf(focus.x, 50), 0, snappedf(focus.z, 50))
	var night := day < 0.35
	var many := ceili(lamps.size() / 6.0) if lamps.size() > 300 else lamps.size() # there can be thousands, so each time looks at some of them
	for i in many:
		lamp_i = (lamp_i + 1) % lamps.size(); var l: Variant = lamps[lamp_i]
		if is_instance_valid(l): l.visible = (night or l.has_meta("indoor")) and l.global_position.distance_squared_to(focus) < (900.0 if l.has_meta("indoor") else 6400.0) and (cut.is_empty() or absf(l.global_position.x - cut.c.x) > cut.half.x or absf(l.global_position.z - cut.c.y) > cut.half.y)

func _process(dt: float) -> void:
	timer -= dt
	if timer <= 0:
		var v := focus.distance_to(was_at) / 0.4
		pace = lerpf(pace, v if v < 600.0 else 0.0, 0.5)
		was_at = focus
		timer = 0.4
		_stream(); Look.ease_off(get_viewport())
	pump(30000 if hurry else 2500)
	if not papis.is_empty(): _glide_lights()

func _glide_lights() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	for l in papis:
		if l.any(func(x): return not is_instance_valid(x)): continue
		var d: Vector3 = cam.global_position - l[0].global_position
		var a := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
		for i in 4: l[i].material_override.albedo_color = Color.WHITE if a > [2.4, 2.9, 3.5, 4.0][i] else Color(1, 0.08, 0.05)

var close_doors: Array = [] # the ones near enough to watch, looked up again with every _stream()
func animate_doors(people: Array, dt: float) -> void:
	if close_doors.is_empty(): return
	people = people.filter(func(p): return p.distance_squared_to(focus) < 4900.0)
	for d in close_doors:
		if not is_instance_valid(d.node): continue
		var open := false
		for p in people:
			if p.distance_squared_to(d.pos) < 6.5: open = true; break
		d.node.rotation.y = move_toward(d.node.rotation.y, d.base + (1.75 if open else 0.0), dt * 5.0)

var was_gone := false
var road_i := 0
func _stream() -> void:
	var f := Vector2(focus.x, focus.z)
	var reach := clampf(900.0 + pace * 5.0, 900.0, 2000.0)
	for s in W.sites:
		var q: Vector2 = (f - s.c).abs() - s.half
		var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length()
		if d < reach and not live.has(s.idx) and not making.has(s.idx): _start(s.idx, _site_plan.bind(s, f - s.c), Vector3(s.c.x, s.h, s.c.y))
		elif d > reach + 250.0: _drop(live, s.idx)
	var gone := not trash.is_empty(); var tidy := gone or was_gone; was_gone = gone # nothing disappears unless a place is being cleared away
	if tidy: doors = doors.filter(func(x): return is_instance_valid(x.node))
	close_doors = doors.filter(func(x): return x.pos.distance_squared_to(focus) < 4225.0)
	if tidy: lamps = lamps.filter(func(x): return is_instance_valid(x)); parked = parked.filter(func(x): return is_instance_valid(x[0]))
	socks = socks.filter(func(x): return is_instance_valid(x))
	papis = papis.filter(func(x): return x.all(func(y): return is_instance_valid(y)))
	if G.s.has("hour"):
		var wd := Flight.wind(G.s.day, G.s.hour, G.s.weather)
		for n in socks: n.rotation = Vector3(clampf(0.9 - wd.length() * 0.14, 0.0, 0.9), atan2(wd.x, wd.z), 0)
	var slices := 1 if hurry or pace > 60.0 else 3; road_i = (road_i + 1) % slices # on foot or in a car there is time to look at a third of the roads each go
	for i in range(road_i, road_chunks.size(), slices):
		var rc: Array = road_chunks[i]
		var pts: PackedVector2Array = W.roads[rc[0]].pts
		var d := minf(f.distance_to(pts[rc[1]]), minf(f.distance_to(pts[rc[2]]), f.distance_to(pts[(rc[1] + rc[2]) / 2])))
		var key := "road%d" % i
		if d < reach + 400.0 and not road_live.has(key) and not making.has(key) and making.size() < 12:
			_start(key, _ribbon.bind(W.roads[rc[0]], rc[1], rc[2]), Vector3(pts[rc[1]].x, 0, pts[rc[1]].y))
		elif d > reach + 800.0: _drop(road_live, key)
	for i in W.checkpoints.size():
		var c: Dictionary = W.checkpoints[i]
		var key := "cp%d" % i
		if f.distance_to(c.pos) < 900 and not road_live.has(key) and not making.has(key): _start(key, _checkpoint.bind(c), Vector3(c.pos.x, c.h, c.pos.y))
		elif f.distance_to(c.pos) > 1100: _drop(road_live, key)

## Works out a place on another thread. The plan returns a list of small steps, which pump() then carries out.
func _start(key: Variant, plan: Callable, at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var job := {"root": root, "ops": [], "i": 0, "ready": false}
	making[key] = job
	job.task = WorkerThreadPool.add_task(func():
		var ops: Array = plan.call(root)
		lock.lock(); job.ops = ops; job.ready = true; lock.unlock())

func _drop(from: Dictionary, key: Variant) -> void:
	if from.has(key): trash.append(from[key]); from[key].visible = false; from.erase(key)
	elif making.has(key) and making[key].ready: trash.append(making[key].root); making[key].root.visible = false; WorkerThreadPool.wait_for_task_completion(making[key].task); making.erase(key)

func pump(budget: int) -> void:
	var t0 := Time.get_ticks_usec()
	var f := Vector2(focus.x, focus.z)
	var keys := making.keys()
	keys.sort_custom(func(a, b): return _away(making[a].root, f) < _away(making[b].root, f))
	for key in keys:
		var job: Dictionary = making[key]
		lock.lock(); var ok: bool = job.ready; lock.unlock()
		if not ok: continue
		while job.i < job.ops.size():
			if Time.get_ticks_usec() - t0 > budget: return
			job.ops[job.i].call()
			job.i += 1
		WorkerThreadPool.wait_for_task_completion(job.task)
		making.erase(key)
		if key is String: road_live[key] = job.root
		else: live[key] = job.root
	while trash.size() > 0 and Time.get_ticks_usec() - t0 < budget / 2:
		var n: Node = trash[0]
		if n.get_child_count() > 0: n.get_child(n.get_child_count() - 1).free()
		else: n.free(); trash.pop_front()

func _away(n: Node3D, f: Vector2) -> float: return f.distance_squared_to(Vector2(n.position.x, n.position.z))

func _exit_tree() -> void:
	for k in making: WorkerThreadPool.wait_for_task_completion(making[k].task)
	making.clear()

## Cuts one big kit into square pieces, so no single step is large and far pieces can be skipped when drawing.
static func _pieces(k: Kit, cell: float) -> Array:
	var by := {}
	var get_piece := func(p: Vector3) -> Kit:
		var c := Vector2i(floori(p.x / cell), floori(p.z / cell))
		if not by.has(c): by[c] = Kit.new()
		return by[c]
	for i in range(0, k.V.size(), 4):
		var o: Kit = get_piece.call((k.V[i] + k.V[i + 2]) / 2)
		var n := o.V.size()
		for j in 4: o.V.append(k.V[i + j]); o.N.append(k.N[i + j]); o.C.append(k.C[i + j])
		for j in [0, 1, 2, 0, 2, 3]: o.I.append(n + j)
	for i in range(0, k.solid.size(), 3):
		var o: Kit = get_piece.call((k.solid[i] + k.solid[i + 2]) / 2)
		for j in 3: o.solid.append(k.solid[i + j])
	if not k.plants.is_empty(): var o := Kit.new(); o.plants = k.plants; by["plants"] = o
	return by.values()

## A building or its furniture in plaster, brick and wood. Below the roof it stays dry.
static func _dressed(k: Kit, roof: float) -> ArrayMesh:
	var m := k.mesh()
	if not k.V.is_empty(): m.surface_set_material(0, Look.mat("wall", {"roof": roof}, "fit" if roof < 0.0 else ("house" if roof < 100.0 else "room")))
	return m

func _mesh(k: Kit, parent: Node3D, collide := true, skin := "wall") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not k.V.is_empty() or not k.glass_v.is_empty():
		mi.mesh = k.mesh()
		if not k.V.is_empty(): mi.mesh.surface_set_material(0, Look.mat(skin))
	parent.add_child(mi)
	if not k.plants.is_empty(): _plant(parent, 1, Terrain.buffer(k.plants), true, false)
	if collide and k.solid.size() > 0:
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = k.shape()
		b.add_child(cs)
		parent.add_child(b)
	return mi

func _ribbon(root: Node3D, r: Dictionary, a: int, b: int) -> Array:
	var k := Kit.new()
	var o := Vector3(r.pts[a].x, 0, r.pts[a].y)
	var hw: float = W.WIDTH[r.kind] / 2.0
	var n: int = r.pts.size()
	var mine: Array = r.joins.filter(func(j): return j.p.distance_to(r.pts[a]) < 260.0 or j.p.distance_to(r.pts[b]) < 260.0)
	var L := []
	for i in range(a, b + 1):
		var p: Vector2 = r.pts[i]
		var d0: Vector2 = (p - r.pts[i - 1]).normalized() if i > 0 else (r.pts[1] - p).normalized()
		var d1: Vector2 = (r.pts[i + 1] - p).normalized() if i < n - 1 else d0
		var nn := (d0 + d1).normalized().orthogonal()
		nn /= maxf(nn.dot(d0.orthogonal()), 0.6)
		L.append([Vector3(p.x, r.hs[i] + 0.07, p.y) - o, Vector3(nn.x, 0, nn.y) * r.w[i] / hw])
	var col: Color = [Color("3c3f42"), Color("4a4b49"), Color("80664a")][r.kind]
	var strip := func(i: int, s0: float, s1: float, t0: float, t1: float, up: float, c: Color, sol := false):
		var p: Array = L[i]
		var q: Array = L[i + 1]
		var u := Vector3(0, up, 0)
		k.quad(p[0].lerp(q[0], t0) + p[1].lerp(q[1], t0) * s0 + u, p[0].lerp(q[0], t1) + p[1].lerp(q[1], t1) * s0 + u, p[0].lerp(q[0], t1) + p[1].lerp(q[1], t1) * s1 + u, p[0].lerp(q[0], t0) + p[1].lerp(q[1], t0) * s1 + u, c, sol)
		if absf(s0) <= hw + 0.01: for z in [[4, s0], [3, s0], [2, s1], [1, s1]]: k.C[-z[0]].a = 0.30 + 0.28 * z[1] / hw # so the shader knows the edges from the middle
	var verge := func(i: int): # muddy gravel that runs out into the grass
		var p: Array = L[i]; var q: Array = L[i + 1]
		for s in [1.0, -1.0]:
			var v := []
			for e in [[p, hw - 0.05], [q, hw - 0.05], [q, hw + 1.7], [p, hw + 1.7]]:
				var w: Vector3 = e[0][0] + e[0][1] * s * e[1]
				if e[1] > hw: w.y = clampf(W.height(Vector2(w.x + o.x, w.z + o.z)) + 0.05, w.y - 0.6, w.y + 0.3)
				else: w.y -= 0.012
				v.append(w)
			var al := [0.62, 0.62, 0.90, 0.90]; if s < 0: v.reverse(); al.reverse()
			k.quad(v[0], v[1], v[2], v[3], Color("5f4c39")); for z in 4: k.C[z - 4].a = al[z]
	for i in L.size() - 1:
		var pa: Vector2 = r.pts[a + i]; var pb: Vector2 = r.pts[a + i + 1]
		var by: Array = mine.filter(func(j): return Geometry2D.get_closest_point_to_segment(j.p, pa, pb).distance_to(j.p) < 24.0)
		if not by.is_empty(): # beside a junction: short pieces, with the lines left out where the roads meet
			var pcs := ceili(pa.distance_to(pb) / 1.6)
			var J: Dictionary = by[0]
			var lead: bool = roads_same(J.main, r)
			var od: Vector2 = J.ds if lead else J.dm
			var oh: float = W.WIDTH[W.roads[J.side if lead else J.main].kind] / 2.0
			for q in pcs:
				var t0 := float(q) / pcs; var t1 := float(q + 1) / pcs
				var m := pa.lerp(pb, (t0 + t1) / 2.0)
				var off := absf((m - J.p).cross(od))
				strip.call(i, hw, -hw, t0, t1, -0.035 if not lead and off < oh else 0.0, col, true)
				if r.kind == 2: continue
				var clear := off > oh + (5.0 if W.roads[J.side].kind < 2 else 0.5)
				for e in [hw - 0.3, -hw + 0.45]:
					var on_side: bool = lead and J.tee and (e > 0) != ((J.p - W.roads[J.side].pts[0]).length() < 8.0) == ((J.ds.dot((pb - pa).orthogonal())) > 0)
					if clear or lead and on_side: strip.call(i, e, e - 0.15, t0, t1, 0.015, Color("d8d8d0"))
				if (clear or lead) and q % 5 < 2: strip.call(i, 0.09, -0.09, t0, t1, 0.015, Color("d8d8d0"))
				if not lead and (absf((pa.lerp(pb, t0) - J.p).cross(od)) - oh - 3.2) * (absf((pa.lerp(pb, t1) - J.p).cross(od)) - oh - 3.2) <= 0: # give way
					var from_it: bool = (m - J.p).dot(pb - pa) < 0
					for z in 5: # on the side a driver comes from
						var s0 := (hw - 0.6) * z / 5.0 + 0.25
						if not from_it: strip.call(i, s0 + 0.7, s0, t0, t0 + (t1 - t0) * 0.45, 0.016, Color("e4e4dc"))
						else: strip.call(i, -s0, -s0 - 0.7, t0, t0 + (t1 - t0) * 0.45, 0.016, Color("e4e4dc"))
		else:
			strip.call(i, hw, -hw, 0.0, 1.0, 0.0, col, true)
			if r.kind < 2: verge.call(i)
		for e in [hw, -hw]:
			var ea: Vector3 = L[i][0] + L[i][1] * e; var eb: Vector3 = L[i + 1][0] + L[i + 1][1] * e
			var dn := Vector3(0, -0.45, 0)
			if e > 0: k.quad(ea, ea + dn, eb + dn, eb, col.darkened(0.25))
			else: k.quad(eb, eb + dn, ea + dn, ea, col.darkened(0.25))
		if r.kind == 2:
			for s in [-1.1, 0.7]: if by.is_empty(): strip.call(i, s + 0.45, s, 0.0, 1.0, 0.015, Color("65503a"))
		elif by.is_empty():
			for e in [hw - 0.3, -hw + 0.45]: strip.call(i, e, e - 0.15, 0.0, 1.0, 0.015, Color("d8d8d0"))
			for j in 2: strip.call(i, 0.09, -0.09, j / 2.0, j / 2.0 + 0.24, 0.015, Color("d8d8d0"))
	for j in r.joins: # rounded corners, drawn with the main road
		if not roads_same(j.main, r) or W.roads[j.side].kind == 2: continue
		var bi := a; for i in range(a, b): if Geometry2D.get_closest_point_to_segment(j.p, r.pts[i], r.pts[i + 1]).distance_to(j.p) < 0.5: bi = -1 - i; break
		if bi >= 0: continue
		var jt: Dictionary = W.joint_near(j.p, 3.0)
		if jt.is_empty(): continue
		for f in W.corners(jt, 9.0):
			var v := func(p: Vector2) -> Vector3: return Vector3(p.x, maxf(W.height(p), j.h - 0.4) + 0.055, p.y) - o
			var up: bool = (f[1] - f[0]).cross(f[2] - f[0]) > 0
			for q in range(1, f.size() - 1): var x1: Vector2 = f[q] if up else f[q + 1]; var x2: Vector2 = f[q + 1] if up else f[q]; k.quad(v.call(f[0]), v.call(x1), v.call(x2), v.call(x2), col, true)
	return [func(): _mesh(k, root, true, "road").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF]
static func roads_same(i: int, r: Dictionary) -> bool: return is_same(W.roads[i], r)

func _lamp(root: Variant, p: Vector3, indoor: bool, rng := 9.0) -> void:
	if root is Array: root[1].append(func(): _lamp(root[0], p, indoor, rng)); return
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = rng
	l.light_color = Color("ffe3b5")
	l.light_energy = 1.7 if indoor else 2.2
	if indoor: l.set_meta("indoor", true)
	l.omni_attenuation = 1.0 if indoor else 0.7
	l.visible = false
	root.add_child(l)
	lamps.append(l)

func _flag(k: Kit, root: Variant, p: Vector3, fac: int, h := 9.0) -> void:
	k.cyl(p + Vector3(0, h / 2, 0), 0.07, h, Color("c9ccce"), Vector3.UP, 6)
	if root is Array: root[1].append(_banner.bind(root[0], p, fac, h))
	else: _banner(root, p, fac, h)
func _banner(root: Node3D, p: Vector3, fac: int, h: float) -> void:
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(2.4, 2.4)
	q.mesh = m
	q.material_override = decal(fac)
	q.position = p + Vector3(1.3, h - 1.3, 0)
	root.add_child(q)

static var _dm := {}
static func decal(fac: int) -> StandardMaterial3D:
	if not _dm.has(fac):
		var m := StandardMaterial3D.new()
		m.albedo_texture = D.emblem(fac)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_dm[fac] = m
	return _dm[fac]

## Runs on a worker thread: draws everything into kits and lists the steps that turn them into the real thing.
func _site_plan(node: Node3D, s: Dictionary, from: Vector2) -> Array:
	var ops: Array = []
	var late: Array = []
	var root := [node, late]
	var k := Kit.new()
	var asphalt := Color("454746")
	for i in (0 if s.has("lanes") else s.streets.size()):
		var st: Array = s.streets[i]
		var a: Vector2 = st[0]
		var b: Vector2 = st[1]
		var c := (a + b) / 2
		var along_x := absf(a.x - b.x) > absf(a.y - b.y)
		var L := a.distance_to(b)
		var sz := Vector2(L + st[2], st[2]) if along_x else Vector2(st[2], L + st[2])
		if i == 0: sz = Vector2(L, st[2]) if along_x else Vector2(st[2], L)
		var y = 0.06 + i * 0.004
		k.quad(Vector3(c.x - sz.x / 2, y, c.y - sz.y / 2), Vector3(c.x + sz.x / 2, y, c.y - sz.y / 2), Vector3(c.x + sz.x / 2, y, c.y + sz.y / 2), Vector3(c.x - sz.x / 2, y, c.y + sz.y / 2), asphalt, true)
		var dir := (b - a) / L
		var t := 6.0
		while t < L - 6.0:
			var m := a + dir * t
			var ds := Vector3(2.2, 0.01, 0.14) if along_x else Vector3(0.14, 0.01, 2.2)
			k.box(Vector3(m.x, 0.088, m.y), ds, Color("cfcfc6"), false)
			t += 7.0
	if not s.type in ["mansion", "park"]: _pavements(s, k)
	if s.type == "park": _drift_park(k, root)
	if s.type == "mansion": # helipad
		k.cyl(Vector3(W.PAD.x, 0.05, W.PAD.y), 8.0, 0.1, Color("5b5d5b"), Vector3.UP, 28, -1.0, true)
		for i in 28:
			k.xf = Transform3D(Basis(Vector3.UP, TAU * i / 28), Vector3(W.PAD.x, 0.115, W.PAD.y)); k.box(Vector3(7.2, 0, 0), Vector3(0.35, 0.02, 1.62), Color("d9b23c"), false)
		k.xf = Transform3D.IDENTITY
		for x in [-1.6, 1.6]: k.box(Vector3(W.PAD.x + x, 0.115, W.PAD.y), Vector3(0.8, 0.02, 5.6), Color("e4e4dc"), false)
		k.box(Vector3(W.PAD.x, 0.115, W.PAD.y), Vector3(3.2, 0.02, 0.8), Color("e4e4dc"), false)
	if s.type == "base": _base_extra(s, k, root, ops)
	elif s.type == "town": _town_extra(s, k, root, ops)
	elif s.type == "post": _gear(s, root, ops)
	elif s.type in ["airbase", "airport"]: _air_extra(s, k, root, ops)
	var first: Array = []
	for p in _pieces(k, 160.0): first.append(_mesh.bind(p, node))
	var order: Array = s.buildings.duplicate()
	order.sort_custom(func(a, b): return a.lp.distance_squared_to(from) < b.lp.distance_squared_to(from))
	for b in order:
		Buildings.get_kit(b.type, s.fac, b.v)
		first.append(_place.bind(node, s, b))
	first.append_array(ops)
	first.append_array(late)
	_greenery(s, node, first)
	return first

## Tyre walls round the edge, painted circles to slide round, a stand to watch from and floodlights.
func _drift_park(k: Kit, root: Array) -> void:
	var red := Color("c23a2c"); var white := Color("e9e6da"); var dark := Color("1d1f21")
	var wall := func(a: Vector2, b: Vector2):
		var L := a.distance_to(b); var n := int(L / 1.9)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n); var c := red if (i / 3) % 2 == 0 else white
			for y in 2: k.cyl(Vector3(p.x, 0.27 + y * 0.42, p.y), 0.94, 0.39, c if y == 1 else dark, Vector3.UP, 8)
		var m := (a + b) / 2.0; var along := absf(b.x - a.x) > absf(b.y - a.y)
		k.box(Vector3(m.x, 0.44, m.y), Vector3(L if along else 1.3, 0.8, 1.3 if along else L), dark)
	wall.call(Vector2(-78, -47.5), Vector2(-8, -47.5)); wall.call(Vector2(8, -47.5), Vector2(78, -47.5)); wall.call(Vector2(-78, 51.5), Vector2(78, 51.5))
	wall.call(Vector2(-78, -46.5), Vector2(-78, 50.5)); wall.call(Vector2(78, -46.5), Vector2(78, 50.5))
	for c in [[Vector2(-40, 2), 13.0], [Vector2(40, 2), 13.0], [Vector2(0, 2), 5.0]]: # what to slide round
		var n := int(c[1] * 5.0)
		for i in n:
			var u := Vector2.from_angle(TAU * i / n); var v := Vector2.from_angle(TAU * (i + 0.55) / n); var q := []
			for e in [[u, c[1]], [v, c[1]], [v, c[1] - 0.45], [u, c[1] - 0.45]]: var p: Vector2 = c[0] + e[0] * e[1]; q.append(Vector3(p.x, 0.092, p.y))
			k.quad(q[0], q[1], q[2], q[3], Color("e8b93a"), true)
		for i in 8: # cones, which just get driven over
			var p: Vector2 = c[0] + Vector2.from_angle(TAU * i / 8) * (c[1] - 1.6)
			k.cyl(Vector3(p.x, 0.4, p.y), 0.17, 0.62, Color("e8641f"), Vector3.UP, 8, 0.04); k.cyl(Vector3(p.x, 0.42, p.y), 0.13, 0.12, white, Vector3.UP, 8, 0.1); k.box(Vector3(p.x, 0.105, p.y), Vector3(0.42, 0.03, 0.42), Color("d8571a"), false)
	for i in 5: # the stand
		k.box(Vector3(0, 0.35 + i * 0.45, 53.4 + i * 0.85), Vector3(34, 0.12, 0.85), Color("8d9397")); k.box(Vector3(0, 0.17 + i * 0.225, 53.4 + i * 0.85), Vector3(33.6, 0.34 + i * 0.45, 0.1), Color("5b6165"), false)
		for j in 22: if (j * 7 + i * 3) % 5 != 0: k.box(Vector3(-15.8 + j * 1.5, 0.5 + i * 0.45, 53.5 + i * 0.85), Vector3(0.5, 0.18, 0.45), red if (i + j) % 2 == 0 else Color("2f5f9e"), false)
	for x in [-74.0, 74.0]: for z in [-44.0, 48.0]:
		k.cyl(Vector3(x, 5.0, z), 0.16, 10.0, Color("8d9397"), Vector3.UP, 8, 0.1, true); k.box(Vector3(x * 0.99, 10.0, z * 0.99), Vector3(1.6, 0.7, 0.3), Color("f4f0d4"), false)
	for x in [-6.5, 6.5]: k.cyl(Vector3(x, 2.9, -50.5), 0.16, 5.8, Color("4a4f55"), Vector3.UP, 8, 0.16, true)
	k.box(Vector3(0, 5.3, -50.5), Vector3(13.4, 1.6, 0.3), dark, false)
	root[1].append(func():
		for f in [0.0, PI]:
			var l := Label3D.new(); l.text = "DRIFT PARK"; l.font_size = 128; l.pixel_size = 0.0095; l.modulate = Color("ffd23c"); l.outline_size = 0; l.position = Vector3(0, 5.3, -50.5 - 0.17 * cos(f)); l.rotation.y = PI + f; l.visibility_range_end = 260.0; root[0].add_child(l))

func _place(root: Node3D, s: Dictionary, b: Dictionary) -> void:
	var bk := Buildings.get_kit(b.type, s.fac, b.v)
	if not bk.has_meta("mesh"): bk.set_meta("mesh", _dressed(bk, 2.55)); bk.set_meta("shape", bk.shape())
	var n := StaticBody3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, b.rot), Vector3(b.lp.x, 0.12, b.lp.y))
	var mi := MeshInstance3D.new()
	mi.mesh = bk.get_meta("mesh")
	n.set_meta("b", s.buildings.find(b)); n.add_child(mi)
	if bk.fit != null:
		if not bk.has_meta("omesh"): bk.set_meta("omesh", _dressed(bk.fit, -50.0))
		var oi := MeshInstance3D.new(); oi.mesh = bk.get_meta("omesh"); oi.visibility_range_end = 240.0; n.add_child(oi)
	if bk.indoor.V.size() > 0:
		if not bk.has_meta("fmesh"): bk.set_meta("fmesh", _dressed(bk.indoor, 1000.0))
		var fi := MeshInstance3D.new()
		fi.mesh = bk.get_meta("fmesh")
		fi.visibility_range_end = 60.0
		n.add_child(fi)
	var cs := CollisionShape3D.new()
	cs.shape = bk.get_meta("shape")
	n.add_child(cs)
	root.add_child(n)
	for w in bk.signs:
		var t := Label3D.new(); t.text = w.t; t.font_size = 64; t.pixel_size = w.s / 64.0 * 1.35; t.modulate = w.c; t.outline_size = 0; t.position = w.pos; t.double_sided = false; t.visibility_range_end = 170.0
		n.add_child(t)
	for l in bk.lights: _lamp(n, l, true, 8.0 if bk.ceiling < 5 else 16.0)
	if bk.doors.size() > 0 and bk.doors[0].h > 0:
		var d: Dictionary = bk.doors[0]
		var sub: Vector3 = bk.get_meta("sub") if bk.has_meta("sub") else Vector3.ZERO
		var leaf := MeshInstance3D.new()
		var iron: bool = Fort.NAMES.has(b.type); var key := "door%.1f%s" % [d.w, "i" if iron else ""]
		if not door_mesh.has(key):
			var dk := Kit.new()
			dk.box(Vector3(d.w / 2, 1.06, 0), Vector3(d.w - 0.04, 2.1, 0.06), Color("5a4634"), false)
			dk.box(Vector3(d.w - 0.14, 1.0, 0.05), Vector3(0.05, 0.05, 0.06), Color("d0c9b5"), false)
			if iron: # a steel door with a kick plate and a barred pane
				dk = Kit.new(); Fort.bar(dk, Vector3(d.w / 2, 1.06, 0), Vector3(d.w - 0.04, 2.1, 0.06), Color("4c564a"))
				for z in [-0.035, 0.035]:
					Fort.bar(dk, Vector3(d.w / 2, 0.18, z), Vector3(d.w - 0.12, 0.28, 0.012), Color("7f8688")); Fort.bar(dk, Vector3(d.w / 2, 1.62, z), Vector3(0.36, 0.46, 0.012), Color("1b2226")); Fort.bar(dk, Vector3(d.w - 0.16, 1.02, z * 1.8), Vector3(0.05, 0.24, 0.05), Color("9aa0a3"))
					for x in [-0.09, 0.0, 0.09]: Fort.bar(dk, Vector3(d.w / 2 + x, 1.62, z * 1.3), Vector3(0.016, 0.46, 0.012), Color("4c564a"))
			door_mesh[key] = _dressed(dk, 1000.0)
		leaf.mesh = door_mesh[key]
		leaf.position = d.pos + sub; leaf.visibility_range_end = 120.0
		n.add_child(leaf)
		doors.append({"node": leaf, "pos": n.global_transform * (d.pos + sub + Vector3(d.w / 2, 1, 0)), "base": 0.0})

## Pavements, edge lines, crossings and a path to every door.
func _pavements(s: Dictionary, k: Kit) -> void:
	var flat := func(a: Vector2, b: Vector2, w: float, y: float, c: Color):
		var r := Rect2(a, Vector2.ZERO).expand(b).grow(w / 2) if a != b else Rect2(a, Vector2.ZERO).grow(w / 2)
		k.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), c, true)
	var pave := Color("a5a397")
	for b in s.buildings:
		var wide: float = {"garage": 9.0, "storehouse": 5.0, "hangar": 24.0, "hq": 4.0}.get(b.type, 1.8)
		var pc := pave if wide < 5 else Color("5b5d5b")
		if not s.has("lanes"): flat.call(b.front, b.street, wide, 0.042, pc); continue
		var pd: Vector2 = (b.street - b.front).normalized()
		var ps := pd.orthogonal() * wide / 2
		var p0: Vector2 = b.front - pd * 1.0
		k.quad(_v3(p0 + ps, 0.042), _v3(p0 - ps, 0.042), _v3(b.street - ps, 0.042), _v3(b.street + ps, 0.042), pc, true)
	for j in W.joints:
		if j.site != s.idx or W.paved(s, j.p - s.c, 2.0): continue
		for f in W.corners(j, 4.5):
			var y := 0.1 if s.has("lanes") else 0.079
			var up: bool = (f[1] - f[0]).cross(f[2] - f[0]) > 0
			for q in range(1, f.size() - 1):
				var x1: Vector2 = (f[q] if up else f[q + 1]) - s.c; var x2: Vector2 = (f[q + 1] if up else f[q]) - s.c
				k.quad(_v3(f[0] - s.c, y), _v3(x1, y), _v3(x2, y), _v3(x2, y), Color("454746"), true)
	for c in s.get("circles", []): k.cyl(_v3(c, 0.045), 9.0, 0.107, Color("454746"), Vector3.UP, 24, -1.0, true); k.cyl(_v3(c, 0.03), 11.2, 0.05, pave, Vector3.UP, 24)
	if s.has("lanes"): _lanes(s, k); return
	for i in s.streets.size():
		var st: Array = s.streets[i]
		var dir: Vector2 = (st[1] - st[0]).normalized()
		var sd := dir.orthogonal()
		var hw: float = st[2] / 2.0
		for e in [-1.0, 1.0]: flat.call(st[0] + sd * e * (hw + 1.2), st[1] + sd * e * (hw + 1.2), 2.0, 0.05, pave)
		# stretches between junctions
		var cuts: Array = []
		for j in s.streets.size():
			if j == i: continue
			var o: Array = s.streets[j]
			if absf((o[1] - o[0]).normalized().dot(dir)) > 0.5: continue
			var t: float = (o[0] - st[0]).dot(dir)
			var x: Vector2 = st[0] + dir * t
			if Geometry2D.get_closest_point_to_segment(x, o[0], o[1]).distance_to(x) < 1 and t > -1 and t < st[0].distance_to(st[1]) + 1: cuts.append([t, o[2] / 2.0 + 0.6])
		cuts.sort_custom(func(a, b): return a[0] < b[0])
		var cur := 0.0
		cuts.append([st[0].distance_to(st[1]), 0.0])
		for c in cuts:
			var a0: float = cur
			var b0: float = c[0] - c[1]
			cur = c[0] + c[1]
			if b0 - a0 < 9: continue
			for e in [-1.0, 1.0]: k.box(_v3(st[0] + dir * (a0 + b0) / 2 + sd * e * (hw - 0.3), 0.088), _along(dir, b0 - a0, 0.01, 0.12), Color("d8d8d0"), false)
			for end in [a0, b0]:
				if (end == a0 and a0 == 0.0) or (end == b0 and c[1] == 0.0): continue
				var inn := 1.0 if end == a0 else -1.0
				for q in int(st[2] / 1.1): k.box(_v3(st[0] + dir * (end + inn * 2.0) + sd * (-hw + 0.75 + q * 1.1), 0.088), _along(dir, 2.4, 0.012, 0.5), Color("e4e4dc"), false)
## Smooth winding roads with pavements, broken centre lines, and crossings where they meet.
func _lanes(s: Dictionary, k: Kit) -> void:
	for li in s.lanes.size():
		var l: Dictionary = s.lanes[li]
		var P: PackedVector2Array = l.pts
		var hw: float = l.w / 2.0
		var nn := PackedVector2Array()
		for i in P.size():
			var d0 := (P[i] - P[i - 1]).normalized() if i > 0 else (P[1] - P[0]).normalized()
			var d1 := (P[i + 1] - P[i]).normalized() if i < P.size() - 1 else d0
			var m := (d0 + d1).normalized().orthogonal()
			nn.append(m / maxf(m.dot(d0.orthogonal()), 0.6))
		var strip := func(i: int, a: float, b: float, t0: float, t1: float, y: float, c: Color, sol := false):
			var p0 := P[i].lerp(P[i + 1], t0); var p1 := P[i].lerp(P[i + 1], t1)
			var n0 := nn[i].lerp(nn[i + 1], t0); var n1 := nn[i].lerp(nn[i + 1], t1)
			k.quad(_v3(p0 + n0 * a, y), _v3(p1 + n1 * a, y), _v3(p1 + n1 * b, y), _v3(p0 + n0 * b, y), c, sol)
		for i in P.size() - 1:
			if W.paved(s, (P[i] + P[i + 1]) / 2, -1.0): continue # the airfield has its own surface
			strip.call(i, hw, -hw, 0.0, 1.0, 0.1, Color("454746"), true)
			strip.call(i, hw + 2.2, hw - 0.1, 0.0, 1.0, 0.05, Color("a5a397"), true)
			strip.call(i, -hw + 0.1, -hw - 2.2, 0.0, 1.0, 0.05, Color("a5a397"), true)
			for q in 3:
				var mid := P[i].lerp(P[i + 1], (q + 0.5) / 3.0)
				if W.street_gap(s, mid, li) < hw + 0.8: continue
				for e in [hw - 0.24, -hw + 0.36]: strip.call(i, e, e - 0.12, q / 3.0, (q + 1) / 3.0, 0.112, Color("d8d8d0"))
				if q == 1: strip.call(i, 0.07, -0.07, 0.37, 0.63, 0.112, Color("cfcfc6"))
				if W.street_gap(s, mid, li) < hw + 3.6: continue
				for e in [1.0, -1.0]: # kerb stones, left out at the crossings
					var ka: float = hw * e; var kb: float = (hw + 0.20) * e; strip.call(i, maxf(ka, kb), minf(ka, kb), q / 3.0, (q + 1) / 3.0, 0.175, Color("8d8b84"))
					for side in [ka, kb]:
						var t0 := q / 3.0; var t1 := (q + 1) / 3.0; var p0: Vector2 = P[i].lerp(P[i + 1], t0) + nn[i].lerp(nn[i + 1], t0) * side; var p1: Vector2 = P[i].lerp(P[i + 1], t1) + nn[i].lerp(nn[i + 1], t1) * side
						if (side == ka) == (e > 0): k.quad(_v3(p0, 0.175), _v3(p1, 0.175), _v3(p1, 0.04), _v3(p0, 0.04), Color("7c7a74"))
						else: k.quad(_v3(p1, 0.175), _v3(p0, 0.175), _v3(p0, 0.04), _v3(p1, 0.04), Color("7c7a74"))
		for e in [0, P.size() - 1]: # rounded ends for dead ends and joins
			k.cyl(_v3(P[e], 0.05), hw, 0.099, Color("454746"), Vector3.UP, 14, -1.0, true)
		var was := true
		for i in P.size() - 1: # zebra crossings just outside each junction
			var L := P[i].distance_to(P[i + 1])
			var t := 0.0
			while t < L:
				var p := P[i].lerp(P[i + 1], t / L)
				var now: bool = W.street_gap(s, p, li) < 1.6
				if now != was:
					var d := (P[i + 1] - P[i]).normalized()
					var c := p + d * (2.2 if was else -2.2)
					if W.street_gap(s, c, li) > 1.0 and not W.paved(s, c, 4.0):
						for q in int(l.w / 1.1):
							var w := c + d.orthogonal() * (-hw + 0.75 + q * 1.1)
							var o := d.orthogonal() * 0.25
							k.quad(_v3(w - d * 1.2 + o, 0.113), _v3(w + d * 1.2 + o, 0.113), _v3(w + d * 1.2 - o, 0.113), _v3(w - d * 1.2 - o, 0.113), Color("e4e4dc"))
				was = now
				t += 0.5
static func _v3(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
static func _along(d: Vector2, l: float, h: float, w: float) -> Vector3: return Vector3(l, h, w) if absf(d.x) > 0.5 else Vector3(w, h, l)

## Trees and shrubs on the lawns, kept clear of buildings, streets and the runway.
func _greenery(s: Dictionary, root: Node3D, ops: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + s.idx
	var kinds: Array = [[1, 0, 2, 2], [3, 6, 2, 3], [7, 7, 3, 2], [1, 5, 2, 1], [0, 4, 2, 0]][s.fac]
	var by := {}
	var posts: Array = []
	for i in (1700 if s.type == "base" else (900 if s.type in ["airbase", "airport"] else (26 if s.type == "post" else 420))):
		var p := Vector2(rng.randf_range(-1, 1) * (s.half.x - 6), rng.randf_range(-1, 1) * (s.half.y - 6))
		var u := W.turn(p, 4 - s.q % 4)
		if s.type == "base" and W.keep_clear(s.fac, u): continue
		if s.type in ["airbase", "airport"] and (W.paved(s, p, 16.0) or W.fields_of(s).any(func(f): var l := W.air_local(f, s.c + p); return l.y < -262.0 or W.spot(f, "heli", Vector2(-372, -110)).distance_to(u) < 75.0)): continue
		var ok := true
		ok = W.street_gap(s, p) > 3.5 and (s.type != "mansion" or p.distance_to(W.PAD) > 13.0 and not Rect2(-15, -30, 30, 18).has_point(p)) and (s.type != "post" or maxf(absf(p.x), absf(p.y)) > 25.0)
		if not ok: continue
		for b in s.buildings:
			if absf(b.lp.x - p.x) > 45 or absf(b.lp.y - p.y) > 45: continue
			var z: Array = Buildings.SIZE[b.type]
			var l = (p - b.lp).rotated(b.rot)
			if absf(l.x) < z[0] / 2.0 + 3.0 and absf(l.y) < z[1] / 2.0 + 3.0: ok = false; break
			if Geometry2D.get_closest_point_to_segment(p, b.front, b.street).distance_to(p) < 2.6: ok = false; break
		if ok: for l in s.get("lots", []): if absf((p - l.lp).rotated(l.rot).x) < l.w / 2.0 + 1.5 and absf((p - l.lp).rotated(l.rot).y) < l.d / 2.0 + 1.5: ok = false; break
		if ok and s.has("props"):
			for pr in s.props:
				if absf(pr.lp.x - p.x) > 26 or absf(pr.lp.y - p.y) > 26: continue
				var z: Array = BaseKit.F[pr.k]
				var l: Vector2 = (p - pr.lp).rotated(pr.rot)
				if absf(l.x) < z[0] / 2.0 + 1.2 and absf(l.y) < z[1] / 2.0 + 1.2: ok = false; break
		if not ok: continue
		var t: int = kinds[rng.randi() % 4]
		if not by.has(t): by[t] = []
		var sc := rng.randf_range(0.7, 1.15)
		by[t].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(p.x, 0, p.y)))
		if t in [0, 1, 3, 4, 6]:
			posts.append([Vector3(p.x, 2, p.y), 0.35 if t < 2 or t == 4 else 0.9, 4.0])
	for t in by: ops.append(_plant.bind(root, t, Terrain.buffer(by[t]), true))
	for i in range(0, posts.size(), 24): ops.append(Terrain.posts.bind(root, posts.slice(i, i + 24)))

## Trees near by are whole models; far off they are flat pictures. near: this ground may be walked on.
const NEAR := [32.0, 56.0, 88.0, 130.0]
const PATCH := 128.0 / 3.0 # trees are shown and hidden a patch at a time
static func _plant(root: Node3D, t: int, buf: PackedFloat32Array, near: bool, grid := true) -> void:
	if not near: _many(root, Terrain.cards.get(t, Terrain.tree_meshes[t]), buf, false); return
	if grid and t in [2, 3, 4, 6]: _many(root, Terrain.tree_meshes[t], buf, true); return # few and simple: cheaper as one piece
	var by := {}
	for i in range(0, buf.size(), 12):
		var c := Vector2i(floori(buf[i + 3] / PATCH), floori(buf[i + 11] / PATCH))
		if not by.has(c): by[c] = PackedFloat32Array()
		by[c].append_array(buf.slice(i, i + 12))
	var d: float = NEAR[Look.quality]; var flat := Terrain.cards.has(t); var lo := INF; var hi := -INF
	if flat and grid: # the flat trees are one piece, and card.gdshader leaves out the patches that stand here in full
		for i in range(7, buf.size(), 12): lo = minf(lo, buf[i]); hi = maxf(hi, buf[i])
		var f := _many(root, Terrain.cards[t], buf, Look.quality > 0); f.set_instance_shader_parameter("swap", Vector2(d, (lo + hi) * 0.5))
	for c in by:
		var n := _many(root, Terrain.tree_meshes[t], by[c], true)
		if flat and not grid: n.visibility_range_end = d; n.visibility_range_end_margin = 3.0; var f := _many(root, Terrain.cards[t], by[c], Look.quality > 0); f.visibility_range_begin = d; f.visibility_range_begin_margin = 3.0
		elif flat:
			n.visibility_range_end = d; n.custom_aabb = AABB(Vector3(c.x * PATCH - 7.0, lo - 26.0, c.y * PATCH - 7.0), Vector3(PATCH + 14.0, hi - lo + 52.0, PATCH + 14.0))
		elif t in [2, 5, 7, 10, 11]: n.visibility_range_end = d * (1.0 if t == 10 else 2.4); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if t in [2, 11] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _many(root: Node3D, m: Mesh, buf: PackedFloat32Array, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = buf.size() / 12; mm.buffer = buf
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi); return mi

## The air station and the airport: fence, runways, helipads, lamps, and for the airport its airliners.
func _air_extra(s: Dictionary, k: Kit, root: Array, ops: Array) -> void:
	var h: Vector2 = s.half; var q: int = s.q; var wire: Array = []
	for side in 4:
		var hor := side < 2; var L: float = h.x if hor else h.y; var at: float = (h.y if hor else h.x) * (1 if side % 2 else -1); var x := -L
		while x < L:
			var m := x + 5.0; var c := Vector3(m, 1.3, at) if hor else Vector3(at, 1.3, m); x += 10.0
			if s.gates.any(func(g): return g.distance_to(Vector2(c.x, c.z)) < 12.0): continue
			Fort.wall(k, Transform3D(Basis(Vector3.UP, 0.0 if hor else PI / 2), Vector3(c.x, 0, c.z))); wire.append(Transform3D(Basis(Vector3.UP, 0.0 if hor else PI / 2), Vector3(c.x, 3.12, c.z)))
	_wire(root, ops, wire)
	for g in s.gates:
		var ax := Vector2(0, 1) if absf(g.x) > absf(g.y) - 1.0 and absf(absf(g.x) - h.x) < 1.0 else Vector2(1, 0)
		for e in [-9.0, 9.0]:
			var c := Vector3(g.x + ax.x * e, 2.0, g.y + ax.y * e)
			if s.type != "airbase": k.box(c, Vector3(2.6, 4.0, 2.6), Color("e7ebee")); k.box(c + Vector3(0, 2.2, 0), Vector3(3.2, 0.3, 3.2), Color("2367b0"))
			_flag(k, root, c + Vector3(0, 2, 0), s.fac, 5.0)
		if s.type == "airbase": _gate(s, k, root, ops, g)
		var tx: String = s.name.to_upper(); var gp: Vector2 = g
		root[1].append(func():
			var n := Node3D.new(); n.position = Vector3(gp.x, 6.6, gp.y); n.rotation.y = 0.0 if ax.x > 0 else PI / 2; root[0].add_child(n)
			var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(17.0, 1.7, 0.3); b.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("26303a"); b.material_override = mt; n.add_child(b)
			for o in [0.0, PI]: var l := Label3D.new(); l.text = tx; l.font_size = 96; l.pixel_size = 0.0098; l.outline_size = 0; l.double_sided = false; l.position = Vector3(0, 0, 0.17 * cos(o)); l.rotation.y = o; n.add_child(l))
	for f in W.fields_of(s):
		var put := func(p: Vector2, y: float, sz: Vector3, col: Color, sol := false):
			var r := W.in_base(f, "air", p); k.box(Vector3(r.x, y, r.y), Vector3(sz.z, sz.y, sz.x) if W.base_turn(f, "air", q) % 2 else sz, col, sol)
		_airfield({"fac": f}, put, root)
		if f == 6: continue
		for i in 5: # helipads
			for e in [[0.0, 0.0, 18.0, 18.0, Color("5b5d5b"), 0.075, 0.05], [0.0, 0.0, 1.0, 8.0, Color("e4e4dc"), 0.11, 0.02], [-3.0, 0.0, 1.0, 8.0, Color("e4e4dc"), 0.112, 0.02], [3.0, 0.0, 1.0, 8.0, Color("e4e4dc"), 0.112, 0.02]]:
				if e[0] == 0.0 and e[2] == 1.0: e = [0.0, 0.0, 5.0, 1.0, e[4], 0.111, 0.02]
				var r := W.in_base(f, "heli", Vector2(-420.0 + i * 24 + e[0], -110 + e[1])); k.box(Vector3(r.x, e[5], r.y), Vector3(e[3], e[6], e[2]) if W.base_turn(f, "heli", q) % 2 else Vector3(e[2], e[6], e[3]), e[4], e[2] == 18.0)
	for li in s.lanes.size():
		var P: PackedVector2Array = s.lanes[li].pts; var next := 12.0; var side := 1.0
		for i in P.size() - 1:
			next -= P[i].distance_to(P[i + 1])
			var p: Vector2 = P[i + 1] + (P[i + 1] - P[i]).normalized().orthogonal() * side * (s.lanes[li].w / 2 + 2.7)
			if next > 0 or W.street_gap(s, p) < 1.5 or W.paved(s, p, 6.0) or s.buildings.any(func(b): return Geometry2D.get_closest_point_to_segment(p, b.front, b.street).distance_to(p) < 2.5): continue
			next = 44.0; side = -side
			k.cyl(Vector3(p.x, 3, p.y), 0.08, 6, Color("6b7073"), Vector3.UP, 6); k.box(Vector3(p.x, 6, p.y), Vector3(0.9, 0.15, 0.5), Color("fff1cf80"), false); _lamp(root, Vector3(p.x, 5.6, p.y), false, 18)
	_gear(s, root, ops)
	var pr := RandomNumberGenerator.new(); pr.seed = 61 + s.idx
	for o in s.props:
		if o.k != "parking": continue
		var t := Transform3D(Basis(Vector3.UP, o.rot), Vector3(o.lp.x, 0.09, o.lp.y))
		for i in 9: if pr.randf() < (0.2 if s.type == "airport" else 0.4): ops.append(_parked.bind(root[0], t * Transform3D(Basis(Vector3.UP, PI if pr.randf() < 0.3 else 0.0), Vector3(-11.55 + i * 2.9, 0, -3.1)), ["Hopper", "Marlowe Estate", "Pip", "Volta", "Kestrel 600", "Regent", "Ridgeback", "Taxi"][pr.randi() % 8], 105.0))
	if s.type != "airport": return
	for e in [["Island airliner", -185.0, -211.0, PI], ["Island airliner", -150.0, -211.0, PI], ["Wren two-seater", 300.0, -252.0, 0.4], ["Wren two-seater", 330.0, -252.0, 0.4], ["Wren two-seater", 430.0, -240.0, -0.5]]:
		var p := W.in_base(7, "air", Vector2(e[1], e[2]))
		ops.append(func(): Vehicle.warm(e[0], 0); _parked(root[0], Transform3D(Basis(Vector3.UP, e[3]), Vector3(p.x, 0.12, p.y)), e[0], 1400.0) if Vehicle.is_ready(e[0]) else null)
	for x in [-181.8, -146.8]: # steps up to the airliners' doors, and trains of luggage carts
		var p := W.in_base(7, "air", Vector2(x, -201.5))
		for i in 7: k.box(Vector3(p.x + 0.7 + i * 0.45, 0.2 + (6 - i) * 0.16, p.y), Vector3(0.45, 0.24 + (6 - i) * 0.32, 1.3), Color("e2e6e8") if i % 2 else Color("cfd5d8"))
	for t in [[-165.0, -196.0], [70.0, -198.0], [130.0, -200.0]]:
		var p := W.in_base(7, "air", Vector2(t[0], t[1]))
		for i in 4:
			var c := Vector3(p.x + i * 2.7, 0, p.y); var first: bool = i == 0
			k.box(c + Vector3(0, 0.55, 0), Vector3(2.0, 0.5, 1.3), Color("e0b52e") if first else Color("7d8488"))
			for w in [Vector3(-0.7, 0.27, 0.6), Vector3(0.7, 0.27, 0.6), Vector3(-0.7, 0.27, -0.6), Vector3(0.7, 0.27, -0.6)]: k.cyl(c + w, 0.25, 0.16, Color("1c1d1e"), Vector3.BACK, 8)
			if first: k.box(c + Vector3(0.5, 1.2, 0), Vector3(0.8, 0.8, 1.2), Color("e0b52e"))
			else: for j in 3: k.box(c + Vector3(-0.6 + j * 0.6, 1.0, -0.2 + (j % 2) * 0.4), Vector3(0.5, 0.4 + 0.1 * j, 0.7), [Color("8c2f39"), Color("2f4f6f"), Color("3d5a3a")][(i + j) % 3], false)

## Coils of wire on top of a wall, in lengths that are skipped when they are far off.
func _wire(root: Array, ops: Array, at: Array) -> void:
	var by := {}
	for t in at:
		var c := Vector2i(floori(t.origin.x / 60.0), floori(t.origin.z / 60.0))
		if not by.has(c): by[c] = []
		for x in [-2.5, 2.5]: by[c].append(t * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
	for c in by: ops.append(func(): var n := _many(root[0], Fort.coil(), Terrain.buffer(by[c]), false); n.visibility_range_end = 110.0)

## A way into a base: pillars and folded gates, the guard post beside the road with its barrier up, and concrete blocks outside.
func _gate(s: Dictionary, k: Kit, root: Array, ops: Array, g: Vector2) -> void:
	var out := g.normalized(); var side := out.orthogonal(); var put := func(along: float, over: float) -> Vector3: var p := g + out * along + side * over; return Vector3(p.x, 0, p.y)
	Fort.gate(k, Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(g.x, 0, g.y)), s.fac)
	if not s.gates.any(func(q): return q.distance_to(g) < 5.0): return # no road here
	for e in [-1.0, 1.0]: _lamp(root, put.call(0.0, e * 7.2) + Vector3(0, 4.6, 0), false, 17.0)
	for e in [1.0, -1.0]:
		var p: Vector3 = put.call(-15.0, e * 14.2)
		if s.buildings.any(func(b): return b.lp.distance_to(Vector2(p.x, p.z)) < 6.0 + Vector2(Buildings.SIZE[b.type][0], Buildings.SIZE[b.type][1]).length() / 2.0) or s.get("props", []).any(func(o): return o.lp.distance_to(Vector2(p.x, p.z)) < 5.0 + Vector2(BaseKit.F[o.k][0], BaseKit.F[o.k][1]).length() / 2.0): continue
		var to: Vector2 = -side * e
		k.box(p + Vector3(0, 0.03, 0), Vector3(8.0, 0.1, 8.0), Color("85867f"), false)
		ops.append(func(): var n := Outpost.post(); n.position = p + Vector3(0, 0.05, 0); n.rotation.y = atan2(to.y, -to.x); root[0].add_child(n))
		break
	for e in [-1.0, 1.0]:
		for i in 5: var p: Vector3 = put.call(4.0 + i * 1.75, e * (10.4 + (i % 2) * 0.12)); ops.append(func(): var b := Outpost.barrier(); b.position = p + Vector3(0, W.height(Vector2(s.c.x + p.x, s.c.y + p.z)) - s.h - 0.02, 0); b.rotation.y = atan2(-out.y, out.x) + 0.05 * sin(i * 2.3); root[0].add_child(b))

func _base_extra(s: Dictionary, k: Kit, root: Array, ops: Array) -> void:
	var h: Vector2 = s.half
	var wire: Array = []
	# perimeter fence with a gap at each gate
	for side in 4:
		var hor := side < 2
		var L: float = h.x if hor else h.y
		var at: float = (h.y if hor else h.x) * (1 if side % 2 else -1)
		var t := -L
		while t < L:
			var m := t + 5.0
			if absf(m) > 12:
				var c := Vector3(m, 1.3, at) if hor else Vector3(at, 1.3, m)
				Fort.wall(k, Transform3D(Basis(Vector3.UP, 0.0 if hor else PI / 2), Vector3(c.x, 0, c.z))); wire.append(Transform3D(Basis(Vector3.UP, 0.0 if hor else PI / 2), Vector3(c.x, 3.12, c.z)))
			t += 10.0
		for g in [-9.0, 9.0]:
			var c := Vector3(g, 2.0, at) if hor else Vector3(at, 2.0, g)
			_flag(k, root, c + Vector3(0, 2, 0), s.fac, 5.0)
		_gate(s, k, root, ops, Vector2(0, at) if hor else Vector2(at, 0))
	_wire(root, ops, wire)
	var q: int = s.q
	var put := func(p: Vector2, y: float, sz: Vector3, col: Color, sol := false):
		var part := "heli" if p.y == -110 else ("core" if p.y == 60 else "air")
		var r := W.in_base(s.fac, part, p)
		k.box(Vector3(r.x, y, r.y), Vector3(sz.z, sz.y, sz.x) if W.base_turn(s.fac, part, q) % 2 else sz, col, sol)
	_airfield(s, put, root)
	for i in 5: put.call(Vector2(-420.0 + i * 24, -110), 0.075, Vector3(18, 0.05, 18), Color("5b5d5b"), true); put.call(Vector2(-420.0 + i * 24, -110), 0.11, Vector3(1.0, 0.02, 8), Color("e4e4dc")); put.call(Vector2(-423.0 + i * 24, -110), 0.11, Vector3(1.0, 0.02, 8), Color("e4e4dc")) ; put.call(Vector2(-421.5 + i * 24, -110), 0.11, Vector3(3, 0.02, 1.0), Color("e4e4dc"))
	put.call(Vector2(-105, 60), 0.075, Vector3(110, 0.05, 30), Color("565856"), true)
	var fp := W.in_base(s.fac, "core", Vector2(-20, -24))
	_flag(k, root, Vector3(fp.x, 0, fp.y), s.fac, 14.0)
	# street lamps along every road, kept out of junctions and doorways
	for li in s.lanes.size():
		var P: PackedVector2Array = s.lanes[li].pts
		var next := 18.0
		var side := 1.0
		for i in P.size() - 1:
			next -= P[i].distance_to(P[i + 1])
			if next > 0: continue
			var p: Vector2 = P[i + 1] + (P[i + 1] - P[i]).normalized().orthogonal() * side * (s.lanes[li].w / 2 + 2.7)
			var ok: bool = W.street_gap(s, p) > 1.5 and not W.paved(s, p, 6.0)
			for bd in s.buildings: if Geometry2D.get_closest_point_to_segment(p, bd.front, bd.street).distance_to(p) < 2.5: ok = false; break
			if not ok: continue
			next = 46.0
			side = -side
			k.cyl(Vector3(p.x, 3, p.y), 0.08, 6, Color("6b7073"), Vector3.UP, 6)
			k.box(Vector3(p.x, 6, p.y), Vector3(0.9, 0.15, 0.5), Color("fff1cf80"), false)
			_lamp(root, Vector3(p.x, 5.6, p.y), false, 18)
	_gear(s, root, ops)
	for i in 12:
		var p := W.in_base(s.fac, "range", Vector2(-207.0 + (i % 6) * 7.0, 60.0 + (i / 6) * 45.0))
		k.box(Vector3(p.x, 0.5, p.y), Vector3(0.1, 1.0, 0.1), Color("5a4634"))
		k.box(Vector3(p.x, 1.4, p.y), Vector3(0.6, 0.9, 0.6) , Color("e8e4da"))
		k.box(Vector3(p.x, 1.4, p.y), Vector3(0.3, 0.45, 0.64) if W.base_turn(s.fac, "range", q) % 2 == 0 else Vector3(0.64, 0.45, 0.3), Color("c0392b"), false)

## Runway with numbers and lights, taxiway Alpha with its lines and signs, the apron, a windsock and glide lights.
func _airfield(s: Dictionary, put: Callable, root: Array) -> void:
	var white := Color("e4e4dc"); var yel := Color("e0b52e"); var Y := 0.122
	var AR: Array = W.air_rects(s.fac)
	for i in AR.size():
		var a: Rect2 = AR[i]
		put.call(a.get_center(), 0.09, Vector3(a.size.x, 0.05, a.size.y), Color("3b3d3e") if i == 0 else (Color("6a6c69") if i >= 6 else Color("4a4c4b")), true)
	for i in 21: put.call(Vector2(-400 + i * 40, -330), Y, Vector3(20, 0.012, 0.9), white)
	for y in [-309.2, -350.8]: put.call(Vector2(0, y), Y, Vector3(1010, 0.012, 0.8), white)
	for e in [-1.0, 1.0]:
		for j in 12: put.call(Vector2(e * 495, -348.0 + j * 3.27), Y, Vector3(22, 0.012, 1.7), white)
		for o in [-9.0, 9.0]: put.call(Vector2(e * 380, -330 + o), Y, Vector3(36, 0.012, 5), white) # where to touch down
		for o in [-13.0, -9.0, 9.0, 13.0]: put.call(Vector2(e * 300, -330 + o), Y, Vector3(20, 0.012, 1.6), white)
		var d: Vector2 = W.in_base(s.fac, "air", Vector2(-e, 0)) - W.in_base(s.fac, "air", Vector2.ZERO)
		_digits(put, Atc.runway_no(Atc.heading(d)), Vector2(e * 466, -330), -e, white)
	# taxiway lines
	put.call(Vector2(0, -280), Y, Vector3(940, 0.012, 0.35), yel)
	for x in [-470.0, -250.0, 250.0, 470.0]:
		put.call(Vector2(x, -299), Y, Vector3(0.35, 0.012, 38), yel)
		for q in [[-302.6, 0], [-301.8, 0], [-301.0, 1], [-300.2, 1]]: # hold line: solid towards you, broken on the runway side
			if q[1] == 1: put.call(Vector2(x, q[0]), Y + 0.002, Vector3(15.6, 0.012, 0.35), yel)
			else: for w in 8: put.call(Vector2(x - 7.0 + w * 2, q[0]), Y + 0.002, Vector3(1.1, 0.012, 0.35), yel)
		_sign(s, root, Vector2(x + 11, -296), "A  RUNWAY", Color("b3261e"), Color.WHITE)
	for i in (8 if s.fac < 7 else 0):
		var hx: float = -190.0 + i * 46 if i < 4 else 52.0 + (i - 4) * 46
		put.call(Vector2(hx, -260), Y, Vector3(0.3, 0.012, 38), yel)
	for x in [-222.0, 222.0]: _sign(s, root, Vector2(x, -268), "A", Color("1b1c1d"), Color("ffd23a"))
	# lights: white by the runway, blue by the taxiway, green and red at the ends
	for i in 26:
		for y in [-306.8, -353.2]:
			var lx := -500.0 + i * 40
			if y > -310 and (absf(absf(lx) - 250) < 9 or absf(absf(lx) - 470) < 9): continue
			put.call(Vector2(lx, y), 0.22, Vector3(0.3, 0.3, 0.3), Color("fff4d880"))
	for i in 32:
		var lx := -465.0 + i * 30
		put.call(Vector2(lx, -271.0 if absf(lx) > 217 else -289.0), 0.22, Vector3(0.26, 0.3, 0.26), Color("2f6bff80"))
		if absf(absf(lx) - 250) > 10 and absf(absf(lx) - 470) > 10: put.call(Vector2(lx, -289.0), 0.22, Vector3(0.26, 0.3, 0.26), Color("2f6bff80"))
	for e in [-1.0, 1.0]: for j in 9: put.call(Vector2(e * 513, -350.0 + j * 5), 0.22, Vector3(0.3, 0.3, 0.3), Color("37d06080"))
	var sp: Vector2 = W.in_base(s.fac, "air", Vector2(-330, -366))
	root[1].append(_windsock.bind(root[0], Vector3(sp.x, 0, sp.y)))
	for e in [-1.0, 1.0]: root[1].append(_papi.bind(root[0], s, e))

const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
## Painted numbers, 10 m tall, read by a pilot travelling towards +x (way 1) or -x (way -1).
func _digits(put: Callable, t: String, at: Vector2, way: float, c: Color) -> void:
	for i in t.length():
		var m := at + Vector2(0, (i - 0.5) * 8.0 * way)
		for g in SEG[t[i]]:
			var o: Array = {"a": [0, 4.6, 5, 1], "g": [0, 0, 5, 1], "d": [0, -4.6, 5, 1], "f": [-2.1, 2.3, 1, 5], "b": [2.1, 2.3, 1, 5], "e": [-2.1, -2.3, 1, 5], "c": [2.1, -2.3, 1, 5]}[g]
			put.call(m + Vector2(o[1], o[0]) * way, 0.124, Vector3(o[3], 0.012, o[2]), c)

func _sign(s: Dictionary, root: Array, at: Vector2, t: String, bg: Color, fg: Color) -> void:
	var p: Vector2 = W.in_base(s.fac, "air", at)
	var away: Vector2 = W.in_base(s.fac, "air", at + Vector2(0, 1)) - p
	root[1].append(func():
		var l := Label3D.new(); l.text = " %s " % t; l.font_size = 96; l.pixel_size = 0.009; l.modulate = fg; l.outline_size = 0; l.double_sided = true
		var q := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.62 * t.length() * 0.75 + 0.7, 1.05, 0.12); q.mesh = m
		var mt := StandardMaterial3D.new(); mt.albedo_color = bg; q.material_override = mt
		var n := Node3D.new(); n.position = Vector3(p.x, 0.85, p.y); n.rotation.y = atan2(away.x, away.y); root[0].add_child(n); n.add_child(q); l.position.z = 0.07; n.add_child(l))

var socks: Array = []
func _windsock(root: Node3D, p: Vector3) -> void:
	var k := Kit.new(); k.cyl(Vector3(0, 3, 0), 0.07, 6, Color("d8dadb"), Vector3.UP, 6)
	var a := MeshInstance3D.new(); a.mesh = k.mesh(); a.position = p; root.add_child(a)
	var c := Kit.new()
	for i in 5: c.cyl(Vector3(0, 0, 0.35 + i * 0.7), 0.42 - i * 0.05, 0.7, Color("e8622a") if i % 2 == 0 else Color("efeee8"), Vector3.BACK, 8, 0.37 - i * 0.05)
	var n := MeshInstance3D.new(); n.mesh = c.mesh(); n.position = p + Vector3(0, 5.9, 0); root.add_child(n)
	socks.append(n)

## Four lights beside the touchdown point: two white and two red means you are on the right path down.
var papis: Array = []
func _papi(root: Node3D, s: Dictionary, e: float) -> void:
	var l: Array = []
	for i in 4:
		var p: Vector2 = W.in_base(s.fac, "air", Vector2(e * 380, -330 + e * (30 + i * 5)))
		var n := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(1.6, 0.9, 1.6); n.mesh = m
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; n.material_override = mt
		n.position = Vector3(p.x, 0.6, p.y); root.add_child(n); l.append(n)
	papis.append(l)

## Everything that stands about outside, grouped into tiles so far-off groups are not drawn.
func _gear(s: Dictionary, root: Array, ops: Array) -> void:
	var tiles := {}
	var pr := RandomNumberGenerator.new()
	pr.seed = 77 + s.idx
	for o in s.props:
		var big: bool = BaseKit.F[o.k][0] >= 4 and o.k != "hedge" # small gear is drawn only fairly close
		var cell = (o.lp / (210.0 if big else 90.0)).floor()
		var key := Vector3i(int(cell.x), int(cell.y), int(big))
		if not tiles.has(key): tiles[key] = Kit.new()
		tiles[key].xf = Transform3D(Basis(Vector3.UP, o.rot), Vector3(o.lp.x, 0, o.lp.y))
		BaseKit.draw(tiles[key], o.k, s.fac, pr)
	for key in tiles:
		ops.append(func(): _mesh(tiles[key], root[0]).visibility_range_end = 1100.0 if key.z == 1 else 260.0)

func _town_extra(s: Dictionary, k: Kit, root: Array, ops: Array) -> void:
	_gear(s, root, ops)
	var n := 0
	for o in s.props:
		if o.k != "lamp": continue
		n += 1
		if n % 2: _lamp(root, Vector3(o.lp.x, 4.6, o.lp.y), false, 17)
	var pave := Color("a5a397")
	for l in s.lanes: # wide paving in front of the shops
		if l.zone != "main": continue
		for i in l.pts.size() - 1:
			var a: Vector2 = l.pts[i]; var b: Vector2 = l.pts[i + 1]
			if ((a + b) / 2).length() > 116.0: continue
			var d := (b - a).normalized(); var o := d.orthogonal(); var u := d * 0.5
			for q in [[1.0, 0.0], [-1.0, 0.0]]:
				var x0: float = l.w / 2.0 + 2.0; var x1: float = l.w / 2.0 + 5.0
				if q[0] > 0: k.quad(_v3(a - u + o * x1, 0.036), _v3(b + u + o * x1, 0.036), _v3(b + u + o * x0, 0.036), _v3(a - u + o * x0, 0.036), pave, true)
				else: k.quad(_v3(a - u - o * x0, 0.036), _v3(b + u - o * x0, 0.036), _v3(b + u - o * x1, 0.036), _v3(a - u - o * x1, 0.036), pave, true)
	var parked: Array = []
	var pr := RandomNumberGenerator.new(); pr.seed = 40 + s.idx
	for o in s.props:
		if o.k != "parking": continue
		var t := Transform3D(Basis(Vector3.UP, o.rot), Vector3(o.lp.x, 0.09, o.lp.y))
		for x in [-9.0, 9.0]: k.xf = t; k.box(Vector3(x, -0.02, 8.4), Vector3(5.0, 0.12, 5.6), Color("505251")) # way in and way out
		k.xf = Transform3D.IDENTITY
		for i in 9: if pr.randf() < 0.5: parked.append(t * Transform3D(Basis(Vector3.UP, PI if pr.randf() < 0.3 else 0.0), Vector3(-11.55 + i * 2.9, 0, -3.1)))
	var tiles := {}
	for l in s.lots:
		var key: Vector2 = (l.lp / 100.0).floor()
		if not tiles.has(key): tiles[key] = Kit.new()
		var t := Transform3D(Basis(Vector3.UP, l.rot), Vector3(l.lp.x, 0, l.lp.y))
		tiles[key].xf = t
		_garden(tiles[key], l)
		if l.car: parked.append(t * Transform3D(Basis(Vector3.UP, 0.0 if l.seed % 3 else PI), Vector3(l.side * (l.w / 2.0 - 2.1), 0.07, l.d / 2.0 - 5.2)))
	for key in tiles: ops.append(func(): _mesh(tiles[key], root[0]).visibility_range_end = 420.0)
	for t in parked: ops.append(_parked.bind(root[0], t, ["Hopper", "Marlowe Estate", "Pip", "Volta", "Drover", "Ridgeback", "Hopper", "Cielo Spyder", "Regent", "Hopper RS"][pr.randi() % 10]))

## A front garden with a path and a drive, and a fenced garden behind. Local z points to the road.
func _garden(k: Kit, l: Dictionary) -> void:
	var r := RandomNumberGenerator.new(); r.seed = l.seed
	var w: float = l.w; var d: float = l.d; var side: float = l.side
	var zf := d / 2.0 - 0.3; var dx := side * (w / 2.0 - 2.1)
	k.quad(Vector3(-w / 2, 0.02, -d / 2), Vector3(w / 2, 0.02, -d / 2), Vector3(w / 2, 0.02, d / 2), Vector3(-w / 2, 0.02, d / 2), [Color("567a38"), Color("5e803d"), Color("4e7035")][r.randi() % 3])
	k.box(Vector3(dx, 0.02, d / 2.0 - 4.6 + l.far / 2.0), Vector3(3.2, 0.09, 11.0 + l.far), Color("8f8d86")) # drive, over the pavement's edge
	var st := r.randi() % 4
	var piece := func(a: float, b: float): # low front boundary, open at the path and the drive
		if b - a < 0.4: return
		var c := Vector3((a + b) / 2, 0, zf); var L := b - a
		match st:
			0: k.box(c + Vector3(0, 0.5, 0), Vector3(L, 1.0, 0.55), Color("4f7a3c"))
			1:
				for i in int(L / 0.32): k.box(Vector3(a + 0.16 + i * 0.32, 0.45, zf), Vector3(0.13, 0.9, 0.04), Color("f0ece0"), false)
				k.box(c + Vector3(0, 0.62, -0.03), Vector3(L, 0.08, 0.05), Color("f0ece0")); k.box(c + Vector3(0, 0.28, -0.03), Vector3(L, 0.08, 0.05), Color("f0ece0"))
			2: k.box(c + Vector3(0, 0.38, 0), Vector3(L, 0.76, 0.24), Color("a4573f")); k.box(c + Vector3(0, 0.79, 0), Vector3(L, 0.07, 0.32), Color("cfc9b8"), false)
	var cuts := [[l.door - 0.95, l.door + 0.95], [dx - 1.7, dx + 1.7]]
	cuts.sort_custom(func(a, b): return a[0] < b[0])
	piece.call(-w / 2 + 0.1, cuts[0][0]); piece.call(cuts[0][1], cuts[1][0]); piece.call(cuts[1][1], w / 2 - 0.1)
	var wood: Color = [Color("8f6b45"), Color("7a5c40"), Color("a08a68")][r.randi() % 3]
	var zb := -d / 2 + 0.15; var bl := 9.0 # back garden fence
	k.box(Vector3(0, 0.85, zb), Vector3(w - 0.2, 1.7, 0.08), wood)
	for sx in [-1.0, 1.0]:
		k.box(Vector3(sx * (w / 2 - 0.12), 0.85, zb + bl / 2), Vector3(0.08, 1.7, bl), wood)
		for i in 4: k.box(Vector3(sx * (w / 2 - 0.12), 0.95, zb + i * bl / 3.0), Vector3(0.16, 1.9, 0.16), wood.darkened(0.2), false)
	k.box(Vector3(0, 0.03, zb + bl - 1.6), Vector3(w * 0.5, 0.06, 2.6), Color("b5ae9d"), false) # patio
	k.box(Vector3(side * (w / 2 - 2.0), 1.05, zb + 1.7), Vector3(2.4, 2.1, 2.0), wood.lightened(0.1)); k.taper(Vector3(side * (w / 2 - 2.0), 2.35, zb + 1.7), Vector3(2.8, 0.6, 2.4), Vector2(1, 0.1), Color("4b4f55"))
	match r.randi() % 4:
		0: # trampoline
			k.cyl(Vector3(-side * w * 0.22, 0.75, zb + 3.2), 1.5, 0.08, Color("23292c"), Vector3.UP, 14, -1, true); k.cyl(Vector3(-side * w * 0.22, 0.75, zb + 3.2), 1.7, 0.06, Color("2f5da8"), Vector3.UP, 14)
			for i in 6: var q := Vector2.from_angle(TAU * i / 6.0) * 1.5; k.box(Vector3(-side * w * 0.22 + q.x, 0.37, zb + 3.2 + q.y), Vector3(0.06, 0.74, 0.06), Color("8d949a"), false)
		1: # vegetable patch
			k.box(Vector3(-side * w * 0.2, 0.06, zb + 2.4), Vector3(4.2, 0.12, 2.6), Color("5a4634"), false)
			for i in 15: k.taper(Vector3(-side * w * 0.2 - 1.7 + (i % 5) * 0.85, 0.25, zb + 1.6 + (i / 5) * 0.8), Vector3(0.4, 0.35, 0.4), Vector2(0.4, 0.4), [Color("5a8a45"), Color("7a9a40"), Color("c8553d")][i / 5], false)
		2: BaseKit._tree(k, Vector3(-side * w * 0.25, 0, zb + 2.8), r, false)
		3: # paddling pool and a washing line
			k.cyl(Vector3(-side * w * 0.2, 0.22, zb + 3.0), 1.3, 0.44, Color("4a90c8"), Vector3.UP, 14, 1.35, true); k.cyl(Vector3(-side * w * 0.2, 0.45, zb + 3.0), 1.2, 0.02, Color("9fd3ea"), Vector3.UP, 14)
	if r.randf() < 0.5: BaseKit._tree(k, Vector3(-side * (w / 2 - 1.6), 0, d / 2 - 3.0), r, false)
	for i in 4: k.taper(Vector3(l.door + (1.5 + i * 0.7) * (-side), 0.3, d / 2 - 4.7), Vector3(0.6, 0.55, 0.6), Vector2(0.5, 0.5), [Color("c8553d"), Color("5a8a45"), Color("d9b23c"), Color("9a5fa0")][r.randi() % 4], false)
	k.box(Vector3(dx - side * 2.1, 0.55, d / 2 - 1.0), Vector3(0.6, 1.1, 0.6), Color("33503f"))

var parked: Array = []
## Where a parked car changes from one version to the next.
func _reach(e: Array) -> void:
	var r := Vehicle.steps(e[4]); var l: Array = e[2]; var b := minf(r.y, e[3])
	for q in e[1].get_children(): q.visibility_range_end = r.x
	l[0].visibility_range_begin = r.x; l[0].visibility_range_end = b; l[1].visibility_range_begin = b; l[1].visibility_range_end = e[3] + 1.0; l[2].visibility_range_end = r.x
func reach() -> void: for e in parked: if is_instance_valid(e[0]): _reach(e)
static var still := {}
## A parked car that belongs to somebody in town: only for show, but solid.
func _parked(root: Node3D, t: Transform3D, model: String, far := 170.0) -> void:
	if not Vehicle.is_ready(model): model = "Hopper"
	Vehicle.warm(model, 0)
	var n := StaticBody3D.new(); n.transform = t
	var ms: Dictionary = Vehicle.meshes[Vehicle.key(model, 0)]; var light: bool = ms.hull.size() > 2
	if not still.has(model): # one mesh for the whole car, with a surface for each material. A car with light versions gets one of each
		still[model] = []
		for lv in ([0, 1] if light else [-1]):
			var by := {}
			for nm in ms:
				if nm.begins_with("k") or nm in ["sw", "flame"]: continue
				if lv >= 0 and ms[nm].size() < 3: continue
				var me: Mesh = ms[nm][2][lv] if lv >= 0 else ms[nm][0]
				for i in me.get_surface_count():
					var mt: Material = me.surface_get_material(i)
					if not by.has(mt): by[mt] = SurfaceTool.new()
					by[mt].append_from(me, i, Transform3D(Basis(), ms[nm][1]))
			var am := ArrayMesh.new()
			for mt in by: by[mt].commit(am); am.surface_set_material(am.get_surface_count() - 1, mt)
			still[model].append(am)
	if light:
		var fine := Node3D.new(); n.add_child(fine) # up close: the real pieces, without their shadows
		for nm in ms: if nm != "flame": var q := MeshInstance3D.new(); q.mesh = ms[nm][0]; q.position = ms[nm][1]; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fine.add_child(q)
		var l := []
		for i in 3: var q := MeshInstance3D.new(); q.mesh = still[model][i % 2]; n.add_child(q); l.append(q)
		l[2].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var e := [n, fine, l, far, D.VEHICLES[model].size.z]; parked.append(e); _reach(e)
	else: var mi := MeshInstance3D.new(); mi.mesh = still[model][0]; mi.visibility_range_end = far; n.add_child(mi)
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); var z: Vector3 = D.VEHICLES[model].size
	b.size = Vector3(z.x if far < 200.0 else 2.6, 1.3 if far < 200.0 else 3.0, z.z); cs.shape = b; cs.position.y = 0.75; n.add_child(cs)
	root.add_child(n)

func _checkpoint(at: Node3D, c: Dictionary) -> Array:
	var root := Node3D.new()
	root.rotation.y = -Vector2(c.dir).angle()
	var k := Kit.new()
	for s in [-1, 1]:
		var f: int = c.a if s < 0 else c.b
		var post := Outpost.post(); post.position = Vector3(s * 14, 0.02, s * 12.2); post.rotation.y = -s * PI / 2; root.add_child(post)
		for i in 6:
			var b := Outpost.barrier(); b.position = Vector3(s * (19.0 + i * 1.75), -0.02, -s * (8.2 + (i % 2) * 0.12)); b.rotation.y = 0.05 * sin(i * 2.3); root.add_child(b)
		k.box(Vector3(s * 14, -0.45, s * 12.2), Vector3(7.4, 0.88, 8.0), Color("8f938e").darkened(0.1), false)
		_flag(k, root, Vector3(s * 21, 0, s * 9.5), f)
	return [func(): _mesh(k, root); at.add_child(root)]
