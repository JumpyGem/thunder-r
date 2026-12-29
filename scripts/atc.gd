class_name Atc
extends Node3D
## The control tower. Talks a pilot through taxi, take-off, approach and landing, and draws the way on the ground.
## Everything here runs on the pilot's own machine.

const GLIDE := 0.056        # 3.2 degrees
const AIM := 380.0          # touchdown point, metres from the middle of the runway
static var speak := true
var main: Node
var state := ""
var fac := 0                # whose tower we are talking to
var dir := 1.0              # +1 take off and land towards +x of the airfield plan, -1 the other way
var path := PackedVector2Array()
var goal := Vector3.INF
var goal_t := ""
var hint := ""
var lines: Array = []       # {who, text, t, me}
var queue: Array = []
var wps: Array = []
var wi := 0
var nag := {}
var veh: Vehicle
var mi: MeshInstance3D
var draw_t := 0.0
var voice := ""
var click: AudioStreamPlayer
var clock := 0.0
var told := ""
var pick := -1              # the tower the pilot chose, or -1 for whichever is closest
var asked := false          # asked to go, waiting for the tower
var clr := false
var rwy: Array = [true, ""] # is the runway free, and if not, who is on it
var sent := ""; var sent_t := 0.0

## What the host's tower has to say to us.
func heard(k: String, d: Variant) -> void:
	if veh == null: return
	match k:
		"rw": rwy = d
		"say": say(d, 1.0)
		"chat": if queue.size() < 2 and state != "final": queue.append({"who": tower(), "text": d, "t": 0.8, "me": false, "other": true})
		"go": if state == "hold" and asked: _cleared()

func _cleared() -> void:
	asked = false
	say("runway %s, cleared for take-off. %s. Lift the nose at about %d knots." % [rw(), _cap(wind_t()), roundi(Flight.rotate_speed(Flight.spec(veh.model)) * 1.94)], 0.8)
	state = "lineup"; path = _curve([Vector2(-470 * dir, -298), Vector2(-470 * dir, -330), Vector2(-250 * dir, -330)])

func _report() -> void:
	var st := state if veh else ""
	if state != "hold": asked = false
	var now := "%s %d %s" % [st, fac, asked]
	if now == sent and (clock < sent_t or st == ""): return
	sent = now; sent_t = clock + 0.5
	if G.is_host: main.tower.report(G.me, st, fac, asked)
	else: main._tw_ask.rpc_id(1, st, fac, asked)

func _ready() -> void:
	mi = MeshInstance3D.new(); add_child(mi)
	click = AudioStreamPlayer.new(); click.volume_db = -20; click.bus = "Tower"; add_child(click)
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var l := DisplayServer.tts_get_voices_for_language("en")
		if l.size() > 0: voice = l[0]

func tower() -> String: return "%s Tower" % W.air_name(fac)
func callsign() -> String: return "%s %d" % [D.FACTIONS[G.m().fac].name, 10 + absi(hash(veh.vid)) % 89]
func world(v: Vector2) -> Vector2: return W.base_of(fac).c + W.in_base(fac, "air", v)
func local(p: Vector3) -> Vector2: return W.air_local(fac, Vector2(p.x, p.z))
func along() -> Vector2: return (world(Vector2(dir, 0)) - world(Vector2.ZERO)).normalized()
static func heading(v: Vector2) -> int: return posmod(roundi(rad_to_deg(atan2(v.x, -v.y))), 360)
static func runway_no(h: int) -> String: var n := posmod(roundi(h / 10.0), 36); return "%02d" % (36 if n == 0 else n)
func rw() -> String: return Tower.rw(fac, dir)
static func feet(m: float) -> int: return roundi(m * 3.281 / 100.0) * 100
func wind_t() -> String:
	var w := Flight.wind(G.s.day, G.s.hour, G.s.weather)
	if w.length() < 1.6: return "wind calm"
	return "wind %03d at %d knots" % [heading(-Vector2(w.x, w.z)), roundi(w.length() * 1.94)]

static func _cap(t: String) -> String: return t.left(1).to_upper() + t.substr(1)
func say(text: String, wait := 1.6) -> void:
	queue = queue.filter(func(l): return not l.get("other", false)) # what is said to us comes first
	queue.append({"who": tower(), "text": "%s, %s" % [callsign(), text], "t": wait, "me": false})
func me(text: String) -> void: lines.append({"who": "You", "text": text, "t": 9.0, "me": true}); _click()
func _click() -> void: click.stream = Sfx.get_sound("step"); click.play()
func every(k: String, sec: float) -> bool:
	if clock < nag.get(k, -1.0): return false
	nag[k] = clock + sec; return true

func reset() -> void:
	state = ""; path = PackedVector2Array(); goal = Vector3.INF; hint = ""; wps = []; queue = []; nag = {}; veh = null; mi.mesh = null

func _nearest(p: Vector3) -> int:
	var best := -1; var bd := 11000.0
	if pick >= 0 and state == "away" and W.field_mid(pick).distance_to(Vector2(p.x, p.z)) < bd: return pick
	pick = -1
	for f in W.FIELDS:
		if not W.welcome(f, G.m().fac): continue
		var d: float = W.field_mid(f).distance_to(Vector2(p.x, p.z))
		if d < bd: bd = d; best = f
	return best

func tick(dt: float) -> void:
	clock += dt
	_report()
	for l in lines: l.t -= dt
	lines = lines.filter(func(l): return l.t > 0)
	if queue.size() > 0:
		queue[0].t -= dt
		if queue[0].t <= 0:
			var l: Dictionary = queue.pop_front(); l.t = 11.0; lines.append(l); _click()
			if lines.size() > 4: lines.pop_front()
			if speak and not l.get("other", false) and voice != "" and Prefs.tower_volume() > 0: DisplayServer.tts_speak(_aloud(l.text), voice, Prefs.tower_volume(), 1.0, 1.12)
	var p: Player = main.player
	var v: Vehicle = p.veh if p and p.veh and p.seat == 0 and p.veh.kind in ["jet", "heli"] else null
	if v == null:
		if state != "": reset()
		return
	if v != veh: reset(); veh = v; state = "idle" if v.on_ground else "away"
	var P := v.global_position
	if state in ["idle", "away"]:
		var n := _nearest(P)
		if n < 0: hint = ""; goal = Vector3.INF; _foreign(P); return
		fac = n
	if v.kind == "heli": _heli(P)
	else: _plane(P, dt)
	_foreign(P)
	draw_t -= dt
	if draw_t <= 0: draw_t = 0.25; _draw_path(P)

static func _aloud(t: String) -> String: # numbers are read out one figure at a time, the way controllers do
	var r := RegEx.new(); r.compile("(runway|heading|wind) (\\d+)")
	for m in r.search_all(t): t = t.replace(m.get_string(), m.get_string(1) + " " + " ".join(m.get_string(2).split("")))
	return t

## Steps through every tower in range, nearest first.
func next_tower() -> void:
	if veh == null or state != "away": return
	var p := Vector2(veh.global_position.x, veh.global_position.z)
	var l := range(W.FIELDS).filter(func(f): return W.welcome(f, G.m().fac) and W.field_mid(f).distance_to(p) < 11000.0)
	if l.is_empty(): return
	l.sort_custom(func(a, b): return W.field_mid(a).distance_to(p) < W.field_mid(b).distance_to(p))
	pick = l[(l.find(fac) + 1) % l.size()]; fac = pick; _click()

func field_name() -> String: return tower() + (" (runway %s)" % Tower.rw(fac, Tower.active(fac)) if fac in [5, 6] else "")

func call_tower() -> void:
	if veh == null: return
	var P := veh.global_position
	if fac < 5 and Front.out(fac, "tower"): G.toast.emit("No answer. The control tower is wrecked."); return
	if veh.kind != "heli" and Front.shut(fac): G.toast.emit("The runway is full of holes. Fill them in, or use another airfield (T)." if veh.on_ground else "Runway shut! It is full of holes. Press T to pick another airfield.")
	if veh.kind == "heli": _heli_call(); return
	match state:
		"idle":
			_pick_end(P, false)
			me("%s, %s, by the hangars, ready to taxi." % [tower(), callsign()])
			var push := " Push back first by holding S with the power at zero." if _faces_in() else ""
			say("taxi to runway %s via taxiway Alpha and hold short. %s.%s Follow the yellow line." % [rw(), _cap(wind_t()), push])
			state = "taxi"; path = route_out(local(P))
		"taxi": say("continue on the yellow line and hold short of runway %s." % rw(), 0.6)
		"hold":
			if asked: return
			me("%s, holding short of runway %s, ready for take-off." % [callsign(), rw()])
			asked = true
		"away":
			if fac < 0 or _nearest(P) < 0: return
			_pick_end(P, true)
			me("%s, %s, %d miles out, inbound for landing." % [tower(), callsign(), maxi(1, roundi(W.base_of(fac).c.distance_to(Vector2(P.x, P.z)) / 1609.0))])
			_approach(P); state = "inbound"
			say("expect runway %s. %s. %s" % [rw(), _cap(wind_t()), _cap(_steer(P))])
		"inbound", "final":
			me("%s, breaking off the approach." % callsign())
			say("understood, approach cancelled. Call me when you want to try again."); state = "away"; goal = Vector3.INF; wps = []

func _faces_in() -> bool:
	var f := -veh.global_basis.z
	return local(veh.global_position + f * 10.0).y > local(veh.global_position).y + 3.0 and local(veh.global_position).y > -262.0

## One end of the runway is in use at a time, for everybody.
func _pick_end(_P: Vector3, _landing: bool) -> void: dir = Tower.active(fac)

func busy() -> bool:
	for v in main.vehicles.values():
		if v == veh: continue
		var l := local(v.global_position)
		if absf(l.x) < 510 and absf(l.y + 330) < 24 and v.global_position.y < W.base_of(fac).h + 30: return true
	return false

## Rounds the corners of a list of airfield points and turns it into world points.
func _curve(l: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in l.size():
		if i == 0 or i == l.size() - 1: o.append(world(l[i])); continue
		var a: Vector2 = l[i]; var r0 := minf(17.0, a.distance_to(l[i - 1]) * 0.48); var r1 := minf(17.0, a.distance_to(l[i + 1]) * 0.48)
		var p0 = a + (l[i - 1] - a).normalized() * r0; var p1 = a + (l[i + 1] - a).normalized() * r1
		for q in 7: var t := q / 6.0; o.append(world(p0.lerp(a, t).lerp(a.lerp(p1, t), t)))
	return o

func route_out(l: Vector2) -> PackedVector2Array:
	var a: Array = [l]
	if l.y > -270.0: a.append(Vector2(clampf(l.x, -440 if fac > 4 else -205, 440 if fac > 4 else 205), -280))
	elif l.y < -290.0: var e := _exit_near(l.x); a.append(Vector2(e, l.y)); a.append(Vector2(e, -280))
	a.append(Vector2(-470 * dir, -280)); a.append(Vector2(-470 * dir, -298))
	return _curve(a)

func _exit_near(x: float) -> float:
	var b := 470.0
	for e in [-470.0, -250.0, 250.0, 470.0]: if absf(e - x) < absf(b - x): b = e
	return b

func route_in(l: Vector2) -> PackedVector2Array:
	var home: Vector3 = G.s.vehicles[veh.vid].home if G.s.vehicles.has(veh.vid) else Vector3.INF
	var hl := local(home)
	if absf(hl.x) > (420 if fac > 4 else 210) or absf(hl.y + 226) > 20: hl = Vector2(0, -250)
	var a: Array = [l]
	if l.y < -296.0:
		var e := 470.0 * dir
		for x in ([-250.0, 250.0, 470.0] if dir > 0 else [250.0, -250.0, -470.0]):
			if (x - l.x) * dir > 60.0: e = x; break
		a.append(Vector2(e, -330)); a.append(Vector2(e, -280))
	else: a.append(Vector2(l.x, -280))
	a.append(Vector2(hl.x, -280)); a.append(Vector2(hl.x, hl.y))
	return _curve(a)

func _off_path(p: Vector2) -> float:
	var b := INF
	for i in path.size() - 1: b = minf(b, Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p))
	return b

func _plane(P: Vector3, _dt: float) -> void:
	var l := local(P)
	var p2 := Vector2(P.x, P.z)
	var alt: float = P.y - W.base_of(fac).h
	var sp := veh.velocity.length()
	var on_rw := absf(l.x) < 505 and absf(l.y + 330) < 21 and veh.on_ground
	goal = Vector3.INF
	match state:
		"idle":
			hint = "Y  Ask the tower for permission to taxi" if absf(l.x) < 640 and l.y < -200 and l.y > -400 else ""
			if not veh.on_ground and alt > 20: say("you took off without clearance. Next time, call the tower first."); state = "away"
			elif on_rw and every("rw", 14): say("you are on the runway without clearance. Leave it now, or press Y to talk to me.", 0.3)
		"taxi":
			hint = "Follow the yellow line to runway %s" % rw()
			var hp := world(Vector2(-470 * dir, -298))
			if p2.distance_to(hp) < 9 and l.y < -289.5:
				say("hold short of runway %s. Tell me when you are ready to go." % rw(), 0.5); state = "hold"; path = PackedVector2Array()
			elif on_rw and every("rw", 10): say("stop! You are not cleared onto the runway.", 0.2)
			elif _off_path(p2) > 24:
				path = route_out(l)
				if every("off", 15): say("you have left the taxi route. I have drawn you a new line.", 0.3)
			elif sp > 17 and every("fast", 15): say("slow down, please. Keep it under 30 knots on the taxiway.", 0.3)
			if not veh.on_ground and alt > 20: state = "away"; path = PackedVector2Array()
		"hold":
			hint = "Waiting for the tower: %s" % (rwy[1] if not rwy[0] else "stand by") if asked else "Y  Ready for take-off"
			if on_rw and every("rw", 10): say("stop! You are not cleared onto the runway.", 0.2)
			if l.y > -281.0: state = "taxi"; path = route_out(l)
			if not veh.on_ground and alt > 20: state = "away"
		"lineup":
			hint = "Turn on to the runway, then hold W. It lifts off by itself" if Player.gyro < 4 else "Line up, hold Space for the brakes, then full power with W"
			if sp > 25 and Player.gyro == 4: hint = ("Push the mouse forward at %d knots" if Player.invert_y else "Pull the mouse back at %d knots") % roundi(Flight.rotate_speed(Flight.spec(veh.model)) * 1.94)
			if not veh.on_ground and alt > 12: state = "climb"; path = PackedVector2Array()
			elif l.y > -275.0: state = "idle"; path = PackedVector2Array()
		"climb":
			hint = "Climb straight ahead" if Player.gyro < 4 else "Climb straight ahead   G gear up   F flaps up"
			if alt > 160: say("good take-off. You are clear to go where you like. Call me when you are inbound."); state = "away"
			elif veh.on_ground and sp < 20: state = "idle"
		"away":
			hint = "Y  Land at %s   %s  Other airfields" % [field_name(), "O"]
			if veh.on_ground and sp < 25:
				if absf(l.x) < 640 and l.y > -420 and l.y < -200: state = "rollout"; say("welcome back. You landed without clearance, so stay sharp. Taxi in on the yellow line."); path = route_in(l)
				else: state = "idle"
		"inbound":
			hint = ("Point the mouse at the marker" if Player.easy else "Fly to the marker") + "   Y  Cancel"
			if veh.on_ground: state = "away"; return
			var w := _target(P)
			goal = w; goal_t = "%d ft" % feet(w.y - W.base_of(fac).h)
			var to := Vector2(w.x, w.z) - p2
			var vd := Vector2(veh.velocity.x, veh.velocity.z).normalized()
			if wi < wps.size(): # flying round the circuit
				if to.length() < 800 or to.length() < 2600 and to.dot(vd) < 0: wi += 1; say(_steer(P), 0.4)
			else: # turning on to the centre line
				var a := l.x * dir + AIM
				if a > -1900: _approach(P); say("we are too close to line up, so let us go round once more. " + _cap(_steer(P)), 0.3)
				elif absf(l.y + 330) < 60.0 - a * 0.05 and vd.dot(along()) > 0.93:
					state = "final"; nag = {"glide": clock + 9.0}; clr = rwy[0]
					if not clr: say("keep coming. %s, you are next." % _cap(rwy[1]), 0.4)
					else: say("runway %s, cleared to land. %s. Gear down, flaps for landing, aim for %d knots." % [rw(), _cap(wind_t()), _ref()], 0.4)
			if state == "inbound" and every("steer", 24) and absf(angle_difference(atan2(to.x, -to.y), atan2(vd.x, -vd.y))) > 0.5: say(_steer(P), 0.2)
		"final": _final(P, l, alt, sp)
		"rollout":
			hint = "Follow the yellow line to the %s" % ("hangar" if fac < 7 else "terminal")
			if sp < 25 and path.is_empty(): path = route_in(l); say("nicely done. Leave the runway at the next exit and taxi to the %s." % ("hangar" if fac < 7 else "terminal") + "", 0.4)
			if not path.is_empty() and _off_path(p2) > 26: path = route_in(l)
			if not path.is_empty() and p2.distance_to(path[path.size() - 1]) < 9 and sp < 2: say(("welcome home." if fac < 7 else "welcome to the island airport. The terminal is right in front of you.") + " Shut down when you are ready.", 0.4); state = "idle"; path = PackedVector2Array()
			if not veh.on_ground and alt > 30: state = "away"; path = PackedVector2Array()

func _ref() -> int: return roundi(Flight.stall(Flight.spec(veh.model), 2) * 1.3 * 1.94)

## Points to fly through: beside the runway if needed, then a turn on to the centre line.
func _approach(P: Vector3) -> void:
	var D2 := along(); var S2 := Vector2(-D2.y, D2.x)
	var aim := world(Vector2(-AIM * dir, -330))
	var r := Vector2(P.x, P.z) - aim
	var a := r.dot(D2); var s := r.dot(S2)
	var side := 1.0 if s >= 0 else -1.0
	var l: Array = []
	if a > -4500:
		if a > 0: l.append(Vector2(-1500, side * 3200))
		l.append(Vector2(-4900, side * 3000)); l.append(Vector2(-6300, side * 1500))
	elif absf(s) > 1500 and a > -6500: l.append(Vector2(-6300, side * 1500))
	wps = []; wi = 0
	for q in l:
		var w: Vector2 = aim + D2 * q.x + S2 * q.y
		var y: float = W.base_of(fac).h + 340.0
		for o in [Vector2.ZERO, Vector2(500, 0), Vector2(-500, 0), Vector2(0, 500), Vector2(0, -500)]: y = maxf(y, W.height(w + o) + 130.0)
		wps.append(Vector3(w.x, y, w.y))

## The circuit's next point, or once past those, a point sliding along the centre line ahead of the aircraft.
func _target(P: Vector3) -> Vector3:
	if wi < wps.size(): return wps[wi]
	var a := local(P).x * dir + AIM
	var g := minf(a + 1300.0, -700.0)
	var p := world(Vector2((g - AIM) * dir, -330))
	return Vector3(p.x, W.base_of(fac).h + clampf(-g * GLIDE, 60.0, 340.0), p.y)

func _steer(P: Vector3) -> String:
	nag["steer"] = clock + 24.0
	var w := _target(P)
	var to := Vector2(w.x - P.x, w.z - P.z)
	var h := heading(to)
	var df := angle_difference(deg_to_rad(heading(Vector2(veh.velocity.x, veh.velocity.z))), deg_to_rad(h))
	var y := feet(w.y - W.base_of(fac).h); var now: float = P.y - w.y
	return "%s heading %03d and %s %d feet." % ["continue on" if absf(df) < 0.15 else ("turn right" if df > 0 else "turn left"), h, "descend to" if now > 60 else ("climb to" if now < -60 else "stay at"), y]

func _final(P: Vector3, l: Vector2, alt: float, sp: float) -> void:
	if Player.gyro < 4: hint = "Leave the mouse alone and it lines up and lands   Y  Go around"
	else: hint = "Gear down (G), flaps down (F), aim for %d knots" % _ref() if not veh.air.get("gear", true) or veh.air.get("flap", 2) < 2 else "Keep the round marker on the start of the runway   Y  Go around"
	var a := l.x * dir + AIM # metres past the touchdown point
	var s := (l.y + 330.0) * dir # right of the centre line is positive
	var t := world(Vector2(-AIM * dir, -330)); goal = Vector3(t.x, W.base_of(fac).h + 1, t.y); goal_t = "touch down"
	if veh.on_ground:
		state = "rollout"; path = PackedVector2Array(); goal = Vector3.INF
		say("good touchdown. Hold Space to brake.", 0.2); return
	if not clr and rwy[0]: clr = true; say("the runway is clear. Cleared to land.", 0.2)
	var ideal := maxf(-a, 0.0) * GLIDE
	var off := alt - ideal
	if a > -900 and (absf(s) > 70 or off > 75) or a > 420 and alt > 8 or (a > -900 and busy()):
		say(("there is traffic on the runway! " if busy() else "") + "Go around. Full power, climb straight ahead, and we will try again.", 0.1)
		_approach(P + Vector3(along().x, 0, along().y) * 1600.0); state = "inbound"; say(_steer(P), 6.0); return
	if a > -2600 and not veh.air.get("gear", true) and every("gear", 6): say("check your gear! It is still up.", 0.1); return
	if a < -350 and every("glide", 6.5):
		var tol := maxf(14.0, -a * 0.014)
		var t2 := "slightly high, ease it down" if off > tol else ("too low, bring the nose up and add power" if off < -tol else "on the glide path")
		var ls := "" if absf(s) < maxf(12.0, -a * 0.02) else (", come %s a little" % ("left" if s > 0 else "right"))
		var fast := ", and slow down" if sp * 1.94 > _ref() * 1.3 else (", and watch your speed" if sp * 1.94 < _ref() * 0.85 else "")
		var full := t2 + ls + fast
		if full != told or every("same", 22): told = full; nag["same"] = clock + 22.0; say(full + ".", 0.0)

# ------------------------------------------------------------ helicopters
func _heli(P: Vector3) -> void:
	var alt: float = P.y - W.height(Vector2(P.x, P.z))
	goal = Vector3.INF
	match state:
		"idle":
			hint = "Y  Ask the tower for lift-off" if W.base_of(fac).c.distance_to(Vector2(P.x, P.z)) < 900 else ""
			if alt > 25: state = "away"
		"lineup":
			hint = "Hold Space to lift off"
			if alt > 40: say("safe flight. Call me when you are inbound."); state = "away"
		"away":
			hint = "Y  Helipad at %s   O  Other airfields" % field_name()
			if veh.on_ground and veh.throttle < 0.99: state = "idle"
		"inbound":
			var c = W.base_of(fac).c + W.in_base(fac, "heli", Vector2(-420 + 24 * wi, -110))
			goal = Vector3(c.x, W.base_of(fac).h + 1, c.y); goal_t = "helipad %d" % (wi + 1)
			hint = "Land on helipad %d" % (wi + 1)
			if veh.on_ground:
				if Vector2(P.x, P.z).distance_to(c) < 14: say("welcome back. Nice landing.", 0.3)
				state = "idle"

func _heli_call() -> void:
	match state:
		"idle":
			if W.base_of(fac).c.distance_to(Vector2(veh.global_position.x, veh.global_position.z)) > 900: return
			me("%s, %s, ready for lift-off." % [tower(), callsign()]); say("cleared for lift-off. %s." % _cap(wind_t())); state = "lineup"
		"away":
			wi = 0
			for i in 5:
				var c = W.base_of(fac).c + W.in_base(fac, "heli", Vector2(-420 + 24 * i, -110))
				if not main.vehicles.values().any(func(v): return v != veh and Vector2(v.global_position.x, v.global_position.z).distance_to(c) < 10): wi = i; break
			me("%s, %s, inbound for the helipads." % [tower(), callsign()]); say("cleared to land on helipad %d. %s." % [wi + 1, _cap(wind_t())]); state = "inbound"
		"inbound": state = "away"

## Rival towers warn aircraft that stray over their base.
func _foreign(P: Vector3) -> void:
	if veh == null or veh.on_ground: return
	for f in 5:
		if f == G.m().fac or G.allied(G.m().fac, f) or W.base_of(f).c.distance_to(Vector2(P.x, P.z)) > 2300: continue
		if every("foreign%d" % f, 40): queue.append({"who": "%s Tower" % D.FACTIONS[f].name, "text": "Unidentified aircraft, you are in %s airspace. Turn around now or you will be treated as hostile." % D.FACTIONS[f].name, "t": 0.3, "me": false})

func _draw_path(P: Vector3) -> void:
	if path.is_empty(): mi.mesh = null; return
	var k := Kit.new()
	var y: float = W.base_of(fac).h + 0.17
	var p2 := Vector2(P.x, P.z)
	var c := Color("ffd23acc")
	var best := 0; var bd := INF
	for i in path.size() - 1:
		var d := Geometry2D.get_closest_point_to_segment(p2, path[i], path[i + 1]).distance_to(p2)
		if d < bd: bd = d; best = i
	for i in range(best, path.size() - 1):
		var a := path[i]; var b := path[i + 1]
		if i == best: a = Geometry2D.get_closest_point_to_segment(p2, a, b)
		if a.distance_to(b) < 0.2: continue
		var s := (b - a).normalized().orthogonal() * 0.45
		k.quad(Vector3(a.x + s.x, y, a.y + s.y), Vector3(b.x + s.x, y, b.y + s.y), Vector3(b.x - s.x, y, b.y - s.y), Vector3(a.x - s.x, y, a.y - s.y), c)
	mi.mesh = k.mesh() if k.V.size() > 0 else null
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
