shader_type spatial;
#include "res://shaders/face.gdshaderinc"
// Skin, lips, eyebrows, stubble and very short hair. The picture: red eyebrows, green beard, blue scalp. Vertex colour: lips, redness, eyelid edge, shade.
uniform sampler2D mask : filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 skin : source_color = vec3(0.75, 0.55, 0.43); uniform vec3 hair : source_color = vec3(0.1, 0.06, 0.04); uniform vec3 brow : source_color = vec3(0.1, 0.06, 0.04);
uniform float stubble = 0.0; uniform float scalp = 0.0; uniform float fade = 0.0; uniform float brows = 1.0; uniform float freckles = 0.0; uniform int paint = 0; uniform float masked = 0.0; uniform float lipstick = 0.0; uniform vec3 lipcol : source_color = vec3(0.6, 0.1, 0.12);
varying vec3 at; varying float inside;
void vertex() {
	vec3 p = mix(CUSTOM0.xyz, VERTEX, male); vec3 n = normalize(mix(CUSTOM1.xyz, NORMAL, male)); at = p; vec3 moved = alive(p, VERTEX.y) - p; float dz = VERTEX.x * VERTEX.x * 15.0; inside = smoothstep(-0.1485 + dz, -0.1455 + dz, VERTEX.z) * smoothstep(0.023, 0.018, abs(VERTEX.x)) * smoothstep(0.012, 0.008, abs(VERTEX.y + 0.1815)) * smoothstep(-0.1, -0.12, VERTEX.z);
	vec3 t = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))); vec3 b = cross(n, t); vec3 q = shape(p, COLOR.r);
	NORMAL = normalize(cross(shape(p + b * 0.0008, COLOR.r) - q, shape(p + t * 0.0008, COLOR.r) - q)); if (dot(NORMAL, n) < 0.0) NORMAL = -NORMAL; q += moved; q.z += masked * 0.011 * smoothstep(-0.120, -0.135, p.y) * smoothstep(-0.06, -0.12, p.z); q.x *= 1.0 - masked * 0.06 * smoothstep(-0.125, -0.14, p.y); VERTEX = q;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Cut hairs: short dashes in a jittered grid. Distance turns them into an even tone.
float hairs(vec2 u, float amount) { vec2 g = floor(u); float o = 0.0; for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) { vec2 c = g + vec2(float(i), float(j)); float h = hash(c); if (h > amount) continue; vec2 d = u - c - vec2(hash(c + 3.1), hash(c + 7.7)); d.x += d.y * 0.35; o = max(o, 1.0 - smoothstep(0.10, 0.24, length(d * vec2(1.0, 0.42)))); } } return o; }
void fragment() {
	vec4 m = texture(mask, UV); vec2 mm = UV * vec2(560.0, 300.0); float px = max(length(dFdx(mm)), length(dFdy(mm))); float close = 1.0 - smoothstep(0.35, 1.1, px);
	float n1 = texture(noise, UV * vec2(5.6, 3.0)).r - 0.5; float n2 = texture(noise, UV * vec2(28.0, 15.0) + 0.3).r - 0.5; float dark = 1.0 - smoothstep(0.03, 0.35, dot(skin, vec3(0.3, 0.6, 0.1)));
	vec3 c = skin * (1.0 + n1 * 0.16 + n2 * 0.10); c = mix(c, c * mix(vec3(1.08, 0.66, 0.60), vec3(0.95, 0.70, 0.64), dark), COLOR.g * 0.85);
	{ // blood under the skin, thinner skin round the eyes, tiredness, a shaved jaw: no face is one colour
		vec3 q = vec3(abs(at.x), at.yz); float yl = at.y - mix(-0.1069, -0.1107, male); float n3 = texture(noise, UV * vec2(12.0, 6.5) + 0.7).r - 0.5; float n4 = texture(noise, UV * vec2(90.0, 48.0)).r - 0.5;
		float nose = G(vec3(q.x, yl, q.z), vec3(0.0, -0.036, -0.165), vec3(0.017, 0.014, 0.022)); float cheek = G(vec3(q.x, yl, q.z), vec3(0.048, -0.034, -0.115), vec3(0.022, 0.018, 0.035)); float under = G(vec3(q.x, yl, q.z), vec3(0.031, -0.0185, -0.13), vec3(0.016, 0.005, 0.03)); float ear = smoothstep(0.076, 0.084, q.x) * smoothstep(-0.075, -0.045, q.z);
		float red = clamp(nose * 0.7 + cheek * (0.65 + n3 * 1.6) + ear * 0.6 + max(n3, 0.0) * 0.5, 0.0, 1.0); c *= mix(vec3(1.0), mix(vec3(1.05, 0.80, 0.76), vec3(0.97, 0.86, 0.82), dark), red); c *= mix(vec3(1.0), vec3(0.80, 0.73, 0.77), under * 0.8);
		c *= 1.0 + n4 * 0.14 * close; c *= mix(vec3(1.0), vec3(0.86, 0.87, 0.90), m.g * male * 0.55 * (1.0 - dark)); c *= mix(vec3(1.0), vec3(1.0, 0.95, 0.86), smoothstep(-0.055, -0.03, yl + 0.06) * 0.0 + smoothstep(0.035, 0.06, yl) * 0.35); c *= 0.90;
	}
	if (freckles > 0.0) { float f = hairs(mm * 0.28, 0.45 * freckles); c = mix(c, c * vec3(0.66, 0.50, 0.38), f * 0.7 * smoothstep(-0.185, -0.15, at.y) * smoothstep(-0.075, -0.10, at.y) * smoothstep(-0.07, -0.11, at.z)); }
	vec3 lc = mix(skin * mix(vec3(0.96, 0.55, 0.52), vec3(0.80, 0.58, 0.56), dark), lipcol, lipstick); c = mix(c, lc * (1.0 + n2 * 0.3), COLOR.r * mix(0.75, 0.95, lipstick));
	if (paint > 0) { // face paint: 1 stripes under the eyes, 2 camouflage
		vec3 g1 = vec3(0.035, 0.045, 0.022); vec3 g2 = vec3(0.10, 0.075, 0.04); float a = 0.0; vec3 pc = g1;
		if (paint == 1) a = smoothstep(0.0075, 0.0055, abs(at.y + 0.134 + (abs(at.x) - 0.045) * 0.15 + n1 * 0.004)) * smoothstep(0.018, 0.022, abs(at.x)) * smoothstep(0.074, 0.066, abs(at.x));
		else { float w = texture(noise, UV * vec2(1.3, 0.7) + 0.15).r; float w2 = texture(noise, UV * vec2(1.7, 0.9) + 0.62).r; a = 0.92; pc = w > 0.53 ? g1 : (w2 > 0.52 ? g2 : vec3(0.10, 0.13, 0.055)); a *= smoothstep(-0.06, -0.09, at.z) * smoothstep(-0.028, -0.04, at.y); }
		c = mix(c, pc, a * (0.82 + n2 * 0.5));
	}
	c = mix(c, c * 0.18, COLOR.b * 0.85);
	c = mix(c, vec3(0.05, 0.012, 0.010), inside * 0.95);
	float bd = m.g * stubble; float hd = scalp * m.b * mix(1.0, smoothstep(-0.165, -0.075, at.y) * 0.96 + 0.04, fade);
	float cut = clamp(max(bd, hd), 0.0, 1.0); float h = mix(cut * 0.9, hairs(mm * vec2(1.75, 1.35), cut), close); c = mix(c, mix(c * 0.6, hair, 0.6), cut * 0.7); c = mix(c, hair, h * 0.85);
	c = mix(c, hair * 0.6, smoothstep(0.88, 0.97, hd) * 0.88);
	float br = clamp(m.r * brows * 1.35, 0.0, 1.0); c = mix(c, brow, br * 0.92);
	float cover = masked * (1.0 - smoothstep(-0.134, -0.130, at.y) * smoothstep(-0.086, -0.090, at.y) * smoothstep(-0.078, -0.086, at.z)); c = mix(c, vec3(0.018, 0.019, 0.021) * (1.0 + n2), cover); // a balaclava
	ALBEDO = c; float shine = G(vec3(abs(at.x), at.y - mix(-0.1069, -0.1107, male), at.z), vec3(0.0, 0.0, -0.15), vec3(0.026, 0.05, 0.04)); ROUGHNESS = clamp(0.60 - shine * 0.10 + n1 * 0.25 + n2 * 0.30 - COLOR.r * 0.16 - smoothstep(-0.13, -0.15, at.z) * 0.05 + cut * 0.2 + br * 0.2 + (paint > 1 ? 0.12 : 0.0) + cover * 0.45, 0.3, 1.0); SPECULAR = 0.42; AO = mix(1.0, COLOR.a, 0.8); AO_LIGHT_AFFECT = 0.45; SSS_STRENGTH = 0.22;
	// pores
	float e = 0.0011; vec2 pu = UV * vec2(56.0, 30.0); float p0 = texture(noise, pu).r; vec2 d = vec2(texture(noise, pu + vec2(0.02, 0.0)).r - p0, texture(noise, pu + vec2(0.0, 0.02)).r - p0) * close; vec3 T = normalize(cross(NORMAL, vec3(0.0, 1.0, 0.02))); NORMAL = normalize(NORMAL + (T * d.x + cross(NORMAL, T) * d.y) * 0.9);
}
