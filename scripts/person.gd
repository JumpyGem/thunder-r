class_name Person
extends Node3D
## Visible body for every soldier and civilian. Movement comes from the AI, the network or the player.
## Hips, chest, head, and arms and legs with two joints each. Hands reach for real places (a gun, a wheel, a brow) and the arms follow.

enum {IDLE, WALK, RUN, AIM, DOWN, CROUCH, SWIM, SIT, DRIVE, TALK, SALUTE, SLEEP, CHUTE, DANCE, CHEER}
## What each military's soldiers carry; most have the usual rifle and a few bring something special.
const GUNS := [["M4A1", "M4A1", "SCAR-H", "M4A1", "M249", "M24", "M4A1", "M1014"], ["AK-47", "AK-47", "M249", "AK-47", "M24", "AK-47", "SCAR-H"], ["MP5", "P90", "M24", "MP5", "SCAR-H", "MP5"],
	["M4A1", "M1014", "M4A1", "M249", "M4A1", "M24"], ["AK-47", "P90", "AK-47", "M24", "M1014", "AK-47"]]
static func gun_of(pid: String, f: int) -> String: return GUNS[f][absi(hash(pid + "gun")) % GUNS[f].size()]
const HIP := 0.92
const UP := 0.29      # shoulder to elbow
const FORE := 0.27    # elbow to hand
const THIGH := 0.44
const HAIRS := ["short", "crop", "long", "ponytail", "bun", "braid"]
const HATS := ["uniform", "helmet", "beret", "cap", "none"]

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
var hold := Vector2.ZERO   # which hands are on the gun
var grip := Vector2.ZERO
var low := 0.0           # legs stretched out, for sitting in low cars
static var cache := {}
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
static func look_of(pid: String, given: Dictionary) -> Dictionary:
	var pick := func(k: String, l: Array): return l[absi(hash(k + pid + k)) % 9973 % l.size()]
	var o := {"skin": skin_of(pid).to_html(false), "hair": pick.call("hair", ["2b1d14", "5a3a20", "b8863c", "8a3b1c", "6b6b6b", "17130f"]), "style": pick.call("style", HAIRS), "eyes": pick.call("eyes", ["3a2a1c", "2f5f86", "3f7a4a", "6a6f74"]), "hat": "uniform"}
	for k in given: o[k] = given[k]
	return o

func setup(pid: String, f: int, rank: int, civ := 0, nm := "", given := {}) -> void:
	process_priority = 50 # after the vehicles have moved
	for c in get_children(): c.queue_free()
	parts.clear(); ph = {}
	id = pid
	fac = f
	var h := absi(hash(pid))
	seed_t = float(h % 1000) / 10.0
	var lk := look_of(pid, given)
	var skin := Color(lk.skin); var hair := Color(lk.hair)
	var F: Dictionary = D.FACTIONS[f]
	var top: Color = F.camo.lightened(0.2) if civ == 0 else (Color("22354f") if civ == 2 else Color.from_hsv(float(h % 100) / 100.0, 0.45, 0.6))
	var leg: Color = F.camo2.lightened(0.14) if civ == 0 else (Color("1a2233") if civ == 2 else Color("3c4656"))
	var acc: Color = F.col
	var hat: String = lk.hat
	if hat == "uniform": hat = "beret" if rank >= 3 else "helmet"
	if civ == 1: hat = "none"
	if civ == 2: hat = "police"
	var tag := "%d%s_%d_%d" % [f, top.to_html(), rank, civ]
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
	if civ == 0: _real(hip, lk, f, rank, skin, hair)
	else: _plain(mk, hip, lk, f, rank, civ, tag, top, leg, acc, skin, hair, hat)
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
func _real(hip: Node3D, lk: Dictionary, f: int, rank: int, skin: Color, hair: Color) -> void:
	who = lk.get("body", "man"); var build: String = lk.get("build", "average"); var tall := clampf(float(lk.get("tall", 1.0)), Soldier.TALL[0], Soldier.TALL[1]); fit = Soldier.skin(who, build, tall); var k: float = fit.k
	var at := func(n: String, p: Vector3, to: Node3D): var j := Node3D.new(); j.position = p; to.add_child(j); parts[n] = j
	at.call("body", Vector3(0, 0.05 * k, 0), hip); at.call("head", Vector3(0, 0.55 * k, 0), parts.body)
	for s in [["l", -1.0], ["r", 1.0]]:
		at.call("a" + s[0], Vector3(s[1] * 0.195 * k * fit.chest, 0.46 * k, -0.01), parts.body); at.call("f" + s[0], Vector3(0, -Soldier.UP * k, 0), parts["a" + s[0]]); at.call("h" + s[0], Vector3(0, -Soldier.FORE * k, 0), parts["f" + s[0]])
		at.call("l" + s[0], Vector3(s[1] * 0.095 * k * fit.hips, -0.02 * k, 0), hip); at.call("s" + s[0], Vector3(0, -Soldier.THIGH * k, 0), parts["l" + s[0]]); at.call("t" + s[0], Vector3(0, -Soldier.SHIN * k, 0), parts["s" + s[0]])
	var wear: Array = ["wear", "handl", "handr", "boots", "mask", "strip", "scarf", "vest", "belt", "knees", "holster", "helmet", "goggles", "headset", "hair", "braid"]
	if rank < 3: wear.append("pack")
	if rank < 2: wear.append("nvg")
	real = Soldier.body(who, build, tall, wear, CAMO[f], Color.WHITE, Color.WHITE, skin, hair); add_child(real)

const JOINTS := ["hip", "body", "head", "al", "fl", "hl", "ar", "fr", "hr", "ll", "sl", "tl", "lr", "sr", "tr"]
const PARENT := [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]
func _copy() -> void:
	var g := []; g.resize(15)
	for i in 15: g[i] = parts[JOINTS[i]].transform if i == 0 else g[PARENT[i]] * parts[JOINTS[i]].transform; real.set_bone_pose(i, g[i])

## The simple body, for civilians.
func _plain(mk: Callable, hip: Node3D, lk: Dictionary, f: int, rank: int, civ: int, tag: String, top: Color, leg: Color, acc: Color, skin: Color, hair: Color, hat: String) -> void:
	var belt := Color("2b2722")
	mk.call("pelvis", _part("pel" + tag, func(k):
		k.taper(Vector3(0, -0.02, 0), Vector3(0.32, 0.17, 0.21), Vector2(1.04, 1.02), leg, false); k.box(Vector3(0, 0.055, 0), Vector3(0.35, 0.05, 0.235), belt, false)
		if civ != 1:
			k.box(Vector3(0, 0.055, -0.122), Vector3(0.05, 0.04, 0.012), Color("8d949a"), false)
			for x in [-0.185, 0.185]: k.box(Vector3(x, -0.01, 0.02), Vector3(0.05, 0.12, 0.1), belt.lightened(0.06), false)), Vector3.ZERO, hip)
	var body = mk.call("body", _part("body" + tag, func(k):
		k.taper(Vector3(0, 0.16, 0), Vector3(0.33, 0.26, 0.21), Vector2(1.12, 1.08), top, false) # waist
		k.taper(Vector3(0, 0.4, 0), Vector3(0.38, 0.24, 0.23), Vector2(1.04, 0.86), top, false)   # chest and shoulders
		k.taper(Vector3(0, 0.535, 0), Vector3(0.24, 0.05, 0.16), Vector2(0.55, 0.7), top.darkened(0.05), false)
		if civ == 1:
			k.box(Vector3(0, 0.3, -0.122), Vector3(0.012, 0.42, 0.006), top.darkened(0.3), false); k.box(Vector3(0, 0.52, -0.075), Vector3(0.15, 0.05, 0.03), top.lightened(0.15), false)
		if civ == 2: # police vest and badge
			k.taper(Vector3(0, 0.32, 0), Vector3(0.4, 0.38, 0.27), Vector2(1.0, 0.94), Color("141a24"), false); k.box(Vector3(0, 0.42, -0.136), Vector3(0.26, 0.06, 0.012), Color("e9ebee"), false); k.box(Vector3(0, 0.42, 0.136), Vector3(0.3, 0.08, 0.012), Color("e9ebee"), false); k.box(Vector3(0.12, 0.33, -0.138), Vector3(0.05, 0.06, 0.012), Color("d9c25a"), false)
		if civ == 0:
			var rig := leg.darkened(0.15)
			k.taper(Vector3(0, 0.31, 0), Vector3(0.4, 0.36, 0.28), Vector2(0.96, 0.9), rig, false) # plate carrier
			for x in [-0.13, 0.13]: k.box(Vector3(x, 0.505, 0), Vector3(0.06, 0.03, 0.22), rig, false)
			for x in [-0.12, 0.0, 0.12]: k.box(Vector3(x, 0.22, -0.165), Vector3(0.095, 0.15, 0.05), leg, false); k.box(Vector3(x, 0.285, -0.168), Vector3(0.097, 0.03, 0.054), leg.darkened(0.2), false)
			k.box(Vector3(-0.13, 0.41, -0.145), Vector3(0.06, 0.12, 0.04), Color("202325"), false); k.cyl(Vector3(-0.15, 0.53, -0.14), 0.005, 0.16, Color("202325"), Vector3.UP, 4) # radio
			k.box(Vector3(0.1, 0.42, -0.142), Vector3(0.1, 0.03, 0.012), acc, false)
			if rank == 0: k.box(Vector3(0.1, 0.38, -0.142), Vector3(0.1, 0.02, 0.012), Color.WHITE, false)
			for i in rank: for x in [-0.17, 0.17]: k.box(Vector3(x, 0.525, -0.07 + i * 0.033), Vector3(0.09, 0.012, 0.018), acc, false)
			if rank < 3:
				match f: # each military packs differently
					2: k.box(Vector3(0, 0.12, 0.17), Vector3(0.3, 0.13, 0.1), leg, false)                                   # light belt bag
					3: k.taper(Vector3(0, 0.33, 0.21), Vector3(0.28, 0.4, 0.15), Vector2(0.9, 0.8), Color("2f5560"), false); k.cyl(Vector3(0, 0.55, 0.21), 0.06, 0.32, Color("27454e"), Vector3.RIGHT, 8) # dry bag and roll
					4: k.box(Vector3(0, 0.34, 0.17), Vector3(0.26, 0.3, 0.09), Color("17191a"), false)
					_: k.taper(Vector3(0, 0.34, 0.21), Vector3(0.3, 0.38, 0.15), Vector2(0.92, 0.85), leg, false); k.box(Vector3(0, 0.24, 0.3), Vector3(0.2, 0.16, 0.05), leg.darkened(0.1), false)
			if f == 1: k.taper(Vector3(0, 0.565, -0.01), Vector3(0.25, 0.09, 0.23), Vector2(0.75, 0.75), Color("c9b48a"), false)  # desert scarf
			if f == 3: k.taper(Vector3(0, 0.56, 0), Vector3(0.22, 0.07, 0.2), Vector2(0.75, 0.75), Color("2f7f9f"), false)
			if rank >= 4: k.taper(Vector3(0, 0.12, 0.165), Vector3(0.46, 0.86, 0.025), Vector2(0.8, 1), acc.darkened(0.35), false)), Vector3(0, 0.05, 0), hip)
	mk.call("head", _part("head%s_%s_%s_%s_%s_%s" % [tag, lk.skin, lk.hair, lk.style, lk.eyes, hat], func(k): _head(k, skin, hair, lk.style, Color(lk.eyes), hat, f, civ, leg, acc)), Vector3(0, 0.55, 0), body)
	var arm := _part("arm" + tag, func(k):
		k.taper(Vector3(0, -0.13, 0), Vector3(0.095, 0.3, 0.105), Vector2(1.2, 1.15), top, false)
		if civ == 0: k.box(Vector3(0, -0.09, 0), Vector3(0.128, 0.05, 0.134), acc.darkened(0.15), false))
	var fore := _part("fore%s%s" % [tag, lk.skin], func(k):
		k.taper(Vector3(0, -0.1, 0), Vector3(0.075, 0.22, 0.085), Vector2(1.2, 1.15), top.darkened(0.06), false)
		var glove := Color("26282a") if civ == 0 else skin
		k.box(Vector3(0, -0.255, 0), Vector3(0.08, 0.1, 0.09), glove, false); k.box(Vector3(0, -0.235, -0.052), Vector3(0.03, 0.06, 0.03), glove, false))
	var th := _part("thigh" + tag, func(k): k.taper(Vector3(0, -0.21, 0), Vector3(0.125, 0.46, 0.145), Vector2(1.25, 1.2), leg, false); if civ == 0: k.box(Vector3(0.0, -0.24, 0.0), Vector3(0.165, 0.12, 0.13), leg.darkened(0.12), false))
	var sh := _part("shin" + tag, func(k):
		k.taper(Vector3(0, -0.17, 0), Vector3(0.1, 0.36, 0.115), Vector2(1.2, 1.2), leg, false)
		if civ == 0: k.box(Vector3(0, -0.01, -0.07), Vector3(0.11, 0.12, 0.04), Color("2a2c2b"), false) # knee pad
		var bt := Color("221d19")
		k.box(Vector3(0, -0.34, 0.005), Vector3(0.115, 0.14, 0.13), bt, false); k.box(Vector3(0, -0.435, -0.045), Vector3(0.115, 0.09, 0.27), bt, false))
	for s in [["l", -1.0], ["r", 1.0]]:
		mk.call("a" + s[0], arm, Vector3(s[1] * 0.235, 0.46, 0), body); mk.call("f" + s[0], fore, Vector3(0, -UP, 0), parts["a" + s[0]])
		mk.call("l" + s[0], th, Vector3(s[1] * 0.095, -0.03, 0), hip); mk.call("s" + s[0], sh, Vector3(0, -THIGH, 0), parts["l" + s[0]])

func _text(t: String, sz: int, y: float, c: Color, far: float) -> Label3D:
	var l := Label3D.new()
	l.text = t; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.pixel_size = 0.0022; l.font_size = sz; l.outline_size = 10; l.position.y = y; l.modulate = c; l.visibility_range_end = far
	add_child(l)
	return l

static func _head(k: Kit, skin: Color, hair: Color, style: String, eyes: Color, hat: String, f: int, civ: int, leg: Color, acc: Color) -> void:
	k.cyl(Vector3(0, 0.02, 0), 0.052, 0.12, skin.darkened(0.05))
	k.taper(Vector3(0, 0.115, -0.012), Vector3(0.135, 0.09, 0.17), Vector2(1.2, 1.08), skin, false)      # jaw
	k.taper(Vector3(0, 0.215, 0), Vector3(0.165, 0.13, 0.195), Vector2(0.94, 0.95), skin, false)          # face
	k.taper(Vector3(0, 0.175, -0.108), Vector3(0.03, 0.055, 0.035), Vector2(0.6, 0.3), skin.darkened(0.06), false, 0.008)
	k.box(Vector3(0, 0.115, -0.1), Vector3(0.055, 0.01, 0.006), skin.darkened(0.35), false)
	for x in [-0.04, 0.04]:
		k.box(Vector3(x, 0.208, -0.0985), Vector3(0.034, 0.018, 0.004), Color("f2f0ea"), false); k.box(Vector3(x, 0.208, -0.101), Vector3(0.016, 0.018, 0.004), eyes, false)
		k.box(Vector3(x, 0.232, -0.1), Vector3(0.042, 0.009, 0.008), hair.darkened(0.2), false)
		k.box(Vector3(x * 2.15, 0.19, 0.012), Vector3(0.018, 0.05, 0.035), skin.darkened(0.08), false)
	var bald := hat in ["helmet", "police", "cap", "beret"]
	if not bald: k.taper(Vector3(0, 0.29, 0.008), Vector3(0.185, 0.05 if style == "crop" else 0.075, 0.215), Vector2(0.82, 0.82), hair, false); k.box(Vector3(0, 0.268, -0.095), Vector3(0.17, 0.035, 0.025), hair, false)
	if style != "crop" or not bald: k.box(Vector3(0, 0.21, 0.098), Vector3(0.176, 0.13, 0.03), hair, false); for x in [-0.087, 0.087]: k.box(Vector3(x, 0.235, 0.045), Vector3(0.016, 0.07, 0.1), hair, false)
	match style:
		"long": k.taper(Vector3(0, 0.08, 0.1), Vector3(0.2, 0.26, 0.05), Vector2(0.95, 1), hair, false); for x in [-0.093, 0.093]: k.box(Vector3(x, 0.13, 0.05), Vector3(0.02, 0.2, 0.08), hair, false)
		"ponytail": k.box(Vector3(0, 0.235, 0.125), Vector3(0.05, 0.05, 0.04), acc, false); k.taper(Vector3(0, 0.1, 0.145), Vector3(0.04, 0.26, 0.04), Vector2(1.7, 1.5), hair, false)
		"bun": k.cyl(Vector3(0, 0.225, 0.14), 0.05, 0.06, hair, Vector3.BACK, 8)
		"braid": for i in 5: k.box(Vector3(0, 0.17 - i * 0.055, 0.125 + (0.006 if i % 2 else 0.0)), Vector3(0.052 - i * 0.004, 0.045, 0.04), hair.darkened(0.08 * (i % 2)), false)
	match hat:
		"helmet":
			var hc := leg if f != 4 else Color("1d2021")
			if f == 2: # soft wide-brimmed moor hat
				k.taper(Vector3(0, 0.31, 0), Vector3(0.21, 0.1, 0.235), Vector2(0.85, 0.85), Color("8a8f55").darkened(0.1), false); k.taper(Vector3(0, 0.262, 0), Vector3(0.35, 0.018, 0.38), Vector2(0.92, 0.92), Color("8a8f55").darkened(0.2), false)
			else:
				k.taper(Vector3(0, 0.275, 0.004), Vector3(0.235, 0.1, 0.27), Vector2(0.97, 0.96), hc, false); k.taper(Vector3(0, 0.35, 0.004), Vector3(0.228, 0.05, 0.26), Vector2(0.62, 0.65), hc, false)
				for x in [-0.115, 0.115]: k.box(Vector3(x, 0.19, 0.025), Vector3(0.022, 0.1, 0.1), hc.darkened(0.15), false)
				k.box(Vector3(0, 0.3, -0.135), Vector3(0.05, 0.045, 0.02), Color("202325"), false); k.box(Vector3(0, 0.082, -0.05), Vector3(0.12, 0.014, 0.09), Color("202325"), false)
			if f == 1: k.box(Vector3(0, 0.272, -0.139), Vector3(0.19, 0.055, 0.03), Color("3a2f22"), false); k.box(Vector3(0, 0.272, -0.156), Vector3(0.165, 0.04, 0.008), Color("e09a3a"), false) # sand goggles pushed up
			if f == 4: # face covering and dark lenses
				k.taper(Vector3(0, 0.12, -0.012), Vector3(0.16, 0.12, 0.2), Vector2(1.12, 1.03), Color("141617"), false); k.box(Vector3(0, 0.21, -0.105), Vector3(0.18, 0.055, 0.025), Color("101213"), false); k.box(Vector3(0, 0.21, -0.12), Vector3(0.155, 0.036, 0.008), Color("6a4c93"), false)
			if f == 3: for i in 4: k.box(Vector3(-0.09 + i * 0.06, 0.325, 0.0), Vector3(0.012, 0.07, 0.262), Color("5d7a5a"), false) # reeds tucked in the net
		"beret": k.taper(Vector3(0, 0.278, 0), Vector3(0.2, 0.03, 0.225), Vector2(1, 1), acc.darkened(0.6), false); k.taper(Vector3(0.022, 0.318, 0), Vector3(0.245, 0.055, 0.25), Vector2(0.85, 0.85), acc.darkened(0.45), false, 0.0); k.box(Vector3(-0.05, 0.3, -0.118), Vector3(0.035, 0.04, 0.012), acc, false)
		"cap": k.taper(Vector3(0, 0.3, 0.004), Vector3(0.2, 0.085, 0.225), Vector2(0.86, 0.84), leg, false); k.box(Vector3(0, 0.267, -0.15), Vector3(0.16, 0.014, 0.1), leg.darkened(0.2), false); k.box(Vector3(0, 0.305, -0.112), Vector3(0.05, 0.035, 0.012), acc, false)
		"police": k.taper(Vector3(0, 0.31, 0.0), Vector3(0.21, 0.08, 0.235), Vector2(1.18, 1.15), Color("18243a"), false); k.box(Vector3(0, 0.268, -0.14), Vector3(0.19, 0.016, 0.09), Color("0e1116"), false); k.box(Vector3(0, 0.312, -0.13), Vector3(0.045, 0.045, 0.014), Color("d9c25a"), false)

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

func _process(dt: float) -> void:
	if is_instance_valid(ride) and in_vehicle != "": # sits exactly in the seat however the machine moves
		global_transform = ride.global_transform * Transform3D(Basis.IDENTITY, ride.seat_pos(ride_seat)); target_pos = global_position; was = global_position; target_yaw = ride._yaw()
	elif global_position.distance_squared_to(target_pos) > 400: global_position = target_pos; was = target_pos
	global_position = global_position.lerp(target_pos, minf(1, dt * 12))
	if not is_instance_valid(ride) or in_vehicle == "": rotation = Vector3(0, lerp_angle(rotation.y, target_yaw, minf(1, dt * 10)), 0)
	if shout_t > 0: shout_t -= dt; shout.visible = shout_t > 0
	if parts.is_empty(): return
	if was == Vector3.INF: was = global_position
	var moved := Vector2(global_position.x - was.x, global_position.z - was.z).length()
	was = global_position
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position) > 32400 and not ph.is_empty() and anim != DOWN: return # too far away to see
	pose(dt, moved)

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

func pose(dt: float, moved: float) -> void:
	if (anim == CHUTE) != parts.has("chute"):
		if anim == CHUTE: var cm := MeshInstance3D.new(); cm.mesh = canopy(fac); add_child(cm); parts["chute"] = cm
		else: parts.chute.queue_free(); parts.erase("chute")
	var t := Time.get_ticks_msec() / 1000.0 + seed_t
	var run := anim == RUN
	phase = fposmod(phase + moved * (2.25 if run else (5.2 if anim == CROUCH else 4.1)), TAU)
	var sp := moved / maxf(dt, 0.0001)
	var go := clampf(sp / 0.8, 0.0, 1.0) if anim in [WALK, RUN, CROUCH, AIM] else 0.0
	var s := sin(phase); var c := cos(phase)
	var armed := parts.has("gun")
	var breath := sin(t * 1.7) * 0.006
	# wanted pose: hip height, lean, chest twist, head pitch and turn, hands, legs, gun place and turn
	var w := {"y": HIP, "roll": 0.0, "lean": 0.0, "tw": 0.0, "hp": 0.0, "hy": sin(t * 0.37) * sin(t * 0.21) * 0.5, "L": Vector3(-0.27, -0.06, -0.04), "R": Vector3(0.27, -0.06, -0.04),
		"tl": 0.03, "tr": -0.03, "kl": -0.05, "kr": -0.05, "g": Vector3(0.07, 0.19, -0.25), "gr": Vector3(-0.42, 0.62, 0.1)}
	match anim:
		WALK, RUN, AIM, CROUCH:
			var A := (0.78 if run else 0.43) * go; var K := (1.45 if run else 0.85) * go
			w.tl = A * s; w.tr = -A * s
			w.kl = -0.07 - K * maxf(0.0, c); w.kr = -0.07 - K * maxf(0.0, -c)
			w.y = HIP - (0.045 if run else 0.018) * go + absf(c) * (0.055 if run else 0.022) * go
			w.tw = -s * (0.2 if run else 0.1) * go; w.lean = -(0.2 if run else 0.04) * go; w.hy *= 1.0 - go * 0.8
			if armed and run: w.g = Vector3(0.05 + s * 0.02, 0.24 + absf(c) * 0.02, -0.25); w.gr = Vector3(0.35, 0.85, 0.15)
			else:
				var e := 0.17 if run else 0.0
				w.L = Vector3(-0.26, -0.03 + e + absf(s) * 0.05, -0.02 + s * (0.27 if run else 0.2) * go); w.R = Vector3(0.26, -0.03 + e + absf(s) * 0.05, -0.02 - s * (0.27 if run else 0.2) * go)
	match anim:
		IDLE: w.y = HIP - 0.008 + breath; w.roll = sin(t * 0.3) * 0.02; w.tl = 0.05; w.tr = -0.05; w.kl = -0.1
		AIM:
			w.g = Vector3(0.1, 0.475, -0.33); w.gr = Vector3.ZERO; w.lean = -0.1; w.hp = 0.06; w.hy = 0.0; w.tw = -0.1
			if go < 0.3: w.tl = 0.34; w.kl = -0.28; w.tr = -0.24; w.kr = -0.12; w.y = HIP - 0.045
		CROUCH:
			w.lean = -0.28; w.hp = 0.2
			if go > 0.3: w.y = 0.68; w.tl += 0.72; w.tr += 0.72; w.kl -= 1.1; w.kr -= 1.1
			else: w.y = 0.53; w.tl = 1.42; w.kl = -1.42; w.tr = -0.02; w.kr = -1.5
			w.g = Vector3(0.09, 0.36, -0.32); w.gr = Vector3(-0.12, 0.15, 0)
		DOWN, SLEEP: w.y = 0.16; w.roll = 0.0; w.hy = 0.5 if anim == DOWN else 0.15; w.tl = 0.12; w.tr = -0.1; w.kl = -0.25; w.kr = -0.05; w.L = Vector3(-0.42, 0.2, -0.02); w.R = Vector3(0.36, 0.02, -0.06); w.g = Vector3(0.5, 0.1, -0.02); w.gr = Vector3(0, 0.6, 1.5)
		SWIM:
			w.lean = -1.15; w.hp = 0.9; w.y = 0.95; w.tl = -0.25 + sin(t * 7) * 0.25; w.tr = -0.25 - sin(t * 7) * 0.25; w.L = Vector3(-0.3, 0.55 + sin(t * 3.4) * 0.3, -0.3); w.R = Vector3(0.3, 0.55 - sin(t * 3.4) * 0.3, -0.3)
		SIT, DRIVE:
			w.y = 0.45; w.lean = 0.1; w.hp = -0.06; w.tl = 1.42 + low * 0.1; w.tr = w.tl; w.kl = -1.3 + low * 1.1; w.kr = w.kl; w.L = Vector3(-0.13, 0.03, -0.36); w.R = Vector3(0.13, 0.03, -0.36)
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
		SALUTE: w.R = Vector3(0.105, 0.79, -0.12); w.hy = 0.0; w.g = Vector3(-0.02, 0.17, -0.2); w.gr = Vector3(-0.9, 0.5, 0.2); w.kl = 0.0; w.kr = 0.0; w.tl = 0.0; w.tr = 0.0
	if armed and not anim in [DOWN, SLEEP, DRIVE, SWIM, CHUTE, DANCE, CHEER]: # hands go where the gun is held
		var gb := Basis.from_euler(w.gr)
		var rel: Dictionary = fit.get("rel", {}); hold = Vector2.ZERO
		if not anim in [TALK, SALUTE]: w.R = w.g + gb * (rel.rat if real else Vector3(0.0, -0.075, 0.1)); hold.y = 1.0
		if anim != TALK or sin(t * 1.1) < 0.0: w.L = w.g + gb * (rel.lat + RealGuns.LEFT.get(gun_of(id, fac), Vector3.ZERO) if real else Vector3(-0.01, -0.045, -0.2)); hold.x = 1.0
	else: hold = Vector2.ZERO
	if ph.is_empty(): ph = w.duplicate()
	var f := 1.0 - exp(-dt * (7.0 if anim in [DOWN, SLEEP] else 12.0))
	for k in w:
		if go > 0.3 and k in ["tl", "tr", "kl", "kr"]: ph[k] = lerpf(ph[k], w[k], 1.0 - exp(-dt * 28.0)) # legs keep step with the ground
		else: ph[k] = lerp(ph[k], w[k], f)
	var hip: Node3D = parts.hip
	var lay := 1.0 if anim in [DOWN, SLEEP] else 0.0
	ph["lay"] = lerpf(ph.get("lay", lay), lay, f)
	hip.position.y = ph.y
	hip.basis = Basis(Vector3.RIGHT, -PI / 2 * ph.lay) * Basis(Vector3.UP, PI * (ph.lay if anim == SLEEP else 0.0)) * Basis(Vector3.BACK, ph.roll)
	parts.body.basis = Basis.from_euler(Vector3(ph.lean, ph.tw, -ph.roll * 1.6))
	parts.head.basis = Basis.from_euler(Vector3(ph.hp - ph.lean * 0.6, ph.hy - ph.tw, 0))
	parts.ll.rotation.x = ph.tl; parts.lr.rotation.x = ph.tr; parts.sl.rotation.x = ph.kl; parts.sr.rotation.x = ph.kr
	if armed:
		parts.gun.position = ph.g; parts.gun.basis = Basis.from_euler(ph.gr); parts.gun.visible = not anim in [DRIVE, SLEEP, CHUTE, DANCE, CHEER]
	_reach("l", ph.L, Vector3(-0.55, -0.8, 0.35)); _reach("r", ph.R, Vector3(0.55, -0.8, 0.35) if anim != SALUTE else Vector3(1, -0.1, 0))
	if not real: return
	grip = grip.lerp(hold, f); var rel: Dictionary = fit.get("rel", {})
	for h in ["l", "r"]:
		var free: Basis = rel[h]; var on: Basis = (parts["a" + h].basis * parts["f" + h].basis).inverse() * Basis.from_euler(ph.gr)
		parts["h" + h].basis = Basis(free.get_rotation_quaternion().slerp(on.get_rotation_quaternion(), grip.x if h == "l" else grip.y))
		var bend: float = ph.kl + ph.tl if h == "l" else ph.kr + ph.tr
		parts["t" + h].rotation.x = -clampf(bend, -0.7, 0.5)
	if anim in [IDLE, WALK, RUN, AIM, CROUCH, TALK, SALUTE, CHEER, DANCE]: # feet, or a knee, on the ground
		var k: float = fit.k; var need := 0.0
		for q in [[ph.tl, ph.kl], [ph.tr, ph.kr]]: need = maxf(need, maxf((cos(q[0]) * Soldier.THIGH + cos(q[0] + q[1]) * Soldier.SHIN + Soldier.ANKLE) * k, (cos(q[0]) * Soldier.THIGH + 0.07) * k))
		hip.position.y = need + 0.02 * k + (absf(c) * 0.03 * go if run else 0.0)
	_copy()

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
