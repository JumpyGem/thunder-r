class_name Honours
extends RefCounted
## Medals, promotions, aircraft paint and the marks for aircraft shot down. The host counts; everybody sees.

## name: what it is for, what is counted, how many it takes, the bonus, ribbon colours
const MEDALS := {
	"Good Service": ["Finish 3 duties", "duties", 3, 500, ["3f7a4c", "e8e6df"]],
	"Long Service": ["Finish 20 duties", "duties", 20, 3000, ["2f5fa8", "e8e6df"]],
	"Combat Badge": ["Defeat 10 enemy soldiers", "foes", 10, 800, ["8a2f2a", "2b2f31"]],
	"Iron Shield": ["Defeat 60 enemy soldiers", "foes", 60, 4000, ["2b2f31", "c8a23a"]],
	"First Victory": ["Shoot down an enemy aircraft", "kills", 1, 1000, ["6fa8d8", "e8e6df"]],
	"Ace": ["Shoot down 5 enemy aircraft", "kills", 5, 5000, ["c8a23a", "8a2f2a"]],
	"Double Ace": ["Shoot down 10 enemy aircraft", "kills", 10, 10000, ["c8a23a", "2b2f31"]],
	"Conqueror": ["Capture 3 outposts", "took", 3, 4000, ["8a2f2a", "c8a23a"]],
	"Defender": ["Hold off an attack on an outpost", "held", 1, 1500, ["2f5fa8", "c8a23a"]],
	"Builder": ["Help with 8 repairs", "fixed_n", 8, 1500, ["d08a3a", "4a4f52"]],
	"Brothers in Arms": ["Hit 5 targets as a team", "team", 5, 2500, ["3f7a4c", "c8a23a"]],
	"Guardian": ["Bring home a downed pilot", "saves", 1, 2500, ["e8e6df", "8a2f2a"]],
	"Spycatcher": ["Catch a spy", "spies", 1, 1500, ["5a3a7a", "e8e6df"]],
	"Wings": ["Pass every flying lesson", "lessons", 5, 2000, ["6fa8d8", "c8a23a"]]}
## What everything counts towards the next rank.
const WORTH := {"duties": 4, "foes": 1, "kills": 6, "took": 10, "held": 8, "fixed_n": 1, "team": 3, "saves": 10, "spies": 8, "lessons": 2}
const NEED := [8, 30, 90, 200]         # to be put forward for soldier, officer, general, deputy
## name: main colour, second colour, price, aircraft you must have shot down
const PAINT := {"Standard": ["", "", 0, 0], "Arctic": ["dfe5e8", "9fb0ba", 2000, 0], "Ocean": ["2c5f8a", "86b4cf", 2000, 0], "Desert": ["c2a06c", "8a6a42", 2000, 0], "Blossom": ["d987a6", "f1d3de", 3000, 0],
	"Midnight": ["1c2126", "3a4650", 5000, 1], "Tiger": ["d9791f", "1d1b1a", 8000, 2], "Crimson": ["8e1f24", "2a1a1c", 8000, 3], "Ace gold": ["c99a2e", "1d1f22", 15000, 5]}

var main: Node
var t := 0.0
var said := {}

static func count(q: Dictionary, k: String) -> int: return q.get("school", []).size() if k == "lessons" else int(q.get(k, 0))
static func points(q: Dictionary) -> int:
	var n := 0
	for k in WORTH: n += count(q, k) * WORTH[k]
	return n
static func ready(q: Dictionary) -> bool: return q.rank < NEED.size() and points(q) >= NEED[q.rank]

func add(q: Dictionary, k: String) -> void:
	if not q.is_empty() and not q.bot: q[k] = q.get(k, 0) + 1; G.dirty = true

func tick(dt: float) -> void: # host
	t -= dt
	if t > 0 or G.s.has("arena"): return
	t = 1.5
	for q in main.ai.players():
		var have: Array = q.get("medals", [])
		for m in MEDALS:
			if m in have or count(q, MEDALS[m][1]) < MEDALS[m][2]: continue
			have.append(m); q.medals = have; q.money += MEDALS[m][3]; G.dirty = true
			G.say("%s has earned the %s medal!" % [D.full_name(q), m], q.fac)
			G.send_fx("medal", {"id": q.id, "m": m}); break # one at a time
		if ready(q) and not q.get("rec", false):
			q.rec = true; G.dirty = true
			G.say("%s puts %s forward for promotion to %s." % [D.FACTIONS[q.fac].deputy, D.full_name(q), D.rank_name(q.rank + 1)], q.fac)

func fx(d: Dictionary) -> void:
	var q: Dictionary = G.s.members.get(d.id, {})
	if q.is_empty() or q.fac != G.m().get("fac", -1): return
	if d.id == G.me: main.hud.big("%s MEDAL\n%s.  $%d" % [d.m.to_upper(), MEDALS[d.m][0], MEDALS[d.m][3]]); main._play_ui("fanfare")

func paint(q: Dictionary, p: String) -> void: # host: buy a colour, or change to one you have
	if not PAINT.has(p): return
	var own: Array = q.get("liv", [])
	if p != "Standard" and not p in own:
		if q.get("kills", 0) < PAINT[p][3]: G.tell(q.id, "Shoot down %d enemy aircraft to unlock %s." % [PAINT[p][3], p]); return
		if q.money < PAINT[p][2]: G.tell(q.id, "%s costs $%d." % [p, PAINT[p][2]]); return
		q.money -= PAINT[p][2]; own.append(p); q.liv = own
	q.livery = p; G.dirty = true
	G.tell(q.id, "Your aircraft will be painted %s." % p.to_lower() if p != "Standard" else "Back to the standard colours.")
	if main.seats.has(q.id) and main.seats[q.id][1] == 0: wear(q, main.seats[q.id][0])

## The aircraft takes the colours and the marks of whoever flies it.
func wear(q: Dictionary, vid: String) -> void:
	var v: Dictionary = G.s.vehicles.get(vid, {})
	if v.is_empty() or q.is_empty() or q.bot or not Falls.aircraft(v): return
	v.coat = q.get("livery", "Standard"); v.tally = mini(q.get("kills", 0), 20); G.dirty = true

## Puts what the state says onto the aircraft that are here.
var look := 0.0
func show(dt: float) -> void:
	look -= dt
	if look > 0: return
	look = 0.5
	for vid in main.vehicles:
		var v: Dictionary = G.s.vehicles.get(vid, {})
		if v.is_empty() or not v.has("coat"): continue
		var n: Vehicle = main.vehicles[vid]
		if n.coat != v.coat: n.dress(v.coat, v.fac)
		if n.tally != v.tally: _marks(n, v.tally)

## A row of little roundels under the cockpit, one for each aircraft shot down, laid onto the skin itself.
func _marks(n: Vehicle, many: int) -> void:
	n.tally = many
	if is_instance_valid(n.tallies): n.tallies.queue_free()
	n.tallies = null
	if many <= 0: return
	var skin: TriangleMesh = n.parts[["hull", "canopy"][0]].mesh.generate_triangle_mesh() if n.parts.has("hull") else null
	var cone: TriangleMesh = n.parts.canopy.mesh.generate_triangle_mesh() if n.parts.has("canopy") else null
	var k := Kit.new(); var e: Vector3 = n.eye(0)
	for s in [-1.0, 1.0]:
		for i in many:
			var from := Vector3(s * 6.0, e.y - 0.62 - (i / 5) * 0.2, e.z - 0.75 + (i % 5) * 0.2)
			var best := {}
			for tm in [skin, cone]:
				if tm == null: continue
				var h: Dictionary = tm.intersect_ray(from, Vector3(-s, 0, 0))
				if not h.is_empty() and (best.is_empty() or absf(h.position.x) > absf(best.position.x)): best = h
			if best.is_empty() or absf(best.position.x) < 0.12 or absf(best.position.x) > 2.2: continue
			var nm: Vector3 = best.normal; if nm.x * s < 0: nm = -nm
			k.cyl(best.position + nm * 0.006, 0.08, 0.008, Color("f2efe6"), nm, 16); k.cyl(best.position + nm * 0.012, 0.055, 0.008, Color("b8252b"), nm, 16)
	if k.V.is_empty(): return
	var mi := MeshInstance3D.new(); mi.mesh = k.mesh(); mi.visibility_range_end = 160; n.add_child(mi); n.tallies = mi
