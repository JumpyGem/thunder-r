class_name Outpost
extends RefCounted
## The checkpoint's guard post and concrete barriers, for the borders of the main world.

static var tmpl: PackedScene # not a node: a node kept here is never freed and can crash the game as it closes
static var solid: ConcavePolygonShape3D
static var block: Mesh
static var lock := Mutex.new()

## The post with its road side towards -x and its barrier up. Safe to call while loading on another thread.
static func post() -> Node3D:
	lock.lock()
	if tmpl == null: _make()
	var n: Node3D = tmpl.instantiate(); lock.unlock(); return n

static func _make() -> void:
	var top := Node3D.new(); var by := {}
	for part in ["hull", "glass", "sacks", "boom"]:
		var mi := MeshInstance3D.new(); mi.name = part; mi.mesh = load("res://assets/world/outpost_%s.res" % part); mi.visibility_range_end = 900.0 if part != "glass" else 300.0; top.add_child(mi); by[part] = mi
	var c := Checkpoint.new(); c.noise_t = Look.pic("tex/noise.webp"); c.dress_post(top); c.free()
	by.boom.transform = Transform3D(Basis(Vector3.BACK, -1.35), Vector3(-3.55, 0.894, -4.70)) # the arm stands up: the road is open
	var f := PackedVector3Array()
	for s in by.hull.mesh.get_surface_count():
		if by.hull.mesh.surface_get_material(s).resource_name in ["wall", "brick", "concrete", "inside", "tin", "door"]:
			var a: Array = by.hull.mesh.surface_get_arrays(s); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i in a[Mesh.ARRAY_INDEX]: f.append(V[i])
	solid = ConcavePolygonShape3D.new(); solid.backface_collision = true; solid.set_faces(f)
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = solid; b.add_child(cs); top.add_child(b)
	var box := func(at: Vector3, size: Vector3): var q := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size; q.shape = sh; q.position = at; b.add_child(q)
	box.call(Vector3(0.4, -0.4, -0.6), Vector3(7.0, 0.78, 6.4)) # what it stands on, where the ground falls away
	for e in [[Vector3(-0.02, 2.36, -2.62), 0.7, 4.0], [Vector3(-0.6, 2.22, -0.2), 1.1, 6.0]]:
		var l := OmniLight3D.new(); l.position = e[0]; l.light_color = Color(1.0, 0.70, 0.40); l.light_energy = e[1]; l.omni_range = e[2]; l.distance_fade_enabled = true; l.distance_fade_begin = 50.0; l.distance_fade_length = 20.0; top.add_child(l)
	for n in top.find_children("*", "", true, false): n.owner = top
	tmpl = PackedScene.new(); tmpl.pack(top); top.free()

## A real concrete road barrier, 1.6 m long, along x.
static func barrier() -> Node3D:
	lock.lock()
	if block == null: var g: Node = load("res://assets/scene/props/concrete_road_barrier/concrete_road_barrier.gltf").instantiate(); block = (g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; g.free()
	lock.unlock()
	var b := StaticBody3D.new(); var mi := MeshInstance3D.new(); mi.mesh = block; mi.visibility_range_end = 350.0; b.add_child(mi)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.6, 0.82, 0.5); cs.shape = sh; cs.position.y = 0.41; b.add_child(cs); return b
