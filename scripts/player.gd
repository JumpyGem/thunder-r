class_name Player
extends CharacterBody3D
## The person you control: walking, shooting, interacting, driving.

var main: Node
var cam: Camera3D
var view: Node3D
var gun: MeshInstance3D
var arms: MeshInstance3D
var shape: CollisionShape3D
var cap: CapsuleShape3D
var pitch := 0.0
var yaw := 0.0
var crouch := false
var prone := false
var peek := 0.0      # leaning: -1 left, 1 right
var held_c := 0.0
var dip := 0.0       # knees giving after a landing
var strafe := 0.0
## The small things others should see: which way you lean, whether you are reloading, and how high you look.
func manner() -> int: return (1 if peek > 0.4 else (2 if peek < -0.4 else 0)) + (4 if reload > 0 else 0) + clampi(roundi((pitch + 1.2) / 2.4 * 15.0), 0, 15) * 8
var anim := 0
var slot := 0
var weapon := ""
var mag := {}
var cool := 0.0
var reload := 0.0
var kick := 0.0
var swing := 0.0
var bob := 0.0
var aim := 0.0
var use := {}
var use_t := 0.0
var hold_t := 0.0
var e_was := false
var e_for := ""                # what E was pressed for
var guard_t := 0.0
var range_hits := 0
var veh: Vehicle = null
var seat := 0
var third := false
var chase := true          # outside view in vehicles, until C is pressed
var chase_yaw := 0.0
var idle := 9.0
var ride_t := 0.0
var hustle := 0.0
var heave := 0.0
var climb_from := Transform3D.IDENTITY   # where your eyes were when you began to climb in, seen from the machine
var lead := Vector2.ZERO
var used := 0.0
var sens := 0.0022
var ammo_dirty := 0.0
var speed_t := 0.0
var sus := {}
var flash: OmniLight3D
var torch: SpotLight3D
var mag_mi: MeshInstance3D
var slide_mi: MeshInstance3D      # slide or bolt
var blaze: MeshInstance3D         # muzzle flash
var shown := ""                   # which gun, paint and silencer is in our hands
var punch := Vector3.ZERO         # recoil spring: back, up, sideways
var punch_v := Vector3.ZERO
var lag := Vector2.ZERO           # the gun trails a little behind the eyes
var was_look := Vector2.ZERO
var cyc := 9.0                    # seconds since the last shot
var draw_t := 0.0
var left: MeshInstance3D
var re_step := 0
var roping := false
var rope_at := Vector3.ZERO
var air := 0.0
var step_d := 0.0
var snd: AudioStreamPlayer
var placed := false
var chase_q := Quaternion.IDENTITY
static var invert_y := true # pushing the mouse forward climbs, pulling it back goes down, the same as everywhere else
static var sim := true        # helicopters fly like the real thing, with no limits on the angle
var aim_q := Quaternion.IDENTITY     # where the pilot points the nose
var aim_still := 9.0
var hover := false                   # Shift: stops and holds still by itself
static var tilt := true       # helicopters lean the way the mouse is pushed
var tilt_stick := Vector2.ZERO        # that stick: x to the right, y nose up
static var simple := true    # the calmest way to fly: a gentle mouse, a marker that stays near the nose, and a speed that holds itself
static var easy := false     # the aircraft flies to where the mouse points
## How much the jet's gyro helps. 0 and 1 fly to where the mouse points. From 2 on the mouse moves the flaps themselves, so
## pulling up while on your side swings the nose sideways: 2 comes back to level when you let go, 3 only steadies it, 4 is off.
static var gyro := 3
const GYRO_SAYS := ["It flies to the gold ring and keeps itself level and safe.", "It flies to the gold ring, quicker and steeper.", "The mouse moves the flaps. Let go and it comes back to level.", "The mouse moves the flaps. It stays the way you leave it.", "Nothing helps you. Trim, stalls and all."]
var was_helped := false
var frame: Node3D            # stretches the gun and arms towards the edges, as if they were seen through a longer lens than the world is
var climb_out := false # just off the runway, and the pilot has not touched the stick yet
const GYROS := ["Full", "Strong", "Medium", "Light", "Off"]
static func set_gyro(n: int) -> void: gyro = clampi(n, 0, 4); easy = gyro < 2; simple = gyro == 0
var aim_d := Vector2.ZERO    # that direction: heading and climb
var aim_idle := 9.0
var settle := false    # Shift was pressed and the wings are still coming level
var free := false       # the view is unlocked: the mouse turns your head and the machine keeps going
var pit: Cockpit = null

func _ready() -> void:
	process_priority = 10 # after the vehicles have moved
	collision_layer = 2
	collision_mask = 1 | 8
	cap = CapsuleShape3D.new()
	cap.radius = 0.3; cap.height = 1.75
	shape = CollisionShape3D.new()
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50)
	cam = Camera3D.new()
	cam.fov = 75; cam.near = 0.05; cam.far = 7000
	cam.position.y = 1.62
	add_child(cam)
	cam.make_current()
	frame = Node3D.new(); cam.add_child(frame)
	view = Node3D.new()
	frame.add_child(view)
	gun = MeshInstance3D.new()
	gun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(gun)
	arms = MeshInstance3D.new() # hands and sleeves, hidden along with the gun
	arms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun.add_child(arms)
	for i in 3: # the magazine, the free hand and the slide move on their own
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gun.add_child(mi)
		if i == 0: mag_mi = mi
		elif i == 1: left = mi
		else: slide_mi = mi
	blaze = MeshInstance3D.new(); blaze.mesh = main.blaze_mesh(); blaze.visible = false; blaze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun.add_child(blaze)
	flash = OmniLight3D.new()
	flash.light_color = Color("ffd58a"); flash.omni_range = 7; flash.light_energy = 0
	flash.position = Vector3(0.2, -0.1, -0.9)
	cam.add_child(flash)
	torch = SpotLight3D.new()
	torch.spot_range = 45; torch.spot_angle = 28; torch.light_energy = 4; torch.visible = false
	cam.add_child(torch)
	snd = AudioStreamPlayer.new()
	snd.max_polyphony = 6
	snd.volume_db = -8
	add_child(snd)

func q() -> Dictionary: return G.m()
func ok() -> bool: return q().get("status", "ok") == "ok"

func equip(w: String) -> void:
	if not q().weapons.has(w): return
	if weapon != w: draw_t = 0.32
	weapon = w
	reload = 0
	shown = _look_of(w)
	var md: Dictionary = q().get("mods", {}).get(w, {})
	var fi: String = md.get("fin", ""); var sil: bool = md.get("sil", false)
	var sk := Person.skin_of(q().id)
	gun.mesh = Gunsmith.get_mesh(w, q().fac, "body", fi, sil)
	mag_mi.mesh = Gunsmith.get_mesh(w, q().fac, "mag", fi, sil)
	slide_mi.mesh = Gunsmith.get_mesh(w, q().fac, "slide", fi, sil); slide_mi.position = Vector3.ZERO
	arms.mesh = Gunsmith.get_arms(w, q().fac, sk, "body")
	left.mesh = Gunsmith.get_arms(w, q().fac, sk, "left")
	left.position = Vector3.ZERO; mag_mi.position = Vector3.ZERO; mag_mi.visible = not D.WEAPONS[w].get("single", false)
	if not mag.has(w): mag[w] = mini(D.WEAPONS[w].mag, q().weapons[w])

func _look_of(w: String) -> String: var md: Dictionary = q().get("mods", {}).get(w, {}); return "%s|%s|%s" % [w, md.get("fin", ""), md.get("sil", false)]
func quiet() -> bool: return q().get("mods", {}).get(weapon, {}).get("sil", false)

func slot_weapons(s: int) -> Array: return q().weapons.keys().filter(func(w): return D.WEAPONS[w].slot == s)

func push_stick(d: Vector2) -> void: lead = (lead + d).limit_length(1.0)

## Looks, aims or points the nose. d: radians, right and down.
func turn(d: Vector2) -> void:
	if veh and veh.kind == "jet" and seat == 0 and easy and not looking():
		if simple and not Pad.on: d *= 0.5
		if veh.on_ground and simple: return # nothing to point at until it is flying
		aim_d = Vector2(aim_d.x - d.x, clampf(aim_d.y - d.y, -_steep(), _steep())); aim_idle = 0.0; settle = false
	elif chopping():
		if _sighting(): yaw = clampf(yaw - d.x, -2.6, 2.6); pitch = clampf(pitch - d.y, -1.3, 1.3)
		else: heli_aim(d)
	elif veh and veh.kind == "heli" and tilt and seat == 0 and not _sighting(): push(d); idle = 0.0
	else:
		yaw -= d.x; idle = 0.0; pitch = clampf(pitch - d.y, -1.5, 1.5)
		if veh and veh.kind == "jet" and not third: yaw = clampf(yaw, -2.75, 2.75) # as far as a neck goes

func next_weapon(way: int) -> void:
	var all: Array = G.bar_of(q()).filter(func(w): return q().weapons.has(w))
	if all.is_empty(): all = q().weapons.keys()
	if all.size() > 0: equip(all[posmod(all.find(weapon) + way, all.size())])

## In charge of a machine's weapons: the driver, or the gunner next to them.
func armed() -> bool: return is_instance_valid(veh) and (seat == 0 and Arsenal.has(veh.model) or seat == 1 and Duo.GUNNER.has(veh.model))

func _unhandled_input(e: InputEvent) -> void:
	if main.hud.busy(): return
	if e.is_action_pressed("mark") and ok() and not e.is_echo(): main.duo.point(); return
	if e.is_action_pressed("swap") and veh and seat == 0 and not e.is_echo(): G.act("swap", {"vel": veh.velocity}); return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if veh and veh.kind == "jet" and seat == 0 and not easy and not looking(): push_stick(e.relative * 0.006)
		else: turn(e.relative * sens * (cam.fov / 75.0))
	if e.is_action_pressed("freelook") and veh and seat == 0 and not e.is_echo(): unlock(); return
	if e.is_action_pressed("use"): _tap()
	if e.is_action_pressed("squad") and ok(): main.hud.squad = not main.hud.squad; return
	if main.hud.squad and e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_6: _command(e.physical_keycode - KEY_1); return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
		var n: int = e.physical_keycode - KEY_1
		if armed():
			if n < 3: ars.pick(n)
		else: use_slot(n)
		return
	if e is InputEventMouseButton and e.pressed and not veh and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		next_weapon(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	if e.is_action_pressed("reload"):
		if veh: main.hud.next_track()
		elif weapon != "" and D.WEAPONS[weapon].mag > 0 and reload <= 0 and mag[weapon] < D.WEAPONS[weapon].mag and q().weapons[weapon] > mag[weapon]: reload = D.WEAPONS[weapon].reload; re_step = 0
	if e.is_action_pressed("crouch") and not veh:
		if prone: prone = false; crouch = true
		else: crouch = not crouch
	if e.is_action_pressed("prone") and not e.is_echo() and not veh and ok() and is_on_floor(): prone = not prone; crouch = false
	if e.is_action_pressed("tower") and veh and seat == 0: main.atc.call_tower()
	if e.is_action_pressed("field") and veh and seat == 0: main.atc.next_tower()
	if veh and veh.kind == "jet" and seat == 0:
		var said := veh.next_flap() if e.is_action_pressed("torch") else (veh.toggle_gear() if e.is_action_pressed("grenade") else "")
		if said != "": main.hud.note(said); veh.air.man = true
	elif e.is_action_pressed("torch"): torch.visible = not torch.visible
	if e.is_action_pressed("camera"):
		third = not third
		if veh: chase = third
	if e.is_action_pressed("bandage"): G.act("bandage")
	if e.is_action_pressed("grenade") and not veh: throw()

func throw() -> void:
	if not ok() or veh: return
	if q().items.get("Grenade", 0) <= 0: main.hud.note("You have no grenades. The armoury and gun shops have them."); return
	G.act("grenade", {"pos": cam.global_position - cam.global_basis.z * 0.6, "vel": -cam.global_basis.z * 15.0 + Vector3(0, 3.5, 0) + velocity * 0.5})

func use_slot(i: int) -> void:
	var it: String = G.bar_of(q())[i]
	if it == "" or it == "-": main.hud.note("Slot %d is empty. Press I to put something there." % (i + 1)); return
	use_item(it)

## Holds a weapon, or uses whatever else this is.
func use_item(it: String) -> void:
	if D.WEAPONS.has(it): equip(it); return
	if q().items.get(it, 0) <= 0: main.hud.note("You have run out of that."); return
	if it == "Grenade": throw()
	elif it == "Bandage": G.act("bandage")
	elif it == "Repair kit": main.hud.note("Sit in the damaged vehicle, stop, and hold E to repair it.")
	elif D.FURNISHINGS.has(it): var d := -global_basis.z; G.act("furnish", {"item": it, "pos": global_position + Vector3(d.x, 0, d.z) * 1.6, "yaw": rotation.y}); main.hud.note("%s placed. Pick it up again from your inventory." % it)
	elif D.ITEMS[it].has("food"): G.act("eat", {"item": it})

## Squad orders go to the spot, or the person, in the middle of the screen.
func _command(i: int) -> void:
	main.hud.squad = false
	var d := {"o": ["call", "follow", "hold", "attack", "back", "dismiss"][i]}
	if i in [2, 3]:
		var a := cam.global_position; var v := -cam.global_basis.z
		var pr := PhysicsRayQueryParameters3D.create(a, a + v * 300.0, 1 | 4 | 8); pr.collide_with_areas = true
		pr.exclude = [get_rid()] if not veh else [get_rid(), veh.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(pr)
		d.pos = h.position if h else a + Vector3(v.x, 0, v.z).normalized() * 90.0
		if h and h.collider.has_meta("person"): d.foe = h.collider.get_meta("person")
	G.act("squad", d)

func _play(k: String, db := -8.0) -> void:
	snd.stream = Sfx.get_sound(k)
	snd.volume_db = db
	snd.bus = Prefs.bus(k)
	snd.play()

func spawn() -> void:
	var m := q()
	var p: Vector3 = m.pos if m.pos != Vector3.ZERO else G.bed_of(m)
	yaw = m.get("yaw", 0.0)
	teleport(p)
	var w: Array = m.weapons.keys()
	if w.size() > 0: equip(w[0])

func teleport(p: Vector3) -> void:
	if veh: leave()
	global_position = p + Vector3(0, 0.15, 0)
	velocity = Vector3.ZERO
	main.terrain.focus = p
	main.scenery.focus = p
	placed = false

func _physics_process(dt: float) -> void:
	if not G.online or q().is_empty(): return
	if not placed:
		main.scenery.hurry = true
		main.terrain.focus = global_position
		main.scenery.focus = global_position
		var smp := W.sample(Vector2(global_position.x, global_position.z))
		var si := int(smp.w)
		if main.terrain.loaded(global_position) and (si < 0 or main.scenery.live.has(si)):
			placed = true; main.scenery.hurry = false
			if global_position.y < smp.x: global_position.y = smp.x + 0.1
		return
	var typing: bool = main.hud.busy()
	cool -= dt
	if ammo_dirty > 0:
		ammo_dirty -= dt
		if ammo_dirty <= 0 and weapon != "": G.act("ammo", {"w": weapon, "n": q().weapons[weapon]})
	if veh:
		if not is_instance_valid(veh): veh = null
		else: _ride(dt, typing); _look(dt); _scan_use(dt, typing); return
	rotation.y = yaw
	var iv := Vector2.ZERO if typing or not ok() and q().status == "down" else Input.get_vector("left", "right", "fwd", "back")
	if q().status == "down": anim = 4; iv = Vector2.ZERO; prone = false
	held_c = held_c + dt if Input.is_action_pressed("crouch") and not typing else 0.0
	if held_c > 0.45 and not prone and is_on_floor(): prone = true; crouch = false
	if swimming_deep(): prone = false
	var side := 0.0
	if Input.is_action_pressed("look") and not typing and ok() and not chute: side = signf(iv.x) if absf(iv.x) > 0.3 else 0.0; iv.x = 0.0
	if side != 0.0: # not through a wall
		var room := _ray(global_position + Vector3(0, cam.position.y, 0), global_basis.x * side, 0.62)
		if room: side *= clampf((global_position + Vector3(0, cam.position.y, 0)).distance_to(room.position) - 0.22, 0.0, 0.4) / 0.4
	peek = lerpf(peek, side, 1.0 - exp(-dt * 9.0)); if absf(peek) < 0.002: peek = 0.0
	var tired: bool = q().rest < 12 or q().food < 5
	var run: bool = Input.is_action_pressed("run") and iv.y < -0.1 and not crouch and not prone and not tired and absf(peek) < 0.3 and aim < 0.3
	var sp := 6.6 if run else (0.95 if prone else 1.9 if crouch else (2.4 if aim > 0.5 else 3.7))
	if tired: sp *= 0.75
	var gh := W.height(Vector2(global_position.x, global_position.z))
	var swim: bool = gh < -1.2 and global_position.y < -0.9
	if swim: sp = 2.4
	var dir := (basis * Vector3(iv.x, 0, iv.y)).normalized() * minf(1, iv.length())
	var on := is_on_floor()
	var rate := 11.0 if on or swim else 2.5
	velocity.x = lerpf(velocity.x, dir.x * sp, minf(1, rate * dt))
	velocity.z = lerpf(velocity.z, dir.z * sp, minf(1, rate * dt))
	if swim:
		velocity.y = lerpf(velocity.y, clampf((-1.25 - global_position.y) * 3, -2, 2), dt * 4)
	elif on:
		if air > 0.9 and velocity.y > -1: _fall()
		if air > 0.12: dip = clampf(air, 0.2, 1.0)
		air = 0
		if Input.is_action_just_pressed("jump") and not typing and ok():
			if prone: prone = false; crouch = true
			else: velocity.y = 4.4; crouch = false
	else:
		velocity.y = maxf(velocity.y - 12.5 * dt, -52.0)
		if jumper and not chute and (global_position.y - gh < 120.0 or Input.is_action_just_pressed("jump") and not typing): chute = true; _play("swing", -8)
		if chute:
			velocity.y = lerpf(velocity.y, -5.2, minf(1, dt * 2.2)); air = 0.0
			var want := -basis.z * 6.5 + dir * 4.0
			velocity.x = lerpf(velocity.x, want.x, minf(1, dt * 0.9)); velocity.z = lerpf(velocity.z, want.z, minf(1, dt * 0.9))
		else: air = maxf(air, -velocity.y / 14.0)
	if (on or swim) and jumper: jumper = false; chute = false; air = 0.0
	if chute != is_instance_valid(sail):
		if chute: sail = MeshInstance3D.new(); sail.mesh = Person.canopy(q().fac); add_child(sail)
		else: sail.queue_free(); sail = null
	_climb(dir)
	move_and_slide()
	if global_position.y < gh - 1.5: global_position.y = gh + 0.2; velocity.y = 0
	if q().status == "jail": _cell()
	var fl := Vector2(velocity.x, velocity.z).length()
	if q().status != "down": anim = 12 if chute else 6 if swim else Person.JUMP if not on and air_t > 0.12 else (Person.PRONE if prone else 5 if crouch else (2 if fl > 4.6 else (1 if fl > 0.6 else (3 if aim > 0.5 else 0))))
	if main.fun.dancing: anim = Person.DANCE
	air_t = 0.0 if on or swim else air_t + dt; dip = move_toward(dip, 0.0, dt * 3.2); strafe = lerpf(strafe, iv.x * minf(fl / 3.0, 1.0), 1.0 - exp(-dt * 8.0))
	step_d += fl * dt
	if on and step_d > (2.3 if run else 1.7): step_d = 0; _play("step", -26 if crouch or prone else -17)
	bob += fl * dt * (3.2 if prone else 1.9)
	var h := 0.45 if q().status == "down" else (0.40 if prone else 1.02 if crouch else 1.62)
	cap.height = 0.62 if prone else 1.15 if crouch else 1.75
	shape.position.y = cap.height / 2
	cam.position = cam.position.lerp(Vector3(sin(bob) * (0.035 if prone else 0.018) + peek * (0.22 if prone else 0.40), h + absf(cos(bob)) * (0.012 if prone else 0.03) - absf(peek) * 0.07 - sin(dip * PI) * 0.10, 0) if not main.fun.dancing else Vector3(0, 2.1, 0) + Basis(Vector3.RIGHT, pitch) * Vector3(0, 0.1, 3.4), minf(1, dt * 12))
	_look(dt)
	_weapon(dt, typing or run or swim)
	_scan_use(dt, typing)

var air_t := 0.0
func swimming_deep() -> bool: return W.height(Vector2(global_position.x, global_position.z)) < -0.5 and global_position.y < 0.0
func _fall() -> void: G.act("hit", {"target": G.me, "dmg": (air - 0.9) * 90})

## Step up small ledges such as doorsteps and kerbs.
func _climb(dir: Vector3) -> void:
	if not is_on_floor() or dir.length() < 0.1: return
	var mv := dir.normalized() * 0.12
	if not test_move(global_transform, mv): return
	var t := global_transform.translated(Vector3(0, 0.42, 0))
	if test_move(global_transform, Vector3(0, 0.42, 0)) or test_move(t, mv): return
	global_position += Vector3(0, 0.2, 0) + mv * 0.3

func _cell() -> void:
	var p: Dictionary = W.nearest_point(["cell"], global_position, 40)
	if p.is_empty(): return
	var s: Dictionary = W.sites[p.site]
	var t := W.building_xf(s, s.buildings[p.b])
	var l := t.affine_inverse() * global_position
	var c := t.affine_inverse() * p.pos as Vector3
	if s.buildings[p.b].type == "brig": l.x = clampf(l.x, c.x - 1.95, c.x + 1.95); l.z = clampf(l.z, -4.1, -1.05)
	else: l.x = clampf(l.x, -7.0, -2.4); l.z = clampf(l.z, -4.5, -1.4)
	global_position = t * l

func _look(dt: float) -> void:
	kick = lerpf(kick, 0, minf(1, dt * 9))
	flash.light_energy = maxf(0, flash.light_energy - dt * 60)
	if veh: return
	cam.rotation = Vector3(pitch + kick * 0.02, 0, -peek * 0.24 - strafe * 0.012 + (sin(bob) * 0.012 if prone else 0.0))

# ------------------------------------------------------------ weapons
func _weapon(dt: float, blocked: bool) -> void:
	if weapon == "" or not q().weapons.has(weapon):
		gun.visible = false
		if q().weapons.size() > 0: equip(q().weapons.keys()[0])
		return
	if shown != _look_of(weapon): equip(weapon) # new paint
	var w: Dictionary = D.WEAPONS[weapon]
	var can := ok() and not blocked and draw_t <= 0.12
	gun.visible = ok() and not (aim > 0.9 and w.get("scope", false))
	var want := 1.0 if Input.is_action_pressed("aim") and can and w.slot != 2 and reload <= 0 else 0.0
	aim = move_toward(aim, want, dt * 6)
	cam.fov = lerpf(75.0, w.zoom, aim); Look.zoomed(cam.fov, main.scenery)
	swing = maxf(0, swing - dt * 2.6); var lens := lerpf(1.30, 1.0, aim); frame.scale = Vector3(lens, lens, 1.0)
	var hip: Vector3 = Gunsmith.HIP[weapon] + (Vector3(-0.008, 0.022, 0.0) if w.slot != 2 else Vector3.ZERO)
	var ads := Vector3(0, -Gunsmith.SIGHT[weapon][0], Gunsmith.SIGHT[weapon][1])
	view.position = hip.lerp(ads, aim) + Vector3(sin(bob) * 0.008, absf(cos(bob)) * 0.008, 0) * (1.0 - aim * 0.7)
	view.rotation = Vector3(0.0 if w.slot != 2 else 1.1, 0, 0)
	_feel(dt, w)
	if w.slot == 2: view.rotation += Vector3(-sin(swing * PI) * 1.4, sin(swing * PI) * 1.1, 0)
	if reload > 0:
		reload -= dt
		_reload_pose(clampf(1.0 - reload / w.reload, 0, 1))
		if reload <= 0: mag[weapon] = mini(w.mag, q().weapons[weapon])
		return
	hustle = lerpf(hustle, 1.0 if anim == 2 else 0.0, 1.0 - exp(-dt * 9.0))
	if hustle > 0.01: # running: the gun comes across the body and swings with the arms
		view.position += Vector3(-0.05 + sin(bob) * 0.030, -0.05 + absf(cos(bob)) * 0.022, 0.03) * hustle; view.rotation += Vector3(-0.22 + sin(bob * 2.0) * 0.03, 0.55 + sin(bob) * 0.06, 0.20 + sin(bob) * 0.05) * hustle * (0.55 if w.slot != 0 else 1.0)
	var fly := clampf(velocity.y / 5.0, -1.0, 1.0) if air_t > 0.05 else 0.0; heave = lerpf(heave, fly, 1.0 - exp(-dt * 10.0))
	view.position.y += (-heave * 0.030 - sin(dip * PI) * 0.045) * (1.0 - aim * 0.6); view.rotation.x += (heave * 0.10 - sin(dip * PI) * 0.09) * (1.0 - aim * 0.6)
	view.position += Vector3(-strafe * 0.010, 0, 0) * (1.0 - aim); view.rotation.z -= (strafe * 0.05 + peek * 0.10) * (1.0 - aim)
	if not can or cool > 0: return
	if not (Input.is_action_pressed("fire") if w.auto else Input.is_action_just_pressed("fire")): return
	cool = 60.0 / w.rpm
	if w.slot == 2:
		swing = 1.0; _play("swing")
		var hit := _ray(cam.global_position, -cam.global_basis.z, 2.4)
		if hit: _landed(hit, w.dmg)
		return
	if mag[weapon] <= 0: _play("click"); cool = 0.3; return
	mag[weapon] -= 1
	q().weapons[weapon] = maxi(0, q().weapons[weapon] - 1)
	ammo_dirty = 1.0
	var sprd: float = deg_to_rad(w.spread) * (1.0 if aim > 0.8 else 3.2) * (1.6 if anim in [1, 2] or prone and Vector2(velocity.x, velocity.z).length() > 0.4 else 1.0) * (0.5 if prone else 0.7 if crouch else 1.0)
	var hush := quiet()
	for i in w.get("pellets", 1):
		var sp := sprd if not w.has("pellets") else deg_to_rad(2.4 if aim > 0.8 else 3.4)
		var d := (-cam.global_basis.z).rotated(cam.global_basis.x, randfn(0, sp * 0.5)).rotated(Vector3.UP, randfn(0, sp * 0.5))
		main.bullet(cam.global_position, d * w.v, w.dmg * (0.92 if hush else 1.0), true)
		if i > 0: continue
		var snm: String = "silenced" if hush else w.get("snd", "pistol" if w.slot == 1 else "rifle")
		_play(snm, -6)
		main.send_shot(cam.global_position + d * 0.8, cam.global_position + d * 220, snm)
	cyc = 0.0
	var pw: float = w.rec * (0.55 if aim > 0.8 else 1.0) * (0.85 if hush else 1.0)
	punch_v += Vector3(0.5 + pw * 0.42, 1.0 + pw * 1.5, randf_range(-1, 1) * pw * 0.8)
	if not hush: _blaze(1.7 if w.get("snd", "") in ["shotgun", "heavy", "magnum"] else 1.0)
	if not (w.get("scope", false) and w.get("single", false)): _case(w)
	elif weapon == "M24": get_tree().create_timer(0.55).timeout.connect(func(): if weapon == "M24" and gun.visible: _case(w))
	flash.light_energy = 5 if not hush else 0.4
	kick = minf(kick + w.rec, 5)
	pitch = clampf(pitch + deg_to_rad(w.rec) * (0.5 if aim > 0.8 else 0.8) * (0.45 if prone else 0.7 if crouch else 1.0), -1.5, 1.5)
	yaw += deg_to_rad(randf_range(-0.4, 0.4) * w.rec)

## Weight: the gun springs back when fired, trails behind quick turns, breathes, and comes up from below when drawn.
func _feel(dt: float, w: Dictionary) -> void:
	for i in 2: # two small steps keep the spring steady at low frame rates
		var h := minf(dt, 0.05) / 2.0
		punch_v += (-punch * 260.0 - punch_v * 21.0) * h
		punch += punch_v * h
	var look := Vector2(yaw, pitch)
	var turn := Vector2(angle_difference(was_look.x, look.x), look.y - was_look.y) / maxf(dt, 0.001)
	was_look = look
	lag = lag.lerp((turn * 0.012).limit_length(0.05), 1.0 - exp(-dt * 11.0))
	draw_t = maxf(0.0, draw_t - dt)
	var free := 1.0 - aim * 0.75
	var t := Time.get_ticks_msec() / 1000.0
	view.position += Vector3(lag.x * 0.35 * free, -lag.y * 0.3 * free + sin(t * 1.5) * 0.0016 * free, punch.x * 0.32)
	view.rotation += Vector3(punch.y * 0.42 * (0.45 if aim > 0.8 else 1.0) - lag.y * free, lag.x * free + sin(t * 0.9) * 0.002 * free, punch.z * 0.25 + lag.x * 1.2 * free)
	var up := draw_t / 0.32
	view.position.y -= up * up * 0.22; view.rotation.x -= up * 0.6
	# the slide or bolt runs back and forward again
	cyc += dt
	var far: float = Gunsmith.TRAVEL.get(weapon, 0.0)
	var a := cyc / 0.055
	var back := clampf(a, 0, 1) - clampf(a - 1.0, 0, 1)
	if weapon == "M24": back = smoothstep(0.35, 0.55, cyc) - smoothstep(0.7, 0.95, cyc); view.rotation.z += back * 0.1 * (1.0 - aim)
	if weapon == "M1014": back = smoothstep(0.05, 0.14, cyc) - smoothstep(0.15, 0.27, cyc) # pumped by the left hand
	if w.mag > 0 and mag.get(weapon, 1) <= 0 and w.slot == 1 and reload <= 0: back = clampf(a, 0, 1) # locks open when empty
	slide_mi.position.z = far * back
	if weapon == "M1014" and reload <= 0: left.position.z = far * back
	if blaze.visible and cyc > 0.035: blaze.visible = false

func _blaze(k: float) -> void:
	var m: Array = Gunsmith.MUZ[weapon]
	blaze.position = Vector3(0, m[1], m[0] - 0.01); blaze.rotation.z = randf() * TAU; blaze.scale = Vector3(1, 1, randf_range(0.8, 1.25)) * k * randf_range(0.85, 1.15); blaze.visible = true

## A spent case spins out to the right.
func _case(w: Dictionary) -> void:
	if third or veh: return
	var n := MeshInstance3D.new(); n.mesh = main.case_mesh(w.get("snd", "") == "shotgun"); n.scale = Vector3.ONE * (1.7 if w.get("snd", "") == "heavy" else (0.7 if w.slot == 1 or w.get("snd", "") == "smg" else 1.0))
	main.add_child(n)
	var b := cam.global_basis
	n.global_position = view.global_position + b.x * 0.03 + b.y * 0.03 + b.z * 0.02; n.global_basis = b.scaled(n.scale)
	var st := {"v": velocity + b.x * randf_range(1.6, 2.4) + b.y * randf_range(1.2, 2.0) + b.z * randf_range(0.0, 0.6), "l": 1.1, "s": Vector3(randf(), randf(), randf()) * 24.0}
	main.tmp.append({"node": n, "t": 1.1, "fn": func(x, t):
		var h: float = st.l - t; st.l = t
		st.v.y -= 9.8 * h; x.global_position += st.v * h; x.rotation += st.s * h})

## Hands and magazine during a reload. u runs from 0 to 1.
func _reload_pose(u: float) -> void:
	var up := smoothstep(0.0, 0.13, u) * (1.0 - smoothstep(0.86, 1.0, u))
	var pistol: bool = D.WEAPONS[weapon].slot == 1
	var hold: Vector3 = Gunsmith.MAG[weapon] - Gunsmith.rest(weapon)
	var away := Vector3(-0.13, -0.36, 0.1) if weapon != "P90" else Vector3(-0.26, -0.20, -0.06)
	var step := 0
	if D.WEAPONS[weapon].get("single", false): # rounds go in one at a time from above
		view.position += Vector3(-0.02, -0.01, 0.0) * up
		view.rotation += Vector3(0.12, 0.12, -0.3) * up
		var side := Vector3(-0.1, 0.02, 0.02)
		var c := (u - 0.14) / 0.7 * 4.0
		if c < 0: left.position = (hold + side + away).lerp(Vector3.ZERO, 1.0 - smoothstep(0.02, 0.14, u))
		elif c < 4:
			var k := fmod(c, 1.0)
			step = 1 + int(c) * 2 + int(k > 0.6)
			var at := away.lerp(Vector3.ZERO, smoothstep(0.0, 0.45, k) - smoothstep(0.7, 1.0, k))
			left.position = hold + side + at
			mag_mi.visible = k < 0.62
			mag_mi.position = (Vector3(-0.045, 0.035, 0) if weapon == "M24" else Vector3(-0.02, -0.05, 0.05)).lerp(Vector3(0, 0, 0), smoothstep(0.42, 0.6, k)) + at
		else: mag_mi.visible = false; left.position = (hold + side + away).lerp(Vector3.ZERO, smoothstep(0.84, 0.97, u))
	else:
		view.position += Vector3(-0.03, 0.055 if not pistol else 0.05, 0.02) * up
		view.rotation += Vector3(0.3, 0.12, -0.5) * up
		var out := smoothstep(0.24, 0.38, u) - smoothstep(0.46, 0.64, u)
		mag_mi.position = away * out
		left.position = hold * (smoothstep(0.06, 0.2, u) - smoothstep(0.74, 0.9, u)) + away * out
		view.position.y += 0.014 * exp(-pow((u - 0.66) * 38.0, 2)) # the new magazine is pushed home
		step = int(u > 0.24) + int(u > 0.62)
	if step != re_step:
		re_step = step
		if step > 0: _play("click" if D.WEAPONS[weapon].get("single", false) or step == 1 else "reload")
	if u >= 1.0: left.position = Vector3.ZERO; mag_mi.position = Vector3.ZERO; mag_mi.visible = not D.WEAPONS[weapon].get("single", false); re_step = 0

func _ray(a: Vector3, d: Vector3, l: float) -> Dictionary:
	var p := PhysicsRayQueryParameters3D.create(a, a + d * l, 1 | 4 | 8)
	p.collide_with_areas = true
	p.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(p)

func _landed(hit: Dictionary, dmg: float) -> void:
	var c: Object = hit.collider
	if c.has_meta("person"):
		var head: bool = hit.position.y - c.global_position.y > 1.5
		G.act("hit", {"target": c.get_meta("person"), "dmg": dmg * (2.2 if head else 1.0)})
		main.hud.hitmark = 0.2
		_play("hit", -14)
	elif c.has_meta("vehicle"): G.act("hit", {"veh": c.get_meta("vehicle"), "dmg": dmg * 0.35 * (D.WEAPONS[weapon].get("armour", 1.0) if weapon != "" and not veh else 1.0)})
	else:
		main.puff(hit.position, hit.normal)
		if not q().job.is_empty() and q().job.steps[q().job.step].k == "range":
			for t in main.range_targets(q().fac):
				if t.distance_to(hit.position) < 0.75:
					range_hits += 1
					main.hud.hitmark = 0.2
					_play("hit", -14)
					if range_hits >= 10: range_hits = 0; G.act("step")
					break

# ------------------------------------------------------------ vehicles
func enter(v: Vehicle, st: int) -> void:
	veh = v; jumper = false; chute = false
	if is_instance_valid(sail): sail.queue_free()
	sail = null
	seat = st
	shape.disabled = true
	v.driven = st == 0
	v.t_pos = v.global_position
	v.speed = 0; v.throttle = 0; v.air = {}; v.crash = 0.0; v.spin = 0.0; v.vy = 0.0
	lead = Vector2.ZERO; tilt_stick = Vector2.ZERO; hover = false; aim_still = 9.0
	if v.kind == "heli" and v.global_position.y - v.ground(v.global_position) + v.foot < 2.0: v.velocity = Vector3.ZERO; v.basis = Basis(Vector3.UP, v._yaw()) # stands on its wheels, ready to go
	aim_q = v.global_basis.get_rotation_quaternion(); chase_q = aim_q; v.tipping = Vector3.ZERO
	yaw = 0; pitch = 0; free = false
	gun.visible = false
	cam.fov = 78
	third = chase
	ars.p = self; ars.enter(v)
	aim_d = Vector2(v._yaw(), 0); aim_idle = 9.0; was_helped = false; climb_out = false
	if v.kind == "jet" and st == 0: main.hud.note("Gyro: %s.  Press N to change it." % GYROS[gyro])
	chase_yaw = v._yaw(); idle = 9.0; ride_t = 0.0; prone = false; peek = 0.0; climb_from = v.global_transform.affine_inverse() * cam.global_transform

var ars := Arsenal.new()
var lean := Vector2.ZERO
var jumper := false   # left an aircraft in the air
var chute := false
var sail: MeshInstance3D
func leave() -> void:
	if veh == null: return
	veh.driven = false
	if veh.parts.has("glass"): veh.parts.glass.visible = true
	for x in ["canopy", "mid", "seat0", "seat1"]: if veh.parts.has(x): veh.parts[x].visible = true
	if is_instance_valid(pit): pit.queue_free()
	pit = null
	var z: Vector3 = veh.spec.size
	var side := -veh.global_basis.x * (minf(z.x, 4.0) / 2 + 0.9)
	var p := veh.global_position + side
	var h := W.height(Vector2(p.x, p.z))
	p.y = maxf(p.y, h) + 0.2
	yaw = veh._yaw()
	var out := veh.velocity if veh.velocity.length() > veh.tv.length() or seat == 0 else veh.tv
	velocity = out * 0.4
	jumper = p.y - h > 14.0 and veh.kind in ["heli", "jet"]; chute = false; air = 0.0
	if jumper: velocity = out.limit_length(45.0) * 0.7
	veh = null
	shape.disabled = false
	global_position = p
	cam.top_level = false
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = 75

## Looking around instead of steering. Passengers always can.
func looking() -> bool: return seat > 0 or free or Input.is_action_pressed("look") or Pad.on and Input.is_action_pressed("aim")
func unlock() -> void:
	if veh.kind == "tank": return # its view already turns freely
	free = not free; idle = 0.0
	main.hud.note(Pad.words("Look around freely. Press L to face forward again." if free else "Facing forward."))
## Holding the right mouse button (or Alt) in a helicopter: the mouse moves the gun sight and the helicopter keeps doing what it was doing.
func _sighting() -> bool: return free or Input.is_action_pressed("look") or Input.is_action_pressed("aim")
func chopping() -> bool: return veh != null and veh.kind == "heli" and seat == 0 and sim and tilt
func heli_aim(d: Vector2) -> void:
	aim_q = Chopper.aim(aim_q, d); aim_still = 0.0; idle = 0.0
	if hover and absf(asin(clampf(Basis(aim_q).z.y, -1, 1))) > 0.3: hover = false # tilting it on purpose takes over again

func _chop(typing: bool, dt: float) -> Dictionary:
	aim_still += dt
	var c := {"keys": Vector2.ZERO, "tail": 0.0, "up": 0.0, "sight": _sighting(), "hover": false}
	if not typing:
		c.keys = Vector2(Input.get_axis("left", "right"), Input.get_axis("fwd", "back")); c.up = Input.get_axis("crouch", "jump")
		c.tail = float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))
		if Input.is_action_just_pressed("run") and not veh.on_ground:
			hover = not hover
			if hover: aim_q = Quaternion(Vector3.UP, Chopper.heading(veh.global_basis))
	if c.keys != Vector2.ZERO or veh.on_ground: hover = false
	var body := veh.global_basis.get_rotation_quaternion()
	if veh.on_ground:
		if aim_still > 0.4: aim_q = aim_q.slerp(Quaternion(Vector3.UP, Chopper.heading(veh.global_basis)), minf(1, dt * 4))
	elif c.keys.y != 0.0 or c.sight: aim_q = aim_q.slerp(body, 1.0 - exp(-dt * 14.0)) if not c.sight or c.keys != Vector2.ZERO else aim_q # the marker comes along with the nose
	elif c.tail != 0.0: aim_q = (Quaternion(Vector3.UP, c.tail * dt * 1.1) * aim_q).normalized()
	if c.keys == Vector2.ZERO and not c.sight: aim_q = Chopper.level(aim_q, aim_still, dt)
	var lead_by := (-Basis(aim_q).z).angle_to(-veh.global_basis.z) # the marker waits for a slow helicopter, so it can be pulled right round a loop
	if lead_by > 1.5: aim_q = (Quaternion(-Basis(aim_q).z, (-Basis(aim_q).z).slerp(-veh.global_basis.z, (lead_by - 1.5) / lead_by).normalized()) * aim_q).normalized()
	c.aim = aim_q; c.aim_f = -Basis(aim_q).z; c.hover = hover
	return c

## Pulling the mouse back puts the nose down, pushing it forward brings it up.
func push(d: Vector2) -> void: tilt_stick = (tilt_stick + Vector2(d.x, -d.y) * 1.5).limit_length(1.0)

func _steep() -> float: return 0.6 if simple else 0.7 if veh.spec.has("cargo") else 1.05 # how sharply easy flying may climb or dive

func _ease(x: float) -> float: return signf(x) * pow(maxf(0.0, (absf(x) - 0.08) / 0.92), 1.25) # gentle near the middle

func _ride(dt: float, typing: bool) -> void:
	var v: Dictionary = G.s.vehicles.get(veh.vid, {})
	if v.is_empty(): leave(); return
	if seat == 0 and main.fun.held(): veh.velocity = Vector3.ZERO; veh.speed = 0.0; _view(dt); return # waiting for the start
	if seat == 0:
		var i := {"throttle": 0.0, "steer": 0.0, "up": 0.0, "brake": false, "mx": lead.x, "my": lead.y}
		if invert_y: i.my = -lead.y
		i.gyro = gyro
		if not typing:
			i.throttle = Input.get_axis("back", "fwd"); i.steer = Input.get_axis("right", "left")
			if veh.kind == "jet":
				if not veh.on_ground: # A and D roll in the air and steer on the ground. The arrows work the tail.
					i.roll = -i.steer; i.mx = clampf(i.mx + i.roll, -1, 1)
					i.steer = float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))
				i.my = clampf(i.my + (float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP))) * (-1.0 if invert_y else 1.0), -1, 1)
			i.up = Input.get_axis("crouch", "jump"); i.brake = Input.is_action_pressed("jump")
		if veh.kind == "jet" and not typing and Input.is_action_just_pressed("gyro") and not main.fun.lesson(): # round the stages while flying
			set_gyro(posmod(gyro + 1, 5)); aim_d = Vector2(veh._yaw(), clampf(asin(clampf(-veh.global_basis.z.y, -1, 1)), -_steep(), _steep())); lead = Vector2.ZERO; main.hud.note("Gyro: %s.  %s" % [GYROS[gyro], GYRO_SAYS[gyro]])
		if veh.kind == "jet" and not easy:
			if absf(i.my) > 0.03 or absf(i.mx) > 0.03 or absf(i.throttle) > 0.1: aim_idle = 0.0
			if veh.on_ground: climb_out = veh.speed > 25.0 and i.throttle > -0.1 and gyro < 4
			elif lead.length() > 0.12 or absf(i.get("roll", 0.0)) > 0.05 or i.throttle < -0.1 or veh.global_position.y - W.height(Vector2(veh.global_position.x, veh.global_position.z)) > 90.0: climb_out = false # yours from here
		# with some gyro left, it still takes off by itself, and lands by itself when the tower has cleared you and you let go
		var helped: bool = veh.kind == "jet" and not easy and gyro < 4 and (veh.on_ground or climb_out or main.atc.veh == veh and main.atc.state == "final" and aim_idle > 2.0)
		if veh.kind == "jet" and not easy and not veh.on_ground and not veh.air.is_empty(): veh.air["flown"] = true; if gyro < 4: FlyHelp.wheels(veh, main.atc.veh == veh and main.atc.state == "final")
		if helped and not was_helped and not climb_out: aim_d = Vector2(veh._yaw(), clampf(veh.velocity.y / maxf(veh.velocity.length(), 1.0), -0.5, 0.5))
		was_helped = helped
		if helped:
			aim_idle += dt
			i = FlyHelp.fly(veh, aim_d, aim_idle, i, main.atc, dt); aim_d = i.aim
		elif veh.kind == "jet" and not easy: aim_idle += dt
		if veh.kind == "jet" and easy:
			aim_idle += dt
			var ky := Vector2.ZERO
			if absf(i.get("roll", 0.0)) > 0.05: aim_idle = 0.0
			if not typing: ky += Vector2(float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT)), float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN)))
			if typing: ky = Vector2.ZERO
			if ky != Vector2.ZERO: aim_d += ky * dt * (0.7 if veh.spec.has("cargo") else 0.8 if simple else 1.5); aim_d.y = clampf(aim_d.y, -_steep(), _steep()); aim_idle = 0.0
			i.shoot = not typing and not main.hud.busy() and (Input.is_action_pressed("fire") or Input.is_action_pressed("aim") and not Pad.on)
			i.simple = simple
			if not typing and Input.is_action_just_pressed("run") and not veh.on_ground: # Shift: straight and level, whatever was going on
				aim_d = Vector2(veh._yaw(), 0.0); aim_idle = 0.0; settle = true; main.hud.note("Flying straight and level.")
			if settle: # straight on from wherever it points once the wings are level
				if aim_idle < 0.001 and aim_d.y != 0.0 or veh.on_ground or absf(i.get("roll", 0.0)) > 0.05: settle = false
				elif absf(veh.global_basis.x.y) < 0.05: settle = false
				else: aim_d.x = atan2(-veh.velocity.x, -veh.velocity.z)
			elif simple and aim_idle > 0.7 and absf(aim_d.y) < 0.12 and not veh.on_ground and absf(i.get("roll", 0.0)) < 0.05: aim_d.y = move_toward(aim_d.y, 0.0, dt * 0.08) # nearly level is level
			i = FlyHelp.fly(veh, aim_d, aim_idle, i, main.atc, dt)
			aim_d = i.aim
			var side := (0.75 if simple else 1.2) if third else 0.6 # the marker never runs off behind the aircraft
			aim_d.x = veh._yaw() + clampf(wrapf(aim_d.x - veh._yaw(), -PI, PI), -side, side)
		elif chopping(): i.chop = _chop(typing, dt)
		elif veh.kind == "heli" and tilt:
			if not typing:
				var ar := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN)))
				if ar != Vector2.ZERO: tilt_stick = (tilt_stick + ar * dt * 1.6).limit_length(1.0); idle = 0.0
				if Input.is_action_pressed("run"): tilt_stick = tilt_stick.move_toward(Vector2.ZERO, dt * 5.0) # Shift levels out
			if veh.on_ground: tilt_stick = Vector2.ZERO
			elif tilt_stick.length() < 0.13 and idle > 0.25: tilt_stick = Vector2.ZERO # close enough to the middle
			i.cyc = Vector2(_ease(tilt_stick.x), _ease(tilt_stick.y))
		lead = lead.lerp(Vector2.ZERO, dt * 1.6)
		used += veh.drive(i, dt, v.fuel)
		ars.tick(dt, typing)
		_law(dt)
		_view(dt)
	elif seat == 1 and Duo.GUNNER.has(veh.model): ars.tick(dt, typing)
	anim = 0

## A passenger's view moves with the vehicle on every picture drawn. NPCs and friends move their vehicles then too,
## so doing it any less often makes the passenger drop back and catch up over and over.
func _process(dt: float) -> void:
	if is_instance_valid(veh) and seat > 0 and G.online and not q().is_empty(): _view(dt)

func _view(dt: float) -> void:
	ride_t += dt; idle += dt
	if idle > 1.2 and seat == 0 and not free and veh.kind in ["car", "bike"] and absf(veh.speed) > 3: # look ahead again once the mouse is left alone
		yaw = lerp_angle(yaw, 0.0, minf(1, dt * 3)); pitch = lerpf(pitch, 0.0, minf(1, dt * 3))
	if veh.parts.has("glass"): veh.parts.glass.visible = third
	if veh.kind in ["jet", "heli"]:
		var inside := not third and seat < 2
		for nm in ["dash", "dash%d" % seat]: if veh.parts.has(nm): veh.parts[nm].visible = not inside # the detailed one takes its place
		if inside and not is_instance_valid(pit): pit = Cockpit.new(); veh.add_child(pit); pit.setup(veh, seat); pit.gauges.set_meta("m", main)
		if is_instance_valid(pit): pit.visible = inside
		if veh.kind == "jet" and not looking(): yaw = lerpf(yaw, 0.0, minf(1, dt * 6)); pitch = lerpf(pitch, 0.0, minf(1, dt * 6))
		if veh.kind == "heli" and tilt and seat == 0 and not _sighting(): yaw = lerpf(yaw, 0.0, minf(1, dt * 5)); pitch = lerpf(pitch, 0.0, minf(1, dt * 5))
	global_position = veh.global_transform * veh.seat_pos(seat)
	var e: Vector3 = veh.eye(seat)
	cam.top_level = true
	var look := Basis.from_euler(Vector3(pitch, yaw, 0))
	if third:
		var low: bool = veh.kind in ["car", "bike"]
		var L: float = veh.spec.size.z * (1.0 if low else 1.25) + 2.5
		var fol := veh._yaw()
		if veh.driven and veh.skid > 0.15 and Vector2(veh.speed, veh.slide).length() > 4.0: fol += clampf(-atan2(veh.slide, absf(veh.speed)), -1.2, 1.2) * 0.55 * veh.skid # looks where the slide is going
		chase_yaw = lerp_angle(chase_yaw, fol, minf(1, dt * lerpf(7.0, 4.0, veh.skid)))
		if low: look = Basis.from_euler(Vector3(pitch - 0.13, yaw, 0))
		if veh.kind == "jet": # the camera swings behind the aircraft a moment later, more so for a big one
			var qn := veh.global_basis.get_rotation_quaternion()
			if easy and seat == 0: qn = Basis.from_euler(Vector3(aim_d.y * 0.8 - 0.06, aim_d.x, 0)).get_rotation_quaternion() # level, looking where the pilot points
			chase_q = qn if ride_t < 0.1 else chase_q.slerp(qn, 1.0 - exp(-dt * (4.5 if veh.spec.has("cargo") else 7.5)))
		if veh.kind == "tank": chase_yaw = veh._yaw(); L = veh.spec.size.z + 3.0; look = Basis.from_euler(Vector3(pitch - 0.05, yaw, 0))
		if chopping(): chase_q = aim_q if ride_t < 0.1 else chase_q.slerp(aim_q, 1.0 - exp(-dt * 16.0))
		var b := (Basis(chase_q) if veh.kind == "jet" or chopping() else Basis(Vector3.UP, chase_yaw)) * look
		if veh.kind == "heli" and tilt and seat == 0 and not sim: # leans part of the way with the body
			var eu := veh.global_basis.get_euler()
			lean = lean.lerp(Vector2(eu.x * 0.6 - 0.05, eu.z * 0.25), minf(1, dt * 5))
			b = Basis.from_euler(Vector3(lean.x, chase_yaw, lean.y)) * look
		var from := veh.global_position + Vector3(0, maxf(1.35, veh.spec.size.y * 0.9), 0)
		var to := from + b * Vector3(0, 3.6 if veh.kind == "heli" else 0.8, L) # above a helicopter, so its rotor does not cover the sight
		var r := PhysicsRayQueryParameters3D.create(from, to, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(r)
		cam.global_transform = Transform3D(b, (hit.position + (from - to).normalized() * 0.3) if hit else to)
	else:
		if veh.kind == "jet": e.x -= signf(yaw) * 0.15 * smoothstep(1.1, 2.5, absf(yaw)) # leans out to see past the seat
		cam.global_transform = Transform3D(veh.global_basis * look, veh.global_transform * e)
		if ride_t < 0.55 and climb_from.origin.length() < 9.0: # ducks in and settles into the seat
			var u := smoothstep(0.0, 0.55, ride_t); var a: Transform3D = veh.global_transform * climb_from; var to := cam.global_transform
			cam.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), u)), a.origin.lerp(to.origin, u) - Vector3(0, sin(u * PI) * 0.18, 0))
	cam.rotate_object_local(Vector3.RIGHT, kick * 0.01)
	if Input.is_action_pressed("aim") and not main.hud.busy(): cam.fov = lerpf(cam.fov, 35, dt * 8)
	else: cam.fov = lerpf(cam.fov, 78 + clampf(absf(veh.speed) * 0.12, 0, 14), dt * 5)
	Look.zoomed(cam.fov, main.scenery)

func _law(dt: float) -> void:
	if main.fun.mine(): return # the roads are closed for the event
	speed_t -= dt
	if speed_t > 0: return
	speed_t = 1.0
	for s in W.sites:
		if s.type != "town": continue
		if s.c.distance_to(Vector2(global_position.x, global_position.z)) > 230: continue
		if veh.global_position.y > s.h + 20: return
		if absf(veh.speed) > 24 and not veh.spec.has("mil"): speed_t = 25; G.act("fine", {"n": 80 + int(absf(veh.speed) * 3), "why": "speeding in %s" % s.name})
		var f: int = s.fac
		if veh.spec.has("mil") and not G.allied(f, q().fac) and sus.get(s.idx, -1) != G.s.day: sus[s.idx] = G.s.day; G.act("suspicious", {"f": f})

# ------------------------------------------------------------ using things
func _scan_use(dt: float, typing: bool) -> void:
	use_t -= dt
	if use_t <= 0:
		use_t = 0.12
		var u := _find_use()
		if u.get("key", "") != use.get("key", ""): hold_t = 0
		use = u
	_job_tick(dt)
	var rp: bool = use.has("rope") and Input.is_action_pressed("use") and not typing
	if rp != roping:
		roping = rp
		if rp: rope_at = use.rope
		G.act("rope", {"pos": rope_at, "n": 9.0, "on": rp})
	var e_down := Input.is_action_pressed("use")
	if e_down and not e_was: e_for = use.get("key", "")
	e_was = e_down
	if use.get("key", "") == "bail" and e_for != "bail": hold_t = 0; return # holding E for something else never turns into jumping out
	if rp and chopping() and not hover: hover = true; aim_q = Quaternion(Vector3.UP, veh._yaw()) # keeps still over the casualty
	if use.has("hold") and Input.is_action_pressed("use") and not typing:
		hold_t += dt
		if hold_t >= use.hold:
			hold_t = 0
			var u := use
			use = {}
			use_t = 0.4
			u.run.call()
	elif not Input.is_action_pressed("use"): hold_t = 0

func _tap() -> void:
	if use.has("run") and not use.has("hold"): use.run.call(); use_t = 0

func _find_use() -> Dictionary:
	var m := q()
	if m.is_empty(): return {}
	if m.status == "down": return {"key": "down", "t": "Hold E to give in and be taken away", "hold": 3.0, "run": func(): G.act("giveup")}
	if m.status == "jail" and m.get("cop", false) and not crouch: return {"key": "bail", "t": "Hold E to pay $%d bail   (crouch to pick the lock)" % m.get("bail", 0), "hold": 2.0, "run": func(): G.act("bail")}
	if m.status == "jail": return {"key": "jail", "t": "Hold E to pick the lock", "hold": 16.0, "run": func(): G.act("escape")}
	var P := global_position
	if veh == null: var fu: Dictionary = main.fun.use(); if not fu.is_empty(): return fu
	if veh:
		if veh.kind == "heli" and veh.velocity.length() < 12: # rescue basket
			var above := func(p: Vector3) -> bool: return Vector2(p.x - P.x, p.z - P.z).length() < 12 and veh.global_position.y - p.y > 4 and veh.global_position.y - p.y < 45
			if not m.job.is_empty() and m.job.steps[m.job.step].k == "winch" and above.call(m.job.steps[m.job.step].pos):
				var sp: Vector3 = m.job.steps[m.job.step].pos
				return {"key": "winch", "t": "Hold E to lower the rescue basket", "hold": 9.0, "rope": sp, "run": func(): G.act("step")}
			for o in G.s.members.values():
				if o.status == "down" and o.id != m.id and G.allied(o.fac, m.fac) and above.call(o.pos):
					var oid: String = o.id
					return {"key": "winch" + oid, "t": "Hold E to winch %s aboard" % D.full_name(o), "hold": 9.0, "rope": o.pos, "run": func(): G.act("winch", {"id": oid})}
		if seat == 0 and Arsenal.has(veh.model) and veh.velocity.length() < 1.5 and ars.low() and (veh.on_ground or veh.kind == "heli" and veh.global_position.y - W.height(Vector2(P.x, P.z)) < 2.5):
			var hv: Dictionary = G.s.vehicles.get(veh.vid, {})
			if hv.has("home") and (veh.global_position.distance_to(hv.home) < 42 or not W.nearest_point(["service"], P, 18).is_empty()): return {"key": "arm", "t": "Hold E to rearm and refuel", "hold": 3.0, "run": func(): G.act("rearm", {"veh": veh.vid}); ars.refill()}
		if not W.nearest_point(["fuel"], P, 9).is_empty() or not W.nearest_point(["service"], P, 13).is_empty():
			var v: Dictionary = G.s.vehicles.get(veh.vid, {})
			if absf(veh.speed) < 1 and v.get("fuel", 1.0) < 0.97: return {"key": "fuel", "t": "Hold E to fill up", "hold": 2.0, "run": func(): G.act("fuel", {"veh": veh.vid})}
			if absf(veh.speed) < 1 and v.hp < veh.spec.hp and not W.nearest_point(["service"], P, 13).is_empty(): return {"key": "fix", "t": "Hold E to repair", "hold": 3.0, "run": func(): G.act("repair", {"veh": veh.vid})}
		var up := veh.global_position.y - W.height(Vector2(P.x, P.z))
		if veh.kind in ["heli", "jet"] and up > 8.0: return {"key": "bail", "t": "Hold E to jump out with your parachute" if up > 14.0 else "Hold E to jump out", "hold": 0.9, "run": func(): main.ask_seat("")}
		if veh.velocity.length() < 6 or seat > 0: return {"key": "out", "t": "E  Get out", "run": func(): main.ask_seat("")}
		return {}
	if not m.job.is_empty():
		var st: Dictionary = m.job.steps[m.job.step]
		if st.k in ["hold", "load"] and P.distance_to(st.pos) < st.r + 0.6: return {"key": "job%d" % m.job.step, "t": "Hold E: " + st.t, "hold": float(st.n), "run": func(): G.act("step")}
	var f := -cam.global_basis.z
	var bp := ""
	var bd := 3.0
	for id in main.people:
		if id == G.me: continue
		var o: Person = main.people[id]
		if o.in_vehicle != "": continue
		var d := o.global_position + Vector3(0, 1.0, 0) - cam.global_position
		if d.length() < bd and (d.normalized().dot(f) > 0.75 or d.length() < 1.2): bd = d.length(); bp = id
	var odd: Dictionary = main.surprise.use(P, m, bp); if not odd.is_empty(): return odd
	if bp != "":
		var o: Dictionary = G.s.members.get(bp, {})
		if o.is_empty(): return {"key": bp, "t": "E  Say hello", "run": func(): G.act("talk", {"id": bp}); G.toast.emit(["Morning!", "Mind how you go.", "Lovely day for it.", "You soldiers never rest, do you?", "The store has fresh bread in."].pick_random())}
		if o.status == "down" and G.allied(o.fac, m.fac): return {"key": bp + "r", "t": "Hold E to help %s up" % D.full_name(o), "hold": 1.8 if m.role == "Medic" else 4.0, "run": func(): G.act("revive", {"id": bp})}
		if o.status == "ok" and (G.allied(o.fac, m.fac) or not o.bot): return {"key": bp, "t": "E  Talk to %s" % D.full_name(o), "run": func(): main.hud.talk(bp)}
	var hit := _ray(cam.global_position, f, 5.0)
	var vh: Vehicle = null
	if hit and hit.collider.has_meta("vehicle"): vh = hit.collider
	if vh and G.s.vehicles.has(vh.vid): return {"key": vh.vid, "t": "E  Get in: %s" % G.s.vehicles[vh.vid].model, "run": func(): main.ask_seat(vh.vid)}
	var mend: Dictionary = main.front.use(m, P); if not mend.is_empty(): return mend
	var p: Dictionary = W.nearest_point([], P + Vector3(0, 1, 0), 2.5)
	if p.is_empty(): return {}
	var ty: String = W.sites[p.site].buildings[p.b].type
	var k: String = "%s%d_%d" % [p.kind, p.site, p.b]
	match p.kind:
		"sleep":
			var mine: bool = (p.site == m.fac * 3 and p.b == m.house) or [p.site, p.b] in m.homes or ty == "barracks"
			if mine: return {"key": k, "t": "Hold E to sleep", "hold": 1.5, "run": func(): G.act("sleep")}
			if ty in ["townhouse", "estate"]: return {"key": k, "t": "Hold E to buy this house for $%d" % (42000 if ty == "townhouse" else 88000), "hold": 2.0, "run": func(): G.act("house", {"site": p.site, "b": p.b})}
		"stove": if ty != "mess": return {"key": k, "t": "Hold E to cook a meal", "hold": 3.0, "run": func(): G.act("cook")}
		"serve", "eat": return {"key": k, "t": "Hold E to eat in the mess hall", "hold": 2.5, "run": func(): G.act("meal")}
		"heal", "patient": if m.hp < 99: return {"key": k, "t": "Hold E to be treated", "hold": 2.5, "run": func(): G.act("heal")}
		"armoury": if G.allied(W.sites[p.site].fac, m.fac): return {"key": k, "t": "Hold E to draw your kit", "hold": 1.0, "run": func(): G.act("armoury")}
		"command": if W.sites[p.site].fac == m.fac:
			if m.sketch.size() > 0: return {"key": k + "m", "t": "Hold E to hand in your map", "hold": 1.5, "run": func(): G.act("map")}
			return {"key": k, "t": "E  Command table", "run": func(): main.hud.open("Command")}
		"computer": return {"key": k, "t": "E  Use computer", "run": func(): main.hud.open("Wiki")}
		"launch": if W.sites[p.site].fac == m.fac: return {"key": k, "t": "E  Launch control", "run": func(): main.hud.open("Missiles")}
		"shop_food", "shop_guns", "shop_cars", "shop_meal", "shop_home": return {"key": k, "t": "E  Browse", "run": func(): main.hud.shop(p.kind)}
	return {}

func _job_tick(dt: float) -> void:
	var m := q()
	if m.job.is_empty(): guard_t = 0; return
	var st: Dictionary = m.job.steps[m.job.step]
	var flat := Vector2(st.pos.x - global_position.x, st.pos.z - global_position.z).length()
	if flat > st.r: return
	match st.k:
		"reach": guard_t += dt
		"carry": if veh and veh.velocity.length() < 2.5 and veh.global_position.y - st.pos.y < 6 and G.s.vehicles.get(veh.vid, {}).get("model", "") in st.need: guard_t += dt
		"fly": if veh and veh.kind in ["heli", "jet"]: guard_t += dt
		"guard":
			guard_t += dt
			if guard_t < st.n: return
		_: return
	if guard_t > 0.3: guard_t = 0; use_t = 0.6; G.act("step"); if not G.is_host: guard_t = -1.5
