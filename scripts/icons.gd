class_name Icons
extends Node
## Takes small photographs of guns, supplies, furniture and vehicles, one at a time, for the quick bar, inventory and shops.

const SIZE := Vector2i(360, 240)
static var pics := {}      # key: texture
static var queue: Array = []
static var asked := {}
var vp: SubViewport
var cam: Camera3D
var spin: Node3D
var air: Environment
var now := ""
var wait := 0

## What to call the picture of something, so that a painted gun gets its own.
static func key(it: String) -> String:
	if not D.WEAPONS.has(it): return it
	var md: Dictionary = G.m().get("mods", {}).get(it, {})
	return "%s|%d|%s|%s" % [it, G.m().get("fac", 0), md.get("fin", ""), md.get("sil", false)]

static func get_pic(it: String) -> Texture2D:
	var k := key(it)
	if pics.has(k): return pics[k]
	if not asked.has(k): asked[k] = true; queue.append(k)
	return null

func _ready() -> void:
	vp = SubViewport.new(); vp.size = SIZE; vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c3ccd6"); e.ambient_light_energy = 1.3; we.environment = e; air = e; vp.add_child(we)
	for a in [Vector3(-42, 40, 0), Vector3(-20, 150, 0)]: var s := DirectionalLight3D.new(); s.rotation_degrees = a; s.light_energy = 1.6; vp.add_child(s)
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 0.01; cam.far = 200.0; vp.add_child(cam)
	spin = Node3D.new(); vp.add_child(spin)

func _process(_dt: float) -> void:
	if now == "":
		if queue.is_empty() or (not G.online or G.m().is_empty()) and not D.VEHICLES.has(queue[0]): return # vehicles can be shown on the title screen too
		var k: String = queue[0]
		if not _ready_for(k): queue.push_back(queue.pop_front()); return
		queue.pop_front(); now = k
		var box := _place(k)
		_frame(box, D.WEAPONS.has(k.get_slice("|", 0)), D.VEHICLES.has(k))
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE; wait = 3
		return
	wait -= 1
	if wait > 0: return
	var im := vp.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if im and not im.is_empty(): var u := im.get_used_rect(); pics[now] = ImageTexture.create_from_image(im.get_region(u) if u.size.x > 4 and u.size.y > 4 else im)
	now = ""
	for c in spin.get_children(): c.queue_free()

## Guns are shaped in the background first, so opening a shop does not freeze the game.
func _ready_for(k: String) -> bool:
	var p := k.split("|")
	if D.VEHICLES.has(k): Vehicle.prepare([k], G.m().get("fac", 0)); return Vehicle.is_ready(k, G.m().get("fac", 0))
	if p.size() < 4: return true
	var ok := true
	for part in ["body", "mag", "slide"]:
		if Gunsmith.real(p[0], part): continue
		var g := Gunsmith._key(p[0], int(p[1]), part, p[2], p[3] == "true")
		if not Gunsmith.cache.has(g) and not Gunsmith.ready_made.has(g): ok = false
	if not ok and not asked.has("job " + k): asked["job " + k] = true; Gunsmith.prepare([[p[0], p[2], p[3] == "true"]], int(p[1]))
	return ok

func _place(k: String) -> AABB:
	var p := k.split("|")
	var list := [] # [mesh, position]
	if p.size() == 4:
		for part in ["body", "mag", "slide"]:
			if part == "mag" and D.WEAPONS[p[0]].get("single", false): continue
			list.append([Gunsmith.get_mesh(p[0], int(p[1]), part, p[2], p[3] == "true"), Vector3.ZERO])
	elif D.VEHICLES.has(k):
		Vehicle.warm(k, G.m().get("fac", 0))
		var ms: Dictionary = Vehicle.meshes[Vehicle.key(k, G.m().get("fac", 0))]
		for nm in ms: if nm != "flame": list.append([ms[nm][0], ms[nm][1]])
	else: list.append([thing(k), Vector3.ZERO])
	var box := AABB(); var first := true
	for e in list:
		if e[0] == null or e[0].get_surface_count() == 0: continue
		var mi := MeshInstance3D.new(); mi.mesh = e[0]; mi.position = e[1]; spin.add_child(mi)
		var b: AABB = e[0].get_aabb(); b.position += e[1]
		box = b if first else box.merge(b); first = false
	return box

func _frame(b: AABB, gun: bool, car: bool) -> void:
	var from := Vector3(1, 0.12, 0.1) if gun else (Vector3(1, 0.5, -1.0) if car else Vector3(0.75, 0.6, 1.0))
	air.ambient_light_energy = 2.6 if gun else 1.3
	cam.look_at_from_position(b.get_center() + from.normalized() * (b.size.length() + 1.0), b.get_center())
	var w := 0.0; var h := 0.0
	for i in 8: var q := (b.get_endpoint(i) - b.get_center()) * cam.global_basis; w = maxf(w, absf(q.x)); h = maxf(h, absf(q.y))
	cam.size = maxf(h * 2.0, w * 2.0 * SIZE.y / SIZE.x) * 1.06

## Models of supplies and furniture.
static func thing(it: String) -> ArrayMesh:
	var k := Kit.new()
	match it:
		"Bandage":
			k.box(Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 0.5), Color("eceae4"), false); k.box(Vector3(0, 0.45, 0.26), Vector3(0.18, 0.56, 0.02), Color("c8302a"), false); k.box(Vector3(0, 0.45, 0.26), Vector3(0.56, 0.18, 0.02), Color("c8302a"), false); k.box(Vector3(0, 0.95, 0), Vector3(0.4, 0.1, 0.12), Color("b9b6ac"), false)
		"Grenade":
			for e in [[0.12, 0.26, 0.34], [0.34, 0.36, 0.4], [0.56, 0.4, 0.36], [0.78, 0.36, 0.22]]: k.cyl(Vector3(0, e[0], 0), e[1], 0.22, Color("4d5b35") if e[0] != 0.34 else Color("44512f"), Vector3.UP, 14, e[2])
			k.cyl(Vector3(0, 0.98, 0), 0.13, 0.2, Color("8a8f92"), Vector3.UP, 10); k.box(Vector3(0.16, 1.05, 0), Vector3(0.42, 0.06, 0.14), Color("a3a8aa"), false); k.box(Vector3(0.37, 0.75, 0), Vector3(0.06, 0.6, 0.14), Color("a3a8aa"), false); k.cyl(Vector3(-0.26, 1.02, 0), 0.13, 0.03, Color("d2b04a"), Vector3.BACK, 14)
		"Ammo box":
			k.box(Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.7), Color("4f5a38"), false); k.box(Vector3(0, 0.93, 0), Vector3(1.38, 0.14, 0.78), Color("434d2f"), false); k.box(Vector3(0, 0.45, 0.36), Vector3(1.0, 0.16, 0.02), Color("d9b23c"), false); k.box(Vector3(0, 1.1, 0), Vector3(0.5, 0.06, 0.08), Color("2d3222"), false)
			for s in [-1, 1]: k.box(Vector3(s * 0.23, 1.04, 0), Vector3(0.05, 0.14, 0.08), Color("2d3222"), false)
		"Sandwich":
			for e in [[0.09, 0.18, 1.1, "d9a862"], [0.21, 0.07, 1.2, "6fa544"], [0.29, 0.09, 1.12, "c94f3a"], [0.38, 0.08, 1.16, "f0cf62"], [0.52, 0.2, 1.1, "e0b26c"]]: k.box(Vector3(0, e[0], 0), Vector3(e[2], e[1], e[2] * 0.85), Color(e[3]), false)
		"Apple":
			for e in [[0.12, 0.3, 0.44], [0.34, 0.44, 0.48], [0.56, 0.48, 0.42], [0.76, 0.42, 0.24]]: k.cyl(Vector3(0, e[0], 0), e[1], 0.22, Color("c62f2b"), Vector3.UP, 14, e[2])
			k.cyl(Vector3(0, 0.97, 0), 0.04, 0.24, Color("5a3a22"), Vector3.UP, 6); k.box(Vector3(0.17, 1.02, 0), Vector3(0.28, 0.04, 0.16), Color("5f9a3c"), false)
		"Ready meal":
			k.taper(Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 0.34), Vector2(1.0, 0.08), Color("8a7a52"), false); k.box(Vector3(0, 0.5, 0.19), Vector3(0.7, 0.44, 0.02), Color("e6dfc8"), false); k.box(Vector3(0, 0.58, 0.205), Vector3(0.5, 0.08, 0.01), Color("5b5136"), false); k.box(Vector3(0, 0.42, 0.205), Vector3(0.36, 0.06, 0.01), Color("5b5136"), false)
		"Coffee":
			k.cyl(Vector3(0, 0.5, 0), 0.3, 1.0, Color("f0ede6"), Vector3.UP, 18, 0.4); k.cyl(Vector3(0, 0.5, 0), 0.345, 0.42, Color("8a5a34"), Vector3.UP, 18, 0.385); k.cyl(Vector3(0, 1.04, 0), 0.43, 0.1, Color("3a2a20"), Vector3.UP, 18)
		"Repair kit":
			k.box(Vector3(0, 0.34, 0), Vector3(1.4, 0.68, 0.7), Color("b3302a"), false); k.box(Vector3(0, 0.74, 0), Vector3(1.4, 0.14, 0.7), Color("8d231f"), false); k.box(Vector3(0, 1.06, 0), Vector3(0.7, 0.09, 0.1), Color("2c2f31"), false)
			for s in [-1, 1]: k.box(Vector3(s * 0.32, 0.94, 0), Vector3(0.08, 0.28, 0.1), Color("2c2f31"), false); k.box(Vector3(s * 0.4, 0.68, 0.36), Vector3(0.14, 0.18, 0.04), Color("c9cdd0"), false)
		"Rug": k.box(Vector3(0, 0.03, 0), Vector3(2.4, 0.02, 1.6), Color("8a3b3b"), false); k.box(Vector3(0, 0.035, 0), Vector3(2.0, 0.02, 1.2), Color("d8c08a"), false)
		"Guitar": k.box(Vector3(0, 0.35, 0), Vector3(0.4, 0.5, 0.12), Color("a8642f"), false); k.box(Vector3(0, 0.85, 0), Vector3(0.06, 0.6, 0.05), Color("4c3626"), false)
		_: k.put({"Television": "tv", "Bookshelf": "bookcase", "Plant": "plant", "Armchair": "armchair"}.get(it, "crate"), 0, 0)
	return k.mesh()
