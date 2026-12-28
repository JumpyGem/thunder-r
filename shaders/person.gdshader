shader_type spatial;
// Soldiers' clothes and kit. Vertex colour red says what a piece is: 0 cloth, 0.25 kit, 0.5 skin, 0.75 hair, 1 black gear.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 cloth : source_color = vec3(1.0); uniform vec3 kit : source_color = vec3(1.0); uniform vec3 skin : source_color = vec3(0.6, 0.4, 0.3); uniform vec3 hair : source_color = vec3(0.1);
// Height of woven cloth: fine ribs for uniforms, a coarse basket weave for the vest and pouches.
float weave(vec2 u, float k) { if (k < 0.12) return sin((u.x + u.y) * 6.283) * 0.6 + sin((u.x - u.y) * 3.1415) * 0.25; vec2 q = u * 0.55; float f = mod(floor(q.x) + floor(q.y), 2.0); vec2 r = abs(fract(q) - 0.5); return 1.0 - 2.0 * mix(r.x, r.y, f); }
void fragment() {
	vec3 c = texture(tex, UV).rgb; vec3 o = texture(orm, UV).rgb; float k = COLOR.r; float l = dot(c, vec3(0.3, 0.6, 0.1));
	if (k < 0.12) c *= cloth; else if (k < 0.37) c *= kit; else if (k < 0.62) c = skin * clamp(l / 0.17, 0.4, 1.5); else if (k < 0.87) c = hair * clamp(l / 0.03, 0.4, 2.0);
	ALBEDO = c; AO = o.r; ROUGHNESS = clamp(o.g, 0.35, 1.0); METALLIC = o.b; SPECULAR = k < 0.12 ? 0.25 : 0.4;
	vec3 nm = texture(nor, UV).rgb;
	if (k < 0.37) { // fades out before the threads get smaller than a pixel
		vec2 u = UV * 1500.0; float fade = 1.0 - smoothstep(0.25, 0.7, max(length(dFdx(u)), length(dFdy(u))));
		if (fade > 0.0) { float h = weave(u, k); nm.xy += vec2(weave(u + vec2(0.12, 0.0), k) - h, weave(u + vec2(0.0, 0.12), k) - h) * 0.15 * fade; ALBEDO *= 1.0 + (h - 0.2) * 0.06 * fade; }
	}
	NORMAL_MAP = nm;
}
