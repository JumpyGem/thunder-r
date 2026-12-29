class_name Flight
extends RefCounted
## How aeroplanes fly. Lift, drag, thrust and weight act on the aircraft; the stick asks the flight computer for a turn,
## and what the wing can really give depends on speed, size and weight.

const RHO := 1.225
const G0 := 9.81
## m kg, S wing area m2, T thrust N, spool seconds to full power, cla lift per radian, amax stall angle, cd0 drag, k drag from lift,
## roll and pitch in rad/s, lag how slowly it answers, gmax, flaps [lift, drag] for each setting, brake m/s2, base wheelbase m, sink gentlest hard landing m/s
const T := {
	"Fighter jet": {"m": 12000.0, "S": 28.0, "T": 132000.0, "spool": 1.4, "cla": 7.4, "amax": 0.36, "cd0": 0.115, "k": 0.045, "roll": 4.4, "pitch": 1.7, "yaw": 0.45, "lag": 0.1, "gmax": 9.0, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Viper light fighter": {"m": 8600.0, "S": 24.5, "T": 100000.0, "spool": 1.2, "cla": 7.6, "amax": 0.39, "cd0": 0.1207, "k": 0.042, "roll": 5.2, "pitch": 2.05, "yaw": 0.45, "lag": 0.08, "gmax": 9.5, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Viper twin-seat": {"m": 9100.0, "S": 24.5, "T": 100000.0, "spool": 1.2, "cla": 7.6, "amax": 0.39, "cd0": 0.1207, "k": 0.042, "roll": 4.8, "pitch": 1.95, "yaw": 0.45, "lag": 0.09, "gmax": 9.0, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Arrow interceptor": {"m": 15000.0, "S": 36.0, "T": 215000.0, "spool": 1.8, "cla": 6.4, "amax": 0.34, "cd0": 0.101, "k": 0.06, "roll": 3.5, "pitch": 1.3, "yaw": 0.45, "lag": 0.13, "gmax": 7.0, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Titan heavy fighter": {"m": 17500.0, "S": 46.0, "T": 215000.0, "spool": 1.7, "cla": 7.2, "amax": 0.36, "cd0": 0.1087, "k": 0.045, "roll": 3.3, "pitch": 1.5, "yaw": 0.45, "lag": 0.13, "gmax": 8.5, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Shade stealth jet": {"m": 13500.0, "S": 36.0, "T": 160000.0, "spool": 1.5, "cla": 7.3, "amax": 0.37, "cd0": 0.116, "k": 0.045, "roll": 4.2, "pitch": 1.75, "yaw": 0.45, "lag": 0.1, "gmax": 9.0, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Boar ground attacker": {"m": 13000.0, "S": 48.0, "T": 92000.0, "spool": 2.2, "cla": 6.4, "amax": 0.36, "cd0": 0.105, "k": 0.05, "roll": 2.6, "pitch": 1.45, "yaw": 0.45, "lag": 0.13, "gmax": 6.5, "flaps": [[0.0, 0.0], [0.4, 0.02], [0.55, 0.07]], "tail": 0.2, "brake": 6.5, "base": 5.6, "sink": 5.0},
	"Cargo plane": {"m": 60000.0, "S": 165.0, "T": 245000.0, "spool": 4.0, "cla": 5.2, "amax": 0.27, "cd0": 0.075, "k": 0.05, "roll": 0.85, "pitch": 0.42, "yaw": 0.2, "lag": 0.5, "gmax": 2.6, "flaps": [[0.0, 0.0], [0.75, 0.025], [1.05, 0.08]], "tail": 0.15, "brake": 4.5, "base": 6.5, "sink": 3.6},
}

static func spec(model: String) -> Dictionary: return T.get(model, T["Fighter jet"])

## Speed at which the wing can only just carry the weight, for a flap setting.
static func stall(d: Dictionary, flap: int) -> float:
	return sqrt(d.m * G0 / (0.5 * RHO * d.S * (d.cla * d.amax + d.flaps[flap][0])))

## Speed to lift the nose for take-off: a safe margin above the stall.
static func rotate_speed(d: Dictionary) -> float: return stall(d, 1) * 1.12

## The most G the nose can be pushed down with.
static func push(d: Dictionary) -> float: return d.gmax * 0.5

## Wind in m/s, the same for everyone because it comes from the day, hour and weather.
static func wind(day: int, hour: float, weather: int) -> Vector3:
	var r := RandomNumberGenerator.new(); r.seed = day * 31 + int(hour / 6.0)
	var a := r.randf() * TAU
	var v: float = [1.5, 3.0, 5.5, 8.5, 2.0][clampi(weather, 0, 4)] * r.randf_range(0.7, 1.0)
	return Vector3(sin(a), 0, cos(a)) * v

## One step of flight. st is the aircraft's own state: {v, w, thr, flap, gear, n, aoa, stalled}. b is its attitude. Returns the new attitude.
## stick: x right roll, y nose up; rud: right is positive.
static func step(d: Dictionary, st: Dictionary, b: Basis, stick: Vector2, rud: float, airbrake: bool, wnd: Vector3, alt: float, dt: float) -> Basis:
	var air: Vector3 = st.v - wnd
	var sp := maxf(air.length(), 0.1)
	var f := -b.z; var r := b.x; var u := b.y
	var rho := RHO * exp(-maxf(alt, 0.0) / 9000.0)
	var q := 0.5 * rho * sp * sp
	var qs: float = q * d.S
	var fwd := air.dot(f)
	var aoa := atan2(-air.dot(u), maxf(fwd, 0.1)) if sp > 3.0 else 0.0
	var slip := atan2(air.dot(r), maxf(fwd, 0.1)) if sp > 3.0 else 0.0
	var fl: Array = d.flaps[st.flap]
	var vs := stall(d, st.flap)
	var auth := clampf(sp / (vs * 1.25), 0.0, 1.0) # controls go soft when slow
	auth *= auth
	# lift
	st.stalled = absf(aoa) > d.amax and sp > 15.0
	var cl: float = d.cla * clampf(aoa, -d.amax, d.amax) + fl[0]
	if absf(aoa) > d.amax: cl *= maxf(0.35, 1.0 - (absf(aoa) - d.amax) * 3.0)
	var cd: float = d.cd0 + d.k * cl * cl + fl[1] + (0.022 if st.gear else 0.0) + (0.09 if airbrake else 0.0) + (absf(sin(aoa)) * 0.6 if st.stalled else 0.0)
	var dir := air / sp
	var ld := (u - dir * u.dot(dir)).normalized()
	var acc: Vector3 = ld * (qs * cl / d.m) - dir * (qs * cd / d.m) - r * (qs * 0.9 * slip / d.m)
	acc += f * (d.T * st.thr * (1.0 - 0.25 * clampf(sp / 260.0, 0, 1)) * rho / RHO / d.m)
	acc.y -= G0
	st.v += acc * dt
	st.n = qs * cl / (d.m * G0)
	st.aoa = aoa
	# what the flight computer asks of the wing: enough lift to hold the path, plus whatever the pilot pulls
	var hold := clampf(u.y, -1.0, 1.0)
	var gyro: int = st.get("gyro", 3) # 2 levels itself when you let go, 3 only steadies, 4 does nothing at all
	var level := sqrt(maxf(0.0, 1.0 - f.y * f.y))
	var bank_help := clampf(1.0 / maxf(hold, 0.45), 1.0, 1.7) if hold > 0.2 else 1.0
	var want: float = level * (hold if hold <= 0.2 else clampf(level / maxf(hold, 0.6), 0.0, 1.7))
	if gyro == 4: want = 1.0 # the tail is trimmed for level flight and knows nothing about which way is up
	elif gyro == 2 and stick.length() < 0.08 and u.y > 0.3 and not st.stalled: want -= clampf(f.y * 2.5, -1.0, 1.0)
	want += stick.y * (d.gmax - 1.0 if stick.y > 0 else maxf(2.2, push(d) * 1.3))
	want = clampf(want, -maxf(1.8, push(d)), d.gmax)
	if st.has("ask"): want = clampf(st.ask, -push(d), d.gmax); st.erase("ask") # easy flying says exactly how many G it wants
	var need: float = clampf((want * d.m * G0 / maxf(qs, 1.0) - fl[0]) / d.cla, -d.amax * 0.6, d.amax * ((1.12 if stick.y > 0.85 else 0.96) if gyro < 4 else 1.3))
	var path: float = (st.v - st.get("v0", st.v)).dot(u) / maxf(dt * sp, 0.001) # how fast the path itself is bending
	st.v0 = st.v
	var pr := clampf((need - aoa) * 3.2 + clampf(path, -0.6, 0.6), -d.pitch, d.pitch) * auth
	pr -= clampf(aoa, -0.6, 0.6) * (1.0 - auth) * 0.8 # too slow to steer: the nose drops towards the way it is falling
	var rr: float = stick.x * d.roll * auth
	if gyro == 2 and stick.length() < 0.08: rr = clampf(atan2(r.y, u.y) * 1.3, -1.1, 1.1) * auth # rolls back to level from anywhere
	elif gyro < 4 and absf(stick.x) < 0.04 and u.y > 0 and absf(r.y) < 0.1: rr = r.y * 1.2 # settles level from a slight tilt
	if st.stalled: rr += sin(Time.get_ticks_msec() * 0.004) * 0.35 * d.roll * 0.4
	var yr: float = rud * d.yaw * auth + slip * 1.6
	var lag: float = 1.0 - exp(-dt / d.lag)
	st.w = st.w.lerp(Vector3(pr, yr, rr), lag)
	b = Basis(r, st.w.x * dt) * Basis(u, -st.w.y * dt) * Basis(f, st.w.z * dt) * b
	return b.orthonormalized()
