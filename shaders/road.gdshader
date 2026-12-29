shader_type spatial;
// Worn tarmac, painted lines, dirt tracks and muddy gravel verges. Which one it is comes from the colour the road was drawn in.
// COLOR.a says how far across we are: 0.02..0.58 from one edge of the road to the other, 0.62..0.90 out over the verge, 1 where nobody said.
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2DArray nra : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 mean[16]; uniform float wet = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 p = wp.xz; vec3 v = COLOR.rgb; float dist = length(VERTEX); float lum = dot(v, vec3(0.33)); float paint = smoothstep(0.42, 0.50, lum) * step(0.3, v.r - v.b + step(0.7, v.b)); float dirt = (1.0 - paint) * smoothstep(0.08, 0.14, v.r - v.b);
	float n1 = texture(noise, p * 0.019).r; float n2 = texture(noise, p * 0.13).r; float n3 = texture(noise, p * 0.9).r; float l = dirt > 0.5 ? (COLOR.a > 0.60 && COLOR.a < 0.95 ? 4.0 : 5.0) : 6.0; float s = dirt > 0.5 ? 0.40 : 0.30;
	float A = COLOR.a; bool verge = A > 0.60 && A < 0.95; bool across = A < 0.60; float hw = dirt > 0.5 ? 3.2 : (lum < 0.265 ? 7.5 : 6.0); float m = abs(A - 0.30) / 0.28 * hw; float ragged = (n2 - 0.5) * 0.9 + (n3 - 0.5) * 0.5;
	if (verge) { float o = (A - 0.62) / 0.28; if (o + ragged * 0.75 > 0.80) discard; }
	vec3 t = texture(col, vec3(p * s, l)).rgb; vec4 n = texture(nra, vec3(p * s, l)); vec3 f = texture(col, vec3(p.yx * s * 0.17 + 0.2, l)).rgb; vec3 r = mix(t, t * 0.5 + f * 0.5, smoothstep(8.0, 60.0, dist)) / mean[int(l)]; if (dirt > 0.5) r = mix(vec3(dot(r, vec3(0.4, 0.45, 0.15))), r, 0.35);
	vec3 base = dirt > 0.5 ? pow(v, vec3(2.2)) * 1.05 : vec3(0.062, 0.063, 0.065) * (0.75 + lum); vec3 c = r * base * mix(0.70, 1.30, n1) * mix(0.88, 1.10, n2);
	float patch_ = smoothstep(0.66, 0.68, texture(noise, floor(p * 0.16) * 0.137).r) * (1.0 - dirt); c *= mix(1.0, 0.72, patch_); // mended squares
	if (paint > 0.0) { float worn = smoothstep(0.30, 0.52, n3 * 0.55 + n2 * 0.35 + n.a * 0.18); c = mix(texture(col, vec3(p * 0.30, 6.0)).rgb * 0.8, pow(v, vec3(2.2)) * 0.50 * mix(0.75, 1.0, n2), worn * 0.88); }
	if (across && dirt < 0.5) { // mud carried on from the verge, and darker lanes where the wheels run
		float e = hw - m; float mud = smoothstep(0.80, 0.02, e + ragged * 0.8) * 0.85; float track = smoothstep(0.42, 0.10, abs(abs(m - hw * 0.5) - 0.85)) * (0.35 + n1 * 0.5); c *= mix(1.0, 0.80, track * (1.0 - paint));
		vec3 md = texture(col, vec3(p * 0.40, 5.0)).rgb / mean[5]; md = mix(vec3(dot(md, vec3(0.4, 0.45, 0.15))), md, 0.35) * vec3(0.150, 0.112, 0.076) * mix(0.75, 1.2, n1); mud = max(mud, smoothstep(0.60, 0.80, n2 * 0.6 + n1 * 0.4) * 0.30) * (1.0 - paint * 0.65); c = mix(c, md, mud); n = mix(n, texture(nra, vec3(p * 0.40, 5.0)), mud); }
	float low = texture(noise, p * 0.058 + 0.37).r * 0.62 + n2 * 0.38; float pud = smoothstep(mix(0.660, 0.585, smoothstep(0.55, 1.0, wet)), mix(0.720, 0.635, smoothstep(0.55, 1.0, wet)), mix(texture(noise, p * 0.031 + 0.37).r * 0.86 + n2 * 0.14, low, smoothstep(0.55, 1.0, wet)) + (0.5 - n.a) * 0.06); float damp = max(wet * 0.85, smoothstep(0.52, 0.66, low) * 0.62); // the last rain never quite dries in the low spots
	c *= mix(1.0, 0.52, damp); float ro = mix(n.z, n.z * 0.40, damp); c = mix(c, c * 0.45, pud); ro = mix(ro, 0.04, pud);
	vec2 b = (n.xy * 2.0 - 1.0) * mix(1.0, 0.15, smoothstep(5.0, 60.0, dist)) * (1.0 - pud); vec3 W = normalize(normalize(wn) + vec3(b.x, 0.0, -b.y)); NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz);
	ALBEDO = clamp(c, 0.0, 0.9); ROUGHNESS = clamp(ro, 0.03, 1.0); AO = mix(n.a, 1.0, pud); AO_LIGHT_AFFECT = 0.3; SPECULAR = mix(0.35, 0.5, damp);
}
