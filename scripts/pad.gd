class_name Pad
extends Node
## A PS4 controller (Xbox ones work the same way). It presses the game's own actions, so everything the keyboard can do still works alongside it.
## Buttons: 0 Cross, 1 Circle, 2 Square, 3 Triangle, 4 Share, 6 Options, 7 L3, 8 R3, 9 L1, 10 R1, 11-14 up down left right, 20 touchpad.

static var on := false      # the last thing touched was the controller
static var speed := 1.0     # how fast the sticks turn you
static var flip := false    # pull back to climb
static var rumble := true
var main: Node
var held := {}              # action -> strength
var was := {}               # button -> pressed last time
var run := false
var shake := 0.0
var lock := {}              # buttons still down from a menu do nothing until they are let go
var tap_l1 := 9.0       # how long L1 has been down
var spot := Vector2.INF     # the pointer in menus

const COMMON := {"use": 3, "camera": 8, "phone": 11}
const MAPS := {
	"foot": {"fwd": "LY-", "back": "LY+", "left": "LX-", "right": "LX+", "fire": "R2", "aim": "L2", "jump": 0, "crouch": 1, "reload": 2, "grenade": 9, "bandage": 12, "squad": 13, "torch": 14},
	"car": {"fwd": "R2", "back": "L2", "left": "LX-", "right": "LX+", "jump": 0, "reload": 2},
	"tank": {"fwd": "LY-", "back": "LY+", "left": "LX-", "right": "LX+", "fire": "R2", "aim": "L2"},
	"heli": {"jump": "R2", "crouch": "L2", "left": "RX-", "right": "RX+", "fire": 10, "aim": 9, "flare": 1, "run": 0, "tower": 2, "field": 7},
	"jet": {"run": 0, "fwd": "R2", "back": "L2", "left": "RX-", "right": "RX+", "jump": 0, "fire": 10, "aim": 9, "flare": 1, "tower": 2, "field": 7, "grenade": 12, "torch": 13},
	"ride": {}}
const TIPS := {
	"car": "R2 go   L2 brake   Left stick steer   Cross + steer drift   Cross + R2 burnout   Triangle get out", "bike": "R2 go   L2 brake   Left stick steer   Triangle get off",
	"tank": "Left stick drive   Right stick aim   R2 fire   R1 change weapon   Triangle get out",
	"heli": "R2 L2 power   Left stick points the nose   Right stick rolls   R1 fire   Right change weapon   Cross hover   Circle flares",
	"jet": "R2 L2 speed   Left stick points where to fly   Cross straight and level   Tap L1 look around   R1 fire   Right change weapon   Circle flares   Square tower   Triangle get out"}
const HELP := {
	"Controller on foot": [["Left stick", "Move. Press it to run"], ["Right stick", "Look. Press it to change the view"], ["R2   L2", "Fire and aim"], ["Cross", "Jump, open a parachute"], ["Circle", "Crouch. Hold it to lie down"], ["Square", "Reload"], ["Triangle", "Use, talk, get in. Hold it to work"], ["L1   R1", "Grenade, next weapon"], ["D-pad", "Up phone, down bandage, left squad, right torch"], ["Share", "Inventory"], ["Touchpad", "Map"], ["Options", "Settings"]],
	"Controller driving": [["R2   L2", "Go, brake and reverse"], ["Left stick", "Steer"], ["Cross", "Handbrake and drift"], ["Square", "Next song"], ["Tank", "Left stick drives, right stick aims, R2 fires, R1 changes weapon"]],
	"Controller flying": [["Left stick", "Point the nose"], ["Right stick", "Roll. On the ground a plane steers with it"], ["R2   L2", "More and less power"], ["R1   L1", "Fire and zoom. Tap L1 to look around with the right stick"], ["Circle", "Flares"], ["Cross", "Helicopter: hover. Plane: straight and level, brakes on the ground"], ["Square", "Call the tower. Press the left stick to pick another airfield"], ["D-pad", "Right weapon, down gear, left flaps"]],
	"Controller in menus": [["Left stick", "Move the pointer"], ["Cross", "Click"], ["Right stick", "Scroll"], ["Circle", "Close"]]}
const ORDERS := [0, 2, 3, 1, 9, 10]
const ORDER_NAMES := ["Cross", "Square", "Triangle", "Circle", "L1", "R1"]

func _ready() -> void:
	process_priority = -20
	for a in InputMap.get_actions(): # the pointer does the clicking, so buttons must not click by themselves as well
		if str(a).begins_with("ui_"):
			for e in InputMap.action_get_events(a): if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(a, e)

func _input(e: InputEvent) -> void:
	if e.device == 77: return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.35: on = true
	elif e is InputEventKey or e is InputEventMouseButton or e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and e.relative.length() > 3.0: on = false

static func id() -> int: var l := Input.get_connected_joypads(); return l[0] if l.size() > 0 else 0

## What to call the keys in on-screen hints while the controller is in use.
static func words(t: String, kind := "") -> String:
	if not on: return t
	if t.begins_with("E  "): t = "Triangle  " + t.substr(3)
	if t.begins_with("Y ") : t = "Square " + t.substr(2)
	for r in [["Press L ", "Tap L1 "], ["Press Shift", "Press Cross"], ["Hold E", "Hold Triangle"], ["Press E", "Press Triangle"], ["PRESS X", "PRESS CIRCLE"], ["press X", "press Circle"], ["Press Y", "Press Square"], ["press Y", "press Square"], ["W A S D", "Left stick"], ["Hold Space", "Hold R2" if kind == "heli" else "Hold Cross"], ["Press Space", "Press Cross"]]: t = t.replace(r[0], r[1])
	return t

func _stick(x: int, y: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(id(), x), Input.get_joy_axis(id(), y)); var l := v.length()
	if l < 0.16: return Vector2.ZERO
	return v / l * pow(minf((l - 0.16) / 0.8, 1.0), 1.6) # fine near the middle, quick at the edge

func _val(src) -> float:
	if src is int and lock.has(src): return 0.0
	if src is int: return 1.0 if Input.is_joy_button_pressed(id(), src) else 0.0
	match src:
		"R2": return _dead(Input.get_joy_axis(id(), JOY_AXIS_TRIGGER_RIGHT), 0.08)
		"L2": return _dead(Input.get_joy_axis(id(), JOY_AXIS_TRIGGER_LEFT), 0.08)
	var v := Input.get_joy_axis(id(), JOY_AXIS_LEFT_X if src[1] == "X" and src[0] == "L" else (JOY_AXIS_LEFT_Y if src[0] == "L" else (JOY_AXIS_RIGHT_X if src[1] == "X" else JOY_AXIS_RIGHT_Y)))
	return _dead(v if src[2] == "+" else -v, 0.18)
func _dead(v: float, d: float) -> float: return clampf((v - d) / (0.95 - d), 0.0, 1.0)

func _press(a: String, v: float) -> void:
	var o: float = held.get(a, 0.0)
	if a in ["fire", "aim", "use", "jump", "crouch"] and v < 0.3 and not (a in ["jump", "crouch"] and v > 0.0): v = 0.0
	if absf(v - o) < 0.02 and (v > 0) == (o > 0): return
	held[a] = v
	var e := InputEventAction.new(); e.action = a; e.pressed = v > 0.0; e.strength = v; e.device = 77
	if (v > 0) == (o > 0): Input.action_press(a, v) # only how far, so nothing counts as pressed twice
	else: Input.parse_input_event(e)

func _tapped(b: int) -> bool:
	var d := Input.is_joy_button_pressed(id(), b); var w: bool = was.get(b, false); was[b] = d
	return d and not w

func context() -> String:
	var p: Player = main.player
	if p == null or p.veh == null: return "foot"
	if p.seat != 0: return "ride"
	return "car" if p.veh.kind == "bike" else p.veh.kind

func _process(dt: float) -> void:
	var tap := {}
	for b in [0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 20]: tap[b] = _tapped(b)
	for b in lock.keys(): if not Input.is_joy_button_pressed(id(), b): lock.erase(b)
	if not on:
		if not held.is_empty(): _drop()
		return
	if main.hud.busy() or not main.in_world or main.hud.squad:
		for b in tap: if Input.is_joy_button_pressed(id(), b): lock[b] = true
	if main.hud.busy() or not main.in_world: _drop(); _pointer(tap, dt); return
	spot = Vector2.INF
	var p: Player = main.player
	if tap[6]: main.hud.open("Settings"); return
	if tap[4]: main.hud.open("Inventory"); return
	if tap[20]: main.hud.open("Map"); return
	if main.hud.squad:
		for i in 6: if tap[ORDERS[i]]: _drop(); p._command(i); return
		if tap[13] or tap[12] or tap[11] or tap[14]: main.hud.squad = false
		return
	var c := context(); var m: Dictionary = MAPS[c].duplicate(); m.merge(COMMON)
	if p.free and c in ["jet", "heli"]: m.erase("left"); m.erase("right") # the right stick turns your head instead
	for a in held.keys(): if not m.has(a) and a != "run": _press(a, 0.0); held.erase(a)
	for a in m: _press(a, _val(m[a]))
	var l := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y); var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y); var z := p.cam.fov / 75.0
	if c == "foot":
		if tap[7]: run = not run
		if l.length() < 0.3: run = false
		_press("run", 1.0 if run else 0.0)
		if tap[10]: p.next_weapon(1)
	elif not c in ["heli", "jet"] and held.has("run"): _press("run", 0.0)
	if tap[14] and c in ["jet", "heli"] or tap[10] and c == "tank": if p.ars.guns().size() > 0: p.ars.pick((p.ars.sel + 1) % p.ars.guns().size())
	if c in ["jet", "heli"] and p.seat == 0:
		if tap[9]: tap_l1 = 0.0
		if Input.is_joy_button_pressed(id(), 9): tap_l1 += dt
		elif tap_l1 < 0.25: tap_l1 = 9.0; p.unlock() # a quick tap unlocks the view, holding it only zooms
		else: tap_l1 = 9.0
		if p.free and held.get("aim", 0.0) <= 0 and r != Vector2.ZERO: p.yaw = clampf(p.yaw - r.x * 3.0 * speed * dt, -2.75, 2.75); p.pitch = clampf(p.pitch - r.y * 2.2 * speed * dt, -1.4, 1.4)
		if held.get("aim", 0.0) > 0: if r != Vector2.ZERO or l != Vector2.ZERO: p.turn((r if r != Vector2.ZERO else l) * 2.2 * speed * z * dt)
		if c == "jet" and not Player.easy: p.lead = Vector2(l.x, -l.y if flip else l.y)
		elif l != Vector2.ZERO and held.get("aim", 0.0) <= 0: p.turn(Vector2(l.x, -l.y if flip else l.y) * (1.25 if c == "jet" else 1.5) * speed * dt)
	elif r != Vector2.ZERO: p.turn(r * Vector2(3.0, 2.2) * speed * z * dt)
	if rumble:
		if p.kick > shake + 0.25: Input.start_joy_vibration(id(), clampf(p.kick * 0.12, 0.1, 0.6), clampf(p.kick * 0.15, 0.0, 1.0), clampf(p.kick * 0.06, 0.06, 0.35))
		shake = p.kick

func _drop() -> void:
	for a in held.keys(): _press(a, 0.0)
	held.clear(); run = false

## In menus the left stick moves the mouse pointer and Cross clicks.
func _pointer(tap: Dictionary, dt: float) -> void:
	var vp := get_viewport(); var S := vp.get_visible_rect().size
	if spot == Vector2.INF: spot = vp.get_mouse_position().clamp(Vector2.ZERO, S); if spot.length() < 4.0: spot = S / 2
	var l := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	for d in [[11, Vector2.UP], [12, Vector2.DOWN], [13, Vector2.LEFT], [14, Vector2.RIGHT]]: if Input.is_joy_button_pressed(id(), d[0]): l += d[1] * 0.35
	if l != Vector2.ZERO:
		var o := spot; spot = (spot + l * S.y * 1.1 * speed * dt).clamp(Vector2(2, 2), S - Vector2(2, 2)); vp.warp_mouse(spot)
		var mo := InputEventMouseMotion.new(); mo.position = spot; mo.global_position = spot; mo.relative = spot - o; mo.device = 77; mo.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_joy_button_pressed(id(), 0) else 0; vp.push_input(mo, true)
	var down := Input.is_joy_button_pressed(id(), 0)
	if down != was.get("click", false): was["click"] = down; _click(MOUSE_BUTTON_LEFT, down)
	var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	was["roll"] = was.get("roll", 0.0) + r.y * dt * 16.0
	while absf(was.roll) >= 1.0:
		var b := MOUSE_BUTTON_WHEEL_DOWN if was.roll > 0 else MOUSE_BUTTON_WHEEL_UP; was.roll -= signf(was.roll); _click(b, true); _click(b, false)
	if (tap[1] or tap[6]) and main.in_world and main.hud.panel.visible: main.hud.close()

func _click(b: int, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = spot; e.global_position = spot; e.device = 77
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down and b == MOUSE_BUTTON_LEFT else 0
	get_viewport().push_input(e, true)
