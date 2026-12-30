class_name Person
extends Node3D
## Visible body for every soldier and civilian. Movement comes from the AI, the network or the player.
## Hips, chest, head, and arms and legs with two joints each. Hands reach for real places (a gun, a wheel, a brow) and the arms follow.

enum {IDLE, WALK, RUN, AIM, DOWN, CROUCH, SWIM, SIT, DRIVE, TALK, SALUTE, SLEEP, CHUTE, DANCE, CHEER, PRONE, JUMP}
## What each military's soldiers carry; most have the usual rifle and a few bring something special.
const GUNS := [["M4A1", "M4A1", "SCAR-H", "M4A1", "M249", "M24", "M4A1", "M1014"], ["AK-47", "AK-47", "M249", "AK-47", "M24", "AK-47", "SCAR-H"], ["MP5", "P90", "M24", "MP5", "SCAR-H", "MP5"],
	["M4A1", "M1014", "M4A1", "M249", "M4A1", "M24"], ["AK-47", "P90", "AK-47", "M24", "M1014", "AK-47"]]
static func gun_of(pid: String, f: int) -> String: return GUNS[f][absi(hash(pid + "gun")) % GUNS[f].size()]
const HIP := 0.92
const UP := 0.29      # shoulder to elbow
const FORE := 0.27    # elbow to hand
const THIGH := 0.44

var id := ""
var fac := -1
var target_pos := Vector3.ZERO
var target_yaw := 0.0
var anim := 0
var phase := 0.0
var parts := {}
var hitbox: Area3D
var label: Label3D
var shout: Label3D
var shout_t := 0.0
var in_vehicle := ""
var was := Vector3.INF
var ph := {}          # the pose as it is now, always moving smoothly towards the one wanted
var seed_t := 0.0
var ride: Node3D = null  # the machine they are sitting in, and which seat
var ride_seat := 0
var sat: Node3D = null
var hold := Vector2.ZERO   # which hands are on the gun
var grip := Vector2.ZERO
var palms := {}             # the hand meshes, and what shape each is in
var shaped := {"l": "relax", "r": "relax"}
var side := 0.0         # leaning, 1 right and -1 left
var busy := false       # changing a magazine
var busy_t := 0.0
var up_down := 0.0      # how high they look
var last_yaw := 0.0
var turning := 0.0
var boxed := -1         # which stance the hitbox has
var door := 1.0         # climbing in: 0 just started, 1 seated
var door_from := Transform3D.IDENTITY
func manner(h: int) -> void:
	side = [0.0, 1.0, -1.0, 0.0][h & 3]; busy = h & 4 != 0; up_down = (float(h >> 3) / 15.0 * 2.4 - 1.2) if h > 0 else 0.0
var low := 0.0           # legs stretched out, for sitting in low cars
static var cache := {}
var face: Node3D = null       # the head, from Face.head
var blink := 2.0; var shut := 0.0; var gaze := Vector2.ZERO; var aim_at := Vector2.ZERO; var glance := 0.0; var mouth := 0.0; var notice := 0.0; var swing := Vector3.ZERO; var fast := Vector3.ZERO
var real: Skeleton3D = null   # the realistic body, if they have one
var who := "man"
var fit := {}                 # their joints and size, from Soldier.skin

static func _part(key: String, fn: Callable) -> ArrayMesh:
	if not cache.has(key):
		var k := Kit.new()
		fn.call(k)
		cache[key] = k.mesh()
	return cache[key]

static func skin_of(pid: String) -> Color:
	var q: Dictionary = G.s.members.get(pid, {}) if G.s.has("members") else {}
	if q.has("look") and q.look.has("skin"): return Color(q.look.skin)
	return [Color("f0c9a4"), Color("d9a47a"), Color("a9714b"), Color("7a4c30"), Color("e6b48c")][absi(hash(pid)) % 5]

## Everything about someone's appearance: what the host has chosen, and the rest picked from their id.
static func look_of(pid: String, given: Dictionary) -> Dictionary: return Looks.of(pid, given, G.s.members[pid].fixed if G.s.has("members") and G.s.members.has(pid) else "")

func setup(pid: String, f: int, rank: int, civ := 0, nm := "", given := {}) -> void:
	process_priority = 50 # after the vehicles have moved
	for c in get_children(): c.queue_free()
	parts.clear(); ph = {}
	id = pid
	fac = f
	var h := absi(hash(pid))
	seed_t = float(h % 1000) / 10.0
	var lk := look_of(pid, given)
	var acc: Color = D.FACTIONS[f].col
	var mk := func(nm2: String, mesh: ArrayMesh, p: Vector3, parent: Node3D) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = p
		mi.visibility_range_end = 420.0
		parent.add_child(mi)
		parts[nm2] = mi
		return mi
	var hip := Node3D.new(); hip.position.y = HIP; add_child(hip); parts.hip = hip
	real = null
	_real(hip, lk, f, rank, civ, h)
	if civ == 0:
		var g: MeshInstance3D = mk.call("gun", weapon_mesh({"SCAR-H": "M4A1", "P90": "MP5", "M1014": "M4A1"}.get(gun_of(pid, f), gun_of(pid, f)), f), Vector3(0.05, 0.3, -0.3), parts.body) # plain version for far away
		g.visibility_range_begin = 28.0
		var fine := MeshInstance3D.new() # full detail up close
		fine.mesh = Gunsmith.get_mesh(gun_of(pid, f), f)
		fine.visibility_range_end = 28.0
		g.add_child(fine)
	hitbox = Area3D.new()
	hitbox.collision_layer = 4
	hitbox.collision_mask = 0
	hitbox.set_meta("person", pid)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32; cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.92
	hitbox.add_child(cs)
	add_child(hitbox)
	label = _text(nm, 40, 2.08, acc.lightened(0.3) if civ == 0 else Color("e8e8e8"), 14.0)
	shout = _text("", 46, 2.3, Color("ffe08a"), 60.0); shout.visible = false

const CAMO := ["multi", "desert", "wood", "wood", "night"]
## The realistic body. The joints are empty nodes that pose() moves, and the skeleton copies them.
func _real(hip: Node3D, lk: Dictionary, f: int, rank: int, civ: int, h: int) -> void:
	var skin := Color(lk.skin); var hair := Color(lk.hair)
	who = lk.get("body", "man"); var suit := who + "2" if lk.get("make", "own") == "own" else who; # "pack": the asset pack's own clothes, kept for comparing
	var g := Looks.worn(id, lk, rank, civ); var build: String = lk.get("build", "average") + ("" if "vest" in g else "_light"); var tall := clampf(float(lk.get("tall", 1.0)), Soldier.TALL[0], Soldier.TALL[1]); fit = Soldier.skin(suit, build, tall); var k: float = fit.k
	var at := func(n: String, p: Vector3, to: Node3D): var j := Node3D.new(); j.position = p; to.add_child(j); parts[n] = j
	at.call("body", Vector3(0, 0.05 * k, 0), hip); at.call("head", Vector3(0, 0.55 * k, 0), parts.body)
	for s in [["l", -1.0], ["r", 1.0]]:
		at.call("a" + s[0], Vector3(s[1] * (0.186 if who == "man" else 0.168) * k * lerpf(1.0, fit.chest, 0.8), 0.46 * k, -0.01), parts.body); at.call("f" + s[0], Vector3(0, -Soldier.UP * k, 0), parts["a" + s[0]]); at.call("h" + s[0], Vector3(0, -Soldier.FORE * k, 0), parts["f" + s[0]])
		at.call("l" + s[0], Vector3(s[1] * 0.095 * k * fit.hips, -0.02 * k, 0), hip); at.call("s" + s[0], Vector3(0, -Soldier.THIGH * k, 0), parts["l" + s[0]]); at.call("t" + s[0], Vector3(0, -Soldier.SHIN * k, 0), parts["s" + s[0]])
	var bare := lk.duplicate(); var hat := ""
	for x in ["helmet", "beret", "cap"]: if x in g: hat = x
	bare.under = hat; bare.masked = "mask" in g
	var wear := ["wear", "boots"]; var up := []
	if not "vest" in g: wear.append("jacket")
	if not "scarf" in g: wear.append("collar")
	if not "belt" in g: wear.append("hem")
	for x in Looks.GEAR: if x in g: (up if x in Soldier.ON_HEAD else wear).append(x)
	if hat == "helmet": up.append("helmet")
	else: up = up.filter(func(x): return x == "mask") # goggles, headset and night vision are fixed to the helmet
	if suit != who: wear.erase("hem")
	var cloth: Color = TINT[f]; var legs := Color.TRANSPARENT; var kit := Color.WHITE
	if civ == 1: cloth = Color(TOPS[h % TOPS.size()]); legs = Color(LEGS[h / 7 % LEGS.size()]); kit = Color("6b5644")
	elif civ == 2: cloth = Color("1c2a42"); legs = Color("141a26"); kit = Color("30343c")
	elif lk.get("wear", "") == "plain": cloth = Color(lk.get("top", "4a4f45")); legs = Color(lk.get("legs", "3a3a35"))
	real = Soldier.body(suit, build, tall, wear, CAMO[f], cloth, kit, skin, hair, legs); add_child(real)
	shaped = {"l": "relax", "r": "relax"}; palms = Hands.add(real, who, tall, "gloves" in g, (Color("2a2b2c") if f in [2, 4] or civ == 2 else Color("3b382f")) if "gloves" in g else skin)
	var top := Node3D.new(); top.position.y = .018 if suit == who else -.030; top.scale = Vector3.ONE * tall; parts.head.add_child(top); face = Face.head(bare); top.add_child(face)
	if suit != who and "mask" in up: # our own uniform has no mask, so it borrows the pack's, which was made for a head sitting a little higher
		up.erase("mask"); var mk := Soldier.on_head(who, ["mask"], [Soldier.material(who, false, CAMO[f], TINT[f], kit, skin, hair), Soldier.material(who, true, CAMO[f], TINT[f], kit, skin, hair)]); mk.position.y += .048; top.add_child(mk)
	if not up.is_empty(): top.add_child(Soldier.on_head(suit, up, [Soldier.material(suit, false, CAMO[f], TINT[f], kit, skin, hair), Soldier.material(suit, true, CAMO[f], TINT[f], kit, skin, hair)]))
	if hat in ["beret", "cap"]: face.add_child(Face.hat(hat, Color("141a26") if civ == 2 else (D.FACTIONS[f].col.darkened(0.62) if hat == "beret" else D.FACTIONS[f].camo.darkened(0.15)), D.FACTIONS[f].col))

const AIMED := Vector3(-0.045, 0.580, -0.385)   # the middle of a rifle held up to the eye, from the bottom of the chest
const PISTOLS := ["M9", "Glock 17", "Desert Eagle"]
const TINT := [Color.WHITE, Color.WHITE, Color(1.18, 1.08, .86), Color(.80, .98, .98), Color.WHITE] # Wind and River have the same pattern in different greens
const TOPS := ["6b2f2c", "2f4a63", "5a6048", "8a7a5c", "3a3d42", "a39a88", "4d3a52", "7d5530", "2f5a50", "9aa3a8"]
const LEGS := ["2a3547", "3c3a36", "5c5242", "1f2226", "4a4f58"]
const JOINTS := ["hip", "body", "head", "al", "fl", "hl", "ar", "fr", "hr", "ll", "sl", "tl", "lr", "sr", "tr"]
const PARENT := [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]
func _copy() -> void:
	var g := []; g.resize(15)
	for i in 15: g[i] = parts[JOINTS[i]].transform if i == 0 else g[PARENT[i]] * parts[JOINTS[i]].transform; if i != 5 and i != 8: real.set_bone_pose(i, g[i])
	for i in 2: var th: Transform3D = g[9 + i * 3]; var sh: Transform3D = g[10 + i * 3]; real.set_bone_pose(19 + i, Transform3D(Basis(th.basis.get_rotation_quaternion().slerp(sh.basis.get_rotation_quaternion(), 0.5)), sh.origin))
	for i in 2: # the sleeve keeps to the forearm; the cuff and the hand are Hands' business
		var h: Transform3D = g[5 + i * 3]; var fo: Transform3D = g[4 + i * 3]
		real.set_bone_pose(5 + i * 3, Transform3D(fo.basis * (fit.rel["lr"[i]] as Basis), h.origin)); real.set_bone_pose(17 + i, h); real.set_bone_pose(15 + i, Transform3D(Hands.cuff(h.basis, fo.basis.y), h.origin))

func _text(t: String, sz: int, y: float, c: Color, far: float) -> Label3D:
	var l := Label3D.new()
	l.text = t; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.pixel_size = 0.0022; l.font_size = sz; l.outline_size = 10; l.position.y = y; l.modulate = c; l.visibility_range_end = far
	add_child(l)
	return l

func place(p: Vector3, yaw: float) -> void:
	global_position = p; target_pos = p; target_yaw = yaw; rotation.y = yaw; was = p

func say(t: String, sec := 4.0) -> void: shout.text = t; shout.visible = true; shout_t = sec

## Bends one arm so that its hand arrives at a place in front of the chest. out: which way the elbow points.
func _reach(s: String, to: Vector3, out: Vector3) -> void:
	var a: Node3D = parts["a" + s]
	var d := to - a.position
	var k: float = fit.get("k", 1.0); var UA := Soldier.UP * k if real else UP; var FA := Soldier.FORE * k if real else FORE
	var L := clampf(d.length(), 0.12, UA + FA - 0.005)
	d = d.normalized() if d.length() > 0.01 else Vector3.DOWN
	var c := (UA * UA + L * L - FA * FA) / (2.0 * UA * L)
	var side := (out - d * out.dot(d)).normalized()
	var el := d * UA * c + side * UA * sqrt(maxf(0.0, 1.0 - c * c))
	if real:
		var hinge := side.cross(d); var bu := Soldier._along(el, hinge); a.basis = bu; parts["f" + s].basis = bu.inverse() * Soldier._along(d * L - el, hinge); return
	var ba := _hang(el, d)
	a.basis = ba
	parts["f" + s].basis = ba.inverse() * _hang(d * L - el, d)

## A turn that makes something hanging straight down point along v instead.
func _hang(v: Vector3, _d: Vector3) -> Basis:
	var y := -v.normalized()
	var x := y.cross(Vector3.FORWARD * -1.0)
	if x.length() < 0.1: x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))

var idle_t := randf() * 0.1  # since the last new pose
var walked := 0.0
func _process(dt: float) -> void:
	if is_instance_valid(ride) and in_vehicle != "": # sits exactly in the seat however the machine moves
		var seat := Transform3D(Basis.IDENTITY, ride.seat_pos(ride_seat))
		if sat != ride: sat = ride; door_from = ride.global_transform.affine_inverse() * global_transform; door = 0.0 if door_from.origin.length() < 6.0 else 1.0
		if door < 1.0: # steps up, ducks under the roof and drops into the seat
			door = minf(1.0, door + dt / 0.6); var u := smoothstep(0.0, 1.0, door); seat = Transform3D(Basis(door_from.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, u)), door_from.origin.lerp(seat.origin, u) + Vector3(0, sin(u * PI) * 0.12, 0))
		global_transform = ride.global_transform * seat; target_pos = global_position; was = global_position; target_yaw = ride._yaw()
	elif global_position.distance_squared_to(target_pos) > 400: global_position = target_pos; was = target_pos
	if in_vehicle == "": sat = null
	# moving somebody moves every joint and all their gear along, so it is only done when they really move
	if global_position.distance_squared_to(target_pos) > 0.000004: global_position = global_position.lerp(target_pos, minf(1, dt * 12))
	if (not is_instance_valid(ride) or in_vehicle == "") and (absf(angle_difference(rotation.y, target_yaw)) > 0.002 or rotation.x != 0.0 or rotation.z != 0.0): rotation = Vector3(0, lerp_angle(rotation.y, target_yaw, minf(1, dt * 10)), 0)
	if shout_t > 0: shout_t -= dt; shout.visible = shout_t > 0
	if parts.is_empty(): return
	if was == Vector3.INF: was = global_position
	walked += Vector2(global_position.x - was.x, global_position.z - was.z).length()
	was = global_position
	var cam := get_viewport().get_camera_3d()
	idle_t += dt
	if cam and not parts.has("chute") and boxed == anim: # nobody notices a pose that is a moment old far away or behind your back
		var gap := cam.global_position.distance_squared_to(global_position); var hold := 0.0
		if gap > 25.0 and not cam.is_position_in_frustum(global_position + Vector3(0, 0.9, 0)): hold = 0.12
		elif gap > 8100.0: hold = 0.06
		elif gap > 1600.0: hold = 0.03
		if idle_t < hold: return
	dt = minf(idle_t, 0.25); idle_t = 0.0; var moved := walked; walked = 0.0
	if cam and cam.global_position.distance_squared_to(global_position) > 32400 and not ph.is_empty() and anim != DOWN: return # too far away to see
	if face and cam and cam.global_position.distance_squared_to(global_position) < 200: _alive(dt, cam)
	else: notice = move_toward(notice, 0.0, dt)
	pose(dt, moved)

## Close by, faces live: they blink, look around, meet your eye and move their mouths when they talk. Long hair swings.
func _alive(dt: float, cam: Camera3D) -> void:
	var t := Time.get_ticks_msec() / 1000.0 + seed_t; var talking := shout_t > 0 or anim == TALK and sin(t * 0.55) > -0.35
	var asleep := anim in [DOWN, SLEEP]
	blink -= dt
	if blink < 0: blink = randf_range(0.25, 0.4) if randf() < 0.15 else randf_range(2.0, 6.0); shut = 1.6
	shut = maxf(0.0, shut - dt * 9.0)
	var d: Vector3 = parts.head.global_transform.affine_inverse() * cam.global_position - Vector3(0, 0.16, 0); var turn := atan2(d.x, -d.z); var far := d.length()
	var body_turn := wrapf(atan2(-(cam.global_position.x - global_position.x), -(cam.global_position.z - global_position.z)) - global_rotation.y, -PI, PI)
	var sees := far < 4.5 and far > 0.45 and absf(body_turn) < 1.25 and anim in [IDLE, TALK, SIT, WALK, CHEER] and fmod(t * 0.11, 1.0) < 0.72 # nobody stares for ever
	notice = lerpf(notice, clampf(body_turn * 0.75, -0.8, 0.8) if sees else 0.0, 1.0 - exp(-dt * 3.0))
	glance -= dt
	if glance < 0: # eyes jump from one thing to the next, they never glide
		glance = randf_range(0.5, 2.6); aim_at = Vector2(clampf(turn, -0.5, 0.5), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.35, 0.3)) + Vector2(randf_range(-0.04, 0.04), randf_range(-0.03, 0.03)) if sees and randf() < 0.8 else Vector2(randfn(0, 0.16), randfn(-0.03, 0.06)).clamp(Vector2(-0.45, -0.25), Vector2(0.45, 0.2))
		if anim == AIM: aim_at = Vector2.ZERO
	gaze = gaze.lerp(aim_at, 1.0 - exp(-dt * 28.0))
	var open := (0.12 + 0.30 * absf(sin(t * 7.1) * sin(t * 3.3 + 1.0)) + 0.12 * absf(sin(t * 11.7))) * float(sin(t * 1.9) > -0.8) if talking and not asleep else (0.10 if anim == RUN else 0.0)
	mouth = lerpf(mouth, open, 1.0 - exp(-dt * 16.0))
	var lids := 1.0 if asleep else maxf(clampf(shut, 0.0, 1.0), 0.32 if anim == AIM else 0.12)
	Face.live(face, Vector4(lids, gaze.x, gaze.y, mouth), 0.55 if anim in [CHEER, DANCE] else (0.35 if sees and far < 3.0 else 0.0))
	var hm: Array = face.get_meta("hair", [])
	if not hm.is_empty():
		var v := (global_position - fast) / maxf(dt, 0.001) if fast != Vector3.ZERO else Vector3.ZERO; fast = global_position; v = (parts.head.global_basis.inverse() * v).limit_length(6.0)
		var want := Vector3(-v.x * 0.012 + sin(phase) * 0.02 * minf(v.length(), 4.0) * 0.4 + sin(t * 1.3) * 0.004, absf(cos(phase)) * 0.004 * minf(v.length(), 4.0), maxf(0.0, -v.z) * 0.012 + sin(t * 0.9) * 0.003)
		swing = swing.lerp(want, 1.0 - exp(-dt * 7.0)); for m in hm: m.set_shader_parameter("swing", swing)

## A ram-air canopy with its lines, hung from the shoulders.
static func canopy(f: int) -> ArrayMesh:
	return _part("chute_%d" % f, func(k):
		var a: Color = D.FACTIONS[maxi(f, 0)].col; var c := Color("e6e2d4")
		for i in 9:
			var an := (i - 4) * 0.21
			k.xf = Transform3D(Basis(Vector3.BACK, -an), Vector3(sin(an) * 4.6, 1.6 + cos(an) * 4.6, 0))
			k.taper(Vector3.ZERO, Vector3(1.0, 0.26, 2.5), Vector2(0.97, 0.86), a if i % 2 == 0 else c, false)
			k.xf = Transform3D.IDENTITY
			for z in [-1.0, 1.0]:
				var to := Vector3(sin(an) * 4.5, 1.5 + cos(an) * 4.5, z); var fr := Vector3(signf(an + 0.001) * 0.2, 1.75, 0)
				if i % 2 == 0: k.cyl((to + fr) / 2, 0.012, to.distance_to(fr), Color("d8d4c6"), (to - fr).normalized(), 3))

## Crouching or lying down makes a smaller target.
func _box() -> void:
	boxed = anim; if hitbox == null: return
	var cs: CollisionShape3D = hitbox.get_child(0); var flat := anim in [PRONE, DOWN, SLEEP]; var h := 1.25 if anim == CROUCH else 1.8
	(cs.shape as CapsuleShape3D).height = h; cs.position = Vector3(0, 0.30, 0) if flat else Vector3(0, h * 0.5 + 0.02, 0); cs.rotation = Vector3(PI / 2, 0, 0) if flat else Vector3.ZERO

## One leg's part in a step. p: 0 the leg swings past the other, a quarter turn later its heel lands, half a turn after that its toes push off. Gives thigh, knee and foot.
static func _step(p: float, run: bool) -> Vector3:
	var land := exp(-pow(angle_difference(PI * 0.5 + 0.6, p) / 0.5, 2.0)); var heel := exp(-pow(angle_difference(PI * 0.5 - 0.05, p) / 0.4, 2.0)); var push := exp(-pow(angle_difference(PI * 1.5 - 0.15, p) / 0.55, 2.0))
	var swing := pow(maxf(0.0, cos(p + 0.42)), 1.15)
	return Vector3(0.12 + 0.76 * sin(p), -0.12 - 1.5 * swing - 0.38 * land, 0.12 * heel - 0.62 * push) if run else Vector3(0.05 + 0.42 * sin(p), -0.05 - 0.92 * swing - 0.20 * land, 0.30 * heel - 0.52 * push)

func pose(dt: float, moved: float) -> void:
	if (anim == CHUTE) != parts.has("chute"):
		if anim == CHUTE: var cm := MeshInstance3D.new(); cm.mesh = canopy(fac); add_child(cm); parts["chute"] = cm
		else: parts.chute.queue_free(); parts.erase("chute")
	var t := Time.get_ticks_msec() / 1000.0 + seed_t
	var run := anim == RUN; var pr := anim == PRONE
	turning = lerpf(turning, angle_difference(last_yaw, rotation.y) / maxf(dt, 0.001), 1.0 - exp(-dt * 8.0)); last_yaw = rotation.y
	var shuffle := clampf((absf(turning) - 0.5) / 1.5, 0.0, 1.0) if anim in [IDLE, AIM] and moved < 0.01 else 0.0
	if shuffle > 0.0: moved += minf(absf(turning), 4.0) * dt * 0.30 # little steps when turning on the spot
	busy_t = busy_t + dt if busy else 0.0
	if boxed != anim: _box()
	phase = fposmod(phase + moved * (2.25 if run else (3.6 if pr else 5.2 if anim == CROUCH else 4.1)), TAU)
	var sp := moved / maxf(dt, 0.0001)
	var go := clampf(sp / 0.8, 0.0, 1.0) if anim in [WALK, RUN, CROUCH, AIM, PRONE] else 0.0
	if shuffle > 0.0: go = 0.0
	var s := sin(phase); var c := cos(phase)
	var armed := parts.has("gun")
	var breath := sin(t * 1.7) * 0.006
	# wanted pose: hip height, lean, chest twist, head pitch and turn, hands, legs, gun place and turn
	var w := {"y": HIP, "py": 0.0, "fl": 0.0, "fr": 0.0, "ht": 0.0, "roll": 0.0, "lean": 0.0, "tw": 0.0, "hp": 0.0, "hy": sin(t * 0.37) * sin(t * 0.21) * 0.5, "L": Vector3(-0.245, -0.075, -0.05), "R": Vector3(0.245, -0.075, -0.05),
		"tl": 0.03, "tr": -0.03, "kl": -0.05, "kr": -0.05, "yl": 0.0, "yr": 0.0, "sx": 0.0, "sz": 0.0, "g": Vector3(0.07, 0.19, -0.25), "gr": Vector3(-0.42, 0.62, 0.1)}
	match anim:
		WALK, RUN, AIM, CROUCH:
			var a := _step(phase, run) * go; var b := _step(phase + PI, run) * go
			w.tl = a.x; w.tr = b.x; w.kl = a.y - 0.05 * (1.0 - go); w.kr = b.y - 0.05 * (1.0 - go); w.fl = a.z; w.fr = b.z
			w.y = HIP - (0.045 if run else 0.018) * go + absf(c) * (0.055 if run else 0.022) * go
			w.py = -s * (0.13 if run else 0.09) * go; w.roll = c * (0.05 if run else 0.04) * go; w.tw = s * (0.30 if run else 0.17) * go; # hips go with the leg, shoulders the other way
			w.lean = -(0.2 if run else 0.04) * go; w.hy *= 1.0 - go * 0.8
			if armed and run: w.g = Vector3(0.05 + s * 0.02, 0.24 + absf(c) * 0.02, -0.25); w.gr = Vector3(0.35, 0.85, 0.15)
			else:
				var e := 0.17 if run else -0.045
				w.L = Vector3(-0.26, -0.03 + e + absf(s) * 0.05, -0.02 + s * (0.27 if run else 0.2) * go); w.R = Vector3(0.26, -0.03 + e + absf(s) * 0.05, -0.02 - s * (0.27 if run else 0.2) * go)
	match anim:
		IDLE: # the weight on one leg, now and then the other
			var on := clampf(sin(t * 0.11 + seed_t) * 6.0, -1.0, 1.0); w.y = HIP - 0.012 + breath; w.roll = on * 0.042 + sin(t * 0.3) * 0.01; w.tl = 0.03 + maxf(0.0, on) * 0.13; w.kl = -0.05 - maxf(0.0, on) * 0.24; w.tr = 0.03 + maxf(0.0, -on) * 0.13; w.kr = -0.05 - maxf(0.0, -on) * 0.24; w.py = on * -0.05; w.tw = on * 0.05
		AIM:
			w.lean = -0.1; w.py = 0.0; w.roll = 0.0; w.tw = -0.38; w.gr = Vector3(0.1, 0.38, 0); w.g = AIMED - Vector3(0, float(Hands.SIGHT.get(gun_of(id, fac), 0.105)) - 0.105, 0) + (Vector3(0.028, 0, -0.02) if gun_of(id, fac) == "MP5" else Vector3.ZERO); w.hp = -0.10; w.hy = 0.0; w.ht = -0.30 # left shoulder forward, cheek on the stock
			if go < 0.3: w.tl = 0.34; w.kl = -0.28; w.tr = -0.24; w.kr = -0.12; w.y = HIP - 0.045
		CROUCH:
			w.lean = -0.28; w.hp = 0.2
			if go > 0.3: w.y = 0.68; w.tl += 0.72; w.tr += 0.72; w.kl -= 1.1; w.kr -= 1.1
			else: w.y = 0.53; w.tl = 1.42; w.kl = -1.42; w.tr = -0.02; w.kr = -1.5
			w.g = Vector3(0.09, 0.36, -0.32); w.gr = Vector3(-0.12, 0.15, 0)
		PRONE: # flat out behind the gun; crawling, elbow and opposite knee pull along together
			w.y = 0.15; w.lean = 0.36; w.hp = 1.02; w.hy = 0.0; w.py = s * 0.10 * go; w.tw = -s * 0.16 * go; w.roll = -s * 0.05 * go
			w.tl = 0.20 + (0.45 + 0.45 * s) * go; w.kl = -0.12 - (0.65 + 0.65 * s) * go; w.yl = 1.25; w.tr = 0.20 + (0.45 - 0.45 * s) * go; w.kr = -0.12 - (0.65 - 0.65 * s) * go; w.yr = -1.25; w.fl = -0.6; w.fr = -0.6
			w.g = Vector3(0.03, 0.60 - 0.05 * go, -0.13 + 0.02 * go); w.gr = Vector3(PI / 2 - 0.36, 0.25 * go, 0.0); w.ht = -0.12 * (1.0 - go)
			w.L = Vector3(-0.20, 0.52 - s * 0.14 * go, -0.16); w.R = Vector3(0.20, 0.52 + s * 0.14 * go, -0.16)
		JUMP: w.y = HIP; w.lean = -0.16; w.hp = 0.05; w.tl = 0.72; w.kl = -1.05; w.tr = 0.12; w.kr = -0.75; w.fl = -0.35; w.fr = -0.5; w.L = Vector3(-0.34, 0.16, -0.16); w.R = Vector3(0.34, 0.16, -0.16); w.g = Vector3(0.07, 0.30, -0.27)
		DOWN, SLEEP: w.y = 0.16; w.roll = 0.0; w.hy = 0.5 if anim == DOWN else 0.15; w.tl = 0.12; w.tr = -0.1; w.kl = -0.25; w.kr = -0.05; w.L = Vector3(-0.42, 0.2, -0.02); w.R = Vector3(0.36, 0.02, -0.06); w.g = Vector3(0.5, 0.1, -0.02); w.gr = Vector3(0, 0.6, 1.5)
		SWIM:
			w.lean = -1.15; w.hp = 0.9; w.y = 0.95; w.tl = -0.25 + sin(t * 7) * 0.25; w.tr = -0.25 - sin(t * 7) * 0.25; w.L = Vector3(-0.3, 0.55 + sin(t * 3.4) * 0.3, -0.3); w.R = Vector3(0.3, 0.55 - sin(t * 3.4) * 0.3, -0.3)
		SIT, DRIVE:
			w.y = 0.45; w.lean = 0.1; w.hp = -0.06; w.tl = 1.42 + low * 0.1; w.tr = w.tl; w.kl = -1.3 + low * 1.1; w.kr = w.kl; w.L = Vector3(-0.13, 0.03, -0.36); w.R = Vector3(0.13, 0.03, -0.36)
			if is_instance_valid(ride) and Realcar.S.get(ride.model, {}).has("legs"): var lg: Vector3 = Realcar.S[ride.model].legs[mini(ride_seat, 1)]; w.tl = lg.x; w.tr = lg.x; w.kl = lg.y; w.kr = lg.y; w.yl = lg.z; w.yr = -lg.z # astride, feet on the pegs
			w.g = Vector3(0.02, 0.12, -0.36); w.gr = Vector3(1.35, 0.0, 0.1)
			if anim == DRIVE: w.L = Vector3(-0.15, 0.335 + sin(t * 1.1) * 0.008, -0.45); w.R = Vector3(0.15, 0.335 - sin(t * 1.1) * 0.008, -0.45) # ten and two on the wheel
		TALK:
			w.hy = sin(t * 0.8) * 0.1; w.hp = sin(t * 2.3) * 0.05; w.roll = sin(t * 0.6) * 0.025
			w.R = Vector3(0.2 + sin(t * 1.9) * 0.05, 0.24 + sin(t * 2.7) * 0.07, -0.34 + sin(t * 1.3) * 0.04); w.L = Vector3(-0.22, 0.1 + maxf(0.0, sin(t * 1.1)) * 0.12, -0.26)
			w.g = Vector3(-0.02, 0.17, -0.2); w.gr = Vector3(-0.9, 0.5, 0.2)
		DANCE: # four ways to dance, all on the beat
			var B := fposmod(Time.get_ticks_msec() / 1000.0 * 2.0, 8.0) * PI; var sb := sin(B); var hop := absf(sb); w.hy = 0.0
			match absi(hash(id)) % 4:
				0: w.y = HIP - 0.07 + hop * 0.05; w.roll = sb * 0.09; w.tw = sb * 0.22; w.tl = 0.16; w.tr = -0.05; w.kl = -0.2 - maxf(0, sb) * 0.3; w.kr = -0.2 - maxf(0, -sb) * 0.3; w.L = Vector3(-0.27, 0.16 + sb * 0.12, -0.28); w.R = Vector3(0.27, 0.16 - sb * 0.12, -0.28); w.hp = hop * 0.12
				1: w.y = HIP - 0.04 + hop * 0.06; w.roll = sb * 0.07; w.L = Vector3(-0.3, 0.72 + hop * 0.08, -0.08 + sb * 0.05); w.R = Vector3(0.3, 0.72 + hop * 0.08, -0.08 - sb * 0.05); w.kl = -0.15 - hop * 0.12; w.kr = w.kl; w.tl = 0.1; w.tr = 0.06; w.hp = -0.12
				2: w.y = HIP - 0.05 - hop * 0.03; w.roll = sin(B * 0.5) * 0.14; w.tl = 0.12 + sin(B * 0.5) * 0.25; w.tr = 0.12 - sin(B * 0.5) * 0.25; w.kl = -0.25; w.kr = -0.25; w.tw = sin(B * 0.5) * 0.35; w.L = Vector3(-0.12, 0.3, -0.34 - sb * 0.06); w.R = Vector3(0.12, 0.3, -0.34 + sb * 0.06)
				_: w.y = HIP - 0.06 + hop * 0.045; w.tw = sin(B * 0.5) * 0.3; w.L = Vector3(-0.24, -0.02, -0.1); w.R = Vector3(0.24 + sin(B * 0.5) * 0.12, 0.62 if sin(B * 0.5) > 0 else 0.05, -0.2); w.tl = -0.06; w.tr = 0.22; w.kl = -0.12; w.kr = -0.34; w.hp = -0.06
		CHEER: w.y = HIP - 0.01 + breath; w.roll = sin(t * 0.7) * 0.03; w.tl = 0.05; w.tr = -0.05; w.kl = -0.1; w.R = Vector3(0.15, 0.24 + maxf(0.0, sin(t * 0.6)) * 0.14, -0.27); w.hy = sin(t * 0.8) * 0.2
		CHUTE: w.L = Vector3(-0.27, 0.86, -0.08); w.R = Vector3(0.27, 0.86, -0.08); w.tl = 0.3 + sin(t * 1.3) * 0.12; w.tr = 0.18 - sin(t * 1.3) * 0.12; w.kl = -0.5; w.kr = -0.35; w.roll = sin(t * 0.9) * 0.08; w.hp = -0.25
		SALUTE: w.R = Vector3(0.225, 0.715, -0.12); w.hy = 0.0; w.g = Vector3(-0.02, 0.17, -0.2); w.gr = Vector3(-0.9, 0.5, 0.2); w.kl = 0.0; w.kr = 0.0; w.tl = 0.0; w.tr = 0.0
	if shuffle > 0.0: var q1 := _step(phase, false); var q2 := _step(phase + PI, false); w.tl += q1.x * 0.35 * shuffle; w.tr += q2.x * 0.35 * shuffle; w.kl += minf(0.0, q1.y) * 0.6 * shuffle; w.kr += minf(0.0, q2.y) * 0.6 * shuffle; w.tw += clampf(turning * 0.08, -0.25, 0.25)
	if anim in [IDLE, WALK, RUN, AIM, CROUCH]: # leaning round a corner, and looking up or down with the whole back
		w.sx = side * 0.10; w.sz = -side * 0.34
		if anim in [AIM, CROUCH]: w.lean += up_down * 0.62; w.hp += up_down * 0.62
		else: w.hp += up_down * 0.55
	elif pr: w.sz = -side * 0.22; w.hp += up_down * 0.35; w.lean += up_down * 0.25; w.gr.x -= up_down * 0.25 - up_down
	if busy and armed and anim in [IDLE, WALK, RUN, AIM, CROUCH, PRONE] and not pr: w.g = Vector3(0.06, 0.27, -0.27); w.gr = Vector3(0.34, 0.42, -0.35); w.hp -= 0.22; w.ht = 0.0
	var gun := gun_of(id, fac) if armed else ""; hold = Vector2.ZERO
	if armed and not anim in [DOWN, SLEEP, DRIVE, SWIM, CHUTE, DANCE, CHEER]: # hands go where the gun is held
		var gb := Basis.from_euler(w.gr)
		if not anim in [TALK, SALUTE]: w.R = w.g + gb * (Vector3.ZERO if gun == "Sword" else Hands.GRIP + RealGuns.RIGHT.get(gun, Vector3.ZERO)); hold.y = 1.0
		if gun != "Sword" and (anim != TALK or sin(t * 1.1) < 0.0): w.L = w.g + gb * (RealGuns.rest(gun) + Hands.REACH.get(gun, Vector3.ZERO) + Hands.UNDER if gun in RealGuns.FILE and not gun in PISTOLS else Hands.GRIP + RealGuns.RIGHT.get(gun, Vector3.ZERO)); hold.x = 1.0
	if busy and armed and hold.x > 0.0 and gun != "Sword": # the left hand drops the magazine, finds a fresh one at the belt and pushes it home
		var u := fmod(busy_t, 2.4) / 2.4; var well: Vector3 = w.g + Basis.from_euler(w.gr) * Vector3(0, -0.13, -0.06); var belt := Vector3(-0.17, 0.02, -0.17) if not pr else Vector3(-0.24, 0.30, -0.14)
		var out := smoothstep(0.20, 0.38, u) - smoothstep(0.50, 0.68, u); var at := smoothstep(0.0, 0.14, u) - smoothstep(0.82, 0.98, u)
		w.L = (w.L as Vector3).lerp(well.lerp(belt, out) + Vector3(0, 0.03 * exp(-pow((u - 0.72) * 30.0, 2.0)), 0), at); if at > 0.5: hold.x = 0.0
	var rim := {}
	if anim == DRIVE and is_instance_valid(ride) and ride.parts.has("sw"): # ten and two on the real steering wheel
		var sw: Node3D = ride.parts.sw; var R: float = sw.mesh.get_aabb().size.x * 0.5 - 0.015; var tilt := Basis(Vector3.RIGHT, -0.4); var turn := clampf(ride.steer * 1.6, -0.75, 0.75)
		rim = {"l": deg_to_rad(158) + turn, "r": deg_to_rad(22) + turn, "b": tilt}; var chest: Transform3D = (parts.hip.transform * parts.body.transform).affine_inverse() * Transform3D(Basis.IDENTITY, sw.position - ride.seat_pos(ride_seat)); rim.b = chest.basis * tilt
		for h in ["l", "r"]: w[h.to_upper()] = chest * (tilt * Vector3(cos(rim[h]), sin(rim[h]), 0) * R)
	elif anim == DRIVE: # handlebars, where roadsmith.gd puts them
		var chest: Transform3D = (parts.hip.transform * parts.body.transform).affine_inverse(); w.L = chest * Vector3(-0.235, 0.775, -0.465); w.R = chest * Vector3(0.235, 0.775, -0.465)
	if anim == DRIVE: hold = Vector2.ONE
	if ph.is_empty(): ph = w.duplicate()
	var f := 1.0 - exp(-dt * (7.0 if anim in [DOWN, SLEEP] or absf(ph.get("lay", 0.0) - float(pr)) > 0.05 else 12.0))
	for k in w:
		if go > 0.3 and k in ["tl", "tr", "kl", "kr", "fl", "fr"] and not pr: ph[k] = lerpf(ph[k], w[k], 1.0 - exp(-dt * 28.0)) # legs keep step with the ground
		else: ph[k] = lerp(ph[k], w[k], f)
	var hip: Node3D = parts.hip
	var lay := 1.0 if anim in [DOWN, SLEEP, PRONE] else 0.0
	ph["lay"] = lerpf(ph.get("lay", lay), lay, f)
	hip.position.y = ph.y; hip.position.x = ph.sx
	hip.basis = Basis(Vector3.RIGHT, -PI / 2 * ph.lay) * Basis(Vector3.UP, PI * (ph.lay if anim == SLEEP else 0.0)) * Basis(Vector3.UP, ph.py) * Basis(Vector3.BACK, ph.roll + ph.sz * 0.35)
	parts.body.basis = Basis.from_euler(Vector3(ph.lean, ph.tw, -ph.roll * 1.6 + ph.sz * 0.65))
	parts.head.basis = Basis.from_euler(Vector3(ph.hp - ph.lean * 0.6, ph.hy * (1.0 - absf(notice)) + notice - ph.tw - ph.py, ph.ht - ph.sz * 0.55))
	if armed: parts.head.position = Vector3(0, 0.55 * fit.k, 0) + Vector3(0.10, 0.09, 0.10) * -absf(ph.ht) * Vector3(-1, 1, 1) # the neck reaches for the stock
	parts.ll.rotation = Vector3(ph.tl, ph.yl, -ph.sz * 0.35); parts.lr.rotation = Vector3(ph.tr, ph.yr, -ph.sz * 0.35); parts.sl.rotation.x = ph.kl; parts.sr.rotation.x = ph.kr
	if armed:
		parts.gun.position = ph.g; parts.gun.basis = Basis.from_euler(ph.gr); parts.gun.visible = not anim in [DRIVE, SLEEP, CHUTE, DANCE, CHEER]
	grip = grip.lerp(hold, f); var gun_b := Basis.from_euler(ph.gr); var size: float = Hands.SIZE[who] * fit.k / Soldier.AT[who].k
	for h in ["l", "r"]:
		var sg := 1.0 if h == "r" else -1.0; var to: Vector3 = ph.R if h == "r" else ph.L; var out := Vector3(sg * 0.55, -0.8, 0.35) if anim != SALUTE or h == "l" else Vector3(1, -0.1, 0); var held: float = grip.y if h == "r" else grip.x; var tight := (hold.y if h == "r" else hold.x) > 0.5
		var sh := "relax"; var b := Basis.IDENTITY
		if tight:
			if anim == DRIVE: sh = "fist"; b = Hands.on_bar(Basis.IDENTITY) if rim.is_empty() else Hands.on_rim(rim.b, rim[h])
			elif gun == "Sword": sh = "fist"; b = gun_b * Basis(Vector3.RIGHT, deg_to_rad(-72.0)) * Hands.on_grip(Basis.IDENTITY, 1.0)
			elif h == "r": sh = "trigger"; b = Hands.on_grip(gun_b, 1.0)
			elif gun in PISTOLS: sh = "hold"; b = Hands.on_grip(gun_b, -1.0)
			else: sh = "hold"; b = Hands.under(gun_b)
			var arm: Node3D = parts["a" + h]; var fore: Vector3 = -(arm.basis * parts["f" + h].basis).y if shaped.has("done") else (to - arm.position).normalized()
			if anim == DRIVE or gun == "Sword": b = Hands.follow(b, fore)
			else: # the hand stays put on the gun and the elbow goes where the wrist can be straight
				b = Hands.follow(b, fore, 0.45, 0.25) if h == "r" or gun in PISTOLS else Hands.follow(b, fore, 0.45, 0.4)
				var el: Vector3 = to - b * (Hands.MIDDLE[sh] * Vector3(sg, 1, 1)) * size + b.y * Soldier.FORE * fit.k - arm.position; out = out.normalized() * 0.35 + el.normalized() * 0.65; out.y = minf(out.y, -0.55 if h == "r" else -0.15)
			_reach(h, to - b * (Hands.MIDDLE[sh] * Vector3(sg, 1, 1)) * size * held, out)
		else:
			_reach(h, to, out if not pr else Vector3(sg, 0.1, 0.1)); var y: Vector3 = (parts["a" + h].basis * parts["f" + h].basis).y; var palm := Vector3(-sg, 0, 0.35); var flex := -0.10
			match anim:
				SWIM: sh = "flat"; palm = Vector3(0, 0, -1)
				SALUTE: if h == "r": sh = "flat"; palm = Vector3(0, -0.75, -0.65); flex = 0.0
				SIT: palm = Vector3(0, -1, 0); flex = 0.25
				TALK: palm = Vector3(-sg * 0.8, 0.6, 0.2)
				CHUTE: sh = "fist"; palm = Vector3(0, 0, -1)
				RUN: sh = "fist"
				CHEER: if h == "r": sh = "fist"
			b = Hands.loose(y, palm, flex)
		var fo: Basis = parts["a" + h].basis * parts["f" + h].basis; var goal := (fo.inverse() * b).get_rotation_quaternion()
		parts["h" + h].basis = Basis((parts["h" + h].basis as Basis).get_rotation_quaternion().slerp(goal, maxf(f, 1.0 - exp(-dt * 20.0)) if shaped.has("done") else 1.0))
		if shaped[h] != sh: shaped[h] = sh; for i in 2: palms[h][i].mesh = Hands.shape("%s_%s_%s" % [h, ["near", "far"][i], sh])
		var bend: float = ph.kl + ph.tl if h == "l" else ph.kr + ph.tr
		parts["t" + h].rotation.x = -clampf(bend, -0.7, 0.5) + float(ph.fl if h == "l" else ph.fr)
	if anim in [IDLE, WALK, RUN, AIM, CROUCH, TALK, SALUTE, CHEER, DANCE]: # feet, or a knee, on the ground
		var k: float = fit.k; var need := 0.0
		for q in [[ph.tl, ph.kl, ph.fl], [ph.tr, ph.kr, ph.fr]]: need = maxf(need, maxf((cos(q[0]) * Soldier.THIGH + cos(q[0] + q[1]) * Soldier.SHIN + Soldier.ANKLE + 0.13 * maxf(0.0, -sin(q[2])) + 0.05 * maxf(0.0, sin(q[2]))) * k, (cos(q[0]) * Soldier.THIGH + 0.07) * k))
		hip.position.y = need + 0.02 * k + (absf(c) * 0.03 * go if run else 0.0)
	shaped.done = true; _copy()

## Original low-poly take on each gun's silhouette, with a painted band in the military's colour.
static func weapon_mesh(w: String, f: int) -> ArrayMesh:
	var paint := func(k):
		var blk := Color("26282a")
		var wood := Color("7a4a28")
		var c: Color = D.FACTIONS[f].col
		var camo: Color = D.FACTIONS[f].camo
		match w:
			"M4A1", "MP5", "M249":
				var s := 0.8 if w == "MP5" else (1.15 if w == "M249" else 1.0)
				k.box(Vector3(0, 0, 0), Vector3(0.05, 0.075, 0.24 * s), blk, false)
				k.box(Vector3(0, 0.005, -0.22 * s), Vector3(0.052, 0.062, 0.22 * s), camo, false)
				k.cyl(Vector3(0, 0.01, -0.42 * s), 0.011, 0.22 * s, blk, Vector3.FORWARD, 6)
				k.cyl(Vector3(0, 0.01, -0.53 * s), 0.016, 0.05, blk, Vector3.FORWARD, 6)
				k.box(Vector3(0, -0.01, 0.23 * s), Vector3(0.04, 0.085, 0.16 * s), camo, false); k.box(Vector3(0, 0.01, 0.14 * s), Vector3(0.028, 0.03, 0.1 * s), blk, false)
				k.taper(Vector3(0, -0.08, 0.09), Vector3(0.036, 0.11, 0.05), Vector2(1, 0.9), blk, false, 0.03)
				if w == "M249": k.box(Vector3(0, -0.09, -0.03), Vector3(0.1, 0.12, 0.13), camo.darkened(0.2), false)
				else: k.taper(Vector3(0, -0.1, -0.05), Vector3(0.028, 0.15, 0.06), Vector2(1, 1), blk, false, 0.02)
				k.box(Vector3(0, 0.055, 0.02), Vector3(0.03, 0.03, 0.11), blk, false)
				for x in [-0.013, 0.013]: k.box(Vector3(x, 0.09, 0.02), Vector3(0.004, 0.045, 0.05), blk, false)
				k.box(Vector3(0, 0.113, 0.02), Vector3(0.03, 0.004, 0.05), blk, false)
				k.box(Vector3(0, 0, -0.13 * s), Vector3(0.056, 0.066, 0.018), c, false)
			"AK-47":
				k.box(Vector3.ZERO, Vector3(0.05, 0.075, 0.28), blk, false); k.box(Vector3(0, 0, -0.24), Vector3(0.052, 0.06, 0.18), wood, false); k.cyl(Vector3(0, 0.01, -0.44), 0.012, 0.26, blk, Vector3.FORWARD, 6)
				k.taper(Vector3(0, -0.02, 0.27), Vector3(0.04, 0.09, 0.26), Vector2(1, 1), wood, false); k.taper(Vector3(0, -0.08, 0.1), Vector3(0.036, 0.11, 0.05), Vector2(1, 1), wood, false, 0.03)
				k.taper(Vector3(0, -0.08, -0.07), Vector3(0.03, 0.09, 0.06), Vector2(1, 1), blk, false, 0.02); k.taper(Vector3(0, -0.15, -0.105), Vector3(0.03, 0.08, 0.055), Vector2(1, 1), blk, false, 0.035); k.box(Vector3(0, 0.07, -0.5), Vector3(0.008, 0.05, 0.01), blk, false); k.box(Vector3(0, 0, -0.13), Vector3(0.056, 0.066, 0.018), c, false)
			"M24":
				k.box(Vector3(0, -0.01, 0.02), Vector3(0.05, 0.07, 0.42), camo, false); k.taper(Vector3(0, -0.03, 0.34), Vector3(0.045, 0.1, 0.26), Vector2(1, 1), camo, false); k.cyl(Vector3(0, 0.03, -0.46), 0.013, 0.62, blk, Vector3.FORWARD, 6)
				k.cyl(Vector3(0, 0.095, 0.0), 0.02, 0.3, blk, Vector3.FORWARD, 8); k.cyl(Vector3(0, 0.095, -0.17), 0.028, 0.07, blk, Vector3.FORWARD, 8); k.box(Vector3(0.05, 0.02, 0.08), Vector3(0.06, 0.015, 0.015), Color("8d949a"), false); k.box(Vector3(0, -0.01, -0.14), Vector3(0.056, 0.074, 0.02), c, false)
			"M9", "Glock 17":
				k.box(Vector3(0, 0.02, -0.04), Vector3(0.03, 0.04, 0.2), blk if w == "M9" else Color("33363a"), false); k.taper(Vector3(0, -0.05, 0.04), Vector3(0.032, 0.11, 0.05), Vector2(1, 1), blk, false, -0.015); k.box(Vector3(0, -0.02, -0.03), Vector3(0.008, 0.03, 0.05), blk, false); k.box(Vector3(0, 0.02, -0.12), Vector3(0.032, 0.042, 0.01), c, false)
			"Sword":
				k.taper(Vector3(0, 0.0, -0.48), Vector3(0.045, 0.012, 0.72), Vector2(0.8, 1), Color("d5dade"), false); k.box(Vector3(0, 0, -0.1), Vector3(0.2, 0.035, 0.03), c, false); k.box(Vector3(0, 0, 0.01), Vector3(0.03, 0.035, 0.18), Color("3a2a1c"), false); k.box(Vector3(0, 0, 0.12), Vector3(0.045, 0.045, 0.04), c, false)
	return _part("w_%s_%d" % [w, f], paint)
