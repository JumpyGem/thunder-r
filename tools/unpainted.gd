@tool
extends EditorScenePostImport
## Runs when a vehicle model is imported. The game paints vehicles itself, so the plain material that comes with each file is left out.
## Loading hundreds of them in the background could also make the engine freeze when the game closed.
func _post_import(root: Node) -> Object:
	for q in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
		for i in q.mesh.get_surface_count(): q.mesh.surface_set_material(i, null)
	return root
