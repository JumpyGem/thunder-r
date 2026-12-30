shader_type spatial;
render_mode cull_disabled;
// Whole trees seen from far away: pictures that still know which way each leaf faces.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : filter_linear_mipmap; uniform vec3 young = vec3(1.0); uniform vec3 old = vec3(1.0); uniform vec3 bark = vec3(0.30, 0.31, 0.32);
float fuller(vec2 uv, vec2 px) { vec2 a = dFdx(uv) * px; vec2 b = dFdy(uv) * px; return 1.0 + max(0.0, 0.5 * log2(max(dot(a, a), dot(b, b)))) * 0.28; } // small copies of a picture lose their thin leaves: give them back
#include "res://shaders/clouds.gdshaderinc"
instance uniform vec2 swap = vec2(0.0); // how near a patch of trees is drawn in full, and the height it is measured from
varying float v; varying float sh; varying vec3 R; varying vec3 F;
void vertex() {
	if (swap.x > 0.0) { vec2 c = (floor(MODEL_MATRIX[3].xz * 0.0234375) + 0.5) * 42.6666667; if (distance(vec3(c.x, swap.y, c.y), MAIN_CAM_INV_VIEW_MATRIX[3].xyz) < swap.x) VERTEX = vec3(0.0); }
	sh = cloud_shade(MODEL_MATRIX[3].xz, length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz)); v = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 43758.5); R = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz); F = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = min(1.0, t.a * fuller(UV, vec2(textureSize(tex, 0)))); ALPHA_SCISSOR_THRESHOLD = 0.36; vec3 n = texture(nor, UV).xyz * 2.0 - 1.0; float s = FRONT_FACING ? 1.0 : -1.0;
	vec3 W = normalize(R * n.x + vec3(0.0, 1.0, 0.0) * (n.y + 0.25) + F * n.z * s); NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz);
	// what is redder than green is wood
	vec3 c = mix(t.rgb * mix(young, old, v), t.rgb * bark, smoothstep(0.0, 0.25, (t.r - t.g) / max(t.g, 0.004))) * sh; ALBEDO = c; c *= 1.2; ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.03; BACKLIGHT = c * vec3(0.6, 0.7, 0.3);
}
