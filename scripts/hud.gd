class_name Hud
extends CanvasLayer
## Title screen, on-screen information, phone/tablet apps, shops and command.

var main: Node
var hitmark := 0.0
var hurt := 0.0
var hurt_from := Vector3.ZERO
var black := 0.0
var speaking := {}
var root: Control
var over: Overlay
var panel: PanelContainer
var body: VBoxContainer
var title_lbl: Label
var nav: HBoxContainer
var icons: Icons
var sel := ""             # what is picked in the inventory or shop
var keys_t := 90.0        # shows the main keys for a while after joining
var app := ""
var toasts: VBoxContainer
var ceremony_box: Label
var ceremony_t := 0.0
var menu: Control
var menu_err: Label
var pick := ""
var target_fac := 1
var map_tex: ImageTexture
var map_thread: Thread
var fog_tex: ImageTexture
var stations := {}
var station := ""
var track := -1
var music: AudioStreamPlayer
var refresh_t := 0.0
var talking := ""
var talk_t := 0.0
const INK := Color("14181b")
const GOLD := Color("d9a520")
const APPS := ["Today", "Fun", "School", "War", "Medals", "Map", "Inventory", "My cars", "My guns", "Messages", "Calls", "Music", "Command", "Missiles", "People", "Controls", "Settings", "Sound", "Wiki", "Notes"]
const HOME := {"Every day": {"Today": "Things to do", "Fun": "Races, drifting, dogfights, parties", "School": "Learn to fly, one step at a time", "War": "Outposts, attacks and repairs", "Medals": "Your rank, medals and jet paint", "Map": "Find your way", "Inventory": "Everything you carry", "My cars": "Have one brought to you", "My guns": "Paint and silencers", "Messages": "Write to someone", "Calls": "Talk from far away", "Music": "Your songs"},
	"In charge": {"Command": "Orders, money, allies", "Missiles": "Launch control", "People": "Edit every character"}, "Help and settings": {"Controls": "What every key does", "Settings": "Mouse, driving, flying", "Sound": "Volumes", "Wiki": "Look things up", "Notes": "Write things down"}}

## The same box again for the drawn overlay, which needs a dozen of them every frame. Never change one of these.
var boxes := {}
func _box(c: Color, r := 8) -> StyleBoxFlat:
	var k := c.to_rgba32() * 64 + r
	if not boxes.has(k): boxes[k] = _sb(c, r)
	return boxes[k]
## The game holds the mouse while you play. Picture and speed runs set THUNDER_BACKGROUND, so they leave it to whoever is using the PC.
func _take_mouse() -> void:
	if not OS.has_environment("THUNDER_BACKGROUND"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _sb(c: Color, r := 8, m := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(m)
	return s

func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font_size = 17
	th.set_stylebox("normal", "Button", _sb(Color("2a3136"), 6, 9)); th.set_stylebox("hover", "Button", _sb(Color("3a444b"), 6, 9)); th.set_stylebox("pressed", "Button", _sb(Color("7a5c12"), 6, 9)); th.set_stylebox("disabled", "Button", _sb(Color("1d2225"), 6, 9))
	var fo := _sb(Color.TRANSPARENT, 6, 9); fo.set_border_width_all(2); fo.border_color = GOLD
	th.set_stylebox("focus", "Button", fo)
	th.set_stylebox("normal", "LineEdit", _sb(Color("0e1113"), 6, 9)); th.set_stylebox("normal", "TextEdit", _sb(Color("0e1113"), 6, 9))
	th.set_stylebox("panel", "PanelContainer", _sb(Color(INK, 0.96), 14, 18))
	th.set_color("font_color", "Label", Color("e8e6df")); th.set_constant("separation", "VBoxContainer", 8); th.set_constant("separation", "HBoxContainer", 8)
	root.theme = th
	add_child(root)
	slow = Slow.new(); slow.hud = self; slow.set_anchors_preset(Control.PRESET_FULL_RECT); slow.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(slow)
	over = Overlay.new(); over.hud = self; over.set_anchors_preset(Control.PRESET_FULL_RECT); over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(over)
	toasts = VBoxContainer.new()
	toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	toasts.offset_left = -430; toasts.offset_right = -20; toasts.offset_top = 20
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)
	ceremony_box = Label.new()
	ceremony_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ceremony_box.offset_top = 130; ceremony_box.offset_left = -500; ceremony_box.offset_right = 500
	ceremony_box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ceremony_box.add_theme_font_size_override("font_size", 34)
	ceremony_box.add_theme_color_override("font_outline_color", Color.BLACK); ceremony_box.add_theme_constant_override("outline_size", 10)
	ceremony_box.visible = false
	root.add_child(ceremony_box)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -560; panel.offset_right = 560; panel.offset_top = -385; panel.offset_bottom = 385
	panel.visible = false
	root.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	nav = HBoxContainer.new()
	v.add_child(nav)
	title_lbl = Label.new(); title_lbl.add_theme_font_size_override("font_size", 26)
	v.add_child(title_lbl)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	music = AudioStreamPlayer.new(); music.volume_db = -10; music.bus = "Music"; music.finished.connect(func(): _play(1)); add_child(music)
	icons = Icons.new(); add_child(icons)
	G.toast.connect(note)
	G.changed.connect(func(): refresh_t = 0.01 if panel.visible and app in ["Today", "Medals", "Command", "Calls", "Messages", "Inventory"] and not _editing() else 0.0)
	_menu()

func _editing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit or f is OptionButton and f.get_popup().visible

var squad := false # the list of squad orders is open
func busy() -> bool: return menu.visible or panel.visible

# ------------------------------------------------------------ small builders
func label(t: String, p: Node = null, size := 0, col := Color.TRANSPARENT) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if size: l.add_theme_font_size_override("font_size", size)
	if col.a > 0: l.add_theme_color_override("font_color", col)
	(p if p else body).add_child(l)
	return l
func button(t: String, fn: Callable, p: Node = null, on := true) -> Button:
	var b := Button.new()
	b.text = t; b.disabled = not on
	b.pressed.connect(fn)
	(p if p else body).add_child(b)
	return b
func row(p: Node = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	(p if p else body).add_child(h)
	return h
func flow(p: Node = null) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(p if p else body).add_child(h)
	return h
func edit(ph: String, p: Node = null, w := 200) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph; e.custom_minimum_size.x = w; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(p if p else body).add_child(e)
	return e
func options(items: Array, sel: int, fn: Callable, p: Node = null) -> OptionButton:
	var o := OptionButton.new()
	for i in items: o.add_item(str(i))
	o.select(clampi(sel, 0, items.size() - 1))
	o.item_selected.connect(fn)
	(p if p else body).add_child(o)
	return o
func money(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	for i in s.length(): o += s[i]; if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1: o += ","
	return ("-$" if n < 0 else "$") + o

# ------------------------------------------------------------ title screen
func _menu() -> void:
	menu = PanelContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	menu.add_theme_stylebox_override("panel", _sb(Color(INK, 0.9), 0, 46))
	menu.offset_right = 520
	root.add_child(menu)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_child(v)
	var em := TextureRect.new(); em.texture = D.emblem(0); em.custom_minimum_size = Vector2(76, 76); em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; em.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; v.add_child(em)
	label("THUNDER R", v, 62, GOLD)
	label("Version %s" % ProjectSettings.get_setting("application/config/version", "dev"), v, 14, DIM)
	label("Five militaries. One tense border.", v, 18, Color("a9b0b2"))
	button("Host my world (play as Bramblestar)", func(): _start(G.host_world.bind(true)), v)
	button("Play on my own", func(): _start(G.host_world.bind(false)), v)
	button("My character", my_look, v)
	var two := row(v); button("Dogfights", _arena_menu, two)
	button("Checkpoint (test)", func(): menu_error("Loading the checkpoint..."); await get_tree().process_frame; await get_tree().process_frame; G.main = null; get_tree().change_scene_to_file("res://checkpoint.tscn"), two)
	if G.has_save():
		var ng := {"sure": false}
		ng.b = button("New game", func():
			if not ng.sure:
				ng.sure = true; ng.b.text = "Start over? Click again to confirm"
				menu_err.text = "Your current world will be kept as a backup file."
				return
			var e := G.shelve_world()
			menu_err.text = e if e != "" else "Your old world is set aside. Choose how to play above to start a new one."
			if e == "": ng.b.visible = false, v)
	label("Join someone's world", v, 21)
	var ip := edit("Your friend's code, like K7F-2QX, or address" if Codes.ready_to_use() else "Host's address, e.g. 100.64.0.2", v)
	var nm := edit("Your name's first part, e.g. Fern", v)
	nm.max_length = 14
	label("You join as a trainee, so Fern becomes Fernpaw.", v, 14, Color("a9b0b2"))
	var names := D.FACTIONS.map(func(f): return f.name + (" (recommended)" if f.name == "Thunder" else ""))
	var fo := options(names, 0, func(_i): pass, v)
	button("Join", func():
		if ip.text.strip_edges() == "" or nm.text.strip_edges() == "": menu_error("Enter your friend's code and a name first."); return
		var c := Codes.read(ip.text)
		if c != "" and Codes.ready_to_use(): menu_error("Looking for your friend's game..."); G.join_code(c, nm.text, fo.selected); return
		menu_error("Connecting...")
		G.join_world(ip.text.strip_edges(), nm.text, fo.selected), v)
	menu_err = label("", v, 16, Color("ff9a7a"))
	button("Quit", func(): get_tree().quit(), v)

## The character editor for the player themself, from the title screen or the settings.
func my_look() -> void:
	var m: Dictionary = G.m() if main.in_world else {}; var now := Prefs.mine
	if not m.is_empty(): now = m.get("look", {})
	Wardrobe.show_for(self, Looks.of(m.get("id", "host"), now, m.get("fixed", "Bramblestar")), m.get("fac", 0), m.get("rank", 2), "My character", func(l):
		if not main.in_world or G.me == "host" or not G.is_host: Prefs.mine = l
		Prefs.save(main)
		if main.in_world: G.act("look", {"look": l}))

## Setting up a dogfight on the title screen.
var arena_box: PanelContainer
var ar := {"jet": 0, "goal": 2, "lv": 1, "net": false, "mode": 0}
func _arena_menu() -> void:
	menu.visible = false
	arena_box = PanelContainer.new(); arena_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); arena_box.add_theme_stylebox_override("panel", _sb(Color(INK, 0.9), 0, 40)); root.add_child(arena_box)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); arena_box.add_child(v)
	label("DOGFIGHT", v, 44, GOLD)
	var mh := row(v)
	for i in Arena.MODES.size(): button(Arena.MODES[i][0] + ("  (picked)" if ar.mode == i else ""), func(): ar.mode = i; arena_box.queue_free(); _arena_menu(), mh)
	label(Arena.MODES[ar.mode][1] + " This is separate from your world, so nothing you do here changes it.", v, 17, DIM)
	_jet_grid(v, Jetsmith.ALL[ar.jet], func(i): ar.jet = i; arena_box.queue_free(); _arena_menu())
	var h := row(v)
	for e in [["First to", Arena.GOALS.map(func(g): return "%d kills" % g), "goal"], ["Enemy pilots", Fun.LEVEL, "lv"], ["Players", ["Just me", "Others can join"], "net"]]:
		if e[2] == "goal" and ar.mode > 0: continue
		var l := label(e[0], h, 18); l.size_flags_horizontal = Control.SIZE_FILL; l.autowrap_mode = TextServer.AUTOWRAP_OFF
		options(e[1], int(ar[e[2]]), func(i): ar[e[2]] = i, h)
	label("If others can join, they use Join someone's world with your code, just like your normal world. The code is under Settings.", v, 15, DIM)
	var b := row(v)
	button("Back", func(): arena_box.queue_free(); menu.visible = true, b)
	button("Fight!", func(): arena_box.queue_free(); _start(G.host_arena.bind(int(ar.net) == 1, Arena.GOALS[ar.goal], ar.lv, Jetsmith.ALL[ar.jet], ar.mode)), b)

func _jet_grid(to: Control, now: String, pick: Callable) -> void:
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); to.add_child(g)
	for i in Jetsmith.ALL.size():
		var m: String = Jetsmith.ALL[i]
		var c := PanelContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.add_theme_stylebox_override("panel", _sb(Color("4a4020") if m == now else Color("2b333a"), 10, 10)); g.add_child(c)
		var v := VBoxContainer.new(); c.add_child(v)
		var t := TextureRect.new(); t.texture = Icons.get_pic(m); t.custom_minimum_size = Vector2(0, 96); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; v.add_child(t); t.set_meta("pic", m); t.add_to_group("jetpic")
		label(Jetsmith.SAY[m], v, 14, DIM)
		button(m + ("  (picked)" if m == now else ""), func(): pick.call(i), v)

## The page J opens during a dogfight.
func _arena() -> void:
	title_lbl.text = "Dogfight"
	var F: Fun = main.fun
	if not F.mine(): return
	var w: Dictionary = F.ev.who[G.me]
	label("Pick another jet and you start again behind your own side. It does not cost your team anything.", null, 16, DIM)
	_jet_grid(body, w.car, func(i): G.act("arena_set", {"car": Jetsmith.ALL[i]}); close())
	var h := row()
	if Arena.mode() == 0: button("Change side", func(): G.act("arena_set", {"side": 1 - int(w.side)}); close(), h)
	if G.is_host and F.ev.st == "done": button("Next round now", func(): G.act("arena_go"); close(), h)
	button("Settings", func(): open("Settings"), h)
	button("Back to the main menu", func(): Prefs.save(main); G.close(); main._left(""), h)

func _start(fn: Callable) -> void:
	var e: String = fn.call()
	if e != "": menu_error(e)
func menu_error(t: String) -> void: menu_err.text = t; menu.visible = true

func entered() -> void:
	menu.visible = false
	_take_mouse()
	map_thread = Thread.new()
	map_thread.start(_make_map)
	if not Prefs.mine.is_empty() and (G.me == "host" or not G.is_host): G.act("look", {"look": Prefs.mine})
	var m = G.m()
	if G.is_host: G.codes.changed.connect(_code_news)
	if G.s.has("arena"): return
	note("Welcome back, %s." % D.full_name(m) if m.rank > 0 else "Welcome to %s, %s. Press J to see what is happening today." % [D.FACTIONS[m.fac].name, D.full_name(m)])

func _exit_tree() -> void: if map_thread and map_thread.is_started(): map_thread.wait_to_finish()

func note(t: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(Color(INK, 0.86), 8, 11))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label(t, p, 16)
	toasts.add_child(p)
	if toasts.get_child_count() > 6: toasts.get_child(0).queue_free()
	var tw := p.create_tween()
	tw.tween_interval(6.5); tw.tween_property(p, "modulate:a", 0.0, 0.6); tw.tween_callback(p.queue_free)

func big(t: String) -> void: ceremony_box.text = t; ceremony_t = 5.0
func ceremony(d: Dictionary) -> void:
	ceremony_box.text = "%s\nis now %s, %s of %s" % [d.old, d.name, D.rank_name(d.rank), D.FACTIONS[d.fac].name] if d.old != d.name else "%s\nis promoted to %s" % [d.name, D.rank_name(d.rank)]
	ceremony_t = 6.0

func tick(dt: float) -> void:
	for t in get_tree().get_nodes_in_group("jetpic"): if t.texture == null: t.texture = Icons.get_pic(t.get_meta("pic"))
	if main.in_world and not busy(): keys_t -= dt
	hitmark -= dt; hurt = maxf(0, hurt - dt * 1.4); black = maxf(0, black - dt); ceremony_t -= dt
	ceremony_box.visible = ceremony_t > 0
	over.visible = main.in_world
	over.queue_redraw(); slow.visible = over.visible; slow_t -= dt
	if main.in_world and main.player: var now := "%s%s%s%s" % [main.player.weapon, main.player.veh != null, main.player.placed, panel.visible]; if slow_t <= 0.0 or now != slow_was: slow_t = 0.1; slow_was = now; slow.queue_redraw()
	if refresh_t > 0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): refresh_t = 0; _show() # never under someone's finger
	if talking != "":
		talk_t -= dt
		if not panel.visible or app != "talk": G.act("talk", {"id": talking, "on": false}); talking = ""
		elif talk_t <= 0: talk_t = 2.0; G.act("talk", {"id": talking})
	if map_thread and map_thread.is_started() and not map_thread.is_alive():
		map_tex = ImageTexture.create_from_image(map_thread.wait_to_finish())
		if panel.visible and app == "Map": _show()

func _input(e: InputEvent) -> void:
	if not main.in_world: return
	if e.is_action_pressed("menu"):
		if panel.visible: close()
		else: open("Settings")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("phone") and not _editing():
		if panel.visible: close()
		else: open("Phone")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map") and not panel.visible: open("Map")
	elif e.is_action_pressed("today") and not _editing() and (not panel.visible or app == "Today"):
		if panel.visible: close()
		else: open("Today")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("bag") and not _editing():
		if panel.visible and app == "Inventory": close()
		else: open("Inventory")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("help"): open("Controls")
	elif e.is_action_pressed("chat") and not panel.visible: open("Messages"); get_viewport().set_input_as_handled()
	elif panel.visible and e.is_action_pressed("use") and not _editing() and app.begins_with("shop"): close(); get_viewport().set_input_as_handled()

func close() -> void:
	panel.visible = false
	Prefs.save(main)
	_take_mouse()

func open(a: String) -> void:
	if G.s.has("arena") and not a in ["Settings", "Controls", "Sound"]: a = "Arena"
	app = a
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show()

func _clear() -> void:
	for c in body.get_children(): body.remove_child(c); c.queue_free()
	for c in nav.get_children(): nav.remove_child(c); c.queue_free()

func _show() -> void:
	_clear()
	var m = G.m()
	if m.is_empty(): return
	_bar_top()
	title_lbl.text = app
	match app:
		"Phone": _phone(m)
		"Controls": _controls()
		"Map": _map()
		"My cars": _garage(m)
		"Today": _today(m)
		"Fun": _fun(m)
		"School": _school(m)
		"War": _war(m)
		"Medals": _medals(m)
		"Messages": _messages(m)
		"Calls": _calls(m)
		"Notes": _notes(m)
		"Wiki": _wiki("")
		"Music": _music()
		"Inventory": _bag(m)
		"My guns": _guns(m)
		"Command": _command(m)
		"Missiles": _missiles(m)
		"People": _people()
		"Sound": _sound()
		"Settings": _settings()
		"Arena": _arena()

# ------------------------------------------------------------ apps
func _make_map() -> Image:
	var n := 640
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var p := (Vector2(x, y) / n * 2.0 - Vector2.ONE) * W.HALF
			var h := W.raw(p)
			var hx := W.raw(p + Vector2(75, 75))
			var c: Color = W.color(p, Vector4(h, 99, -1, -1), 0.0)
			c = c.lightened(clampf((hx - h) * 0.012, 0, 0.3)) if hx > h else c.darkened(clampf((h - hx) * 0.012, 0, 0.3))
			if h < 0: c = Color("3f6f86")
			im.set_pixel(x, y, c)
	return im

func _map() -> void:
	title_lbl.text = "Map and GPS"
	if map_tex == null: label("Drawing the map. One moment."); return
	var h := row()
	var mv := MapView.new()
	mv.hud = self
	mv.custom_minimum_size = Vector2(660, 540)
	mv.clip_contents = true
	h.add_child(mv)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	label("Click to set a route. Scroll to zoom, drag to move.", v, 15, Color("a9b0b2"))
	if main.gps != Vector2.INF: button("Clear route", func(): main.set_gps(Vector2.INF); _show(), v)
	if not G.m().job.is_empty(): button("Route to my duty", func(): var j = G.m().job; var p: Vector3 = j.steps[j.step].pos; main.set_gps(Vector2(p.x, p.z)); close(), v)
	var f: int = G.m().fac
	for b in G.m().homes:
		if W.sites[b[0]].type == "mansion": button("Home (my mansion)", func(): main.set_gps(W.sites[b[0]].c + Vector2(0, 20)); close(), v)
	_find_buttons(G.m(), v)
	for s in W.sites:
		if G.mapped(f, s.c) and s.c.distance_to(D.FACTIONS[f].center) < 9000: button(s.name, func(): var e: Vector2 = s.c + (s.gates[0] * 0.3); main.set_gps(e); close(), v)
	label("Dark areas are unmapped. Walk them, then hand your map in at the command table.", v, 15, Color("a9b0b2"))

func _medals(m: Dictionary) -> void:
	title_lbl.text = "Rank and medals"
	var c := card(null, Color("2b2716")); var pt := Honours.points(m)
	label("%s, %s" % [D.full_name(m), D.rank_name(m.rank)], c, 21, GOLD)
	if m.rank < Honours.NEED.size():
		var nd: int = Honours.NEED[m.rank]
		label("%d of %d points towards %s. %s" % [mini(pt, nd), nd, D.rank_name(m.rank + 1), "You have been put forward. The commander decides!" if Honours.ready(m) else "Duties, fights, repairs and rescues all count."], c, 16)
		var pb := ProgressBar.new(); pb.max_value = nd; pb.value = mini(pt, nd); pb.show_percentage = false; pb.custom_minimum_size.y = 12; c.add_child(pb)
	else: label("%d points. There is nothing higher than this." % pt, c, 16)
	if m.rank >= 5:
		for q in G.s.members.values():
			if q.bot or q.fac != m.fac or q.id == m.id or not Honours.ready(q): continue
			var h := row(c); label("%s is ready to be %s" % [D.full_name(q), D.rank_name(q.rank + 1)], h, 17)
			button("Promote", func(): G.act("rank", {"id": q.id, "rank": q.rank + 1}); refresh_t = 0.4, h)
	label("Medals", null, 21, GOLD)
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); body.add_child(g)
	var have: Array = m.get("medals", [])
	for k in Honours.MEDALS:
		var e: Array = Honours.MEDALS[k]; var got: bool = k in have
		var h := row(card(g, Color("2b2716") if got else Color.TRANSPARENT)); h.get_parent().get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r := Medal.new(); r.cols = e[4]; r.got = got; r.custom_minimum_size = Vector2(44, 58); h.add_child(r)
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		label(k, v, 18, GOLD if got else Color.TRANSPARENT); label(e[0] if got else "%s   %d of %d" % [e[0], mini(Honours.count(m, e[1]), e[2]), e[2]], v, 15, DIM)
	label("Aircraft paint", null, 21, GOLD)
	label("Whatever you fly wears your colours, with a mark by the cockpit for every aircraft you shoot down. You have %d." % m.get("kills", 0), null, 16)
	var fl := flow()
	for p in Honours.PAINT:
		var e: Array = Honours.PAINT[p]; var own: bool = p == "Standard" or p in m.get("liv", []); var on: bool = m.get("livery", "Standard") == p
		var t: String = p if own else ("%s  $%d" % [p, e[2]] if m.get("kills", 0) >= e[3] else "%s  (shoot down %d)" % [p, e[3]])
		var b := button(t, func(): G.act("coat", {"p": p}); refresh_t = 0.4, fl, not on and (own or m.get("kills", 0) >= e[3] and m.money >= e[2]))
		if e[0] != "": var im := Image.create(36, 22, false, Image.FORMAT_RGB8); im.fill(Color(e[0])); im.fill_rect(Rect2i(24, 0, 12, 22), Color(e[1])); b.icon = ImageTexture.create_from_image(im)
		if on: b.add_theme_color_override("font_disabled_color", GOLD)

class Medal extends Control:
	var cols := []; var got := false
	func _draw() -> void:
		var a := 1.0 if got else 0.28; var c := Color(cols[0], a); var d := Color(cols[1], a); var x := size.x / 2
		draw_colored_polygon(PackedVector2Array([Vector2(x - 11, 2), Vector2(x + 11, 2), Vector2(x + 11, 24), Vector2(x, 31), Vector2(x - 11, 24)]), c); draw_rect(Rect2(x - 3.5, 2, 7, 26), d)
		var g := Color(Color("d9b24a") if got else Color("8c8f92"), 1.0 if got else 0.4)
		draw_circle(Vector2(x, 42), 13, g); draw_arc(Vector2(x, 42), 10.5, 0, TAU, 28, g.darkened(0.3), 1.5)
		var s := PackedVector2Array(); for i in 10: s.append(Vector2(x, 42) + Vector2.from_angle(-PI / 2 + i * PI / 5) * (8.0 if i % 2 == 0 else 3.4))
		draw_colored_polygon(s, g.lightened(0.45) if got else g.darkened(0.25))

func _garage(m: Dictionary) -> void:
	label("Your own cars and aircraft. Have one brought to you wherever you are.")
	var l = G.s.vehicles.values().filter(func(v): return v.owner == m.id)
	if l.is_empty(): label("You do not own any yet. The dealership in town sells them.")
	for v in l:
		var h := row()
		label("%s   %d m away   Fuel %d%%%s" % [v.model, int(v.pos.distance_to(m.pos)), int(v.fuel * 100), "   Wrecked" if v.hp <= 0 else ""], h)
		button("Bring it here", func(): G.act("valet", {"veh": v.id}); close(), h, v.hp > 0)
		button("Show the way", func(): main.set_gps(Vector2(v.pos.x, v.pos.z)); close(), h)
	label("Aircraft", null, 20)
	label("The base helicopters stand on the helipads and the jets by the runway. As commander you can fly any of them; others need the Pilot role." if m.rank >= 5 else "Pilots can fly the base helicopters and jets.")
	var h2 := row()
	_find_buttons(m, h2)
	label(("Helicopter: hold Space until it lifts off. Point the mouse and the nose follows: back is down and faster, forward is up. W S pitch, A D roll, as far as you like. Space and Ctrl change the power, and Shift makes it hover by itself." if Player.tilt and Player.sim else "Helicopter: the mouse tilts it. Pull back to dip the nose and speed up, push forward to climb, sideways to bank. W cruises, Shift levels out into a hover, Space goes up and Ctrl lands." if Player.tilt else "Helicopter: hold Space to go up and Ctrl to come down, W and S to move, A and D to turn.") + "\nJet: hold W for power, then push the mouse up at about 130 mph to lift off. A and D steer on the ground and roll it in the air. Hold one to roll right over.", null, 16, Color("a9b0b2"))

func _nearest(m: Dictionary, kind: String) -> Dictionary:
	var best := {}
	for v in G.s.vehicles.values(): if D.VEHICLES[v.model].kind == kind and v.fac == m.fac and v.owner in ["", m.id] and v.hp > 0 and (best.is_empty() or v.pos.distance_to(m.pos) < best.pos.distance_to(m.pos)): best = v
	return best

func _find_buttons(m: Dictionary, box: Container) -> void:
	for si in [17, 18]:
		var st: Dictionary = W.sites[si]
		if W.welcome(5 if si == 17 else 7, m.fac): button("Air station (lots of jets)" if si == 17 else "Airport", func(): main.set_gps(st.c + st.gates[0] * 0.7); close(), box)
	for k in [["Nearest helicopter", "heli"], ["Nearest jet or plane", "jet"]]:
		var v := _nearest(m, k[1])
		if not v.is_empty(): button(k[0], func(): main.set_gps(Vector2(v.pos.x, v.pos.z)); close(), box)

func card(p: Node = null, c := Color("20262a")) -> VBoxContainer:
	var o := PanelContainer.new()
	o.add_theme_stylebox_override("panel", _sb(c, 10, 12))
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(p if p else body).add_child(o)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4)
	o.add_child(v)
	return v

const DIM := Color("a9b0b2")
const GREEN := Color("8fd19e")
## What you are doing now, what you can join, and what you could do by yourself.
## One line at the top of the J page for whatever is on, or the way to the fun page.
func _fun_line() -> void:
	var h := row(card())
	var e: Dictionary = main.fun.ev
	if main.fun.mine():
		label(main.fun.title(), h, 19, GOLD)
		if e.st == "join" and e.by == G.me: button("Start now", func(): G.act("fun_now"); close(), h)
		if e.st == "go" and not e.k in ["duel", "school"]: button("Put me back on the road", func(): G.act("fun_reset"); close(), h)
		button("Leave", func(): G.act("fun_quit"); close(), h)
	elif not e.is_empty() and e.st == "join":
		label("%s is about to start" % main.fun.title(), h, 19, GOLD); button("Join in", func(): G.act("fun_join", {"car": fun_car}); close(), h)
	elif not main.fun.party.is_empty():
		label("There is a party at the mansion", h, 19, GOLD); button("Show me the way", func(): main.set_gps(W.sites[15].c + Fun.FLOOR); close(), h)
	else: label("Flying lessons, races, drift contests, dogfights and parties", h, 17); button("Flying school", func(): open("School"), h); button("Have some fun", func(): open("Fun"), h)

var fun_car := ""
var fun_tr := 0
var fun_lv := 1
var fun_team := true
func _fun(m: Dictionary) -> void:
	title_lbl.text = "Fun"
	var F: Fun = main.fun
	var busy_: bool = not F.ev.is_empty()
	if busy_ or not F.party.is_empty(): _fun_line()
	label("You are taken there and brought back afterwards. Vehicles are lent to you, so nothing you own gets damaged.", null, 16, DIM)
	var wins: Dictionary = m.get("fun", {}); var best: Dictionary = G.s.get("best", {})
	var h0 := row(); var rl := label("Rivals", h0, 17); rl.size_flags_horizontal = Control.SIZE_FILL; rl.custom_minimum_size.x = 70
	options(Fun.LEVEL, fun_lv, func(i): fun_lv = i, h0)
	label("Harder rivals mean bigger prizes.", h0, 15, DIM)
	# races
	var c := card(); label("Street race", c, 21, GOLD)
	var T: Dictionary = Fun.TRACKS[fun_tr]
	var h := row(c)
	options(Fun.TRACKS.map(func(t): return t.name), fun_tr, func(i): fun_tr = i; fun_car = ""; _show(), h)
	var own: Array = G.s.vehicles.values().filter(func(v): return v.owner == m.id and D.VEHICLES[v.model].kind in ["car", "bike"]).map(func(v): return v.model)
	var cars: Array = []
	for x in own + (Fun.ROUGH if T.has("dirt") else Fun.FAST_CARS): if not x in cars: cars.append(x)
	if T.has("dirt"): cars.sort_custom(func(a, b): return int(a in Fun.ROUGH) > int(b in Fun.ROUGH))
	if not fun_car in cars: fun_car = cars[0]
	options(cars, cars.find(fun_car), func(i): fun_car = cars[i], h)
	button("Race!", func(): G.act("fun_start", {"k": "race", "tr": fun_tr, "lv": fun_lv, "car": fun_car}); close(), h, not busy_)
	var rec: Array = best.get("race%d" % fun_tr, [])
	label(T.info + ("  Record: %s by %s." % [Fun.clock(rec[0]), rec[1]] if rec.size() > 0 else "  No record yet.") + "  You have won %d." % wins.get("race", 0), c, 16)
	# drifting
	c = card(); label("Drift contest", c, 21, GOLD)
	h = row(c); label("90 seconds at the drift park near the mansion. Hold Space in the bends and keep sliding.", h, 16)
	button("Drift!", func(): G.act("fun_start", {"k": "drift", "lv": fun_lv, "car": fun_car if fun_car in Fun.FAST_CARS + own else "Brawler 70"}); close(), h, not busy_)
	rec = best.get("drift", [])
	label(("Record: %d by %s." % [int(rec[0]), rec[1]] if rec.size() > 0 else "No record yet.") + "  You have won %d.  Car: the one picked above." % wins.get("drift", 0), c, 16, DIM)
	# dogfights
	c = card(); label("Dogfight training", c, 21, GOLD)
	h = row(c); label("Fighters start in the air. Pretend bullets, so nobody gets hurt.", h, 16)
	options(["Together against rivals", "Everyone for themselves"], 0 if fun_team else 1, func(i): fun_team = i == 0, h)
	button("Fight!", func(): G.act("fun_start", {"k": "duel", "lv": fun_lv, "team": fun_team}); close(), h, not busy_)
	label("Get %d hits to win. Crashing costs you a point. You have won %d." % [Fun.DUEL_GOAL, wins.get("duel", 0)], c, 16, DIM)
	# parties
	c = card(); label("Party at the mansion", c, 21, GOLD)
	h = row(c); label("Music, a dance floor, cake and everyone you know, for five minutes.", h, 16)
	if F.party.is_empty(): button("Throw a party  $%d" % Fun.PARTY_COST, func(): G.act("fun_party"); main.set_gps(W.sites[15].c + Fun.FLOOR); close(), h, m.money >= Fun.PARTY_COST)
	else: button("Show me the way", func(): main.set_gps(W.sites[15].c + Fun.FLOOR); close(), h)
	label("There is one every third evening anyway. Allies come too, and like you more for it.", c, 16, DIM)

func _war(m: Dictionary) -> void:
	title_lbl.text = "War"
	var F: Front = main.front; var s: Dictionary = Front.S()
	if s.is_empty(): label("There is no war here."); return
	var mine := func(f: int) -> bool: return G.allied(f, m.fac)
	if not s.atk.is_empty():
		var a: Dictionary = s.atk; var i := int(a.post); var ours: bool = int(a.f) == m.fac
		if ours or mine.call(int(s.posts[i].own)):
			var c := card(null, Color("20302a") if ours else Color("3a2320")); var h := row(c)
			label(("Our squad is on its way to %s" if ours else "%s is under attack!") % Front.site(i).name if a.real or ours else "%s is about to be attacked!" % Front.site(i).name, h, 20, GREEN if ours else Color("ff9a7a"))
			button("Show me the way", func(): main.set_gps(Front.mid(i)); close(), h)
	label("Stand by the flag to take a place. Nobody from the other side can be left near it.", null, 16, DIM)
	for g in [["Ours", true], ["Theirs", false]]:
		label(g[0], null, 21, GOLD)
		for i in s.posts.size():
			var p: Dictionary = s.posts[i]; var st: Dictionary = Front.site(i); var own := int(p.own)
			if mine.call(own) != g[1]: continue
			var c := card(); var h := row(c)
			label("%s   (%s)" % [st.name, Front.WHAT[st.kind]], h, 19, D.FACTIONS[own].col.lightened(0.25))
			button("Show me the way", func(): main.set_gps(Front.mid(i)); close(), h)
			if G.at_war(own, m.fac) and m.rank == 5: button("Send a squad  $3,000", func(): G.act("post_go", {"i": i}); _show(), h, s.atk.is_empty())
			var km := Vector2(m.pos.x, m.pos.z).distance_to(st.c) / 1000.0
			label("%s, %d soldiers, %.1f km away.%s  %s" % [D.FACTIONS[own].name, int(p.gar), km, "" if not Front.down("p%d" % i) else "  WRECKED, being mended.", Front.WHY[st.kind]] + ("" if g[1] or G.at_war(own, m.fac) else "  You are not at war with them."), c, 15, DIM)
	if m.rank == 5:
		var foes := range(5).filter(func(f): return G.at_war(m.fac, f))
		if foes.size() > 0:
			label("Bomb their base", null, 21, GOLD); var h := flow()
			for f in foes: button("Send bombers to %s  $4,000" % D.FACTIONS[f].name, func(): G.act("bombers", {"f": f}); _show(), h)
	var l: Array = s.hurt.keys().filter(func(k): return mine.call(F.key_owner(k)) and (k[0] == "r" or s.hurt[k].down))
	label("Needs mending", null, 21, GOLD)
	if l.is_empty(): label("Everything we have is in one piece.", null, 16, DIM)
	for k in l:
		var h := row(card())
		label("%s   %s" % [F.title(k), "%d holes%s" % [s.hurt[k].pits.size(), ", shut" if s.hurt[k].pits.size() >= Front.SHUT else ""] if k[0] == "r" else "%d%% mended" % int(s.hurt[k].hp * 100)], h, 17)
		button("Show me the way", func(): main.set_gps(F.spot_of(k)); close(), h)
	if not l.is_empty(): label("The engineers get there in the end. Hold E next to it to help, for $150 a time.", null, 15, DIM)

func _school(m: Dictionary) -> void:
	title_lbl.text = "Flying school"
	var busy_: bool = not main.fun.ev.is_empty()
	if busy_: _fun_line()
	var done: Array = m.get("school", [])
	label("Short lessons with an aircraft on loan. You cannot break anything, and you are brought back afterwards. The first time you pass each one you get $%d." % School.PRIZE, null, 16, DIM)
	var left_ := School.LESSONS.size() - done.size()
	label("You have your wings! You may fly your military's planes and helicopters." if School.wings(m) else ("Pass %s to get your wings. Then you may fly your military's planes and helicopters, whatever your job is." % ("all five" if done.is_empty() else ("the last one" if left_ == 1 else "%d more" % left_))), card(null, Color("2b2716")), 18, GOLD)
	for i in School.LESSONS.size():
		var L: Dictionary = School.LESSONS[i]
		var h := row(card(null, Color("22352a") if i in done else Color("2b333a")))
		var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
		label("%d.  %s%s" % [i + 1, L.name, "   Passed" if i in done else ""], v, 20, GREEN if i in done else GOLD); label(L.info, v, 16)
		button("Again" if i in done else "Start", func(): G.act("fun_start", {"k": "school", "les": i}); close(), h, not busy_)

func _today(m: Dictionary) -> void:
	title_lbl.text = "Today with %s" % D.FACTIONS[m.fac].name
	var c := card(null, Color("2b2716"))
	if m.job.is_empty():
		label("You are free right now", c, 21, GOLD)
		label("Pick anything below. Patrols leave every few minutes, so there is always one to catch.", c, 16)
	else:
		var st: Dictionary = m.job.steps[m.job.step]
		label("You are doing: %s" % m.job.name, c, 21, GOLD)
		for i in m.job.steps.size(): label(("Done   " if i < m.job.step else ("Now    " if i == m.job.step else "Next   ")) + m.job.steps[i].t, c, 16, GREEN if i < m.job.step else Color.TRANSPARENT)
		var h := row(c)
		button("Show me the way", func(): main.set_gps(Vector2(st.pos.x, st.pos.z)); close(), h)
		button("Stop doing this", func(): G.act("quit"), h)
	_fun_line()
	label("Join in", null, 21, GOLD)
	var ops: Array = G.s.get("ops", {}).values().filter(func(o): return o.fac == m.fac)
	ops.sort_custom(func(a, b): return [int(a.state != "gather"), a.left] < [int(b.state != "gather"), b.left])
	if ops.is_empty(): label("Nothing is leaving this minute. %s will have the next one posted shortly." % D.FACTIONS[m.fac].deputy if G.s.auto else "%s is not running the day. The commander can switch that on in Command." % D.FACTIONS[m.fac].deputy)
	for o in ops:
		var k := card()
		var h := row(k)
		var mine: bool = m.job.get("op", "") == o.id
		label(o.name, h, 19)
		var gone: bool = o.state == "out" and not o.kind in ["jets", "drill", "scramble"]
		var no_fly: bool = o.kind in ["jets", "scramble"] and not G.may_fly(m)
		label("Out now" if o.state == "out" else ("Leaving now" if o.left < 1 else "Leaves in %d:%02d" % [int(o.left) / 60, int(o.left) % 60]), h, 16, DIM if gone else GREEN).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		button("Joined" if mine else ("Pilots only" if no_fly else ("Left already" if gone else "Join")), func(): G.act("join", {"op": o.id}); main.set_gps(Vector2(o.pos.x, o.pos.z)); close(), h, not mine and not gone and not no_fly)
		label("Led by %s.  %s  Pays $%d." % [D.full_name(G.s.members[o.lead]) if G.s.members.has(o.lead) else "someone", o.info, D.JOBS[o.name].pay], k, 15, DIM)
	label("Do something yourself", null, 21, GOLD)
	for g in D.JOB_GROUPS:
		var h := row()
		label(g, h, 16, DIM).custom_minimum_size.x = 150; h.get_child(0).size_flags_horizontal = Control.SIZE_FILL
		var fl := flow(h)
		for j in D.JOB_GROUPS[g]:
			if j in ["Air recon", "Helicopter rescue"] and not G.may_fly(m): continue
			if j == "Steal intel" and m.rank < 1: continue
			var bt := button("%s  $%d" % [j, D.JOBS[j].pay], func(): G.act("take", {"job": j, "target": target_fac}), fl, m.job.get("name", "") != j)
			bt.tooltip_text = D.JOBS[j].desc
	label("Who is doing what", null, 21, GOLD)
	var busy = G.s.members.values().filter(func(q): return q.fac == m.fac and q.id != m.id and q.named)
	var gr := GridContainer.new(); gr.columns = 2; gr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body.add_child(gr)
	for q in busy: label("%s:  %s" % [D.full_name(q), what(q)], gr, 15)
	label("About you", null, 21, GOLD)
	label("%s, %s. Role: %s. Balance %s, daily wage %s." % [D.full_name(m), D.rank_name(m.rank), m.role, money(m.money), money(G.s.wages[m.rank])], null, 16)
	if G.s.members.has(m.mentor): label("Your mentor is %s." % D.full_name(G.s.members[m.mentor]), null, 16)
	for t in G.s.members.values():
		if t.mentor == m.id and not t.bot:
			var r := row()
			label("You are mentoring %s." % D.full_name(t), r)
			button("Recommend for promotion", func(): G.act("recommend", {"id": t.id}), r, not t.rec)
	label("Recent news", null, 21, GOLD)
	for i in range(G.s.log.size() - 1, maxi(-1, G.s.log.size() - 14), -1): label("Day %d, %02d:00   %s" % [G.s.log[i][0], int(G.s.log[i][1]), G.s.log[i][2]], null, 15, Color("b9bfc0"))

func what(q: Dictionary) -> String:
	if not q.bot: return ("Playing: " + (q.job.name if not q.job.is_empty() else "free")) if q.on or q.id == G.me else "Not playing right now"
	return q.get("doing", "On base") if q.get("doing", "") != "" else "On base"

func _names(m: Dictionary, humans := false) -> Array:
	return G.s.members.values().filter(func(q): return q.id != m.id and q.named and (not q.bot if humans else (q.fac == m.fac or not q.bot)))

func _messages(m: Dictionary) -> void:
	var ids := ["all"]
	var nm := ["Everyone in %s" % D.FACTIONS[m.fac].name]
	for q in _names(m): ids.append(q.id); nm.append(D.full_name(q))
	if not pick in ids: pick = "all"
	options(nm, ids.find(pick), func(i): pick = ids[i]; _show())
	var h := row()
	var e := edit("Write a message", h, 500)
	var send := func(_x = ""): if e.text.strip_edges() != "": G.act("msg", {"to": pick, "id": pick, "text": e.text}); e.text = ""; e.release_focus()
	e.text_submitted.connect(send)
	button("Send", send, h)
	for i in range(G.s.msgs.size() - 1, -1, -1):
		var x: Dictionary = G.s.msgs[i]
		if not G.s.members.has(x.from): continue
		var fr: Dictionary = G.s.members[x.from]
		var show: bool = (pick == "all" and x.to == "all" and fr.fac == m.fac) or (pick != "all" and ((x.from == m.id and x.to == pick) or (x.from == pick and x.to == m.id)))
		if show: label("%s:  %s" % [D.full_name(fr), x.text], null, 17, GOLD if x.from == m.id else Color.TRANSPARENT)

func _calls(m: Dictionary) -> void:
	label("On a call, hold V to speak. Distance does not matter.")
	var l := _names(m, true).filter(func(q): return q.on or q.id == G.me)
	if l.is_empty(): label("Nobody else is online right now.")
	for q in l:
		var h := row()
		var both: bool = q.call == m.id and m.call == q.id
		label(D.full_name(q) + ("   On a call with you" if both else ("   Ringing..." if m.call == q.id else ("   Calling you!" if q.call == m.id else ""))), h)
		button("Hang up" if m.call == q.id else ("Answer" if q.call == m.id else "Call"), func(): G.act("call", {"id": q.id}), h)

func _notes(m: Dictionary) -> void:
	var t := TextEdit.new()
	t.text = m.notes; t.custom_minimum_size.y = 430; t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY; t.placeholder_text = "Write anything here."
	body.add_child(t)
	button("Save note", func(): G.act("notes", {"text": t.text}); note("Note saved."); t.release_focus())

func articles() -> Dictionary:
	var a := {}
	var f: int = G.m().fac
	for i in 5:
		var F: Dictionary = D.FACTIONS[i]
		var st: String = "Our own." if i == f else ["Neutral", "Allied with us", "At war with us"][G.s.pact[f][i]] + ". Standing: %d." % int(G.s.rel[f][i])
		a[F.name] = "%s is led by %s with %s as deputy.\nLand: %s.\nTowns: %s and %s.\nVehicles: %s.\nRelations: %s" % [F.name, "Bramblestar" if i == 0 else F.leader, F.deputy, F.land, F.towns[0], F.towns[1], ", ".join(PackedStringArray(_uniq(D.FLEETS[i]))), st]
		for t in F.towns: a[t] = "%s is a town in %s's land. It has a grocery store, gun shop, car dealership, petrol station, diner, police station and furniture shop, plus houses for sale." % [t, F.name]
	a["Ranks"] = "Trainee, Soldier, Officer, General, Deputy, Commander. Names change with rank: a trainee's ends in paw, a commander's in star. A mentor recommends, the commander decides, and a ceremony marks the day."
	for j in D.JOBS: a[j] = "%s\nPays $%d on completion." % [D.JOBS[j].desc, D.JOBS[j].pay]
	for w in D.WEAPONS: var x: Dictionary = D.WEAPONS[w]; a[w] = "Magazine %d. Muzzle velocity %d m/s. Price $%d. Bullets drop over distance, so aim high at range." % [x.mag, int(x.v), x.price] if x.slot != 2 else "For close quarters. Quiet. $%d." % x.price
	for v in D.VEHICLES: var x: Dictionary = D.VEHICLES[v]; a[v] = "Top speed %d mph. Seats %d. %s" % [int(x.top * 2.237), x.seats, "Military issue." if x.has("mil") else "Price %s." % money(x.price)]
	a["Medics"] = "When you are badly hurt you go down instead of dying. A teammate can help you up, and a medic is quicker. Otherwise you wake in hospital with a bill, or in a cell if you fell inside an enemy base."
	a["Towns"] = "The high street has shops, cafes and a bakery, a bank, a cinema and the town hall. There is a church, a school, parks and a square too, with houses and gardens all round. Food, cars, guns and furniture are sold in the marked shops."
	a["Fun"] = "Press J and choose Have some fun for street races, drift contests, dogfight training and parties at the mansion. Vehicles are lent to you, and you go back to where you were afterwards. The Drift Park down the drive from the mansion is open all the time."
	a["Police"] = "Every town has police. Speeding gets you a fine, and a third ticket in one day gets you chased. Hurting civilians or officers makes you wanted straight away, up to three stars. Break their line of sight and stay away to lose a star at a time, or stand still to give yourself up. Officers will not follow you onto a military base. If you are arrested you can wait out your sentence, pay bail, or crouch and pick the lock, which makes you wanted again."
	a["Rescue"] = "Ambulance call: treat the casualty, park the ambulance next to them, load them, then stop outside the base hospital. Helicopter rescue: hover under 45 metres above the casualty and hold E while the basket goes down and comes back up, then land at the helipads. From a helicopter you can also winch up wounded teammates."
	a["Spying"] = "Guards see you from much closer when you crouch, and less well at night. Gunfire brings everyone. If you are caught, pick the lock on your cell and get home."
	a["Controls"] = "WASD move, Shift run, Ctrl crouch, Space jump, E use, R reload (next song in a car), 1 to 9 for your quick bar, mouse wheel for weapons, I inventory, G grenade, H bandage, Q squad orders, F torch, C camera, V talk nearby, B radio, T message, M map, Tab phone, J today's plan, Esc settings.\nHelicopter: Space up, Ctrl down. Plane: hold W to take off, the mouse moves the flaps, A and D roll, N changes how much the gyro helps. Realistic flying is a switch in Settings. C changes between outside and cockpit view."
	return a
func _uniq(l: Array) -> Array:
	var o := []
	for x in l: if not x in o: o.append(x)
	return o

func _wiki(q: String) -> void:
	title_lbl.text = "Wiki"
	var e := edit("Search militaries, towns, vehicles, weapons, jobs")
	var v := VBoxContainer.new()
	body.add_child(v)
	var a := articles()
	var go := func(t: String):
		for c in v.get_children(): c.queue_free()
		var n := 0
		for k in a:
			if t != "" and not (t.to_lower() in k.to_lower() or t.to_lower() in a[k].to_lower()): continue
			if t == "" and n > 8: break
			label(k, v, 21, GOLD); label(a[k], v, 16)
			n += 1
		if n == 0: label("Nothing found for \"%s\"." % t, v)
	e.text_changed.connect(go)
	go.call(q)

func _scan_music() -> void:
	stations.clear()
	DirAccess.make_dir_recursive_absolute("user://music")
	var add := func(nm: String, dir: String):
		var l := []
		for f in DirAccess.get_files_at(dir): if f.get_extension().to_lower() in ["mp3", "ogg", "wav"]: l.append(dir + "/" + f)
		if l.size() > 0: stations[nm] = l
	add.call("My music", "user://music")
	for d in DirAccess.get_directories_at("user://music"): add.call(d, "user://music/" + d)

func _music() -> void:
	_scan_music()
	label("Put your Suno songs (mp3, ogg or wav) in the music folder. Each folder inside it becomes its own radio station. In a car, press R for the next song.")
	button("Open the music folder", func(): OS.shell_open(ProjectSettings.globalize_path("user://music")))
	if stations.is_empty(): label("No songs found yet.")
	for n in stations:
		var h := row()
		label("%s (%d songs)" % [n, stations[n].size()], h, 19)
		button("Play", func(): station = n; track = -1; _play(1); _show(), h)
	if music.playing:
		label("Now playing: %s" % stations.get(station, [""])[track].get_file().get_basename() if stations.has(station) else "", null, 18, GOLD)
		var h := row()
		button("Next", func(): _play(1); _show(), h); button("Stop", func(): music.stop(); _show(), h)

func next_track() -> void:
	_scan_music()
	if stations.is_empty(): note("No songs yet. Add some from Phone > Music."); return
	if not stations.has(station): station = stations.keys()[0]; track = -1
	elif track + 1 >= stations[station].size(): station = stations.keys()[(stations.keys().find(station) + 1) % stations.size()]; track = -1
	_play(1)
	if track >= 0: note("%s: %s" % [station, stations[station][track].get_file().get_basename()])

func _play(d: int) -> void:
	if not stations.has(station): return
	var l: Array = stations[station]
	track = (track + d) % l.size()
	var p: String = l[track]
	var s: AudioStream
	match p.get_extension().to_lower():
		"mp3": s = AudioStreamMP3.load_from_file(p)
		"ogg": s = AudioStreamOggVorbis.load_from_file(p)
		"wav": s = AudioStreamWAV.load_from_file(p)
	if s == null: note("Could not play %s." % p.get_file()); return
	music.stream = s
	music.play()

func frame() -> StyleBoxFlat: var b := _sb(Color.TRANSPARENT, 6, 0); b.set_border_width_all(2); b.border_color = GOLD; return b
func soon() -> void: get_tree().create_timer(0.2).timeout.connect(func(): if panel.visible and not _editing(): (shop(app) if app.begins_with("shop") else _show()))

## Back to the phone on the left, close on the right.
func _bar_top() -> void:
	if app != "Phone" and not G.s.has("arena"): var b := button("<  Phone", open.bind("Phone"), nav); b.focus_mode = Control.FOCUS_NONE
	var l := label("", nav); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var x := button("Close  (Esc)", close, nav); x.focus_mode = Control.FOCUS_NONE

func _phone(m: Dictionary) -> void:
	title_lbl.text = "Phone"
	for g in HOME:
		var l: Array = HOME[g].keys().filter(func(a): return not (a == "Command" and m.rank < 3 or a == "Missiles" and m.rank < 5 or a == "People" and not G.is_host))
		if l.is_empty(): continue
		label(g, null, 18, GOLD)
		var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 10); gr.add_theme_constant_override("v_separation", 10); body.add_child(gr)
		for a in l: var t := Tile.make(self, a, HOME[g][a], Vector2(262, 84), open.bind(a)); t.glyph = a; gr.add_child(t)
	label("Quicker ways in:   I  inventory     M  map     J  today     T  messages     F1  controls", null, 15, DIM)

const KEYS_HELP := {
	"On foot": [["W A S D", "Move"], ["Shift", "Run"], ["Ctrl", "Crouch. Press it again to stand"], ["X", "Lie down and crawl. Space or X gets you up"], ["Alt + A or D", "Lean left or right"], ["Space", "Jump, open a parachute"], ["E", "Use, talk, get in. Hold it to work"], ["C", "See yourself from behind"], ["F", "Torch"]],
	"Fighting": [["Left mouse", "Fire"], ["Right mouse", "Aim"], ["1 to 9", "Use your quick bar"], ["Mouse wheel", "Next weapon"], ["R", "Reload"], ["G", "Throw a grenade"], ["H", "Bandage yourself"], ["Q", "Squad orders"], ["Z", "Mark what you are looking at for your team"]],
	"Pages": [["Tab", "Phone"], ["I", "Inventory"], ["J", "Things to do"], ["M", "Map"], ["T", "Messages"], ["F1", "This page"], ["Esc", "Settings, or close a page"]],
	"With a friend": [["Get in second", "Gunner in tanks and army helicopters"], ["K", "Hand the controls to them"], ["Z", "Mark a target. You both get paid if they hit it"]],
	"Talking": [["V", "Talk to people nearby"], ["B", "Talk on the radio"]],
	"Cars and tanks": [["W   S", "Go, brake and reverse"], ["A   D", "Steer"], ["Space", "Handbrake. Hold it in a bend to drift"], ["Space + W", "Burnout"], ["R", "Next song"], ["C", "Change view"]],
	"Aircraft": [["Mouse", "Plane: point where you want to go. Helicopter: the nose follows, back is nose down"], ["W   S", "Plane: faster and slower. Helicopter: nose down and up"], ["Space   Ctrl", "Helicopter: more and less power"], ["A   D", "Roll. On the ground a plane steers with them"], ["Left   Right", "Helicopter: tail"], ["Shift", "Plane: straight and level. Helicopter: hover by itself, on and off"], ["Right click", "Helicopter: aim the guns without steering"], ["1 2 3", "Choose a weapon"], ["X", "Flares, against missiles"], ["Y", "Call the tower"], ["O", "Pick another airfield to land at"]],
}
func _controls() -> void:
	var gr := GridContainer.new(); gr.columns = 2; gr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gr.add_theme_constant_override("h_separation", 12); gr.add_theme_constant_override("v_separation", 12); body.add_child(gr)
	var all := Pad.HELP.duplicate() if Pad.on else KEYS_HELP.duplicate()
	all.merge(KEYS_HELP if Pad.on else Pad.HELP)
	for g in all:
		var c := card(gr); c.get_parent().size_flags_vertical = Control.SIZE_FILL
		label(g, c, 18, GOLD)
		for k in all[g]:
			var h := row(c)
			var cap := PanelContainer.new(); cap.add_theme_stylebox_override("panel", _sb(Color("39434a"), 5, 5)); cap.custom_minimum_size.x = 124; h.add_child(cap)
			var t := label(k[0], cap, 15); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label(k[1], h, 16)

## Two halves: tiles to choose from on the left, and the chosen thing with its buttons on the right.
func _halves(tall: float) -> Array:
	var h := row(); h.add_theme_constant_override("separation", 14)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(700, tall); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.name = "Left"; h.add_child(sc)
	var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l)
	var c := card(h); c.get_parent().custom_minimum_size = Vector2(350, tall)
	return [l, c]

func _grid(p: Node) -> GridContainer: var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); p.add_child(g); return g

func _picture(it: String, c: Node, tall := 150.0) -> void:
	var p := TextureRect.new(); p.custom_minimum_size = Vector2(0, tall); p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; p.texture = Icons.get_pic(it); c.add_child(p)
	if p.texture == null:
		var t := Timer.new(); t.wait_time = 0.1; t.autostart = true; p.add_child(t)
		t.timeout.connect(func(): var x := Icons.get_pic(it); if x: p.texture = x; t.stop())

func _meter(t: String, v: float, c: Node) -> void:
	var h := row(c); var l := label(t, h, 14, DIM); l.custom_minimum_size.x = 92; l.size_flags_horizontal = Control.SIZE_FILL
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.value = clampf(v, 0.03, 1.0); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.custom_minimum_size.y = 9
	b.add_theme_stylebox_override("background", _sb(Color("11161a"), 4, 0)); b.add_theme_stylebox_override("fill", _sb(GOLD, 4, 0)); h.add_child(b)

## Picture, name, what it is for, and how good it is.
func _facts(it: String, c: Node, tall := 150.0) -> void:
	_picture(it, c, tall); label(it, c, 23, GOLD)
	if D.ABOUT.has(it): label(D.ABOUT[it], c, 16)
	if D.WEAPONS.has(it) and D.WEAPONS[it].mag > 0:
		var w: Dictionary = D.WEAPONS[it]
		_meter("Damage", w.dmg * w.get("pellets", 1) / 150.0, c); _meter("Fire rate", w.rpm / 900.0, c); _meter("Accuracy", 1.0 - w.spread * 1.3 if not w.has("pellets") else 0.25, c); _meter("Easy to hold", 1.0 - w.rec / 5.0, c); _meter("Magazine", w.mag / 100.0, c)
	elif D.VEHICLES.has(it):
		var v: Dictionary = D.VEHICLES[it]
		label("%d mph, %d seats." % [int(v.top * 2.237), v.seats], c, 16); _meter("Top speed", v.top / 100.0, c); _meter("Pick-up", v.acc / 14.0, c); _meter("Toughness", v.hp / 260.0, c)

func _count(m: Dictionary, it: String) -> String:
	if D.WEAPONS.has(it): return ("%d rounds" % m.weapons[it] if D.WEAPONS[it].mag > 0 else "Ready") if m.weapons.has(it) else ""
	return "x %d" % m.items.get(it, 0)

func _to_slot(i: int) -> void: if sel != "" and G.bar_of(G.m())[i] != sel: G.act("bar", {"i": i, "it": sel}); soon()
func _use_sel() -> void:
	if sel == "Grenade" or D.FURNISHINGS.has(sel): close()
	main.player.use_item(sel); soon()

func _bag(m: Dictionary) -> void:
	var guns: Array = m.weapons.keys(); var stuff: Array = m.items.keys().filter(func(x): return not D.FURNISHINGS.has(x)); var furn: Array = m.items.keys().filter(func(x): return D.FURNISHINGS.has(x))
	if not sel in guns + stuff + furn: sel = main.player.weapon if main.player.weapon in guns else ((guns + stuff + furn)[0] if guns.size() + m.items.size() > 0 else "")
	var H := _halves(448); var l: Node = H[0]; var c: Node = H[1]
	for g in [["Weapons", guns], ["Food and supplies", stuff], ["Furniture", furn]]:
		if g[1].is_empty(): continue
		label(g[0], l, 17, GOLD)
		var gr := _grid(l)
		for it in g[1]: var t := Tile.make(self, it, _count(m, it), Vector2(130, 106), func(): sel = it; _show()); t.chosen = it == sel; t.tooltip_text = D.ABOUT.get(it, ""); gr.add_child(t)
	if guns.is_empty() and m.items.is_empty(): label("You are not carrying anything. Draw your kit at the armoury, or visit a shop in town.", l)
	for i in m.furn.size(): var h := row(l); label("%s, placed" % m.furn[i].item, h, 15); button("Pick up", func(): G.act("unfurnish", {"i": i}); soon(), h)
	var bar := G.bar_of(m)
	if sel != "":
		_facts(sel, c, 104.0); label("You have: " + _count(m, sel), c, 16, GREEN)
		var fd: bool = D.ITEMS.has(sel) and D.ITEMS[sel].has("food")
		if D.WEAPONS.has(sel):
			button("Hold it", func(): main.player.equip(sel); close(), c, main.player.weapon != sel)
			if D.WEAPONS[sel].mag > 0: button("Paint and silencer", func(): gun_pick = sel; open("My guns"), c)
		elif sel != "Repair kit": button({"Bandage": "Use it", "Grenade": "Throw it", "Coffee": "Drink it"}.get(sel, "Eat it" if fd else "Place it in front of me"), _use_sel, c)
		for o in G.s.members.values(): if o.on and not o.bot and o.id != m.id and o.pos.distance_to(m.pos) < 8.0: button("Give to %s" % D.full_name(o), func(): G.act("give", {"id": o.id, "it": sel}); soon(), c)
	label("Quick bar: drag things here, or pick something above and click a slot. Press the number to use it.", null, 15, DIM)
	var h := row()
	for i in 9:
		var it: String = bar[i] if bar[i] != "-" else ""
		var t := Tile.make(self, it, "", Vector2(112, 80), _to_slot.bind(i))
		t.slot = i; t.dim = it != "" and not G.owns(m, it); t.chosen = it != "" and it == sel
		t.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: G.act("bar", {"i": i, "it": ""}); soon())
		h.add_child(t)
	label("Right-click a slot to empty it.", null, 14, DIM)

var gun_pick := ""
var stage: SubViewport = null
## Look at a gun, paint it and fit a silencer.
func _guns(m: Dictionary) -> void:
	var l: Array = m.weapons.keys()
	if l.is_empty(): label("You have no weapons. Try the armoury."); return
	if not gun_pick in l: gun_pick = main.player.weapon if main.player.weapon in l else l[0]
	var w := gun_pick
	var pick := flow()
	for x in l: var b := button(x, func(): gun_pick = x; _show(), pick); if x == w: b.modulate = GOLD
	var md: Dictionary = m.get("mods", {}).get(w, {})
	var fi: String = md.get("fin", ""); var own: Array = md.get("own", []); var sil: bool = md.get("sil", false)
	var box := SubViewportContainer.new(); box.stretch = true; box.custom_minimum_size = Vector2(0, 250); body.add_child(box)
	stage = SubViewport.new(); stage.own_world_3d = true; stage.transparent_bg = true; stage.msaa_3d = Viewport.MSAA_4X; box.add_child(stage)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_CLEAR_COLOR; env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("aeb8c4"); env.environment.ambient_light_energy = 1.7; stage.add_child(env)
	for a in [Vector3(-40, 35, 0), Vector3(-15, 215, 0)]: var sun := DirectionalLight3D.new(); sun.rotation_degrees = a; sun.light_energy = 2.4; stage.add_child(sun)
	var spin := Node3D.new(); stage.add_child(spin)
	var bb := AABB()
	for part in ["body", "mag", "slide"]:
		if part == "mag" and D.WEAPONS[w].get("single", false): continue
		var mi := MeshInstance3D.new(); mi.mesh = Gunsmith.get_mesh(w, m.fac, part, fi, sil); spin.add_child(mi)
		if mi.mesh.get_surface_count() > 0: bb = mi.mesh.get_aabb() if part == "body" else bb.merge(mi.mesh.get_aabb())
	for c in spin.get_children(): c.position = -bb.get_center()
	var cam := Camera3D.new(); cam.fov = 24; cam.near = 0.02; stage.add_child(cam); cam.position = Vector3(maxf(bb.size.z * 0.72, bb.size.y * 2.4) + 0.1, 0.05, 0); cam.look_at_from_position(cam.position, Vector3.ZERO)
	var tw := spin.create_tween().set_loops(); tw.tween_property(spin, "rotation:y", 0.75, 3.0).from(-0.75).set_trans(Tween.TRANS_SINE); tw.tween_property(spin, "rotation:y", -0.75, 3.0).set_trans(Tween.TRANS_SINE)
	var sp: Dictionary = D.WEAPONS[w]
	label("%s     damage %d%s     %d rounds a minute     magazine %d" % [w, sp.dmg, " x %d" % sp.pellets if sp.has("pellets") else "", sp.rpm, sp.mag] if sp.mag > 0 else w, null, 16)
	var again := func(): get_tree().create_timer(0.25).timeout.connect(func(): if app == "My guns" and panel.visible: _show())
	label("Paint", null, 20)
	var h := flow()
	for x in Gunsmith.FINISHES:
		var have: bool = x == "Standard" or x in own; var on: bool = x == (fi if fi != "" else "Standard")
		var b := button(x + ("" if have else "  " + money(Gunsmith.FINISHES[x])), func(): G.act("gunmod", {"w": w, "fin": x}); again.call(), h, not on and (have or m.money >= Gunsmith.FINISHES[x])); if on: b.modulate = GOLD
	if w in Gunsmith.LOUD: return
	label("Silencer", null, 20)
	label("Enemies further than about 20 metres away will not hear your shots." if sil else "Keeps your shots quiet, so a base will not come running.")
	if sil: button("Take it off", func(): G.act("gunmod", {"w": w, "sil": false}); again.call())
	else: button("Fit it" + ("" if md.get("hadsil", false) else "  " + money(700)), func(): G.act("gunmod", {"w": w, "sil": true}); again.call(), null, md.get("hadsil", false) or m.money >= 700)

func talk(id: String) -> void:
	var o: Dictionary = G.s.members[id]
	var m = G.m()
	app = "talk"; talking = id; talk_t = 2.0; G.act("talk", {"id": id})
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear()
	title_lbl.text = "%s, %s" % [D.full_name(o), D.rank_name(o.rank)]
	if o.bot: label("\"%s\"" % G.bot_line(o), null, 20)
	if G.commands(m, o): button("Give orders", func(): pick = id; cmd = "person"; ask = ""; open("Command"))
	if o.get("partner", "") == G.me: label("Married to you", null, 0, GOLD)
	button("Message", func(): pick = id; open("Messages"))
	if G.is_host and o.bot: button("Play as %s" % D.full_name(o), _become.bind(id)); button("Change their looks and details", func(): who = id; open("People"))
	button("Goodbye", close)

# ------------------------------------------------------------ the host's cast list
var who := ""
var who_f := 0
func _become(id: String) -> void:
	var e: String = G.swap(id)
	if e != "": note(e); return
	close(); note("You are now %s. Open People on the phone to swap again." % D.full_name(G.m()))

func _alter(d: Dictionary) -> void: d.id = who; G.act("person", d); _show()

func _people() -> void:
	title_lbl.text = "People"
	var lead := row(); label("You are playing as %s." % D.full_name(G.m()), lead)
	if G.me != "host" and G.s.members.has("host"): button("Go back to %s" % D.full_name(G.s.members.host), _become.bind("host"), lead)
	if who == "" or not G.s.members.has(who):
		var tabs := row()
		for f in 5: var b := button(D.FACTIONS[f].name, func(): who_f = f; _show(), tabs); if f == who_f: b.add_theme_color_override("font_color", GOLD)
		var l: Array = G.s.members.values().filter(func(q): return q.fac == who_f and (q.named or not q.bot))
		l.sort_custom(func(a, b): return [-a.rank, D.full_name(a)] < [-b.rank, D.full_name(b)])
		for q in l:
			var h := row()
			var with: Dictionary = G.s.members.get(q.get("partner", ""), {})
			label("%s   %s, %s%s" % [D.full_name(q), D.rank_name(q.rank), q.role, "   Married to " + D.full_name(with) if not with.is_empty() else ""], h)
			button("Play as", _become.bind(q.id), h, q.bot); button("Edit", func(): who = q.id; _show(), h)
		var h2 := row(); var e := edit("Name of a new person", h2)
		button("Add to %s" % D.FACTIONS[who_f].name, func(): if e.text.strip_edges() != "": G.act("person", {"new": e.text, "fac": who_f}); _show(), h2)
		return
	var q: Dictionary = G.s.members[who]
	var h := row(); button("Back to everyone", func(): who = ""; _show(), h); button("Play as", _become.bind(who), h, q.bot)
	h = row(); label("Name", h); var nm := edit("", h); nm.text = D.full_name(q); button("Save name", func(): _alter({"name": nm.text}), h)
	h = row(); label("Rank", h); options(D.RANKS, q.rank, func(i): _alter({"rank": i}), h); label("Job", h); options(D.ROLES + (["Commander"] if q.role == "Commander" else []), (D.ROLES + ["Commander"]).find(q.role), func(i): _alter({"role": (D.ROLES + ["Commander"])[i]}), h)
	h = row(); button("Change how they look", func(): Wardrobe.show_for(self, Looks.of(who, q.get("look", {}), q.fixed), q.fac, q.rank, D.full_name(q), func(l): G.act("person", {"id": who, "look": l}); _show()), h)
	var ids := [""]; var ns := ["Nobody"]
	for o in G.s.members.values(): if o.id != who and (o.named or not o.bot): ids.append(o.id); ns.append(D.full_name(o))
	h = row(); label("Married to", h); options(ns, maxi(0, ids.find(q.get("partner", ""))), func(i): _alter({"partner": ids[i]}), h)
	if q.fac == 0: label("Lives at", h); options(["The base", "Bramblestar's mansion"], 1 if q.get("home", "") == "mansion" else 0, func(i): _alter({"home": "mansion" if i else ""}), h)
	label("Things they say, one on each line")
	var t := TextEdit.new(); t.custom_minimum_size.y = 110; t.text = "\n".join(PackedStringArray(q.get("lines", D.PERSONALITY.get(q.fixed, [])))); body.add_child(t)
	button("Save what they say", func(): G.act("person", {"id": who, "lines": Array(t.text.split("\n", false))}); note("Saved."))

var cmd := "people"     # people, person, money, others
var ask := ""           # a mission waiting for "against whom?"
var only := "All"
## Orders in small steps: pick a person, then pick what they should do.
func _command(m: Dictionary) -> void:
	if m.rank < 3: label("Only generals and above give orders."); return
	var top: bool = m.rank == 5
	if cmd == "person" and (not G.s.members.has(pick) or G.s.members[pick].fac != m.fac): cmd = "people"
	var tabs := row()
	for t in [["people", "People"], ["money", "Money and pay"], ["others", "Other militaries"]]:
		if t[0] != "people" and not top or t[0] == "money" and m.fac != 0: continue
		var b := button(t[1], func(): cmd = t[0]; _show(), tabs)
		b.add_theme_font_size_override("font_size", 18)
		if t[0] == cmd or t[0] == "people" and cmd == "person": b.add_theme_color_override("font_color", GOLD)
	match cmd:
		"money": _cmd_money(m)
		"others": _cmd_others(m)
		"person": _cmd_person(m, G.s.members[pick], top)
		_: _cmd_people(m, top)

func _cmd_people(m: Dictionary, top: bool) -> void:
	var dep: String = D.FACTIONS[m.fac].deputy
	if m.fac == 0 and top:
		var c := card(null, Color("1f2b22") if G.s.auto else Color("2b2320"))
		var h := row(c)
		label("%s is running the day" % dep if G.s.auto else "%s is waiting for you" % dep, h, 20, GREEN if G.s.auto else Color("ff9a7a"))
		button("Take over yourself" if G.s.auto else "Let %s organise it" % dep, func(): G.act("auto"), h)
		label("Jobs and patrols are handed out for you. Anyone you give an order to does that first." if G.s.auto else "Nobody gets a job unless you give them one.", c, 16, DIM)
	label("Click someone to give them an order", null, 21, GOLD)
	var f := flow()
	for k in ["All", "Free", "Players"] + D.ROLES:
		var b := button(k, func(): only = k; _show(), f); b.add_theme_font_size_override("font_size", 15)
		if k == only: b.add_theme_color_override("font_color", GOLD)
	var l: Array = G.s.members.values().filter(func(q): return q.fac == m.fac and q.id != m.id and G.commands(m, q))
	match only:
		"All": pass
		"Free": l = l.filter(func(q): return q.job.is_empty() and not what(q).begins_with("Leading") and not what(q).begins_with("On the") and q.status == "ok")
		"Players": l = l.filter(func(q): return not q.bot)
		_: l = l.filter(func(q): return q.role == only)
	l.sort_custom(func(a, b): return [int(a.bot), int(not a.named), -a.rank, D.full_name(a)] < [int(b.bot), int(not b.named), -b.rank, D.full_name(b)])
	if l.is_empty(): label("Nobody fits that right now.")
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body.add_child(g)
	for q in l:
		var b := button("%s%s   (%s)\n%s" % [D.full_name(q), "   READY FOR PROMOTION" if q.rec else "", q.role, what(q)], func(): pick = q.id; cmd = "person"; ask = ""; _show(), g)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_text = true; b.custom_minimum_size.y = 56
	if top and m.fac == 0: button("Hire a new soldier ($1,500)", func(): G.act("hire"))

func _cmd_person(m: Dictionary, t: Dictionary, top: bool) -> void:
	button("Back to everyone", func(): cmd = "people"; ask = ""; _show(), row())
	var c := card()
	label("%s, %s" % [D.full_name(t), D.rank_name(t.rank)], c, 23, GOLD)
	label("Right now: %s%s" % [what(t), "" if t.status == "ok" else "   (%s)" % {"down": "wounded", "jail": "captured"}[t.status]], c, 18)
	if not t.job.is_empty():
		var h0 := row(c)
		label("Order: %s. %s" % [t.job.name, t.job.steps[t.job.step].t], h0, 16, DIM)
		button("Cancel this order", func(): G.act("dropjob", {"id": t.id}), h0, top)
	if ask != "":
		var a := card(null, Color("2b2716"))
		label("%s: against whom?" % ask, a, 21, GOLD)
		var h := flow(a)
		for f in 5: if f != m.fac: button("%s%s" % [D.FACTIONS[f].name, ["", " (ally)", " (at war)"][G.s.pact[m.fac][f]]], func(): G.act("job", {"id": t.id, "job": ask, "target": f}); ask = ""; _show(), h)
		button("Never mind", func(): ask = ""; _show(), h)
		return
	label("1.  What should %s do now?" % D.full_name(t), null, 21, GOLD)
	for g in D.JOB_GROUPS:
		var h := row()
		label(g, h, 16, DIM).custom_minimum_size.x = 150; h.get_child(0).size_flags_horizontal = Control.SIZE_FILL
		var fl := flow(h)
		for j in D.JOB_GROUPS[g]:
			if t.bot and j == "Weapons training": continue
			var b := button(j, func():
				if j in ["Steal intel", "Scout and map", "Checkpoint guard"]: ask = j; _show()
				else: G.act("job", {"id": t.id, "job": j, "target": target_fac}), fl, t.job.get("name", "") != j)
			b.tooltip_text = D.JOBS[j].desc
	label("2.  Their role, for every day", null, 21, GOLD)
	var rf := flow()
	for r in D.ROLES:
		var b := button(r, func(): G.act("role", {"id": t.id, "role": r}), rf)
		b.tooltip_text = D.ROLE_INFO[r]
		if r == t.role: b.add_theme_color_override("font_color", GOLD)
	label("%s: %s." % [t.role, D.ROLE_INFO.get(t.role, "Runs the base")], null, 16, DIM)
	if t.id == m.id: return
	label("3.  Rank and money", null, 21, GOLD)
	var h := flow()
	if t.rank == 0 and not t.bot:
		label("Choose their new name:", h).autowrap_mode = TextServer.AUTOWRAP_OFF
		var so := options(D.SUFFIXES.map(func(s): return t.prefix + s), 0, func(_i): pass, h)
		button("Hold their naming ceremony", func(): G.act("rank", {"id": t.id, "rank": 1, "suffix": D.SUFFIXES[so.selected]}), h)
	else: button("Promote to %s" % D.rank_name(mini(t.rank + 1, 5)), func(): G.act("rank", {"id": t.id, "rank": t.rank + 1}), h, t.rank < (5 if top else m.rank - 1))
	button("Demote", func(): G.act("rank", {"id": t.id, "rank": t.rank - 1}), h, t.rank > 0)
	for n in [100, 500, 2500]: button("Give $%d" % n, func(): G.act("pay", {"id": t.id, "n": n}), h)
	button("Fine $50", func(): G.act("pay", {"id": t.id, "n": -50}), h); button("Fine $250", func(): G.act("pay", {"id": t.id, "n": -250}), h)
	if not t.bot:
		var ms: Array = G.s.members.values().filter(func(q): return q.fac == m.fac and q.rank >= 1 and q.id != t.id and q.named)
		var h2 := row(); label("Mentor", h2)
		options(["None"] + ms.map(func(q): return D.full_name(q)), ms.map(func(q): return q.id).find(t.mentor) + 1, func(i): G.act("mentor", {"id": t.id, "mentor": ms[i - 1].id if i > 0 else ""}), h2)

func _cmd_money(m: Dictionary) -> void:
	label("Thunder's budget: %s" % money(G.s.budget), null, 22, GOLD)
	label("It pays everyone's wages, repairs and missions. Your own money: %s." % money(m.money), null, 16, DIM)
	var h := flow()
	button("Put in $10,000 of your own", func(): G.act("fund", {"n": 10000}), h, m.money >= 10000); button("Put in $100,000 of your own", func(): G.act("fund", {"n": 100000}), h, m.money >= 100000)
	label("What each rank earns a day", null, 21, GOLD)
	for i in 5:
		var r := row()
		label("%s   %s" % [D.rank_name(i), money(G.s.wages[i])], r)
		button("$10 less", func(): G.act("wage", {"rank": i, "n": G.s.wages[i] - 10}), r); button("$10 more", func(): G.act("wage", {"rank": i, "n": G.s.wages[i] + 10}), r)

func _cmd_others(m: Dictionary) -> void:
	label("How you get on with everyone else", null, 21, GOLD)
	for f in 5:
		if f == m.fac: continue
		var p: int = G.s.pact[m.fac][f]
		var rel := int(G.s.rel[m.fac][f])
		var c := card()
		label("%s:  %s" % [D.FACTIONS[f].name, ["Neutral", "Allied with you", "At war with you"][p]], c, 19, [Color("e8e6df"), GREEN, Color("ff9a7a")][p])
		label("They %s you (%d out of 100)." % ["hate" if rel < -50 else ("dislike" if rel < -10 else ("do not mind" if rel < 15 else ("like" if rel < 50 else "trust"))), rel], c, 15, DIM)
		var h := flow(c)
		for v in 3: if v != p: button(["Make peace" if p == 2 else "End the alliance", "Become allies", "Declare war"][v], func(): G.act("pact", {"f": f, "v": v}), h)
		if m.fac == 0: button("Send them supplies ($5,000)", func(): G.act("gift", {"f": f}), h)

var armed := -1
func _missiles(m: Dictionary) -> void:
	title_lbl.text = "Missile control"
	if m.rank < 5: label("Launches need the commander's authority."); return
	label("Each launch costs $40,000 from the budget and starts a war. It strikes the target's base.")
	for f in 5:
		if f == m.fac: continue
		var h := row()
		label("%s Base" % D.FACTIONS[f].name, h, 20)
		if armed == f: button("CONFIRM LAUNCH", func(): armed = -1; G.act("missile", {"f": f}); close(), h).add_theme_color_override("font_color", Color("ff7a5a")); button("Stand down", func(): armed = -1; _show(), h)
		else: button("Arm", func(): armed = f; _show(), h)

func _sound() -> void:
	for k in Prefs.KINDS:
		var h := row(); label(k[0], h)
		var pc := Label.new(); pc.custom_minimum_size.x = 60; pc.text = "%d%%" % roundi(Prefs.vol[k[1]] * 100)
		var s := HSlider.new(); s.min_value = 0; s.max_value = 1; s.step = 0.05; s.value = Prefs.vol[k[1]]; s.custom_minimum_size.x = 340; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.value_changed.connect(func(v): Prefs.set_volume(k[1], v); pc.text = "%d%%" % roundi(v * 100))
		h.add_child(s); h.add_child(pc)
		button("Try", _try.bind(k), h, k[2] != "")
	button("Set everything to full", func(): for k in Prefs.KINDS: Prefs.set_volume(k[1], 1.0); _show())
	button("Back to the game", close)

func _try(k: Array) -> void:
	var a := AudioStreamPlayer.new(); a.stream = Sfx.engine("jet") if k[2] == "engine" else Sfx.get_sound(k[2]); a.volume_db = -8; a.bus = k[1]
	add_child(a); a.play(); get_tree().create_timer(1.5).timeout.connect(a.queue_free)

var told := ""
func _code_news() -> void:
	if G.codes.state == "on" and told != G.codes.code: told = G.codes.code; note("Friends can join with the code %s. You can find it again under Settings." % Codes.pretty(told))
	if app == "Settings": _show()
## The code friends type to join, on the host's Settings page.
func _code_row() -> void:
	var c: Codes = G.codes; var h := row(); label("Friends join with", h)
	if c.state == "on":
		label(Codes.pretty(c.code), h, 30, GOLD)
		var b := button("Copy", func(): DisplayServer.clipboard_set(Codes.pretty(c.code)), h); b.pressed.connect(func(): b.text = "Copied")
		label("Only give it to people you know. It works while you are hosting.", null, 15, DIM)
	else: label({"asking": "Getting a code...", "down": "No code: the code service cannot be reached. Trying again."}.get(c.state, "your address (UDP port %d)" % G.PORT), h, 16, DIM)

func _settings() -> void:
	var h := row(); label("Mouse speed", h)
	var s := HSlider.new(); s.min_value = 0.0006; s.max_value = 0.006; s.step = 0.0002; s.value = main.player.sens; s.custom_minimum_size.x = 380; s.value_changed.connect(func(v): main.player.sens = v); h.add_child(s)
	var hp := row(); label("Controller", hp); label("connected: %s" % Input.get_joy_name(Pad.id()) if Input.get_connected_joypads().size() > 0 else "none plugged in", hp, 16)
	var ps := HSlider.new(); ps.min_value = 0.4; ps.max_value = 2.0; ps.step = 0.05; ps.value = Pad.speed; ps.custom_minimum_size.x = 260; ps.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ps.value_changed.connect(func(v): Pad.speed = v); label("Stick speed", hp, 16); hp.add_child(ps)
	var p1 := CheckButton.new(); p1.text = "Controller: pull the stick back to climb"; p1.button_pressed = Pad.flip; p1.toggled.connect(func(v): Pad.flip = v); body.add_child(p1)
	var p2 := CheckButton.new(); p2.text = "Controller rumble"; p2.button_pressed = Pad.rumble; p2.toggled.connect(func(v): Pad.rumble = v); body.add_child(p2)
	var gq := row(); label("Graphics", gq); options(Look.NAMES, Look.quality, func(i): Look.set_quality(i, main), gq)
	if not G.s.has("arena"): button("Change how I look", my_look, row())
	var h2 := row(); label("Sound and keys", h2); button("Volumes", open.bind("Sound"), h2); button("What every key does", open.bind("Controls"), h2)
	var c := CheckButton.new(); c.text = "Open microphone (no need to hold V)"; c.button_pressed = main.voice.open_mic; c.toggled.connect(func(v): main.voice.open_mic = v); body.add_child(c)
	var devs := AudioServer.get_input_device_list()
	var h4 := row(); label("Microphone", h4); options(devs, Array(devs).find(AudioServer.input_device), func(i): AudioServer.input_device = devs[i], h4)
	if G.m().rank >= 5: var hq := row(); label("How much happens", hq); options(Pace.NAMES, Pace.level(), func(i): G.act("pace", {"v": i}), hq)
	if G.m().rank >= 5: var cq := CheckButton.new(); cq.text = "Surprises (ambushes, downed pilots, spies, power cuts)"; cq.button_pressed = not G.s.get("quiet", false); cq.toggled.connect(func(v): G.act("quiet", {"on": not v})); body.add_child(cq)
	var c2 := CheckButton.new(); c2.text = "Steering help (cars follow the bend when you let go of A and D)"; c2.button_pressed = Vehicle.assist; c2.toggled.connect(func(v): Vehicle.assist = v); body.add_child(c2)
	var c6 := CheckButton.new(); c6.text = "Loose tyres (fast cars slide if you floor it in a bend)"; c6.button_pressed = Vehicle.loose; c6.toggled.connect(func(v): Vehicle.loose = v); body.add_child(c6)
	var h8 := row(); label("Planes", h8)
	options(["Full gyro: flies to the ring, stays level", "Strong gyro: the same, quicker and steeper", "Medium gyro: mouse moves the flaps, levels when you let go", "Light gyro: mouse moves the flaps, only steadies", "Gyro off: nothing helps you"], Player.gyro, func(i): Player.set_gyro(i); _show(), h8)
	var h7 := row(); label("Helicopters", h7)
	options(["Real: no limits, you can loop and crash", "Easy: stays level and dodges things", "Keys only"], 2 if not Player.tilt else (0 if Player.sim else 1), func(i): Player.tilt = i < 2; Player.sim = i == 0, h7)
	if not Player.easy:
		var c3 := CheckButton.new(); c3.text = "Planes: push the mouse forward to climb (off: pull it back to climb)"; c3.button_pressed = Player.invert_y; c3.toggled.connect(func(v): Player.invert_y = v); body.add_child(c3)
	var c4 := CheckButton.new(); c4.text = "Tower speaks out loud (uses your computer's own voice)"; c4.button_pressed = Atc.speak; c4.toggled.connect(func(v): Atc.speak = v); body.add_child(c4)
	button("Full screen on or off", func(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN))
	if G.is_host:
		button("Save now", func(): G.save(); note("World saved."))
		_code_row()
	button("Back to the game", close)
	button("Save and quit" if G.is_host else "Leave", func(): Prefs.save(main); G.close(); get_tree().quit())

func shop(kind: String) -> void:
	var fresh := app != kind
	app = kind
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear()
	var m := G.m()
	var x := label("You have %s" % money(m.money), nav, 20, GOLD); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button("Leave  (Esc)", close, nav).focus_mode = Control.FOCUS_NONE
	title_lbl.text = {"shop_food": "Grocery store", "shop_guns": "Gun shop", "shop_cars": "Car dealership", "shop_meal": "Food and drink", "shop_home": "Furniture shop"}[kind]
	var groups := {}
	match kind:
		"shop_food": groups = {"Food": ["Apple", "Sandwich", "Ready meal", "Coffee"], "Supplies": ["Bandage", "Repair kit"]}
		"shop_meal": groups = {"On the menu": ["Sandwich", "Ready meal", "Coffee"]}
		"shop_guns":
			var by := func(n: int) -> Array: var a: Array = D.WEAPONS.keys().filter(func(w): return D.WEAPONS[w].slot == n); a.sort_custom(func(p, q): return D.WEAPONS[p].price < D.WEAPONS[q].price); return a
			groups = {"Supplies": ["Ammo box", "Grenade", "Bandage"], "Rifles and big guns": by.call(0), "Pistols and blades": by.call(1) + by.call(2)}
		"shop_home": groups = {"Furniture": D.FURNISHINGS.keys()}
		"shop_cars": var a: Array = D.VEHICLES.keys().filter(func(v): return D.VEHICLES[v].price > 0); a.sort_custom(func(p, q): return D.VEHICLES[p].price < D.VEHICLES[q].price); for g in ["Everyday cars", "Sports and supercars", "Bikes", "Off-road", "Vans, trucks and buses"]: groups[g] = a.filter(func(v): return D.VEHICLES[v].cls == g)
	var all := []; for g in groups: all += groups[g]
	if fresh or not sel in all: sel = all[0]
	var H := _halves(600); var l: Node = H[0]; var c: Node = H[1]
	for g in groups:
		label(g, l, 17, GOLD); var gr := _grid(l)
		for it in groups[g]:
			var p := G.price_of(m, it)
			var t := Tile.make(self, it, money(p) if not m.weapons.has(it) else "You own this", Vector2(130, 106), func(): sel = it; shop(kind)); t.chosen = it == sel; t.dim = m.money < p; gr.add_child(t)
	_facts(sel, c)
	var p := G.price_of(m, sel)
	var gun: bool = D.WEAPONS.has(sel); var own: bool = gun and m.weapons.has(sel)
	if own: label("You own this. %s" % _count(m, sel), c, 16, GREEN)
	elif D.ITEMS.has(sel) and sel != "Ammo box" or D.FURNISHINGS.has(sel): label("You have %d" % m.items.get(sel, 0), c, 16, GREEN)
	if own and D.WEAPONS[sel].mag == 0: pass
	elif D.ITEMS.has(sel) and sel != "Ammo box":
		var h := row(c)
		for n in [1, 5, 10]: var b := button("Buy %d\n%s" % [n, money(p * n)], func(): G.act("buy", {"item": sel, "n": n}); soon(), h, m.money >= p * n); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else: button("Buy %d rounds   %s" % [D.WEAPONS[sel].mag * 4, money(p)] if own else "Buy   %s" % money(p), func(): G.act("buy", {"item": sel}); soon(), c, m.money >= p).add_theme_font_size_override("font_size", 20)
	if m.money < p: label("You need %s more." % money(p - m.money), c, 16, Color("ff8a70"))

# ------------------------------------------------------------ drawn overlay
var mine: Array = []         # the soldiers following you, looked up a few times a second
var mine_at := 0
var slow: Slow
var slow_t := 0.0
var slow_was := ""
## The parts that hardly change: health, money, the quick bar and the clock. Drawn ten times a second, or at once when you change weapon.
class Slow extends Overlay:
	func _draw() -> void:
		var main: Node = hud.main
		if not main.in_world or main.player == null or not main.player.placed: return
		var m: Dictionary = G.m(); var p: Player = main.player; var f := get_theme_default_font(); var S := size
		if m.is_empty(): return
		# bottom left: condition
		var y := S.y - 118
		if not G.s.has("arena"):
			draw_style_box(hud._box(Color(Hud.INK, 0.72), 10), Rect2(20, y - 12, 300, 114))
			draw_string(f, Vector2(34, y + 10), "%s  %s" % [D.full_name(m), D.rank_name(m.rank)], HORIZONTAL_ALIGNMENT_LEFT, 280, 17, Hud.GOLD)
			var bars := [["Health", m.hp, Color("d5543f")], ["Food", m.food, Color("d9a520")], ["Rest", m.rest, Color("5a9bd0")]]
			for i in 3:
				var yy := y + 24 + i * 22
				draw_string(f, Vector2(34, yy + 12), bars[i][0], HORIZONTAL_ALIGNMENT_LEFT, 70, 14)
				draw_rect(Rect2(98, yy + 2, 206, 11), Color(1, 1, 1, 0.13)); draw_rect(Rect2(98, yy + 2, 206 * clampf(bars[i][1] / 100.0, 0, 1), 11), bars[i][2])
			draw_string_outline(f, Vector2(334, S.y - 26), hud.money(m.money), HORIZONTAL_ALIGNMENT_LEFT, 200, 20, 5, Color(0, 0, 0, 0.6)); draw_string(f, Vector2(334, S.y - 26), hud.money(m.money), HORIZONTAL_ALIGNMENT_LEFT, 200, 20)
		if not (p.veh and p.seat == 0) and m.status == "ok" and not hud.panel.visible: _quick(p, m, f, S)
		if not G.s.has("arena"): draw_string_outline(f, Vector2(24, 40), "Day %d   %02d:%02d" % [G.s.day, int(G.s.hour), int(fmod(G.s.hour, 1) * 60)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.6)); draw_string(f, Vector2(24, 40), "Day %d   %02d:%02d" % [G.s.day, int(G.s.hour), int(fmod(G.s.hour, 1) * 60)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)

class Overlay extends Control:
	var hud: Hud
	func _draw() -> void:
		var main: Node = hud.main
		if not main.in_world or main.player == null: return
		var m: Dictionary = G.m()
		var p: Player = main.player
		if m.is_empty(): return
		var f := get_theme_default_font()
		var S := size
		var C := S / 2
		if not p.placed:
			draw_rect(Rect2(Vector2.ZERO, S), Hud.INK); draw_string(f, C + Vector2(-200, 0), "Loading the area...", HORIZONTAL_ALIGNMENT_CENTER, 400, 26); return
		if hud.black > 0: draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, minf(1, hud.black)))
		if hud.hurt > 0: 
			for i in 4: draw_rect(Rect2(Vector2.ZERO, S).grow(-i * 14), Color(0.7, 0.05, 0.02, hud.hurt * 0.22), false, 28)
			var d: Vector3 = hud.hurt_from - p.global_position
			var a = atan2(d.x, -d.z) + p.yaw
			var o := C + Vector2(sin(a), -cos(a)) * 120
			draw_circle(o, 9, Color(0.9, 0.2, 0.1, hud.hurt))
		if m.status == "down":
			draw_rect(Rect2(Vector2.ZERO, S), Color(0.25, 0, 0, 0.35)); draw_string(f, C + Vector2(-300, -60), "You are wounded. Wait for help.", HORIZONTAL_ALIGNMENT_CENTER, 600, 28)
		if m.status == "jail" and m.get("cop", false):
			draw_string_outline(f, C + Vector2(-300, -90), "You are under arrest. Released in %d s." % maxi(0, int(m.get("term", 0))), HORIZONTAL_ALIGNMENT_CENTER, 600, 26, 8, Color(0, 0, 0, 0.7)); draw_string(f, C + Vector2(-300, -90), "You are under arrest. Released in %d s." % maxi(0, int(m.get("term", 0))), HORIZONTAL_ALIGNMENT_CENTER, 600, 26)
		if m.get("wanted", 0) > 0: # wanted stars, blinking while the police can see you
			for i in 3:
				var sc := Vector2(C.x - 34 + i * 34, 34)
				var pts := PackedVector2Array()
				for j in 10: pts.append(sc + Vector2.from_angle(-PI / 2 + j * PI / 5) * (15.0 if j % 2 == 0 else 6.5))
				draw_colored_polygon(pts, Hud.GOLD if i < m.wanted else Color(0, 0, 0, 0.45))
			draw_string_outline(f, Vector2(C.x - 150, 68), "WANTED", HORIZONTAL_ALIGNMENT_CENTER, 300, 16, 6, Color(0, 0, 0, 0.7)); draw_string(f, Vector2(C.x - 150, 68), "WANTED", HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color("ff6a50"))
		# crosshair
		if p.weapon != "" and (p.veh == null or (p.seat == 0 and (p.veh.kind == "tank" or p.veh.spec.has("gun")))) and m.status == "ok" and not hud.panel.visible:
			if p.aim > 0.9 and D.WEAPONS.get(p.weapon, {}).get("scope", false) and p.veh == null:
				var r := S.y * 0.44
				draw_arc(C, r + S.x * 0.5, 0, TAU, 96, Color.BLACK, S.x); draw_line(C - Vector2(r, 0), C + Vector2(r, 0), Color.BLACK, 1.5); draw_line(C - Vector2(0, r), C + Vector2(0, r), Color.BLACK, 1.5)
				for i in range(1, 6): draw_line(C + Vector2(-8, i * 26), C + Vector2(8, i * 26), Color.BLACK, 1.5)
			elif p.veh and p.veh.kind == "jet": pass
			elif p.aim < 0.8 or p.veh: 
				var g = 5.0 + p.kick * 5 + p.velocity.length() * 1.5 * (0 if p.veh else 1)
				for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: draw_line(C + d * g, C + d * (g + 7), Color(1, 1, 1, 0.85), 2)
			else: draw_circle(C, 1.8, Color("ff4a30"))
		if hud.hitmark > 0:
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(C + d * 6, C + d * 13, Color.WHITE, 2)
		var y := S.y - 118
		# bottom right: weapon or vehicle
		if p.veh and p.seat == 0 and p.ride_t < 14.0:
			var tip: String = {"car": "W go   S brake   A D steer   Space + A D drift   Space + W burnout   C change view", "bike": "W go   S brake   A D steer   C change view", "tank": "W S drive   A D turn   Mouse aim   Click fire   1 2 change weapon   C change view",
				"heli": "Mouse points the nose   W S pitch   A D roll   Space Ctrl power   Shift hover   L look around   C view" if p.chopping() else "Mouse tilts it (back is nose down)   W cruise   S slow   Space up   Ctrl down   Shift hover   Right click aim" if Player.tilt else "Hold Space to go up   Ctrl down   W S forward and back   A D turn   1 2 3 weapons   X flares", "jet": "W faster   S slower   Mouse points where to fly   Shift level out   A D roll   N gyro   L look   Click fire   X flares   Y tower" if Player.easy else "W S power   %s   A D or mouse sideways to roll   Arrows tail   Space brakes   N gyro   L look around   C cockpit   Y tower"}[p.veh.kind]
			if p.veh.kind == "jet" and not Player.easy: tip = tip % ("Mouse forward to climb" if Player.invert_y else "Mouse back to climb")
			if p.veh.kind == "jet" and p.veh.on_ground: tip = tip.replace("A D roll", "A D steer").replace("A D or mouse sideways to roll   Arrows tail", "A D steer")
			if Pad.on: tip = Pad.TIPS[p.veh.kind]
			if G.s.has("arena"): tip = tip.replace("   Y tower", "").replace("   Y  tower", "")
			var tw := f.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_style_box(hud._box(Color(Hud.INK, 0.8), 10), Rect2(S.x / 2 - tw / 2 - 18, S.y - 190, tw + 36, 38)); draw_string(f, Vector2(S.x / 2 - tw / 2, S.y - 165), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		if p.veh:
			var v: Dictionary = G.s.vehicles.get(p.veh.vid, {"fuel": 1, "hp": 1, "model": ""})
			draw_style_box(hud._box(Color(Hud.INK, 0.72), 10), Rect2(S.x - 300, y - 12, 280, 114))
			draw_string(f, Vector2(S.x - 284, y + 10), v.model, HORIZONTAL_ALIGNMENT_LEFT, 260, 17, Hud.GOLD)
			draw_string(f, Vector2(S.x - 284, y + 50), ("%d knots" if p.veh.kind == "jet" else "%d mph") % int((p.veh.velocity.length() if p.veh.driven else p.veh.moving) * (2.237 if p.veh.kind != "jet" else 1.944)), HORIZONTAL_ALIGNMENT_LEFT, 260, 34)
			if p.veh.box: # which gear, and a bar for the revs that goes red near the top
				var bx: Gearbox = p.veh.box; var hot := bx.rev > 0.88
				if bx.n > 1: draw_string(f, Vector2(S.x - 100, y + 50), bx.name(), HORIZONTAL_ALIGNMENT_RIGHT, 64, 34, Hud.GOLD)
				draw_rect(Rect2(S.x - 284, y + 62, 248, 7), Color(1, 1, 1, 0.14)); draw_rect(Rect2(S.x - 284, y + 62, 248.0 * clampf(bx.rev, 0.02, 1.0), 7), Color("d9503f") if hot else Hud.GOLD)
			if p.veh.kind == "heli": draw_string(f, Vector2(S.x - 284, y + 74), "Height %d m   Power %d%%" % [int(p.veh.global_position.y - W.height(Vector2(p.global_position.x, p.global_position.z))), int(p.veh.throttle * 100)], HORIZONTAL_ALIGNMENT_LEFT, 260, 15)
			draw_string(f, Vector2(S.x - 284, y + 94), "Fuel %d%%    Condition %d%%" % [int(v.fuel * 100), int(100 * v.hp / maxf(1, p.veh.spec.hp))], HORIZONTAL_ALIGNMENT_LEFT, 260, 15)
		elif p.weapon != "" and D.WEAPONS[p.weapon].mag > 0:
			draw_string(f, Vector2(S.x - 320, S.y - 58), p.weapon, HORIZONTAL_ALIGNMENT_RIGHT, 296, 18, Hud.GOLD)
			draw_string(f, Vector2(S.x - 320, S.y - 24), "%d / %d" % [p.mag.get(p.weapon, 0), maxi(0, m.weapons.get(p.weapon, 0) - p.mag.get(p.weapon, 0))] if p.reload <= 0 else "Reloading", HORIZONTAL_ALIGNMENT_RIGHT, 296, 30)
		if p.armed(): _weapons(main, p, m, f, S)
		if p.veh and p.seat == 0 and p.veh.drift > 40.0: _out(f, Vector2(C.x - 300, S.y * 0.3), "DRIFT  %d" % int(p.veh.drift), HORIZONTAL_ALIGNMENT_CENTER, 600, 30, Hud.GOLD)
		if p.veh and p.seat == 0 and p.veh.kind == "jet" and not p.veh.air.is_empty(): _cockpit(p, m, f, S, y)
		if p.veh and p.seat == 0 and p.veh.kind == "heli" and Player.tilt and not Player.sim and not p.veh.on_ground: _stick(p, f, S)
		if p.chopping(): _rotor(p, f, S)
		if p.veh and p.seat == 0 and p.veh.kind in ["jet", "heli"] and (not main.fun.mine() or main.fun.lesson() and main.fun.ev.les in [0, 2]): _radio(main, p, f, S)
		main.fun.draw(self, f, S)
		# top left: time and duty
		if main.fun.mine(): pass # the event has its own list there
		elif not m.job.is_empty():
			var st: Dictionary = m.job.steps[m.job.step]
			var t: String = st.t
			if st.k == "guard" and p.guard_t > 0: t += "  (%d s left)" % int(st.n - p.guard_t)
			if st.k == "range": t += "  (%d of 10)" % p.range_hits
			var w := maxf(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, f.get_string_size(m.job.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
			draw_style_box(hud._box(Color(Hud.INK, 0.72), 10), Rect2(16, 54, w + 28, 58)); draw_string(f, Vector2(30, 78), m.job.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Hud.GOLD); draw_string(f, Vector2(30, 101), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			_marker(p, st.pos + Vector3(0, 1.2, 0), Hud.GOLD, f)
		elif m.status == "ok" and not (p.veh and p.veh.kind == "jet"): # nothing on: say what is about to leave
			var nx := {}
			for o in G.s.get("ops", {}).values(): if o.fac == m.fac and o.state == "gather" and not o.kind in ["jets", "scramble"] and (nx.is_empty() or o.left < nx.left): nx = o
			var l1 := "Free time.  Press J for things to do"
			var l2: String = "%s with %s leaves in %d:%02d" % [nx.name, D.full_name(G.s.members[nx.lead]), int(nx.left) / 60, int(nx.left) % 60] if not nx.is_empty() and G.s.members.has(nx.lead) else ""
			var w := maxf(f.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, f.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
			draw_style_box(hud._box(Color(Hud.INK, 0.72), 10), Rect2(16, 54, w + 28, 58 if l2 != "" else 36)); draw_string(f, Vector2(30, 78), l1, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Hud.GOLD)
			if l2 != "": draw_string(f, Vector2(30, 101), l2, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		if Time.get_ticks_msec() > hud.mine_at: hud.mine_at = Time.get_ticks_msec() + 250; hud.mine = G.s.members.values().filter(func(o): return o.get("sq", "") == m.id)
		var mine: Array = hud.mine
		if hud.squad:
			var l := ["1  Call soldiers to me", "2  Follow me", "3  Hold where I'm looking", "4  Attack where I'm looking", "5  Fall back to me", "6  Send them home"]
			draw_style_box(hud._box(Color(Hud.INK, 0.85), 10), Rect2(C.x + 60, C.y - 110, 292, 214)); draw_string(f, Vector2(C.x + 78, C.y - 80), "Squad orders", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Hud.GOLD)
			if Pad.on: for i in 6: l[i] = Pad.ORDER_NAMES[i] + l[i].substr(1)
			for i in 6: draw_string(f, Vector2(C.x + 78, C.y - 50 + i * 26), l[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE if i == 0 or not mine.is_empty() else Color(1, 1, 1, 0.4))
		if not mine.is_empty() and not (p.veh and p.veh.kind == "jet"):
			draw_style_box(hud._box(Color(Hud.INK, 0.6), 10), Rect2(16, 176, 206, 30 + mine.size() * 24)); draw_string(f, Vector2(30, 196), "Your squad  (Q)", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Hud.GOLD)
			for i in mine.size():
				var o: Dictionary = mine[i]
				draw_string(f, Vector2(30, 219 + i * 24), D.full_name(o), HORIZONTAL_ALIGNMENT_LEFT, 180, 14, Color.WHITE if o.status == "ok" else Color("ff5a40"))
				draw_rect(Rect2(30, 223 + i * 24, 176, 3), Color(1, 1, 1, 0.15)); draw_rect(Rect2(30, 223 + i * 24, 176 * clampf(o.hp / 100.0, 0, 1), 3), Color("35c46a") if o.hp > 45 else Color("d5543f"))
				if main.people.has(o.id) and main.people[o.id].in_vehicle == "": _dot(p, main.people[o.id].global_position + Vector3(0, 2.15, 0))
		for g in main.nades: if g.node.global_position.distance_to(p.global_position) < 11.0: _marker(p, g.node.global_position, Color("ff5a40"), f); _out(f, Vector2(C.x - 200, S.y * 0.3), "GRENADE", HORIZONTAL_ALIGNMENT_CENTER, 400, 28, Color("ff5a40"))
		for k in main.surprise.marks(): _marker(p, k[1], Surprise.ORANGE, f); if not p.cam.is_position_behind(k[1]): _out(f, p.cam.unproject_position(k[1]).clamp(Vector2(40, 130), S - Vector2(40, 150)) + Vector2(-90, 26), k[0], HORIZONTAL_ALIGNMENT_CENTER, 180, 15, Color("ffb27a"))
		for k in main.duo.seen():
			_marker(p, k[1] + Vector3(0, 2, 0), Color("ff8a3c"), f)
			if not p.cam.is_position_behind(k[1]): var ms = p.cam.unproject_position(k[1] + Vector3(0, 2, 0)).clamp(Vector2(40, 130), S - Vector2(40, 150)); draw_arc(ms, 17, 0, TAU, 28, Color("ff8a3c"), 2.5); _out(f, ms + Vector2(-90, 36), k[0], HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color("ffb27a"))
		if p.veh and p.seat == 0 and p.free and not hud.panel.visible: _out(f, Vector2(C.x - 300, S.y - 34), Pad.words("LOOKING AROUND   Press L to face forward"), HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Hud.GOLD)
		if p.veh and p.seat > 0 and p.ride_t < 9.0 and p.veh.kind in ["jet", "heli", "car"]: _out(f, Vector2(C.x - 400, S.y * 0.2 + 30), "Right stick looks around" if Pad.on else "Look around with the mouse   C changes the view   Z marks a target", HORIZONTAL_ALIGNMENT_CENTER, 800, 18, Color.WHITE)
		if p.veh and p.seat < 2:
			var mt: String = main.duo.mate(G.me)
			if mt != "" and p.ride_t < 9.0 and (Duo.GUNNER.has(p.veh.model) or p.seat == 0): _out(f, Vector2(C.x - 400, S.y * 0.2), ("You are the gunner. %s drives." % D.full_name(G.s.members[mt]) if p.veh.kind == "tank" else "You are the gunner. %s flies." % D.full_name(G.s.members[mt])) if p.seat == 1 else ("%s has the guns.   K hands over the controls" % D.full_name(G.s.members[mt]) if Duo.GUNNER.has(p.veh.model) else "K hands the controls to %s" % D.full_name(G.s.members[mt])), HORIZONTAL_ALIGNMENT_CENTER, 800, 20, Color.WHITE)
		if main.gps != Vector2.INF: _marker(p, W.at(main.gps, 3), Color("35c46a"), f)
		for id in main.people:
			var o: Dictionary = G.s.members.get(id, {})
			if not o.is_empty() and o.status == "down" and o.fac == m.fac: _marker(p, o.pos + Vector3(0, 0.8, 0), Color("ff5a40"), f)
		# prompt
		if p.veh and G.s.vehicles.get(p.veh.vid, {}).has("fail") and not p.veh.on_ground and (Time.get_ticks_msec() / 300) % 4 != 0:
			var tl: bool = G.s.vehicles[p.veh.vid].fail == "tail"
			_out(f, Vector2(C.x - 400, S.y * 0.24), "TAIL ROTOR GONE" if tl else "ENGINE OUT", HORIZONTAL_ALIGNMENT_CENTER, 800, 32, Color("ff5a40"))
			_out(f, Vector2(C.x - 400, S.y * 0.24 + 30), Pad.words("Hold Space to slow the fall", "heli") if p.veh.kind == "heli" else "Keep the nose just below level and glide to flat ground", HORIZONTAL_ALIGNMENT_CENTER, 800, 19, Color.WHITE)
		if p.jumper: _out(f, Vector2(C.x - 400, S.y * 0.24), Pad.words("W A S D to steer" if p.chute else "Press Space to open your parachute"), HORIZONTAL_ALIGNMENT_CENTER, 800, 22, Color.WHITE)
		if p.use.has("t") and not hud.panel.visible and not (p.veh and p.veh.kind == "jet" and not p.veh.on_ground and not G.s.vehicles.get(p.veh.vid, {}).has("fail")):
			var t := Pad.words(p.use.t, p.veh.kind if p.veh else "")
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			var r := Rect2(C.x - w / 2 - 16, S.y * 0.68, w + 32, 40)
			draw_style_box(hud._box(Color(Hud.INK, 0.8), 8), r)
			if p.use.has("hold") and p.hold_t > 0: draw_rect(Rect2(r.position + Vector2(0, 36), Vector2(r.size.x * p.hold_t / p.use.hold, 4)), Hud.GOLD)
			draw_string(f, r.position + Vector2(16, 27), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
		var talk := []
		if main.voice.talking > 0: talk.append("You are on the radio" if main.voice.talking == 2 else "You are talking")
		for id in hud.speaking: if Time.get_ticks_msec() - hud.speaking[id] < 400 and G.s.members.has(id): talk.append(D.full_name(G.s.members[id]))
		for i in talk.size(): draw_string(f, Vector2(C.x - 200, S.y - 122 - i * 22), talk[i], HORIZONTAL_ALIGNMENT_CENTER, 400, 17, Color("8fd19e"))
	## The quick bar: what each number key does.
	func _quick(p: Player, m: Dictionary, f: Font, S: Vector2) -> void:
		var b: Array = G.bar_of(m); var z := Vector2(70, 58); var x0 := S.x / 2 - (9 * z.x + 8 * 4) / 2
		for i in 9:
			var r := Rect2(Vector2(x0 + i * (z.x + 4), S.y - z.y - 16), z)
			var it: String = b[i] if b[i] != "-" else ""
			var held: bool = it != "" and it == p.weapon
			draw_style_box(hud._box(Color("39434b", 0.92 if held else 0.7), 7), r)
			if held: draw_style_box(hud.frame(), r)
			if it != "":
				var n: int = m.items.get(it, 0); var a := 1.0 if D.WEAPONS.has(it) or n > 0 else 0.3
				var tx := Icons.get_pic(it)
				if tx: var k := minf((z.x - 8) / tx.get_width(), (z.y - 14) / tx.get_height()); var q := tx.get_size() * k; draw_texture_rect(tx, Rect2(r.get_center() - q / 2 + Vector2(0, 3), q), false, Color(1, 1, 1, a))
				else: draw_string(f, r.position + Vector2(3, 36), it, HORIZONTAL_ALIGNMENT_CENTER, z.x - 6, 11, Color(1, 1, 1, a))
				if D.ITEMS.has(it): _out(f, r.position + Vector2(0, z.y - 5), str(n), HORIZONTAL_ALIGNMENT_RIGHT, z.x - 6, 15, Color(1, 1, 1, maxf(a, 0.6)))
			draw_string(f, r.position + Vector2(6, 16), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Hud.GOLD if held else Color(1, 1, 1, 0.6))
		if hud.keys_t > 0: _out(f, Vector2(S.x / 2 - 400, S.y - z.y - 28), ("Up  phone      Share  inventory      Touchpad  map      Left  squad      Options  settings" if Pad.on else "Tab  phone      I  inventory      J  things to do      M  map      Q  squad      F1  all controls"), HORIZONTAL_ALIGNMENT_CENTER, 800, 16, Color(1, 1, 1, minf(1.0, hud.keys_t / 3.0) * 0.9))
	## A small arrow over the heads of your squad.
	func _dot(p: Player, at: Vector3) -> void:
		var cam = p.get_viewport().get_camera_3d()
		if cam == null or cam.is_position_behind(at) or cam.global_position.distance_to(at) > 160.0: return
		var c = cam.unproject_position(at)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -8), c + Vector2(6, -8), c]), Color("35c46a"))
	func _out(f: Font, at: Vector2, t: String, al: int, w: float, sz: int, c: Color) -> void:
		draw_string_outline(f, at, t, al, w, sz, 5, Color(0, 0, 0, 0.65)); draw_string(f, at, t, al, w, sz, c)
	## Weapons and what is left, enemies in the air, the lock-on box and missile warnings.
	func _weapons(main: Node, p: Player, m: Dictionary, f: Font, S: Vector2) -> void:
		var a = p.ars; var C := S / 2; var cam = p.cam; var red := Color("ff5a40")
		var l: Array = a.guns() + (["Flares"] if a.load.has("Flares") and p.seat == 0 else [])
		var y := S.y - 142.0 - l.size() * 24
		draw_style_box(hud._box(Color(Hud.INK, 0.72), 10), Rect2(S.x - 300, y - 8, 280, l.size() * 24 + 14))
		for i in l.size():
			var on: bool = l[i] == a.now()
			if on: draw_rect(Rect2(S.x - 296, y + i * 24 - 2, 272, 23), Color(Hud.GOLD, 0.22))
			draw_string(f, Vector2(S.x - 284, y + 16 + i * 24), "%s  %s" % [str(i + 1) if l[i] != "Flares" else "X", l[i]], HORIZONTAL_ALIGNMENT_LEFT, 180, 16, Hud.GOLD if on else Color.WHITE)
			draw_string(f, Vector2(S.x - 124, y + 16 + i * 24), str(a.load[l[i]]), HORIZONTAL_ALIGNMENT_RIGHT, 90, 17, red if a.load[l[i]] == 0 else Color.WHITE)
		var me = p.veh.global_position
		var fly: bool = p.veh.kind in ["jet", "heli"]
		for vid in main.vehicles:
			var v: Dictionary = G.s.vehicles.get(vid, {})
			if v.is_empty() or vid == p.veh.vid or v.hp <= 0 or v.has("fail") or not Falls.aircraft(v): continue
			var q: Vector3 = main.vehicles[vid].global_position; var d := q.distance_to(me)
			if d > 6500.0 or q.y - W.height(Vector2(q.x, q.z)) < 8.0 or cam.is_position_behind(q): continue
			var foe := G.at_war(v.fac, m.fac)
			if not foe and (not fly or d > 3000.0): continue
			var s = cam.unproject_position(q); var c := red if foe else (Color("7dff9a") if G.allied(v.fac, m.fac) else Color("d8dde0"))
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: draw_line(s + k * 13, s + k * 13 - Vector2(k.x * 7, 0), c, 2); draw_line(s + k * 13, s + k * 13 - Vector2(0, k.y * 7), c, 2)
			_out(f, s + Vector2(-70, 30), "%s  %.1f km" % [D.FACTIONS[v.fac].name, d / 1000.0], HORIZONTAL_ALIGNMENT_CENTER, 140, 13, c)
		if fly and a.tgt != "" and main.vehicles.has(a.tgt):
			var q: Vector3 = main.vehicles[a.tgt].global_position
			if not cam.is_position_behind(q):
				var s = cam.unproject_position(q); var done = a.lock >= 1.0
				if a.now() == "Missiles":
					var r := lerpf(60, 24, a.lock)
					draw_arc(s, r, 0, TAU * maxf(a.lock, 0.05), 40, red if done else Hud.GOLD, 3); _out(f, s + Vector2(-80, -r - 10), "LOCKED" if done else "Locking", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, red if done else Hud.GOLD)
				else:
					var ld = a.lead()
					if ld != Vector3.INF and not cam.is_position_behind(ld) and q.distance_to(me) < 1600.0: draw_circle(cam.unproject_position(ld), 5, red); draw_arc(cam.unproject_position(ld), 12, 0, TAU, 24, red, 2)
		if a.now() == "Bombs":
			var bp = a.bomb_at()
			if bp != Vector3.INF and not cam.is_position_behind(bp):
				var s = cam.unproject_position(bp); draw_arc(s, 20, 0, TAU, 32, Color("7dff9a"), 3); draw_circle(s, 3, Color("7dff9a")); _out(f, s + Vector2(-60, 38), "Bomb", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("7dff9a"))
		if p.veh.kind == "heli" and p.veh.parts.size() > 0: for k in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: draw_line(C + k * 6, C + k * 16, Color(1, 1, 1, 0.85), 2)
		if p.veh.kind == "tank" and a.now() != "":
			for k in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: draw_line(C + k * 7, C + k * 20, Color(1, 1, 1, 0.9), 2)
			var bo = a.bore()
			if not cam.is_position_behind(bo): draw_arc(cam.unproject_position(bo), 11, 0, TAU, 28, Color("7dff9a"), 2)
			var w: float = a.cool.get(a.now(), 0.0) / Arsenal.RATE[a.now()]
			if a.now() == "Shells" and w > 0: draw_rect(Rect2(C.x - 40, C.y + 34, 80, 5), Color(0, 0, 0, 0.5)); draw_rect(Rect2(C.x - 40, C.y + 34, 80 * (1.0 - w), 5), Hud.GOLD)
		var th: float = main.airwar.threat(p.veh.vid)
		if th < INF and (Time.get_ticks_msec() / 160) % 3 != 0: _out(f, Vector2(C.x - 350, S.y * 0.36), Pad.words("MISSILE  %d m   PRESS X" % int(th)), HORIZONTAL_ALIGNMENT_CENTER, 700, 32, red)
	## Horizon lines, speed, height, heading and warnings, the way a head-up display shows them.
	func _cockpit(p: Player, _m: Dictionary, f: Font, S: Vector2, y: float) -> void:
		var v: Vehicle = p.veh; var a: Dictionary = v.air; var d := Flight.spec(v.model); var cam = p.cam
		var C := S / 2; var g := Color("7dff9a"); var warn := Color("ff5a40")
		var fl := Vector3(-v.basis.z.x, 0, -v.basis.z.z).normalized()
		var rt := fl.cross(Vector3.UP)
		for an in range(-60, 61, 10):
			var e := deg_to_rad(an)
			var c = cam.global_position + (fl * cos(e) + Vector3.UP * sin(e)) * 1000.0
			if cam.is_position_behind(c): continue
			var w := 260.0 if an == 0 else 90.0
			var p0 = cam.unproject_position(c - rt * w); var p1 = cam.unproject_position(c + rt * w)
			var mid = (p0 + p1) / 2
			if mid.distance_to(C) > S.y * 0.36 or not p.third and mid.y > S.y * 0.6: continue
			var u = (p1 - p0).normalized(); var L = (p1 - p0).length() / 2
			for sd in [-1.0, 1.0]: draw_line(mid + u * sd * L * 0.35, mid + u * sd * L, Color(g, 0.75), 2.0 if an == 0 else 1.5)
			if an != 0: _out(f, mid + u * (L + 6) + Vector2(0, 5), str(an), HORIZONTAL_ALIGNMENT_LEFT, 40, 13, g)
		if v.velocity.length() > 15: # where the aircraft is really going
			var q = cam.global_position + v.velocity.normalized() * 1000.0
			if not cam.is_position_behind(q): var s = cam.unproject_position(q); draw_arc(s, 8, 0, TAU, 20, g, 2); draw_line(s + Vector2(8, 0), s + Vector2(18, 0), g, 2); draw_line(s - Vector2(8, 0), s - Vector2(18, 0), g, 2); draw_line(s - Vector2(0, 8), s - Vector2(0, 15), g, 2)
		var kt := v.velocity.length() * 1.944
		var hft: float = (v.global_position.y - W.height(Vector2(v.global_position.x, v.global_position.z)) + v.foot) * 3.281
		var vs := Flight.stall(d, a.flap) * 1.944
		var low: bool = kt < vs * 1.12 and not v.on_ground
		_out(f, Vector2(C.x - 370, C.y + 6), "%d" % kt, HORIZONTAL_ALIGNMENT_RIGHT, 90, 28, warn if low else g); _out(f, Vector2(C.x - 370, C.y + 26), "knots", HORIZONTAL_ALIGNMENT_RIGHT, 90, 13, g)
		_out(f, Vector2(C.x + 280, C.y + 6), "%d" % (roundi(hft / 10.0) * 10 if hft > 100 else roundi(hft)), HORIZONTAL_ALIGNMENT_LEFT, 120, 28, g); _out(f, Vector2(C.x + 280, C.y + 26), "feet  %+d /min" % (roundi(v.velocity.y * 196.8 / 100.0) * 100), HORIZONTAL_ALIGNMENT_LEFT, 170, 13, g)
		_out(f, Vector2(C.x - 60, S.y * 0.2), "%03d" % Atc.heading(Vector2(-v.basis.z.x, -v.basis.z.z)), HORIZONTAL_ALIGNMENT_CENTER, 120, 24, g)
		_out(f, Vector2(C.x - 370, C.y + 50), "%.1f G" % (a.n if not v.on_ground else 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 90, 15, g)
		draw_string(f, Vector2(S.x - 284, y + 74), "Power %d%%  %s  Flaps %s" % [int(v.throttle * 100), "Gear down" if a.gear else "Gear up", ["up", "half", "full"][a.flap]], HORIZONTAL_ALIGNMENT_LEFT, 268, 15)
		var w := ""
		if not v.on_ground:
			if a.stalled or kt < vs: w = "STALL   Nose down, full power"
			elif v.velocity.y < -12 and hft / 3.281 < -v.velocity.y * 7.0 and hft > 30: w = "PULL UP"
			elif hft < 500 and v.velocity.y < -1 and not a.gear and kt < vs * 1.7 and v.throttle < 0.7: w = "GEAR IS UP" # only when it looks like a landing
		if w != "" and (Time.get_ticks_msec() / 250) % 3 != 0: _out(f, Vector2(C.x - 300, S.y * 0.3), w, HORIZONTAL_ALIGNMENT_CENTER, 600, 28, warn)
		var nose = cam.global_position - v.global_basis.z * 1000.0 # where the nose, and the gun, points
		if not cam.is_position_behind(nose):
			var ns = cam.unproject_position(nose)
			for d2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: draw_line(ns + d2 * 5, ns + d2 * 13, Color(1, 1, 1, 0.85), 2)
		if Player.easy: # where the pilot is pointing
			var at = cam.global_position - Basis.from_euler(Vector3(p.aim_d.y, p.aim_d.x, 0)).z * 1000.0
			if not cam.is_position_behind(at) and not v.on_ground: var ms = cam.unproject_position(at); draw_arc(ms, 20, 0, TAU, 32, Color(0, 0, 0, 0.5), 5); draw_arc(ms, 20, 0, TAU, 32, Hud.GOLD, 3)
			return
		var o := Vector2(C.x, S.y - 70) # the stick
		draw_rect(Rect2(o - Vector2(34, 34), Vector2(68, 68)), Color(0, 0, 0, 0.35)); draw_rect(Rect2(o - Vector2(34, 34), Vector2(68, 68)), Color(g, 0.5), false, 1.5)
		draw_circle(o + p.lead * 32, 5, g)
	## The helicopter's stick, and a line that tips with it.
	## Realistic helicopter: the gold ring is where you point, the cross is where the nose is, and the bar is power.
	func _rotor(p: Player, f: Font, S: Vector2) -> void:
		var v: Vehicle = p.veh; var cam := p.cam; var from := cam.global_position; var g := Color("7dff9a")
		if not v.on_ground:
			var at := from - Basis(p.aim_q).z * 600.0; var nose := from - v.global_basis.z * 600.0
			if not cam.is_position_behind(at) and not p.hover: var a := cam.unproject_position(at); draw_arc(a, 20, 0, TAU, 32, Color(0, 0, 0, 0.5), 5); draw_arc(a, 20, 0, TAU, 32, Hud.GOLD, 3)
			if not cam.is_position_behind(nose):
				var n := cam.unproject_position(nose); var r := (cam.global_basis.inverse() * v.global_basis.x); var u := Vector2(r.x, -r.y).normalized() * 16.0
				draw_line(n - u * 1.6, n - u * 0.4, g, 3); draw_line(n + u * 0.4, n + u * 1.6, g, 3); draw_circle(n, 2.5, g)
			# a small horizon, so you know which way is up
			var o := Vector2(S.x / 2, S.y - 84); var R := 46.0; var b := v.global_basis
			draw_circle(o, R + 6, Color(Hud.INK, 0.6)); draw_arc(o, R + 6, 0, TAU, 48, Color(1, 1, 1, 0.35), 1.5)
			var roll := atan2(b.x.y, b.y.y); var hz := Vector2.RIGHT.rotated(roll); var m := o + Vector2(0, 1).rotated(roll) * clampf(asin(clampf(-b.z.y, -1, 1)) / 1.57, -1, 1) * R * 0.9
			var half := sqrt(maxf(0.0, R * R - m.distance_squared_to(o))); draw_line(m - hz * half, m + hz * half, Color("8fc7ff"), 2.5); draw_line(m, m + Vector2(0, 9).rotated(roll), Color("b98a55"), 3)
			draw_line(o - Vector2(18, 0), o - Vector2(6, 0), Hud.GOLD, 3); draw_line(o + Vector2(6, 0), o + Vector2(18, 0), Hud.GOLD, 3)
		var ev := Chopper.even(v.model); var B := Rect2(S.x / 2 - 92, S.y - 130, 14, 92)
		draw_rect(B, Color(Hud.INK, 0.7)); var ph := B.size.y * v.throttle
		draw_rect(Rect2(B.position.x, B.end.y - ph, 14, ph), Hud.GOLD if absf(v.throttle - ev) > 0.02 else g)
		var ey := B.end.y - B.size.y * ev; draw_line(Vector2(B.position.x - 5, ey), Vector2(B.end.x + 5, ey), Color.WHITE, 2)
		var agl: float = v.global_position.y - v.ground(v.global_position) + v.foot
		var t := "Hovering" if p.hover else ("Hold Space for power" if v.on_ground else ("%d m off the ground" % int(agl) if agl < 40.0 else ""))
		if not v.on_ground and v.velocity.y < -9.0 and agl < -v.velocity.y * 3.0: t = "PULL UP"
		if t != "": _out(f, Vector2(S.x / 2 + 66, S.y - 78), t, HORIZONTAL_ALIGNMENT_LEFT, 300, 18 if t != "PULL UP" else 26, Color.WHITE if t != "PULL UP" else Color("ff5a4a"))
	func _stick(p: Player, f: Font, S: Vector2) -> void:
		var o := Vector2(S.x / 2, S.y - 84); var R := 46.0; var c: Vector2 = p.tilt_stick
		draw_circle(o, R + 6, Color(Hud.INK, 0.6)); draw_arc(o, R + 6, 0, TAU, 48, Color(1, 1, 1, 0.35), 1.5)
		var e = p.veh.basis.get_euler()
		var u := Vector2.RIGHT.rotated(e.z); var m := o + Vector2(0, clampf(e.x, -0.5, 0.5) * R * 1.3)
		draw_line(m - u * R * 0.8, m + u * R * 0.8, Color(1, 1, 1, 0.6), 2)
		draw_circle(o + Vector2(c.x, -c.y) * R, 7, Hud.GOLD)
		var agl: float = p.veh.global_position.y - p.veh.ground(p.veh.global_position) + p.veh.foot
		var t := "Hovering" if c == Vector2.ZERO and p.veh.velocity.length() < 2.0 else ("Levelling out" if c == Vector2.ZERO and Input.get_axis("back", "fwd") == 0 else "")
		if agl < 30.0: t = "%d m off the ground" % int(agl)
		if t != "": _out(f, Vector2(S.x / 2 + 66, S.y - 78), t, HORIZONTAL_ALIGNMENT_LEFT, 300, 16, Color.WHITE)
	## What the tower and the pilot said, and what to do next.
	func _radio(main: Node, p: Player, f: Font, S: Vector2) -> void:
		var t: Atc = main.atc
		var y := 92.0
		for l in t.lines:
			var s: String = "%s:  %s" % [l.who, l.text]
			var sz := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 520, 16)
			draw_style_box(hud._box(Color(Hud.INK, 0.74), 8), Rect2(S.x - 564, y - 20, 544, sz.y + 16))
			draw_multiline_string(f, Vector2(S.x - 552, y), s, HORIZONTAL_ALIGNMENT_LEFT, 520, 16, -1, Color("cfd6d9") if l.me else Color("ffe08a"))
			y += sz.y + 24
		if t.hint != "" and p.ride_t > 6.0:
			var hy := (S.y - 232 if p.veh.kind == "heli" else S.y - 160) if p.third else S.y * 0.57 # clear of the dials
			var w := f.get_string_size(t.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_style_box(hud._box(Color(Hud.INK, 0.8), 10), Rect2(S.x / 2 - w / 2 - 18, hy, w + 36, 38)); draw_string(f, Vector2(S.x / 2 - w / 2, hy + 25), t.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Hud.GOLD)
		if t.goal != Vector3.INF:
			_marker(p, t.goal, Color("ffd23a"), f)
			if not p.cam.is_position_behind(t.goal): _out(f, p.cam.unproject_position(t.goal).clamp(Vector2(40, 130), size - Vector2(40, 150)) + Vector2(-60, 26), t.goal_t, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("ffd23a"))
	func _marker(p: Player, w: Vector3, col: Color, f: Font) -> void:
		var c = p.cam
		var d = c.global_position.distance_to(w)
		if c.is_position_behind(w): return
		var s = c.unproject_position(w).clamp(Vector2(40, 130), size - Vector2(40, 150))
		draw_colored_polygon(PackedVector2Array([s + Vector2(0, 9), s + Vector2(-8, -3), s + Vector2(0, -12), s + Vector2(8, -3)]), col)
		var t := "%d m" % int(d) if d < 1000 else "%.1f km" % (d / 1000)
		draw_string_outline(f, s + Vector2(-50, -18), t, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, 5, Color(0, 0, 0, 0.7)); draw_string(f, s + Vector2(-50, -18), t, HORIZONTAL_ALIGNMENT_CENTER, 100, 15)

class MapView extends Control:
	var hud: Hud
	var zoom := 0.0
	var ctr := Vector2.ZERO
	var drag := false
	var moved := 0.0
	var fog: ImageTexture
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		zoom = 660.0 / 17000.0
		var pp: Vector3 = hud.main.player.global_position
		ctr = Vector2(pp.x, pp.z)
		var im := Image.create(G.MAPN, G.MAPN, false, Image.FORMAT_RGBA8)
		var m: PackedByteArray = G.s.mapped[G.m().fac]
		var sk: Dictionary = G.m().sketch
		for i in m.size(): im.set_pixel(i % G.MAPN, i / G.MAPN, Color(0, 0, 0, 0) if m[i] else (Color(0.1, 0.1, 0.12, 0.55) if sk.has(i) else Color(0.07, 0.08, 0.09, 1)))
		fog = ImageTexture.create_from_image(im)
	func to_s(p: Vector2) -> Vector2: return (p - ctr) * zoom + size / 2
	func to_w(p: Vector2) -> Vector2: return (p - size / 2) / zoom + ctr
	func known(p: Vector2) -> bool: return G.mapped(G.m().fac, p) or G.m().sketch.has(G.cell_of(p).y * G.MAPN + G.cell_of(p).x)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: var w := to_w(e.position); zoom = minf(zoom * 1.25, 1.5); ctr += w - to_w(e.position)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom = maxf(zoom / 1.25, 540.0 / 48000.0)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: drag = true; moved = 0
				else:
					drag = false
					if moved < 6:
						if known(to_w(e.position)): hud.main.set_gps(to_w(e.position))
						else: hud.note("That area is not mapped, so the GPS cannot route there.")
			queue_redraw(); accept_event()
		elif e is InputEventMouseMotion and drag: ctr -= e.relative / zoom; moved += e.relative.length(); queue_redraw()
	func _draw() -> void:
		var f := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color("111416"))
		var r := Rect2(to_s(Vector2(-W.HALF, -W.HALF)), Vector2.ONE * W.HALF * 2 * zoom)
		draw_texture_rect(hud.map_tex, r, false)
		if G.s.has("front"): draw_texture_rect(Front.land(), r, false)
		var vis := Rect2(to_w(Vector2.ZERO), size / zoom).grow(300)
		for rd in W.roads:
			var pts := PackedVector2Array()
			var c: Color = [Color("f0c95a"), Color("e8e4da"), Color("9c7a50")][rd.kind]
			for p in rd.pts:
				if vis.has_point(p): pts.append(to_s(p))
				else:
					if pts.size() > 1: draw_polyline(pts, c, 3.0 if rd.kind == 0 else 1.8)
					pts = PackedVector2Array()
			if pts.size() > 1: draw_polyline(pts, c, 3.0 if rd.kind == 0 else 1.8)
		for s in W.sites:
			if not vis.intersects(Rect2(s.c - s.half, s.half * 2)): continue
			draw_rect(Rect2(to_s(s.c - s.half), s.half * 2 * zoom), Color(D.FACTIONS[s.fac].col, 0.25))
			if zoom > 0.12:
				for af in W.fields_of(s): for ar in W.air_rects(af):
					var c0: Vector2 = W.in_base(af, "air", ar.position); var c1: Vector2 = W.in_base(af, "air", ar.end)
					draw_rect(Rect2(to_s(s.c + c0), Vector2.ZERO).expand(to_s(s.c + c1)), Color("8f9596"))
				for st in s.streets: draw_line(to_s(s.c + st[0]), to_s(s.c + st[1]), Color("d8d8d0"), maxf(1.5, st[2] * zoom))
				for b in s.buildings:
					var z: Array = Buildings.SIZE[b.type]
					var d := Vector2(z[1], z[0]) if absf(sin(b.rot)) > 0.5 else Vector2(z[0], z[1])
					draw_rect(Rect2(to_s(s.c + b.lp - d / 2), d * zoom), Color("4a4f52"))
					if zoom > 0.5 and not b.type in ["house", "house_l", "townhouse", "estate"]: draw_string(f, to_s(s.c + b.lp) + Vector2(-60, 4), b.type.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, 120, 13)
		draw_texture_rect(fog, r, false)
		for s in W.sites: if known(s.c): draw_string_outline(f, to_s(s.c) + Vector2(-110, -s.half.y * zoom - 8), s.name, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, 6, Color.BLACK); draw_string(f, to_s(s.c) + Vector2(-110, -s.half.y * zoom - 8), s.name, HORIZONTAL_ALIGNMENT_CENTER, 220, 15)
		if G.s.has("front"):
			for i in W.posts.size():
				var at := to_s(Front.site(i).c); var own := int(Front.S().posts[i].own); var hot: bool = int(Front.S().atk.get("post", -1)) == i
				if hot and (Time.get_ticks_msec() / 400) % 2 == 0: draw_circle(at, 17, Color("ff5a40"))
				draw_circle(at, 12, Color.BLACK); draw_circle(at, 10.5, D.FACTIONS[own].col.darkened(0.15))
				draw_string_outline(f, at + Vector2(-10, 6), {"outpost": "O", "radar": "R", "fuel": "F"}[Front.site(i).kind], HORIZONTAL_ALIGNMENT_CENTER, 20, 16, 4, Color.BLACK); draw_string(f, at + Vector2(-10, 6), {"outpost": "O", "radar": "R", "fuel": "F"}[Front.site(i).kind], HORIZONTAL_ALIGNMENT_CENTER, 20, 16)
				if not known(Front.site(i).c): draw_string_outline(f, at + Vector2(-80, -16), Front.site(i).name, HORIZONTAL_ALIGNMENT_CENTER, 160, 13, 5, Color.BLACK); draw_string(f, at + Vector2(-80, -16), Front.site(i).name, HORIZONTAL_ALIGNMENT_CENTER, 160, 13)
			if Front.count(G.m().fac, "radar") > 0:
				for id in hud.main.vehicles:
					var v: Dictionary = G.s.vehicles.get(id, {})
					if v.is_empty() or not Falls.aircraft(v) or not G.at_war(v.fac, G.m().fac): continue
					var q: Vector3 = hud.main.vehicles[id].global_position
					if q.y < W.height(Vector2(q.x, q.z)) + 15.0: continue
					var at := to_s(Vector2(q.x, q.z)); draw_circle(at, 7, Color.BLACK); draw_circle(at, 5.5, Color("ff4a36"))
		for k in hud.main.surprise.marks(): var mb := to_s(Vector2(k[1].x, k[1].z)); draw_circle(mb, 7, Surprise.ORANGE); draw_arc(mb, 11, 0, TAU, 24, Surprise.ORANGE, 2)
		for k in hud.main.duo.seen(): var ma := to_s(Vector2(k[1].x, k[1].z)); draw_arc(ma, 9, 0, TAU, 24, Color("ff8a3c"), 3); draw_circle(ma, 3, Color("ff8a3c"))
		var gp: PackedVector2Array = hud.main.gps_path
		if hud.main.gps != Vector2.INF:
			if gp.size() > 1: draw_polyline(PackedVector2Array(Array(gp).map(func(p): return to_s(p))), Color("35c46a"), 4)
			draw_circle(to_s(hud.main.gps), 7, Color("35c46a"))
		var m: Dictionary = G.m()
		if not m.job.is_empty(): var p: Vector3 = m.job.steps[m.job.step].pos; draw_circle(to_s(Vector2(p.x, p.z)), 7, Hud.GOLD)
		for q in G.s.members.values(): if not q.bot and q.id != m.id and q.fac == m.fac and q.on: draw_circle(to_s(Vector2(q.pos.x, q.pos.z)), 5, Color("5a9bd0")); draw_string(f, to_s(Vector2(q.pos.x, q.pos.z)) + Vector2(8, 4), D.full_name(q), HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		for v in G.s.vehicles.values(): # your own cars in gold, your military's aircraft in blue
			var k: String = D.VEHICLES[v.model].kind
			if v.owner != m.id and (v.fac != m.fac or v.owner != "" or not k in ["heli", "jet"]): continue
			var at := to_s(Vector2(v.pos.x, v.pos.z)); var c := Hud.GOLD if v.owner == m.id else Color("6fb7ff")
			draw_circle(at, 5.5, Color.BLACK); draw_circle(at, 4.2, c)
			if zoom > 0.12: draw_string_outline(f, at + Vector2(8, 5), v.model, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color.BLACK); draw_string(f, at + Vector2(8, 5), v.model, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c)
		var me := to_s(Vector2(hud.main.player.global_position.x, hud.main.player.global_position.z))
		var a: float = -(hud.main.player.veh._yaw() if hud.main.player.veh else hud.main.player.yaw)
		draw_colored_polygon(PackedVector2Array([me + Vector2(0, -11).rotated(a), me + Vector2(7, 8).rotated(a), me + Vector2(0, 4).rotated(a), me + Vector2(-7, 8).rotated(a)]), Color.WHITE)
	func _process(_d: float) -> void: queue_redraw()
