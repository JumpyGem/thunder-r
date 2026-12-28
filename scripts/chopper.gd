class_name Chopper
extends RefCounted
## Realistic helicopter flying. The mouse moves a marker and the nose chases it; W S pitch, A D roll, arrows for the tail.
## Nothing limits the angles, so it can loop, roll and fly upside down. The rotor only pushes along the helicopter's own "up",
## which is what makes it move, climb, sink and fall.

## quickest pitching, rolling and turning (radians a second), how briskly it answers, strongest rotor push (in weights)
const S := {"Attack helicopter": [2.0, 3.3, 1.5, 6.0, 2.0], "Executive helicopter": [1.65, 2.5, 1.3, 4.8, 1.8], "Utility helicopter": [1.4, 2.0, 1.15, 4.0, 1.7]}
const G0 := 9.8

static func spec(model: String) -> Array: return S.get(model, S["Utility helicopter"])
## The power that just holds it up.
static func even(model: String) -> float: return 1.0 / float(spec(model)[4])
## Which way the nose points on the map. Reading it off the angles goes wrong when facing exactly backwards.
static func heading(b: Basis) -> float: return atan2(b.z.x, b.z.z)
static func drag(sp: float, top: float) -> float: var x := sp / top; return G0 * 0.4 * (0.3 * x + 0.7 * x * x * x)

## Mouse movement turns the marker. Back is down, forward is up, and it can go right over the top.
static func aim(q: Quaternion, d: Vector2) -> Quaternion:
	var b := Basis(q)
	var flat := absf(b.z.y) < 0.8
	var axis := (Vector3.UP * signf(b.y.y + 0.001)) if flat else b.y
	return (Quaternion(axis, -d.x) * q * Quaternion(Vector3.RIGHT, -d.y)).normalized()

## Brings the marker's horizon level again. Upside down it waits until the mouse has been still for a moment.
static func level(q: Quaternion, still: float, dt: float) -> Quaternion:
	var b := Basis(q)
	var flat := 1.0 - absf(b.z.y)
	if flat < 0.06 or (b.y.y < 0.1 and still < 0.7): return q
	var over := atan2(b.x.y, b.y.y) # how far it is rolled
	return (q * Quaternion(Vector3.BACK, clampf(-over, -1.0, 1.0) * minf(1.0, dt * 3.0 * smoothstep(0.06, 0.4, flat)))).normalized()

## i: aim (where the nose should go), keys (x roll right, y nose up), tail (left +), up (power), hover, sight (hold the attitude)
static func fly(v: Vehicle, i: Dictionary, dt: float) -> void:
	var s := spec(v.model); var ev := even(v.model); var top: float = v.spec.top
	v.spin = 0.0
	var gy := v.ground(v.global_position) - v.foot
	var high := v.global_position.y - gy
	v.on_ground = high < 0.15 and v.velocity.y < 1.0
	var b := v.basis.orthonormalized()
	# power: stays where it is put, with a soft notch at the hover
	var up: float = i.up
	if i.hover: v.throttle = move_toward(v.throttle, ev, dt * 0.6)
	elif up != 0.0: v.throttle = clampf(v.throttle + up * dt * 0.38, 0.0, 1.0)
	elif not v.on_ground and absf(v.throttle - ev) < 0.06: v.throttle = move_toward(v.throttle, ev, dt * 0.1)
	var vel := v.velocity
	var fwd := -b.z
	var ahead := vel.dot(fwd)
	var fast := smoothstep(8.0, 30.0, ahead)
	# where the body should point
	var want := Basis(i.aim)
	if i.hover:
		var y := atan2(-i.aim_f.x, -i.aim_f.z)
		var h := Basis(Vector3.UP, y); var go := h.inverse() * vel
		want = h * Basis.from_euler(Vector3(clampf(-go.z * 0.045, -0.36, 0.36), 0, clampf(go.x * 0.05, -0.36, 0.36)))
	else:
		var off := b.inverse() * -want.z
		var turn := atan2(off.x, maxf(-off.z, 0.0) + 0.001)
		want = want * Basis(Vector3.BACK, -clampf(turn * 2.4, -1.05, 1.05) * fast) # leans into the turn
	# the nose takes the straight way to the marker and the roll is sorted out separately, so it can never hang undecided
	var to := (b.inverse() * -want.z).normalized(); var ang := Vector3.FORWARD.angle_to(to)
	var ax := Vector3(to.y, -to.x, 0.0)
	ax = ax.normalized() if ax.length() > 0.001 else Vector3.RIGHT
	var lu := b.inverse() * (Quaternion(-want.z, -b.z) * want.y if ang < 3.1 else want.y)
	var err := ax * ang + Vector3(0, 0, atan2(-lu.x, lu.y))
	var most := Vector3(s[0], s[2] * lerpf(1.0, 0.45, fast), s[1])
	var rate := (err * 3.2).clamp(-most, most)
	if i.sight: rate = Vector3.ZERO
	var keys: Vector2 = i.keys
	if keys.y != 0.0: rate.x = keys.y * s[0]
	if keys.x != 0.0: rate.z = -keys.x * s[1]
	if i.tail != 0.0: rate.y = i.tail * s[2] * lerpf(1.0, 0.4, fast)
	elif keys.x != 0.0 or keys.y != 0.0: rate.y *= 0.3
	var w: Vector3 = v.tipping
	if v.on_ground:
		b = Basis(b.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, heading(b)), minf(1.0, dt * 6.0))); w = Vector3.ZERO
	else:
		var grip := clampf(high / 2.0, 0.2, 1.0) if vel.length() < 6.0 else 1.0 # careful right after lifting off
		w = w.lerp(rate * grip, 1.0 - exp(-dt * s[3]))
		b = (b * Basis(Quaternion.from_euler(w * dt))).orthonormalized()
	v.tipping = w
	v.stick = Vector2(clampf(-w.z / s[1], -1, 1), clampf(w.x / s[0], -1, 1))
	v.steer = move_toward(v.steer, clampf(w.y, -1, 1), dt * 4.0)
	# the rotor
	var u := b.y; fwd = -b.z
	var push := G0 * v.throttle / ev
	var upright := smoothstep(0.35, 0.75, u.y)
	var flatv := Vector3(vel.x, 0, vel.z)
	var climb := 0.0
	if i.hover: climb = maxf(up * 9.0, -1.2 - high * 0.45) # settles gently
	else:
		var trim := -atan(drag(maxf(flatv.dot(fwd), 0.0), top) / G0) # the nose angle that neither climbs nor sinks at this speed
		climb = clampf((asin(clampf(fwd.y, -1, 1)) - trim) * (maxf(ahead, 0.0) * 0.75 + 5.0), -18.0, 15.0) + (v.throttle - ev) / ev * 14.0
	var hold := clampf((climb - vel.y) * 1.3 + G0 * (1.0 / maxf(u.y, 0.5) - 1.0) * (1.0 if v.throttle > ev * 0.75 else 0.0), -7.0 if i.hover or v.throttle < ev - 0.03 else -2.5, 8.0) * upright
	if v.on_ground and v.throttle < ev - 0.02 and climb <= 0.0: hold = 0.0
	push = clampf(push + hold, 0.0, G0 * float(s[4]))
	var a := u * push + Vector3.DOWN * G0
	var sp := vel.length()
	a -= fwd * signf(ahead) * drag(absf(ahead), top)
	a -= u * vel.dot(u) * 0.04
	var side := vel - fwd * ahead - u * vel.dot(u)
	a -= side * (0.12 + 0.5 * fast)
	if not i.hover and ahead > 10.0 and not v.on_ground: # at speed it goes where the nose goes, like a real one leaning on the air
		var bend := vel.slerp(fwd * sp, 1.0 - exp(-dt * 0.35 * fast)); bend.y = lerpf(vel.y, bend.y, 0.5); vel = bend
	vel += a * dt
	if i.hover and flatv.length() < 1.5: vel.x *= exp(-dt * 1.5); vel.z *= exp(-dt * 1.5)
	if v.on_ground:
		vel.x = move_toward(vel.x, 0.0, dt * 12.0); vel.z = move_toward(vel.z, 0.0, dt * 12.0)
		if vel.y <= 0.0:
			var hit := -vel.y - G0 * dt
			if hit > 11.0: v.crash = Falls.SMASH * 2
			elif hit > 4.0: v.crash = maxf(v.crash, (hit - 3.5) * 60.0)
			vel.y = maxf(0.0, (gy - v.global_position.y) * 8.0)
	if high < 1.0 and u.y < 0.6 and v.velocity.length() > 2.0: v.crash = Falls.SMASH * 2 # the blades hit the ground
	v.basis = b
	v.velocity = vel; v.vy = vel.y; v.speed = vel.dot(-b.z)
	v.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	v.move_and_slide()
	for k in v.get_slide_collision_count():
		var n := v.get_slide_collision(k).get_normal(); var into := -vel.dot(n)
		if into > 15.0: v.crash = Falls.SMASH * 2
		elif into > 5.0 and not v.on_ground: v.crash = maxf(v.crash, into * 24.0)
	if v.global_position.y < gy: v.global_position.y = gy
