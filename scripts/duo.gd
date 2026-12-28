class_name Duo
extends RefCounted
## Jobs for two: a friend in the second seat works the guns, takes over the controls, or marks targets for everyone.

const KEEP := 90.0      # seconds a marked target stays marked
const BONUS := 500
## What the person in the second seat fires, once there are two of you.
const GUNNER := {"Attack helicopter": ["Cannon"], "Utility helicopter": ["Nose gun"], "Main battle tank": ["Shells", "Machine gun"], "Light tank": ["Shells", "Machine gun"]}

var main: Node
var marks := {}          # who marked it -> {"pos", "veh", "till", "fac"}

## The other player sitting up front with this one, or "".
func mate(id: String) -> String:
	var s: Array = main.seats.get(id, ["", 9])
	if s[1] > 1: return ""
	for x in main.seats: if main.seats[x][0] == s[0] and main.seats[x][1] == 1 - s[1] and not G.s.members.get(x, {"bot": true}).bot: return x
	return ""

func gunner(vid: String) -> String:
	if not G.s.vehicles.has(vid) or not GUNNER.has(G.s.vehicles[vid].model): return ""
	for x in main.seats: if main.seats[x][0] == vid and main.seats[x][1] == 1 and not G.s.members.get(x, {"bot": true}).bot: return x
	return ""

func may(q: Dictionary, v: Dictionary) -> bool: # is this one of the two people who can use its weapons?
	var s: Array = main.seats.get(q.id, ["", 9])
	return s[0] == v.id and (s[1] == 0 or s[1] == 1 and GUNNER.has(v.model))

## The pilot hands the controls to whoever sits next to them. Host only.
func swap(q: Dictionary, vel: Vector3) -> void:
	var s: Array = main.seats.get(q.id, ["", 9])
	if s[1] != 0: return
	var o := mate(q.id)
	if o == "": G.tell(q.id, "There is nobody next to you to take over."); return
	var v: Dictionary = G.s.vehicles.get(s[0], {}); var m: Dictionary = G.s.members[o]
	if v.is_empty() or v.has("ev"): return
	var k: String = D.VEHICLES[v.model].kind
	if k in ["heli", "jet"] and not G.may_fly(m) or m.rank < 5 and k == "tank" and m.role != "Tank crew": G.tell(q.id, "%s is not trained for this." % D.full_name(m)); return
	if v.owner != "" and not v.owner in [q.id, o]: return
	G.send_fx("swap", {"veh": v.id, "a": q.id, "b": o, "vel": vel})
	G.tell(o, "You have the controls!"); G.tell(q.id, "%s has the controls." % D.full_name(m))

func fx(k: String, d: Dictionary) -> void:
	if k == "mark":
		if d.pos == Vector3.INF: marks.erase(d.by); return
		marks[d.by] = {"pos": d.pos, "veh": d.veh, "till": Time.get_ticks_msec() + KEEP * 1000.0, "fac": d.fac}
		if d.by != G.me and G.allied(d.fac, G.m().fac): main.hud.note("%s has marked a target." % D.full_name(G.s.members[d.by])); main.player._play("click")
		return
	main.seats[d.a] = [d.veh, 1]; main.seats[d.b] = [d.veh, 0]
	if G.is_host: G.s.seats = main.seats.duplicate()
	if not main.vehicles.has(d.veh): return
	var v: Vehicle = main.vehicles[d.veh]; v.riders[d.a] = 1; v.riders[d.b] = 0
	if not G.me in [d.a, d.b]: return
	var p: Player = main.player; var third: bool = p.third
	if is_instance_valid(p.pit): p.pit.queue_free()
	p.pit = null
	p.enter(v, 0 if G.me == d.b else 1); p.third = third
	v.velocity = d.vel; v.tv = d.vel
	if v.kind == "jet" and p.seat == 0 and d.vel.length() > 25.0: v.speed = d.vel.length(); v.air = {"v": d.vel, "w": Vector3.ZERO, "thr": 0.8, "flap": 0, "gear": false, "n": 1.0, "aoa": 0.0, "stalled": false, "landed": 0.0}

## What the player is looking at, marked for the whole team.
func point() -> void:
	var p: Player = main.player; var c := p.cam; var a := c.global_position; var d := -c.global_basis.z
	var skip: Array = [p.get_rid()] if p.veh == null else [p.veh.get_rid()]
	var pr := PhysicsRayQueryParameters3D.create(a + d * 1.0, a + d * 1800.0, 1 | 4 | 8); pr.collide_with_areas = true; pr.exclude = skip
	var h := p.get_world_3d().direct_space_state.intersect_ray(pr)
	var at := Vector3.INF; var vid := ""
	if h:
		at = h.position
		if h.collider.has_meta("vehicle"): vid = h.collider.vid
	for x in main.vehicles: # aircraft are easy to miss by a little
		var u: Vector3 = main.vehicles[x].global_position - a
		if x != (p.veh.vid if p.veh else "") and u.length() < 4500.0 and u.normalized().dot(d) > 0.9995 - 6.0 / maxf(u.length(), 200.0) * 0.02 and (at == Vector3.INF or u.length() < at.distance_to(a) + 30.0): vid = x; at = main.vehicles[x].global_position
	if at == Vector3.INF: # far off: follow the sight down to the ground
		var q := a
		for i in 300:
			q += d * 20.0
			if q.y < W.height(Vector2(q.x, q.z)): at = q; break
	if at == Vector3.INF: main.hud.note("There is nothing there to mark."); return
	for id in marks: if id == G.me and where(marks[id]).distance_to(at) < 12.0: G.act("mark", {"pos": Vector3.INF, "veh": ""}); return # pointing at it again takes it off
	G.act("mark", {"pos": at, "veh": vid}); main.hud.note("Marked. Your team can see it.")

func where(m: Dictionary) -> Vector3: return main.vehicles[m.veh].global_position if m.veh != "" and main.vehicles.has(m.veh) else m.pos

func seen() -> Array: # [name, place] of what our side has marked
	var o := []; var now := Time.get_ticks_msec()
	for id in marks.keys():
		if marks[id].till < now or not G.s.members.has(id): marks.erase(id); continue
		if G.allied(marks[id].fac, G.m().fac): o.append([D.full_name(G.s.members[id]) if id != G.me else "Your target", where(marks[id])])
	return o

## Something was destroyed. Whoever pointed it out shares the credit. Host only.
func struck(by: String, at: Vector3) -> void:
	var q: Dictionary = G.s.members.get(by, {})
	if q.is_empty() or q.bot: return
	for id in marks.keys():
		var o: Dictionary = G.s.members.get(id, {})
		if o.is_empty() or id == by or not G.allied(marks[id].fac, q.fac) or where(marks[id]).distance_to(at) > 32.0: continue
		G.send_fx("mark", {"by": id, "pos": Vector3.INF, "veh": "", "fac": o.fac})
		_share(q, o); return
	var m := mate(by) # the two people in one machine always share
	if m != "": _share(q, G.s.members[m])

func _share(a: Dictionary, b: Dictionary) -> void:
	for x in [a, b]: x.money += BONUS; x.team = x.get("team", 0) + 1; G.tell(x.id, "Teamwork! You and %s get $%d each." % [D.full_name(b if x == a else a), BONUS])
	G.dirty = true
