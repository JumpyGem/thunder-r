shader_type spatial;
render_mode cull_disabled;
// Leaves and needles close by.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : filter_linear_mipmap; uniform vec3 young = vec3(1.0); uniform vec3 old = vec3(1.0); uniform float cut = 0.42;
float fuller(vec2 uv, vec2 px) { vec2 a = dFdx(uv) * px; vec2 b = dFdy(uv) * px; return 1.0 + max(0.0, 0.5 * log2(max(dot(a, a), dot(b, b)))) * 0.28; } // small copies of a picture lose their thin leaves: give them back
#include "res://shaders/clouds.gdshaderinc"
varying float v; varying float sh;
void vertex() { sh = cloud_shade(MODEL_MATRIX[3].xz, length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz)); vec3 w = MODEL_MATRIX[3].xyz; v = fract(sin(dot(w.xz, vec2(12.9, 78.2))) * 43758.5); vec3 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float s = sin(TIME * 1.1 + w.x + w.z) * 0.010 + sin(TIME * 2.7 + dot(q, vec3(1.7, 1.1, 1.3))) * 0.012; VERTEX.xz += vec2(s, s * 0.6) * min(VERTEX.y, 6.0); }
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = min(1.0, t.a * fuller(UV, vec2(textureSize(tex, 0)))); ALPHA_SCISSOR_THRESHOLD = cut;
	vec3 n = texture(nor, UV).xyz * 2.0 - 1.0; vec3 N = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0)); vec3 S = normalize(cross(N, vec3(0.13, 0.98, 0.1))); NORMAL = normalize(N + (S * n.x + cross(S, N) * n.y) * 0.45);
	vec3 c = t.rgb * COLOR.rgb * mix(young, old, v) * sh; ALBEDO = c; c *= 1.35; ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.05; BACKLIGHT = c * vec3(1.1, 1.2, 0.5); AO = clamp(COLOR.g, 0.55, 1.0); AO_LIGHT_AFFECT = 0.25;
}
