shader_type spatial;
#include "res://shaders/print.gdshaderinc"
// The soldier made from scratch. Vertex colour red x 20 is what it is made of: 0 cloth, 1 webbing, 2 dark plastic, 3 leather, 4 rubber, 5 metal, 6 lens, 7 trousers, 8 helmet cover, 9 scarf. Green is shade in the folds.
uniform vec3 cloth : source_color = vec3(1.0); uniform vec3 kit : source_color = vec3(1.0); uniform vec3 legs : source_color = vec3(0.1); uniform float plain = 0.0; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 cp;
void vertex() { cp = CUSTOM0.xyz; }
float grain(vec3 p, vec3 n) { return texture(noise, p.xy).r * n.z + texture(noise, p.zy + 0.3).r * n.x + texture(noise, p.xz + 0.6).r * n.y - 0.5; }
void fragment() {
	int k = int(COLOR.r * 20.0 + 0.5); vec3 n = sides(cp); float big = grain(cp * 2.3, n); float mid = grain(cp * 11.0, n); float px = length(fwidth(cp)); vec3 c; float r = 0.9; float m = 0.0; float sp = 0.25; float h = 0.0;
	vec2 q = n.z > n.x ? (n.z > n.y ? cp.xy : cp.xz) : (n.x > n.y ? cp.zy : cp.xz);
	float shade = COLOR.g * 1.2; float mud = smoothstep(0.42, 0.05, cp.y + big * 0.5);
	if (k == 0 || k == 7 || k == 8) {
		float g; c = print_(k == 8 ? cp + vec3(0.21, 0.45, 0.33) : cp, g) * cloth * (1.0 + g * 0.10); if (plain > 0.5 && k != 8) c = (k == 7 ? legs : cloth) * (1.0 + big * 0.12);
		vec2 u = q * 1400.0; float f = 1.0 - smoothstep(0.25, 0.7, px * 1400.0); h = (sin((u.x + u.y) * 1.0) * 0.6 + sin((u.x - u.y) * 0.5) * 0.25) * f; vec2 rs = abs(fract(q * 170.0) - 0.5); float rip = max(smoothstep(0.44, 0.5, rs.x), smoothstep(0.44, 0.5, rs.y)) * (1.0 - smoothstep(0.0009, 0.0025, px)); c *= 1.0 + h * 0.05 + rip * 0.10; c *= mix(0.70, 1.06, clamp(shade, 0.0, 1.0)) + max(shade - 1.0, 0.0) * 0.5;
	} else if (k == 1) { // woven nylon: a coarse weave, faded and dusty
		c = kit * vec3(0.150, 0.132, 0.092) * (1.0 + big * 0.35 + mid * 0.25); vec2 u = q * 620.0; float f = 1.0 - smoothstep(0.2, 0.6, px * 620.0); vec2 w = abs(fract(u) - 0.5); float o = mod(floor(u.x) + floor(u.y), 2.0); h = (1.0 - 2.0 * mix(w.x, w.y, o)) * f; c *= 0.93 + h * 0.18; c = mix(c, vec3(0.24, 0.20, 0.14), smoothstep(0.05, 0.25, mid + big * 0.5) * 0.22);
	} else if (k == 9) { c = kit * vec3(0.34, 0.27, 0.17) * (1.0 + big * 0.25 + mid * 0.2); vec2 u = q * 900.0; float f = 1.0 - smoothstep(0.25, 0.7, px * 900.0); h = sin(u.x) * sin(u.y) * f; c *= 1.0 + h * 0.10; }
	else if (k == 2) { c = vec3(0.020, 0.020, 0.021) * (1.0 + mid * 0.8); r = 0.55 + mid * 0.3; sp = 0.45; h = mid * 0.6; }
	else if (k == 3) { c = vec3(0.185, 0.125, 0.075) * (1.0 + big * 0.35 + mid * 0.35); r = 0.72 + mid * 0.3; sp = 0.35; h = mid * 0.8; }
	else if (k == 4) { c = vec3(0.022, 0.021, 0.020) * (1.0 + mid * 0.5); r = 0.82; sp = 0.35; h = mid * 0.5; }
	else if (k == 5) { c = vec3(0.10, 0.10, 0.105) * (1.0 + mid * 0.4); r = 0.42 + mid * 0.3; m = 0.8; sp = 0.5; }
	else { c = vec3(0.012, 0.010, 0.009); r = 0.06; sp = 0.8; }
	if (k != 6) { float d = mud * smoothstep(-0.25, 0.2, mid + big) * (k == 4 && cp.y < 0.1 ? 1.0 : 0.62); c = mix(c, vec3(0.17, 0.125, 0.082) * (1.0 + mid * 0.6), clamp(d, 0.0, 0.85)); r = mix(r, 0.95, d); }
	ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = m; SPECULAR = sp; AO = clamp(0.35 + shade * 0.65, 0.0, 1.0); AO_LIGHT_AFFECT = 0.25;
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1); float amp = (k == 1 ? 0.00035 : 0.00022); if (h != 0.0) NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h * amp) * r1 + dFdy(h * amp) * r2));
}
