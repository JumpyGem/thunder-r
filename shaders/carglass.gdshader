shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Car windows and lamp covers: clear looking straight through, a mirror at the edges.
uniform vec3 colour : source_color = vec3(0.02, 0.028, 0.028); uniform float dark = 0.40;
varying flat int id;
void vertex() { id = int(COLOR.r * 25.5 + 0.5); }
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0); bool lens = id == 12;
	ALBEDO = lens ? vec3(0.8, 0.88, 0.95) : colour; ALPHA = clamp((lens ? 0.06 : (id == 21 ? 0.86 : dark)) + f * 0.5, 0.0, 0.95); ROUGHNESS = 0.03; SPECULAR = 0.8; METALLIC = 0.0;
}
