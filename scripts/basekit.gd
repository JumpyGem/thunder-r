class_name BaseKit
extends RefCounted
## Outdoor things that fill a military base. Each has a footprint [width, depth] used to keep it clear of everything else.

const F := {
	"containers": [14, 9], "fuel": [16, 11], "watertower": [8, 8], "mast": [7, 7], "tents": [24, 13], "court": [28, 16], "obstacle": [30, 10], "parade": [46, 26],
	"bunker": [8, 7], "substation": [11, 8], "picnic": [12, 9], "trailers": [16, 10], "parking": [27, 13], "radar": [9, 9], "supply": [12, 8], "monument": [9, 9], "tower": [4, 4],
	"bin": [0.8, 0.8], "bench": [1.9, 0.7], "barrels": [2.0, 1.4], "crates": [2.6, 1.9], "pallets": [1.5, 1.3], "tyres": [1.7, 0.9], "hedge": [4.0, 0.9], "planter": [1.7, 0.8],
	"lamp": [0.5, 0.5], "streettree": [1.3, 1.3], "cafeset": [2.4, 1.5], "postbox": [0.6, 0.6], "busstop": [3.8, 1.5], "fountain": [8, 8], "bandstand": [7, 7], "stall": [3.4, 2.6], "flowerbed": [5, 1.6], "park": [40, 26], "playground": [18, 12],
	"bikes": [2.6, 1.8], "bbq": [1.0, 0.7], "genset": [2.4, 1.3], "sandbags": [3.4, 1.0], "acunit": [1.2, 0.9], "washing": [3.4, 1.2], "cones": [2.4, 0.6], "sign": [1.6, 0.4],
}
## Small things that belong beside each kind of building.
const BESIDE := {
	"house": ["bin", "hedge", "bench", "bbq", "washing", "planter"], "house_l": ["bin", "hedge", "hedge", "bench", "bbq", "planter"], "barracks": ["bench", "bin", "bikes", "washing", "sandbags", "acunit"],
	"storehouse": ["crates", "pallets", "barrels", "crates", "pallets", "genset"], "garage": ["tyres", "barrels", "tyres", "crates", "cones", "pallets"], "hangar": ["barrels", "crates", "cones", "genset"],
	"hq": ["sandbags", "planter", "bench", "genset", "acunit", "sandbags"], "office": ["planter", "bench", "acunit", "bin", "sign", "hedge"], "classroom": ["bench", "bikes", "sign", "planter", "bin"], "rec": ["bench", "bikes", "planter", "bbq", "bin"],
	"mess": ["bin", "bin", "crates", "bench", "acunit", "planter"], "hospital": ["bench", "planter", "genset", "sign", "acunit", "hedge"], "armoury": ["sandbags", "crates", "sandbags", "barrels"], "missile": ["sandbags", "genset", "sign", "barrels"],
	"brig": ["sandbags", "bin", "sign"], "store": ["bikes", "bin", "crates", "planter", "bench"], "tower": ["genset", "barrels"], "range": ["sandbags", "crates"], "yard": ["bench", "bench", "crates"], "silo": ["sandbags"],
}

## A leafy tree; one in the street stands in a small square of earth.
static func _tree(k: Kit, p: Vector3, rng: RandomNumberGenerator, street: bool) -> void:
	var h := rng.randf_range(4.2, 5.4) if street else rng.randf_range(5.0, 7.0)
	var g: Color = [Color("4f8a3a"), Color("5f9442"), Color("46793a"), Color("7a9440")][rng.randi() % 4]
	if street: k.box(p + Vector3(0, 0.06, 0), Vector3(1.3, 0.08, 1.3), Color("5a4634"), false)
	var a := rng.randf() * TAU
	k.plants.append(k.xf * Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * h / 7.6 * (0.96 + 0.02 * g.r)), p))
	var post := Kit.new(); post.xf = k.xf; post.cyl(p + Vector3(0, h * 0.28, 0), 0.2, h * 0.56, g, Vector3.UP, 7, 0.16, true); k.solid.append_array(post.solid)

## Something you cannot walk or shoot through, not drawn.
static func _stop(k: Kit, c: Vector3, s: Vector3) -> void:
	var g := k.V.size(); k.box(c, s, Color.WHITE); k.V.resize(g); k.N.resize(g); k.C.resize(g); k.I.resize(g / 4 * 6)

static func draw(k: Kit, t: String, f: int, rng: RandomNumberGenerator) -> void:
	var camo: Color = D.FACTIONS[f].camo.lightened(0.12)
	var c2: Color = D.FACTIONS[f].camo2.lightened(0.1)
	var gold: Color = D.FACTIONS[f].col
	var con := Color("9a9a92")
	var met := Color("8d949a")
	var wood := Color("8f6b45")
	var sand := Color("b5a27a")
	var pad := func(w: float, d: float, c: Color): k.box(Vector3(0, 0.03, 0), Vector3(w, 0.1, d), c)
	match t:
		"containers":
			pad.call(14, 9, con)
			var cs := [camo, Color("8c4634"), Color("3f5f78"), c2, Color("a08a3c")]
			for i in 3:
				for j in 2:
					if j == 1 and i == 2: continue
					var c: Color = cs[rng.randi() % 5]
					var p := Vector3(0.3 * j, 1.38 + j * 2.6, -2.9 + i * 2.9)
					var g := k.C.size(); k.box(p, Vector3(12, 2.55, 2.4), c)
					for e in [-1, 1]: # ribbed sides, a frame, and doors with their locking bars
						for q in 26: k.box(p + Vector3(-5.6 + q * 0.448, 0, e * 1.21), Vector3(0.2, 2.25, 0.07), c, false)
						for y in [-1.2, 1.2]: k.box(p + Vector3(0, y, e * 1.22), Vector3(12.06, 0.16, 0.1), c.darkened(0.2), false)
						for x in [-1, 1]: k.box(p + Vector3(x * 5.95, 0, e * 1.2), Vector3(0.18, 2.6, 0.14), c.darkened(0.2), false)
					for z in [-0.85, -0.3, 0.3, 0.85]: k.cyl(p + Vector3(6.06, 0, z), 0.03, 2.35, Color("9aa0a3"), Vector3.UP, 6); k.box(p + Vector3(6.1, -0.25, z + 0.1), Vector3(0.03, 0.06, 0.3), Color("9aa0a3"), false)
					k.box(p + Vector3(6.01, 0, 0), Vector3(0.05, 2.35, 0.03), Color("1d1e20"), false); Fort.metal(k, g)
		"fuel":
			pad.call(16, 11, con)
			for z in [-2.6, 2.6]:
				k.cyl(Vector3(-1, 2.0, z), 1.6, 10, Color("d6d8d4"), Vector3.RIGHT, 12, -1, true); k.box(Vector3(-1, 2.0, z), Vector3(0.5, 3.3, 3.3), gold.darkened(0.1), false)
				for x in [-4.5, 2.5]: k.box(Vector3(x, 0.4, z), Vector3(0.6, 0.9, 2.4), con.darkened(0.2))
			k.box(Vector3(6, 1.0, 0), Vector3(1.2, 1.9, 2.0), camo); k.cyl(Vector3(5.0, 0.5, 0), 0.09, 3.6, met, Vector3.BACK, 6)
			for z in [-5.2, 5.2]: k.box(Vector3(0, 0.35, z), Vector3(15.6, 0.6, 0.25), con)
		"watertower":
			for x in [-2.4, 2.4]:
				for z in [-2.4, 2.4]: k.box(Vector3(x, 6, z), Vector3(0.3, 12, 0.3), met)
			for y in [4.0, 8.0]:
				for s in [-2.4, 2.4]: k.box(Vector3(0, y, s), Vector3(4.8, 0.16, 0.16), met, false); k.box(Vector3(s, y, 0), Vector3(0.16, 0.16, 4.8), met, false)
			k.cyl(Vector3(0, 14, 0), 3.4, 4.2, camo, Vector3.UP, 14, -1, true); k.cyl(Vector3(0, 16.8, 0), 3.6, 1.4, c2, Vector3.UP, 14, 0.2); k.cyl(Vector3(0, 6, 0), 0.25, 12, met)
		"mast":
			pad.call(7, 7, con)
			for x in [-1, 1]:
				for z in [-1, 1]: k.taper(Vector3(x * 0.9, 13, z * 0.9), Vector3(0.2, 26, 0.2), Vector2.ONE, Color("b8433a"))
			for y in range(1, 13): k.box(Vector3(0, y * 2.0, 0), Vector3(1.9, 0.1, 1.9), Color.WHITE if y % 2 else Color("b8433a"), false)
			for y in [18.0, 22.0]: k.cyl(Vector3(0, y, 1.3), 0.8, 0.3, Color("dfe2e2"), Vector3.BACK, 10)
			k.box(Vector3(2.4, 1.0, 2.2), Vector3(1.4, 2.0, 1.4), camo); k.box(Vector3(0, 26.3, 0), Vector3(0.3, 0.5, 0.3), Color("ff403080"), false)
		"tents":
			for i in 4:
				var x := -9.0 + i * 6.0
				for z in [-3.6, 3.6]:
					var g := k.C.size(); var cl: Color = (camo if i % 2 else c2).lightened(0.18); var e := signf(z) # canvas walls, a pitched roof with a fly, flaps tied back
					k.box(Vector3(x, 0.62, z), Vector3(4.3, 1.24, 5.4), cl); k.taper(Vector3(x, 1.95, z), Vector3(4.3, 1.42, 5.4), Vector2(0.05, 1), cl)
					for s in [-1, 1]:
						k.quad(Vector3(x + s * 2.45, 1.10, z - s * 2.85), Vector3(x + s * 0.02, 2.74, z - s * 2.85), Vector3(x + s * 0.02, 2.74, z + s * 2.85), Vector3(x + s * 2.45, 1.10, z + s * 2.85), cl.darkened(0.06))
						k.quad(Vector3(x + s * 2.45, 1.08, z + s * 2.85), Vector3(x + s * 0.02, 2.70, z + s * 2.85), Vector3(x + s * 0.02, 2.70, z - s * 2.85), Vector3(x + s * 2.45, 1.08, z - s * 2.85), cl.darkened(0.4))
						k.box(Vector3(x + s * 0.68, 0.95, z + e * 2.78), Vector3(0.22, 1.9, 0.12), cl.darkened(0.1), false)
					for q in range(g, k.C.size()): k.C[q].a = 0.93
					k.box(Vector3(x, 0.92, z + e * 2.72), Vector3(1.16, 1.84, 0.05), Color("14170f"), false)
					for s in [-1, 1]:
						for q in [-2.7, 0.0, 2.7]: # guy ropes and pegs
							var a := Vector3(x + s * 2.42, 1.12, z + q); var b := Vector3(x + s * 2.95, 0.03, z + q); var m := k.xf; k.xf = m * Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2); k.box(Vector3.ZERO, Vector3(0.018, a.distance_to(b), 0.018), Color("b9b29c"), false); k.xf = m; k.box(b + Vector3(0, 0.08, 0), Vector3(0.05, 0.22, 0.05), wood, false)
			k.box(Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 0.8), wood)
		"court":
			pad.call(28, 16, Color("7a4a3a"))
			for x in [-13.4, 0.0, 13.4]: k.box(Vector3(x, 0.09, 0), Vector3(0.12, 0.02, 14.6), Color.WHITE, false)
			for z in [-7.3, 7.3]: k.box(Vector3(0, 0.09, z), Vector3(26.9, 0.02, 0.12), Color.WHITE, false)
			for s in [-1, 1]: k.box(Vector3(s * 13.2, 1.7, 0), Vector3(0.2, 3.4, 0.2), met); k.box(Vector3(s * 12.7, 3.3, 0), Vector3(0.08, 1.1, 1.8), Color("e8e8e4"), false); k.cyl(Vector3(s * 12.3, 3.0, 0), 0.3, 0.05, Color("d0632a"), Vector3.UP, 10)
		"obstacle":
			k.box(Vector3(0, 0.02, 0), Vector3(30, 0.08, 10), Color("8a7350"))
			for z in [-2.5, 2.5]:
				k.box(Vector3(-12, 1.2, z), Vector3(0.25, 2.3, 3.4), wood); k.box(Vector3(-7, 0.45, z), Vector3(3.4, 0.12, 0.35), wood)
				for i in 5: k.cyl(Vector3(-3.0 + i * 0.95, 0.2, z + (0.5 if i % 2 else -0.5)), 0.42, 0.3, Color("222425"), Vector3.UP, 10)
				for x in [4.0, 9.0]:
					for q in [-1.6, 1.6]: k.box(Vector3(x, 1.5, z + q), Vector3(0.18, 3, 0.18), wood)
				for i in 9: k.box(Vector3(4.0 + i * 0.62, 2.9, z), Vector3(0.09, 0.09, 3.2), met, false)
				k.taper(Vector3(12.6, 0.9, z), Vector3(2.6, 1.7, 3.2), Vector2(0.1, 1), wood)
		"parade":
			pad.call(46, 26, Color("6a6c69"))
			for i in 7:
				for j in 4: k.box(Vector3(-15 + i * 5, 0.09, -4 + j * 4), Vector3(0.7, 0.02, 0.7), Color("e4e4dc"), false)
			k.box(Vector3(0, 0.5, -11), Vector3(10, 1.0, 3), wood); k.box(Vector3(-5.8, 0.25, -11), Vector3(1.6, 0.5, 2), wood); k.box(Vector3(0, 1.6, -10.2), Vector3(0.8, 1.2, 0.5), c2)
			for x in [-12, 12]: k.cyl(Vector3(x, 4, -11), 0.07, 8, met); k.box(Vector3(x + 1.0, 7.1, -11), Vector3(1.9, 1.3, 0.05), gold, false)
		"bunker":
			_stop(k, Vector3(0, 0.77, -2.8), Vector3(7.0, 1.5, 0.7)); Fort.sacks(k, Vector3(0, 0, -2.8), 0.0, 7.0, 8, rng)
			for s in [-3.2, 3.2]: _stop(k, Vector3(s, 0.77, 0), Vector3(0.7, 1.5, 5)); Fort.sacks(k, Vector3(s, 0, 0), PI / 2, 5.0, 8, rng)
			k.box(Vector3(0, 2.5, -0.6), Vector3(7.4, 0.2, 5), c2)
			for x in [-3.2, 3.2]: k.box(Vector3(x, 2.0, -2.8), Vector3(0.2, 0.9, 0.2), wood)
			k.box(Vector3(1, 0.4, 0.6), Vector3(1.4, 0.8, 0.8), camo)
		"substation":
			pad.call(11, 8, con)
			for x in [-3.0, 0.5]: k.box(Vector3(x, 1.2, 0), Vector3(2.2, 2.2, 2.6), Color("7c8a86")); k.box(Vector3(x, 1.2, 1.5), Vector3(1.8, 1.7, 0.3), Color("69756f"), false); k.cyl(Vector3(x - 0.5, 2.7, 0), 0.12, 0.8, Color("8a5a3a")); k.cyl(Vector3(x + 0.5, 2.7, 0), 0.12, 0.8, Color("8a5a3a"))
			k.box(Vector3(4, 1.0, 0), Vector3(1.4, 2.0, 3.0), camo); k.box(Vector3(4, 1.4, 1.52), Vector3(0.5, 0.5, 0.04), Color("e8c22a"), false)
			for x in [-5.4, 5.4]: k.box(Vector3(x, 1.0, 0), Vector3(0.06, 2.0, 8), met)
			k.box(Vector3(0, 1.0, -3.95), Vector3(10.8, 2.0, 0.06), met)
		"picnic":
			for x in [-3.4, 3.4]: k.box(Vector3(x, 0.74, 0.6), Vector3(2.2, 0.08, 0.9), wood); k.box(Vector3(x, 0.36, 0.6), Vector3(0.3, 0.7, 0.6), wood.darkened(0.2)); k.box(Vector3(x, 0.42, 1.5), Vector3(2.2, 0.08, 0.35), wood); k.box(Vector3(x, 0.42, -0.3), Vector3(2.2, 0.08, 0.35), wood)
			for x in [-5.5, 5.5]:
				for z in [-2.6, 3.4]: k.box(Vector3(x, 1.35, z), Vector3(0.18, 2.7, 0.18), wood)
			k.taper(Vector3(0, 3.1, 0.4), Vector3(12, 0.9, 7.4), Vector2(1, 0.1), c2)
		"trailers":
			pad.call(16, 10, Color("5b5d5b"))
			for i in 3:
				var z := -3.2 + i * 3.2
				k.box(Vector3(0.6, 1.95, z), Vector3(9.5, 2.0, 2.3), [camo, c2, Color("6f7467")][i]); k.box(Vector3(-0.2, 0.8, z), Vector3(12, 0.25, 1.0), Color("2a2c2b"), false)
				for x in [2.6, 3.9]: k.cyl(Vector3(x, 0.5, z), 0.48, 2.3, Color("1d1e20"), Vector3.BACK, 10)
				k.box(Vector3(-3.2, 0.4, z), Vector3(0.2, 0.8, 1.2), met)
		"parking":
			pad.call(27, 13, Color("505251"))
			for i in 10: k.box(Vector3(-13 + i * 2.9, 0.09, -3.2), Vector3(0.12, 0.02, 5.4), Color("e4e4dc"), false)
			for i in 9: k.box(Vector3(-11.6 + i * 2.9, 0.16, -5.9), Vector3(1.8, 0.16, 0.25), con)
			for x in [-13.3, 13.3]: k.cyl(Vector3(x, 0.5, 5.8), 0.1, 1.0, gold)
		"radar":
			pad.call(9, 9, con); k.box(Vector3(0, 1.4, 0), Vector3(3.2, 2.7, 3.2), camo); k.cyl(Vector3(0, 3.4, 0), 0.3, 1.6, met)
			k.cyl(Vector3(0, 5.2, 0.3), 2.6, 0.8, Color("dfe2e2"), Vector3(0, 0.5, 1).normalized(), 14, 1.2); k.cyl(Vector3(0, 5.8, 1.6), 0.08, 2.0, met, Vector3(0, 0.5, 1).normalized(), 6)
		"supply":
			pad.call(12, 8, con)
			for i in 9:
				var p := Vector3(-4.4 + (i % 3) * 3.6, 0, -2.4 + (i / 3) * 2.4)
				var n := rng.randi_range(1, 2)
				k.box(p + Vector3(0, 0.12, 0), Vector3(2.1, 0.12, 1.7), wood, false)
				for y in n: Fort._crate(k, p + Vector3(0, 0.18 + y * 1.13, 0), Vector3(2.0, 1.1, 1.6), camo if (i + y) % 2 else Color("8b7a4c"))
		"monument":
			pad.call(9, 9, Color("b5b1a4"))
			k.box(Vector3(0, 0.4, 0), Vector3(4, 0.7, 4), Color("c9c5b8")); k.taper(Vector3(0, 3.4, 0), Vector3(1.6, 5.4, 1.6), Vector2(0.55, 0.55), Color("d8d4c8")); k.box(Vector3(0, 1.7, 0.72), Vector3(0.9, 0.9, 0.12), gold, false)
			for x in [-3.8, 3.8]: k.box(Vector3(x, 0.4, 0), Vector3(0.7, 0.6, 5), Color("4f7a3c"))
		"tower":
			for x in [-1.5, 1.5]:
				for z in [-1.5, 1.5]: k.box(Vector3(x, 3.2, z), Vector3(0.25, 6.4, 0.25), wood)
			k.box(Vector3(0, 6.4, 0), Vector3(4, 0.2, 4), wood); k.box(Vector3(0, 9.0, 0), Vector3(4.6, 0.2, 4.6), c2)
			for s in [-1.9, 1.9]: k.box(Vector3(0, 6.95, s), Vector3(4, 1.0, 0.12), camo); k.box(Vector3(s, 6.95, 0), Vector3(0.12, 1.0, 4), camo); for q in [-1.9, 1.9]: k.box(Vector3(s, 7.7, q), Vector3(0.15, 2.6, 0.15), wood, false)
			for i in 14: k.box(Vector3(0, 0.4 + i * 0.44, 1.75), Vector3(0.7, 0.06, 0.08), wood, false)
			k.box(Vector3(1.2, 7.8, 2.0), Vector3(0.4, 0.3, 0.4), Color("fff1cf80"), false)
		"lamp":
			k.cyl(Vector3(0, 0.25, 0), 0.14, 0.5, Color("23292c"), Vector3.UP, 8); k.cyl(Vector3(0, 2.4, 0), 0.055, 4.4, Color("23292c"), Vector3.UP, 6)
			k.taper(Vector3(0, 4.85, 0), Vector3(0.24, 0.5, 0.24), Vector2(1.6, 1.6), Color("fff1cf80"), false); k.taper(Vector3(0, 5.2, 0), Vector3(0.5, 0.2, 0.5), Vector2(0.2, 0.2), Color("23292c"), false)
		"streettree": _tree(k, Vector3.ZERO, rng, true)
		"cafeset":
			k.cyl(Vector3(0, 0.36, 0), 0.05, 0.72, met, Vector3.UP, 6); k.cyl(Vector3(0, 0.74, 0), 0.45, 0.05, Color("e8e4da"), Vector3.UP, 12, -1, true)
			k.cyl(Vector3(0, 1.5, 0), 0.03, 1.6, Color("d9d5c8"), Vector3.UP, 6); k.cyl(Vector3(0, 2.35, 0), 1.15, 0.45, [Color("a8353a"), Color("2f5d50"), Color("33507a")][rng.randi() % 3], Vector3.UP, 8, 0.05)
			for x in [-0.85, 0.85]: k.box(Vector3(x, 0.45, 0), Vector3(0.42, 0.05, 0.42), wood); k.box(Vector3(x * 1.22, 0.72, 0), Vector3(0.04, 0.5, 0.42), wood, false); k.box(Vector3(x, 0.22, 0), Vector3(0.3, 0.44, 0.3), Color("3b4043"), false)
		"postbox": k.cyl(Vector3(0, 0.7, 0), 0.24, 1.4, Color("b3261e"), Vector3.UP, 12, -1, true); k.cyl(Vector3(0, 1.46, 0), 0.28, 0.14, Color("b3261e"), Vector3.UP, 12, 0.18); k.box(Vector3(0, 1.15, 0.235), Vector3(0.24, 0.05, 0.03), Color("1d1e20"), false)
		"busstop":
			for x in [-1.8, 1.8]: k.box(Vector3(x, 1.2, -0.6), Vector3(0.08, 2.4, 0.08), Color("30363a"))
			k.box(Vector3(0, 2.42, -0.1), Vector3(3.8, 0.1, 1.5), Color("30363a")); k.box(Vector3(0, 1.3, -0.62), Vector3(3.5, 1.7, 0.04), Color("9fc6d4")); k.box(Vector3(0, 0.45, -0.35), Vector3(2.6, 0.07, 0.4), wood)
			for x in [-1.0, 1.0]: k.box(Vector3(x, 0.22, -0.35), Vector3(0.07, 0.44, 0.3), met, false)
			k.box(Vector3(1.75, 2.75, 0.5), Vector3(0.06, 0.55, 0.55), Color("2f5da8"), false)
		"fountain":
			k.cyl(Vector3(0, 0.05, 0), 4.0, 0.1, Color("bcb5a4"), Vector3.UP, 20, -1, true); k.cyl(Vector3(0, 0.35, 0), 3.0, 0.6, Color("cfc9b8"), Vector3.UP, 20, -1, true); k.cyl(Vector3(0, 0.67, 0), 2.6, 0.04, Color("5f9fc4"), Vector3.UP, 20)
			k.cyl(Vector3(0, 1.1, 0), 0.35, 1.4, Color("cfc9b8"), Vector3.UP, 10, 0.25, true); k.cyl(Vector3(0, 1.85, 0), 0.5, 0.3, Color("cfc9b8"), Vector3.UP, 12, 1.2, true); k.cyl(Vector3(0, 2.0, 0), 1.08, 0.04, Color("5f9fc4"), Vector3.UP, 12)
			for i in 8: var d := Vector2.from_angle(TAU * i / 8.0); k.box(Vector3(d.x * 1.25, 1.3, d.y * 1.25), Vector3(0.07, 1.3, 0.07), Color("b9dcec"), false)
			k.cyl(Vector3(0, 2.5, 0), 0.1, 1.0, Color("d3ebf5"), Vector3.UP, 6, 0.03)
		"bandstand":
			k.cyl(Vector3(0, 0.3, 0), 3.3, 0.6, Color("b5ae9d"), Vector3.UP, 8, -1, true); k.box(Vector3(0, 0.15, 3.3), Vector3(1.6, 0.3, 0.6), Color("b5ae9d"))
			for i in 8: var d := Vector2.from_angle(TAU * i / 8.0) * 3.0; k.cyl(Vector3(d.x, 2.0, d.y), 0.07, 2.9, Color("ece6d8"), Vector3.UP, 6)
			k.cyl(Vector3(0, 4.2, 0), 3.7, 1.5, Color("3f6b5c"), Vector3.UP, 8, 0.15); k.cyl(Vector3(0, 5.1, 0), 0.1, 0.5, gold, Vector3.UP, 6)
		"stall":
			var c: Color = [Color("a8353a"), Color("2f5d50"), Color("33507a"), Color("c98a2b")][rng.randi() % 4]
			k.box(Vector3(0, 0.45, 0.4), Vector3(3.0, 0.9, 1.0), wood)
			for x in [-1.5, 1.5]: for z in [-1.0, 1.0]: k.box(Vector3(x, 1.2, z), Vector3(0.07, 2.4, 0.07), Color("d9d5c8"), false)
			for i in 6: k.taper(Vector3(-1.33 + i * 0.53, 2.6, 0), Vector3(0.53, 0.4, 2.6), Vector2(1, 0.35), c if i % 2 == 0 else Color("ece6d8"), false)
			for i in 5: k.box(Vector3(-1.15 + i * 0.57, 0.99, 0.4), Vector3(0.48, 0.18, 0.8), [Color("c8553d"), Color("d9b23c"), Color("5a8a45"), Color("d98a3c"), Color("7a4a6b")][i], false)
		"flowerbed":
			k.box(Vector3(0, 0.15, 0), Vector3(5, 0.3, 1.6), con)
			for i in 14: k.taper(Vector3(-2.2 + (i % 7) * 0.73, 0.48, -0.35 + (i / 7) * 0.7), Vector3(0.5, 0.4, 0.5), Vector2(0.4, 0.4), [Color("d9b23c"), Color("c8553d"), Color("e8e4da"), Color("9a5fa0")][rng.randi() % 4], false)
		"park":
			k.box(Vector3(0, 0.02, 0), Vector3(40, 0.06, 26), Color("567d3c"))
			var path := Color("c9b993")
			k.box(Vector3(0, 0.05, 2.5), Vector3(2.4, 0.05, 21), path, false); k.box(Vector3(0, 0.052, 3), Vector3(34, 0.05, 2.2), path, false)
			for sx in [-1.0, 1.0]: k.box(Vector3(sx * 11.0, 0.45, 12.7), Vector3(17.6, 0.9, 0.5), Color("4f7a3c")); k.box(Vector3(sx * 19.7, 0.45, 0), Vector3(0.5, 0.9, 25), Color("4f7a3c")); k.box(Vector3(sx * 1.9, 1.2, 12.7), Vector3(0.4, 2.4, 0.4), Color("a4573f"))
			k.box(Vector3(0, 0.45, -12.7), Vector3(39.6, 0.9, 0.5), Color("4f7a3c"))
			k.cyl(Vector3(-10.5, 0.05, -5), 5.6, 0.12, Color("bcb5a4"), Vector3.UP, 20); k.cyl(Vector3(-10.5, 0.08, -5), 5.1, 0.1, Color("5f9fc4"), Vector3.UP, 20)
			for q in [Vector2(-11.5, -4), Vector2(-8.6, -6.4), Vector2(-9.4, -3.4)]: k.taper(Vector3(q.x, 0.22, q.y), Vector3(0.25, 0.2, 0.42), Vector2(0.6, 0.7), Color("f0ece0"), false); k.box(Vector3(q.x, 0.38, q.y + 0.2), Vector3(0.1, 0.2, 0.1), Color("2f6b4a"), false)
			for q in [Vector2(-6, 5.2), Vector2(6, 5.2), Vector2(12, 5.2)]: k.box(Vector3(q.x, 0.45, q.y), Vector3(1.8, 0.07, 0.45), wood); k.box(Vector3(q.x, 0.78, q.y + 0.22), Vector3(1.8, 0.4, 0.06), wood); k.box(Vector3(q.x, 0.22, q.y), Vector3(1.5, 0.4, 0.3), Color("3b4043"), false)
			for q in [Vector2(-17, 9), Vector2(-17, -10), Vector2(17, 9), Vector2(9, -9), Vector2(16, -7), Vector2(3, -7), Vector2(8, 9), Vector2(-8, 9.5)]: _tree(k, Vector3(q.x, 0, q.y), rng, false)
			for q in [Vector2(5.5, -1.5), Vector2(12, -1.5)]:
				for i in 10: k.taper(Vector3(q.x - 1.6 + (i % 5) * 0.8, 0.25, q.y - 0.4 + (i / 5) * 0.8), Vector3(0.55, 0.45, 0.55), Vector2(0.4, 0.4), [Color("d9b23c"), Color("c8553d"), Color("e8e4da"), Color("9a5fa0")][rng.randi() % 4], false)
		"playground":
			pad.call(18, 12, Color("b98a5a"))
			for x in [-7.5, -3.5]: for z in [-1.0, 1.0]: k.box(Vector3(x, 1.2, -2 + z * 0.9), Vector3(0.1, 2.5, 0.1), Color("2f5da8"))
			k.box(Vector3(-5.5, 2.4, -2), Vector3(4.1, 0.12, 0.12), Color("2f5da8"), false)
			for x in [-6.5, -4.6]: k.box(Vector3(x, 0.55, -2), Vector3(0.55, 0.05, 0.25), Color("1d1e20"), false); for s in [-0.25, 0.25]: k.box(Vector3(x + s, 1.45, -2), Vector3(0.03, 1.8, 0.03), met, false)
			k.box(Vector3(3, 1.6, -2.5), Vector3(1.6, 0.12, 1.6), Color("d9b23c")); for x in [2.3, 3.7]: for z in [-3.2, -1.8]: k.box(Vector3(x, 1.5, z), Vector3(0.12, 3.0, 0.12), Color("c0392b"))
			k.taper(Vector3(3, 3.3, -2.5), Vector3(2.0, 0.8, 2.0), Vector2(0.05, 0.05), Color("2f8a5a"), false)
			k.quad(Vector3(2.5, 1.65, -1.7), Vector3(3.5, 1.65, -1.7), Vector3(3.5, 0.2, 1.6), Vector3(2.5, 0.2, 1.6), Color("d5d8d8"), true); k.quad(Vector3(2.5, 0.2, 1.6), Vector3(3.5, 0.2, 1.6), Vector3(3.5, 1.65, -1.7), Vector3(2.5, 1.65, -1.7), Color("a9adad"))
			k.cyl(Vector3(-4.5, 0.3, 3.2), 1.3, 0.14, Color("c0392b"), Vector3.UP, 14, -1, true); k.cyl(Vector3(-4.5, 0.6, 3.2), 0.05, 1.1, met, Vector3.UP, 6)
			k.box(Vector3(6.4, 0.6, 3), Vector3(3.4, 0.08, 0.3), Color("d9b23c")); k.box(Vector3(6.4, 0.3, 3), Vector3(0.3, 0.6, 0.4), Color("2f5da8"))
			for z in [-5.9, 5.9]: k.box(Vector3(-5.5 if z > 0 else 0.0, 0.5, z), Vector3(7 if z > 0 else 18, 0.06, 0.06), Color("ece6d8")); k.box(Vector3(5.5, 0.5, z), Vector3(7, 0.06, 0.06), Color("ece6d8"))
		"bin": var g := k.C.size(); k.box(Vector3(0, 0.55, 0), Vector3(0.65, 1.1, 0.65), c2); k.box(Vector3(0, 1.13, 0), Vector3(0.72, 0.08, 0.72), Color("2a2c2b"), false); Fort.metal(k, g)
		"bench":
			k.box(Vector3(0, 0.45, 0.05), Vector3(1.8, 0.07, 0.45), wood); k.box(Vector3(0, 0.78, -0.2), Vector3(1.8, 0.4, 0.06), wood)
			for x in [-0.7, 0.7]: k.box(Vector3(x, 0.22, 0), Vector3(0.08, 0.44, 0.45), Color("3b4043"), false)
		"barrels":
			var bc := [camo, Color("9c4a2f"), Color("3f5f78")]
			for q in [Vector2(-.6, -.3), Vector2(.05, -.3), Vector2(.7, -.25), Vector2(-.25, .35), Vector2(.45, .35)]: var c: Color = bc[rng.randi() % 3]; Fort._barrel(k, Vector3(q.x, 0, q.y), c)
		"crates":
			for q in [Vector3(-.7, .45, -.4), Vector3(.35, .45, -.4), Vector3(-.65, .45, .5), Vector3(-.3, 1.35, -.35)]: Fort._crate(k, q - Vector3(0, 0.44, 0), Vector3(0.95, 0.88, 0.85), Color("6f6a45").lightened(rng.randf() * 0.12))
			k.box(Vector3(0.7, 0.25, 0.5), Vector3(0.9, 0.5, 0.5), camo)
		"pallets": for i in 6: k.box(Vector3(0, 0.1 + i * 0.16, 0), Vector3(1.3, 0.09, 1.1), wood.lightened(0.08 * (i % 2)))
		"tyres": for x in [-0.42, 0.42]: for i in (4 if x < 0 else 3): k.cyl(Vector3(x, 0.13 + i * 0.25, 0), 0.4, 0.23, Color("222425").lightened(0.04 * (i % 2)), Vector3.UP, 10, -1, true)
		"hedge": k.taper(Vector3(0, 0.55, 0), Vector3(4, 1.1, 0.85), Vector2(0.98, 0.8), Color("4f7a3c"))
		"planter":
			k.box(Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 0.7), con)
			for i in 4: k.taper(Vector3(-0.55 + i * 0.37, 0.7, 0), Vector3(0.34, 0.45, 0.4), Vector2(0.5, 0.5), [Color("5a8a45"), Color("c8553d"), Color("5a8a45"), Color("d9b23c")][i], false)
		"bikes":
			k.box(Vector3(0, 0.7, -0.75), Vector3(2.5, 0.06, 0.06), met)
			for i in 3:
				var x := -0.8 + i * 0.8
				for z in [-0.42, 0.55]: k.cyl(Vector3(x, 0.34, z), 0.32, 0.05, Color("222425"), Vector3.RIGHT, 10)
				k.box(Vector3(x, 0.6, 0.05), Vector3(0.05, 0.08, 0.8), [Color("b8433a"), Color("3f6f9a"), Color("4f7a3c")][i], false); k.box(Vector3(x, 0.9, -0.35), Vector3(0.45, 0.04, 0.05), Color("222425"), false); k.box(Vector3(x, 0.88, 0.4), Vector3(0.14, 0.06, 0.24), Color("222425"), false)
		"bbq": k.box(Vector3(0, 0.85, 0), Vector3(0.9, 0.4, 0.55), Color("2a2c2b")); for x in [-0.35, 0.35]: k.box(Vector3(x, 0.33, 0), Vector3(0.06, 0.66, 0.45), met, false)
		"genset": var g := k.C.size(); k.box(Vector3(0, 0.75, 0), Vector3(2.2, 1.3, 1.1), Color("b79a3a")); k.box(Vector3(0, 0.8, 0.56), Vector3(1.4, 0.7, 0.03), Color("2a2c2b"), false); k.cyl(Vector3(0.8, 1.7, 0), 0.07, 0.6, met); Fort.metal(k, g)
		"sandbags":
			Fort.sacks(k, Vector3.ZERO, 0.0, 3.4, 4, rng, 2); Fort.sacks(k, Vector3(0, 0.76, 0), 0.0, 2.8, 1, rng)
			_stop(k, Vector3(0, 0.46, 0), Vector3(3.2, 0.92, 0.6)) # what stops you and bullets
		"acunit": var g := k.C.size(); k.box(Vector3(0, 0.5, 0), Vector3(1.1, 0.9, 0.7), Color("c9ccc8")); k.cyl(Vector3(0, 0.5, 0.36), 0.32, 0.03, Color("3b4043"), Vector3.BACK, 10); Fort.metal(k, g)
		"washing":
			for x in [-1.6, 1.6]: k.box(Vector3(x, 0.95, 0), Vector3(0.08, 1.9, 0.08), met)
			k.box(Vector3(0, 1.85, 0), Vector3(3.2, 0.02, 0.02), Color.WHITE, false)
			for i in 4: k.box(Vector3(-1.1 + i * 0.75, 1.5, 0), Vector3(0.5, 0.66, 0.03), [camo, Color("dedbd0"), c2, Color("7a8f9f")][i], false)
		"cones": for i in 3: k.cyl(Vector3(-0.8 + i * 0.8, 0.32, 0), 0.17, 0.6, Color("e0672a"), Vector3.UP, 8, 0.03); k.box(Vector3(-0.8 + i * 0.8, 0.03, 0), Vector3(0.42, 0.05, 0.42), Color("2a2c2b"), false)
		"sign": 
			for x in [-0.6, 0.6]: k.box(Vector3(x, 0.6, 0), Vector3(0.07, 1.2, 0.07), met, false)
			k.box(Vector3(0, 1.15, 0), Vector3(1.5, 0.65, 0.07), c2); k.box(Vector3(0, 1.15, 0.04), Vector3(1.3, 0.08, 0.02), gold, false); k.box(Vector3(-0.2, 1.0, 0.04), Vector3(0.9, 0.05, 0.02), Color.WHITE, false)
