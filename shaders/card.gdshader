shader_type spatial;
render_mode cull_disabled;
// Whole trees seen from far away: pictures that still know which way each leaf faces.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : filter_linear_mipmap; uniform vec3 young = vec3(1.0); uniform vec3 old = vec3(1.0);
varying float v; varying vec3 R; varying vec3 F;
void vertex() { v = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 43758.5); R = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz); F = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.36; vec3 n = texture(nor, UV).xyz * 2.0 - 1.0; float s = FRONT_FACING ? 1.0 : -1.0;
	vec3 W = normalize(R * n.x + vec3(0.0, 1.0, 0.0) * (n.y + 0.25) + F * n.z * s); NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz);
	vec3 c = t.rgb * mix(young, old, v); ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.03; BACKLIGHT = c * vec3(0.6, 0.7, 0.3);
}
