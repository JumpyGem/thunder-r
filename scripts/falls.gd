class_name Falls
extends RefCounted
## Anything in the air with nobody at the controls. It falls, spins and breaks. Host only; everyone else sees it through the snapshots.

const SMASH := 4000.0   # damage from hitting the ground hard: nothing survives it
var main: Node
var loose := {}         # vehicle id -> {v, t, spin, roll, wreck}

static func height(v: Dictionary) -> float: return v.pos.y - maxf(W.height(Vector2(v.pos.x, v.pos.z)), -0.5)
static func aircraft(v: Dictionary) -> bool: return D.VEHICLES[v.model].kind in ["heli", "jet"]
static func flying(v: Dictionary) -> bool: return aircraft(v) and height(v) > 6.0

## The person at the controls has gone.
func left(vid: String, vel := Vector3.INF) -> void:
	var v: Dictionary = G.s.vehicles.get(vid, {})
	if v.is_empty() or loose.has(vid) or not main.vehicles.has(vid): return
	var n: Vehicle = main.vehicles[vid]
	if v.pos.y - _floor(n, v.pos, v.yaw) < 1.2: return
	if vel == Vector3.INF: vel = n.velocity if n.driven else n.tv
	loose[vid] = {"v": vel, "t": 0.0, "spin": n.spin, "roll": 0.0, "wreck": v.hp <= 0, "side": 1.0 if hash(vid) % 2 == 0 else -1.0}

func _floor(n: Vehicle, p: Vector3, yw: float) -> float:
	return maxf(n.stance(p, yw)[0], -0.8 - n.foot)

func tick(dt: float) -> void:
	for vid in loose.keys():
		var v: Dictionary = G.s.vehicles.get(vid, {})
		if v.is_empty() or not main.vehicles.has(vid): loose.erase(vid); continue
		var n: Vehicle = main.vehicles[vid]
		var o: Dictionary = loose[vid]
		o.t += dt
		var rot := _fall(o, n, v, dt)
		var from: Vector3 = v.pos
		var to: Vector3 = from + o.v * dt
		var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to + o.v.normalized() * 1.5, 1))
		var gy := _floor(n, to, v.yaw)
		var sp: float = o.v.length()
		if hit.is_empty() and to.y > gy:
			v.pos = to
			main._put_vehicle(vid, to, rot, "", 0.0)
			continue
		loose.erase(vid)
		v.pos = Vector3(to.x, maxf(gy, hit.position.y if hit else gy) if to.y > gy + 1.0 and hit and hit.normal.y > 0.5 else gy, to.z)
		main._put_vehicle(vid, v.pos, Quaternion(Vector3.UP, v.yaw), "", 0.0, false)
		G.send_fx("settle", {"veh": vid, "pos": v.pos, "yaw": v.yaw})
		if o.wreck: main.explode(v.pos + Vector3(0, 1, 0), 6.0, "")
		elif aircraft(v): main.host_hit("", "", vid, SMASH * 2 if sp > 8.0 else maxf(0.0, sp - 3.0) * 45.0)
		else: main.host_hit("", "", vid, maxf(0.0, -o.v.y - 6.0) * 32.0)
		G.dirty = true

## Moves the speed on and returns the attitude.
func _fall(o: Dictionary, n: Vehicle, v: Dictionary, dt: float) -> Quaternion:
	var bad: bool = o.wreck or v.has("fail")
	match n.kind:
		"heli": # the rotor still turns, so it sinks slowly at first, then the body winds up into a spin
			var g: float = 9.8 * (1.0 if o.wreck else clampf(0.25 + o.t * (0.3 if bad else 0.16), 0.0, 0.9))
			o.v.y = maxf(o.v.y - g * dt, -48.0 if o.wreck else -30.0)
			var hz := Vector3(o.v.x, 0, o.v.z) * exp(-dt * 0.22)
			o.v = Vector3(hz.x, o.v.y, hz.z)
			o.spin = move_toward(o.spin, 6.0 * o.side, dt * (3.5 if bad else 1.4))
			v.yaw = wrapf(v.yaw + o.spin * dt, -PI, PI)
			var w := clampf(o.t / 4.0, 0.0, 1.0)
			return Basis.from_euler(Vector3(-0.38 * w + sin(o.t * 2.1) * 0.16 * w, v.yaw, sin(o.t * 1.7) * 0.42 * w)).get_rotation_quaternion()
		"jet": # glides on for a few seconds, then a wing drops and the nose follows
			var lift := 0.0 if o.wreck else clampf(1.0 - o.t / (3.0 if bad else 6.0), 0.0, 1.0)
			o.v.y -= 9.8 * (1.0 - lift * 0.95) * dt
			o.v *= exp(-dt * 0.03)
			if o.v.length() > 190.0: o.v = o.v.normalized() * 190.0
			o.roll += o.side * dt * (0.15 + (1.0 - lift) * 1.6)
			var f: Vector3 = o.v.normalized() if o.v.length() > 4.0 else Vector3(-sin(v.yaw), -0.6, -cos(v.yaw)).normalized()
			if Vector2(f.x, f.z).length() > 0.03: v.yaw = atan2(-f.x, -f.z)
			return Basis.from_euler(Vector3(asin(clampf(f.y, -1, 1)), v.yaw, o.roll)).get_rotation_quaternion()
	o.v.y = maxf(o.v.y - 9.8 * dt, -50.0)
	return Basis.from_euler(Vector3(clampf(-o.t * 0.25, -0.5, 0.0), v.yaw, 0)).get_rotation_quaternion()

## Damage to an aircraft that is still in the air breaks something instead of deleting it. True when that has dealt with the hit.
func hurt(v: Dictionary, dmg: float) -> bool:
	if dmg >= SMASH or not flying(v): return false
	var full: float = D.VEHICLES[v.model].hp
	if v.hp <= 0 and v.has("doom") and Time.get_ticks_msec() - v.doom > 3500: return false # hit again on the way down: it comes apart
	if v.hp <= 0:
		v.hp = 1.0
		if not v.has("doom"): v.doom = Time.get_ticks_msec(); G.send_fx("boom", {"pos": v.pos + Vector3(0, 1, 0), "r": 3.5})
	if v.hp < full * 0.35 and not v.has("fail"):
		v.fail = "tail" if D.VEHICLES[v.model].kind == "heli" and hash([v.id, int(v.hp)]) % 3 != 0 or v.has("doom") and D.VEHICLES[v.model].kind == "heli" else "engine"
		for id in main.seats: if main.seats[id][0] == v.id: G.tell(id, "Tail rotor gone! Hold Space to slow the fall, or hold E to jump." if v.fail == "tail" else ("Engine out! Glide down and land, or hold E to jump."))
	G.dirty = true
	return true

func mended() -> void:
	for v in G.s.vehicles.values(): if v.has("fail") and v.hp > D.VEHICLES[v.model].hp * 0.6: v.erase("fail"); v.erase("doom")

## Aircraft left hanging in the sky by an older version go back where they are parked.
func tidy() -> void:
	for v in G.s.vehicles.values():
		v.erase("doom")
		if v.hp <= 0: v.hp = float(D.VEHICLES[v.model].hp); v.erase("fail"); v.pos = v.home; v.yaw = v.hyaw
		elif height(v) > 5.0: v.erase("fail"); v.pos = v.home; v.yaw = v.hyaw
