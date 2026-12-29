class_name School
extends RefCounted
## Flying school: short lessons with an aircraft on loan. The steps are checked on the pupil's own screen; Fun runs the rest.

const LESSONS := [
	{"name": "Taking off", "car": "Viper light fighter", "info": "Roll, lift off, climb and fly through a few rings.", "steps": [
		["up", "Hold W to go. It lifts off by itself. A and D steer while you are on the ground", 25.0],
		["up", "Push the mouse forward a little to climb. Get to 1000 feet", 305.0], ["level", "Press Shift. The plane flies straight and level by itself. Do that whenever you get muddled"],
		["ring", "Point the mouse at the green ring and fly through it", Vector3(2600, 340, 0)], ["ring", "Now this one, off to the right. The plane leans into the turn by itself", Vector3(4000, 420, 700)],
		["ring", "One more. S slows you down if you are going too fast to turn", Vector3(4600, 380, 2200)]]},
	{"name": "Diving, climbing and rolling", "car": "Viper light fighter", "info": "Pull back to dive, push forward to climb, hold A or D to roll right over.", "steps": [
		["ring", "Fly through the green ring to warm up", Vector3(1300, 0, 0)],
		["ring", "Pull the mouse back and dive to the low ring", Vector3(2900, -420, 100)],
		["ring", "Push the mouse forward and climb back up", Vector3(4700, 150, -100)],
		["roll", "Hold D until you have rolled right over", 330.0], ["roll", "Now hold A and roll back the other way", -330.0],
		["ring", "Lovely. Turn round and fly through the last ring", Vector3(4700, 100, 2400)]]},
	{"name": "Landing", "car": "Viper light fighter", "info": "Ask the tower, follow its markers and put it down.", "steps": [
		["call", "Press Y to ask Stormwing Tower to land"],
		["final", "Point the mouse at each yellow marker the tower gives you"],
		["down", "Cleared to land! Leave the mouse and the keys alone. It lines up, slows down and lands by itself"],
		["stop", "You are down. Hold Space until you stop"]]},
	{"name": "Dogfighting", "car": "Fighter jet", "info": "Two practice planes that do not shoot back. One with the cannon, one with a missile.", "steps": [
		["kill", "Follow a red marker. Get close, put the red dot over the ring and hold click to fire the cannon", 1],
		["kill", "Press 2 for missiles. Keep the other one in front of you until it says LOCKED, then click", 2],
		["flare", "If you ever see MISSILE flashing, press X for flares and turn hard. Press X now"]]},
	{"name": "Helicopters", "car": "Attack helicopter", "info": "Lift off, hover, fly round the drift park and set it down again.", "steps": [
		["up", "Hold Space until you are well off the ground", 22.0],
		["hover", "Press Shift. It stops and hovers by itself. Hold still for a moment", 2.5],
		["ring", "Pull the mouse back to tip the nose down and go forward. Fly through the ring", Vector3(260, 40, 0)],
		["ring", "Now this one. Push the mouse forward to slow down and climb", Vector3(420, 60, 230)],
		["ring", "Turn back towards the park", Vector3(120, 40, 260)],
		["pad", "Go back to the green circle, press Shift to hover, then hold Ctrl to come down on it", 24.0]]}]
const PRIZE := 1000
static var was_easy = null # the pupil's own setting while a lesson borrows easy flying

var fun: Fun
var step := -1
var from := Vector3.ZERO
var fwd := Vector2(1, 0)
var mark := Vector3.INF
var big := 45.0
var turned := 0.0
var last := Basis()
var held := 0.0
var ring: MeshInstance3D
var told := false
var best := INF
var late := 0.0

## Everyone who has passed every lesson may fly, whatever their job.
static func wings(q: Dictionary) -> bool: return q.get("school", []).size() >= LESSONS.size()

static func title(e: Dictionary) -> String: return "Flying school: %s" % LESSONS[e.les].name

## Where a lesson starts: place, direction and speed.
static func spot(les: int, j: int) -> Array:
	match les:
		0:
			var o := Vector2(-470, -330 + j * 14); var a: Vector2 = W.base_of(5).c + W.in_base(5, "air", o); var d: Vector2 = W.base_of(5).c + W.in_base(5, "air", o + Vector2(100, 0)) - a
			return [W.at(a, 0.2), atan2(-d.x, -d.y), 0.0]
		2:
			var a: Vector2 = W.base_of(5).c + W.in_base(5, "air", Vector2(-5200, -330 + j * 120)); var d: Vector2 = W.base_of(5).c - a
			return [Vector3(a.x, W.base_of(5).h + 420.0, a.y), atan2(-d.x, -d.y), 120.0]
		4:
			var s: Dictionary = W.sites[Fun.DRIFT_SITE]
			return [Vector3(s.c.x, s.h + 0.3, s.c.y - 14.0 + j * 18.0), -PI / 2, 0.0]
	var c := Fun.DUEL_AT + Vector2(-2200, j * 120.0)
	return [Vector3(c.x, maxf(W.height(c), 0.0) + 750.0, c.y), -PI / 2, 140.0]

func ended() -> void:
	step = -1; mark = Vector3.INF; told = false
	if ring: ring.queue_free(); ring = null
	if was_easy != null: Player.set_gyro(Player.gyro); was_easy = null

func _enter(n: int) -> void:
	step = n; turned = 0.0; held = 0.0; mark = Vector3.INF; best = INF; late = 0.0
	var L: Array = LESSONS[fun.ev.les].steps
	if n > 0: fun.main._play_ui("beepgo")
	if n >= L.size(): return
	var s: Array = L[n]; var P: Vector3 = fun.main.player.veh.global_position
	big = 16.0 if fun.ev.les == 4 else 75.0
	if s[0] == "ring":
		var o: Vector3 = s[2]; var q := Vector2(from.x, from.z) + fwd * o.x + Vector2(-fwd.y, fwd.x) * o.z
		mark = Vector3(q.x, maxf(from.y + o.y, maxf(W.height(q), 0.0) + big + 30.0), q.y)
	elif s[0] == "pad": mark = from; big = s[2]
	last = fun.main.player.veh.basis
	_ring(P)

func _ring(P: Vector3) -> void:
	if ring: ring.queue_free(); ring = null
	if mark == Vector3.INF: return
	ring = MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = big * 0.8; t.outer_radius = big; t.rings = 40; t.ring_segments = 8
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("5fe08a"); m.disable_fog = true; t.material = m; ring.mesh = t; fun.add_child(ring)
	ring.global_position = mark
	if LESSONS[fun.ev.les].steps[step][0] == "pad": return # flat on the ground
	var d := (mark - P); d.y = 0.0
	ring.basis = Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, PI / 2)

## Every frame while the lesson is on and the pupil is in the seat.
func tick(dt: float) -> void:
	var p = fun.main.player; var n: Vehicle = p.veh; var L: Array = LESSONS[fun.ev.les].steps
	if step < 0:
		from = n.global_position; var y := n._yaw(); fwd = Vector2(-sin(y), -cos(y)); told = false
		if was_easy == null: was_easy = Player.easy
		Player.easy = true; Player.simple = true
		_enter(0)
	if step >= L.size():
		if not told: told = true; G.act("school_done")
		return
	var s: Array = L[step]; var P := n.global_position; var agl := P.y - maxf(W.height(Vector2(P.x, P.z)), 0.0); var done := false
	match s[0]:
		"up": done = not n.on_ground and agl > s[2]
		"ring":
			var gap := P.distance_to(mark)
			done = gap < big * 1.35; best = minf(best, gap)
			late = late + dt if gap > best + 150.0 else 0.0
			if late > 5.0 and not done: # missed it: it comes to them instead
				var f := -n.basis.z; f.y = 0.0; f = f.normalized(); var q := P + f * (1500.0 if n.kind == "jet" else 180.0)
				mark = Vector3(q.x, maxf(clampf(mark.y, P.y - 200.0, P.y + 200.0), maxf(W.height(Vector2(q.x, q.z)), 0.0) + big + 30.0), q.z); best = INF; late = 0.0; _ring(P)
		"roll":
			turned -= rad_to_deg(last.x.signed_angle_to(n.basis.x, n.basis.z)); last = n.basis # to the right is positive
			done = turned >= s[2] if s[2] > 0 else turned <= s[2]
		"call": done = fun.main.atc.state in ["inbound", "final"]
		"final": done = fun.main.atc.state == "final" or n.on_ground
		"down": done = n.on_ground
		"stop": done = n.on_ground and absf(n.speed) < 2.0
		"kill": done = fun.ev.who[G.me].pts >= s[2]
		"level": done = Input.is_action_just_pressed("run")
		"flare": done = Input.is_action_just_pressed("flare")
		"hover":
			held = held + dt if not n.on_ground and agl > 8.0 and n.velocity.length() < 3.0 else 0.0
			done = held >= s[2]
		"pad": done = n.on_ground and Vector2(P.x - mark.x, P.z - mark.z).length() < big and n.velocity.length() < 1.0
	if done: _enter(step + 1)

func say() -> String:
	var L: Array = LESSONS[fun.ev.les].steps
	if step < 0 or step >= L.size(): return ""
	return Pad.words(L[step][1])
