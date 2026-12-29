extends Node3D
## Ties everything together: input map, entities, snapshots, projectiles and effects.

var terrain: Terrain
var scenery: Scenery
var player: Player
var ai: AI
var hud: Hud
var voice: Voice
var people := {}
var vehicles := {}
var seen := {}
var seats := {}      # person id -> [vid, seat]
var bullets: Array = []
var nades: Array = []
var tmp: Array = []  # {node, t, fn}
var snap_t := 0.0
var send_t := 0.0
var dyaw := 0.0
var in_world := false
var furn_nodes := {}
var gps: Vector2 = Vector2.INF
var gps_path := PackedVector2Array()
var gps_t := 0.0
var gps_mesh: MeshInstance3D
var atc: Atc
var tower: Tower
var rain_snd: AudioStreamPlayer
var flash_seen := 0.0
var falls := Falls.new()
var make_f := 0
var airwar: Airwar
var crew := Crew.new()
var front: Front
var duo := Duo.new()
var honours := Honours.new()
var surprise: Surprise
var fun: Fun
var gps_event := false # the route on the ground belongs to a race
var pad: Pad
var make_us := 0

const KEYS := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "mark": KEY_Z, "swap": KEY_K, "jump": KEY_SPACE, "run": KEY_SHIFT, "crouch": KEY_CTRL, "use": KEY_E, "reload": KEY_R, "phone": KEY_TAB, "menu": KEY_ESCAPE, "slot1": KEY_1, "slot2": KEY_2, "slot3": KEY_3,
	"grenade": KEY_G, "bandage": KEY_H, "torch": KEY_F, "camera": KEY_C, "talk": KEY_V, "radio": KEY_B, "map": KEY_M, "look": KEY_ALT, "chat": KEY_T, "tower": KEY_Y, "field": KEY_O, "flare": KEY_X, "today": KEY_J, "squad": KEY_Q, "bag": KEY_I, "help": KEY_F1, "freelook": KEY_L}

func _enter_tree() -> void:
	for a in KEYS:
		if not InputMap.has_action(a): InputMap.add_action(a)
		var e := InputEventKey.new()
		e.physical_keycode = KEYS[a]
		InputMap.action_add_event(a, e)
	for a in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT], ["freelook", MOUSE_BUTTON_MIDDLE]]:
		if not InputMap.has_action(a[0]): InputMap.add_action(a[0])
		var e := InputEventMouseButton.new()
		e.button_index = a[1]
		InputMap.action_add_event(a[0], e)

func _exit_tree() -> void:
	Vehicle.tidy(true)
	if ai and ai.tac: ai.tac.stop()
	Gunsmith.tidy(true)

func _ready() -> void:
	Prefs.setup()
	G.main = self
	get_tree().auto_accept_quit = false
	terrain = Terrain.new(); add_child(terrain)
	scenery = Scenery.new(); add_child(scenery)
	hud = Hud.new(); hud.main = self; add_child(hud)
	get_tree().root.gui_embed_subwindows = true # lists open inside the window, where the controller pointer can reach them
	pad = Pad.new(); pad.main = self; add_child(pad)
	voice = Voice.new(); voice.name = "Voice"; voice.main = self; add_child(voice)
	gps_mesh = MeshInstance3D.new(); add_child(gps_mesh)
	atc = Atc.new(); atc.main = self; add_child(atc)
	rain_snd = AudioStreamPlayer.new(); rain_snd.stream = Sfx.get_sound("rain"); rain_snd.volume_db = -14; rain_snd.bus = "Weather"; add_child(rain_snd)
	G.joined.connect(_joined)
	G.left.connect(_left)
	G.fx.connect(_on_fx)
	G.changed.connect(_sync)
	var p := Vector3(-40, 0, 90)
	terrain.focus = p; scenery.focus = p
	var c := Camera3D.new()
	c.name = "MenuCam"; c.far = 6000; c.fov = 60
	c.position = Vector3(-120, W.height(Vector2(-120, 130)) + 32, 130)
	add_child(c)
	c.look_at(Vector3(10, W.sites[0].h, -30))
	c.make_current()

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		G.close()
		get_tree().quit()

func _joined() -> void:
	in_world = true
	if has_node("MenuCam"): get_node("MenuCam").queue_free()
	player = Player.new()
	player.main = self
	add_child(player)
	Prefs.apply(self)
	if G.is_host:
		falls = Falls.new(); falls.main = self; falls.tidy()
		tower = Tower.new(); tower.main = self
		ai = AI.new(); ai.main = self; add_child(ai)
		ai.start()
	else: seats = G.s.get("seats", {}).duplicate()
	airwar = Airwar.new(); airwar.main = self; add_child(airwar)
	duo = Duo.new(); duo.main = self
	honours = Honours.new(); honours.main = self
	surprise = Surprise.new(); surprise.main = self; add_child(surprise); if G.is_host: surprise.start()
	front = Front.new(); front.main = self; add_child(front)
	crew = Crew.new(); crew.main = self
	fun = Arena.new() if G.s.has("arena") else Fun.new(); fun.main = self; add_child(fun)
	for m in ["Hopper", "Marlowe Estate", "Kestrel 600", "Police car"]: Vehicle.warm(m, 0) # so the first one on the road does not cause a hitch
	Vehicle.prepare(AI.TRAFFIC.keys())
	if G.s.has("arena"): for f in 2: for m in Jetsmith.ALL: Vehicle.warm(m, f)
	for f in 5: for m in Tower.FLIES[f] + ["Cargo plane"]: Vehicle.warm(m, f) # visitors
	for m in Airwar.PASS: Vehicle.warm(m, 0)
	Gunsmith.prepare(G.m().weapons.keys().map(func(w): var md: Dictionary = G.m().get("mods", {}).get(w, {}); return [w, md.get("fin", ""), md.get("sil", false)]), G.m().fac)
	for f in 5:
		var kinds := {}
		for w in Person.GUNS[f]: kinds[w] = true
		Gunsmith.prepare(kinds.keys().map(func(w): return [w, "", false]), f, [""])
	_sync()
	player.spawn()
	hud.entered()

func _left(why: String) -> void:
	if not in_world: hud.menu_error(why); return
	in_world = false
	hud.menu_error(why)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene.call_deferred()
	G.s = {}
	G.online = false

# ------------------------------------------------------------ keeping nodes in step with the shared state
func _sync() -> void:
	if not in_world: return
	for id in G.s.vehicles:
		if not vehicles.has(id): _make_vehicle(G.s.vehicles[id])
	for id in vehicles.keys():
		if not G.s.vehicles.has(id) and not id.begins_with("t"): vehicles[id].queue_free(); vehicles.erase(id)
	for id in people.keys():
		if id.begins_with("c") or id.begins_with("p"): continue
		if not G.s.members.has(id): drop_person(id); continue
		var q: Dictionary = G.s.members[id]
		var sig := _sig(q)
		if people[id].get_meta("sig") != sig: people[id].setup(id, q.fac, q.rank, 0, D.full_name(q), q.get("look", {})); people[id].set_meta("sig", sig)
	var want := {}
	for q in G.s.members.values():
		if not q.has("furn"): continue
		for f in q.furn:
			var k := "%s|%s|%s" % [f.item, f.pos, f.yaw]
			want[k] = true
			if furn_nodes.has(k): continue
			var kit := Kit.new()
			var mp: Dictionary = {"Television": "tv", "Bookshelf": "bookcase", "Plant": "plant", "Armchair": "armchair"}
			if mp.has(f.item): kit.put(mp[f.item], 0, 0)
			elif f.item == "Rug": kit.box(Vector3(0, 0.03, 0), Vector3(2.4, 0.02, 1.6), Color("8a3b3b"), false); kit.box(Vector3(0, 0.035, 0), Vector3(2.0, 0.02, 1.2), Color("d8c08a"), false)
			else: kit.box(Vector3(0, 0.35, 0), Vector3(0.4, 0.5, 0.12), Color("a8642f"), false); kit.box(Vector3(0, 0.85, 0), Vector3(0.06, 0.6, 0.05), Color("4c3626"), false)
			var mi := MeshInstance3D.new()
			mi.mesh = kit.mesh(); mi.position = f.pos; mi.rotation.y = f.yaw
			add_child(mi)
			furn_nodes[k] = mi
	for k in furn_nodes.keys(): if not want.has(k): furn_nodes[k].queue_free(); furn_nodes.erase(k)

func _make_vehicle(v: Dictionary) -> Vehicle:
	var n := Vehicle.new()
	add_child(n)
	n.setup(v)
	vehicles[v.id] = n
	return n

func _sig(q: Dictionary) -> String: return "%s%d%d%s" % [D.full_name(q), q.rank, q.fac, q.get("look", {})]

func _person(id: String) -> Person:
	if people.has(id): return people[id]
	var p := Person.new()
	add_child(p)
	var q: Dictionary = G.s.members.get(id, {})
	if q.is_empty(): p.setup(id, 0, 0, 2 if id.begins_with("p") else (0 if id.begins_with("k") and not id.begins_with("k7") else 1), "Police" if id.begins_with("p") else ""); p.set_meta("sig", "")
	else: p.setup(id, q.fac, q.rank, 0, D.full_name(q), q.get("look", {})); p.set_meta("sig", _sig(q))
	people[id] = p
	p.set_meta("new", true)
	return p

func drop_person(id: String) -> void:
	if people.has(id): people[id].queue_free(); people.erase(id)
	if id != G.me:
		if G.is_host and seats.has(id) and seats[id][1] == 0: falls.left(seats[id][0])
		seats.erase(id)

func _put_person(id: String, pos: Vector3, yw: float, an: int, vid: String, st: int) -> void:
	if not people.has(id):
		var fr := Engine.get_process_frames()
		if fr != make_f: make_f = fr; make_us = 0
		if make_us > 2500 and player.placed and G.s.members.get(id, {"bot": true}).get("bot", true): return # the rest of the crowd appears over the next few frames
		var mt := Time.get_ticks_usec()
		_person(id)
		make_us += Time.get_ticks_usec() - mt
	var p := _person(id)
	seen[id] = Time.get_ticks_msec()
	p.in_vehicle = vid
	if vid != "" and vehicles.has(vid):
		var v: Vehicle = vehicles[vid]
		p.visible = v.kind in ["bike", "car", "heli", "tank", "jet"] and not (id == G.me and not player.third and not v.kind in ["car", "bike"])
		if id == G.me and p.parts.has("head"): p.parts.head.visible = player.third; if p.label: p.label.visible = player.third
		p.ride = v; p.ride_seat = st
		p.low = Realcar.S[v.model].get("low", 0.0) if Realcar.has(v.model) else (clampf((1.75 - v.eye(st).y) / 0.35, 0.0, 1.0) if v.kind == "car" else 0.0)
		p.anim = Person.DRIVE if st == 0 else Person.SIT
		return
	p.visible = true; p.ride = null; p.low = 0.0
	p.anim = an
	if p.has_meta("new"): p.remove_meta("new"); p.place(pos, yw)
	p.target_pos = pos; p.target_yaw = yw

func _put_vehicle(id: String, pos: Vector3, rot: Quaternion, model: String, tur: float, busy := true) -> void:
	seen[id] = Time.get_ticks_msec()
	if not vehicles.has(id):
		if model == "": return
		var n := _make_vehicle({"id": id, "model": model, "fac": int(id[2]) if id.begins_with("tv") or id.begins_with("ta") else 0, "pos": pos, "yaw": rot.get_euler().y})
		n.ai = true
	var v: Vehicle = vehicles[id]
	if v.driven and v.kind == "tank" and duo.gunner(id) != "" and not G.is_host: v.turret_yaw = tur
	if v.driven: return
	if player.veh == v and player.seat == 1 and v.kind == "tank" and player.ars.guns().size() > 0: tur = v.turret_yaw
	if v.t_pos.distance_squared_to(pos) > 360000.0: v.global_position = pos; v.quaternion = rot; v.t_pos = pos; v.t_rot = rot; v.tv = Vector3.ZERO # put somewhere else, not flown there
	if v.tv_age > 0.001 and v.tv_age < 0.7:
		var nv := (pos - v.t_pos) / v.tv_age
		if nv.length() < 350: v.tv = v.tv.lerp(nv, 0.4)
		var nw := wrapf(rot.get_euler().y - v.t_rot.get_euler().y, -PI, PI) / v.tv_age
		if absf(nw) < 4.0: v.tv_w = lerpf(v.tv_w, nw, 0.4)
		v.tv_age = 0.0
	elif v.tv_age >= 0.7: v.tv = Vector3.ZERO; v.tv_w = 0.0; v.tv_age = 0.0
	v.t_pos = pos; v.t_rot = rot; v.turret_yaw = tur; v.ai = busy

# ------------------------------------------------------------ helpers the AI uses
func occupied(vid: String) -> bool:
	for x in seats.values(): if x[0] == vid: return true
	return false
func obstacles(p: Vector3, r: float) -> Array:
	var o := []
	for c in vehicles.values(): if c.global_position.distance_squared_to(p) < r * r: o.append(c.global_position)
	for q in ai.players(): if q.pos.distance_squared_to(p) < r * r: o.append(q.pos)
	return o
func bot_seat(id: String, vid: String, on: bool) -> void:
	if on: seats[id] = [vid, 0]
	else: seats.erase(id)
	G.send_fx("seat", {"id": id, "veh": vid if on else "", "seat": 0, "bot": true})
func move_vehicle(id: String, pos: Vector3, rot: Quaternion, _sp: float) -> void: _put_vehicle(id, pos, rot, "", 0.0)

# ------------------------------------------------------------ getting in and out
func ask_seat(vid: String) -> void:
	if G.is_host: _seat(G.me, vid)
	else: _ask.rpc_id(1, vid)
@rpc("any_peer", "reliable") func _ask(vid: String) -> void:
	var id: String = G.pids.get(multiplayer.get_remote_sender_id(), "")
	if G.is_host and id != "": _seat(id, vid)

func _seat(id: String, vid: String) -> void:
	var q: Dictionary = G.s.members[id]
	if vid == "":
		var was: Array = seats.get(id, ["", 1])
		seats.erase(id)
		if was[1] == 0: falls.left(was[0])
		G.send_fx("seat", {"id": id, "veh": "", "seat": 0}); return
	var v: Dictionary = G.s.vehicles.get(vid, {})
	if v.is_empty() or seats.has(id) or q.status != "ok": return
	if v.pos.distance_to(q.pos) > D.VEHICLES[v.model].size.length() + 6: return
	if v.hp <= 0: G.tell(id, "It is wrecked."); return
	if v.has("ev"): G.tell(id, "That one is taken. Press J to join in next time."); return
	var taken := []
	for x in seats.values(): if x[0] == vid: taken.append(x[1])
	var k: String = D.VEHICLES[v.model].kind
	var st := 0
	while st in taken: st += 1
	if st >= D.VEHICLES[v.model].seats: G.tell(id, "No free seats."); return
	if st == 0:
		if v.owner != "" and v.owner != id: G.tell(id, "It is locked. It belongs to %s." % D.full_name(G.s.members[v.owner])); return
		if q.fac == v.fac and q.rank < 5:
			if k in ["heli", "jet"] and not G.may_fly(q): G.tell(id, "You need your wings to fly that. Pass the flying lessons (press J, then Flying school), or ask the commander to make you a pilot."); return
			if k == "tank" and q.role != "Tank crew": G.tell(id, "Only tank crew may drive that. Ask the commander for a posting."); return
		if q.fac != v.fac and v.owner == "": G._rel(q.fac, v.fac, -10)
	seats[id] = [vid, st]
	G.send_fx("seat", {"id": id, "veh": vid, "seat": st})
	if st == 0: honours.wear(q, vid)

# ------------------------------------------------------------ network snapshots
func _process(dt: float) -> void:
	hud.tick(dt)
	Gunsmith.tidy(); Vehicle.tidy()
	if not in_world: scenery.set_sky(16.5, 0, dt, false); return
	var P = player.global_position
	terrain.focus = P; scenery.focus = P
	var cp = player.cam.global_position
	var smp := W.sample(Vector2(cp.x, cp.z))
	var indoors := smp.w >= 0 and _under_roof(cp)
	scenery.set_sky(G.s.hour, G.s.weather, dt, indoors)
	if G.s.weather in [2, 3] and not rain_snd.playing: rain_snd.play()
	elif not G.s.weather in [2, 3] and rain_snd.playing: rain_snd.stop()
	rain_snd.volume_db = -26 if indoors else -14
	if scenery.flash > 0.95 and flash_seen <= 0: flash_seen = 3; _sound("thunder", cp + Vector3(0, 80, 0), -4, 2000)
	flash_seen -= dt
	if G.is_host:
		_host(dt)
		send_t -= dt
		if send_t <= 0 and not G.pids.is_empty(): send_t = 1.0 / 14; _broadcast()
	else:
		send_t -= dt
		if send_t <= 0 and G.online and player.placed:
			send_t = 1.0 / 15
			var v = player.veh
			var drv = v != null and player.seat == 0
			_mine.rpc_id(1, [P, player.yaw, player.anim, v.global_position if drv else Vector3.ZERO, v.quaternion if drv else Quaternion.IDENTITY, v.turret_yaw if v != null else 0.0])
			if drv and (player.used > 25 or v.crash > 0): _wear.rpc_id(1, player.used, v.crash); player.used = 0; v.crash = 0
	if player.veh and (player.third or player.veh.kind in ["car", "bike"]) and G.m().status == "ok": _put_person(G.me, P, 0.0, 0, player.veh.vid, player.seat) # your own body, seen from outside
	elif fun.dancing: _put_person(G.me, P, player.yaw + PI * 0.0, player.anim, "", 0); if people.has(G.me) and people[G.me].label: people[G.me].label.visible = false
	elif people.has(G.me): drop_person(G.me)
	_casualties()
	var now := Time.get_ticks_msec()
	for id in people.keys():
		if now - seen.get(id, now) > 1500: people[id].queue_free(); people.erase(id) # out of sight, but still in their seat
	for id in vehicles.keys():
		if id.begins_with("t") and now - seen.get(id, now) > 1500: vehicles[id].queue_free(); vehicles.erase(id)
	var ppl: Array = people.values().filter(func(p): return p.in_vehicle == "").map(func(p): return p.global_position)
	ppl.append(P)
	scenery.animate_doors(ppl, dt)
	_projectiles(dt)
	_gps(dt)
	if not G.s.has("arena"):
		if G.is_host and tower: tower.tick(dt)
		atc.tick(dt)
		crew.tick(dt, P)
	for i in range(tmp.size() - 1, -1, -1):
		tmp[i].t -= dt
		if tmp[i].has("fn") and is_instance_valid(tmp[i].node): tmp[i].fn.call(tmp[i].node, tmp[i].t)
		if tmp[i].t <= 0:
			if is_instance_valid(tmp[i].node): tmp[i].node.queue_free()
			tmp.remove_at(i)

var roof_t := 0.0
var roof := false
func _under_roof(p: Vector3) -> bool:
	roof_t -= get_process_delta_time()
	if roof_t < 0:
		roof_t = 0.3
		roof = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 14, 0), 1)).is_empty()
	return roof

@rpc("any_peer", "unreliable_ordered", "call_remote", 1) func _mine(d: Array) -> void:
	if not G.is_host: return
	var id: String = G.pids.get(multiplayer.get_remote_sender_id(), "")
	if id == "" or d.size() != 6: return
	var q: Dictionary = G.s.members[id]
	if not d[0] is Vector3 or not d[0].is_finite(): return
	q.pos = d[0]; q.yaw = d[1]; q.anim = clampi(int(d[2]), 0, 14)
	if seats.has(id) and seats[id][1] == 0 and d[3] is Vector3 and d[3] != Vector3.ZERO:
		var v: Dictionary = G.s.vehicles.get(seats[id][0], {})
		if not v.is_empty(): v.pos = d[3]; v.yaw = d[4].get_euler().y; _put_vehicle(v.id, d[3], d[4], "", d[5] if duo.gunner(v.id) == "" or v.model.contains("tank") == false else vehicles[v.id].turret_yaw)
	elif seats.has(id) and seats[id][1] == 1 and vehicles.has(seats[id][0]) and vehicles[seats[id][0]].kind == "tank" and duo.gunner(seats[id][0]) == id: vehicles[seats[id][0]].turret_yaw = float(d[5])
	seen[id] = Time.get_ticks_msec()

## A pilot's radio, both ways.
@rpc("any_peer", "reliable") func _tw_ask(st: String, f: int, ready: bool) -> void:
	var id: String = G.pids.get(multiplayer.get_remote_sender_id(), "")
	if G.is_host and id != "" and tower: tower.report(id, st, f, ready)
@rpc("authority", "reliable") func _tw_say(k: String, d: Variant) -> void: atc.heard(k, d)

@rpc("any_peer", "reliable") func _wear(u: float, c: float) -> void:
	var id: String = G.pids.get(multiplayer.get_remote_sender_id(), "")
	if G.is_host and id != "" and seats.has(id): wear(seats[id][0], u, c, id)

func wear(vid: String, u: float, c: float, by: String) -> void:
	var v: Dictionary = G.s.vehicles.get(vid, {})
	if v.is_empty(): return
	var rng: float = {"car": 70000.0, "bike": 80000.0, "tank": 35000.0, "heli": 90000.0, "jet": 260000.0}[D.VEHICLES[v.model].kind]
	v.fuel = maxf(0, v.fuel - u / rng)
	if c > 0:
		host_hit("", "", vid, c)
		if c > 120: host_hit("", by, "", c * 0.12)
	G.dirty = true

func _host(dt: float) -> void:
	var me: Dictionary = G.m()
	me.pos = player.global_position; me.yaw = player.yaw; me.anim = player.anim
	if player.veh and player.seat == 0 and G.s.vehicles.has(player.veh.vid):
		var v: Dictionary = G.s.vehicles[player.veh.vid]
		v.pos = player.veh.global_position; v.yaw = player.veh._yaw()
		if player.used > 25 or player.veh.crash > 0: var hit: float = player.veh.crash; player.veh.crash = 0; wear(v.id, player.used, hit, G.me); player.used = 0
	ai.tick(dt)
	fun.tick(dt)
	falls.tick(dt)
	for q in ai.players():
		var c = G.cell_of(Vector2(q.pos.x, q.pos.z))
		for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k: Vector2i = (c + o).clamp(Vector2i.ZERO, Vector2i(95, 95))
			var i = k.y * G.MAPN + k.x
			if G.s.mapped[q.fac][i] == 0 and not q.sketch.has(i): q.sketch[i] = 1; G.dirty = true
		if q.status == "down":
			q.down_t = q.get("down_t", 75.0) - dt
			if q.down_t <= 0: q.erase("down_t"); G.rescue(q)
		else: q.erase("down_t")
	var P = player.global_position
	for b in ai.bots.values():
		if b.active and b.pos.distance_squared_to(P) < 360000: var st: Array = seats.get(b.id, ["", 0]); _put_person(b.id, b.pos, b.yaw, b.anim, st[0], st[1])
	for c in ai.civ.values(): if c.pos.distance_squared_to(P) < 250000: _put_person(c.id, c.pos, c.yaw, c.anim, "", 0)
	for c in ai.police.cops.values():
		if c.pos.distance_squared_to(P) > 1200000: continue
		_put_vehicle(c.car, c.cpos, Basis.from_euler(Vector3(c.pitch, c.cyaw, 0)).get_rotation_quaternion(), "Police car", 0.0)
		if c.mode != "car": _put_person(c.id, c.pos, c.yaw, c.anim, "", 0)
		else: _put_person(c.id, c.pos, c.yaw, 0, c.car, 0)
	for c in ai.cars.values(): if c.pos.distance_squared_to(P) < 1200000: _put_vehicle(c.id, c.pos, Basis.from_euler(Vector3(c.pitch, c.yaw, 0)).get_rotation_quaternion(), c.model, 0.0)
	for pid in G.pids:
		var q: Dictionary = G.s.members[G.pids[pid]]
		var st: Array = seats.get(q.id, ["", 0])
		_put_person(q.id, q.pos, q.get("yaw", 0.0), q.get("anim", 0) if q.status != "down" else 4, st[0], st[1])

func _broadcast() -> void:
	for pid in G.pids:
		var at: Vector3 = G.s.members[G.pids[pid]].pos
		var ps := []
		var vs := []
		for b in ai.bots.values(): if b.active and b.pos.distance_squared_to(at) < 160000: var st: Array = seats.get(b.id, ["", 0]); ps.append([b.id, b.pos, b.yaw, b.anim, st[0], st[1]])
		for c in ai.civ.values(): if c.pos.distance_squared_to(at) < 90000: ps.append([c.id, c.pos, c.yaw, c.anim, "", 0])
		for q in ai.players():
			if q.id == G.pids[pid]: continue
			var st: Array = seats.get(q.id, ["", 0])
			ps.append([q.id, q.pos, q.get("yaw", 0.0), q.get("anim", 0) if q.status != "down" else 4, st[0], st[1]])
		for c in ai.police.cops.values():
			if c.pos.distance_squared_to(at) > 640000: continue
			vs.append([c.car, c.cpos, Basis.from_euler(Vector3(c.pitch, c.cyaw, 0)).get_rotation_quaternion(), "Police car", 0.0]); ps.append([c.id, c.pos, c.yaw, c.anim if c.mode != "car" else 0, c.car if c.mode == "car" else "", 0])
		for c in ai.cars.values(): if c.pos.distance_squared_to(at) < 640000: vs.append([c.id, c.pos, Basis.from_euler(Vector3(c.pitch, c.yaw, 0)).get_rotation_quaternion(), c.model, 0.0])
		for x in seats.values():
			if x[1] != 0 or not vehicles.has(x[0]): continue
			var v: Vehicle = vehicles[x[0]]
			if v.global_position.distance_squared_to(at) < (42250000 if v.kind == "jet" else 9000000): vs.append([v.vid, v.t_pos, v.t_rot, "", v.turret_yaw])
		for c in tower.vis.values(): if c.pos.distance_squared_to(at) < 42250000: vs.append([c.id, c.pos, c.rot, c.model, 0.0])
		for id in fun.foes: if vehicles.has(id) and vehicles[id].t_pos.distance_squared_to(at) < 42250000: vs.append([id, vehicles[id].t_pos, vehicles[id].t_rot, fun.ev.who[id].car if fun.ev.who.has(id) else "", 0.0])
		for c in airwar.sky: if c.pos.distance_squared_to(at) < 42250000: vs.append([c.id, c.pos, c.rot, c.model, 0.0])
		for id in falls.loose:
			var v: Vehicle = vehicles.get(id)
			if v and v.global_position.distance_squared_to(at) < 9000000: vs.append([id, v.t_pos, v.t_rot, "", 0.0])
		# keep each packet under one network frame
		for i in range(0, ps.size(), 12): _snap.rpc_id(pid, ps.slice(i, i + 12), [])
		for i in range(0, vs.size(), 9): _snap.rpc_id(pid, [], vs.slice(i, i + 9))

@rpc("authority", "unreliable", "call_remote", 1) func _snap(ps: Array, vs: Array) -> void:
	if not in_world: return
	for v in vs: _put_vehicle(v[0], v[1], v[2], v[3], v[4])
	for p in ps: _put_person(p[0], p[1], p[2], p[3], p[4], p[5])

func write_positions() -> void: pass # positions are written into the state every frame

# ------------------------------------------------------------ damage (host)
func host_hit(by: String, target: String, vid: String, dmg: float) -> void:
	if fun and fun.takes(by, target, vid, dmg): return
	if vid != "" and G.s.vehicles.has(vid):
		var v: Dictionary = G.s.vehicles[vid]
		if v.hp <= 0: return
		if v.hp > 0: v.hp -= dmg
		airwar.mark(v, by)
		if falls.hurt(v, dmg): return
		if by != "" and G.s.members[by].fac != v.fac: G._rel(G.s.members[by].fac, v.fac, -0.5)
		if v.hp <= 0:
			v.hp = 0; duo.struck(by, v.pos)
			var up := Falls.flying(v)
			if up: falls.left(vid)
			for id in seats.keys():
				if seats[id][0] == vid:
					if not G.s.members[id].bot: _seat(id, "")
					elif up: ai.bail(id)
					else:
						bot_seat(id, vid, false)
						if ai.bots.has(id): ai.bots[id].veh = ""
					host_hit(by, id, "", 70)
			explode(v.pos + Vector3(0, 1, 0), 10.0 if Falls.aircraft(v) else 6.0, by, 16 if Falls.aircraft(v) else 7)
			get_tree().create_timer(170.0 if D.VEHICLES[v.model].kind == "jet" and Front.out(v.fac, "hangar") else 60.0).timeout.connect(func():
				if not G.s.vehicles.has(vid): return
				falls.loose.erase(vid); v.erase("fail"); v.erase("doom")
				v.hp = float(D.VEHICLES[v.model].hp); v.fuel = 1.0; v.erase("ammo"); v.pos = v.home; v.yaw = v.hyaw
				_put_vehicle(vid, v.pos, Quaternion(Vector3.UP, v.yaw), "", 0, false)
				G.send_fx("reset", {"veh": vid, "pos": v.pos, "yaw": v.yaw})
				if v.fac == 0: G.s.budget -= 2500
				G.dirty = true)
		G.dirty = true
		return
	if target.begins_with("p"): ai.police.hit(target, by, dmg); return
	if target.begins_with("c"):
		if ai.civ.has(target) and by != "":
			for c in ai.civ.values(): c.flee = 25.0; c.t = 0
			G._do(G.s.members[by], "fine", {"n": 500, "why": "attacking a civilian"})
			ai.police.crime(G.s.members[by], 2 if ai.civ[target].get("hp", 100.0) > dmg else 3, "attacking a civilian")
			var c: Dictionary = ai.civ[target]
			c.hp = c.get("hp", 100.0) - dmg
			if c.hp <= 0: c.anim = 4; c.path = PackedVector2Array(); c.t = 60; c.i = 0
			G._rel(G.s.members[by].fac, W.sites[c.site].fac, -8)
		return
	var q: Dictionary = G.s.members.get(target, {})
	if q.is_empty() or q.status != "ok": return
	var a: Dictionary = G.s.members.get(by, {})
	if not a.is_empty() and a.id != q.id and a.fac == q.fac: return
	q.hp -= dmg * (1.0 - Looks.armour(Looks.worn(q.id, q.get("look", {}), q.rank)))
	if not q.bot: G.send_fx("hurt", {"id": q.id, "by": a.get("pos", q.pos)})
	if q.bot and not a.is_empty(): ai.attacked(target, by)
	if q.hp > 0: return
	q.hp = 0
	if not a.is_empty() and a.id != q.id:
		if not a.bot or not q.bot: G._rel(a.fac, q.fac, -4)
		if a.bot and q.bot and Pace.level() < 2: G.jot("%s was brought down by %s." % [D.full_name(q), D.full_name(a)])
		else: G.say("%s was brought down by %s." % [D.full_name(q), D.full_name(a)], q.fac if q.named else 99)
	if q.bot and not a.is_empty() and not G.allied(a.fac, q.fac): honours.add(a, "foes")
	if q.bot and not q.named:
		G.send_fx("body", {"pos": q.pos, "yaw": q.get("yaw", 0.0), "fac": q.fac, "id": q.id})
		if seats.has(q.id): bot_seat(q.id, seats[q.id][0], false)
		G.s.members.erase(q.id); ai.bots.erase(q.id); drop_person(q.id)
	else:
		q.status = "down"
		if q.bot: ai.bots[q.id].t = 70.0; ai.bots[q.id].tgt = ""
		else:
			if seats.has(q.id): _seat(q.id, "")
			q.down_t = 75.0
			G.tell(q.id, "You are down! A teammate or medic can get you back up.")
	G.dirty = true

func explode(p: Vector3, r: float, by: String, bits := 0) -> void:
	G.send_fx("boom", {"pos": p, "r": r, "bits": bits})
	if front: front.blast(p, r, by)
	for q in G.s.members.values():
		if q.bot and not (ai.bots.has(q.id) and ai.bots[q.id].active): continue
		if q.bot and not G.s.members.has(q.id): continue
		var d: float = q.pos.distance_to(p)
		if d < r and not W.blocked(Vector2(p.x, p.z), Vector2(q.pos.x, q.pos.z)): host_hit(by if q.id != by else "", q.id, "", 150.0 * (1.0 - d / r))
	for v in G.s.vehicles.values(): if v.pos.distance_to(p) < r + 1.5 and v.hp > 0: host_hit(by, "", v.id, 480.0)

func throw_grenade(id: String, pos: Vector3, vel: Vector3) -> void: G.send_fx("nade", {"pos": pos, "vel": vel.limit_length(28), "by": id})

const BLAST := 130.0 # how far from the impact of a base missile people and vehicles are caught
func launch_missile(from: int, to: int) -> void:
	var a: Vector3 = Vector3.ZERO
	var s: Dictionary = W.base_of(from)
	for b in s.buildings: if b.type == "silo": a = Vector3(s.c.x + b.lp.x, s.h, s.c.y + b.lp.y); break
	var t: Dictionary = W.base_of(to)
	var hit := W.at(t.c + Vector2(randf_range(-25, 25), randf_range(-25, 25))) # the middle of the base
	G.send_fx("missile", {"a": a, "b": hit})
	G.send_fx("alarm", {"pos": hit + Vector3(0, 12, 0)})
	for q in G.s.members.values(): if not q.bot and Vector2(q.pos.x, q.pos.z).distance_to(t.c) < 700.0: G.tell(q.id, "MISSILE INCOMING! It hits the middle of this base in 40 seconds. Get away!")
	get_tree().create_timer(40).timeout.connect(func():
		if not G.online: return
		G.send_fx("boom", {"pos": hit, "r": 60.0}); front.blast(hit, 60.0, "")
		var n := 0
		for q in G.s.members.values():
			if q.fac == to and q.bot and not q.named and randf() < 0.6: G.s.members.erase(q.id); ai.bots.erase(q.id); drop_person(q.id); n += 1
			elif q.pos.distance_to(hit) < BLAST and (not q.bot or ai.bots.has(q.id) and ai.bots[q.id].active): host_hit("", q.id, "", 320.0 * (1.15 - q.pos.distance_to(hit) / BLAST))
		for v in G.s.vehicles.values(): if v.hp > 0 and v.pos.distance_to(hit) < BLAST: host_hit("", "", v.id, 6000.0 * (1.1 - v.pos.distance_to(hit) / BLAST))
		G.say("Impact confirmed at %s Base. %d of their soldiers are out of action." % [D.FACTIONS[to].name, n]))

# ------------------------------------------------------------ bullets, grenades, effects
## drop: how much gravity pulls it. near: a vehicle this bullet also counts as hitting when it passes very close.
func bullet(p: Vector3, v: Vector3, dmg: float, mine: bool, boom := 0.0, drop := 1.0, near := "") -> void: bullets.append({"p": p, "v": v, "t": 0.0, "dmg": dmg, "mine": mine, "boom": boom, "drop": drop, "near": near})

func _flash(p: Vector3, r: float) -> void:
	var l := OmniLight3D.new(); l.omni_range = 6 * r; l.light_color = Color("ffc070"); l.light_energy = 5; add_child(l); l.global_position = p
	var n := MeshInstance3D.new(); var m := SphereMesh.new(); m.radius = 0.35 * r; m.height = 0.7 * r; m.radial_segments = 6; m.rings = 3
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color("ffe39a"); m.material = mt; n.mesh = m; l.add_child(n)
	tmp.append({"node": l, "t": 0.06})

func _projectiles(dt: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b.v.y -= 9.81 * dt * b.drop
		b.v *= 1.0 - 0.12 * dt
		var n: Vector3 = b.p + b.v * dt
		var pr := PhysicsRayQueryParameters3D.create(b.p, n, 1 | 4 | 8)
		pr.collide_with_areas = true
		if player.veh: pr.exclude = [player.veh.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(pr)
		if h:
			if b.boom > 0: G.act("boom", {"pos": h.position, "r": b.boom, "veh": player.veh.vid if player.veh else ""})
			else: player._landed(h, b.dmg)
			bullets.remove_at(i); continue
		if b.near != "" and vehicles.has(b.near):
			var c: Vector3 = vehicles[b.near].global_position + Vector3(0, 1.2, 0)
			if Geometry3D.get_closest_point_to_segment(c, b.p, n).distance_to(c) < 5.0:
				G.act("hit", {"veh": b.near, "dmg": b.dmg * 0.45}); hud.hitmark = 0.2; player._play("hit", -14); puff(c, -b.v.normalized())
				bullets.remove_at(i); continue
		b.p = n
		b.t += dt
		if b.t > 3.0 or n.y < -20: bullets.remove_at(i)
	for i in range(nades.size() - 1, -1, -1):
		var g: Dictionary = nades[i]
		g.t -= dt
		g.v.y -= 9.81 * dt
		var n: Vector3 = g.node.position + g.v * dt
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g.node.position, n + g.v.normalized() * 0.06, 1))
		if h: g.v = g.v.bounce(h.normal) * 0.38; n = h.position + h.normal * 0.07
		var gh := W.height(Vector2(n.x, n.z))
		if n.y < gh: n.y = gh + 0.05; g.v = Vector3(g.v.x * 0.4, absf(g.v.y) * 0.3, g.v.z * 0.4)
		g.node.position = n
		if g.t <= 0:
			if G.is_host: explode(n, 7.5, g.by)
			g.node.queue_free()
			nades.remove_at(i)

func send_shot(a: Vector3, b: Vector3, snd: String) -> void:
	if G.is_host:
		if not G.pids.is_empty(): _shot.rpc(a, b, snd)
		_alert(a, G.me, snd == "silenced"); ai.tac.whizz(a, b, G.me)
	else: _shot_up.rpc_id(1, a, b, snd)
@rpc("any_peer", "unreliable") func _shot_up(a: Vector3, b: Vector3, snd: String) -> void:
	if not G.is_host: return
	var from := multiplayer.get_remote_sender_id()
	for pid in G.pids: if pid != from: _shot.rpc_id(pid, a, b, snd)
	_tracer(a, b, snd)
	if G.pids.has(from) and a.is_finite() and b.is_finite(): _alert(a, G.pids[from], snd == "silenced"); ai.tac.whizz(a, b, G.pids[from])
@rpc("authority", "unreliable") func _shot(a: Vector3, b: Vector3, snd: String) -> void: _tracer(a, b, snd)

## Gunfire inside a rival base brings everyone running.
func _alert(p: Vector3, by: String, hush := false) -> void:
	ai.tac.quiet[by] = hush
	var q: Dictionary = G.s.members[by]
	for b in ai.bots.values():
		if not b.active or b.pos.distance_squared_to(p) > (14400 if not hush else 500): continue
		var o: Dictionary = G.s.members[b.id]
		if o.fac != q.fac and not G.allied(o.fac, q.fac): b.aggro[by] = 20.0

func net_fx(_k: String, d: Dictionary) -> void:
	if not G.pids.is_empty(): _shot.rpc(d.a, d.b, d.s)
	_tracer(d.a, d.b, d.s)

func _tracer(a: Vector3, b: Vector3, snd: String) -> void:
	_sound(snd, a, 2 if snd != "silenced" else -14, {"heavy": 900, "sniper": 700, "silenced": 45}.get(snd, 420))
	if snd != "silenced" and a.distance_squared_to(player.global_position) > 9.0 and a.distance_squared_to(player.global_position) < 40000.0 and a.distance_to(b) > 0.5: # flash at the shooter's gun
		var fl := MeshInstance3D.new(); fl.mesh = blaze_mesh(); fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fl)
		fl.look_at_from_position(a + (b - a).normalized() * 0.55, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT); fl.scale = Vector3.ONE * randf_range(1.5, 2.4); fl.rotate_object_local(Vector3.BACK, randf() * TAU)
		tmp.append({"node": fl, "t": 0.045})
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.025, 0.025, 7)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color("ffe08a")
	m.material = mt
	n.mesh = m
	add_child(n)
	var L := a.distance_to(b)
	if L < 0.5: n.queue_free(); return
	n.look_at_from_position(a, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	var T := minf(L / 500.0, 0.35)
	tmp.append({"node": n, "t": T, "fn": func(x, t): x.position = b.lerp(a, clampf(t / T, 0, 1))})

static var _blaze_m: ArrayMesh
## A star-shaped muzzle flash: a burst seen from behind and three tongues of fire seen from the side.
static func blaze_mesh() -> ArrayMesh:
	if _blaze_m: return _blaze_m
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hot := Color(1, 0.93, 0.7, 0.95); var out := Color(1, 0.45, 0.08, 0.0)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color): st.set_color(ca); st.add_vertex(a); st.set_color(cb); st.add_vertex(b); st.set_color(cc); st.add_vertex(c)
	for i in 10:
		var r := 0.075 if i % 2 == 0 else 0.03; var r2 := 0.03 if i % 2 == 0 else 0.075
		tri.call(Vector3.ZERO, Vector3(cos(TAU * i / 10), sin(TAU * i / 10), 0) * r, Vector3(cos(TAU * (i + 1) / 10), sin(TAU * (i + 1) / 10), 0) * r2, hot, out, out)
	for i in 3:
		var s := Vector3(cos(PI * i / 3), sin(PI * i / 3), 0) * 0.024
		tri.call(Vector3.ZERO, s + Vector3(0, 0, -0.06), Vector3(0, 0, -0.2), hot, Color(1, 0.6, 0.2, 0.5), out); tri.call(Vector3.ZERO, -s + Vector3(0, 0, -0.06), Vector3(0, 0, -0.2), hot, Color(1, 0.6, 0.2, 0.5), out)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_blaze_m = st.commit(); _blaze_m.surface_set_material(0, m)
	return _blaze_m

var _cases := {}
func case_mesh(shell: bool) -> Mesh:
	if not _cases.has(shell):
		var m := CylinderMesh.new(); m.top_radius = 0.0095 if shell else 0.0046; m.bottom_radius = m.top_radius; m.height = 0.055 if shell else 0.036; m.radial_segments = 8; m.rings = 0
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color("9c2a22") if shell else Color("c79a4a"); mt.metallic = 0.0 if shell else 0.8; mt.roughness = 0.35; m.material = mt
		_cases[shell] = m
	return _cases[shell]

func _sound(k: String, p: Vector3, db: float, dist: float) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = Sfx.get_sound(k)
	s.bus = Prefs.bus(k); s.volume_db = db; s.max_distance = dist; s.unit_size = 14
	add_child(s)
	s.global_position = p
	s.play()
	tmp.append({"node": s, "t": 2.5})

func puff(p: Vector3, n: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true; c.amount = 7; c.lifetime = 0.5; c.explosiveness = 1
	c.direction = n; c.spread = 40; c.initial_velocity_min = 1; c.initial_velocity_max = 3
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.04
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("9a9184")
	m.material = mt
	c.mesh = m
	add_child(c)
	c.global_position = p
	c.emitting = true
	tmp.append({"node": c, "t": 0.7})

## A piece of wreckage, thrown out and left to burn for a while.
func _bit(p: Vector3, i: int) -> void:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new(); m.size = Vector3(randf_range(0.2, 1.3), randf_range(0.05, 0.25), randf_range(0.2, 0.9))
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.09, 0.085, 0.08) if i % 3 else Color(0.3, 0.32, 0.3)
	m.material = mt; n.mesh = m
	add_child(n); n.global_position = p
	var st := {"v": Vector3(randf_range(-1, 1), randf_range(0.5, 1.5), randf_range(-1, 1)) * randf_range(7, 15), "w": Vector3(randf(), randf(), randf()) * 9.0, "last": 22.0}
	tmp.append({"node": n, "t": 22.0, "fn": func(x, t):
		var dt: float = st.last - t
		st.last = t
		if st.v == Vector3.ZERO: return
		st.v.y -= 9.8 * dt
		x.global_position += st.v * dt; x.rotation += st.w * dt
		var h: float = W.height(Vector2(x.global_position.x, x.global_position.z)) + 0.08
		if x.global_position.y < h and st.v.y < 0: x.global_position.y = h; x.rotation = Vector3(0, x.rotation.y, 0); st.v = Vector3.ZERO})

func _boom(p: Vector3, r: float) -> void:
	_sound("boom", p, 10, 3500 if r > 20 else 900)
	var l := OmniLight3D.new()
	l.omni_range = r * 4; l.light_color = Color("ffb060"); l.light_energy = 8
	add_child(l)
	l.global_position = p + Vector3(0, 1, 0)
	tmp.append({"node": l, "t": 0.5, "fn": func(x, t): x.light_energy = t * 16})
	for i in 2:
		var c := CPUParticles3D.new()
		c.one_shot = true; c.amount = 34 if r < 8 else 80; c.explosiveness = 0.95
		c.lifetime = 1.0 if i == 0 else 3.5
		c.direction = Vector3.UP; c.spread = 85
		c.initial_velocity_min = r * 0.6; c.initial_velocity_max = r * 1.6
		c.gravity = Vector3(0, -3 if i == 0 else 1.5, 0)
		c.damping_min = r * 0.5; c.damping_max = r * 0.9
		c.scale_amount_min = 0.5; c.scale_amount_max = 1.6
		var m := BoxMesh.new()
		m.size = Vector3.ONE * minf(r, 6.0 if r < 20 else r) * 0.15
		var mt := StandardMaterial3D.new()
		mt.vertex_color_use_as_albedo = true
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if i == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.material = mt
		c.mesh = m
		var g := Gradient.new()
		g.set_color(0, Color("fff2b0") if i == 0 else Color(0.25, 0.24, 0.23, 0.9))
		g.set_color(1, Color(0.9, 0.25, 0.05, 0) if i == 0 else Color(0.4, 0.4, 0.4, 0))
		c.color_ramp = g
		add_child(c)
		c.global_position = p
		c.emitting = true
		tmp.append({"node": c, "t": 4.0})
	var d = player.global_position.distance_to(p)
	if d < r * 5: player.kick = 5.0

func range_targets(f: int) -> Array:
	var s: Dictionary = W.base_of(f)
	var o := []
	for i in 12:
		var p := W.in_base(f, "range", Vector2(-207.0 + (i % 6) * 7.0, 60.0 + (i / 6) * 45.0))
		o.append(Vector3(s.c.x + p.x, s.h + 1.4, s.c.y + p.y))
	return o

func _on_fx(k: String, d: Dictionary) -> void:
	if not in_world: return
	match k:
		"fun", "fun_put", "fun_splash", "party", "arena_wave", "arena_clear": fun.fx(k, d)
		"boom":
			_boom(d.pos, d.r)
			for i in d.get("bits", 0): _bit(d.pos, i)
		"settle": if vehicles.has(d.veh) and not vehicles[d.veh].driven: vehicles[d.veh].t_pos = d.pos; vehicles[d.veh].t_rot = Quaternion(Vector3.UP, d.yaw); vehicles[d.veh].ai = false
		"shout": if people.has(d.id) and people[d.id].in_vehicle == "": people[d.id].say(d.t, 5.0)
		"seat":
			if d.veh == "": seats.erase(d.id)
			else: seats[d.id] = [d.veh, d.seat]
			if G.is_host: G.s.seats = seats.duplicate()
			for vid in vehicles: vehicles[vid].riders.erase(d.id)
			if vehicles.has(d.veh): vehicles[d.veh].riders[d.id] = d.seat
			if d.id == G.me:
				if d.veh == "": player.leave()
				elif vehicles.has(d.veh): player.enter(vehicles[d.veh], d.seat)
		"reset": if vehicles.has(d.veh): vehicles[d.veh].t_pos = d.pos; vehicles[d.veh].t_rot = Quaternion(Vector3.UP, d.yaw); vehicles[d.veh].ai = false
		"alarm": _sound("siren", d.pos, 8, 1800)
		"msl", "decoy", "mslend", "flares", "bomb", "rocket": airwar.fx(k, d)
		"cap", "taken": front.fx(k, d)
		"mark", "swap": duo.fx(k, d)
		"medal": honours.fx(d)
		"nade":
			var n := MeshInstance3D.new()
			var m := SphereMesh.new()
			m.radius = 0.05; m.height = 0.11
			n.mesh = m
			add_child(n)
			n.position = d.pos
			nades.append({"node": n, "v": d.vel, "t": 3.2, "by": d.by})
		"hurt": if d.id == G.me: hud.hurt = 1.0; player.kick += 1.5; hud.hurt_from = d.by
		"teleport": if d.id == G.me: player.teleport(d.pos)
		"escape":
			if d.id == G.me:
				var p: Dictionary = W.nearest_point(["cell"], player.global_position, 12)
				if not p.is_empty():
					var s: Dictionary = W.sites[p.site]
					var t := W.building_xf(s, s.buildings[p.b])
					var l: Vector3 = t.affine_inverse() * p.pos
					player.global_position = t * (Vector3(l.x, 0.1, 0.5) if s.buildings[p.b].type == "brig" else Vector3(-0.9, 0.1, -2.0))
		"rope":
			if ropes.has(d.by) and is_instance_valid(ropes[d.by]): ropes[d.by].queue_free()
			ropes.erase(d.by)
			if d.on and vehicles.has(d.veh): _rope(d)
		"ceremony": hud.ceremony(d); _play_ui("fanfare")
		"morning": hud.black = 1.6
		"body":
			var p := Person.new()
			add_child(p)
			p.setup(d.id, d.fac, 1, 0, "")
			p.hitbox.collision_layer = 0
			p.place(d.pos, d.yaw)
			p.anim = 4
			tmp.append({"node": p, "t": 25.0})
		"missile":
			var kt := Kit.new()
			kt.cyl(Vector3.ZERO, 0.7, 9, Color("d8dadb"), Vector3.UP, 10); kt.cyl(Vector3(0, 5.5, 0), 0.7, 2.2, Color("c0392b"), Vector3.UP, 10, 0.05)
			for i in 4: kt.xf = Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO); kt.box(Vector3(1.0, -3.8, 0), Vector3(1.0, 1.4, 0.1), Color("40464a"), false)
			var n := MeshInstance3D.new()
			n.mesh = kt.mesh()
			var fl := OmniLight3D.new()
			fl.omni_range = 60; fl.light_energy = 6; fl.light_color = Color("ffb060"); fl.position.y = -7
			n.add_child(fl)
			var sm := CPUParticles3D.new()
			sm.amount = 160; sm.lifetime = 5; sm.local_coords = false; sm.direction = Vector3.DOWN; sm.initial_velocity_min = 8; sm.initial_velocity_max = 14; sm.gravity = Vector3.ZERO; sm.position.y = -5
			var bm := BoxMesh.new()
			bm.size = Vector3.ONE * 2.2
			var bt := StandardMaterial3D.new()
			bt.albedo_color = Color("cfcfcb")
			bm.material = bt
			sm.mesh = bm
			n.add_child(sm)
			add_child(n)
			_sound("boom", d.a, 14, 4000)
			tmp.append({"node": n, "t": 40.0, "fn": func(x, t):
				var u = 40.0 - t
				var a: Vector3 = d.a + Vector3(0, 4 + u * u * 7.0, 0)
				var e: Vector3 = d.b + Vector3(0, t * t * 7.0, 0)
				x.global_position = a if u < 20 else e
				x.rotation.z = 0.0 if u < 20 else PI})

## People waiting to be rescued lie where the current step of someone's duty says.
var ropes := {}
func _casualties() -> void:
	for q in G.s.members.values():
		if q.bot or q.job.is_empty() or not (q.on or q.id == G.me or q.id == "host"): continue
		var st: Dictionary = q.job.steps[q.job.step]
		if not q.job.name in ["Ambulance call", "Helicopter rescue"] or not st.k in ["hold", "load", "winch"]: continue
		if st.pos.distance_squared_to(player.global_position) > 360000: continue
		if ropes.has(q.id) and is_instance_valid(ropes[q.id]) and ropes[q.id].get_meta("up", false): continue # in the basket
		_put_person("cj" + q.id, st.pos, 0.6, 4, "", 0)

## Rescue basket on a cable: down for the first half, back up with the casualty for the second.
func _rope(d: Dictionary) -> void:
	var v: Vehicle = vehicles[d.veh]
	var n := Node3D.new()
	var line := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.02; cy.bottom_radius = 0.02; cy.height = 1.0; cy.radial_segments = 5
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("1c1e20"); cy.material = cm
	line.mesh = cy; n.add_child(line)
	var k := Kit.new()
	var o := Color("e8641c")
	k.box(Vector3(0, 0.06, 0), Vector3(0.75, 0.05, 2.0), Color("3a3d40"), false)
	for x in [-0.37, 0.37]: k.box(Vector3(x, 0.32, 0), Vector3(0.05, 0.05, 2.0), o, false); for i in 6: k.box(Vector3(x, 0.19, -0.95 + i * 0.38), Vector3(0.035, 0.26, 0.035), o, false)
	for z in [-1.0, 1.0]: k.box(Vector3(0, 0.32, z), Vector3(0.78, 0.05, 0.05), o, false); k.box(Vector3(0, 0.19, z), Vector3(0.035, 0.26, 0.035), o, false)
	for x in [-0.37, 0.37]: for z in [-0.95, 0.95]: k.xf = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-x, 1.0, -z).normalized())), Vector3(x / 2, 0.84, z / 2)); k.box(Vector3.ZERO, Vector3(0.02, 1.45, 0.02), Color("1c1e20"), false)
	k.xf = Transform3D.IDENTITY
	var bk := MeshInstance3D.new()
	bk.mesh = k.mesh(); n.add_child(bk)
	var k2 := Kit.new()
	k2.box(Vector3(0, 0.22, 0.1), Vector3(0.5, 0.2, 1.4), Color("b9452f"), false); k2.box(Vector3(0, 0.23, -0.74), Vector3(0.2, 0.2, 0.24), Color("d9a47a"), false)
	var pm := MeshInstance3D.new()
	pm.mesh = k2.mesh(); pm.visible = false; bk.add_child(pm)
	add_child(n)
	ropes[d.by] = n
	tmp.append({"node": n, "t": float(d.n), "fn": func(x, t):
		if not is_instance_valid(v): return
		var u: float = 1.0 - t / d.n
		var a: Vector3 = v.global_transform * Vector3(v.spec.size.x * 0.5 + 0.55, 2.2, -v.spec.size.z * 0.1)
		var low: float = (1.0 - smoothstep(0.0, 0.42, u)) + smoothstep(0.55, 1.0, u)
		var e := Vector3(lerpf(d.pos.x, a.x, low), lerpf(d.pos.y, a.y - 2.2, low), lerpf(d.pos.z, a.z, low))
		x.global_position = Vector3.ZERO
		bk.position = e; pm.visible = u > 0.5; x.set_meta("up", u > 0.5)
		var top := e + Vector3(0, 1.55, 0)
		var L := maxf(0.05, a.distance_to(top))
		var dir := (a - top) / L
		line.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3(1, L, 1)), (a + top) / 2)})

func _play_ui(k: String) -> void: player._play(k, -10)

# ------------------------------------------------------------ GPS guiding line
func set_gps(p: Vector2) -> void: gps = p; gps_t = 0; gps_path = PackedVector2Array()

func _gps(dt: float) -> void:
	gps_t -= dt
	if gps_t > 0: return
	gps_t = 0.5
	if gps == Vector2.INF: gps_mesh.mesh = null; return
	var P := Vector2(player.global_position.x, player.global_position.z)
	if P.distance_to(gps) < 18 and not gps_event: gps = Vector2.INF; gps_mesh.mesh = null; G.toast.emit("You have arrived."); return
	var near := INF
	var ni := 0
	for i in mini(gps_path.size(), 60):
		var d := gps_path[i].distance_to(P)
		if d < near: near = d; ni = i
	if (gps_path.is_empty() or near > 90) and not (gps_event and near < 400): gps_path = W.path(P, gps); gps_path.append(gps); ni = 0
	if ni > 0: gps_path = gps_path.slice(ni)
	var k := Kit.new()
	var left := 260.0
	for i in mini(gps_path.size() - 1, 40):
		var a := gps_path[i]
		var b := gps_path[i + 1]
		var L := a.distance_to(b)
		if L < 0.5: continue
		var dir := (b - a) / L
		var sd := Vector2(-dir.y, dir.x)
		var t := 0.0
		while t < L and left > 0:
			var c := a + dir * t
			if c.distance_to(P) < 9.0 or (c - P).dot(gps_path[mini(i + 1, gps_path.size() - 1)] - P) < 0: t += 6.0; continue
			var h := W.height(c) + 0.2
			var c2 := c + dir * 3.2
			var h2 := W.height(c2) + 0.2
			var col := Color("35c46a") if left > 90 else Color("5be08c")
			for s in [-1.0, 1.0]:
				var o = Vector3(sd.x, 0, sd.y) * 0.9 * s
				var p0 = Vector3(c.x, h, c.y) + o
				var p1 := Vector3(c2.x, h2, c2.y)
				var w := Vector3(dir.x, 0, dir.y) * 1.1
				k.quad(p0, p0 + w, p1 + w, p1, col); k.quad(p1, p1 + w, p0 + w, p0, col)
			t += 6.0; left -= 6.0
		if left <= 0: break
	gps_mesh.mesh = k.mesh() if k.V.size() > 0 else null
