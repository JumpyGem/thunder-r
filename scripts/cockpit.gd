class_name Cockpit
extends Node3D
## What the pilot sees from the seat: the panel with working screens and dials, consoles, stick, power lever and their own arms. The eye is at the origin.
## The models come from art/blender/jets.py ("pit_jet" and so on), and so do these tables: which picture, middle (x, y), size or radius.

const SCREENS := {
	"jet": [[0, -0.205, -0.475, 0.165], [1, 0, -0.475, 0.165], [2, 0.205, -0.475, 0.165]], "attack": [[0, -0.235, -0.475, 0.185], [1, 0, -0.475, 0.185], [2, 0.235, -0.475, 0.185]],
	"cabin": [[1, -0.605, -0.550, 0.165], [2, -0.400, -0.550, 0.165], [0, -0.103, -0.550, 0.165], [2, 0.103, -0.550, 0.165], [1, 0.400, -0.550, 0.165], [2, 0.605, -0.550, 0.165]],
	"cargo": [[1, -0.67, -0.500, 0.185], [2, -0.44, -0.500, 0.185], [0, -0.115, -0.500, 0.185], [2, 0.115, -0.500, 0.185], [1, 0.44, -0.500, 0.185], [2, 0.67, -0.500, 0.185]]}
const STICK := {"jet": Vector3(0, -1.10, -0.46), "attack": Vector3(0, -1.10, -0.46), "cabin": Vector3(0, -1.20, -0.42), "cargo": Vector3(0, -1.20, -0.50)}
const GRIP := {"jet": Vector3(0, -0.50, -0.47), "attack": Vector3(0, -0.50, -0.47), "cabin": Vector3(0, -0.56, -0.44), "cargo": Vector3(0.145, -0.505, -0.47)}
const LEVER := {"jet": Vector3(-0.325, -0.60, -0.40), "attack": Vector3(-0.325, -0.60, -0.40), "cabin": Vector3(-0.27, -1.10, 0.12), "cargo": Vector3(0, -0.85, -0.46)}
const HAND := {"jet": Vector3(-0.305, -0.50, -0.40), "attack": Vector3(-0.305, -0.50, -0.40), "cabin": Vector3(-0.27, -0.70, -0.32), "cargo": Vector3(0, -0.57, -0.46)}
const PLATES := {"jet": [[-0.325, -0.60, -0.10, 0.135, 5, 0], [0.325, -0.60, -0.56, 0.135, 10, 5]], "attack": [[-0.325, -0.60, -0.10, 0.135, 5, 0], [0.325, -0.60, -0.56, 0.135, 10, 5]], "cabin": [[0, -0.74, -0.60, 0.25, 7, 3]], "cargo": [[0, -0.74, -0.30, 0.25, 5, 6]]} # x, y, front, width, how many, first title

var v: Vehicle
var kind := "jet"
var stick := Node3D.new()
var lever := Node3D.new()
var gauges: Gauges
var lead := Vector2.ZERO
var arms := []

static func kind_of(m: String) -> String: return "attack" if m == "Attack helicopter" else ("cabin" if Helismith.S.has(m) else ("cargo" if D.VEHICLES[m].has("cargo") else "jet"))
static func dials(k: String) -> Array:
	if k == "jet": return range(6).map(func(i): return [i, -0.2625 + i * 0.105, -0.625, 0.040])
	if k == "attack": return range(6).map(func(i): return [i, -0.275 + i * 0.11, -0.635, 0.043])
	var big := k == "cargo"; var out := []
	for s in [-1, 1]: for i in 3: out.append([i, s * (0.555 if big else 0.5) + (i - 1) * (0.115 if big else 0.105), -0.660 if big else -0.695, 0.042 if big else 0.038])
	for i in 3: out.append([i + 3, (i - 1) * 0.1, -0.655 if big else -0.690, 0.036 if big else 0.034])
	return out

func setup(veh: Vehicle, seat: int) -> void:
	v = veh; kind = kind_of(veh.model); position = veh.eye(seat)
	var side := kind in ["cabin", "cargo"]; var cx := -position.x if side else 0.0; var pz := -0.66 if side else -0.72
	var p := Realair.pieces("pit_" + kind); var mt := Realair.paint("pit", Color("3a4043"), Color("2a2e30"), true)
	_put(self, p.panel[0], mt).position.x = cx
	if p.has("glass"): var g := StandardMaterial3D.new(); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.albedo_color = Color(0.55, 0.85, 0.65, 0.07); g.roughness = 0.05; g.cull_mode = BaseMaterial3D.CULL_DISABLED; _put(self, p.glass[0], g)
	# the screens and dials are all one picture, cut up
	var vp := SubViewport.new(); vp.size = Vector2i(1536, 768); vp.disable_3d = true; vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	gauges = Gauges.new(); gauges.v = veh; gauges.size = Vector2(1536, 768); vp.add_child(gauges); add_child(vp)
	for s in SCREENS[kind]: _cut(vp, Rect2(s[0] / 3.0, 0, 1 / 3.0, 2 / 3.0), Vector3(cx + s[1], s[2], pz - 0.002), s[3])
	for d in dials(kind): _cut(vp, Rect2(d[0] / 6.0, 2 / 3.0, 1 / 6.0, 1 / 3.0), Vector3(cx + d[1], d[2], pz - 0.003), d[3] * 2)
	for q in PLATES[kind]: # the writing beside the switches
		var lp := SubViewport.new(); var w := 256 if q[3] < 0.2 else 512; var row := int(w * 0.095 / q[3]); lp.size = Vector2i(w, row * q[4]); lp.disable_3d = true; lp.transparent_bg = true; lp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var l := Labels.new(); l.size = Vector2(lp.size); l.row = row; l.first = q[5]; lp.add_child(l); add_child(lp)
		var pm := PlaneMesh.new(); pm.size = Vector2(q[3], 0.095 * q[4]); _put(self, pm, _picture(lp, 0.62)).position = Vector3(cx + q[0], q[1] + 0.0098, q[2] + 0.095 * q[4] / 2)
	stick.position = STICK[kind]; add_child(stick); _put(stick, p.stick[0], mt)
	lever.position = LEVER[kind] + Vector3(cx if kind == "cargo" else 0.0, 0, 0); add_child(lever); _put(lever, p.lever[0], mt)
	if seat != 0: return
	var co: Color = D.FACTIONS[G.m().fac].camo
	arms = [Arm.new(), Arm.new()]
	for i in 2: add_child(arms[i]); arms[i].setup(1 if i == 0 else -1, co)

func _put(to: Node3D, mesh: Mesh, mt: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(m); return m
func _picture(vp: SubViewport, bright: float) -> StandardMaterial3D:
	var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.albedo_texture = vp.get_texture(); t.albedo_color = Color(bright, bright, bright); t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; return t
func _cut(vp: SubViewport, r: Rect2, at: Vector3, s: float) -> void:
	var q := QuadMesh.new(); q.size = Vector2(s, s); var t := _picture(vp, 0.9); t.uv1_scale = Vector3(r.size.x, r.size.y, 1); t.uv1_offset = Vector3(r.position.x, r.position.y, 0); _put(self, q, t).position = at

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	lead = lead.lerp(v.stick, minf(1, dt * 10))
	stick.rotation = Vector3(lead.y * 0.13, 0, -lead.x * 0.16)
	match kind:
		"cabin": lever.rotation.x = v.throttle * 0.22 # pulled up for more lift
		"cargo": lever.rotation.x = 0.25 - v.throttle * 0.6
		_: lever.position.z = LEVER[kind].z + 0.08 - v.throttle * 0.20
	gauges.queue_redraw()
	if arms.is_empty(): return
	var g: Vector3 = stick.transform * (GRIP[kind] - STICK[kind]); var h: Vector3 = lever.transform * (HAND[kind] - LEVER[kind]) # where the hands are now
	match kind:
		"cargo": arms[1].reach(stick.transform * (GRIP[kind] * Vector3(-1, 1, 1) - STICK[kind]), stick.basis * Vector3(0.15, 1, -0.15)); arms[0].reach(h, Vector3.LEFT)
		"cabin": arms[0].reach(g, stick.basis.y); arms[1].reach(h, (h - lever.position).normalized())
		_: arms[0].reach(g, stick.basis.y); arms[1].reach(h, lever.basis.y)

## One of the pilot's own arms: a gloved hand closed round something, and a sleeve that follows it from the shoulder.
class Arm extends Node3D:
	const FORE := 0.27; const UPPER := 0.30
	static var cloth := {}
	var sg := 1; var hand := MeshInstance3D.new(); var fore := MeshInstance3D.new(); var upper := MeshInstance3D.new()
	func setup(side: int, col: Color) -> void:
		sg = side; hand.mesh = Hands.shape("%s_near_fist" % ("r" if sg > 0 else "l")); hand.material_override = Hands.material(true, Color("3b382f"))
		if not cloth.has(col): var m := ShaderMaterial.new(); m.shader = load("res://shaders/flightsuit.gdshader"); m.set_shader_parameter("camo", col); m.set_shader_parameter("noise", load("res://assets/world/tex/noise.webp")); cloth[col] = m
		fore.mesh = _sleeve(FORE, 0.040, 0.054, true); upper.mesh = _sleeve(UPPER, 0.056, 0.070, false)
		for q in [hand, fore, upper]: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q)
		for q in [fore, upper]: q.material_override = cloth[col]
	## Cloth from y = 0 (the end nearer the hand) to len, rounded at the elbow, gathered in folds where the arm bends.
	func _sleeve(long: float, r0: float, r1: float, cuff: bool) -> ArrayMesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nu := 40; var nv := 44
		for j in nv + 1:
			var t := float(j) / nv; var y := t * long
			for i in nu + 1:
				var a := TAU * i / nu; var bend := smoothstep(0.35, 1.0, t) if cuff else 1.0 - smoothstep(0.0, 0.6, t)
				var r := lerpf(r0, r1, pow(t, 0.8)) + bend * (0.0040 * sin(y * 150.0 + sin(a * 2.0 + 1.0) * 1.7) + 0.0025 * sin(y * 260.0 + a * 3.0)) + 0.0020 * sin(a * 3.0 + y * 34.0) + 0.0012 * sin(a * 5.0 - y * 61.0)
				if cuff and y < 0.024: r = r0 + 0.0045 - 0.004 * float(j == 0) # the band round the wrist
				elif cuff: r += 0.004 * (1.0 - smoothstep(0.024, 0.09, y)) * (1.0 + sin(a * 9.0) * 0.5)
				var cap := smoothstep(0.86, 1.0, t) if cuff else 1.0 - smoothstep(0.0, 0.14, t); r *= sqrt(maxf(0.02, 1.0 - cap * cap * 0.98))
				st.set_smooth_group(0); st.set_uv(Vector2(float(i) / nu, y * 3.0)); st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r))
		for j in nv: for i in nu: var k := j * (nu + 1) + i; for q in [k, k + nu + 1, k + 1, k + 1, k + nu + 1, k + nu + 2]: st.add_index(q)
		st.generate_normals(); return st.commit()
	## p: the middle of what is held. thumb: which way along it the thumb points.
	func reach(p: Vector3, thumb: Vector3) -> void:
		var sh := Vector3(0.20 * sg, -0.30, 0.10); var z := Hands.SIZE.man; var mid: Vector3 = Hands.MIDDLE.fist * z * Vector3(sg, 1, 1); var x := thumb.normalized() * sg; var el := Vector3(0.27 * sg, -0.62, 0.0); var b := Basis(); var w := p
		for n in 3: # the wrist and the elbow each depend on the other
			var y := el - w; y = (y - x * y.dot(x)).normalized(); b = Basis(x, y, x.cross(y)); w = p - b * mid
			var d := sh - w; var l := minf(d.length(), FORE + UPPER - 0.005); var u := d.normalized(); var c := (FORE * FORE - UPPER * UPPER + l * l) / (2.0 * l); var pole := Vector3(0.45 * sg, -1.0, 0.1); pole = (pole - u * pole.dot(u)).normalized()
			el = w + u * c + pole * sqrt(maxf(0.0, FORE * FORE - c * c))
		hand.transform = Transform3D(b.scaled_local(Vector3.ONE * z), w); _lay(fore, w, el); _lay(upper, el, sh)
	func _lay(m: MeshInstance3D, a: Vector3, c: Vector3) -> void:
		var y := (c - a).normalized(); var x := y.cross(Vector3.BACK).normalized(); m.transform = Transform3D(Basis(x, y, x.cross(y)), a)

class Labels extends Control:
	const T := [["COMM", "GUARD", "TONE", "MODE", "SQL"], ["FUEL", "XFER", "DUMP", "FEED", "QTY"], ["ENGINE", "START", "IGN", "BLEED", "ANTI ICE"], ["LIGHTS", "NAV", "BEACON", "PANEL", "LAND"], ["OXYGEN", "SUPPLY", "100%", "TEST", "FLOW"], ["RADIO 1", "VOL", "FREQ", "MAIN", "BOTH"], ["RADIO 2", "VOL", "FREQ", "MAIN", "BOTH"], ["AIR", "COLD", "HOT", "FAN", "DEFOG"], ["POWER", "BATT", "GEN 1", "GEN 2", "APU"], ["NAV", "INS", "ALIGN", "BEACON", "TACAN"], ["DEFENCE", "FLARE", "CHAFF", "WARN", "AUTO"], ["TRIM", "PITCH", "ROLL", "YAW", "RESET"], ["HYDRAULICS", "SYS A", "SYS B", "PUMP", "TEST"], ["RADAR", "STBY", "AIR", "GND", "TILT"], ["LAMPS", "TEST", "DIM", "BRIGHT", "RESET"]]
	var row := 180; var first := 0
	func _draw() -> void:
		var f := ThemeDB.fallback_font; var n := int(size.y / row); var w := size.x; var k := w / 256.0 * (1.0 if w < 400 else 0.62)
		for i in n:
			var t: Array = T[(first + i) % T.size()]; var y := float(i * row)
			draw_string(f, Vector2(0, y + row * 0.21), t[0], HORIZONTAL_ALIGNMENT_CENTER, w, int(22 * k)); draw_line(Vector2(w * 0.08, y + row * 0.25), Vector2(w * 0.92, y + row * 0.25), Color(1, 1, 1, 0.6), 2)
			for j in 4: draw_string(f, Vector2(w * (0.5 + (j - 1.5) * 0.225) - w * 0.11, y + row * 0.42), t[1 + j], HORIZONTAL_ALIGNMENT_CENTER, w * 0.22, int(13 * k))

class Gauges extends Control:
	var v: Vehicle
	const G1 := Color("7dff9a"); const DIM := Color("8f999d"); const AMB := Color("ffb340"); const RED := Color("ff4a35"); const CY := Color("6fd6ff")
	func _t(p: Vector2, s: String, w: float, z: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_CENTER) -> void: draw_string(ThemeDB.fallback_font, p, s, al, w, z, c)
	func _dial(i: int, f: float, num: String, name: String, marks: Array, red := -1.0) -> void:
		var c := Vector2(128 + i * 256, 640); var r := 126.0
		draw_circle(c, r, Color("0b0d0e")); draw_circle(c, r * 0.97, Color("121517"))
		for j in 41:
			var a := deg_to_rad(135 + 6.75 * j); var long := j % 5 == 0; draw_line(c + Vector2.from_angle(a) * r * (0.80 if long else 0.87), c + Vector2.from_angle(a) * r * 0.94, Color.WHITE if long else DIM, 4 if long else 2)
		for j in marks.size(): var a := deg_to_rad(135 + 270.0 * j / (marks.size() - 1)); _t(c + Vector2.from_angle(a) * r * 0.62 + Vector2(-30, 9), marks[j], 60, 25)
		if red >= 0: draw_arc(c, r * 0.965, deg_to_rad(135), deg_to_rad(135 + 270 * clampf(red, 0, 1)), 32, RED, 7)
		_t(c + Vector2(-r, -r * 0.20), name, r * 2, 19, DIM); draw_rect(Rect2(c + Vector2(-44, 46), Vector2(88, 36)), Color.BLACK); _t(c + Vector2(-44, 74), num, 88, 29)
		var n := Vector2.from_angle(deg_to_rad(135 + 270 * clampf(f, 0, 1))); var s := n.orthogonal()
		draw_colored_polygon([c + s * 6 - n * 22, c - s * 6 - n * 22, c - s * 3 + n * r * 0.80, c + n * r * 0.86, c + s * 3 + n * r * 0.80], Color("f4f4ee")); draw_circle(c, 13, Color("2b3134")); draw_circle(c, 6, Color("596166"))
	## A strip of numbers sliding past a box.
	func _tape(x: float, val: float, step: float, right: bool, name: String) -> void:
		draw_rect(Rect2(x, 60, 92, 372), Color(0, 0, 0, 0.55)); var px := 44.0
		for j in range(-5, 6):
			var n := (floorf(val / step) + j) * step; var y := 246 - (n - val) / step * px
			if y < 74 or y > 426: continue
			draw_line(Vector2(x if right else x + 92, y), Vector2(x + 14 if right else x + 78, y), Color.WHITE, 3)
			if n >= 0 and absf(y - 246) > 30: _t(Vector2(x + (18 if right else 0), y + 8), "%d" % int(n), 74, 22, Color("dfe5e7"))
		draw_rect(Rect2(x - 2, 222, 96, 48), Color.BLACK); draw_rect(Rect2(x - 2, 222, 96, 48), G1, false, 3); _t(Vector2(x, 256), "%d" % int(val), 92, 30, G1); _t(Vector2(x, 50), name, 92, 20, CY)
	func _draw() -> void:
		var jet := v.kind == "jet"; var a := v.air
		var sp := (v.velocity if v.driven else v.tv).length(); var kn := sp * (1.944 if jet else 2.237); var unit := "KNOTS" if jet else "MPH"
		var alt := maxf(0.0, v.global_position.y - W.height(Vector2(v.global_position.x, v.global_position.z))) * 3.281; var fpm := v.velocity.y * 197.0
		var top: float = v.spec.top * 1.3; var e := v.global_basis.get_euler(); var hd := atan2(-v.global_basis.z.x, v.global_basis.z.z); var deg := posmod(int(rad_to_deg(hd)), 360)
		var s: Dictionary = G.s.vehicles.get(v.vid, {"fuel": 0.0, "hp": 1.0}); var hp: float = s.hp / maxf(1.0, v.spec.hp)
		for i in 3: draw_rect(Rect2(i * 512, 0, 512, 512), Color("060a0c"))
		# 0: how the machine is doing
		_t(Vector2(0, 40), "SYSTEMS", 512, 26, CY); draw_line(Vector2(30, 54), Vector2(482, 54), Color("29454f"), 3)
		for i in 2:
			var q := Vector2(140 + i * 232, 164); var pw := clampf(v.throttle, 0, 1); draw_arc(q, 82, deg_to_rad(135), deg_to_rad(405), 48, Color("29363b"), 14); if pw > 0.01: draw_arc(q, 82, deg_to_rad(135), deg_to_rad(135 + 270 * pw), 48, AMB if pw > 0.95 else G1, 14)
			_t(q + Vector2(-80, 16), "%d" % int(pw * 100), 160, 46); _t(q + Vector2(-80, 74), "ENGINE %d %%" % (i + 1), 160, 19, DIM)
		for i in 2:
			var y := 282 + i * 62; var f: float = [s.fuel, hp][i]; var c: Color = RED if f < 0.15 else (AMB if f < 0.35 else [G1, CY][i])
			_t(Vector2(30, y + 24), ["FUEL", "BODY"][i], 90, 23, DIM, HORIZONTAL_ALIGNMENT_LEFT); draw_rect(Rect2(122, y, 270, 30), Color("151d20")); draw_rect(Rect2(122, y, 270 * clampf(f, 0, 1), 30), c); draw_rect(Rect2(122, y, 270, 30), DIM, false, 2); _t(Vector2(400, y + 25), "%d%%" % int(f * 100), 86, 25, c)
			for j in [1, 2, 3]: draw_line(Vector2(122 + j * 67.5, y), Vector2(122 + j * 67.5, y + 30), Color("060a0c"), 3)
		if jet and not a.is_empty():
			for i in 3: var q := Vector2(80 + i * 46, 436 + (0 if i == 1 else 18)); draw_circle(q, 16, G1 if a.gear else Color("20292d")); draw_arc(q, 16, 0, TAU, 24, DIM, 2)
			_t(Vector2(40, 498), "GEAR " + ("DOWN" if a.gear else "UP"), 172, 21); _t(Vector2(290, 498), "FLAPS " + ["UP", "HALF", "FULL"][a.flap], 180, 21)
			for i in 3: draw_rect(Rect2(316 + i * 44, 424, 36, 26), CY if i <= a.flap else Color("20292d"))
		else: _t(Vector2(30, 440), "CLIMB", 120, 22, DIM); _t(Vector2(150, 446), "%+d" % (int(fpm / 10) * 10), 200, 40, G1); _t(Vector2(350, 440), "FT/MIN", 120, 22, DIM)
		# 1: which way is up
		var o := Vector2(768, 246); var ppr := 420.0 # pixels for each radian of pitch
		var h: float = e.x * ppr; var sky := Color("2f7fc4"); draw_rect(Rect2(512, 0, 512, 512), sky)
		var up := Vector2(0, -1).rotated(e.z); var lvl := up.orthogonal(); var mid := o - up * h
		var ground := Geometry2D.intersect_polygons(PackedVector2Array([Vector2(512, 0), Vector2(1024, 0), Vector2(1024, 512), Vector2(512, 512)]), PackedVector2Array([mid - lvl * 2500, mid + lvl * 2500, mid + lvl * 2500 - up * 5000, mid - lvl * 2500 - up * 5000]))
		for g in ground: draw_colored_polygon(g, Color("7a4f26"))
		for i in range(-8, 9):
			var q := mid + up * deg_to_rad(i * 10) * ppr; if q.distance_to(o) > 165: continue
			var w := 150.0 if i == 0 else 62.0; draw_line(q - lvl * w, q + lvl * w, Color.WHITE, 4 if i == 0 else 3)
			if i != 0: draw_set_transform(q, e.z); _t(Vector2(66, 7), str(absi(i * 10)), 36, 18); draw_set_transform(Vector2.ZERO)
		draw_arc(o, 184, deg_to_rad(210), deg_to_rad(330), 40, Color.WHITE, 3)
		for i in [-60, -30, -20, -10, 0, 10, 20, 30, 60]: var d := Vector2.from_angle(deg_to_rad(i - 90)); draw_line(o + d * 184, o + d * (202 if i % 30 == 0 else 195), Color.WHITE, 3)
		var b := Vector2.from_angle(e.z - PI / 2); draw_colored_polygon([o + b * 182, o + b * 162 + b.orthogonal() * 11, o + b * 162 - b.orthogonal() * 11], AMB)
		for i in [-1, 1]: draw_polyline([o + Vector2(i * 118, 0), o + Vector2(i * 46, 0), o + Vector2(i * 46, 18)], Color.BLACK, 13); draw_polyline([o + Vector2(i * 116, 0), o + Vector2(i * 46, 0), o + Vector2(i * 46, 16)], AMB, 7)
		draw_rect(Rect2(o - Vector2(5, 5), Vector2(10, 10)), AMB)
		_tape(516, kn, 20.0, false, unit); _tape(928, alt, 100.0, true, "FEET")
		draw_rect(Rect2(512, 440, 512, 72), Color(0, 0, 0, 0.72))
		for j in range(-4, 5):
			var n := (int(deg / 10.0) + j) * 10; var x := 768 + (n - fposmod(rad_to_deg(hd), 360.0)) * 5.6; if absf(x - 768) > 236: continue
			draw_line(Vector2(x, 440), Vector2(x, 452), Color.WHITE, 3); if absf(x - 768) > 44: _t(Vector2(x - 30, 476), {0: "N", 90: "E", 180: "S", 270: "W"}.get(posmod(n, 360), "%02d" % (posmod(n, 360) / 10)), 60, 22)
		draw_rect(Rect2(732, 454, 72, 42), Color.BLACK); draw_rect(Rect2(732, 454, 72, 42), G1, false, 3); _t(Vector2(732, 485), "%03d" % deg, 72, 27, G1)
		# 2: which way to go, with an arrow to where the tower wants you
		var c2 := Vector2(1280, 272); var r2 := 196.0
		_t(Vector2(1040, 40), "NAVIGATION", 300, 24, CY, HORIZONTAL_ALIGNMENT_LEFT); draw_arc(c2, r2, 0, TAU, 72, Color("3c5058"), 3); draw_arc(c2, r2 * 0.5, 0, TAU, 48, Color("22343b"), 2)
		for i in 36:
			var q := Vector2.from_angle(i * TAU / 36 - hd - PI / 2); var big := i % 3 == 0; draw_line(c2 + q * r2 * (0.90 if big else 0.95), c2 + q * r2, Color.WHITE, 4 if big else 2)
			if big: _t(c2 + q * r2 * 0.80 + Vector2(-26, 9), {0: "N", 9: "E", 18: "S", 27: "W"}.get(i, str(i)), 52, 30 if i % 9 == 0 else 21, G1 if i % 9 == 0 else Color.WHITE)
		draw_colored_polygon([c2 + Vector2(0, -30), c2 + Vector2(6, -6), c2 + Vector2(30, 8), c2 + Vector2(6, 6), c2 + Vector2(10, 26), c2 + Vector2(-10, 26), c2 + Vector2(-6, 6), c2 + Vector2(-30, 8), c2 + Vector2(-6, -6)], AMB); draw_line(c2 + Vector2(0, -r2 - 12), c2 + Vector2(0, -r2 * 0.88), AMB, 6)
		var m: Node = get_tree().root.find_child("Main", true, false) if not has_meta("m") else get_meta("m")
		if m and m.atc.goal != Vector3.INF:
			var g: Vector3 = m.atc.goal - v.global_position; var q := Vector2.from_angle(atan2(g.x, -g.z) - hd - PI / 2); var tip := c2 + q * r2 * 0.70; var sd := q.orthogonal()
			draw_line(c2 + q * 40, tip, Color("ff6be0"), 7); draw_colored_polygon([tip + q * 22, tip + sd * 14, tip - sd * 14], Color("ff6be0")); _t(Vector2(1370, 498), "%.1f KM" % (Vector2(g.x, g.z).length() / 1000.0), 150, 24, Color("ff6be0"))
		_t(Vector2(1400, 40), "%03d" % deg, 116, 30, G1); _t(Vector2(1034, 498), "%d %s" % [int(kn), unit], 170, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		# the round ones underneath still work when the screens do not
		var full := top * (1.944 if jet else 2.237); var hour: float = G.s.get("hour", 0.0)
		_dial(0, kn / full, str(int(kn)), unit, range(6).map(func(i): return str(int(full * i / 50.0) * 10)), Flight.stall(Flight.spec(v.model), a.flap) / top if jet and not a.is_empty() else -1.0)
		_dial(1, fmod(alt, 1000.0) / 1000.0, str(int(alt)), "FEET", ["0", "2", "4", "6", "8", "10"]); _dial(2, 0.5 + fpm / 12000.0, "%+d" % int(fpm / 100.0), "CLIMB", ["-6", "-3", "0", "3", "6"])
		_dial(3, v.throttle, str(int(v.throttle * 100)), "POWER", ["0", "20", "40", "60", "80", "100"]); _dial(4, s.fuel, str(int(s.fuel * 100)), "FUEL", ["E", "", "½", "", "F"], 0.12)
		var ck := Vector2(1408, 640); draw_circle(ck, 126, Color("0b0d0e")); draw_circle(ck, 122, Color("121517"))
		for i in 12: var q := Vector2.from_angle(i * TAU / 12 - PI / 2); draw_line(ck + q * 104, ck + q * 118, Color.WHITE, 4); _t(ck + q * 84 + Vector2(-25, 9), str(12 if i == 0 else i), 50, 24)
		draw_line(ck, ck + Vector2.from_angle(fmod(hour, 12.0) * TAU / 12 - PI / 2) * 58, Color("f4f4ee"), 9); draw_line(ck, ck + Vector2.from_angle(fmod(hour, 1.0) * TAU - PI / 2) * 94, Color("f4f4ee"), 6); draw_circle(ck, 9, Color("596166"))
