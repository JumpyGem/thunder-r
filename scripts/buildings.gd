class_name Buildings
extends RefCounted
## Every building type, laid out room by room. Front door is on +z (street side).

const BR := Color("9c5f48")
const CR := Color("ddd3bd")
const WD := Color("a98a64")
const ST := Color("8f938e")

## type: [width, depth]
const SIZE := {
	"house": [9, 7], "house_l": [13, 9], "mansion": [26, 16], "barracks": [20, 9], "mess": [22, 14], "hospital": [24, 14], "armoury": [12, 9],
	"hq": [22, 15], "hangar": [34, 28], "garage": [24, 14], "tower": [7, 7], "missile": [14, 10], "brig": [14, 9], "store": [16, 11],
	"gunshop": [11, 8], "dealer": [20, 12], "petrol": [12, 14], "diner": [15, 10], "police": [15, 10], "furniture": [14, 10], "storehouse": [18, 12],
	"range": [16, 6], "yard": [22, 16], "silo": [9, 9], "townhouse": [9, 7], "estate": [12, 9],
	"shopflat": [9, 10], "flats": [18, 12], "bank": [14, 11], "townhall": [20, 14], "church": [11, 22], "school": [26, 12], "cinema": [17, 16], "firehouse": [18, 13],
	"office": [16, 10], "classroom": [14, 10], "rec": [16, 11], "terminal": [76, 22],
}
## Where the front door is, for buildings whose door is not in the middle.
const DOOR_X := {"townhouse": -1.2, "estate": -1.5, "shopflat": -2.6, "firehouse": 6.6}
## What each military's townsfolk paint their houses.
const PAINT := [["d9c9a8", "a4573f", "b7c2c4", "c9b48c", "8fa08a"], ["d8b27a", "c98f5e", "e3cfa4", "b9774f", "cfa988"], ["a9aaa2", "c8c6ba", "8f948f", "b8b09a", "d8d6cc"], ["9fc0c9", "e0d6b8", "d99f8a", "a9c2a0", "eceade"], ["7a6350", "5f6862", "8b7a66", "6f5a5a", "94948a"]]
const SHOPS := [["The Copper Kettle", "Corner Cafe", "Bluebell Tearoom"], ["Rise & Shine Bakery", "The Warm Loaf", "Crumbs"], ["Turn the Page Books", "The Book Nook", "Inkwell Books"], ["Threadwell Clothing", "Buttons & Co", "The Coat Rack"], ["Sharp Cuts", "The Barber's Chair", "Snips"]]
static var cache := {}
static var cache_lock := Mutex.new()

static func get_kit(type: String, fac: int, variant := 0) -> Kit:
	var key := "%s_%d_%d" % [type, fac, variant]
	cache_lock.lock()
	var had: Kit = cache.get(key)
	cache_lock.unlock()
	if had: return had
	var k := Kit.new()
	var s: Array = SIZE[type]
	k.size = Vector2(s[0], s[1])
	k.indoor = Kit.new()
	_make(k, type, fac, variant); Fort.fit(k, type, fac)
	cache_lock.lock()
	if cache.has(key): k = cache[key] # the loading thread got there first
	else: cache[key] = k
	cache_lock.unlock()
	return k

static func _shell(k: Kit, h: float, col: Color, fl: Color, front: Array, back := [], left := [], right := [], roof := "flat", rcol := Color("4a4f52")) -> void:
	var w := k.size.x
	var d := k.size.y
	k.ceiling = h
	k.box(Vector3(0, -0.45, 0), Vector3(w + 0.3, 0.9, d + 0.3), ST.darkened(0.25))
	k.box(Vector3(0, 0.005, 0), Vector3(w - 0.2, 0.03, d - 0.2), fl, false)
	k.wall(0, -w / 2, w / 2, d / 2, h, col, front)
	k.wall(0, -w / 2, w / 2, -d / 2, h, col, back)
	k.wall(1, -d / 2, d / 2, -w / 2, h, col, left)
	k.wall(1, -d / 2, d / 2, w / 2, h, col, right)
	k.box(Vector3(0, h + 0.06, 0), Vector3(w + 0.2, 0.12, d + 0.2), Color("e6e2d8"))
	if roof == "none": pass
	elif roof == "gable": k.gable(w, d, h + 0.12, d * 0.3, rcol, col)
	else:
		k.box(Vector3(0, h + 0.2, 0), Vector3(w + 0.3, 0.18, d + 0.3), rcol)
		for sx in [-1, 1]: k.box(Vector3(sx * (w / 2 + 0.05), h + 0.5, 0), Vector3(0.2, 0.5, d + 0.3), rcol.lightened(0.1))
		for sz in [-1, 1]: k.box(Vector3(0, h + 0.5, sz * (d / 2 + 0.05)), Vector3(w + 0.3, 0.5, 0.2), rcol.lightened(0.1))

## Storeys above the ground floor. They are for looks only: nobody can go up.
static func _upper(k: Kit, y0: float, n: int, h: float, col: Color, roof: String, rcol: Color) -> void:
	var w := k.size.x; var d := k.size.y; var top := y0 + n * h
	k.box(Vector3(0, (y0 + top) / 2, 0), Vector3(w + 0.1, top - y0, d + 0.1), col); k.weather()
	var trim := Color("e9e4d8"); var pane := Color("2f3f4a")
	for fl in n:
		var y := y0 + fl * h + h * 0.52
		k.box(Vector3(0, y0 + fl * h + 0.04, 0), Vector3(w + 0.3, 0.16, d + 0.3), trim, false)
		for side in 4:
			var L := w if side < 2 else d
			var m := maxi(1, int(L / 3.0)) if side < 2 else maxi(1, int(L / 5.0))
			k.xf = Transform3D(Basis(Vector3.UP, [0.0, PI, PI / 2, -PI / 2][side]), Vector3.ZERO)
			var z := (d if side < 2 else w) / 2.0 + 0.05
			for i in m:
				var x := (i + 0.5) * L / m - L / 2.0
				k.box(Vector3(x, y, z), Vector3(1.32, 1.62, 0.06), trim, false); k.box(Vector3(x, y, z + 0.015), Vector3(1.12, 1.42, 0.06), pane, false)
				k.box(Vector3(x, y, z + 0.02), Vector3(0.06, 1.42, 0.07), trim, false); k.box(Vector3(x, y - 0.86, z + 0.06), Vector3(1.5, 0.09, 0.2), trim, false)
			k.xf = Transform3D.IDENTITY
	if roof == "gable": k.gable(w, d, top, d * 0.3, rcol, col, 0.35)
	else:
		k.box(Vector3(0, top + 0.1, 0), Vector3(w + 0.3, 0.2, d + 0.3), rcol)
		for sx in [-1, 1]: k.box(Vector3(sx * (w / 2), top + 0.42, 0), Vector3(0.22, 0.6, d + 0.3), rcol.lightened(0.1))
		for sz in [-1, 1]: k.box(Vector3(0, top + 0.42, sz * (d / 2)), Vector3(w + 0.3, 0.6, 0.22), rcol.lightened(0.1))
		k.box(Vector3(w * 0.22, top + 0.6, -d * 0.2), Vector3(1.4, 0.9, 1.1), Color("8d949a"), false)
static func _awning(k: Kit, x: float, y: float, z: float, w: float, c: Color) -> void:
	var n := int(w / 0.5)
	for i in n:
		var a := x - w / 2 + i * w / n; var b := a + w / n; var cc := c if i % 2 == 0 else Color("ece6d8")
		k.quad(Vector3(a, y, z), Vector3(b, y, z), Vector3(b, y - 0.45, z + 1.2), Vector3(a, y - 0.45, z + 1.2), cc)
		k.quad(Vector3(a, y - 0.45, z + 1.2), Vector3(b, y - 0.45, z + 1.2), Vector3(b, y, z), Vector3(a, y, z), cc.darkened(0.3))
		k.quad(Vector3(a, y - 0.45, z + 1.2), Vector3(b, y - 0.45, z + 1.2), Vector3(b, y - 0.65, z + 1.2), Vector3(a, y - 0.65, z + 1.2), cc)
static func _word(k: Kit, t: String, p: Vector3, s: float, c := Color("fbf5e6")) -> void: k.signs.append({"t": t, "pos": p, "s": s, "c": c})

static func dr(x: float, w := 1.0) -> Array: return [x, w, 0.0, 2.15, true]
static func wn(x: float, w := 1.2, s := 0.95) -> Array: return [x, w, s, 2.2]

static func _row(k: Kit, kind: String, x0: float, z: float, n: int, step: float, deg := 0) -> void:
	for i in n: k.put(kind, x0 + i * step, z, deg)

static func _dining(k: Kit, x: float, z: float) -> void:
	k.put("table", x, z)
	k.put("chair", x - 0.4, z + 0.71, 180); k.put("chair", x + 0.4, z + 0.71, 180)
	k.put("chair", x - 0.4, z - 0.71); k.put("chair", x + 0.4, z - 0.71)

## The top half of a town house: sometimes an upper floor, always a chimney and a porch.
static func _home(k: Kit, y: float, door: float, v: int, col: Color, rc: Color) -> void:
	var w := k.size.x; var d := k.size.y
	var tall := v % 5 in [0, 1, 3]
	if tall: _upper(k, y, 1, 2.6, col, "gable", rc)
	else: k.gable(w, d, y, d * 0.34, rc, col)
	var top := y + (2.6 if tall else 0.0) + d * 0.3
	k.box(Vector3(w * 0.3, top - 0.2, -d * 0.12), Vector3(0.75, 2.2, 0.75), BR.darkened(0.1)); k.cyl(Vector3(w * 0.3, top + 1.05, -d * 0.12), 0.16, 0.4, Color("b5694a"), Vector3.UP, 8)
	for x in [-0.95, 0.95]: k.box(Vector3(door + x, 1.2, d / 2 + 1.25), Vector3(0.11, 2.4, 0.11), Color("ece6d8"))
	k.box(Vector3(door, 2.48, d / 2 + 0.75), Vector3(2.4, 0.14, 1.5), rc); k.box(Vector3(door, 0.0, d / 2 + 0.75), Vector3(2.3, 0.1, 1.4), Color("a5a397"))

static func _make(k: Kit, t: String, f: int, v: int) -> void:
	var camo: Color = D.FACTIONS[f].camo
	var mil := camo.lerp(Color("a3a598"), 0.55)
	var hc: Color = [CR, BR, Color("b7c2c4"), Color("c9b48c"), Color("8fa08a")][v % 5]
	if t in ["townhouse", "estate", "store", "shopflat", "flats", "school", "townhall"]: hc = Color(PAINT[f][v % 5])
	var rc: Color = [Color("6b3b30"), Color("3f4448"), Color("54483c")][v % 3]
	match t:
		"house", "townhouse":
			_shell(k, 2.8, hc if t == "townhouse" else mil, WD, [dr(-1.2), wn(-3.2), wn(2.35, 1.0)], [wn(-0.44, 0.9, 1.2)], [wn(0.0)], [wn(1.2)], "none" if t == "townhouse" else "gable", rc)
			if t == "townhouse": _home(k, 2.92, -1.2, v, hc, rc)
			k.wall(1, -3.4, 3.4, 1.2, 2.8, CR, [dr(2.7, 0.9), dr(-2.2, 0.9)])
			k.wall(0, 1.3, 4.4, -1.2, 2.8, CR)
			k.put("fridge", -3.98, -3.04); k.put("counter", -2.66, -3.07); k.put("stove", -1.35, -3.07); k.put("sink", -0.44, -3.07)
			_dining(k, -2.4, -0.75)
			k.put("sofa", -3.93, 1.95, 90); k.put("coffee", -2.75, 1.95, 90); k.put("tv", 0.88, 1.0, -90)
			k.put("bed", 3.82, -0.04); k.put("nightstand", 2.98, -0.88); k.put("wardrobe", 3.75, 3.08, 180); k.put("plant", 1.65, -0.8)
			k.put("shower", 3.88, -2.88); k.put("toilet", 2.95, -3.0); k.put("basin", 2.2, -3.16)
			k.point("sleep", 3.0, 0.6); k.point("stove", -1.35, -2.4); k.point("clean", -1.4, 1.2)
			for q in [Vector2(-1.8, 0), Vector2(2.8, 1.2), Vector2(2.8, -2.3)]: k.lamp(q.x, q.y, 2.8)
		"house_l", "estate":
			var W := k.size.x / 2
			_shell(k, 2.9, hc if t == "estate" else mil.lightened(0.1), WD, [dr(-1.5, 1.1), wn(-4.2, 1.6), wn(3.4, 1.6)], [wn(-3.0, 1.0, 1.2), wn(4.0)], [wn(1.6, 1.6)], [wn(2.2), wn(-2.4)], "none" if t == "estate" else "gable", rc)
			if t == "estate": _home(k, 3.02, -1.5, v, hc, rc)
			k.wall(1, -4.4, 4.4, 1.0, 2.9, CR, [dr(3.4, 0.9), dr(-0.3, 0.9), dr(-3.2, 0.9)])
			k.wall(0, 1.1, W - 0.1, 0.8, 2.9, CR); k.wall(0, 1.1, W - 0.1, -1.6, 2.9, CR)
			k.put("fridge", -5.4, -4.04); k.put("counter", -4.0, -4.07); k.put("sink", -2.58, -4.07); k.put("stove", -1.65, -4.07); k.put("counter", -0.32, -4.07)
			_dining(k, -3.4, -1.6)
			k.put("sofa", -W + 0.57, 1.7, 90); k.put("coffee", -W + 1.8, 1.7, 90); k.put("tv", 0.68, 1.6, -90); k.put("armchair", -3.4, 3.4, 180); k.put("plant", 0.6, -2.2)
			
			k.put("bigbed", W - 1.22, 1.83 + 0.2, 0); k.put("nightstand", W - 2.5, 1.12); k.put("wardrobe", 1.42, 1.9, 90)
			k.put("pcdesk", 2.4, -4.03); k.put("chair", 2.4, -3.42, 180); k.put("bed", W - 0.68, -3.32); k.put("shelf", 3.0, -1.89, 180)
			k.put("shower", W - 0.62, -0.98 - 0.0); k.put("toilet", W - 1.55, -1.1); k.put("basin", W - 2.4, -1.26)
			k.point("sleep", W - 2.5, 2.6); k.point("stove", -1.65, -3.4); k.point("computer", 2.4, -3.0); k.point("clean", -2.0, 0.6)
			for q in [Vector2(-3, -1.5), Vector2(-3, 2.2), Vector2(3.2, 2.6), Vector2(3.2, -0.4), Vector2(3.2, -3)]: k.lamp(q.x, q.y, 2.9)
		"mansion":
			_shell(k, 3.8, Color("e8e1d0"), Color("7a5236"), [dr(0, 1.8), wn(-10, 2.2, 0.6), wn(-6, 2.2, 0.6), wn(6, 2.2, 0.6), wn(10, 2.2, 0.6)], [wn(-9, 2.0, 1.2), wn(0, 2.4, 0.6), wn(8.6, 1.4)], [wn(3, 2, 0.6), wn(-2, 1.6)], [wn(3, 2, 0.6), wn(-4, 1.6)], "gable", Color("3a3f45"))
			for x in [-4.0, -1.6, 1.6, 4.0]: k.cyl(Vector3(x, 1.85, 10.0), 0.22, 3.7, Color("f4f0e6"), Vector3.UP, 10, 0.18, true)
			k.box(Vector3(0, 3.9, 9.3), Vector3(9.6, 0.35, 2.8), Color("f4f0e6")); k.box(Vector3(0, -0.4, 9.4), Vector3(9.6, 0.82, 2.9), ST)
			k.wall(1, -7.9, 7.9, -3.5, 3.8, CR, [dr(4, 1.6), dr(-3.5, 1.2)]); k.wall(1, -7.9, 7.9, 3.5, 3.8, CR, [dr(4, 1.4), dr(-3.5, 1.2)])
			k.wall(0, -12.9, -3.6, 0, 3.8, CR, [dr(-5.5, 1.4)]); k.wall(0, 3.6, 12.9, 0, 3.8, CR); k.wall(1, -7.9, -0.1, 9.0, 3.8, CR, [dr(-1.5, 0.9)])
			k.put("sofa", -8.5, 4.4); k.put("sofa", -8.5, 7.3, 180); k.put("coffee", -8.5, 5.7); k.put("armchair", -6.3, 5.8, -90); k.put("tv", -12.6, 5.6, 90); k.put("bookcase", -10.8, 0.28)
			k.put("bookcase", -9.0, 0.28); k.put("piano", -4.1, 1.6, -90); k.put("plant", -12.5, 7.4); k.put("plant", -3.95, 7.4)
			k.put("fridge", -12.45, -7.54); k.put("counter", -11.0, -7.57); k.put("sink", -9.0, -7.57); k.put("stove", -7.6, -7.57); k.put("counter", -6.2, -7.57)
			k.put("counter", -9.2, -5.2); k.put("longtable", -8.2, -2.4)
			for i in 4: k.put("chair", -9.4 + i * 0.8, -1.69, 180); k.put("chair", -9.4 + i * 0.8, -3.11)
			k.put("plant", -2.9, 7.3); k.put("plant", 2.9, 7.3); k.put("bookcase", -3.2, 0.4, 90); k.put("bookcase", 3.2, 0.4, -90); k.put("armchair", -1.2, -5.6); k.put("armchair", 1.2, -5.6); k.put("coffee", 0, -4.2); k.put("plant", -3.0, -7.4); k.put("plant", 3.0, -7.4)
			k.put("pcdesk", 8.6, 3.6, 180); k.put("chair", 8.6, 2.98); k.put("bookcase", 5.6, 0.28); k.put("bookcase", 7.4, 0.28); k.put("gunrack", 10.0, 0.33); k.put("sofa", 11.0, 7.34, 180); k.put("armchair", 5.0, 7.3, 180)
			k.put("bigbed", 6.3, -6.79); k.put("nightstand", 5.1, -7.68); k.put("nightstand", 7.5, -7.68); k.put("wardrobe", 5.0, -0.41, 180); k.put("wardrobe", 6.3, -0.41, 180)
			k.put("shower", 12.38, -7.38); k.put("toilet", 11.3, -7.5); k.put("basin", 10.1, -7.66); k.put("basin", 9.45, -7.66)
			k.point("sleep", 6.3, -5.2); k.point("stove", -7.6, -6.9); k.point("computer", 8.6, 2.6); k.point("clean", 0, 2)
			for x in [-8.3, 0.0, 8.0]:
				for z in [-4.0, 4.0]: k.lamp(x, z, 3.8)
		"barracks":
			_shell(k, 3.0, mil, Color("8b8a80"), [dr(0, 1.4), wn(-7), wn(-4), wn(4), wn(7)], [], [wn(0)], [wn(0)], "gable", camo)
			for i in 6:
				k.put("bunk", -9.0 + i * 3.4 + (0.0 if i < 3 else 1.0), -3.29)
				if i < 5: k.put("locker", -7.85 + i * 3.4 + (0.0 if i < 3 else 1.0), -4.12)
			for x in [-8.6, 8.6]: k.put("bed", x, 2.0 + 1.0 + 0.2, 180)
			k.put("table", -3.4, 1.6); k.put("chair", -3.4, 2.31, 180); k.put("chair", -3.4, 0.89); k.put("table", 3.4, 1.6); k.put("chair", 3.4, 2.31, 180); k.put("chair", 3.4, 0.89)
			k.point("sleep", -7.4, -1.6); k.point("clean", 0, 0)
			for x in [-6, 0, 6]: k.lamp(x, 0, 3.0)
		"mess":
			_shell(k, 3.6, mil, Color("a7a294"), [dr(0, 1.8), wn(-8, 1.8), wn(-4, 1.8), wn(4, 1.8), wn(8, 1.8)], [wn(6, 1.4, 1.2)], [wn(3)], [wn(3)], "flat", camo)
			k.wall(0, -10.9, 10.9, -2.6, 3.6, CR, [dr(-9.4, 1.0), [0.0, 9.6, 1.02, 2.4]])
			k.put("counter", -3.8, -2.12, 180); k.put("counter", -1.9, -2.12, 180); k.put("counter", 0, -2.12, 180); k.put("counter", 1.9, -2.12, 180); k.put("counter", 3.8, -2.12, 180)
			k.put("fridge", -7.6, -6.54); k.put("fridge", -6.7, -6.54); k.put("counter", -5.2, -6.57); k.put("stove", -3.8, -6.57); k.put("stove", -2.9, -6.57); k.put("counter", -1.5, -6.57); k.put("sink", 0.0, -6.57); k.put("sink", 1.1, -6.57); k.put("shelf", 9.4, -6.72); k.put("shelf", 7.9 + 0.0, -6.72)
			k.put("longtable", -1.5, -4.6)
			for x in [-7.6, -2.9, 2.9, 7.6]:
				for z in [0.6, 3.9]: k.put("longtable", x, z); k.put("bench", x, z - 0.7); k.put("bench", x, z + 0.7)
			k.point("pantry", 8.6, -6.0); k.point("stove", -3.4, -5.9); k.point("serve", 0, -1.4); k.point("eat", 0, 0.3); k.point("clean", 0, 2.2)
			for x in [-7, 0, 7]:
				for z in [-4.5, 2.2]: k.lamp(x, z, 3.6)
		"hospital":
			_shell(k, 3.4, Color("dcdfdc"), Color("b9c7c6"), [dr(0, 2.0), wn(-9, 1.6), wn(-5, 1.6), wn(5, 1.6), wn(9, 1.6)], [wn(-9.4)], [wn(3)], [wn(3)], "flat", Color("b8bcb9"))
			k.box(Vector3(0, 3.9, 7.35), Vector3(2.2, 0.6, 0.12), Color("c0392b"), false); k.box(Vector3(0, 3.9, 7.35), Vector3(0.6, 2.0, 0.12), Color("c0392b"), false)
			k.wall(0, -11.9, 11.9, -1.6, 3.4, CR, [dr(-6, 1.4), dr(0, 1.4), dr(6, 1.4)]); k.wall(1, -6.9, -1.7, -3, 3.4, CR); k.wall(1, -6.9, -1.7, 3, 3.4, CR)
			for x in [-11.0, -9.0, -7.0, -5.0]: 
				k.put("hospbed", x, -0.44)
				if x != -7.0: k.put("monitor", x + 0.95, -1.27)
			for x in [4.3, 8.0, 10.0]:
				k.put("hospbed", x, -0.44)
				if x > 5: k.put("monitor", x + 0.95, -1.27)
			k.put("till", 0, 3.2); k.put("chair", 0.3, 2.45); k.put("bench", -9.5, 6.6, 180); k.put("bench", 9.5, 6.6, 180); k.put("plant", 11.5, 5.2); k.put("plant", -11.5, 5.2)
			k.put("hospbed", -8.2, -4.8); k.put("monitor", -7.2, -6.2); k.put("cabinet", -11.3, -6.67); k.put("sink", -4.2, -6.57)
			k.put("pcdesk", 0, -6.53); k.put("chair", 0, -5.92, 180); k.put("cabinet", 2.0, -6.67); k.put("cabinet", -2.0, -6.67)
			_row(k, "shelf", 5.0, -6.72, 2, 1.5); k.put("shelf", 9.0, -6.72); k.put("crate", 11.2, -6.2)
			k.point("patient", -8.0, 1.2); k.point("patient", 9.0, 1.2); k.point("patient", -8.2, -3.3); k.point("heal", 0, 4.0); k.point("clean", 0, 1)
			for x in [-8, 0, 8]:
				for z in [-4.2, 2.6]: k.lamp(x, z, 3.4)
		"armoury":
			_shell(k, 3.2, mil.darkened(0.2), Color("77776f"), [dr(0, 1.4), wn(-3.8, 0.8, 1.6), wn(3.8, 0.8, 1.6)], [], [], [], "flat", camo)
			_row(k, "gunrack", -4.6, -4.17, 4, 2.3); k.put("gunrack", -5.67, -0.6, 90); k.put("gunrack", 5.67, -0.6, -90); k.put("displaycase", -2.0, 1.2); k.put("displaycase", 2.0, 1.2)
			k.put("crate", -5.3, 3.8); k.put("crate", -4.2, 3.8); k.put("crate", 5.3, 3.8); k.put("workbench", 0, -1.4)
			k.point("armoury", 0, 0.2); k.point("clean", 0, 2.4); k.lamp(-3, 0, 3.2); k.lamp(3, 0, 3.2)
		"hq":
			_shell(k, 3.8, mil.darkened(0.1), Color("6d6a62"), [dr(0, 1.8), wn(-8, 1.8), wn(-4.5, 1.8), wn(4.5, 1.8), wn(8, 1.8)], [], [wn(4)], [wn(4)], "flat", camo)
			k.wall(1, -7.4, 1.0, 4.5, 3.8, CR, [dr(-1.0, 1.1)]); k.wall(0, 4.6, 10.9, 1.0, 3.8, CR)
			k.put("wallscreen", -5.5, -7.2); k.put("wallscreen", -0.5, -7.2); k.put("maptable", -3.0, -3.4)
			for x in [-9.2, -7.2, -5.2]: k.put("pcdesk", x, 0.6); k.put("chair", x, 1.21, 180)
			k.put("pcdesk", 1.2, 0.6); k.put("chair", 1.2, 1.21, 180)
			k.put("cabinet", 2.6, -7.17); k.put("cabinet", 3.6, -7.17); k.put("sofa", -8.6, 6.8, 180); k.put("coffee", -8.6, 5.6); k.put("plant", -10.5, 6.9); k.put("bench", 7.6, 7.1, 180)
			k.put("pcdesk", 7.8, -4.4, 180); k.put("chair", 7.8, -5.02); k.put("armchair", 7.0, -2.3, 180); k.put("armchair", 8.8, -2.3, 180); k.put("bookcase", 6.0, -7.21); k.put("bookcase", 9.6, -7.21); k.put("plant", 10.5, 0.4)
			k.point("command", -3.0, -2.0); k.point("intel", 7.8, -5.6); k.point("computer", -7.2, 1.7); k.point("clean", 0, 4)
			for q in [Vector2(-6, -3.5), Vector2(0, -3.5), Vector2(7.8, -3.5), Vector2(-5, 4), Vector2(5, 4)]: k.lamp(q.x, q.y, 3.8)
		"hangar":
			_shell(k, 9.0, mil, Color("85857e"), [[0.0, 26.0, 0.0, 8.0]], [dr(-14, 1.2)], [], [], "flat", camo.darkened(0.1))
			k.put("workbench", 15.0 + 0.4, -13.4 + 0.0, 0); k.put("workbench", -16.4, -6, 90); k.put("toolchest", -16.5, -3.6, 90); k.put("toolchest", -16.5, -2.4, 90); k.put("locker", 16.5, -5, -90); k.put("locker", 16.5, -4, -90)
			for q in [Vector2(16.0, 8.0), Vector2(16.0, 9.2), Vector2(-16.0, 9.0), Vector2(-16.0, 7.8)]: k.put("crate", q.x, q.y)
			k.point("clean", 0, 0); k.doors.clear(); k.doors.append({"pos": Vector3(-1, 0, 14), "axis": 0, "w": 2.0, "h": 0.0})
			for x in [-10, 0, 10]: k.lamp(x, 0, 9.0)
		"garage":
			_shell(k, 5.0, mil, Color("7d7d77"), [[-7.5, 5.5, 0.0, 4.0], [0.0, 5.5, 0.0, 4.0], [7.5, 5.5, 0.0, 4.0]], [wn(6, 1.5, 1.5)], [], [], "flat", camo)
			k.put("workbench", -9.0, -6.47); k.put("toolchest", -7.0, -6.62); k.put("workbench", -4.8, -6.47); k.put("toolchest", -2.8, -6.62); k.put("shelf", 0.5, -6.72); k.put("shelf", 2.1, -6.72); k.put("crate", 11.2, -6.2); k.put("crate", 10.1, -6.2); k.put("locker", -11.62, -2, 90); k.put("locker", -11.62, -1, 90)
			k.point("service", -9.0, -5.6); k.point("service", -4.8, -5.6); k.point("service", 1.3, -5.9); k.point("clean", 0, -2)
			k.doors.append({"pos": Vector3(-1, 0, 7), "axis": 0, "w": 2.0, "h": 0.0})
			for x in [-7.5, 0, 7.5]: k.lamp(x, 0, 5.0)
		"tower":
			_shell(k, 3.0, mil, Color("8b8a80"), [dr(0, 1.1), wn(2.2, 0.8)], [wn(0)], [], [], "flat", camo)
			k.box(Vector3(0, 7.5, 0), Vector3(4.2, 8.4, 4.2), mil.lightened(0.1)); k.box(Vector3(0, 11.9, 0), Vector3(7.4, 0.4, 7.4), camo)
			k.taper(Vector3(0, 13.3, 0), Vector3(6.0, 2.4, 6.0), Vector2(1.15, 1.15), Color("7fb2c4")); k.box(Vector3(0, 14.7, 0), Vector3(7.6, 0.4, 7.6), camo)
			k.cyl(Vector3(1.5, 17, 1.5), 0.06, 4.4, Color("c0392b"))
			k.put("pcdesk", -2.4, -0.4, 90); k.put("chair", -1.78, -0.4, -90); k.put("cabinet", 2.8, -3.17); k.put("plant", -3.0, 3.0)
			k.point("computer", -1.4, -0.4); k.point("clean", 0, 1); k.lamp(0, 0, 3.0)
		"missile":
			_shell(k, 3.4, Color("70746f"), Color("5d5f5b"), [dr(0, 1.4)], [], [], [], "flat", Color("4b504c"))
			k.put("wallscreen", -2.6, -4.7); k.put("wallscreen", 2.6, -4.7); _row(k, "launch", -3.6, -1.6, 3, 3.6, 180); _row(k, "chair", -3.6, -2.4, 3, 3.6)
			k.put("cabinet", -6.3, 4.67, 180); k.put("cabinet", -5.2, 4.67, 180); k.put("locker", 6.2, 4.64, 180); k.put("maptable", 3.6, 1.8)
			k.point("launch", 0, -0.7); k.point("clean", -3, 2); k.lamp(-3.5, 0, 3.4); k.lamp(3.5, 0, 3.4)
		"brig":
			_shell(k, 3.0, mil.darkened(0.25), Color("6e6e69"), [dr(0, 1.2), wn(4.5, 0.8, 1.6)], [wn(-4.6, 0.7, 1.8), wn(0, 0.7, 1.8), wn(4.6, 0.7, 1.8)], [], [], "flat", camo)
			for c in 3:
				var x0 := -6.9 + c * 4.6
				var i := 0
				while i * 0.16 < 4.5:
					var bx := x0 + i * 0.16
					if bx < x0 + 1.7 or bx > x0 + 2.8: k.box(Vector3(bx, 1.5, -0.6), Vector3(0.035, 3.0, 0.035), Color("2f3436"))
					i += 1
				k.walls.append(Rect2(x0, -0.65, 1.65, 0.1)); k.walls.append(Rect2(x0 + 2.85, -0.65, 1.7, 0.1))
				if c < 2: k.wall(1, -4.4, -0.6, x0 + 4.6, 3.0, ST)
				k.put("bed", x0 + 0.65, -3.34); k.put("toilet", x0 + 3.9, -4.0); k.point("cell", x0 + 2.25, -2.0)
			k.put("desk", -5.0, 3.0); k.put("chair", -5.0, 2.39); k.put("locker", 6.5, 2.0, -90)
			k.point("clean", 0, 2); k.lamp(-3.5, 1.5, 3.0); k.lamp(3.5, 1.5, 3.0); k.lamp(0, -2.5, 3.0)
		"shopflat": # a small shop with flats upstairs
			_shell(k, 3.4, hc, WD, [dr(-2.6, 1.1), [1.2, 5.0, 0.5, 2.8]], [], [], [], "none")
			_upper(k, 3.52, 2 if v != 1 else 1, 2.9, hc, "gable" if (v + f) % 3 == 0 else "flat", rc)
			var ac: Color = [Color("8c2f39"), Color("c98a2b"), Color("2f5d50"), Color("33507a"), Color("5a3b6b")][v % 5]
			k.box(Vector3(0, 3.2, 5.12), Vector3(8.9, 0.62, 0.16), ac.darkened(0.25), false)
			_awning(k, 1.2, 2.95, 5.05, 5.2, ac)
			_word(k, SHOPS[v % 5][f % 3], Vector3(0, 3.2, 5.22), 0.4)
			match v % 5:
				0:
					_row(k, "counter", -0.4, -1.6, 3, 1.8); k.put("stove", 0.3, -4.57); k.put("sink", 1.5, -4.57); k.put("fridge", 3.6, -4.54)
					_dining(k, 0.0, 2.3); _dining(k, 2.8, 2.3); k.put("plant", -4.0, 4.4); k.point("shop_meal", 0.9, -0.7)
				1:
					k.put("displaycase", 0.0, -0.8); k.put("displaycase", 1.8, -0.8); k.put("till", 3.5, -0.8); _row(k, "shelf", -3.6, -4.72, 6, 1.42); k.put("table", 2.4, 2.4); k.put("plant", -4.0, 4.4); k.point("shop_meal", 0.9, 0.2)
				2:
					_row(k, "bookcase", -3.5, -4.71, 5, 1.7); k.put("shopshelf", 0.0, -1.8); k.put("shopshelf", 2.8, -1.8); k.put("till", 3.0, 1.6); k.put("chair", 3.0, 1.0); k.put("armchair", -3.9, -1.0, 90); k.put("plant", -4.0, 4.4)
				3:
					_row(k, "wardrobe", -3.6, -4.59, 6, 1.42); k.put("coffee", 0.0, -1.0); k.put("coffee", 0.0, 1.4); k.put("displaycase", 2.8, -1.4); k.put("till", 3.0, 1.6); k.put("plant", -4.0, 4.4)
				4:
					for x in [-2.0, 0.0, 2.0]: k.put("basin", x, -4.66); k.put("armchair", x, -2.9, 180)
					k.put("bench", 1.6, 1.6, 180); k.put("till", -3.5, -0.2, 90); k.put("plant", -4.0, 4.4)
			k.lamp(0, 1.5, 3.4); k.lamp(0, -2.6, 3.4)
		"flats":
			_shell(k, 3.0, hc, Color("b9b3a6"), [dr(0, 1.6), wn(-6, 1.6), wn(-3, 1.6), wn(3, 1.6), wn(6, 1.6)], [wn(-6, 1.2), wn(6, 1.2)], [], [], "none")
			_upper(k, 3.12, 2 + v % 3, 2.9, hc, "flat", rc)
			for fl in 2 + v % 3:
				for x in [-6.0, 6.0]: # balconies
					var y: float = 3.2 + fl * 2.9
					k.box(Vector3(x, y, 6.7), Vector3(3.4, 0.16, 1.4), Color("cfcac0")); k.box(Vector3(x, y + 1.0, 7.35), Vector3(3.4, 0.07, 0.07), Color("30363a"), false)
					for i in 9: k.box(Vector3(x - 1.64 + i * 0.41, y + 0.52, 7.35), Vector3(0.04, 0.95, 0.04), Color("30363a"), false)
					for sx in [-1.67, 1.67]: k.box(Vector3(x + sx, y + 0.55, 6.7), Vector3(0.05, 1.0, 1.3), Color("30363a"), false)
			k.box(Vector3(0, 2.75, 6.7), Vector3(3.2, 0.18, 1.4), rc)
			_word(k, ["Oak House", "Riverview", "Hilltop Court", "The Maples", "Station House"][v % 5], Vector3(0, 3.35, 6.24), 0.42)
			k.wall(1, -5.9, 5.9, -3.6, 3.0, CR, [dr(1.0, 1.0)]); k.wall(1, -5.9, 5.9, 3.6, 3.0, CR, [dr(1.0, 1.0)])
			_row(k, "cabinet", -1.8, -5.67, 5, 0.9); k.put("sofa", -2.9, -2.6, 90); k.put("plant", 3.1, 5.3)
			for sx in [-1.0, 1.0]: k.put("sofa", sx * 6.0, -3.2); k.put("coffee", sx * 6.0, -2.0); _dining(k, sx * 6.2, 2.8); k.put("bookcase", sx * 8.6, -2.0, -90 * int(sx)); k.lamp(sx * 6.0, 0, 3.0)
			k.lamp(0, 0, 3.0)
		"bank":
			_shell(k, 4.4, Color("d8d2c2"), Color("b9b3a6"), [dr(0, 1.6), wn(-4.4, 1.5, 0.9), wn(4.4, 1.5, 0.9)], [], [], [], "flat", Color("8a8678"))
			for x in [-6.4, -2.2, 2.2, 6.4]: k.cyl(Vector3(x, 2.2, 6.1), 0.32, 4.4, Color("e6e1d3"), Vector3.UP, 12, -1, true); k.box(Vector3(x, 0.15, 6.1), Vector3(0.9, 0.3, 0.9), Color("cfc9b8"))
			k.box(Vector3(0, 4.75, 6.0), Vector3(14.4, 0.75, 1.5), Color("e6e1d3")); _word(k, "BANK", Vector3(0, 4.75, 6.78), 0.62, Color("4a4334"))
			_row(k, "counter", -3.6, -1.6, 5, 1.8); _row(k, "monitor", -3.6, -3.4, 4, 2.2); k.put("cabinet", -6.2, -5.17); k.put("cabinet", 6.2, -5.17); k.put("sofa", -5.6, 1.6, 90); k.put("sofa", 5.6, 1.6, -90); k.put("plant", -6.6, 5.0); k.put("plant", 6.6, 5.0)
			k.lamp(-3.4, 1.4, 4.4); k.lamp(3.4, 1.4, 4.4); k.lamp(0, -3.6, 4.4)
		"townhall":
			_shell(k, 3.9, BR.lerp(hc, 0.35), WD, [dr(0, 2.0), wn(-8, 1.4), wn(-5, 1.4), wn(5, 1.4), wn(8, 1.4)], [wn(-6, 1.4), wn(6, 1.4)], [wn(0, 1.4)], [wn(0, 1.4)], "none")
			_upper(k, 4.02, 1, 3.3, BR.lerp(hc, 0.35), "gable", Color("3f4a48"))
			var cream := Color("e8e2d2")
			for x in [-2.6, 2.6]: k.cyl(Vector3(x, 1.95, 7.9), 0.24, 3.9, cream, Vector3.UP, 10, -1, true)
			k.box(Vector3(0, 4.05, 7.6), Vector3(6.4, 0.3, 1.9), cream); _word(k, "TOWN HALL", Vector3(0, 4.62, 7.24), 0.55, Color("f4eedc"))
			k.box(Vector3(0, 12.2, 0), Vector3(3.6, 6.4, 3.6), BR.lerp(hc, 0.35)); k.box(Vector3(0, 15.5, 0), Vector3(4.0, 0.3, 4.0), cream)
			for a in 4: # a clock on every side
				k.xf = Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO)
				k.cyl(Vector3(0, 13.9, 1.84), 1.15, 0.1, cream, Vector3.BACK, 20); k.cyl(Vector3(0, 13.9, 1.86), 1.0, 0.1, Color("fbf8ee"), Vector3.BACK, 20)
				k.box(Vector3(0, 14.2, 1.93), Vector3(0.1, 0.62, 0.03), Color("1d1e20"), false); k.box(Vector3(0.3, 13.9, 1.93), Vector3(0.7, 0.08, 0.03), Color("1d1e20"), false)
				k.xf = Transform3D.IDENTITY
			k.taper(Vector3(0, 17.4, 0), Vector3(4.0, 3.5, 4.0), Vector2(0.04, 0.04), Color("3f6b5c"))
			for z in [-2.0, 0.0, 2.0]: k.put("bench", -4.6, z, 180); k.put("bench", 4.6, z, 180)
			k.put("longtable", 0, -5.0); for x in [-1.0, 0.0, 1.0]: k.put("chair", x, -5.71)
			k.put("bookcase", -8.6, -6.71); k.put("bookcase", 8.6, -6.71); k.put("plant", -9.5, 6.5); k.put("plant", 9.5, 6.5)
			for x in [-6, 0, 6]: k.lamp(x, 0, 3.9)
		"church":
			var stone: Color = [Color("a9a496"), Color("c7a37a"), Color("9da1a0"), Color("d8d4c6"), Color("6f6a63")][f]
			_shell(k, 5.4, stone, Color("8a8274"), [dr(0, 1.6)], [], [wn(-6, 1.0, 1.3), wn(-2, 1.0, 1.3), wn(2, 1.0, 1.3), wn(6, 1.0, 1.3)], [wn(-6, 1.0, 1.3), wn(-2, 1.0, 1.3), wn(2, 1.0, 1.3), wn(6, 1.0, 1.3)], "none")
			k.xf = Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO); k.gable(22, 11, 5.52, 4.6, Color("4b4f55"), stone); k.xf = Transform3D.IDENTITY
			k.box(Vector3(0, 9.6, 9.0), Vector3(3.8, 8.0, 3.8), stone); k.box(Vector3(0, 13.7, 9.0), Vector3(4.2, 0.35, 4.2), stone.lightened(0.15)); k.taper(Vector3(0, 17.6, 9.0), Vector3(3.8, 7.6, 3.8), Vector2(0.03, 0.03), Color("4b4f55"))
			for x in [-1.92, 1.92]: k.box(Vector3(x, 11.8, 9.0), Vector3(0.08, 2.0, 1.1), Color("2a2d30"), false)
			k.box(Vector3(0, 11.8, 10.92), Vector3(1.1, 2.0, 0.08), Color("2a2d30"), false)
			k.cyl(Vector3(0, 8.0, 11.1), 1.0, 0.12, Color("e8e2d2"), Vector3.BACK, 16); k.cyl(Vector3(0, 8.0, 11.13), 0.82, 0.12, Color("3a5f9a"), Vector3.BACK, 16)
			for z in 7: k.put("bench", -2.7, -4.0 + z * 1.7, 180); k.put("bench", 2.7, -4.0 + z * 1.7, 180)
			k.put("longtable", 0, -8.4); k.put("piano", -4.3, -9.0); k.put("plant", 4.6, -10.3)
			for z in [-7, 0, 6]: k.lamp(0, z, 5.4)
		"school":
			_shell(k, 3.4, hc, Color("9c9384"), [dr(0, 1.8), wn(-10, 2.4), wn(-6, 2.4), wn(6, 2.4), wn(10, 2.4)], [wn(-11.6, 1.6, 1.4), wn(11.6, 1.6, 1.4)], [], [], "none")
			_upper(k, 3.52, 1, 3.1, hc, "flat", rc)
			k.box(Vector3(0, 3.1, 6.9), Vector3(5.0, 0.2, 1.9), Color("c23b32")); for x in [-2.3, 2.3]: k.cyl(Vector3(x, 1.5, 7.6), 0.09, 3.0, Color("d5d8d8"), Vector3.UP, 8)
			_word(k, "SCHOOL", Vector3(0, 3.62, 6.24), 0.6)
			k.wall(1, -5.9, 5.9, -3.0, 3.4, CR, [dr(2.0, 1.1)]); k.wall(1, -5.9, 5.9, 3.0, 3.4, CR, [dr(2.0, 1.1)])
			for sx in [-1.0, 1.0]:
				for z in [-2.4, -0.4, 1.6]:
					for x in [6.0, 8.6, 11.2]: k.put("desk", sx * x, z); k.put("chair", sx * x, z + 0.61, 180)
				k.put("wallscreen", sx * 7.6, -5.72); k.put("desk", sx * 10.8, -4.5, 180); k.put("chair", sx * 10.8, -5.11); k.lamp(sx * 8, 0, 3.4)
			_row(k, "locker", -2.2, -5.65, 5, 1.0); k.put("plant", 2.6, 5.4); k.lamp(0, 0, 3.4)
		"cinema":
			var red := Color("7d2430")
			_shell(k, 6.2, Color("c9b79a"), Color("5b2a30"), [dr(0, 2.0), wn(-4.6, 2.2, 0.8), wn(4.6, 2.2, 0.8)], [], [], [], "flat", Color("3a3436"))
			k.box(Vector3(0, 7.4, 7.9), Vector3(6.5, 3.6, 0.5), red); k.box(Vector3(0, 9.4, 7.9), Vector3(3.6, 0.8, 0.5), red); _word(k, "PICTURE HOUSE", Vector3(0, 8.0, 8.2), 0.68, Color("ffd98a"))
			k.box(Vector3(0, 3.7, 9.1), Vector3(11.0, 0.9, 2.2), Color("efe7d2")); k.box(Vector3(0, 3.2, 9.1), Vector3(11.1, 0.12, 2.3), Color("ffdf9a80"), false); k.box(Vector3(0, 4.2, 9.1), Vector3(11.1, 0.12, 2.3), Color("ffdf9a80"), false)
			_word(k, ["Tonight: Tigers of the North", "Tonight: The Last Patrol", "Tonight: Moonlight Run"][f % 3], Vector3(0, 3.72, 10.22), 0.46, Color("2a1c1e"))
			k.put("wallscreen", 0, -7.72)
			for z in 5: k.put("bench", -3.0, -4.6 + z * 1.6, 180); k.put("bench", 3.0, -4.6 + z * 1.6, 180)
			k.put("till", 6.4, 5.4, -90); k.put("displaycase", -6.6, 5.2, 90); k.put("plant", -8.0, 7.4); k.put("plant", 8.0, 7.4)
			k.lamp(-4, 5, 6.2); k.lamp(4, 5, 6.2); k.lamp(0, -3, 6.2)
		"firehouse":
			_shell(k, 4.8, BR, Color("8c8f8d"), [[-5.4, 4.6, 0.0, 4.0], [0.6, 4.6, 0.0, 4.0], dr(6.6, 1.1)], [wn(4.6, 1.6, 1.4)], [], [], "flat", Color("40464a"))
			for x in [-5.4, 0.6]: k.box(Vector3(x, 4.15, 6.3), Vector3(4.9, 0.4, 0.4), Color("c0392b")); k.box(Vector3(x, 0.02, 0.6), Vector3(4.2, 0.012, 10), Color("6b6e6c"), false)
			k.box(Vector3(6.6, 7.4, -3.6), Vector3(4.0, 5.2, 4.0), BR); k.box(Vector3(6.6, 10.1, -3.6), Vector3(4.4, 0.3, 4.4), Color("40464a"))
			_word(k, "FIRE STATION", Vector3(-2.4, 4.98, 6.72), 0.5)
			_row(k, "locker", -8.2, -6.15, 6, 1.0); k.put("workbench", 0.6, -6.0); k.put("toolchest", 2.6, -6.15); k.put("sofa", 8.3, -1.0, -90); k.put("fridge", 8.4, -6.04); k.put("table", 6.0, 0.6)
			k.lamp(-5.4, 0, 4.8); k.lamp(0.6, 0, 4.8); k.lamp(6.6, 1, 4.8)
		"store":
			_word(k, "GROCERIES", Vector3(0, 3.95, 5.72), 0.6)
			_shell(k, 3.6, hc, Color("cfcac0"), [dr(0, 1.8), [-4.6, 4.4, 0.5, 2.7], [4.6, 4.4, 0.5, 2.7]], [], [], [], "flat", rc)
			k.box(Vector3(0, 3.1, 6.0), Vector3(15, 0.15, 1.1), Color("2f7f4f"))
			for z in [-1.6, 1.4]:
				for x in [-5.4, -2.9, 2.9, 5.4]: k.put("shopshelf", x, z) 
			for x in [-6.9, -6.0, -5.1, -4.2, -3.3]: k.put("fridge", x, -5.04)
			_row(k, "shopshelf", 0.8, -5.0, 3, 2.5); k.put("till", 4.8, 3.9, 0); k.put("chair", 4.8, 3.2 - 0.0); k.put("plant", 7.5, 5.0)
			k.point("shop_food", 4.8, 4.7); k.point("supplies", -1.2, -4.2)
			for x in [-5, 0, 5]: k.lamp(x, 0, 3.6)
		"gunshop":
			_word(k, "GUNS & AMMO", Vector3(0, 3.45, 4.22), 0.45)
			_shell(k, 3.1, BR, WD, [dr(0, 1.2), wn(-3.4, 2.0), wn(3.4, 2.0)], [], [], [], "flat", rc)
			_row(k, "gunrack", -4.2, -3.67, 4, 2.2); k.put("gunrack", -5.17, 0.4, 90); k.put("shelf", 5.22, 0.6, -90); k.put("displaycase", -2.0, -0.8); k.put("displaycase", -0.2, -0.8); k.put("till", 2.0, -0.8)
			k.put("plant", 5.0, 3.5); k.point("shop_guns", 0, 0.2); k.lamp(-2.5, 0, 3.1); k.lamp(2.5, 0, 3.1)
		"dealer":
			_word(k, "MOTORS", Vector3(0, 4.55, 6.22), 0.7)
			_shell(k, 4.2, Color("d5dadd"), Color("c4c4bf"), [dr(0, 2.0), [-5.4, 7.0, 0.3, 3.4], [5.4, 7.0, 0.3, 3.4]], [], [[1.0, 6.0, 0.4, 3.4]], [[1.0, 6.0, 0.4, 3.4]], "flat", Color("2b3440"))
			k.put("pcdesk", -4.0, -4.0, 180); k.put("chair", -4.0, -4.62); k.put("pcdesk", 4.0, -4.0, 180); k.put("chair", 4.0, -4.62); k.put("chair", -4.0, -3.2, 180); k.put("chair", 4.0, -3.2, 180)
			k.put("sofa", 0, -5.4); k.put("plant", -9.6, -5.6); k.put("plant", 9.6, -5.6); k.put("cabinet", -8.0, -5.67); k.put("cabinet", 8.0, -5.67)
			k.point("shop_cars", 0, -2.0)
			for x in [-6, 0, 6]: k.lamp(x, 0, 4.2)
		"petrol":
			var keep := k.size
			for q in [Vector3(-4.5, 2.3, 5.6), Vector3(4.5, 2.3, 5.6), Vector3(-4.5, 2.3, 1.2), Vector3(4.5, 2.3, 1.2)]: k.box(q, Vector3(0.3, 4.6, 0.3), Color("e8e8e4"))
			k.box(Vector3(0, 4.8, 3.4), Vector3(12, 0.5, 6.6), Color("c0392b")); k.box(Vector3(0, -0.4, 3.4), Vector3(12, 0.82, 7), Color("77776f"))
			for x in [-2.4, 2.4]:
				k.box(Vector3(x, 0.1, 3.4), Vector3(1.1, 0.2, 3.0), ST); k.box(Vector3(x, 0.95, 3.4), Vector3(0.6, 1.6, 0.9), Color("e8e8e4")); k.box(Vector3(x + 0.31, 1.35, 3.4), Vector3(0.02, 0.35, 0.6), Color("1d2a33"), false); k.lights.append(Vector3(x, 4.3, 3.4))
			k.xf = Transform3D(Basis(), Vector3(0, 0, -4)); k.size = Vector2(9, 5.6)
			_shell(k, 3.0, Color("ddd9cf"), Color("cfcac0"), [dr(0, 1.4), wn(-2.8, 2.2), wn(2.8, 2.2)], [], [], [], "flat", Color("c0392b"))
			k.put("fridge", -4.0, -2.34); k.put("fridge", -3.1, -2.34); k.put("till", 2.6, -0.4); k.put("chair", 2.6, -1.0); k.put("shopshelf", -2.4, 0.9 - 0.4); k.put("shelf", 0.9, -2.52)
			k.xf = Transform3D.IDENTITY
			k.points.append({"kind": "fuel", "pos": Vector3(0, 1, 3.4)}); k.lamp(0, -4, 3.0)
			k.set_meta("sub", Vector3(0, 0, -4)); k.set_meta("full", keep)
		"diner":
			_word(k, "DINER", Vector3(0, 3.55, 5.22), 0.6)
			_shell(k, 3.2, Color("c96f5a"), Color("d6d2c8"), [dr(0, 1.4), wn(-4.6, 3.6, 0.8), wn(4.6, 3.6, 0.8)], [wn(-5, 1.0, 1.2)], [], [], "flat", Color("e8e4da"))
			_row(k, "counter", -4.4, -1.6, 5, 1.85); k.put("fridge", -6.9, -4.54); k.put("stove", -3.4, -4.57); k.put("stove", -2.5, -4.57); k.put("sink", -5.0, -4.57); k.put("counter", -1.1, -4.57); k.put("shelf", 1.0, -4.72)
			for x in [-5.6, -3.0, 3.0, 5.6]: _dining(k, x, 2.6)
			k.put("plant", 7.1, 4.5); k.point("shop_meal", 0.9, -0.7); k.lamp(-4, 1, 3.2); k.lamp(4, 1, 3.2); k.lamp(0, -3.4, 3.2)
		"police":
			_word(k, "POLICE", Vector3(0, 3.55, 5.22), 0.55)
			_shell(k, 3.2, Color("a9b4bd"), Color("8c8f8d"), [dr(0, 1.4), wn(-4.6, 1.6), wn(4.6, 1.6)], [wn(-5, 0.7, 1.8), wn(5, 1.4)], [], [], "flat", Color("22405f"))
			k.wall(0, -7.4, 7.4, -1.0, 3.2, CR, [dr(1.0, 1.1)]); k.wall(1, -4.9, -1.1, -2.0, 3.2, ST, [dr(-2.0, 0.9)])
			k.put("till", 0.0, 1.2); k.put("chair", 0.3, 0.45); k.put("bench", 5.2, 0.2); k.put("plant", 7.1, 4.5); k.put("cabinet", -5.0, -0.67); k.put("cabinet", -6.0, -0.67)
			k.put("bed", -6.7, -3.84); k.put("toilet", -3.6, -4.5); k.put("pcdesk", 4.0, -4.53); k.put("chair", 4.0, -3.92, 180); k.put("pcdesk", 6.0, -4.53); k.put("chair", 6.0, -3.92, 180); k.put("locker", 6.6, -1.36, 180); k.put("locker", 5.6, -1.36, 180)
			k.point("cell", -5.2, -2.4) # holding cell, with bars across its doorway
			for i in 6: k.box(Vector3(-2.0, 1.1, -2.42 + i * 0.165), Vector3(0.035, 2.2, 0.035), Color("2f3436"), false)
			k.point("police", 0, 2.0); k.lamp(-4, 2, 3.2); k.lamp(4, 2, 3.2); k.lamp(3, -3, 3.2); k.lamp(-4.6, -3, 3.2)
		"furniture":
			_word(k, "HOME & FURNITURE", Vector3(0, 3.75, 5.22), 0.5)
			_shell(k, 3.4, Color("8aa1ad"), WD, [dr(0, 1.8), wn(-4.2, 3.4, 0.6), wn(4.2, 3.4, 0.6)], [], [], [], "flat", rc)
			k.put("sofa", -4.5, -3.0 - 1.4); k.put("coffee", -4.5, -3.2); k.put("tv", -4.5, -0.9, 180); k.put("armchair", -6.3, -2.8, 90); k.put("bigbed", 5.6, -3.79); k.put("nightstand", 4.3, -4.68); k.put("wardrobe", 2.6, -4.59); _dining(k, 4.6, 0.6); k.put("bookcase", -0.6, -4.71); k.put("plant", 6.5, 4.4); k.put("plant", -6.5, 4.4); k.put("till", -2.6, 2.4)
			k.point("shop_home", -2.6, 3.2); k.lamp(-4, 0, 3.4); k.lamp(4, 0, 3.4)
		"storehouse":
			_shell(k, 4.4, mil, Color("7d7d77"), [[0.0, 5.0, 0.0, 3.6]], [], [], [], "flat", camo)
			for z in [-5.3, -3.0]:
				for x in [-7.6, -6.5, -4.4, -3.3, 3.3, 4.4, 6.5, 7.6]: k.put("crate", x, z)
			_row(k, "shelf", -8.0, 5.72, 3, 1.45, 180); k.put("desk", 6.0, 3.6, 180); k.put("chair", 6.0, 2.99)
			k.point("store", 0, 0); k.point("clean", 0, 2); k.doors.append({"pos": Vector3(-1, 0, 6), "axis": 0, "w": 2.0, "h": 0.0}); k.lamp(-4, 0, 4.4); k.lamp(4, 0, 4.4)
		"range":
			k.box(Vector3(0, -0.4, 0), Vector3(16, 0.84, 6), ST); k.box(Vector3(0, 3.1, 0), Vector3(16, 0.2, 6), camo)
			for x in [-7.8, -2.6, 2.6, 7.8]: k.box(Vector3(x, 1.5, -2.8), Vector3(0.2, 3, 0.2), WD); k.box(Vector3(x, 1.5, 2.8), Vector3(0.2, 3, 0.2), WD)
			for x in [-5.2, 0.0, 5.2]: k.put("longtable", x, -2.0)
			k.point("range", 0, 0); k.point("clean", 0, 1)
		"yard":
			k.box(Vector3(0, -0.42, 0), Vector3(22, 0.86, 16), Color("a58d63"))
			for x in [-8, -4, 0, 4, 8]:
				k.cyl(Vector3(x, 0.8, -5), 0.1, 1.6, WD, Vector3.UP, 6, 0.1, true); k.taper(Vector3(x, 1.35, -5), Vector3(0.5, 0.75, 0.35), Vector2(0.8, 0.8), Color("c2a878")); k.box(Vector3(x, 1.9, -5), Vector3(0.26, 0.3, 0.26), Color("c2a878")); k.box(Vector3(x, 1.5, -5), Vector3(1.3, 0.1, 0.1), WD)
			for i in 4: k.box(Vector3(-8 + i * 5, 0.5 + 0.15 * i, 4), Vector3(0.3, 1.0 + 0.3 * i, 3.4), WD)
			k.point("melee", 0, -3); k.point("clean", 0, 1)
		"silo":
			k.box(Vector3(0, -0.35, 0), Vector3(9, 0.9, 9), ST)
			k.cyl(Vector3(0, 0.45, 0), 2.6, 0.9, Color("5d625e"), Vector3.UP, 16, 2.4, true); k.box(Vector3(-1.2, 1.0, 0), Vector3(2.3, 0.25, 4.6), Color("c9a227")); k.box(Vector3(1.2, 1.0, 0), Vector3(2.3, 0.25, 4.6), Color("40464a"))
		"terminal": # the airport: check-in along the back, waiting seats in front, all glass
			var gls: Array = []
			for x in [-33.0, -27.0, -21.0, -9.0, -3.0, 3.0, 9.0, 21.0, 27.0, 33.0]: gls.append([x, 5.0, 0.5, 4.6])
			_shell(k, 6.0, Color("e7ebee"), Color("b9bcb8"), gls + [dr(-15, 2.2), dr(0, 1.2) if false else dr(15, 2.2)], gls + [dr(-15, 2.2), dr(15, 2.2)], [], [], "none")
			var blue := Color("2367b0")
			for i in 19: # a roof like a row of wings
				var x := -36.0 + i * 4.0; var up := 0.9 * sin(i * PI / 18.0) * 2.4
				k.box(Vector3(x, 6.3 + up, 0), Vector3(4.05, 0.3, 27.0), Color("f2f4f5") if i % 2 == 0 else Color("dfe4e8"))
				if i % 3 == 0: k.cyl(Vector3(x, 3.0, 12.6), 0.16, 6.2, Color("c9ced2"), Vector3.UP, 8, 0.16, true)
				if up > 0.3: for z in [-10.9, 10.9]: k.box(Vector3(x, 6.1 + up / 2.0, z), Vector3(4.05, up, 0.16), Color("9fc4d6"), false)
			k.box(Vector3(0, 5.35, 11.35), Vector3(76.2, 0.9, 0.3), blue, false); k.box(Vector3(0, 5.35, -11.35), Vector3(76.2, 0.9, 0.3), blue, false)
			_word(k, "THUNDER ISLAND AIRPORT", Vector3(0, 5.35, 11.55), 0.95)
			_word(k, "DEPARTURES", Vector3(-15, 3.0, 11.3), 0.5); _word(k, "ARRIVALS", Vector3(15, 3.0, 11.3), 0.5)
			for i in 8: var x := -9.0 + i * 2.6; k.put("till", x, -4.0); k.put("chair", x, -4.9)
			for x in [-34.0, -30.4, -26.8, -23.2, 22.0, 25.6, 29.2, 32.8]: for z in [-6.0, -3.0, 0.0, 3.0]: k.put("bench", x, z)
			for x in [-6.0, 0.0, 6.0]: k.put("bench", x, 3.0); k.put("bench", x, 6.0)
			for q in [Vector2(-37, 9.8), Vector2(37, 9.8), Vector2(-37, -9.8), Vector2(37, -9.8), Vector2(-11, 9.8), Vector2(11, 9.8), Vector2(-11, -9.8), Vector2(11, -9.8)]: k.put("plant", q.x, q.y)
			k.put("counter", -30.0, 8.2); k.put("counter", -28.2, 8.2); k.put("fridge", -26.6, 8.2, 180)
			k.point("shop_meal", -29.1, 7.0); k.point("clean", 0, 0)
			for x in [-30, -18, -6, 6, 18, 30]: k.lamp(x, 0, 6.0)
		"office":
			_shell(k, 3.2, mil, Color("8f8b80"), [dr(0, 1.4), wn(-5, 2.0), wn(5, 2.0)], [wn(-5, 1.4, 1.2)], [wn(2)], [wn(2)], "flat", camo)
			k.wall(1, -4.9, 4.9, 2.6, 3.2, CR, [dr(1.6, 1.0)])
			for x in [-6.6, -4.4, -2.2]: k.put("pcdesk", x, -2.6); k.put("chair", x, -1.99, 180); k.put("pcdesk", x, 1.4); k.put("chair", x, 2.01, 180)
			_row(k, "cabinet", 0.2, -4.67, 2, 1.0); k.put("plant", 2.1, 4.4); k.put("longtable", 5.3, -1.2)
			for x in [4.3, 5.3, 6.3]: k.put("chair", x, -1.91); k.put("chair", x, -0.49, 180)
			k.put("wallscreen", 5.3, -4.72); k.put("plant", 7.5, 4.5)
			k.point("computer", -4.4, -1.2); k.point("clean", 0.6, 0); k.lamp(-4, 0, 3.2); k.lamp(5.3, 0, 3.2)
		"classroom":
			_shell(k, 3.2, mil.lightened(0.08), WD, [dr(0, 1.4), wn(-4.4, 2.0), wn(4.4, 2.0)], [], [wn(0, 1.8)], [wn(0, 1.8)], "gable", camo)
			k.put("wallscreen", 0, -4.72); k.put("desk", 3.6, -3.2, 180); k.put("chair", 3.6, -3.81); k.put("bookcase", -5.6, -4.71); k.put("cabinet", 6.0, -4.67)
			for z in [-1.4, 0.4, 2.2]:
				for x in [-5.0, -2.7, 2.7, 5.0]: k.put("desk", x, z); k.put("chair", x, z + 0.61, 180)
			k.point("clean", 0, 0); k.lamp(-3.5, 0, 3.2); k.lamp(3.5, 0, 3.2)
		"rec":
			_shell(k, 3.3, mil.lightened(0.05), WD, [dr(0, 1.6), wn(-5, 2.2), wn(5, 2.2)], [wn(0, 2.0)], [], [], "flat", camo)
			k.put("sofa", -5.4, 1.6, 180); k.put("coffee", -5.4, 0.4); k.put("tv", -5.4, -5.2); k.put("armchair", -7.0, -0.8, 90); k.put("armchair", -3.6, -0.8, -90)
			k.box(Vector3(3.6, 0.8, -1.0), Vector3(2.6, 0.14, 1.4), Color("2f7a4a")); k.box(Vector3(3.6, 0.38, -1.0), Vector3(2.2, 0.74, 1.0), Color("5a3a24")); k.furn_log.append({"kind": "pool", "rect": Rect2(2.3, -1.7, 2.6, 1.4), "h": 0.9, "deg": 0, "x": 3.6, "z": -1.0})
			k.put("piano", 7.4, -2.0, -90); k.put("bookcase", 4.4, -5.21); k.put("bookcase", 6.4, -5.21); _dining(k, 5.0, 2.6); k.put("plant", -7.5, 5.0); k.put("plant", 7.5, 5.0); k.put("fridge", -7.4, -5.04)
			k.point("clean", 0, 1); k.lamp(-4.5, 0, 3.3); k.lamp(4, 0, 3.3)
