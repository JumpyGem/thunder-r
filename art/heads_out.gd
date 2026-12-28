extends SceneTree
## Packs the heads from art/blender/heads.py: godot --headless --path . -s art/heads_out.gd -- <folder>
## heads.res has the surfaces near, mid and far. The vertices are the man's; CUSTOM0 and CUSTOM1 are the woman's places and normals.
var dir: String
func fl(n: String) -> PackedFloat32Array: return FileAccess.get_file_as_bytes(dir + "/" + n + ".bin").to_float32_array()
func v3(a: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array(); o.resize(a.size() / 3); for i in o.size(): o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o
func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]; var m := ArrayMesh.new(); var fmt := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for l in ["near", "mid", "far"]:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v3(fl(l + "_pos_man")); a[Mesh.ARRAY_NORMAL] = v3(fl(l + "_nrm_man")); a[Mesh.ARRAY_CUSTOM0] = fl(l + "_pos_woman"); a[Mesh.ARRAY_CUSTOM1] = fl(l + "_nrm_woman")
		var u := fl(l + "_uv"); var uu := PackedVector2Array(); for i in range(0, u.size(), 2): uu.append(Vector2(u[i], u[i + 1]))
		var c := fl(l + "_col"); var cc := PackedColorArray(); for i in range(0, c.size(), 4): cc.append(Color(c[i], c[i + 1], c[i + 2], c[i + 3]))
		a[Mesh.ARRAY_TEX_UV] = uu; a[Mesh.ARRAY_COLOR] = cc; a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(dir + "/" + l + "_idx.bin").to_int32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt); m.surface_set_name(m.get_surface_count() - 1, l)
	print("heads ", ResourceSaver.save(m, "res://assets/people/heads.res", ResourceSaver.FLAG_COMPRESS))
	for f in DirAccess.get_files_at(dir): # hairstyles, each a file with the surfaces near and far
		if not f.begins_with("hair_") or not f.ends_with("_pos.bin") or f.ends_with("_far_pos.bin"): continue
		var n := f.trim_prefix("hair_").trim_suffix("_pos.bin"); var hm := ArrayMesh.new()
		for l in ["", "_far"]:
			var b: String = "hair_" + n + l; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v3(fl(b + "_pos")); a[Mesh.ARRAY_NORMAL] = v3(fl(b + "_nrm")); var u := fl(b + "_uv"); var uu := PackedVector2Array(); for i in range(0, u.size(), 2): uu.append(Vector2(u[i], u[i + 1]))
			var c := fl(b + "_col"); var cc := PackedColorArray(); for i in range(0, c.size(), 4): cc.append(Color(c[i], c[i + 1], c[i + 2], c[i + 3]))
			a[Mesh.ARRAY_TEX_UV] = uu; a[Mesh.ARRAY_COLOR] = cc; a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(dir + "/" + b + "_idx.bin").to_int32_array(); hm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); hm.surface_set_name(hm.get_surface_count() - 1, "far" if l else "near")
		ResourceSaver.save(hm, "res://assets/people/hair_%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	var sm := Image.load_from_file(dir + "/strands.png"); sm.convert(Image.FORMAT_RGB8); sm.save_webp("res://assets/people/strands.webp", true, 0.92)
	var im := Image.load_from_file(dir + "/mask.png"); im.convert(Image.FORMAT_RGB8); im.save_webp("res://assets/people/face_mask.webp", true, 0.92); quit()
