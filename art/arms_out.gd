extends SceneTree
## Cuts the arms out of the soldier, measured from the gun they hold, and saves them for Blender.
func _init() -> void:
	await process_frame
	var s: Node3D = load("res://pack/man_high.glb").instantiate(); root.add_child(s); await process_frame
	var sock: Node3D = s.find_child("weapon_socket", true, false); var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0] if s.find_children("*", "AnimationPlayer", true, false) else null
	print("socket ", sock.global_transform, " playing ", ap.current_animation if ap else "-")
	var src: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; print("surfaces ", src.mesh.get_surface_count(), " mat ", src.mesh.surface_get_material(0))
	var m := src.mesh.surface_get_material(0) as BaseMaterial3D; print("tex ", m.albedo_texture.get_size(), " ", m.normal_texture.get_size() if m.normal_texture else "-", " ", m.orm_texture if m is ORMMaterial3D else m.roughness_texture)
	var inv := sock.global_transform.affine_inverse(); var a := src.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var tn: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var c := 0
	for i in range(0, ix.size(), 3):
		var p := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; var g := inv * p
		if p.y > 1.12 and p.y < 1.62 and (g.x > -0.24 + maxf(0.0, -0.05 - g.y) * 0.2 and p.z > 0.15 or g.x > -0.46 and p.x < -0.17 and p.y < 1.47):
			c += 1
			for k in 3: var j := ix[i + k]; st.set_normal((inv.basis * nn[j]).normalized()); st.set_uv(uv[j]); st.add_vertex(inv * v[j])
	st.index(); st.set_material(m); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.name = "arms"; print("triangles ", c, " box ", mi.mesh.get_aabb())
	var d := GLTFDocument.new(); var gs := GLTFState.new(); d.append_from_scene(mi, gs); print("saved ", d.write_to_filesystem(gs, "res://made/arms_raw.glb")); quit()
