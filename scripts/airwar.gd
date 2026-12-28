class_name Airwar
extends Node
## Everything that fights in the sky, and everything that just flies past. The host decides; the others see missiles, flares and bombs through effects.

const TURN := 0.24       # how hard an ordinary pilot turns, radians a second. A player can out-turn this.
const FAST := 205.0
var main: Node
var msls: Array = []     # {id, p, v, tgt, by, t, node, trail}
var drops: Array = []    # bombs and rockets on their way: {p, v, node, bomb, t}
var sky: Array = []      # passing traffic: {id, model, pos, v, rot}
var marks := {}          # vehicle id -> the player who hit it last
var n := 0
var t := 0.0
var next_raid := 260.0
var next_civ := 6.0
var cool := {}           # military -> seconds before it sends fighters up again because of an intruder
var warned := {}
var chance := RandomNumberGenerator.new()

func _process(dt: float) -> void:
	_missiles(dt); _drops(dt)
	if not G.is_host or not main.in_world or main.ai == null or G.s.has("arena"): return
	_traffic(dt)
	t -= dt
	if t > 0: return
	t = 0.5
	_think(0.5)

# ------------------------------------------------------------ missiles and flares
func launch(v: Dictionary, tgt: String, by: String, vel := Vector3.ZERO, at := Vector3.INF) -> void:
	var am: Dictionary = G.ammo(v)
	if am.get("Missiles", 0) <= 0: return
	am.Missiles -= 1; n += 1
	var nd: Vehicle = main.vehicles[v.id]
	if at == Vector3.INF or at.distance_to(nd.global_position) > 120: at = nd.global_position
	if vel == Vector3.ZERO: vel = nd.tv
	var d: Vector3 = -nd.global_basis.z if nd.kind == "jet" else (main.vehicles[tgt].global_position - at).normalized()
	G.send_fx("msl", {"id": n, "p": at + Vector3(0, -0.6, 0) + d * 5.0, "v": vel.limit_length(260) + d * 60.0, "tgt": tgt, "by": by, "am": am.Missiles, "veh": v.id})

func flares(vid: String) -> void:
	var v: Dictionary = G.s.vehicles[vid]
	G.ammo(v).Flares = maxi(0, G.ammo(v).get("Flares", 0) - 1)
	G.send_fx("flares", {"veh": vid})
	for m in msls: if m.tgt == vid and m.p.distance_to(main.vehicles[vid].global_position) < 1600.0 and chance.randf() < (0.7 if _turning(vid) else 0.4): G.send_fx("decoy", {"id": m.id})

## Flares work far better together with a hard turn or a steep roll.
func _turning(vid: String) -> bool: return main.vehicles.has(vid) and main.vehicles[vid].global_basis.y.y < 0.72

func threat(vid: String) -> float: # how near the closest missile is
	var b := INF
	for m in msls: if m.tgt == vid and main.vehicles.has(vid): b = minf(b, m.p.distance_to(main.vehicles[vid].global_position))
	return b

func fx(k: String, d: Dictionary) -> void:
	match k:
		"msl":
			if G.s.vehicles.has(d.veh): G.ammo(G.s.vehicles[d.veh]).Missiles = d.am
			var nd := MeshInstance3D.new(); nd.mesh = Milsmith.missile(); main.add_child(nd); nd.global_position = d.p
			msls.append({"id": d.id, "p": d.p, "v": d.v, "tgt": d.tgt, "by": d.by, "t": 0.0, "node": nd, "trail": _trail(nd, 1.15)})
			main._sound("sniper", d.p, 4, 1500)
			if main.player.veh and main.player.veh.vid == d.tgt: G.toast.emit("Missile! Turn hard and press X for flares.")
		"decoy": for m in msls: if m.id == d.id: m.tgt = ""; m.t = maxf(m.t, 8.5)
		"mslend": for m in msls.duplicate(): if m.id == d.id: _end(m)
		"flares":
			if not main.vehicles.has(d.veh): return
			var v: Vehicle = main.vehicles[d.veh]
			for i in 6:
				var nd := MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = 0.28; m.height = 0.56; m.radial_segments = 6; m.rings = 3
				var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color("fff3c0"); m.material = mt; nd.mesh = m
				main.add_child(nd); nd.global_position = v.global_position
				var tr := _trail(nd, 0.6)
				var o := {"v": (v.velocity if v.driven else v.tv) * 0.7 + v.global_basis * Vector3((i - 2.5) * 6.0, -4.0 - absf(i - 2.5), 0), "last": 3.2}
				main.tmp.append({"node": nd, "t": 3.2, "fn": func(x, tt): var dd: float = o.last - tt; o.last = tt; o.v.y -= 6.0 * dd; o.v *= exp(-dd * 0.6); x.global_position += o.v * dd; if tt < 0.9: tr.emitting = false; x.transparency = 1.0})
		"bomb", "rocket":
			var nd := MeshInstance3D.new()
			if k == "rocket": nd.mesh = Milsmith.missile(); nd.scale = Vector3.ONE * 0.55
			else:
				var q := Kit.new(); q.cyl(Vector3.ZERO, 0.2, 1.3, Color("4d5338"), Vector3.FORWARD, 10); q.cyl(Vector3(0, 0, -0.85), 0.2, 0.4, Color("4d5338"), Vector3.FORWARD, 10, 0.04); q.box(Vector3(0, 0, 0.7), Vector3(0.6, 0.03, 0.4), Color("33382a"), false); q.box(Vector3(0, 0, 0.7), Vector3(0.03, 0.6, 0.4), Color("33382a"), false); nd.mesh = q.mesh()
			main.add_child(nd); nd.global_position = d.pos
			if k == "rocket": _trail(nd, 0.5)
			drops.append({"p": d.pos, "v": d.vel, "node": nd, "bomb": k == "bomb", "by": d.get("by", ""), "t": 0.0})

func _trail(nd: Node3D, sz: float) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.amount = 90; c.lifetime = 1.8; c.local_coords = false; c.position = Vector3(0, 0, 1.2)
	c.direction = Vector3.BACK; c.spread = 8; c.initial_velocity_min = 0.5; c.initial_velocity_max = 2.0; c.gravity = Vector3(0, 0.4, 0); c.scale_amount_min = 0.5; c.scale_amount_max = 1.2
	var m := BoxMesh.new(); m.size = Vector3.ONE * sz
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.material = mt; c.mesh = m
	var g := Gradient.new(); g.set_color(0, Color(1, 0.9, 0.7, 0.9)); g.set_color(1, Color(0.85, 0.85, 0.87, 0.0)); g.add_point(0.08, Color(0.92, 0.92, 0.93, 0.75)); c.color_ramp = g
	nd.add_child(c)
	return c

func _end(m: Dictionary) -> void:
	msls.erase(m)
	if not is_instance_valid(m.node): return
	m.trail.emitting = false; m.node.mesh = null
	main.tmp.append({"node": m.node, "t": 2.0})

func _missiles(dt: float) -> void:
	for m in msls.duplicate():
		m.t += dt
		var sp: float = minf(m.v.length() + 300.0 * dt, 520.0) if m.t < 8.0 else m.v.length() - 22.0 * dt
		var d: Vector3 = m.v.normalized()
		var hit := false
		if m.tgt != "" and main.vehicles.has(m.tgt):
			var o: Vehicle = main.vehicles[m.tgt]
			var ov: Vector3 = o.velocity if o.driven else o.tv
			var at: Vector3 = o.global_position + Vector3(0, 1, 0)
			if G.is_host and dt > 0.0: # a hard turn while it is close can shake it off
				m.g = lerpf(m.get("g", 0.0), minf((ov - m.get("ov", ov)).length() / dt / 9.8, 12.0), minf(1.0, dt * 6.0)); m.ov = ov
				if m.p.distance_to(at) < 750.0 and m.g > (4.5 if o.kind == "jet" else 2.2) and chance.randf() < dt * 0.55: G.send_fx("decoy", {"id": m.id}); if not m.has("lost"): m.lost = true; for id in main.seats: if main.seats[id][0] == o.vid and not G.s.members[id].bot: G.tell(id, "You shook it off!")
			var to: Vector3 = at + ov * minf(m.p.distance_to(at) / maxf(sp - ov.dot((at - m.p).normalized()), 120.0), 4.0) - m.p
			var an := d.angle_to(to)
			if an > 0.0005: d = d.slerp(to.normalized(), minf(1.0, 260.0 / sp * dt / an)).normalized() # a hard turn at the right moment beats it
			var c := Geometry3D.get_closest_point_to_segment(at, m.p, m.p + d * sp * dt)
			hit = c.distance_to(at) < 10.0
			if d.dot(at - m.p) < 0 and m.p.distance_to(at) < 90.0: # gone past: it comes round for one more try
				if m.t > 9.0 or m.get("again", 0) > 90: m.tgt = ""
				else: m.again = m.get("again", 0) + 1
			if m.p.y < W.height(Vector2(m.p.x, m.p.z)) + 25.0 and m.p.distance_to(at) > 220.0: d = (d + Vector3.UP * 2.5 * dt).normalized() # stays clear of hills on the way
		m.v = d * sp; m.p += m.v * dt
		if is_instance_valid(m.node): m.node.global_position = m.p; m.node.look_at(m.p + m.v, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)
		if not G.is_host:
			if m.t > 18.0: _end(m)
		elif hit:
			var v: Dictionary = G.s.vehicles.get(m.tgt, {})
			G.send_fx("boom", {"pos": m.p, "r": 5.0}); G.send_fx("mslend", {"id": m.id})
			var bot := not _flown(m.tgt)
			if G.s.has("arena") or m.tgt.begins_with("tr"): main.fun.struck(m.by, m.tgt)
			elif not v.is_empty(): main.host_hit(m.by, "", m.tgt, _soft(m.by, m.tgt, D.VEHICLES[v.model].hp * (0.8 if bot else 0.55)))
		elif m.t > 15.0 or m.p.y < W.height(Vector2(m.p.x, m.p.z)): G.send_fx("boom", {"pos": m.p, "r": 3.0}); G.send_fx("mslend", {"id": m.id})

## When it is not all-out war, computer pilots drive each other off: a badly hit plane gets away. Only players finish them.
func _soft(by: String, vid: String, dmg: float) -> float:
	if Pace.level() == 2 or G.s.has("arena") or _flown(vid) or not G.s.vehicles.has(vid) or not G.s.members.get(by, {"bot": true}).bot: return dmg
	var v: Dictionary = G.s.vehicles[vid]; var full: float = D.VEHICLES[v.model].hp
	return minf(dmg, maxf(0.0, v.hp - full * 0.35)) if Pace.level() == 0 else dmg * 0.6

func _flown(vid: String) -> bool:
	for id in main.seats: if main.seats[id][0] == vid and main.seats[id][1] == 0 and G.s.members.has(id) and not G.s.members[id].bot: return true
	return false

func _drops(dt: float) -> void:
	for i in range(drops.size() - 1, -1, -1):
		var b: Dictionary = drops[i]
		b.t += dt
		if b.bomb: b.v.y -= 9.8 * dt
		b.p += b.v * dt
		if is_instance_valid(b.node): b.node.global_position = b.p; b.node.look_at(b.p + b.v, Vector3.UP if absf(b.v.normalized().y) < 0.98 else Vector3.RIGHT)
		if b.p.y > W.height(Vector2(b.p.x, b.p.z)) + 0.3 and b.t < (14.0 if b.bomb else 2.8): continue
		if b.bomb and G.is_host: main.explode(b.p, 8.0, b.by, 5)
		if is_instance_valid(b.node): b.node.queue_free()
		drops.remove_at(i)

# ------------------------------------------------------------ who shot what down
func mark(v: Dictionary, by: String) -> void:
	if by != "" and not v.has("fail") and Falls.aircraft(v) and G.s.members.has(by) and not G.allied(G.s.members[by].fac, v.fac): marks[v.id] = by

func _credit() -> void:
	for vid in marks.keys():
		var v: Dictionary = G.s.vehicles.get(vid, {})
		if v.is_empty(): marks.erase(vid); continue
		if v.hp > 0 and not v.has("fail"): continue
		var q: Dictionary = G.s.members.get(marks[vid], {})
		marks.erase(vid)
		if q.is_empty(): continue
		var line := "%s shot down a %s %s!" % [D.full_name(q), D.FACTIONS[v.fac].name, v.model.to_lower()]
		if q.bot and Pace.level() < 2: G.jot(line)
		else: G.say(line, q.fac)
		if q.bot: continue
		q.money += 900; q.kills = q.get("kills", 0) + 1
		G.tell(q.id, "Splash one! $900 bonus.")
		if not q.job.is_empty() and q.job.steps[q.job.step].k == "hunt": G.advance(q)

# ------------------------------------------------------------ when fighters go up
func hostile_up(f: int, at: Vector2, r: float) -> Array: # vehicles at war with f that are in the air near here
	return G.s.vehicles.values().filter(func(v): return v.hp > 0 and not v.has("ev") and not v.has("fail") and G.at_war(f, v.fac) and Vector2(v.pos.x, v.pos.z).distance_to(at) < r and Falls.flying(v))

func running(f: int, k: String) -> bool: return G.s.ops.values().any(func(o): return o.fac == f and o.kind == k)

func _think(dt: float) -> void:
	_credit()
	for f in cool: cool[f] -= dt
	Pace.tick(dt)
	next_raid -= dt
	var ros: Roster = main.ai.roster
	for f in ros.facs(): # raids on a player's base
		var foes := range(5).filter(func(e): return G.at_war(f, e))
		if next_raid <= 0 and foes.size() > 0 and Pace.open():
			next_raid = chance.randf_range(420, 660) * Pace.times()
			var e: int = foes[chance.randi() % foes.size()]
			if e == 1 and Front.count(1, "fuel") == 0: next_raid *= 1.7
			raid(e, f)
		var b: Dictionary = W.base_of(f)
		var near := hostile_up(f, b.c, 9500.0 if Front.count(f, "radar") > 0 or f > 1 else 5200.0)
		if Pace.level() < 2: near = near.filter(func(v): return Pace.raider(v.id, ros.live) or _flown(v.id)) # their everyday patrols are no reason for an alarm
		if near.size() > 0 and not running(f, "scramble") and cool.get(f, 0.0) <= 0:
			cool[f] = 120.0 if Pace.level() == 2 else 600.0 # one alarm for each raid
			G.say("Air raid! %d %s %s heading for the base. Fighters are scrambling: press J to help." % [near.size(), D.FACTIONS[near[0].fac].name, "plane is" if near.size() == 1 else "planes are"], f)
			ros._open(f, "scramble", true)
			G.send_fx("alarm", {"pos": Vector3(b.c.x, b.h + 12, b.c.y)})
	for f in 5: # anyone flying over a base they are at war with
		var b: Dictionary = W.base_of(f)
		var near := hostile_up(f, b.c, 4200.0)
		if near.size() > 0 and not f in ros.facs() and not running(f, "defend") and cool.get(f, 0.0) <= 0:
			var pl := near.filter(func(v): return _flown(v.id))
			if pl.size() > 0:
				cool[f] = 200.0
				if ros._open(f, "defend", false): for id in main.seats: if main.seats[id][0] == pl[0].id: G.tell(id, "%s has seen you. Their fighters are taking off!" % D.FACTIONS[f].name)
		for v in near: # guns around the base
			if Vector2(v.pos.x, v.pos.z).distance_to(b.c) > 1500.0 or v.pos.y - b.h > 1300.0 or chance.randf() > 0.5: continue
			var g: Vector2 = b.c + Vector2.from_angle(chance.randf() * TAU) * 320.0
			var a := W.at(g, 3.0); var e: Vector3 = v.pos + Vector3(chance.randf_range(-14, 14), chance.randf_range(-10, 14), chance.randf_range(-14, 14))
			main.send_shot(a, e, "rifle")
			if chance.randf() < (0.1 if _flown(v.id) else 0.3): main.host_hit("", "", v.id, _soft("", v.id, 22.0))

func raid(e: int, f: int) -> bool:
	if running(e, "attack"): return false
	if not main.ai.roster._open(e, "attack", false): return false
	for o in G.s.ops.values(): if o.fac == e and o.kind == "attack": o.on = f
	return true

## What a bomber goes for: the runway, the hangars, or the middle of the base.
func _aim_at(f: int) -> Vector2:
	var b: Dictionary = W.base_of(f); var n := chance.randi() % 3
	if n == 0: return b.c + W.in_base(f, "air", Vector2(chance.randf_range(-300, 300), -330))
	var l: Array = b.buildings.filter(func(x): return x.type in (["hangar", "tower"] if n == 1 else ["armoury", "garage", "silo", "mess", "hq", "missile"]))
	return b.c + l[chance.randi() % l.size()].lp

# ------------------------------------------------------------ flying and fighting
## easy: an everyday patrol, which leaves other patrols alone. Nobody goes after a damaged plane that is limping home either.
func _foe(f: int, p: Vector3, d: Vector3, r: float, easy := false) -> String:
	var calm := Pace.level() < 2; var live: Dictionary = main.ai.roster.live
	var best := ""; var bs := INF
	for v in G.s.vehicles.values():
		if v.hp <= 0 or v.has("ev") or v.has("fail") or not G.at_war(f, v.fac) or not Falls.aircraft(v) or not main.vehicles.has(v.id): continue
		var to: Vector3 = main.vehicles[v.id].global_position - p; var L := to.length()
		if L > r or not Falls.flying(v): continue
		if calm and not _flown(v.id):
			if v.hp < D.VEHICLES[v.model].hp * 0.45: continue
			if D.VEHICLES[v.model].kind != "jet" or D.VEHICLES[v.model].has("cargo"): continue # not after transports and helicopters
			if easy and not Pace.raider(v.id, live): continue
		var s := L * (1.4 - to.normalized().dot(d) * 0.4)
		if s < bs: bs = s; best = v.id
	return best

## Called every frame for a fighter once it has climbed away. Returns true when it is back where the landing begins.
func fly(b: Dictionary, v: Dictionary, g: Dictionary, r: Dictionary, dt: float) -> bool:
	var p: Vector3 = v.pos
	if not r.has("dir"):
		var y: float = r.yaw
		r.dir = Vector3(-sin(y), 0.1, -cos(y)).normalized(); r.tgt = ""; r.look = 0.0; r.up = 0.0; r.bombs = 6 if g.kind == "attack" and r.i % 2 == 0 else 0; r.pass = 0; r.gun = 0.0; r.quiet = 0.0; r.ms = chance.randf_range(4, 10); r.drop = 0.0; r.home = false; r.wob = chance.randf() * 9.0
	r.up += dt; r.look -= dt; r.ms -= dt; r.gun -= dt; r.drop -= dt
	var base: Dictionary = W.base_of(g.fac)
	var on: Dictionary = W.base_of(g.get("on", 0)) if g.kind == "attack" else base
	if r.look <= 0:
		r.look = 0.7
		r.tgt = _foe(g.fac, p, r.dir, 4200.0 if g.kind == "attack" else (15000.0 if Pace.level() == 2 or g.kind != "jets" else 6000.0), g.kind == "jets")
		if g.kind != "attack": r.quiet = 0.0 if r.tgt != "" else r.quiet + 0.7
		if r.up > 330.0 or r.quiet > 14.0 or v.hp < D.VEHICLES[v.model].hp * 0.45 or g.kind == "attack" and r.pass >= 3 and r.tgt == "": r.home = true
	var want := Vector3.ZERO; var top := FAST
	if r.home:
		var to: Vector3 = r.c[3].sample_baked(0.0) - p
		if to.length() < 320.0: r.erase("dir"); return true
		want = to; top = 150.0 if to.length() < 2500.0 else FAST
	elif r.tgt != "" and main.vehicles.has(r.tgt) and (g.kind != "attack" or r.bombs == 0 or p.distance_to(main.vehicles[r.tgt].global_position) < 1100.0):
		var o: Vehicle = main.vehicles[r.tgt]
		var ov: Vector3 = o.velocity if o.driven else o.tv
		var L := p.distance_to(o.global_position)
		want = o.global_position + ov * minf(L / 700.0, 2.5) - p
		top = clampf(ov.length() + clampf((L - 350.0) * 0.12, -25.0, 70.0), 95.0, FAST)
		if L < 160.0: want = want + Vector3.UP * (260.0 if r.i % 2 == 0 else -120.0) + r.dir.cross(Vector3.UP) * 200.0 # does not fly into it
		var an: float = r.dir.angle_to(o.global_position - p)
		var me := _flown(r.tgt)
		if an < 0.13 and L < 950.0 and r.gun <= 0:
			r.gun = 0.16
			main.send_shot(p + r.dir * 8.0, o.global_position + Vector3(chance.randf_range(-6, 6), chance.randf_range(-5, 5), chance.randf_range(-6, 6)), "rifle")
			if chance.randf() < (0.13 if me else 0.2): main.host_hit(b.id, "", r.tgt, _soft(b.id, r.tgt, 13.0 if me else 24.0))
		if an < 0.4 and L > 500.0 and L < 2600.0 and r.ms <= 0 and threat(r.tgt) == INF:
			r.ms = chance.randf_range(22, 36) if me else chance.randf_range(12, 20); launch(v, r.tgt, b.id, r.dir * r.v)
	elif g.kind == "attack":
		if not r.has("aim"): r.aim = _aim_at(int(g.get("on", 0)))
		var c := Vector3(r.aim.x, on.h + 210.0, r.aim.y)
		var fl := Vector2(c.x - p.x, c.z - p.z)
		if r.get("past", false): # runs out before turning for another go
			want = r.away
			if fl.length() > 2300.0: r.past = false
		else:
			want = c - p + Vector3(0, 0, sin(r.wob) * 90.0)
			if fl.length() > 6000.0: want.y = maxf(want.y, 250.0) if p.y < on.h + 500.0 else 0.0
			if fl.length() < 1000.0 and r.bombs > 0 and r.drop <= 0 and r.up > 20.0:
				r.drop = 0.55; r.bombs -= 1
				G.send_fx("bomb", {"pos": p + Vector3(0, -2, 0), "vel": r.dir * r.v, "by": b.id if G.s.members.has(b.id) else ""})
			if fl.length() < 160.0: r.past = true; r.pass += 1; r.away = Vector3(r.dir.x, 0.12, r.dir.z); r.bombs = 6 if r.i % 2 == 0 and r.pass < 3 else 0
	else: # circles over the base, waiting
		var c := Vector2(p.x - base.c.x, p.z - base.c.y); var a := c.angle() + 0.5
		var to: Vector2 = base.c + Vector2.from_angle(a) * 2300.0
		want = Vector3(to.x, base.h + 520.0, to.y) - p; top = 150.0
	if threat(v.id) < 700.0 and G.ammo(v).get("Flares", 0) > 0 and r.get("fl", 0.0) < r.up: r.fl = r.up + 2.5; if chance.randf() < 0.45: flares(v.id)
	want = want.normalized() if want.length() > 1.0 else r.dir
	want.y = clampf(want.y, -0.55, 0.6)
	var lid := 5500.0 if r.tgt != "" and _flown(r.tgt) else 2200.0 # computer fights stay where people can see them
	if p.y > lid - 700.0: want.y = minf(want.y, clampf((lid - p.y) / 900.0, -0.5, 0.6))
	# never into a hill
	var gap := INF
	for ah in [0.0, 1.5, 3.5, 6.0]: var q: Vector3 = p + r.dir * r.v * ah; gap = minf(gap, p.y + r.dir.y * r.v * minf(ah, 3.0) - W.height(Vector2(q.x, q.z)))
	if gap < 110.0: want = Vector3(want.x, clampf((110.0 - gap) / 90.0, 0.15, 0.9), want.z)
	want = want.normalized()
	var an2: float = r.dir.angle_to(want)
	var before: Vector3 = r.dir
	if an2 > 0.0005: r.dir = r.dir.slerp(want, minf(1.0, (0.55 if gap < 60.0 else TURN) * dt / an2)).normalized() if an2 < 3.1 else r.dir.rotated(Vector3.UP, TURN * dt)
	r.v = move_toward(r.v, top, dt * 16.0)
	p += r.dir * r.v * dt
	p.y = maxf(p.y, W.height(Vector2(p.x, p.z)) + 25.0)
	var yw := atan2(-r.dir.x, -r.dir.z)
	var rate := angle_difference(atan2(-before.x, -before.z), yw) / maxf(dt, 0.001)
	r.yaw = yw
	r.roll = lerpf(r.roll, clampf(rate * 5.2, -1.25, 1.25), minf(1.0, dt * 2.2))
	v.pos = p; v.yaw = yw; b.pos = p; b.vs = r.v; b.yaw = yw
	main.move_vehicle(v.id, p, Basis.from_euler(Vector3(asin(clampf(r.dir.y, -1, 1)) + 0.03, yw, r.roll)).get_rotation_quaternion(), r.v)
	return false

# ------------------------------------------------------------ passing traffic
const PASS := {"Island airliner": [700.0, 1100.0, 125.0], "Wren two-seater": [230.0, 420.0, 48.0], "Cargo plane": [420.0, 700.0, 95.0], "Utility helicopter": [110.0, 200.0, 55.0]}
func _traffic(dt: float) -> void:
	var ps: Array = main.ai.players()
	next_civ -= dt
	if next_civ <= 0 and ps.size() > 0:
		next_civ = chance.randf_range(18, 40)
		if sky.size() < 5:
			var at: Vector3 = ps[chance.randi() % ps.size()].pos
			var m: String = ["Island airliner", "Wren two-seater", "Wren two-seater", "Cargo plane", "Utility helicopter"][chance.randi() % 5]
			var a := chance.randf() * TAU; var far := 5600.0 if m != "Utility helicopter" else 2800.0
			var d := Vector2.from_angle(a); var off := d.orthogonal() * chance.randf_range(-1700, 1700)
			var from := Vector2(at.x, at.z) - d * far + off
			var top := 0.0
			for i in 24: var q := from + d * far * i / 12.0; top = maxf(top, W.height(q))
			n += 1
			var y: float = top + chance.randf_range(PASS[m][0], PASS[m][1])
			sky.append({"id": "ts%d" % n, "model": m, "pos": Vector3(from.x, y, from.y), "v": Vector3(d.x, 0, d.y) * PASS[m][2], "rot": Quaternion(Vector3.UP, atan2(-d.x, -d.y)), "left": far * 2.0 / PASS[m][2]})
	for i in range(sky.size() - 1, -1, -1):
		var c: Dictionary = sky[i]
		c.pos += c.v * dt; c.left -= dt
		if c.left <= 0 or c.model == "Utility helicopter" and not ps.any(func(p): return p.pos.distance_to(c.pos) < 3400.0): sky.remove_at(i); continue
		main._put_vehicle(c.id, c.pos, c.rot, c.model, 0.0)
