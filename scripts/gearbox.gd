class_name Gearbox
extends RefCounted
## An automatic gearbox, and the V10 sound of the nicer sports cars.
## `rev` runs from 0 (ticking over) to 1 (the red line). Works for cars other people drive too.

const REDLINE := {"deep": 7200.0, "road": 8200.0, "smooth": 8600.0, "scream": 9000.0, "race": 9800.0}
const IDLE := 1050.0
const POINTS := [1050.0, 2300.0, 3800.0, 5600.0, 7800.0] # engine speeds that were recorded, for a 9000 red line

var n := 5              # how many gears
var g := 1              # which one it is in, 0 is reverse
var rev := 0.0
var work := 0.0         # how hard the engine is pushing, 0 to 1
var cut := 0.0          # seconds left of a change of gear
var blip := 0.0
var wait := 0.0
var was := 0.0
var acc := 0.0
var clock := 0.0
var shifts := 0
var kind := ""
var players: Array[AudioStreamPlayer3D] = []

func _init(spec: Dictionary) -> void:
	n = spec.get("gears", 6 if spec.get("kind", "") == "bike" or spec.has("sport") else 5)
	kind = spec.get("v10", "")

## The fastest this gear goes, as a part of the car's top speed.
func reach(i: int) -> float:
	if n < 2: return 1.03
	return lerpf(0.24 if n < 6 else 0.21, 1.03, pow((maxi(i, 1) - 1) / float(n - 1), 0.95))

## `part` is the speed as a part of top speed, `pedal` is below zero when nobody here is driving it.
func tick(part: float, pedal: float, spin: float, dt: float, back := false) -> void:
	clock += dt; wait = maxf(0.0, wait - dt); cut = maxf(0.0, cut - dt); blip = maxf(0.0, blip - dt)
	acc = lerpf(acc, (part - was) / maxf(dt, 0.001), minf(1.0, dt * 5.0)); was = part
	var push := pedal if pedal >= 0.0 else clampf(0.3 + acc * 9.0, 0.0, 1.0)
	if part < 0.004 and pedal < 0.0: push = 0.0
	work = move_toward(work, push, dt * 7.0)
	if back: g = 0
	elif g == 0: g = 1
	if g > 0 and wait <= 0.0:
		var up := lerpf(0.58, 0.97, work); var down := lerpf(0.4, 0.74, work)
		if g < n and part > reach(g) * up and spin < 0.25: g += 1; cut = 0.13; wait = 0.45; shifts += 1
		elif g > 1 and part < reach(g - 1) * down:
			g -= 1; wait = 0.22; shifts += 1
			if part > 0.08: blip = 0.16
	var want := part / reach(g)
	want = maxf(want, work * 0.3 * (1.0 - clampf(want * 3.0, 0.0, 1.0))) # the clutch slips as it pulls away
	want += spin * 0.75
	if want > 0.98: want = 0.95 + 0.04 * sin(clock * 75.0) # bouncing off the limiter
	rev = lerpf(rev, clampf(want, 0.0, 1.0), minf(1.0, dt * 16.0))

func name() -> String: return "R" if g == 0 else ("D" if n < 2 else str(g))

func rpm() -> float: return lerpf(IDLE, REDLINE.get(kind, 6500.0), rev)

## Plays the V10 on this car. Each recording is only stretched a little, and they fade into each other.
func sing(car: Node3D) -> void:
	if players.is_empty():
		for i in 10:
			var p := AudioStreamPlayer3D.new(); p.stream = load_loop(kind, i); p.bus = "Engines"
			p.max_distance = 220; p.unit_size = 7; p.attenuation_filter_cutoff_hz = 20500; car.add_child(p); players.append(p)
	var foot := 0.0 if cut > 0.0 else maxf(work, 0.85 if blip > 0.0 else 0.0)
	var r := rpm(); var gain := []; gain.resize(5); gain.fill(0.0)
	var at := 4
	for i in 4:
		if r < _point(i + 1): at = i; break
	if at == 4: gain[4] = 1.0
	else:
		var u := smoothstep(0.35, 0.8, log(r / _point(at)) / log(_point(at + 1) / _point(at)))
		gain[at] = cos(u * PI / 2); gain[at + 1] = sin(u * PI / 2)
	for i in 10:
		var amt: float = gain[i % 5] * (sqrt(foot) if i < 5 else sqrt(1.0 - foot))
		var p := players[i]
		if amt < 0.02:
			if p.playing: p.stop()
			continue
		p.pitch_scale = clampf(r / _point(i % 5), 0.3, 3.0); p.volume_db = linear_to_db(amt) - 3.0
		if not p.playing: p.play()

func hush() -> void:
	for p in players: p.stop()

func _point(i: int) -> float: return POINTS[i] if i == 0 else POINTS[i] * REDLINE[kind] / 9000.0

static func load_loop(k: String, i: int) -> AudioStream: return load("res://sounds/v10_%s_%s%d.wav" % [k, "on" if i < 5 else "off", i % 5])
