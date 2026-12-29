class_name Hands
extends RefCounted
## Hands that close round things. The shapes come from art/blender/hands.py: a hand hangs from its wrist with the fingers towards -y, the palm facing -z, and the right thumb towards +x.
## person.gd says where each hand should be; this class turns it the way a real wrist would.

const SIZE := {"man": 0.96, "woman": 0.85}
## The middle of what the fingers are closed round.
const MIDDLE := {"fist": Vector3(0.015, -0.090, -0.024), "trigger": Vector3(0.015, -0.092, -0.024), "hold": Vector3(0.0157, -0.106, -0.040)}
const GRIP := Vector3(0.0, -0.066, 0.062)      # the middle of the pistol grip on the M4, from the middle of the gun
const UNDER := Vector3(0.0, 0.044, -0.005)     # from the middle of the left hand to the middle of the barrel cover
## How much further forward than the player's own the left hand goes on each gun, and how far below the middle of the barrel cover its underside is.
const REACH := {"M4A1": Vector3(0, -0.006, -0.075), "AK-47": Vector3(0, -0.008, -0.045), "MP5": Vector3(0, -0.008, -0.035), "M24": Vector3(0, -0.006, -0.06), "SCAR-H": Vector3(0, -0.006, -0.03), "M82": Vector3(0, -0.006, -0.03), "M249": Vector3(0, -0.006, -0.02)}
## How high the sight is above the middle of the gun.
const SIGHT := {"AK-47": 0.066, "MP5": 0.0665, "M1014": 0.061, "M249": 0.1035, "SCAR-H": 0.1, "P90": 0.132}
static var all: ArrayMesh = null
static var shapes := {}
static var mats := {}

static func shape(n: String) -> ArrayMesh:
	if not shapes.has(n):
		if all == null: all = load("res://assets/people/hands.res")
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all.surface_get_arrays(all.surface_find_by_name(n))); shapes[n] = m
	return shapes[n]

static func material(glove: bool, col: Color) -> ShaderMaterial:
	var k := "%s%s" % [glove, col]
	if not mats.has(k): var m := ShaderMaterial.new(); m.shader = load("res://shaders/hand.gdshader"); m.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp")); m.set_shader_parameter("base", col); m.set_shader_parameter("glove", 1.0 if glove else 0.0); mats[k] = m
	return mats[k]

## Adds both hands to a skeleton. Bones 15 and 16 are the cuffs, 17 and 18 the hands.
static func add(s: Skeleton3D, who: String, tall: float, glove: bool, col: Color) -> Dictionary:
	var out := {}; var z := Transform3D(Basis.from_scale(Vector3.ONE * SIZE[who] * tall), Vector3.ZERO)
	for i in 2:
		var sk := Skin.new(); sk.add_bind(15 + i, z); sk.add_bind(17 + i, z); var pair := []
		for far in 2:
			var mi := MeshInstance3D.new(); mi.mesh = shape("%s_%s_relax" % ["lr"[i], ["near", "far"][far]]); mi.skin = sk; mi.material_override = material(glove, col); mi.custom_aabb = AABB(Vector3(-1.1, -.3, -1.1), Vector3(2.2, 2.6, 2.2)); s.add_child(mi); mi.skeleton = NodePath("..")
			mi.visibility_range_begin = 14.0 * far; mi.visibility_range_end = [14.0, 200.0][far]; pair.append(mi)
		out["lr"[i]] = pair
	return out

static func _fit(x: Vector3, y: Vector3) -> Basis: var a := x.normalized(); var b := (y - a * y.dot(a)).normalized(); return Basis(a, b, a.cross(b))

## Which way a hand faces when it holds a gun: b is the gun's own turn, sg is 1 for the right hand.
static func on_grip(b: Basis, sg: float) -> Basis: return b * _fit(Vector3(0, 0.966, -0.259) * sg, Vector3.BACK)
static func under(b: Basis) -> Basis: return b * Basis(_fit(Vector3(0, 0, 1), Vector3(-1, -0.75, 0)).z, -0.45) * _fit(Vector3(0, 0, 1), Vector3(-1, -0.75, 0)) # the fingers point up and a little forward
## The same for a steering wheel: at is where on the rim (0 is right, going round to the left), t how the wheel is tilted.
static func on_rim(t: Basis, at: float) -> Basis: return t * _fit(Vector3(-sin(at), cos(at), 0), Vector3.BACK)
static func on_bar(b: Basis) -> Basis: return b * _fit(Vector3(-1, 0, 0), Vector3(0, 0.25, 1))

## Turns a gripping hand round the thing it holds, and then a little across it, until it lines up with the forearm.
static func follow(b: Basis, fore: Vector3, round_ := 0.9, across := 0.45) -> Basis:
	var d := fore - b.x * fore.dot(b.x)
	if d.length() > 0.05: b = Basis(b.x, clampf((-b.y).signed_angle_to(d, b.x), -round_, round_)) * b
	d = fore - b.z * fore.dot(b.z)
	if d.length() > 0.05: b = Basis(b.z, clampf((-b.y).signed_angle_to(d, b.z), -across, across)) * b
	return b

## An empty hand carries on from the forearm, with the palm as near as it can get to facing one way.
static func loose(up: Vector3, palm: Vector3, flex := 0.0) -> Basis:
	var z := -(palm - up * palm.dot(up)); z = z.normalized() if z.length() > 0.05 else up.cross(Vector3.RIGHT).normalized()
	var b := Basis(up.cross(z), up, z); return Basis(b.x, flex) * b

## The cuff turns with the hand but stays in line with the arm.
static func cuff(hand: Basis, up: Vector3) -> Basis:
	var y := hand.y; var c := y.cross(up)
	return hand if c.length() < 0.001 else Basis(c.normalized(), y.angle_to(up)) * hand
