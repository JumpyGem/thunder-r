shader_type spatial;
render_mode cull_disabled;
// Leaves and needles close by.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : filter_linear_mipmap; uniform vec3 young = vec3(1.0); uniform vec3 old = vec3(1.0); uniform float cut = 0.42;
varying float v;
void vertex() { vec3 w = MODEL_MATRIX[3].xyz; v = fract(sin(dot(w.xz, vec2(12.9, 78.2))) * 43758.5); vec3 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float s = sin(TIME * 1.1 + w.x + w.z) * 0.010 + sin(TIME * 2.7 + dot(q, vec3(1.7, 1.1, 1.3))) * 0.012; VERTEX.xz += vec2(s, s * 0.6) * min(VERTEX.y, 6.0); }
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = cut;
	vec3 n = texture(nor, UV).xyz * 2.0 - 1.0; vec3 N = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0)); vec3 S = normalize(cross(N, vec3(0.13, 0.98, 0.1))); NORMAL = normalize(N + (S * n.x + cross(S, N) * n.y) * 0.45);
	vec3 c = t.rgb * COLOR.rgb * mix(young, old, v); ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.05; BACKLIGHT = c * vec3(0.9, 1.0, 0.45); AO = clamp(COLOR.g, 0.35, 1.0); AO_LIGHT_AFFECT = 0.25;
}
