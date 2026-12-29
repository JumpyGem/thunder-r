shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Car windows and lamp covers: clear looking straight through, a mirror at the edges.
uniform vec3 colour : source_color = vec3(0.02, 0.028, 0.028); uniform float dark = 0.40;
instance uniform float hurt : instance_index(2) = 0.0;
// Crumpled by crashes: the ends fold in first, and it always folds the same way.
vec3 crumple(vec3 p, float h) {
	float e = smoothstep(0.9, 2.3, abs(p.z)); vec3 q = floor(p * 2.6) + 0.5; vec3 f = smoothstep(0.0, 1.0, fract(p * 2.6)); float s = 0.0;
	for (int i = 0; i < 8; i++) { vec3 o = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)); vec3 w = mix(1.0 - f, f, o); s += fract(sin(dot(floor(p * 2.6) + o, vec3(12.98, 78.23, 37.71))) * 43758.5) * w.x * w.y * w.z; }
	s = s * 2.0 - 0.7; float k = h * (0.25 + e); return p + vec3(-sign(p.x) * s * 0.17 * smoothstep(0.2, 0.7, abs(p.x)), -s * 0.16  * smoothstep(0.3, 0.8, p.y), -sign(p.z) * (0.10 + s * 0.28) * e) * k;
}
varying flat int id; varying vec3 gp;
void vertex() { id = int(COLOR.r * 25.5 + 0.5); if (hurt > 0.0) VERTEX = crumple(VERTEX, hurt); gp = VERTEX; }
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0); bool lens = id == 12;
	ALBEDO = lens ? vec3(0.8, 0.88, 0.95) : colour; ALPHA = clamp((lens ? 0.06 : (id == 21 ? 0.86 : dark)) + f * 0.5, 0.0, 0.95); ROUGHNESS = 0.03; SPECULAR = 0.8; METALLIC = 0.0;
	if (hurt > 0.12) { // cracks spreading from a few hard knocks
		float k = 0.0; for (int i = 0; i < 3; i++) { vec2 c = vec2(sin(float(i) * 4.1) * 0.5, 0.95 + 0.12 * cos(float(i) * 2.3)); vec2 d = vec2(gp.x + gp.z * 0.7, gp.y) - c; float an = atan(d.y, d.x) * 2.55 + sin(length(d) * 14.0) * 0.25; float r = length(d) * 7.0 + sin(an * 5.0) * 0.12;
			k = max(k, max(smoothstep(0.022, 0.004, abs(fract(an) - 0.5) * length(d)), smoothstep(0.035, 0.0, abs(fract(r) - 0.5)) * 0.5) * smoothstep(hurt * 1.3, 0.0, length(d))); }
		ALBEDO = mix(ALBEDO, vec3(0.75, 0.8, 0.8), k); ALPHA = max(ALPHA, k * 0.6); ROUGHNESS = mix(0.03, 0.5, k); }
}
