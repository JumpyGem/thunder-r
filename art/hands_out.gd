extends SceneTree
## Packs the hands from art/blender/hands.py: godot --headless --path . -s art/hands_out.gd -- <folder>
## hands.res has a surface for each side, distance and pose, such as r_near_fist. Bone 0 is the cuff and bone 1 the hand.
func fl(p: String) -> PackedFloat32Array: return FileAccess.get_file_as_bytes(p).to_float32_array()
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]; var m := ArrayMesh.new()
	for l in ["near", "far"]:
		for n in ["relax", "fist", "trigger", "hold", "flat"]:
			for s in ["r", "l"]:
				var sg := 1.0 if s == "r" else -1.0; var b := "%s/%s_%s" % [dir, l, n]; var p := fl(b + "_pos.bin"); var q := fl(b + "_nrm.bin"); var c := fl(b + "_col.bin"); var ix := FileAccess.get_file_as_bytes("%s/%s_idx.bin" % [dir, l]).to_int32_array(); var a := []; a.resize(Mesh.ARRAY_MAX)
				var v := PackedVector3Array(); var nn := PackedVector3Array(); var cc := PackedColorArray(); var bo := PackedInt32Array(); var w := PackedFloat32Array(); var u := PackedVector2Array()
				for i in range(0, p.size(), 3): v.append(Vector3(p[i] * sg, p[i + 1], p[i + 2])); nn.append(Vector3(q[i] * sg, q[i + 1], q[i + 2])); var j := i / 3 * 4; cc.append(Color(c[j], c[j + 1], c[j + 2])); bo.append_array([0, 1, 0, 0]); w.append_array([1.0 - c[j + 2], c[j + 2], 0.0, 0.0]); u.append(Vector2(p[i], p[i + 1]))
				if sg < 0: for i in range(0, ix.size(), 3): var t := ix[i]; ix[i] = ix[i + 1]; ix[i + 1] = t
				a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_COLOR] = cc; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = w; a[Mesh.ARRAY_INDEX] = ix
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(m.get_surface_count() - 1, "%s_%s_%s" % [s, l, n])
	print("hands ", ResourceSaver.save(m, "res://assets/people/hands.res", ResourceSaver.FLAG_COMPRESS)); quit()
