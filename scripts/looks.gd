class_name Looks
extends RefCounted
## Everything about how someone looks: what can be chosen, what people get if nobody has chosen, and how much their gear protects them.

## Gear, its name on screen, and the share of damage it takes off. Headgear is chosen separately.
const GEAR := {"vest": ["Armour vest", 0.14], "belt": ["Belt and pouches", 0.01], "knees": ["Knee pads", 0.01], "goggles": ["Goggles", 0.01], "gloves": ["Gloves", 0.0], "mask": ["Face mask", 0.0], "scarf": ["Scarf", 0.0], "headset": ["Headset", 0.0], "nvg": ["Night vision", 0.0], "holster": ["Leg holster", 0.0], "pack": ["Backpack", 0.0]}
const HATS := ["uniform", "helmet", "beret", "cap", "none"]
const HELMET := 0.08
const BUILDS := ["slim", "average", "athletic", "heavy"]
const SKINS := ["f0c9a4", "e2b08c", "d9a47a", "c98f6b", "a9714b", "8d5a3b", "6f452c", "4a2e20"]
const HAIRS := ["17130f", "2b1d14", "5a3a20", "8a3b1c", "b8863c", "d9bd84", "6b6b6b", "d8d8d8"]
const EYES := ["3a2a1c", "5a3a22", "8a6a30", "3f7a4a", "2f5f86", "6a8fae", "6a6f74"]
const PAINTS := ["None", "Stripes", "Camouflage"]
const SHE := ["Sandstorm", "Brightheart", "Squirrelflight", "Leafpool", "Cinderheart", "Leafstar", "Cherrytail", "Plumwillow", "Ashfoot", "Nightcloud", "Mistystar", "Mothwing", "Mosspelt", "Willowshine", "Russetfur", "Tawnypelt", "Nova Kestrel", "Doc Halloway", "Rook Tanner", "Captain Sable Orrin", "Captain Maren Tull"]
const HIS := ["short", "short", "crop", "crop", "fade", "fade", "curlytop", "buzz", "buzzfade", "sidepart", "slickback", "bald", "dreads", "afro", "mohawk"]
const HERS := ["ponytail", "ponytail", "bun", "bun", "braid", "braid", "bob", "long", "longcurly", "short", "afro", "dreads"]

## What someone looks like: what has been chosen for them, and the rest picked from their id so it never changes.
static func of(pid: String, given: Dictionary, nm := "") -> Dictionary:
	var n := func(k: String) -> int: return absi(hash(k + pid + k)) % 9973
	var pick := func(k: String, l: Array): return l[n.call(k) % l.size()]
	var she: bool = nm in SHE or (n.call("body") % 5 < 2 and not _named(nm))
	if given.has("body"): she = given.body == "woman"
	var o := {"body": "woman" if she else "man", "skin": pick.call("skin", SKINS), "hair": pick.call("hair", HAIRS.slice(0, 5)), "eyes": pick.call("eyes", EYES), "style": pick.call("style", HERS if she else HIS), "beard": "none" if she else pick.call("beard", ["none", "none", "none", "stubble", "stubble", "heavy", "full"]),
		"build": pick.call("build", ["average", "average", "slim", "athletic", "athletic", "heavy"]), "tall": 0.95 + n.call("tall") % 100 * 0.001, "hat": "uniform", "face": []}
	for i in 14: o.face.append((n.call("face%d" % i) % 100 - 50) * 0.012)
	if SKINS.find(o.skin) >= 4: o.hair = pick.call("hair", HAIRS.slice(0, 3)); o.eyes = pick.call("eyes", EYES.slice(0, 2))
	for k in given: o[k] = given[k]
	return o

static func _named(nm: String) -> bool: return D.FACTIONS.any(func(f): return nm == f.leader or nm == f.deputy or nm in f.soldiers) or D.CAST.any(func(c): return c.name == nm)

## What headgear and gear they are really wearing. civ: 0 soldier, 1 civilian, 2 police.
static func worn(pid: String, lk: Dictionary, rank: int, civ := 0) -> Array:
	if civ == 1: return []
	if civ == 2: return ["cap", "vest", "belt", "holster"]
	var hat: String = lk.get("hat", "uniform")
	if hat == "uniform": hat = "beret" if rank >= 3 else "helmet"
	var g := []
	if lk.has("gear"): g = lk.gear.duplicate()
	else:
		var n := absi(hash(pid + "gear")) % 997; g = ["belt", "gloves", "holster"]
		if rank < 4: g.append("vest")
		if rank < 3: g.append_array(["knees", "pack"])
		if hat == "helmet":
			g.append("headset")
			if n % 3 == 0: g.append("goggles")
			elif n % 3 == 1 and rank < 2: g.append("nvg")
		if n % 4 == 0 and rank < 3: g.append("mask")
		if n % 5 == 1: g.append("scarf")
	if hat != "none": g.push_front(hat)
	return g

## The share of damage their gear stops.
static func armour(g: Array) -> float:
	var a := HELMET if "helmet" in g else 0.0
	for k in g: if GEAR.has(k): a += GEAR[k][1]
	return a

## A look that arrived from another computer or a file: only things that exist, in sizes that make sense.
static func clean(d: Dictionary) -> Dictionary:
	var o := {}
	var of_ := {"body": ["man", "woman"], "build": BUILDS, "hat": HATS, "style": Face.HAIR.keys(), "beard": Face.BEARDS.keys(), "wear": ["uniform", "plain"]}
	for k in of_: if d.get(k) is String and d[k] in of_[k]: o[k] = d[k]
	for k in ["skin", "hair", "eyes", "brow", "lips", "top", "legs"]: if d.get(k) is String and d[k].length() == 6 and d[k].is_valid_html_color(): o[k] = d[k]
	var size := {"tall": Soldier.TALL, "freckles": [0.0, 1.0], "brows": [0.0, 1.0], "male": [0.0, 1.0]}
	for k in size: if (d.get(k) is float or d.get(k) is int) and is_finite(d[k]): o[k] = clampf(d[k], size[k][0], size[k][1])
	if d.get("paint") is int or d.get("paint") is float: o.paint = clampi(int(d.paint), 0, PAINTS.size() - 1)
	if d.get("face") is Array:
		o.face = []
		for x in d.face.slice(0, 14): o.face.append(clampf(float(x), -1, 1) if (x is float or x is int) and is_finite(x) else 0.0)
	if d.get("gear") is Array: o.gear = GEAR.keys().filter(func(g): return g in d.gear)
	return o
