extends SceneTree
## Makes the border guard posts out of the checkpoint's guard post: without the far leg of its barrier, which would stand in a wide road. godot --headless -s tools/make_outpost.gd
func _init() -> void:
	var n: Node = load("res://assets/scene/made/guardpost.glb").instantiate()
	for part in ["hull", "glass", "sacks", "boom"]:
		var src: MeshInstance3D = n.find_child(part, true, false); var im := ImporterMesh.new()
		for s in src.mesh.get_surface_count():
			var a := src.mesh.surface_get_arrays(s); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
			for i in range(0, I.size(), 3):
				if part == "hull" and maxf(V[I[i]].x, maxf(V[I[i + 1]].x, V[I[i + 2]].x)) < -5.0: continue
				J.append_array([I[i], I[i + 1], I[i + 2]])
			if J.is_empty(): continue
			a[Mesh.ARRAY_INDEX] = J; var m := StandardMaterial3D.new(); m.resource_name = src.mesh.surface_get_material(s).resource_name; im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m, m.resource_name)
		im.generate_lods(60.0, 25.0, []); var out := im.get_mesh(); print(part, " ", out.get_surface_count(), " ", out.get_aabb(), " saved ", ResourceSaver.save(out, "res://assets/world/outpost_%s.res" % part, ResourceSaver.FLAG_COMPRESS))
	quit()
