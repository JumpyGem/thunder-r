shader_type spatial;
// Everything solid on a car, in one go. Vertex colour red says what a piece is made of (the list is IDS in art/blender/forge.py), green is how much sky it sees.
uniform vec3 paint : source_color = vec3(0.3); uniform vec3 paint2 : source_color = vec3(0.05); uniform vec3 trim : source_color = vec3(0.05); uniform vec3 caliper : source_color = vec3(0.4, 0.02, 0.01); uniform float flake = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform float mud = 0.0; uniform float dust = 0.15; uniform float wear = 0.0;
instance uniform float lit = 0.0;
instance uniform float hurt = 0.0;
// Crumpled by crashes: the ends fold in first, and it always folds the same way.
vec3 crumple(vec3 p, float h) {
	float e = smoothstep(0.9, 2.3, abs(p.z)); vec3 q = floor(p * 2.6) + 0.5; vec3 f = smoothstep(0.0, 1.0, fract(p * 2.6)); float s = 0.0;
	for (int i = 0; i < 8; i++) { vec3 o = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)); vec3 w = mix(1.0 - f, f, o); s += fract(sin(dot(floor(p * 2.6) + o, vec3(12.98, 78.23, 37.71))) * 43758.5) * w.x * w.y * w.z; }
	s = s * 2.0 - 0.7; float k = h * (0.25 + e); return p + vec3(-sign(p.x) * s * 0.17 * smoothstep(0.2, 0.7, abs(p.x)), -s * 0.16  * smoothstep(0.3, 0.8, p.y), -sign(p.z) * (0.10 + s * 0.28) * e) * k;
}
varying vec3 op; varying vec3 on; varying flat int id; varying float ao;
void vertex() { op = VERTEX; on = NORMAL; id = int(COLOR.r * 25.5 + 0.5); if (hurt > 0.0) { vec3 t1 = normalize(cross(NORMAL, abs(NORMAL.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))) * 0.03; vec3 t2 = normalize(cross(NORMAL, t1)) * 0.03; vec3 b = crumple(VERTEX, hurt); vec3 nn = normalize(cross(crumple(VERTEX + t1, hurt) - b, crumple(VERTEX + t2, hurt) - b)); NORMAL = dot(nn, NORMAL) < 0.0 ? -nn : nn; VERTEX = b; } ao = id == 0 ? mix(0.55, 1.0, COLOR.g) : mix(0.28, 1.0, COLOR.g); }
float tri(vec3 p, vec3 w) { return texture(noise, p.zy).r * w.x + texture(noise, p.xz).r * w.y + texture(noise, p.xy).r * w.z; }
void fragment() {
	vec3 col = vec3(0.02); float ro = 0.6; float me = 0.0; float ct = 0.0; vec3 glow = vec3(0.0); float dirt = 1.0;
	switch (id) {
		case 0: col = paint; ro = mix(0.42, 0.30, flake); me = flake * 0.55; ct = 1.0; break;
		case 1: col = vec3(0.020); ro = 0.62; break;
		case 2: col = vec3(0.018); ro = 0.88; break;
		case 3: col = vec3(0.045); ro = 0.48; me = 0.4; break;
		case 4: col = vec3(0.70); ro = 0.14; me = 1.0; dirt = 0.4; break;
		case 5: col = vec3(0.36, 0.008, 0.007); ro = 0.12; ct = 1.0; glow = vec3(1.0, 0.03, 0.02) * lit * 2.2; break;
		case 6: col = vec3(0.72, 0.24, 0.015); ro = 0.12; ct = 1.0; break;
		case 7: col = vec3(0.040, 0.037, 0.033); ro = 0.85; dirt = 0.3; break;
		case 8: col = vec3(0.018, 0.017, 0.015); ro = 0.92; break;
		case 9: col = vec3(0.050); ro = 0.40; me = 0.5; break;
		case 10: col = vec3(0.16, 0.14, 0.09); ro = 0.95; break;
		case 11: col = vec3(0.62, 0.62, 0.58); ro = 0.4; break;
		case 13: col = vec3(0.85, 0.90, 0.95); ro = 0.08; me = 0.2; glow = vec3(1.0, 0.95, 0.85) * lit * 7.0; dirt = 0.3; break;
		case 14: col = paint2; ro = 0.34; ct = 1.0; break;
		case 15: col = trim; ro = 0.55; dirt = 0.2; break;
		case 16: col = vec3(0.01, 0.02, 0.025); ro = 0.15; glow = vec3(0.05, 0.22, 0.30) * (0.25 + lit); dirt = 0.0; break;
		case 17: col = vec3(0.010); ro = 0.12; ct = 1.0; break;
		case 18: col = caliper; ro = 0.3; ct = 0.6; break;
		case 19: col = vec3(0.022) * (mod(floor(op.x * 90.0 + op.y * 90.0) + floor(op.z * 90.0), 2.0) < 0.5 ? 1.5 : 0.7); ro = 0.3; ct = 1.0; break;
	}
	vec3 w = pow(abs(normalize(on)), vec3(4.0)); w /= w.x + w.y + w.z; float a = tri(op * 0.55, w); float b = tri(op * 2.3 + 0.3, w); float c = tri(op * 9.0 + 0.7, w);
	bool wheel = id == 2 || id == 9; float h = wheel ? 0.35 : op.y;
	ro += (b - 0.5) * (ct > 0.5 ? 0.03 : 0.12);
	if (wear > 0.0 && (id == 0 || id == 3 || id == 9)) { vec3 e = fwidth(normalize(NORMAL)); float cv = clamp(length(e) / max(length(fwidth(VERTEX)), 0.0001) * 0.010, 0.0, 1.0); float wr = clamp(cv * smoothstep(0.45, 0.62, b * 0.6 + c * 0.4) * wear, 0.0, 1.0) * smoothstep(14.0, 5.0, -VERTEX.z); col = mix(col, vec3(0.30, 0.29, 0.28), wr); me = mix(me, 0.6, wr); ct *= 1.0 - wr; }
	if (hurt > 0.0 && id == 0) { float sc = smoothstep(0.62, 0.70, c * 0.5 + b * 0.5 + hurt * 0.16) * hurt; col = mix(col, vec3(0.16, 0.155, 0.15), sc); ct *= 1.0 - sc; ro = mix(ro, 0.55, sc); }
	float up = clamp(on.y, 0.0, 1.0); float ds = clamp(dust * dirt * (0.05 + 0.45 * up * step(ao, 0.9) + 0.25 * up + 0.55 * smoothstep(1.1, 0.25, h)) * mix(0.45, 1.25, a * 0.5 + b * 0.5), 0.0, 1.0); col = mix(col, vec3(0.20, 0.18, 0.15), ds * 0.5); ro = mix(ro, 0.92, ds * 0.75); ct *= 1.0 - ds;
	float hh = h / 0.86; float m = clamp(smoothstep(0.50, 0.66, c * 0.45 + b * 0.40 + a * 0.15 + (0.62 - hh) * 0.55) * mud * dirt * smoothstep(1.35, 0.7, hh), 0.0, 1.0); if (wheel) m *= 0.62;
	col = mix(col, vec3(0.135, 0.105, 0.075) * mix(0.6, 1.25, c), m); ro = mix(ro, 0.78, m); me = mix(me, 0.0, m); ct *= 1.0 - m;
	ALBEDO = col; ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = me * (1.0 - ds * 0.7); CLEARCOAT = ct; CLEARCOAT_ROUGHNESS = 0.05; SPECULAR = mix(0.15, 0.5, ao); EMISSION = glow; AO = ao; AO_LIGHT_AFFECT = 0.35;
}
