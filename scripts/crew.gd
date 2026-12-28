class_name Crew
extends RefCounted
## People who make the airfields look busy: ground crew, guards and passengers. Only for show, so every machine
## works out the same ones by itself from the clock and nothing has to be sent.

var main: Node
var all: Array = []        # {id, a, b, yaw, anim, h}: b set means they walk between two places
var t := 0.0
var near: Array = []

func _add(f: int, l: Array) -> void: # l: [x, y, facing x, facing y, anim] or [x, y, x2, y2] on the airfield plan
	var s: Dictionary = W.base_of(f)
	var a: Vector2 = s.c + W.in_base(f, "air", Vector2(l[0], l[1]))
	var d: Dictionary = {"id": "k%d_%d" % [f, all.size()], "a": a, "h": s.h + 0.12, "anim": Person.IDLE, "yaw": 0.0, "n": all.size()}
	if l.size() == 4: d.b = s.c + W.in_base(f, "air", Vector2(l[2], l[3]))
	else:
		var w: Vector2 = W.in_base(f, "air", Vector2(l[2], l[3])) - W.in_base(f, "air", Vector2.ZERO)
		d.yaw = atan2(-w.x, -w.y); d.anim = l[4]
	all.append(d)

func setup() -> void:
	for f in 7:
		if W.owner_of(f) == 3: continue
		for e in [[-203, -244, 1, 0, Person.TALK], [-200.5, -244, -1, 0, Person.IDLE], [-121, -256, 0, -1, Person.IDLE], [-75, -247, 0, 1, Person.CROUCH], [28, -249, 1, 0, Person.TALK], [30.4, -249, -1, 0, Person.TALK], [121, -246, 0, 1, Person.CROUCH],
			[-165, -249, -80, -249], [75, -247, 212, -247], [212, -252, -28, -252]]: _add(f, e)
		if f >= 5: for e in [[300, -246, 0, 1, Person.TALK], [301, -243.6, 0, -1, Person.IDLE], [-300, -240, 1, 0, Person.IDLE], [-420, -236, -250, -236], [290, -230, 430, -230]]: _add(f, e)
	# the airport: aircraft crews outside, and passengers queueing, waiting and hurrying about in the terminal
	for e in [[-168, -236, -1, 0, Person.TALK], [-170.5, -236, 1, 0, Person.IDLE], [60, -228, 0, -1, Person.IDLE], [180, -222, 0, -1, Person.CROUCH], [-140, -196, 140, -196], [90, -200, 120, -236],
		[-9, -165.6, 0, -1, Person.IDLE], [-9, -164.2, 0, -1, Person.IDLE], [-6.4, -165.6, 0, -1, Person.IDLE], [-1.2, -165.6, 0, -1, Person.TALK], [1.4, -165.6, 0, -1, Person.IDLE], [1.4, -164.1, 0, -1, Person.IDLE], [6.6, -165.6, 0, -1, Person.IDLE],
		[-9, -172.6, 0, 1, Person.TALK], [-3.8, -172.6, 0, 1, Person.IDLE], [1.4, -172.6, 0, 1, Person.TALK], [6.6, -172.6, 0, 1, Person.IDLE],
		[-16, -159.5, -16, -176], [16, -177, 14.6, -159], [-20, -162.5, -34, -162.5], [19, -160, 36, -161.4]]: _add(7, e)

func tick(dt: float, here: Vector3) -> void:
	if all.is_empty(): setup()
	t -= dt
	var p := Vector2(here.x, here.z)
	if t <= 0.0:
		t = 0.6; near = all.filter(func(c): return c.a.distance_squared_to(p) < 36000.0 and here.y < c.h + 160.0)
	var night: bool = G.s.hour < 5.5 or G.s.hour > 22.0
	var now := fmod(Time.get_unix_time_from_system(), 86400.0)
	for c in near:
		if night and c.n % 3 != 0: continue
		var at: Vector2 = c.a; var yw: float = c.yaw; var an: int = c.anim
		if c.has("b"): # there, a short stop, and back again
			var L: float = c.a.distance_to(c.b); var go := L / 1.35; var cyc := fmod(now + c.n * 7.3, (go + 6.0) * 2.0); var back := cyc > go + 6.0
			var k := clampf(fmod(cyc, go + 6.0) / go, 0.0, 1.0)
			at = c.b.lerp(c.a, k) if back else c.a.lerp(c.b, k)
			var d: Vector2 = (c.a - c.b) if back else (c.b - c.a)
			yw = atan2(-d.x, -d.y); an = Person.WALK if k < 1.0 else Person.IDLE
		main._put_person(c.id, Vector3(at.x, c.h, at.y), yw, an, "", 0)
