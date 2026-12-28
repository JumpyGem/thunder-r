class_name Cockpit
extends Node3D
## What the pilot sees from the seat: panel with working instruments, frames, stick, power lever and blocky arms. The eye is at the origin.

var v: Vehicle
var stick := Node3D.new()
var lever := Node3D.new()
var gauges: Gauges
var lead := Vector2.ZERO

func setup(veh: Vehicle, seat: int) -> void:
	v = veh
	var e := veh.eye(seat)
	position = e
	var big := veh.spec.has("cargo")
	var heli := veh.kind == "heli"
	var k := Kit.new()
	var dark := Color("25292c"); var mid := Color("3a4043"); var frame := Color("2f3538")
	var vp := SubViewport.new(); vp.size = Vector2i(1024, 400); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	gauges = Gauges.new(); gauges.v = veh; gauges.size = Vector2(1024, 400); vp.add_child(gauges); add_child(vp)
	var wide := 1.12 if big else ((0.5 if veh.model == "Attack helicopter" else 0.95) if heli else 0.5) # half width of the cabin
	var cx := -e.x if big or heli else 0.0
	k.box(Vector3(cx, -0.55, -0.86), Vector3(wide * 2, 0.62, 0.14), mid, false)   # panel
	k.box(Vector3(cx, -0.23, -0.84), Vector3(wide * 2, 0.035, 0.3), dark, false)  # shade over it
	k.box(Vector3(cx, -1.12, -0.2), Vector3(wide * 2, 0.05, 1.6), dark, false)    # floor
	for s in [-1, 1]:
		k.box(Vector3(cx + s * (wide - 0.05), -0.66, -0.15), Vector3(0.12, 0.85, 1.4), mid, false)
		k.box(Vector3(cx + s * (wide - 0.04), -0.24, -0.15), Vector3(0.09, 0.05, 1.5), frame, false)
	if big or heli:
		var top := 0.44 if big else 0.5
		k.box(Vector3(cx, top + 0.03, -0.1), Vector3(wide * 2, 0.06, 1.3), dark, false)
		var n := 4 if big else 3
		for i in n:
			var x := cx + lerpf(-wide, wide, i / float(n - 1))
			_bar(k, Vector3(x, -0.23, -0.95), Vector3(cx + (x - cx) * 0.93, top, -0.68), 0.045, frame)
		for s in [-1, 1]:
			_bar(k, Vector3(cx + s * wide, -0.23, 0.1), Vector3(cx + s * wide, top, 0.1), 0.06, frame)
		if big: k.box(Vector3(cx, -0.3, 0.62), Vector3(wide * 2, 1.6, 0.05), mid, false)
		k.box(Vector3(cx, top - 0.02, -0.42), Vector3(0.5, 0.05, 0.3), mid, false)
		for i in 6: k.box(Vector3(cx - 0.18 + i * 0.07, top - 0.05, -0.42), Vector3(0.03, 0.02, 0.03), Color(0.9, 0.65, 0.2, 0.5) if i % 3 == 0 else Color("8a9094"), false)
		k.box(Vector3(cx, -0.72, -0.4), Vector3(0.24, 0.5, 0.7), mid, false) # box between the seats
	else:
		var pts := [Vector3(-0.5, -0.22, -0.72), Vector3(-0.43, 0.2, -0.66), Vector3(-0.22, 0.42, -0.62), Vector3(0.22, 0.42, -0.62), Vector3(0.43, 0.2, -0.66), Vector3(0.5, -0.22, -0.72)]
		for i in 5: _bar(k, pts[i], pts[i + 1], 0.035, frame)
		for s in [-1, 1]: _bar(k, Vector3(s * 0.085, -0.21, -0.8), Vector3(s * 0.085, 0.02, -0.76), 0.008, frame) # sight glass
		_bar(k, Vector3(-0.085, 0.02, -0.76), Vector3(0.085, 0.02, -0.76), 0.008, frame)
	# switches on the sides
	for i in 5:
		k.box(Vector3(cx - wide + 0.09, -0.225, -0.5 + i * 0.13), Vector3(0.035, 0.02, 0.05), [Color("a8322a"), Color("8a9094"), Color("d9a520")][i % 3], false)
		k.box(Vector3(cx + wide - 0.09, -0.225, -0.5 + i * 0.13), Vector3(0.035, 0.02, 0.05), [Color("8a9094"), Color("4f8a4a"), Color("8a9094")][i % 3], false)
	_put(self, k)
	var tex := StandardMaterial3D.new()
	tex.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tex.albedo_texture = vp.get_texture()
	for x in ([0.0, 2.0 * cx] if big or heli else [0.0]):
		var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(0.84, 0.328) if big else (Vector2(0.62, 0.242) if heli else Vector2(0.77, 0.3)); m.material = tex
		q.mesh = m; q.position = Vector3(x, -0.435 if big else -0.4, -0.786); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q)
	if seat != 0: return
	var id: String = G.m().id
	var skin := Person.skin_of(id); var top_c: Color = D.FACTIONS[G.m().fac].camo.lightened(0.2)
	var s1 := Kit.new() # the stick turns about a point on the floor, and the right arm goes with it
	s1.cyl(Vector3(0, 0.3, 0), 0.018, 0.6, dark, Vector3.UP, 8)
	if big: s1.box(Vector3(0, 0.57, 0), Vector3(0.3, 0.035, 0.035), dark, false); s1.box(Vector3(-0.15, 0.61, 0), Vector3(0.035, 0.11, 0.035), dark, false); s1.box(Vector3(0.15, 0.61, 0), Vector3(0.035, 0.11, 0.035), dark, false)
	else: s1.box(Vector3(0, 0.6, 0), Vector3(0.04, 0.12, 0.045), dark, false); s1.box(Vector3(0, 0.665, -0.005), Vector3(0.02, 0.012, 0.02), Color("c23b2e"), false)
	_arm(s1, Vector3(0.15 if big else 0.012, 0.6, 0.02), Vector3(0.34, 0.3, 0.55), skin, top_c)
	stick.position = Vector3(0, -1.0, -0.56); add_child(stick); _put(stick, s1)
	var l1 := Kit.new()
	l1.box(Vector3(0, -0.1, 0), Vector3(0.02, 0.2, 0.03), Color("9aa0a4"), false); l1.box(Vector3(0, 0.01, 0), Vector3(0.09, 0.045, 0.05), dark, false)
	_arm(l1, Vector3(0, 0.02, 0.02), Vector3(-0.08, -0.26, 0.55), skin, top_c)
	lever.position = Vector3(-0.36, -0.42, -0.5); add_child(lever); _put(lever, l1)

func _put(to: Node3D, k: Kit) -> void:
	var m := MeshInstance3D.new(); m.mesh = k.mesh(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(m)

func _bar(k: Kit, a: Vector3, b: Vector3, t: float, c: Color) -> void:
	k.xf = Transform3D(Basis.looking_at(b - a, Vector3.BACK if absf((b - a).normalized().y) > 0.8 else Vector3.UP), (a + b) / 2)
	k.box(Vector3.ZERO, Vector3(t, t, a.distance_to(b) + t * 0.5), c, false); k.xf = Transform3D.IDENTITY

## One square arm: a skin block at the end and a sleeve behind it.
func _arm(k: Kit, hand: Vector3, elbow: Vector3, skin: Color, top_c: Color) -> void:
	var L := hand.distance_to(elbow)
	k.xf = Transform3D(Basis.looking_at(hand - elbow, Vector3.UP), hand)
	k.box(Vector3(0, 0, 0.06), Vector3(0.095, 0.095, 0.16), skin, false)
	k.box(Vector3(0, 0, 0.14 + (L - 0.1) / 2), Vector3(0.112, 0.112, L - 0.1), top_c, false); k.xf = Transform3D.IDENTITY

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	lead = lead.lerp(v.stick, minf(1, dt * 10))
	stick.rotation = Vector3(lead.y * 0.13, 0, -lead.x * 0.16)
	lever.position.z = -0.42 - v.throttle * 0.14
	gauges.queue_redraw()

class Gauges extends Control:
	var v: Vehicle
	const G1 := Color("7dff9a")
	func _t(p: Vector2, s: String, w: float, z: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_CENTER) -> void: draw_string(ThemeDB.fallback_font, p, s, al, w, z, c)
	func _dial(c: Vector2, r: float, f: float, big: String, name: String, red := -1.0) -> void:
		draw_circle(c, r, Color("0c0f11")); draw_arc(c, r, 0, TAU, 48, Color("6d757a"), 4)
		for i in 11:
			var a := deg_to_rad(135 + 27 * i); draw_line(c + Vector2.from_angle(a) * r * 0.82, c + Vector2.from_angle(a) * r * 0.95, Color.WHITE, 3)
		if red >= 0: draw_arc(c, r * 0.88, deg_to_rad(135), deg_to_rad(135 + 270 * clampf(red, 0, 1)), 24, Color("e0452f"), 7)
		var n := deg_to_rad(135 + 270 * clampf(f, 0, 1))
		draw_line(c, c + Vector2.from_angle(n) * r * 0.8, Color("ffb340"), 6); draw_circle(c, 8, Color("ffb340"))
		_t(c + Vector2(-r, r * 0.52), big, r * 2, 34); _t(c + Vector2(-r, r * 0.82), name, r * 2, 18, Color("a9b0b2"))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("15191b"))
		var jet := v.kind == "jet"
		var sp := (v.velocity if v.driven else v.tv).length()
		var alt := v.global_position.y - W.height(Vector2(v.global_position.x, v.global_position.z))
		var a := v.air
		var top: float = v.spec.top * 1.3
		_dial(Vector2(112, 108), 94, sp / top, "%d" % int(sp * (1.944 if jet else 2.237)), "KNOTS" if jet else "MPH", Flight.stall(Flight.spec(v.model), a.flap) / top if jet and not a.is_empty() else -1.0)
		_dial(Vector2(112, 298), 94, fmod(maxf(alt, 0.0) * 3.281, 1000.0) / 1000.0, "%d" % int(maxf(alt, 0) * 3.281), "FEET")
		# horizon
		var c := Vector2(400, 200); var r := 176.0
		var e := v.global_basis.get_euler()
		draw_circle(c, r, Color("3f8fd0"))
		var o := clampf(e.x * 260.0, -r * 0.93, r * 0.93) # level line, below the middle when the nose is up
		var half := acos(clampf(o / r, -1, 1))
		var pts := PackedVector2Array()
		for i in 33: pts.append(c + Vector2.from_angle(PI / 2 - half + 2 * half * i / 32.0).rotated(e.z) * r)
		draw_colored_polygon(pts, Color("8a5a2b")); draw_line(pts[0], pts[32], Color.WHITE, 4)
		for i in [-2, -1, 1, 2]:
			var y: float = o - i * 45.4
			if absf(y) < r * 0.8: draw_line(c + Vector2(-36, y).rotated(e.z), c + Vector2(36, y).rotated(e.z), Color(1, 1, 1, 0.8), 3)
		draw_line(c + Vector2(-90, 0), c + Vector2(-30, 0), Color("ffb340"), 8); draw_line(c + Vector2(30, 0), c + Vector2(90, 0), Color("ffb340"), 8); draw_circle(c, 6, Color("ffb340"))
		draw_arc(c, r, 0, TAU, 64, Color("6d757a"), 6)
		# compass, with an arrow to where the tower wants you
		var c2 := Vector2(712, 150); var r2 := 118.0
		var hd := atan2(-v.global_basis.z.x, v.global_basis.z.z)
		draw_circle(c2, r2, Color("0c0f11")); draw_arc(c2, r2, 0, TAU, 48, Color("6d757a"), 4)
		for i in 12:
			var q := Vector2.from_angle(i * TAU / 12 - hd - PI / 2)
			draw_line(c2 + q * r2 * 0.86, c2 + q * r2 * 0.97, Color.WHITE, 3)
			if i % 3 == 0: _t(c2 + q * r2 * 0.68 + Vector2(-20, 9), ["N", "E", "S", "W"][i / 3], 40, 28)
		draw_colored_polygon([c2 + Vector2(0, -34), c2 + Vector2(16, 22), c2 + Vector2(0, 12), c2 + Vector2(-16, 22)], Color("ffb340"))
		var m: Node = get_tree().root.find_child("Main", true, false) if not has_meta("m") else get_meta("m")
		if m and m.atc.goal != Vector3.INF:
			var g: Vector3 = m.atc.goal - v.global_position
			var q := Vector2.from_angle(atan2(g.x, -g.z) - hd - PI / 2)
			draw_line(c2 + q * 44, c2 + q * r2 * 0.95, G1, 7); draw_circle(c2 + q * r2 * 0.95, 10, G1)
		_t(Vector2(612, 312), "%03d" % posmod(int(rad_to_deg(hd)), 360), 200, 40, G1)
		# engine, fuel, gear and flaps
		var s: Dictionary = G.s.vehicles.get(v.vid, {"fuel": 0.0, "hp": 1.0})
		var bars := [["POWER", v.throttle, G1], ["FUEL", s.fuel, Color("ffb340") if s.fuel > 0.15 else Color("e0452f")], ["BODY", s.hp / maxf(1.0, v.spec.hp), Color("5a9bd0")]]
		for i in 3:
			var x := 862 + i * 54
			draw_rect(Rect2(x, 30, 32, 200), Color("0c0f11")); var h: float = 200 * clampf(bars[i][1], 0, 1)
			draw_rect(Rect2(x, 230 - h, 32, h), bars[i][2]); draw_rect(Rect2(x, 30, 32, 200), Color("6d757a"), false, 3); _t(Vector2(x - 12, 254), bars[i][0], 56, 15, Color("a9b0b2"))
		if jet and not a.is_empty():
			for i in 3: draw_circle(Vector2(870 + i * 54, 298), 15, Color("49d060") if a.gear else Color("30383b"))
			_t(Vector2(850, 338), "GEAR " + ("DOWN" if a.gear else "UP"), 170, 20); _t(Vector2(850, 370), "FLAPS " + ["UP", "HALF", "FULL"][a.flap], 170, 20)
		else:
			_t(Vector2(850, 310), "%+d" % int(v.velocity.y * 197), 170, 34); _t(Vector2(850, 340), "FEET PER MIN", 170, 17, Color("a9b0b2"))
