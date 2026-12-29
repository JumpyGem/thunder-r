shader_type spatial;
// Soldiers' clothes and kit. Vertex colour red says what a piece is: 0 cloth, 0.25 kit, 0.5 skin, 0.75 hair, 1 black gear.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 cloth : source_color = vec3(1.0); uniform vec3 kit : source_color = vec3(1.0); uniform vec3 skin : source_color = vec3(0.6, 0.4, 0.3); uniform vec3 hair : source_color = vec3(0.1); uniform float plain = 0.0; uniform vec3 legs : source_color = vec3(0.1);
// Height of woven cloth: fine ribs for uniforms, a coarse basket weave for the vest and pouches.
float weave(vec2 u, float k) { if (k < 0.12) return sin((u.x + u.y) * 6.283) * 0.6 + sin((u.x - u.y) * 3.1415) * 0.25; vec2 q = u * 0.55; float f = mod(floor(q.x) + floor(q.y), 2.0); vec2 r = abs(fract(q) - 0.5); return 1.0 - 2.0 * mix(r.x, r.y, f); }
uniform vec3 pal[5] : source_color; uniform sampler2D blots : repeat_enable, filter_linear_mipmap; varying vec3 cp;
void vertex() { cp = CUSTOM0.xyz; } // where this bit of cloth is on someone standing with their arms down
// Printed cloth: four layers of blotches, looked up from three sides so that nothing is smeared.
vec3 print_(vec3 p, out float grey) {
	vec3 n = abs(normalize(cross(dFdx(p), dFdy(p)))); n = n * n * n; n /= n.x + n.y + n.z + 0.0001; vec3 s = p * vec3(1.15, 2.1, 1.15);
	vec4 h = texture(blots, s.xy) * n.z + texture(blots, s.zy + 0.37) * n.x + texture(blots, s.xz + 0.71) * n.y; float w = clamp(length(fwidth(p)) * 5.0, 0.015, 0.2); vec3 c = pal[0];
	c = mix(c, pal[2], smoothstep(0.62 - w, 0.62 + w, h.r)); c = mix(c, pal[3], smoothstep(0.76 - w, 0.76 + w, h.g)); c = mix(c, pal[1], smoothstep(0.82 - w, 0.82 + w, h.b)); grey = h.r + h.b - 1.0; return mix(c, pal[4], smoothstep(0.88 - w, 0.88 + w, h.a));
}
void fragment() {
	vec3 c = texture(tex, UV).rgb; vec3 o = texture(orm, UV).rgb; float k = COLOR.r; float l = dot(c, vec3(0.3, 0.6, 0.1));
	if (k < 0.12) { float g; c = print_(cp, g) * (1.0 + g * 0.10); }
	if (k < 0.12) c = mix(c * cloth, mix(cloth, legs, smoothstep(0.497, 0.503, COLOR.g)) * mix(1.0, clamp(l / 0.1, 0.5, 1.5), 0.12), plain); else if (k < 0.37) c *= kit; else if (k < 0.62 && k > 0.54) c = skin * 0.92; else if (k < 0.62) c = skin * clamp(l / 0.17, 0.4, 1.5); else if (k < 0.87) c = hair * clamp(l / 0.03, 0.4, 2.0);
	if (k < 0.12) { o.r = mix(o.r, 1.0, 0.45); }
	ALBEDO = c; AO = o.r; ROUGHNESS = clamp(o.g, 0.35, 1.0); METALLIC = o.b; SPECULAR = k < 0.12 ? 0.25 : 0.4;
	vec3 nm = texture(nor, UV).rgb;
	if (k < 0.37) { // fades out before the threads get smaller than a pixel
		vec2 u = UV * 1500.0; float fade = 1.0 - smoothstep(0.25, 0.7, max(length(dFdx(u)), length(dFdy(u))));
		if (fade > 0.0) { float h = weave(u, k); nm.xy += vec2(weave(u + vec2(0.12, 0.0), k) - h, weave(u + vec2(0.0, 0.12), k) - h) * 0.15 * fade; ALBEDO *= 1.0 + (h - 0.2) * 0.06 * fade; }
	}
	NORMAL_MAP = nm;
}
