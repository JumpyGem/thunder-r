// Everything solid on a car, in one go. Vertex colour red says what a piece is made of (the list is IDS in art/blender/forge.py), green is how much sky it sees.
uniform vec3 paint : source_color = vec3(0.3); uniform vec3 paint2 : source_color = vec3(0.05); uniform vec3 trim : source_color = vec3(0.05); uniform vec3 caliper : source_color = vec3(0.4, 0.02, 0.01); uniform float flake = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform float mud = 0.0; uniform float dust = 0.15; uniform float wear = 0.0; uniform float brow = 9.0; uniform float wheelx = -0.36; uniform float camo = 0.0; uniform float tall = 1.0; // how high up the dirt reaches, against a car
instance uniform float lit : instance_index(0) = 0.0; instance uniform float muck : instance_index(1) = 0.0;
instance uniform float hurt : instance_index(2) = 0.0;
// Crumpled by crashes: the ends fold in first, and it always folds the same way.
vec3 crumple(vec3 p, float h) {
	float e = smoothstep(0.9, 2.3, abs(p.z)); vec3 q = floor(p * 2.6) + 0.5; vec3 f = smoothstep(0.0, 1.0, fract(p * 2.6)); float s = 0.0;
	for (int i = 0; i < 8; i++) { vec3 o = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)); vec3 w = mix(1.0 - f, f, o); s += fract(sin(dot(floor(p * 2.6) + o, vec3(12.98, 78.23, 37.71))) * 43758.5) * w.x * w.y * w.z; }
	s = s * 2.0 - 0.7; float k = h * (0.25 + e); return p + vec3(-sign(p.x) * s * 0.17 * smoothstep(0.2, 0.7, abs(p.x)), -s * 0.16  * smoothstep(0.3, 0.8, p.y), -sign(p.z) * (0.10 + s * 0.28) * e) * k;
}
varying vec3 op; varying vec3 on; varying flat int id; varying float ao; varying float indoors;
void vertex() { op = VERTEX; on = NORMAL; id = int(COLOR.r * 25.5 + 0.5) + (COLOR.a < 0.5 ? 40 : 0); indoors = COLOR.b; if (hurt > 0.0) { vec3 t1 = normalize(cross(NORMAL, abs(NORMAL.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))) * 0.03; vec3 t2 = normalize(cross(NORMAL, t1)) * 0.03; vec3 b = crumple(VERTEX, hurt); vec3 nn = normalize(cross(crumple(VERTEX + t1, hurt) - b, crumple(VERTEX + t2, hurt) - b)); NORMAL = dot(nn, NORMAL) < 0.0 ? -nn : nn; VERTEX = b; } ao = indoors > 0.5 ? mix(0.60, 1.0, COLOR.g) : id == 22 ? mix(0.62, 1.0, COLOR.g) : id == 0 ? mix(0.55, 1.0, COLOR.g) : mix(0.28, 1.0, COLOR.g); }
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
		case 16: { // the middle screen shows a map with tiles beside it, the one behind the wheel a row of gauge marks
			col = vec3(0.006); ro = 0.12; ct = 1.0; dirt = 0.0; vec2 q = op.xy - vec2(wheelx + 0.36, 0.0); vec3 g = vec3(0.004, 0.006, 0.009); float soft = fwidth(q.x) + 0.0004;
			if (q.x > -0.14) { vec2 r = vec2(q.x * 0.9 + q.y * 0.5, q.y * 0.9 - q.x * 0.35) * 26.0; float road = 1.0 - smoothstep(0.05, 0.05 + soft * 26.0, min(abs(fract(r.x) - 0.5), abs(fract(r.y * 0.8) - 0.5))); g += step(q.x, 0.07) * (vec3(0.010, 0.018, 0.022) + road * vec3(0.10, 0.11, 0.12)); vec2 t = fract(q * vec2(18.0, 24.0)); g += step(0.075, q.x) * step(0.14, t.x) * step(t.x, 0.86) * step(0.2, t.y) * step(t.y, 0.8) * mix(vec3(0.02, 0.05, 0.08), vec3(0.07, 0.05, 0.03), fract(floor(q.y * 24.0) * 0.5) * 2.0); }
			else { float u = (q.x + 0.36) / 0.13; float n = abs(fract(u * 9.0) - 0.5); g += (1.0 - smoothstep(0.05, 0.05 + soft * 70.0, 0.5 - n)) * vec3(0.20, 0.21, 0.22) * step(0.25, abs(u)) + step(abs(u), 0.2) * vec3(0.02, 0.05, 0.06); }
			glow = g * (1.1 + lit); break; }
		// only the Astore V12 has these: vertex alpha 0
		case 40: col = vec3(0.50, 0.43, 0.32); ro = 0.62; dirt = 0.3; break;
		case 41: col = vec3(0.50, 0.035, 0.012); ro = 0.50; dirt = 0.4; break;
		case 42: col = vec3(0.0, 0.02, 0.03); ro = 0.4; glow = vec3(0.02, 0.42, 0.50) * (0.25 + 0.9 * lit); dirt = 0.0; break;
		case 43: col = vec3(0.57, 0.32, 0.08); ro = 0.28; me = 1.0; dirt = 0.4; break;
		case 44: col = vec3(0.50, 0.52, 0.55); ro = 0.30; me = 0.85; break;
		case 45: col = vec3(0.024, 0.024, 0.028); ro = 0.60; dirt = 0.3; break;
		case 46: col = vec3(0.42, 0.43, 0.46); ro = 0.36; me = 0.9; dirt = 0.5; break;
		case 17: col = vec3(0.010); ro = 0.12; ct = 1.0; break;
		case 18: col = caliper; ro = 0.3; ct = 0.6; break;
		case 22: col = vec3(0.49, 0.52, 0.56) * (0.94 + 0.06 * fract(sin(dot(floor(op.xz * 500.0), vec2(12.98, 78.23))) * 43758.5)); ro = 0.95; dirt = 0.0; break;
		case 21: col = vec3(0.9, 0.42, 0.04); ro = 0.5; glow = vec3(1.0, 0.42, 0.03) * 1.6; dirt = 0.0; break;
		case 23: col = vec3(0.42, 0.25, 0.115); ro = 0.9; dirt = 0.3; break;
		case 24: col = vec3(0.60, 0.61, 0.60); ro = 0.42; break;
		case 25: col = vec3(0.010, 0.06, 0.42); ro = 0.10; ct = 1.0; glow = vec3(0.02, 0.12, 0.9) * (0.6 + lit); dirt = 0.4; break;
		case 19: col = vec3(0.022) * (mod(floor(op.x * 90.0 + op.y * 90.0) + floor(op.z * 90.0), 2.0) < 0.5 ? 1.5 : 0.7); ro = 0.3; ct = 1.0; break;
	}
	if (camo > 0.0 && (id == 0 || id == 10)) { vec3 cw = pow(abs(normalize(on)), vec3(4.0)); cw /= cw.x + cw.y + cw.z; float cn = tri(op * 0.16 + 0.37, cw) * 0.8 + tri(op * 0.5 + 0.1, cw) * 0.2; col = mix(col, paint2 * (id == 10 ? 0.8 : 1.0), smoothstep(0.50, 0.515, cn) * camo); }
	dirt *= 1.0 - 0.92 * indoors; if (indoors > 0.5 && id == 1) { float hi = smoothstep(brow, brow + 0.05, op.y) ; col = mix(vec3(0.085, 0.082, 0.078), vec3(0.49, 0.52, 0.56), hi); ro = mix(0.75, 0.92, hi); } // soft-touch plastic, and pale trim round the windows from the shoulder up
	vec3 w = pow(abs(normalize(on)), vec3(4.0)); w /= w.x + w.y + w.z; float a = tri(op * 0.55, w); float b = tri(op * 2.3 + 0.3, w); float c = tri(op * 9.0 + 0.7, w);
	bool wheel = id == 2 || id == 9 || id == 44; float h = wheel ? 0.35 : op.y;
	ro += (b - 0.5) * (ct > 0.5 ? 0.03 : 0.12);
	if (id == 4 && indoors > 0.5) ro = 0.04; // mirrors
	if (wear > 0.0 && (id == 0 || id == 3 || id == 9)) { vec3 e = fwidth(normalize(NORMAL)); float cv = clamp(length(e) / max(length(fwidth(VERTEX)), 0.0001) * 0.010, 0.0, 1.0); float wr = clamp(cv * smoothstep(0.45, 0.62, b * 0.6 + c * 0.4) * wear, 0.0, 1.0) * smoothstep(14.0, 5.0, -VERTEX.z); col = mix(col, vec3(0.30, 0.29, 0.28), wr); me = mix(me, 0.6, wr); ct *= 1.0 - wr; }
	if (hurt > 0.0 && id == 0) { float sc = smoothstep(0.62, 0.70, c * 0.5 + b * 0.5 + hurt * 0.16) * hurt; col = mix(col, vec3(0.16, 0.155, 0.15), sc); ct *= 1.0 - sc; ro = mix(ro, 0.55, sc); }
	float mudd = min(1.0, mud * 0.55 + muck * 1.05); float dusty = dust * 0.6 + muck * 0.55;
	float up = clamp(on.y, 0.0, 1.0); float ds = clamp(dusty * dirt * (0.05 + 0.45 * up * step(ao, 0.9) + 0.25 * up + 0.55 * smoothstep(1.1, 0.25, h / tall)) * mix(0.45, 1.25, a * 0.5 + b * 0.5), 0.0, 1.0); col = mix(col, vec3(0.20, 0.18, 0.15), ds * 0.5); ro = mix(ro, 0.92, ds * 0.75); ct *= 1.0 - ds;
	float hh = h / (0.86 * tall); float m = clamp(smoothstep(0.50, 0.66, c * 0.45 + b * 0.40 + a * 0.15 + (0.62 - hh) * 0.55) * mudd * dirt * smoothstep(1.35 + muck * 0.5, 0.7, hh), 0.0, 1.0); if (wheel) m *= 0.62;
	col = mix(col, vec3(0.135, 0.105, 0.075) * mix(0.6, 1.25, c), m); ro = mix(ro, 0.78, m); me = mix(me, 0.0, m); ct *= 1.0 - m;
	ALBEDO = col; ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = me * (1.0 - ds * 0.7); CLEARCOAT = ct; CLEARCOAT_ROUGHNESS = 0.05; SPECULAR = mix(0.15, 0.5, ao); EMISSION = glow; AO = ao; AO_LIGHT_AFFECT = 0.35;
}
