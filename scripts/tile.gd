class_name Tile
extends Button
## A picture button for one thing you own or can buy. Tiles can be dragged onto the quick bar.

var hud: Hud
var it := ""             # what it shows
var sub := ""            # small text under the name
var slot := -1           # 0 to 8 on the quick bar
var glyph := ""          # phone apps draw a symbol instead of a picture
var chosen := false
var dim := false

static func make(h: Hud, thing: String, small: String, size_: Vector2, fn: Callable) -> Tile:
	var t := Tile.new(); t.hud = h; t.it = thing; t.sub = small; t.custom_minimum_size = size_; t.pressed.connect(fn); t.focus_mode = Control.FOCUS_NONE
	return t

func _process(_dt: float) -> void: if it != "" and glyph == "" and not Icons.pics.has(Icons.key(it)): queue_redraw(); set_process(true)

func _draw() -> void:
	var f := get_theme_default_font()
	if chosen: draw_style_box(hud.frame(), Rect2(Vector2.ZERO, size))
	if glyph != "": Tile.symbol(self, glyph, Vector2(38, size.y / 2)); draw_string(f, Vector2(72, size.y / 2 - 4), it, HORIZONTAL_ALIGNMENT_LEFT, size.x - 78, 19); draw_string(f, Vector2(72, size.y / 2 + 18), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - 78, 14, Hud.DIM); return
	var a := 0.35 if dim else 1.0
	if it != "":
		var low := 24.0 if slot >= 0 else 42.0
		var box := Rect2(8, 6, size.x - 16, size.y - low - 8)
		var tx := Icons.get_pic(it)
		if tx: var k := minf(box.size.x / tx.get_width(), box.size.y / tx.get_height()); var z := tx.get_size() * k; draw_texture_rect(tx, Rect2(box.get_center() - z / 2, z), false, Color(1, 1, 1, a))
		draw_string(f, Vector2(4, size.y - (8 if slot >= 0 else 25)), it, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 13 if slot >= 0 else 15, Color(1, 1, 1, a))
		if slot < 0: draw_string(f, Vector2(4, size.y - 8), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 13, Hud.DIM)
	if slot >= 0: draw_string(f, Vector2(8, 18), str(slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Hud.GOLD)

func _get_drag_data(_p: Vector2) -> Variant:
	if it == "" or glyph != "" or not (D.WEAPONS.has(it) or D.ITEMS.has(it) or D.FURNISHINGS.has(it)) or hud.app != "Inventory": return null
	var c := Control.new(); var r := TextureRect.new(); r.texture = Icons.get_pic(it); r.size = Vector2(108, 72); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.position = -r.size / 2; c.add_child(r)
	set_drag_preview(c)
	return {"it": it, "slot": slot}
func _can_drop_data(_p: Vector2, d: Variant) -> bool: return d is Dictionary and d.has("it") and (slot >= 0 or d.slot >= 0)
func _drop_data(_p: Vector2, d: Variant) -> void:
	if slot >= 0: G.act("bar", {"i": slot, "it": d.it})
	else: G.act("bar", {"i": d.slot, "it": ""}) # dragged off the bar
	hud.soon()

## Simple drawn symbols for the phone.
static func symbol(c: CanvasItem, n: String, o: Vector2) -> void:
	var col: Color = {"Today": Color("e0a92a"), "Medals": Color("b8862b"), "Map": Color("4fa05c"), "Inventory": Color("b07a3c"), "My cars": Color("c8453c"), "My guns": Color("6b7780"), "Messages": Color("3f86c9"), "Calls": Color("3fa267"), "Music": Color("a64fb0"), "Notes": Color("d3b04a"), "Wiki": Color("4a7f9c"), "Command": Color("8a6d1c"), "Missiles": Color("a8392f"), "People": Color("5b6fb5"), "Controls": Color("56616a"), "Sound": Color("3c8f8f"), "Settings": Color("6a6f76")}.get(n, Color("56616a"))
	var sb := StyleBoxFlat.new(); sb.bg_color = col; sb.set_corner_radius_all(12); sb.draw(c.get_canvas_item(), Rect2(o - Vector2(24, 24), Vector2(48, 48)))
	var w := Color.WHITE
	var line := func(p: Array, th := 3.0): var a := PackedVector2Array(); for i in range(0, p.size(), 2): a.append(o + Vector2(p[i], p[i + 1])); c.draw_polyline(a, w, th, true)
	var box := func(x: float, y: float, a: float, b: float, k := w): c.draw_rect(Rect2(o + Vector2(x, y), Vector2(a, b)), k)
	match n:
		"Today": c.draw_arc(o, 14, 0, TAU, 32, w, 3, true); line.call([0, -8, 0, 0, 7, 4])
		"Map": c.draw_circle(o + Vector2(0, -4), 10, w); c.draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 0), o + Vector2(9, 0), o + Vector2(0, 16)]), w); c.draw_circle(o + Vector2(0, -4), 4, col)
		"Inventory": box.call(-13, -6, 26, 20); c.draw_arc(o + Vector2(0, -7), 7, PI, TAU, 16, w, 3, true); box.call(-7, 2, 14, 4, col)
		"My cars": box.call(-15, -1, 30, 9); c.draw_colored_polygon(PackedVector2Array([o + Vector2(-10, -1), o + Vector2(-6, -10), o + Vector2(6, -10), o + Vector2(10, -1)]), w); for x in [-8, 8]: c.draw_circle(o + Vector2(x, 9), 5, w); c.draw_circle(o + Vector2(x, 9), 2, col)
		"My guns": box.call(-15, -7, 30, 7); c.draw_colored_polygon(PackedVector2Array([o + Vector2(-14, 0), o + Vector2(-5, 0), o + Vector2(-8, 13), o + Vector2(-16, 13)]), w); line.call([-4, 0, -4, 6, 3, 6, 4, 0], 2.0)
		"Messages": box.call(-14, -11, 28, 18); c.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, 6), o + Vector2(2, 6), o + Vector2(-8, 14)]), w); for x in [-7, 0, 7]: c.draw_circle(o + Vector2(x, -2), 2, col)
		"Calls": c.draw_arc(o + Vector2(6, -6), 17, PI * 0.55, PI * 0.95, 16, w, 6, true); box.call(-15, -13, 9, 8); box.call(4, 6, 9, 8)
		"Music": line.call([-6, 9, -6, -11, 10, -14, 10, 6]); c.draw_circle(o + Vector2(-9, 9), 5, w); c.draw_circle(o + Vector2(7, 6), 5, w)
		"Notes": box.call(-11, -14, 22, 28); for y in [-7, -1, 5]: box.call(-7, y, 14, 2, col)
		"Wiki": box.call(-15, -10, 14, 20); box.call(1, -10, 14, 20); for y in [-5, 0, 5]: box.call(-12, y, 8, 2, col); box.call(4, y, 8, 2, col)
		"Medals": c.draw_colored_polygon(PackedVector2Array([o + Vector2(-9, -16), o + Vector2(9, -16), o + Vector2(9, -4), o + Vector2(0, 3), o + Vector2(-9, -4)]), w); c.draw_circle(o + Vector2(0, 8), 9, w); c.draw_circle(o + Vector2(0, 8), 5, col)
		"Command":
			var p := PackedVector2Array(); for i in 10: p.append(o + Vector2.from_angle(-PI / 2 + i * PI / 5) * (16.0 if i % 2 == 0 else 6.5))
			c.draw_colored_polygon(p, w)
		"Missiles": c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -16), o + Vector2(5, -8), o + Vector2(5, 7), o + Vector2(11, 14), o + Vector2(-11, 14), o + Vector2(-5, 7), o + Vector2(-5, -8)]), w)
		"People": for x in [-7, 7]: c.draw_circle(o + Vector2(x, -6), 5, w); box.call(x - 6, 1, 12, 11)
		"Controls": box.call(-15, -9, 30, 19); for i in 4: box.call(-12 + i * 7, -5, 4, 4, col); box.call(-7, 3, 14, 3, col)
		"Sound": box.call(-14, -5, 7, 10); c.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, -5), o + Vector2(1, -13), o + Vector2(1, 13), o + Vector2(-8, 5)]), w); c.draw_arc(o, 8, -0.8, 0.8, 12, w, 3, true); c.draw_arc(o, 14, -0.8, 0.8, 12, w, 3, true)
		"Settings": c.draw_arc(o, 9, 0, TAU, 32, w, 5, true); for i in 8: c.draw_line(o + Vector2.from_angle(TAU * i / 8) * 9, o + Vector2.from_angle(TAU * i / 8) * 16, w, 4)
