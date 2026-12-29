class_name FlyHelp
extends RefCounted
## Easy flying. The pilot points with the mouse and this works the stick, flaps, gear and nose wheel to get there.
## The aircraft itself still flies by the same rules (see Flight).

## Which runway the aircraft stands on: {fac, off to the side, direction} or empty.
static func runway(p: Vector3, f2: Vector2) -> Dictionary:
	for f in W.FIELDS:
		var here := Vector2(p.x, p.z)
		var s: Dictionary = W.base_of(f)
		if s.c.distance_to(here) > 1000: continue
		var l: Vector2 = W.air_local(f, here)
		if absf(l.y + 330) > 20 or absf(l.x) > 640: continue
		var d: Vector2 = (s.c + W.in_base(f, "air", Vector2(1, 0)) - s.c - W.in_base(f, "air", Vector2.ZERO)).normalized()
		var sg := signf(d.dot(f2))
		if absf(d.dot(f2)) < 0.9: return {}
		return {"off": (l.y + 330) * sg, "dir": d * sg}
	return {}

## Gear and flaps look after themselves until the pilot touches them.
static func wheels(v: Vehicle, final: bool) -> void:
	var a := v.air
	if a.is_empty() or a.get("man", false): return
	var d := Flight.spec(v.model); var vel: Vector3 = a.v; var sp := maxf(vel.length(), 1.0); var ref := Flight.stall(d, 2) * 1.3
	var agl := v.global_position.y - W.height(Vector2(v.global_position.x, v.global_position.z))
	var landing: bool = final or a.gear and vel.y < 1.0 and agl < 250 and v.throttle < 0.6 or agl < 150 and vel.y < -0.5 and sp < ref * 1.3 and v.throttle < 0.5
	if landing: a.gear = true
	elif agl > 40 and vel.y > 1.0: a.gear = false
	a.flap = 2 if landing and sp < ref * 1.7 else (1 if agl < 60 or sp < Flight.stall(d, 0) * (1.3 if a.flap == 0 else 1.45) else 0)

## keys: {throttle, steer, brake, roll}. roll is A and D in the air: right is positive, and it goes right over for as long as it is held.
## aim is (heading, climb) in radians. Returns the controls, plus "aim" as it should now be.
static func fly(v: Vehicle, aim: Vector2, idle: float, keys: Dictionary, atc: Atc, dt: float) -> Dictionary:
	var a := v.air
	var out := {"throttle": keys.throttle, "steer": keys.steer, "up": 0.0, "brake": keys.brake, "mx": 0.0, "my": 0.0, "aim": aim}
	if a.is_empty(): return out
	var d := Flight.spec(v.model)
	var p := v.global_position
	var f2 := Vector2(-v.basis.z.x, -v.basis.z.z).normalized()
	var head := atan2(-f2.x, -f2.y)
	if v.on_ground:
		var rw := runway(p, f2)
		a.man = false
		if a.gear: a.flap = 1
		if a.get("flown", false):
			a.rolling = true; a.flown = false
		if absf(v.speed) < 1.0 or rw.is_empty(): a.rolling = false
		var go: bool = keys.throttle > 0.1
		if not rw.is_empty() and absf(keys.steer) < 0.05: out.steer = -clampf((f2.angle_to(rw.dir) - rw.off * 0.01) * 6.0, -1, 1)
		if a.get("rolling", false) and v.speed > 35 and go: a.rolling = false # touch and go
		if not rw.is_empty() and not a.get("rolling", false) and not (atc.state in ["rollout", "taxi"] and v.speed < 25): # take-off
			if go: out.thr = 1.0
			elif keys.throttle < -0.1: out.thr = 0.0; out.brake = true; if absf(v.speed) < 1.0: out.brake = false
			elif v.throttle < 0.5 or v.speed < 20: out.thr = 0.0; out.brake = true
			if v.speed > Flight.rotate_speed(d) and v.throttle > 0.6: out.my = 0.8
		else: # taxi like a car: go while W is held, stop when it is let go
			var top := 12.0 if a.get("rolling", false) else 9.0
			out.thr = 0.3 if go and v.speed < top else 0.0
			out.brake = keys.brake or v.speed > top + 1.0 or not go and v.speed > 0.3 and (keys.throttle > -0.1 or v.speed > 0.5)
		out.aim = Vector2(lerp_angle(aim.x, head, minf(1, dt * 3)) if idle > 0.6 or v.speed > 25 else aim.x, 0.15 if v.speed > 25 and not a.get("rolling", false) else lerpf(aim.y, 0.0, minf(1, dt * 3)))
		return out
	a.flown = true
	var vel: Vector3 = a.v
	var sp := maxf(vel.length(), 1.0)
	var agl := p.y - W.height(Vector2(p.x, p.z))
	var ref := Flight.stall(d, 2) * 1.3
	var final: bool = atc.veh == v and atc.state == "final"
	a.hands = 6.0 if absf(keys.throttle) > 0.1 else maxf(0.0, a.get("hands", 0.0) - dt)
	wheels(v, final)
	# on the last stretch with the mouse left alone, line up and follow the glide path
	if final and idle > 1.2 and absf(keys.steer) < 0.1:
		var l := atc.local(p)
		var al := atc.along()
		var want := al.rotated(clampf(-(l.y + 330) * atc.dir * 0.0016, -0.5, 0.5))
		var h = W.base_of(atc.fac).h + maxf(0.0, -(l.x * atc.dir + Atc.AIM)) * Atc.GLIDE
		var c := clampf((h - p.y) * 0.12 / sp, -0.09, 0.09) - Atc.GLIDE
		aim = Vector2(lerp_angle(aim.x, atan2(-want.x, -want.y), minf(1, dt * 2.5)), lerpf(aim.y, c, minf(1, dt * 2.5)))
	# power: guided flights hold the right speed when W and S are left alone, and no one stalls by accident
	var vs := Flight.stall(d, a.flap)
	if a.hands <= 0.0 and atc.veh == v and atc.state in ["inbound", "final"]:
		var goal := ref if final else ref * 1.4
		out.thr = clampf(0.4 + (goal - sp) * 0.06, 0, 1)
		if final and agl < 5: out.thr = 0.0
	elif keys.get("simple", false): # W is faster, S is slower, and it keeps the speed it had when they are let go
		if keys.throttle > 0.1: out.thr = 1.0; a.hold = sp
		elif keys.throttle < -0.1: out.thr = 0.0; a.hold = sp
		else:
			var keep := maxf(a.get("hold", ref * 1.8), vs * 1.6)
			a.even = clampf(a.get("even", v.throttle) + (keep - sp) * 0.02 * dt, 0.0, 1.0)
			out.thr = clampf(a.even + (keep - sp) * 0.06, 0.0, 1.0)
	if sp < vs * 1.2 and agl > 14: out.thr = 1.0
	# the path wanted, kept out of the ground
	var big: bool = v.spec.has("cargo")
	var steep := 0.75 if big else 1.1
	var gam := asin(clampf(vel.y / sp, -1, 1))
	# flying level the nose sits a little above the way the plane goes. While shooting or zooming, it is the nose that goes to the marker, so the guns hit there
	a.point = move_toward(a.get("point", 0.0), 1.0 if keys.get("shoot", false) and not a.gear else 0.0, dt * 3.0)
	var gt := clampf(aim.y - clampf(asin(clampf(-v.basis.z.y, -1, 1)) - gam, 0.0, 0.14) * a.point, -steep, steep)
	gt = minf(gt, remap(clampf(sp / vs, 1.08, 1.45), 1.08, 1.45, -0.12, steep))
	if a.gear: gt = maxf(gt, asin(clampf(-(1.1 + maxf(agl, 0.0) * 0.28) / sp, -1, 1))) # rounds out by itself
	else:
		var dir := Vector2(vel.x, vel.z)
		for t in [1.5, 3.0, 5.0, 8.0]:
			var q = Vector2(p.x, p.z) + dir * t
			gt = maxf(gt, minf(atan2(W.height(q) + 32.0 - p.y, maxf(dir.length() * t, 1.0)), 0.6))
	# bank towards the marker, less for a big aircraft and less near the ground
	var can: float = 0.5 * Flight.RHO * exp(-maxf(p.y, 0.0) / 9000.0) * sp * sp * d.S * (d.cla * d.amax * 0.82 + d.flaps[a.flap][0]) / (d.m * Flight.G0) # Gs the wing has to give at this speed
	var easy: bool = keys.get("simple", false)
	var top_b: float = minf(minf(0.88 if big else 1.45, acos(clampf(1.0 / maxf(can, 1.02), 0.0, 1.0))), clampf(0.04 + agl * 0.02, 0.04, 1.45))
	var ang := wrapf(aim.x - atan2(-vel.x, -vel.z), -PI, PI) # to the left is positive
	if easy: top_b = minf(top_b, lerpf(0.75, 1.45, smoothstep(0.2, 0.55, absf(ang)))) # only a far marker makes it lean right over
	var soft := lerpf(0.3, 1.0, smoothstep(0.0, 0.3, absf(ang))) # a small move of the mouse is a gentle nudge, a big one a hard turn
	var bank_t := clampf(-atan(sp * ang * soft * (0.75 if big else 1.1) / Flight.G0), -top_b, top_b) # the tilt that swings it round at the same pace whatever the speed
	a.lean = lerpf(a.get("lean", bank_t), bank_t, 1.0 - exp(-dt * (lerpf(3.0, 7.0, smoothstep(0.08, 0.4, absf(ang))) if easy else lerpf(4.5, 16.0, smoothstep(0.04, 0.16, absf(ang)))))) # a shaky hand does not rock the wings
	bank_t = a.lean
	var r := v.basis.x
	var bank := atan2(-r.y, v.basis.y.y)
	out.mx = clampf((bank_t - bank) * 1.8, -1, 1)
	var roll: float = keys.get("roll", 0.0)
	var free: bool = absf(roll) > 0.05 and agl > (220.0 if big else 30.0) # close to the ground it only leans
	if absf(roll) > 0.05: out.mx = roll if free else clampf((roll * minf(top_b, 0.9) - bank) * 1.8, -1, 1)
	if free or v.basis.y.y < 0.1: # on its side or upside down: whichever way up the wings are, keep the path going where the pilot points
		var to := Basis.from_euler(Vector3(gt, aim.x, 0)) * Vector3.FORWARD; var way := vel / sp
		var g: Vector3 = (Vector3.UP - way * way.y) + ((to - way * to.dot(way)) * sp * 1.6 / Flight.G0).limit_length(d.gmax * 0.6)
		a.ask = clampf(g.dot(v.basis.y), -Flight.push(d), d.gmax * 0.75)
	else: # so many G upwards to bend the path to where the pilot points, and more in a turn so that it keeps its height
		var lift := cos(gam) + (gt - gam) * sp * (1.0 if big else 1.8) / Flight.G0
		a.ask = clampf(lift / maxf(cos(bank), 0.13) if lift > 0.0 else lift * cos(bank), -Flight.push(d), minf(d.gmax * 0.85, maxf(can, 0.5)))
	out.my = clampf((a.ask - 1.0) / (d.gmax - 1.0), -0.8, 0.8) # what the stick is seen to do
	var swing := wrapf(aim.x - head, -PI, PI) # the tail helps with small corrections, so the nose comes round without much tilt
	out.steer = 0.0 if free else clampf(swing * 4.0, -0.5, 0.5) * (1.0 - smoothstep(0.1, 0.3, absf(swing))) * cos(bank)
	out.brake = keys.brake or keys.throttle < -0.1 and v.throttle < 0.02
	out.aim = Vector2(wrapf(aim.x, -PI, PI), aim.y)
	return out

## How each helicopter handles: tilt power, quickness to tip over, how soon that tipping starts, turning.
const ROTOR := {"Attack helicopter": [21.0, 3.6, 8.0, 0.95], "Executive helicopter": [17.0, 2.8, 5.5, 0.8], "Utility helicopter": [15.0, 2.2, 4.0, 0.68]}
const NOSE := 0.45 # furthest the nose goes up or down
const BANK := 0.8

## Watches the way ahead: how fast it must climb to clear hills and buildings, and the most speed that is safe towards a wall.
static func guard(v: Vehicle, landing: bool) -> Dictionary:
	var out := {"up": -INF, "dir": Vector3.ZERO, "most": INF}
	var go := Vector3(v.velocity.x, 0, v.velocity.z)
	if go.length() < 1.0 or v.on_ground: return out
	var p := v.global_position
	var floor_h := 2.0 if go.length() < 12.0 else (3.0 if landing else 12.0) # slow and low is fine, for landing in tight places
	out.dir = go.normalized()
	for t in [0.6, 1.5, 3.0, 5.0]:
		var q = p + go * t
		var need: float = (maxf(W.height(Vector2(q.x, q.z)), 0.0) + floor_h + v.foot - p.y) / t
		out.up = maxf(out.up, minf(need, 14.0))
		if need > 10.0: out.most = minf(out.most, go.length() * 10.0 / need)
	var sp := v.get_world_3d().direct_space_state
	for o in [Vector3(0, -1.0, 0), Vector3(0, 1.5, 0), v.basis.x * 4.0, v.basis.x * -4.0]:
		var r := PhysicsRayQueryParameters3D.create(p + o, p + o + out.dir * (go.length() * 2.8 + 9.0), 1); r.exclude = [v.get_rid()]
		var hit := sp.intersect_ray(r)
		if hit.is_empty() or hit.normal.y > 0.8: continue
		out.most = minf(out.most, maxf(0.0, p.distance_to(hit.position) - v.spec.size.z * 0.5 - 2.0) / 1.5)
		if not landing: out.up = maxf(out.up, 12.0)
	return out
