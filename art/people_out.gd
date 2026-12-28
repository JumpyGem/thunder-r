extends SceneTree
## Splits the asset pack's soldiers into kit pieces and gives them arm and hand joints.
## godot --headless --path . -s art/people_out.gd -- <pack soldiers folder> man woman
## Writes assets/people/<man|woman>_<near|far>.res: one mesh whose surfaces are the pieces, named.
## Everything is turned to face -Z, like the rest of the game, so the right hand is on +X.
const J := {"man": {"us": Vector3(.2, 1.46, 0), "ue": Vector3(.31, 1.24, -.05), "uw": Vector3(.135, 1.405, -.28), "ls": Vector3(-.19, 1.46, -.02), "le": Vector3(-.22, 1.225, -.235), "lw": Vector3(.075, 1.43, -.55), "k": 1.0},
	"woman": {"us": Vector3(.165, 1.385, 0), "ue": Vector3(.265, 1.175, -.04), "uw": Vector3(.105, 1.335, -.25), "ls": Vector3(-.155, 1.385, -.02), "le": Vector3(-.19, 1.17, -.205), "lw": Vector3(.048, 1.355, -.505), "k": .945}}
var par: PackedInt32Array
func f(a: int) -> int:
	while par[a] != a: par[a] = par[par[a]]; a = par[a]
	return a

func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/people")
	for who in OS.get_cmdline_user_args().slice(1):
		for lv in [["game", "near"], ["low", "far"]]: _one(dir, who, lv[0], lv[1])
		for c in ["multi", "wood", "desert", "night"]: _pic(Image.load_from_file("%s/camo_textures/%s_game_%s.jpg" % [dir, who, c]), "%s_%s" % [who, c], 2048)
	quit()

func _pic(im: Image, n: String, size: int) -> void:
	if im.is_compressed(): im.decompress()
	im.clear_mipmaps(); im.resize(size, size, Image.INTERPOLATE_LANCZOS); im.save_webp("res://assets/people/%s.webp" % n, true, 0.9)

func _seg(p: Vector3, a: Vector3, b: Vector3) -> float: return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))

func _one(dir: String, who: String, lv: String, out: String) -> void:
	var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file("%s/%s_%s.glb" % [dir, who, lv], st)
	var s := d.generate_scene(st); var mi: MeshInstance3D
	for x in s.find_children("*", "MeshInstance3D", true, false):
		if x.skin or x.mesh.surface_get_array_len(0) > 5000: mi = x
	var a := mi.mesh.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var T: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]; var j: Dictionary = J[who]; var k: float = j.k
	var m := mi.mesh.surface_get_material(0) as BaseMaterial3D
	var names := []; for i in mi.skin.get_bind_count(): names.append(String(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else sk.get_bone_name(mi.skin.get_bind_bone(i)))
	if lv == "game":
		_pic(m.normal_texture.get_image(), who + "_n", 2048)
		_pic((m.orm_texture if m is ORMMaterial3D else m.roughness_texture).get_image(), who + "_orm", 1024)
		for b in sk.get_bone_count(): var o := sk.get_bone_global_rest(b).origin; print("BONE ", who, " ", sk.get_bone_name(b), " ", Vector3(-o.x, o.y, -o.z).snappedf(.001))
	elif lv == "low":
		_pic(m.normal_texture.get_image(), who + "_far_n", 512); _pic((m.orm_texture if m is ORMMaterial3D else m.roughness_texture).get_image(), who + "_far_orm", 512)
		for c in ["multi", "wood", "desert", "night"]: _pic(Image.load_from_file("%s/camo_textures/%s_low_%s.jpg" % [dir, who, c]), "%s_far_%s" % [who, c], 512)
	var col: Image = m.albedo_texture.get_image(); if col.is_compressed(): col.decompress()
	var n := V.size(); var key := {}; var same := PackedInt32Array(); same.resize(n); par = PackedInt32Array(); par.resize(n)
	for i in n:
		V[i] = Vector3(-V[i].x, V[i].y, -V[i].z); N[i] = Vector3(-N[i].x, N[i].y, -N[i].z); par[i] = i
		if T.size(): T[i * 4] *= -1; T[i * 4 + 2] *= -1
		var q := Vector3i(V[i] * 20000.0)
		if not key.has(q): key[q] = i
		same[i] = key[q]
	for i in n: par[f(i)] = f(same[i])
	for t in range(0, I.size(), 3): par[f(I[t])] = f(I[t + 1]); par[f(I[t + 1])] = f(I[t + 2])
	var tris := {}
	for t in range(0, I.size(), 3):
		var r := f(I[t]); if not tris.has(r): tris[r] = PackedInt32Array()
		tris[r].append_array(PackedInt32Array([I[t], I[t + 1], I[t + 2]]))
	var big := -1
	for r in tris: if big < 0 or tris[r].size() > tris[big].size(): big = r
	# new weights: 0 hips 1 chest 2 head, 3-5 left arm, 6-8 right arm, 9-11 left leg, 12-14 right leg
	var to := {"hips": 0, "spine": 1, "head": 2, "thighL": 9, "shinL": 10, "footL": 11, "thighR": 12, "shinR": 13, "footR": 14}
	var per := W.size() / n; var full := {} # vertex -> weights, for the clothes only
	for i in n:
		if f(i) != big or same[i] != i: continue
		var w := PackedFloat32Array(); w.resize(15)
		for e in per: w[to[names[B[i * per + e]]]] += W[i * per + e]
		var p := V[i]
		if p.y > 1.02 * k:
			var z := p.y / k
			var tor := pow(maxf(.3, Vector2(p.x / (.17 * k), (p.z + .005) / (.13 * k)).length() * lerpf(1.0, .8, smoothstep(1.42, 1.56, z))), -7.0)
			var l := [tor, pow(maxf(.3, _seg(p, j.ls, j.le) / .07), -7.0), pow(maxf(.3, _seg(p, j.le, j.lw) / .062), -7.0), pow(maxf(.3, _seg(p, j.us, j.ue) / .07), -7.0), pow(maxf(.3, _seg(p, j.ue, j.uw) / .062), -7.0)]
			var sum: float = l[0] + l[1] + l[2] + l[3] + l[4]; var spine := w[1]
			w[1] = spine * l[0] / sum; w[3] = spine * l[1] / sum; w[4] = spine * l[2] / sum; w[6] = spine * l[3] / sum; w[7] = spine * l[4] / sum
		full[i] = w
	var near := {}
	for t in range(0, tris[big].size(), 3):
		for e in 3:
			var x := same[tris[big][t + e]]; var y := same[tris[big][t + (e + 1) % 3]]
			if x == y: continue
			if not near.has(x): near[x] = {}
			if not near.has(y): near[y] = {}
			near[x][y] = 1; near[y][x] = 1
	for pass_ in (7 if lv == "game" else 3):
		var nx := {}
		for i in full:
			var w: PackedFloat32Array = full[i]
			if V[i].y < 1.05 * k or not near.has(i): nx[i] = w; continue
			var o := PackedFloat32Array(); o.resize(15); var c: float = 1.0 / near[i].size()
			for e in 15: o[e] = w[e] * .4
			for q in near[i]: var g: PackedFloat32Array = full[q]; for e in 15: o[e] += g[e] * .6 * c
			nx[i] = o
		full = nx
	var groups := {}; var rows := []
	for r in tris:
		var g := "wear" if r == big else ""; var lo := Vector3.INF; var hi := -Vector3.INF; var cc := Color(0, 0, 0); var hd := 0.0
		for i in tris[r]:
			lo = lo.min(V[i]); hi = hi.max(V[i]); cc += col.get_pixel(clampi(int(U[i].x * col.get_width()), 0, col.get_width() - 1), clampi(int(U[i].y * col.get_height()), 0, col.get_height() - 1))
			for e in per: if names[B[i * per + e]] == "head": hd += W[i * per + e]
		hd /= tris[r].size(); cc /= tris[r].size(); lo /= k; hi /= k
		var c := (lo + hi) / 2; var e := hi - lo; var bone := 1
		var red := cc.r / maxf(.01, cc.b)
		if g == "":
			if c.z < -.19 and c.y > 1.3 and c.y < 1.52 and c.distance_to(j.lw / k) < .11: g = "handl"; bone = 5
			elif c.z < -.17 and c.y > 1.3 and c.y < 1.52 and c.distance_to(j.uw / k) < .11: g = "handr"; bone = 8
			elif who == "woman" and red > 1.5 and cc.r < .32 and hi.y > 1.5 and tris[r].size() > 600: g = "hair" if c.y > 1.6 else "braid"; bone = 2 if c.y > 1.6 else 1
			elif red > 1.6 and cc.r > .4 and c.y > 1.6: g = "strip"; bone = 2
			elif c.y < .3: g = "boots"; bone = 14 if c.x > 0 else 11
			elif c.y < .645: g = "knees"; bone = (13 if c.x > 0 else 10) if c.y < .5 else (12 if c.x > 0 else 9)
			elif c.y < .95 and c.x > .05 and hi.y < 1.0: g = "holster"; bone = 12
			elif c.y < 1.08 and hi.y < 1.12: g = "belt"; bone = 0
			elif hi.z > .22: g = "pack"
			elif c.y > 1.52 and c.y < 1.63 and e.x > .18 and e.y > .12: g = "scarf"
			elif c.y > 1.35 and c.y < 1.5 and absf(c.x) > .215: g = "wear"; bone = 6 if c.x > 0 else 3
			elif c.y < 1.6 and hi.y < 1.75: g = "vest"
			elif e.y > .24: g = "mask"; bone = 2
			elif lo.z < -.215 and lo.y > 1.72: g = "nvg"; bone = 2
			elif absf(c.x - .02) > .04 and e.y > .1 and c.y < 1.735: g = "headset"; bone = 2
			elif c.z < -.08 and c.y < 1.735 and e.x > .08: g = "goggles"; bone = 2
			elif c.y < 1.735 and absf(c.x) > .03: g = "headset"; bone = 2
			else: g = "helmet"; bone = 2
		if tris[r].size() > 60 and lv == "game" and who == "man": rows.append([tris[r].size() / 3, g, c.snappedf(.01), e.snappedf(.01)])
		if not groups.has(g): groups[g] = []
		groups[g].append([r, bone])
	rows.sort_custom(func(x, y): return x[0] > y[0]); for r in rows: print(r)
	var mesh := ArrayMesh.new()
	for g in groups:
		var map := {}; var v := PackedVector3Array(); var nn := PackedVector3Array(); var tt := PackedFloat32Array(); var uu := PackedVector2Array(); var bb := PackedInt32Array(); var ww := PackedFloat32Array(); var ii := PackedInt32Array()
		for pr in groups[g]:
			for i in tris[pr[0]]:
				if not map.has(i):
					map[i] = v.size(); v.append(V[i]); nn.append(N[i]); uu.append(U[i])
					for e in 4: tt.append(T[i * 4 + e] if T.size() else 0.0)
					if pr[0] == big:
						var w: PackedFloat32Array = full[same[i]]; var o := range(15); o.sort_custom(func(x, y): return w[x] > w[y]); var sum := w[o[0]] + w[o[1]] + w[o[2]] + w[o[3]]
						for e in 4: bb.append(o[e]); ww.append(w[o[e]] / sum)
					else: for e in 4: bb.append(pr[1]); ww.append(1.0 if e == 0 else 0.0)
				ii.append(map[i])
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_TANGENT] = tt; ar[Mesh.ARRAY_TEX_UV] = uu; ar[Mesh.ARRAY_BONES] = bb; ar[Mesh.ARRAY_WEIGHTS] = ww; ar[Mesh.ARRAY_INDEX] = ii
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); mesh.surface_set_name(mesh.get_surface_count() - 1, g)
		print("PIECE ", who, " ", lv, " ", g, " ", ii.size() / 3)
	print("SAVED ", ResourceSaver.save(mesh, "res://assets/people/%s_%s.res" % [who, out], ResourceSaver.FLAG_COMPRESS)); s.free()
