shader_type spatial;
// The land. COLOR is the colour of this kind of country; UV and UV2 say how much leaf litter, sand, mud and road edge there is.
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2DArray nra : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 mean[16]; uniform float wet = 0.0;
#include "res://shaders/clouds.gdshaderinc"
varying vec3 wp; varying vec3 wn; varying float sh;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; sh = cloud_shade(wp.xz, length((VIEW_MATRIX * vec4(wp, 1.0)).xyz)); }
void lay(inout vec3 c, inout vec3 q, inout float ao, float w, vec2 p, float layer, float s, float keep, vec3 tint, float far, vec2 dx, vec2 dy) {
	if (w < 0.004) return;
	vec3 t = textureGrad(col, vec3(p * s, layer), dx * s, dy * s).rgb; vec4 n = textureGrad(nra, vec3(p * s, layer), dx * s, dy * s);
	vec3 m = mean[int(layer)]; vec3 f = textureGrad(col, vec3(p.yx * s * 0.137 + 0.31, layer), dx.yx * s * 0.137, dy.yx * s * 0.137).rgb; vec3 r = min(mix(t, t * 0.35 + f * 0.65, far) / m, vec3(3.0)); r = mix(vec3(dot(r, vec3(0.33, 0.45, 0.22))), r, 0.35);
	c = mix(c, r * mix(tint, m, keep), w); q = mix(q, n.xyz, w); ao = mix(ao, n.a, w);
}
void fragment() {
	vec2 p = wp.xz; vec2 dx = dFdx(p); vec2 dy = dFdy(p); float dist = length(VERTEX); vec3 N = normalize(wn);
	float n1 = texture(noise, p * 0.0043).r; float n2 = texture(noise, p * 0.031).r; float n3 = texture(noise, p * 0.23).r; float e = (n2 - 0.5) * 0.7 + (n3 - 0.5) * 0.5;
	vec3 tint = pow(COLOR.rgb, vec3(2.2)); tint = mix(vec3(dot(tint, vec3(0.3, 0.6, 0.1))), tint, 0.86 - UV.y * 0.2) * vec3(1.10, 0.98, 0.84) * mix(0.68, 0.60, smoothstep(0.0, 0.12, tint.g - tint.r)) * mix(1.0, 1.35, UV.y) * mix(0.70, 1.25, n1) * mix(0.88, 1.12, n2); tint = mix(tint, tint * vec3(1.28, 1.08, 0.72), smoothstep(0.45, 0.75, n1 * 0.5 + n2 * 0.5) * 0.4); tint = mix(tint, vec3(dot(tint, vec3(0.33))) * vec3(1.04, 1.10, 0.72), 0.40 * (1.0 - UV.y));
	float far = smoothstep(8.0, 70.0, dist); vec3 c = vec3(0.0); vec3 q = vec3(0.5, 0.5, 0.9); float ao = 1.0;
	vec3 sward = tint * mix(vec3(1.0), vec3(1.14, 1.34, 0.74), smoothstep(20.0, 80.0, dist) * (1.0 - UV.y)); // past the last real blades the land keeps their colour
	lay(c, q, ao, 1.0, p, 0.0, 0.34, 0.12, sward, far, dx, dy);
	float leaf = smoothstep(0.40, 0.62, UV.x * 0.75 + e * 0.9); lay(c, q, ao, leaf, p, 1.0, 0.36, 0.55, tint, far, dx, dy);
	float rough = smoothstep(0.66, 0.80, n2 * 0.5 + n1 * 0.5) * 0.75; lay(c, q, ao, rough, p, 7.0, 0.30, 0.35, sward, far, dx, dy);
	float bare = smoothstep(0.66, 0.80, n1 * 0.55 + n2 * 0.45 + (n3 - 0.5) * 0.20) * 0.72 * (1.0 - UV.y) * (1.0 - UV.x * 0.7); lay(c, q, ao, bare, p, 4.0, 0.42, 0.45, tint * vec3(0.86, 0.78, 0.70), far, dx, dy); // trodden, muddy earth
	float sand = smoothstep(0.35, 0.65, UV.y + e * 0.5); lay(c, q, ao, sand, p, 2.0, 0.42, 0.25, tint, far, dx, dy);
	float mud = smoothstep(0.35, 0.65, UV2.x + e * 0.7); lay(c, q, ao, mud, p, 4.0, 0.40, 0.35, tint * vec3(0.8, 0.78, 0.76), far, dx, dy);
	float verge = smoothstep(0.35, 0.62, UV2.y + e * 0.9); lay(c, q, ao, verge, p, 4.0, 0.42, 0.45, tint * vec3(0.82, 0.80, 0.76), far, dx, dy);
	float steep = smoothstep(0.80, 0.70, N.y + (n2 - 0.5) * 0.18) * (1.0 - verge); vec2 rp = vec2(p.x * 0.8 + p.y * 0.6, -wp.y * 1.15); lay(c, q, ao, steep, rp, 3.0, 0.11, 0.35, tint, smoothstep(10.0, 160.0, dist), dFdx(rp), dFdy(rp));
	float low = texture(noise, p * 0.058 + 0.37).r * 0.62 + n2 * 0.38; float flat_ = smoothstep(0.97, 0.995, N.y); float pud = smoothstep(0.60, 0.645, low + (0.5 - ao) * 0.10) * flat_ * max(smoothstep(0.55, 1.0, wet), 0.62 * max(max(mud, verge), bare) * smoothstep(1.0, 0.0, UV.y)) * max(max(mud, verge), max(bare, 0.35)) * (1.0 - sand * 0.8); float damp = max(wet * 0.75, 0.55 * max(max(mud, verge), bare) * smoothstep(0.42, 0.60, low));
	c *= mix(1.0, 0.55, damp); float ro = mix(q.z, q.z * 0.5, damp * 0.8); c = mix(c, c * 0.4, pud); ro = mix(ro, 0.04, pud);
	vec2 b = (q.xy * 2.0 - 1.0) * mix(1.1, 0.25, smoothstep(6.0, 90.0, dist)) * (1.0 - pud); vec3 W = normalize(N + vec3(b.x, 0.0, -b.y)); NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz);
	c *= mix(1.0, 0.84, smoothstep(80.0, 700.0, dist)) * sh;
	ALBEDO = clamp(c, 0.0, 0.9); ROUGHNESS = clamp(ro, 0.03, 1.0); AO = mix(ao, 1.0, pud); AO_LIGHT_AFFECT = 0.35; SPECULAR = mix(0.25, 0.5, max(damp, pud));
}
