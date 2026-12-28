class_name Skids
extends MultiMeshInstance3D
## Black tyre marks on the ground. The oldest go when there are too many.

const MAX := 1400
static var it: Skids
var n := 0

static func lay(from: Node3D, a: Vector3, b: Vector3, up: Vector3, w: float, dark: float) -> void:
	if not is_instance_valid(it):
		it = Skids.new()
		var q := QuadMesh.new(); q.orientation = PlaneMesh.FACE_Y; q.size = Vector2.ONE
		var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q; mm.instance_count = MAX; mm.visible_instance_count = 0
		it.multimesh = mm; it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; it.custom_aabb = AABB(Vector3.ONE * -30000, Vector3.ONE * 60000)
		from.get_parent().add_child(it)
	var d := b - a
	var L := d.length()
	if L < 0.02: return
	var z := d / L
	var x := up.cross(z).normalized()
	var i := it.n % MAX
	it.multimesh.set_instance_transform(i, Transform3D(Basis(x * w, z.cross(x).normalized(), z * (L + 0.05)), (a + b) / 2 + up * 0.012))
	it.multimesh.set_instance_color(i, Color(0.03, 0.03, 0.03, 0.25 + 0.45 * dark))
	it.n += 1
	it.multimesh.visible_instance_count = mini(it.n, MAX)
