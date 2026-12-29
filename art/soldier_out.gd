extends SceneTree
## Packs the soldier made by art/blender/kit.py for the game. godot --headless --path . -s art/soldier_out.gd -- <folder of .bin files> <man2|woman2>
## Writes assets/people/man2_near.res and man2_far.res: one mesh each, whose surfaces are the pieces, named.
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]; var who: String = OS.get_cmdline_user_args()[1]; var ix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/index.json"))
	for far in [false, true]:
		var m := ArrayMesh.new()
		for g in ix.groups:
			if String(g).ends_with("_far") != far: continue
			var rd := func(k: String) -> PackedByteArray: return FileAccess.get_file_as_bytes("%s/%s.%s.bin" % [dir, g, k])
			var v3 := func(k: String) -> PackedVector3Array:
				var f: PackedFloat32Array = rd.call(k).to_float32_array(); var o := PackedVector3Array(); o.resize(f.size() / 3)
				for i in o.size(): o[i] = Vector3(-f[i * 3], f[i * 3 + 2], f[i * 3 + 1]) # he faced -y with z up
				return o
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v3.call("v"); a[Mesh.ARRAY_NORMAL] = v3.call("n"); var t: PackedInt32Array = rd.call("t").to_int32_array(); var c: PackedFloat32Array = rd.call("c").to_float32_array(); var cc := PackedColorArray()
			for i in range(0, t.size(), 3): var q := t[i]; t[i] = t[i + 1]; t[i + 1] = q
			for i in range(0, c.size(), 3): cc.append(Color(c[i], clampf(c[i + 1] / 1.2, 0, 1), c[i + 2]))
			a[Mesh.ARRAY_INDEX] = t; a[Mesh.ARRAY_COLOR] = cc; a[Mesh.ARRAY_BONES] = rd.call("b").to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = rd.call("w").to_float32_array()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(m.get_surface_count() - 1, String(g).trim_suffix("_far"))
		print("SAVED ", m.get_surface_count(), " pieces ", ResourceSaver.save(m, "res://assets/people/%s_%s.res" % [who, "far" if far else "near"], ResourceSaver.FLAG_COMPRESS))
	quit()
