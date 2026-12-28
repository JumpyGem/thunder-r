class_name Arsenal
extends RefCounted
## The weapons on the machine the player is driving: which one is picked, what is left, where it points and what it has locked on to.

const RATE := {"Cannon": 0.07, "Nose gun": 0.08, "Machine gun": 0.1, "Rockets": 0.22, "Bombs": 0.45, "Missiles": 1.6, "Shells": 3.2}
const REACH := 3500.0    # how far a missile can see
var p: Player
var veh: Vehicle
var load := {}
var sel := 0
var cool := {}
var tgt := ""           # what the missile, or the gun sight, is on
var lock := 0.0          # 1 is locked
var spent := {}
var flush := 0.0
var side := 1.0
var aim := Vector3.ZERO  # tanks: the point under the sight
var beep := 0.0

static func has(model: String) -> bool: return D.ARMS.has(model)
static func full(model: String) -> Dictionary:
	var o := {}
	for a in D.ARMS.get(model, []): o[a[0]] = a[1]
	return o

func enter(v: Vehicle) -> void:
	veh = v; tgt = ""; lock = 0.0; spent = {}; sel = 0
	load = G.ammo(G.s.vehicles.get(v.vid, {"model": v.model})).duplicate()

func guns() -> Array:
	if not is_instance_valid(veh): return []
	var l: Array = D.ARMS.get(veh.model, []).map(func(a): return a[0]).filter(func(n): return n != "Flares")
	var g: Array = Duo.GUNNER.get(veh.model, [])
	if p.seat == 1: return l.filter(func(n): return n in g)
	return l.filter(func(n): return not n in g) if g.size() > 0 and p.main.duo.gunner(veh.vid) != "" else l
func speed() -> Vector3: return veh.velocity if p.seat == 0 else veh.tv
func now() -> String: var l := guns(); return l[mini(sel, l.size() - 1)] if l.size() > 0 else ""
func low() -> bool: return full(veh.model).keys().any(func(k): return load.get(k, 0) < full(veh.model)[k])
func refill() -> void: load = full(veh.model); spent = {}

func pick(i: int) -> void:
	if i < guns().size(): sel = i; lock = 0.0; p._play("click"); p.main.hud.note("%s: %d left" % [now(), load.get(now(), 0)])

func _use(k: String, n := 1) -> void:
	load[k] = maxi(0, load[k] - n)
	if not k in ["Missiles", "Flares"]: spent[k] = spent.get(k, 0) + n # the host counts those itself

## Can this be shot at? Aircraft in the air for everyone, and ground vehicles too when a helicopter is looking for them.
func _fair(vid: String, ground: bool) -> bool:
	if p.main.fun.duel(): return p.main.vehicles.has(vid) and p.main.fun.foe(vid)
	var v: Dictionary = G.s.vehicles.get(vid, {})
	if v.is_empty() or v.hp <= 0 or v.has("fail") or vid == veh.vid or not p.main.vehicles.has(vid) or G.allied(v.fac, p.q().fac): return false
	return ground or Falls.aircraft(v) and p.main.vehicles[vid].global_position.y - W.height(Vector2(p.main.vehicles[vid].global_position.x, p.main.vehicles[vid].global_position.z)) > 8.0

func nose() -> Vector3: return -veh.global_basis.z if veh.kind == "jet" else -p.cam.global_basis.z

func _seek(dt: float) -> void:
	var mis := now() == "Missiles"
	var ground: bool = veh.kind == "heli" or veh.spec.has("ground")
	var f := nose(); var from := veh.global_position
	var keep := tgt != "" and _fair(tgt, ground)
	if keep: var d: Vector3 = p.main.vehicles[tgt].global_position - from; keep = d.length() < REACH and d.normalized().dot(f) > 0.88
	if not keep:
		tgt = ""; lock = 0.0; var best := 0.0
		for vid in p.main.vehicles:
			var d: Vector3 = p.main.vehicles[vid].global_position - from; var L := d.length()
			if L > REACH or L < 20.0: continue
			var c := d.normalized().dot(f)
			if c < 0.93 or c - L / 40000.0 < best or not _fair(vid, ground): continue
			best = c - L / 40000.0; tgt = vid
	if tgt == "" or not mis: lock = 0.0; return
	var was := lock
	lock = minf(1.0, lock + dt / (2.6 if p.main.vehicles[tgt].spec.has("stealth") else 1.1))
	beep -= dt
	if beep <= 0: beep = lerpf(0.4, 0.12, lock); p._play("click", -14)
	if lock >= 1.0 and was < 1.0: p.main.hud.note("Locked on. Click to fire.")

## Where to shoot so that the bullets and the target meet.
func lead() -> Vector3:
	if tgt == "" or not p.main.vehicles.has(tgt): return Vector3.INF
	var n: Vehicle = p.main.vehicles[tgt]
	var t := veh.global_position.distance_to(n.global_position) / 900.0
	return n.global_position + Vector3(0, 1, 0) + (n.tv - speed()) * t

func tick(dt: float, typing: bool) -> void:
	if not has(veh.model): return
	for k in cool: cool[k] = maxf(0.0, cool[k] - dt)
	if veh.kind in ["jet", "heli"]: _seek(dt)
	if veh.kind == "tank" and guns().size() > 0: _lay()
	var hv: Dictionary = G.s.vehicles.get(veh.vid, {}).get("ammo", {}); var mine := guns()
	for k in hv: if not k in mine and k != "Flares" or hv[k] > load.get(k, 0) + 40 or p.seat == 1 and k == "Flares": load[k] = hv[k] # the other half of the crew uses these
	flush -= dt
	if flush <= 0 and not spent.is_empty(): flush = 0.6; G.act("spent", {"veh": veh.vid, "n": spent}); spent = {}
	if typing: return
	if Input.is_action_just_pressed("flare") and p.seat == 0 and load.has("Flares") and cool.get("Flares", 0.0) <= 0:
		if load.Flares <= 0: p.main.hud.note("No flares left. Rearm back at base.")
		else: _use("Flares"); cool.Flares = 0.8; G.act("flares", {"veh": veh.vid})
	var w := now()
	if w == "" or not Input.is_action_pressed("fire") or cool.get(w, 0.0) > 0: return
	if load.get(w, 0) <= 0:
		if Input.is_action_just_pressed("fire"): p._play("click"); p.main.hud.note("Out of %s. Land and rearm at base." % w.to_lower() if veh.kind != "tank" else "Out of %s. Rearm where the tank is parked." % w.to_lower())
		return
	if w == "Missiles":
		if not Input.is_action_just_pressed("fire"): return
		if lock < 1.0: p.main.hud.note("Point at an enemy until it says LOCKED." if tgt == "" else "Keep it in the box a moment longer."); cool[w] = 0.3; return
		_use(w); cool[w] = RATE[w]; G.act("homing", {"veh": veh.vid, "tgt": tgt, "vel": veh.velocity, "pos": veh.global_position}); p.kick += 1.5; return
	_use(w); cool[w] = RATE[w]
	fire(w)

## Helicopter guns hit what is under the sight, however close it is.
func _under_sight() -> Vector3:
	var c = p.cam
	var d = -c.global_basis.z; var from = c.global_position
	var pr := PhysicsRayQueryParameters3D.create(from + d * (from.distance_to(veh.global_position) + 5.0 if p.third else 3.0), from + d * 1500.0, 1 | 4 | 8); pr.collide_with_areas = true; pr.exclude = [veh.get_rid()]
	var h := veh.get_world_3d().direct_space_state.intersect_ray(pr)
	return h.position if h else from + d * 1500.0

## Where a bomb would land if it were let go now.
func bomb_at() -> Vector3:
	var q := veh.global_position; var v := veh.velocity
	for i in 260:
		v.y -= 9.8 * 0.06; q += v * 0.06
		if q.y <= W.height(Vector2(q.x, q.z)): return q
	return Vector3.INF

func fire(w: String) -> void:
	var m: Node = p.main
	var d := nose()
	match w:
		"Shells":
			var b: Node3D = veh.parts.barrel
			var a: Vector3 = b.global_transform * Vector3(0, 0, -5.1 * Milsmith.S[veh.model].k)
			d = -b.global_basis.z
			m.bullet(a, d * 420, 0, true, 7.0); m.send_shot(a, a + d * 220, "boom"); m._flash(a, 2.2); p.kick = 4
			if not b.has_meta("rest"): b.set_meta("rest", b.position.z)
			b.position.z = b.get_meta("rest") + 0.45 # kicks back
		"Machine gun":
			var a: Vector3 = veh.parts.turret.global_transform * (Vector3(0.9, 1.2, -1.1) * Milsmith.S[veh.model].k)
			d = (aim - a).normalized().rotated(Vector3.UP, randfn(0, 0.004)) if aim != Vector3.ZERO else d
			m.bullet(a, d * 850, 40, true); m.send_shot(a, a + d * 250, "rifle"); m._flash(a, 0.5)
		"Bombs":
			G.act("bomb", {"pos": veh.global_position - veh.global_basis.y * 1.6, "vel": speed()}); p._play("click")
		"Rockets":
			side = -side
			var a: Vector3 = veh.global_transform * Vector3(side * 1.9, 1.2, -1.4)
			var to := _under_sight() if veh.kind == "heli" else a + d * 900.0 - Vector3.UP * 4.0
			d = (to - a).normalized().rotated(Vector3.UP, randfn(0, 0.006))
			m.bullet(a, d * 330 + speed(), 0, true, 5.0, 0.15); m.send_shot(a, a + d * 230, "pistol"); G.act("rocket", {"pos": a, "vel": d * 330 + speed()})
		_:
			var a: Vector3 = veh.global_transform * Vector3(-0.62 if veh.kind == "jet" else 0.0, 2.1 if veh.kind == "jet" else 0.55, -veh.spec.size.z * (0.24 if veh.kind == "jet" else 0.42))
			if veh.spec.has("ground"): a = veh.global_transform * Vector3(0, 1.42, -7.3)
			if veh.kind == "heli": d = (_under_sight() - a).normalized()
			var l := lead()
			if l != Vector3.INF: # a little help near the target
				var e := (l - a).normalized()
				if e.angle_to(d) < (0.075 if veh.kind == "jet" else 0.05): d = e
			d = d.rotated(Vector3.UP, randfn(0, 0.003)).rotated(veh.global_basis.x, randfn(0, 0.003))
			m.bullet(a, d * 900 + speed(), 110 if veh.spec.has("ground") else 55, true, 0.0, 1.0, tgt)
			if load[w] % 2 == 0: m.send_shot(a, a + d * 250, "rifle"); m._flash(a, 0.5)

## Points the turret and the barrel at whatever is under the sight.
func _lay() -> void:
	var c = p.cam
	var from = c.global_position; var d = -c.global_basis.z
	var pr := PhysicsRayQueryParameters3D.create(from + d * (from.distance_to(veh.global_position) + 5.0 if p.third else 1.0), from + d * 1500.0, 1 | 4 | 8); pr.collide_with_areas = true; pr.exclude = [veh.get_rid()]
	var h := veh.get_world_3d().direct_space_state.intersect_ray(pr)
	aim = h.position if h else from + d * 1500.0
	var tr: Node3D = veh.parts.turret
	var l: Vector3 = veh.global_basis.inverse() * (aim - tr.global_position)
	veh.turret_yaw = atan2(-l.x, -l.z)
	var L := Vector2(l.x, l.z).length()
	veh.gun_up = clampf(atan2(l.y - 0.4, L) + (4.9 * L / 176400.0 if L < 1400.0 else 0.0), -0.16, 0.42)
	var b: Node3D = veh.parts.barrel
	if b.has_meta("rest"): b.position.z = lerpf(b.position.z, b.get_meta("rest"), 0.12)

## Where the barrel is really looking, for the ring on the sight.
func bore() -> Vector3:
	var b: Node3D = veh.parts.barrel
	return b.global_position - b.global_basis.z * maxf(30.0, b.global_position.distance_to(aim))
