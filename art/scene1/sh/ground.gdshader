shader_type spatial;
uniform sampler2D road_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D road_n : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D road_a : filter_linear_mipmap_anisotropic;
uniform sampler2D mud_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D mud_n : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D mud_a : filter_linear_mipmap_anisotropic;
uniform sampler2D grav_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D grav_n : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D grav_a : filter_linear_mipmap_anisotropic;
uniform sampler2D gras_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D gras_n : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D gras_a : filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
float gray(vec3 c) { return dot(c, vec3(0.4, 0.45, 0.15)); }
uniform float road_x = -6.9;
uniform float wet = 0.75;
varying vec3 wp; varying vec3 wn;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D rock_a : filter_linear_mipmap_anisotropic;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void lay(inout vec3 c, inout vec3 n, inout vec3 a, float w, sampler2D d, sampler2D nn, sampler2D aa, vec2 uv) { c = mix(c, texture(d, uv).rgb, w); n = mix(n, texture(nn, uv).xyz, w); a = mix(a, texture(aa, uv).rgb, w); }
void fragment() {
	vec2 p = wp.xz; float n1 = texture(noise, p * 0.021).r; float n2 = texture(noise, p * 0.11).r; float n3 = texture(noise, p * 0.47).r; float dist = length(VERTEX);
	float r = abs(p.x - road_x); float edge = r + (n2 - 0.5) * 0.9 + (n3 - 0.5) * 0.35;
	vec3 c = texture(gras_d, p * 0.36).rgb * mix(1.0, 0.8, n1); vec3 n = texture(gras_n, p * 0.36).xyz; vec3 a = texture(gras_a, p * 0.36).rgb;
	vec3 fc = texture(gras_d, p * 0.041 + 0.3).rgb; c = mix(c, c * 0.45 + fc * 0.6, smoothstep(12.0, 60.0, dist));
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.78, 0.92, 0.52), 0.55); float steep = smoothstep(0.80, 0.62, wn.y + (n2 - 0.5) * 0.25) * smoothstep(30.0, 90.0, dist); vec2 ruv = vec2(p.x + p.y, wp.y * 1.3) * 0.045; vec3 rc = texture(rock_d, ruv).rgb * texture(rock_d, ruv * 0.23).rgb * 2.4; rc = mix(vec3(dot(rc, vec3(0.33))), rc, 0.3); vec3 wood = vec3(0.045, 0.062, 0.030) * mix(0.55, 1.5, texture(noise, p * 0.02).r) ; c = mix(c, wood * mix(0.6, 1.5, n2), smoothstep(110.0, 260.0, dist)); c = mix(c, rc, steep); float pad = smoothstep(9.5, 5.5, length((p - vec2(0.0, -1.5)) * vec2(0.85, 1.0)) + (n2 - 0.5) * 4.0);
	float mud = clamp(pad + smoothstep(6.4, 4.4, edge) + smoothstep(0.62, 0.78, n1) * 0.8, 0.0, 1.0); lay(c, n, a, mud, mud_d, mud_n, mud_a, p * 0.42);
	c = mix(c, mix(vec3(dot(c, vec3(0.4, 0.45, 0.15))), c, 0.40) * vec3(0.92, 0.84, 0.72), mud); float gv = max(smoothstep(4.5, 3.6, edge), pad * smoothstep(0.42, 0.62, n2 * 0.5 + n1 * 0.5)); lay(c, n, a, gv, grav_d, grav_n, grav_a, p * 0.40);
	c = mix(c, mix(vec3(gray(c)), c, 0.30) * vec3(0.86, 0.80, 0.70), gv); float tar = smoothstep(3.30, 3.12, edge); vec2 ru = p * 0.33; lay(c, n, a, tar, road_d, road_n, road_a, ru);
	float worn = texture(noise, p * 0.9).r; c *= mix(1.0, mix(0.72, 1.12, n1) * mix(0.90, 1.08, n3), tar);
	float line = 0.0; line = max(line, smoothstep(0.065, 0.055, abs(p.x - road_x)) * step(fract(p.y / 6.0), 0.5)); line = max(line, smoothstep(0.065, 0.055, abs(r - 2.75)));
	line = max(line, smoothstep(0.21, 0.19, abs(p.y + 6.3)) * step(r, 2.75) * step(p.x, road_x + 2.7)); line *= smoothstep(0.34, 0.60, worn * 0.6 + n3 * 0.4 + 0.12) * tar; c = mix(c, vec3(0.56, 0.55, 0.50) * mix(0.75, 1.0, n3), line * 0.85);
	float track = (smoothstep(0.34, 0.12, abs(r - 1.05)) + smoothstep(0.30, 0.1, abs(r - 1.9)) * 0.5) * n2; float dirt = 0.7 * clamp((track * 0.7 + smoothstep(2.0, 3.3, edge) * 0.8) * tar, 0.0, 1.0); vec3 md = texture(mud_d, p * 0.42).rgb; md = mix(vec3(dot(md, vec3(0.4, 0.45, 0.15))), md, 0.35) * vec3(0.9, 0.82, 0.70); c = mix(c, md * 0.9, dirt * 0.62);
	// puddles sit in the low spots; damp ground is darker and shinier
	float low = texture(noise, p * 0.062 + 0.37).r * 0.62 + n2 * 0.38; float flat_ = max(max(mud, gv), tar); float pud = smoothstep(0.575, 0.625, low + (0.5 - a.r) * 0.10) * flat_ * wet; float damp = smoothstep(0.42, 0.60, low) * wet * flat_ * 0.8 + 0.28 * wet;
	c *= mix(1.0, 0.52, damp); float ro = mix(a.g, a.g * 0.42, damp); c = mix(c, c * 0.42 + vec3(0.010, 0.009, 0.007), pud); ro = mix(ro, 0.035, pud); n = mix(n, vec3(0.5, 0.5, 1.0), pud * 0.97);
	ALBEDO = c; ROUGHNESS = clamp(ro, 0.03, 1.0); AO = mix(a.r, 1.0, pud); AO_LIGHT_AFFECT = 0.4; NORMAL_MAP = vec3(n.x, 1.0 - n.y, n.z); NORMAL_MAP_DEPTH = mix(1.25, 0.5, smoothstep(10.0, 80.0, dist)); SPECULAR = 0.5;
}
