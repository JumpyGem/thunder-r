class_name Wardrobe
extends Control
## The character editor: a person to turn around on the left, everything that can be changed on the right.

const TABS := ["Body", "Face", "Hair", "Gear"]
const BUILD_NAMES := ["Slim", "Average", "Athletic", "Heavy"]
const HAT_NAMES := ["Uniform", "Helmet", "Beret", "Cap", "Nothing"]
var hud: Hud
var lk := {}
var start := {}
var fac := 0
var rank := 0
var done: Callable
var tab := "Body"
var who: Person
var vp: SubViewport
var stage: Node3D
var cam: Camera3D
var turn := 0.35
var zoom := 1.0
var see := Vector2(3.6, 0.95)   # how far away the camera is and what height it looks at
var list: VBoxContainer
var tabs: HBoxContainer
var note_l: Label
var stale := false
var drag := false

static func show_for(h: Hud, look: Dictionary, f: int, r: int, title: String, fn: Callable) -> Wardrobe:
	var w := Wardrobe.new(); w.hud = h; w.fac = f; w.rank = r; w.done = fn; w.lk = look.duplicate(true)
	if not w.lk.has("gear"): w.lk.gear = Looks.worn("me", w.lk.merged({"hat": "helmet"}, true), mini(r, 2)).filter(func(g): return Looks.GEAR.has(g))
	w.lk.face.resize(14)
	for i in 14: if w.lk.face[i] == null: w.lk.face[i] = 0.0
	w.start = w.lk.duplicate(true); w._build(title); h.root.add_child(w); return w

func _build(title: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); var h := HBoxContainer.new(); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.add_theme_constant_override("separation", 0); add_child(h)
	var sc := SubViewportContainer.new(); sc.stretch = true; sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.gui_input.connect(_look_around); h.add_child(sc)
	vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.handle_input_locally = false; sc.add_child(vp); stage = Node3D.new(); vp.add_child(stage); _studio()
	var p := PanelContainer.new(); p.custom_minimum_size.x = 640; p.add_theme_stylebox_override("panel", hud._sb(Color(Hud.INK, 0.97), 0, 30)); h.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v); hud.label(title, v, 34, Hud.GOLD)
	tabs = hud.row(v)
	for t in TABS: var b := hud.button(t, func(): tab = t; stale = true; _fill(), tabs); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := ScrollContainer.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s)
	list = VBoxContainer.new(); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 12); s.add_child(list)
	note_l = hud.label("Drag to turn, scroll to zoom.", v, 15, Hud.DIM)
	var f := hud.row(v)
	hud.button("Surprise me", _random, f); hud.button("Undo changes", func(): lk = start.duplicate(true); _fill(); stale = true, f)
	f = hud.row(v); var c := hud.button("Cancel", queue_free, f); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sv := hud.button("Save", func(): done.call(Looks.clean(lk)); queue_free(), f); sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sv.add_theme_color_override("font_color", Hud.GOLD)
	_fill(); _dress()

func _studio() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; stage.add_child(we); e.background_mode = Environment.BG_COLOR; e.background_color = Color("2a3036"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a9b8c8"); e.ambient_light_energy = 0.45; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.ssao_radius = 0.25
	for l in [[Vector3(-32, 32, 0), 2.1, "fff0dc", true], [Vector3(-14, -110, 0), 1.0, "bcd2ff", false], [Vector3(-20, 170, 0), 1.3, "dbe6ff", false]]:
		var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_energy = l[1]; d.light_color = Color(l[2]); d.shadow_enabled = l[3]; d.directional_shadow_max_distance = 9.0; d.shadow_bias = 0.03; d.shadow_normal_bias = 0.8; stage.add_child(d)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); fl.mesh = pm; var m := StandardMaterial3D.new(); m.albedo_color = Color("3b4248"); m.roughness = 0.9; fl.material_override = m; stage.add_child(fl)
	var wall := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(60, 30); wall.mesh = q; wall.position = Vector3(0, 0, -7); wall.material_override = m; stage.add_child(wall)
	cam = Camera3D.new(); cam.fov = 30; stage.add_child(cam); cam.position = Vector3(0, 1.2, 3.6)

func _shown() -> Dictionary: # nothing in the way of the face while it is being changed
	return lk.merged({"hat": "none", "gear": lk.gear.filter(func(g): return not g in ["mask", "scarf"])}, true) if tab in ["Face", "Hair"] else lk

func _dress() -> void: # makes the person again
	stale = false
	if who: who.queue_free()
	who = Person.new(); stage.add_child(who); who.setup("me", fac, rank, 0, "", _shown()); who.set_process(false); who.place(Vector3.ZERO, PI + turn); who.hitbox.collision_layer = 0
	for i in 30: who.pose(0.05, 0.0)

func _look_around(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: drag = e.pressed
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.45, zoom * 0.9)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(1.5, zoom * 1.1)
	elif e is InputEventMouseMotion and drag: turn += e.relative.x * 0.01

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); queue_free()

func _process(dt: float) -> void:
	if stale: _dress()
	turn += Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) * dt * 2.0 if absf(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)) > 0.2 else 0.0
	who.rotation.y = PI + turn; who.pose(dt, 0.0); var k: float = who.fit.k; var close := tab in ["Face", "Hair"]
	see = see.lerp(Vector2(1.35 if close else 4.1, 1.60 * k + (0.02 if close else -0.68)), minf(1, dt * 6)); cam.position = Vector3(0, see.y + (0.0 if close else 0.15), see.x * zoom); cam.look_at(Vector3(0, see.y, 0))

func _exit_tree() -> void: vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

# ------------------------------------------------------------ the right-hand side
func _pick(name_: String, key: String, vals: Array, names: Array) -> void:
	hud.label(name_, list, 17, Hud.DIM); var f := hud.flow(list)
	for i in vals.size():
		var b := hud.button(names[i], func(): lk[key] = vals[i]; stale = true; _fill(), f); b.add_theme_font_size_override("font_size", 17)
		if lk.get(key, vals[0]) == vals[i]: b.add_theme_color_override("font_color", Hud.GOLD); b.add_theme_stylebox_override("normal", hud._sb(Color("4a4020"), 6, 9))

func _colour(name_: String, key: String, swatches: Array, now: String) -> void:
	hud.label(name_, list, 17, Hud.DIM); var f := hud.flow(list)
	for c in swatches:
		var b := Button.new(); b.custom_minimum_size = Vector2(44, 34); b.tooltip_text = name_
		for st in ["normal", "hover", "pressed"]:
			var s: StyleBoxFlat = hud._sb(Color(c), 6, 4); if c == now or st == "hover": s.set_border_width_all(3); s.border_color = Hud.GOLD if c == now else Color.WHITE
			b.add_theme_stylebox_override(st, s)
		b.pressed.connect(func(): lk[key] = c; stale = true; _fill()); f.add_child(b)
	var p := ColorPickerButton.new(); p.color = Color(now); p.edit_alpha = false; p.custom_minimum_size = Vector2(90, 34); p.tooltip_text = "Any colour"; f.add_child(p)
	p.color_changed.connect(func(c): lk[key] = c.to_html(false); if who.face and key != "eyes": Face.tune(who.face.get_meta("skin"), lk)); p.popup_closed.connect(func(): stale = true; _fill())

func _slide(name_: String, lo: float, hi: float, now: float, fn: Callable, live := true) -> void:
	var h := hud.row(list); var l := hud.label(name_, h, 17); l.size_flags_horizontal = Control.SIZE_FILL; l.custom_minimum_size.x = 170
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = (hi - lo) / 100.0; s.value = now; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.custom_minimum_size.y = 28; h.add_child(s)
	s.value_changed.connect(func(v): fn.call(v); _slid(live))
	s.drag_ended.connect(func(ch): if ch: stale = true)

func _lips(v: bool) -> void:
	if v: lk.lips = "a02030"
	else: lk.erase("lips")
func _wear(v: bool, g: String) -> void:
	if v: lk.gear.append(g)
	else: lk.gear.erase(g)
func _slid(live: bool) -> void:
	if live: Face.tune(who.face.get_meta("skin"), lk)
	else: stale = true

func _tick(name_: String, on: bool, fn: Callable) -> void:
	var c := CheckButton.new(); c.text = name_; c.button_pressed = on; c.toggled.connect(func(v): fn.call(v); stale = true; _fill()); list.add_child(c)

func _fill() -> void:
	for c in list.get_children(): list.remove_child(c); c.queue_free()
	for i in TABS.size(): var b: Button = tabs.get_child(i); b.add_theme_color_override("font_color", Hud.GOLD if TABS[i] == tab else Color("e8e6df"))
	match tab:
		"Body":
			_pick("Body", "body", ["man", "woman"], ["Man", "Woman"]); _pick("Build", "build", Looks.BUILDS, BUILD_NAMES)
			_slide("Height", Soldier.TALL[0], Soldier.TALL[1], lk.tall, func(v): lk.tall = v, false)
			_colour("Skin", "skin", Looks.SKINS, lk.skin)
			_pick("Clothes", "wear", ["uniform", "plain"], ["Uniform", "Plain clothes"])
			if lk.get("wear", "") == "plain": _colour("Top", "top", Person.TOPS, lk.get("top", "4a4f45")); _colour("Trousers", "legs", Person.LEGS, lk.get("legs", "3a3a35"))
		"Face":
			_colour("Eyes", "eyes", Looks.EYES, lk.eyes)
			_slide("Face shape", 0, 1, lk.get("male", 0.0 if lk.body == "woman" else 1.0), func(v): lk.male = v)
			for i in Face.SLIDERS.size(): _slide(Face.SLIDERS[i], -1, 1, lk.face[i], func(v): lk.face[i] = v)
			_slide("Freckles", 0, 1, lk.get("freckles", 0.0), func(v): lk.freckles = v)
			_pick("Face paint", "paint", [0, 1, 2], Looks.PAINTS)
			_tick("Lipstick", lk.has("lips"), _lips)
			if lk.has("lips"): _colour("Lipstick colour", "lips", ["a02030", "c2526a", "7a1f3d", "b5654a", "2a1a22"], lk.lips)
		"Hair":
			_pick("Style", "style", Face.HAIR.keys(), Face.HAIR.values().map(func(h): return h[0])); _colour("Colour", "hair", Looks.HAIRS + ["c23b6b", "3a5fa8"], lk.hair)
			_pick("Beard", "beard", Face.BEARDS.keys(), Face.BEARDS.values().map(func(h): return h[0])); _slide("Eyebrows", 0, 1, lk.get("brows", 1.0), func(v): lk.brows = v)
		"Gear":
			hud.label("Gear is optional. What you wear stops %d%% of the damage from every hit." % roundi(Looks.armour(Looks.worn("me", lk, rank)) * 100), list, 18, Hud.GOLD)
			_pick("Headgear", "hat", Looks.HATS, HAT_NAMES)
			var helmet := "helmet" in Looks.worn("me", lk, rank)
			for g in Looks.GEAR:
				if g in ["goggles", "headset", "nvg"] and not helmet: continue
				var a: float = Looks.GEAR[g][1]
				_tick(Looks.GEAR[g][0] + (" (stops %d%%)" % roundi(a * 100) if a > 0 else ""), g in lk.gear, _wear.bind(g))
			if not helmet: hud.label("Goggles, headset and night vision clip onto the helmet.", list, 15, Hud.DIM)

func _random() -> void:
	var g: Array = lk.gear; var hat: String = lk.hat; lk = Looks.of(str(randi()), {"body": lk.body}); lk.gear = g; lk.hat = hat
	for i in 14: lk.face[i] = clampf(randfn(0, 0.4), -1, 1)
	_fill(); stale = true
