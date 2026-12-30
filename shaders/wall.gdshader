shader_type spatial;
// Buildings and everything that stands about: plaster, brick, concrete, wood, slates and iron, picked from the colour a part was drawn in.
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2DArray nra : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 mean[16]; uniform float wet = 0.0; uniform float roof = -1000.0; // rain and puddles stay above this height: floors indoors are dry
varying vec3 op; varying flat vec3 on; varying vec3 soft; varying vec3 wp; varying flat vec2 home;
void vertex() { home = MODEL_MATRIX[3].xz; op = VERTEX; on = NORMAL; soft = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = COLOR.rgb; vec3 n = normalize(on); float up = abs(n.y); float dist = length(VERTEX);
	float mx = max(v.r, max(v.g, v.b)); float mn = min(v.r, min(v.g, v.b)); float sat = (mx - mn) / max(mx, 0.01); float lum = dot(v, vec3(0.33));
	vec3 tu = up > 0.98 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n)); vec3 tv = cross(n, tu); vec2 p = vec2(dot(op, tu), -dot(op, tv));
	bool warm = v.r > v.g * 1.02 && v.g > v.b * 1.04; int l = 8; float s = 0.42; float k = 0.75; float metal = 0.0;
	bool open_air = COLOR.a > 0.945 && COLOR.a < 0.975; bool cloth = COLOR.a > 0.915 && COLOR.a < 0.945; bool built = roof > -100.0;
	bool steel = COLOR.a > 0.902 && COLOR.a < 0.915; if (steel) { l = 10; s = 0.36; k = 0.12; }
	else if (built && !open_air && v.r > v.g * 1.45 && v.g > v.b * 1.02 && lum < 0.45) { l = up > 0.9 ? 13 : 12; s = 0.55; k = 0.85; } // red wood
	else if (built && !open_air && sat > 0.42 && lum > 0.12 && !(warm && lum < 0.5)) k = 0.35; // painted signs, awnings and cloth
	else if (sat > 0.42 && v.r > v.g * 1.45 && v.r < v.g * 2.6 && up < 0.3) { l = 9; s = 0.55; k = 0.9; }
	else if (warm && (v.r - v.b) / max(v.r, 0.01) > 0.30 && lum < 0.64) { l = up > 0.9 ? 13 : 12; s = 0.55; k = 0.85; }
	else if (up > 0.25 && up < 0.97 && lum < 0.62) { l = 11; s = 0.50; k = 0.95; }
	else if (sat < 0.12 && lum < 0.72) { l = 10; s = 0.36; k = 0.85; }
	else if (up > 0.9) { l = 10; s = 0.36; k = 0.7; }
	bool tar = up > 0.97 && sat < 0.16 && lum < 0.40 && op.y > roof; if (tar) { l = 6; s = 0.30; k = 1.0; }
	if (roof > 100.0 && (l == 12 || l == 13)) s = 1.5;
	vec3 t = texture(col, vec3(p * s, float(l))).rgb; vec4 q = texture(nra, vec3(p * s, float(l))); vec3 r = min(t / mean[l], vec3(2.5));
	float g1 = texture(noise, wp.xz * 0.017 + wp.y * 0.013).r; float g2 = texture(noise, vec2(p.x * 0.55, p.y * 0.06)).r; float grime = up < 0.5 ? smoothstep(0.42, 0.72, g2) * 0.35 : smoothstep(0.45, 0.7, g1) * 0.25; if ((built || open_air) && up < 0.5) grime *= open_air ? 0.25 : 0.10;
	vec3 base = pow(v, vec3(2.0)); base = mix(vec3(dot(base, vec3(0.33))), base, 0.80) * 0.74; if (tar) base = vec3(0.062, 0.063, 0.065) * (0.75 + lum); if (open_air && l == 8) base *= 1.18; if (built && !open_air) base = mix(vec3(dot(v, vec3(0.33))), v, 0.85) * sqrt(max(v, vec3(0.0))) * 0.92; if (built && k < 0.4) { base = pow(v, vec3(2.2)) * 0.55; if (roof > 100.0) base = mix(vec3(dot(base, vec3(0.33))), base, 0.55) * 0.75; } if (l == 9 && built) base = mix(vec3(dot(base, vec3(0.33))), base, 0.62) * vec3(1.05, 0.98, 0.92); vec3 c = base * mix(vec3(1.0), r, k) * mix(0.80, 1.12, g1) * (1.0 - grime * vec3(0.9, 1.0, 1.15));
	if (open_air) { // the weather side: plaster has come off the brick in patches, more on some houses and near the ground, and rain has left streaks
		float age = fract(sin(dot(floor(home), vec2(12.9898, 78.233))) * 43758.5453); vec2 u = p + home * 0.37; float a = texture(noise, u * 0.13).r; float b = texture(noise, u * 0.55 + 0.3).r;
		if (l == 8) { float h = a * 0.50 + b * 0.32 + texture(noise, u * 2.7).r * 0.12 + texture(noise, u * 9.0).r * 0.06; float d = (h - mix(0.225, 0.325, age * age) - 0.13 * exp(-max(op.y, 0.0) * 1.9)) * 22.0; float on_ = clamp(d, 0.0, 1.0);
			vec3 bc = texture(col, vec3(p * 0.55, 9.0)).rgb; bc = mix(vec3(dot(bc, vec3(0.33))), bc, 0.8) * 0.80; vec4 bq = texture(nra, vec3(p * 0.55, 9.0)); c = mix(bc, c, on_); q = mix(bq, q, on_);
			c = mix(c, vec3(0.42, 0.385, 0.33), smoothstep(0.0, 0.5, d) * smoothstep(1.6, 0.6, d) * 0.45); c *= mix(1.0, 0.72, smoothstep(-0.9, -0.05, d) * (1.0 - on_)); }
		float run = smoothstep(0.56, 0.80, texture(noise, vec2(u.x * 0.9, u.y * 0.07)).r) * smoothstep(0.42, 0.62, texture(noise, u * 0.06 + 0.7).r) * smoothstep(0.4, 2.6, op.y) * mix(0.30, 0.65, age); c *= mix(0.86, 1.08, a); c *= mix(vec3(1.0), vec3(0.52, 0.49, 0.43), run);
		float foot = smoothstep(0.95, 0.05, op.y + (b - 0.5) * 0.9); c *= mix(vec3(1.0), vec3(0.46, 0.40, 0.32), foot * mix(0.55, 0.9, age)); }
	if (cloth) { vec2 g = p * 46.0; float over = mod(floor(g.x) + floor(g.y), 2.0); float th = abs(sin(3.14159 * (over > 0.5 ? g.y : g.x))); float near = smoothstep(9.0, 2.5, dist); c = pow(v, vec3(2.0)) * vec3(0.70, 0.68, 0.62) * mix(0.80, mix(0.50, 1.05, th), near) * mix(0.70, 1.12, g1) * mix(0.62, 1.0, smoothstep(0.0, 0.5, op.y)); q.z = 0.95; q.xy = vec2(0.5); }
	bool slabs = up > 0.97 && abs(v.r - 0.647) < 0.012 && abs(v.b - 0.592) < 0.012; // the pavements
	if (slabs) { vec2 g = wp.xz / vec2(0.90, 0.60); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 f = abs(fract(g) - 0.5); float one = fract(sin(dot(floor(g), vec2(12.9, 78.2))) * 43758.5); float near = smoothstep(45.0, 12.0, dist);
		float gap = max(smoothstep(0.484, 0.494, f.x), smoothstep(0.476, 0.490, f.y)) * near; float moss = texture(noise, wp.xz * 0.21).r; c *= mix(0.62, 0.80, one * near + 0.5 * (1.0 - near)) * mix(vec3(1.0), vec3(0.74, 0.70, 0.60), smoothstep(0.45, 0.72, moss)); c = mix(c, vec3(0.045, 0.048, 0.030), gap * 0.85); }
	if (steel) { float rust = smoothstep(0.62, 0.74, texture(noise, p * 0.83 + home * 0.11).r * 0.62 + texture(noise, p * 4.1).r * 0.38); c = mix(pow(v, vec3(2.0)) * mix(0.72, 1.0, g1), vec3(0.16, 0.075, 0.035), rust * 0.75); q.xy = vec2(0.5); q.z = mix(0.46, 0.9, rust); }
	float rain = wet * step(0.5, n.y) * step(roof, op.y); c *= mix(1.0, 0.6, rain); float ro = mix(q.z, q.z * 0.45, rain);
	float pud = 0.0; if (tar) { float n2 = texture(noise, wp.xz * 0.13).r; float low = texture(noise, wp.xz * 0.058 + 0.37).r * 0.62 + n2 * 0.38; float soak = smoothstep(0.55, 1.0, wet); pud = smoothstep(mix(0.660, 0.585, soak), mix(0.720, 0.635, soak), mix(texture(noise, wp.xz * 0.031 + 0.37).r * 0.86 + n2 * 0.14, low, soak) + (0.5 - q.a) * 0.06);
		float dust = smoothstep(0.56, 0.78, n2 * 0.6 + g1 * 0.4) * 0.35; c = mix(c, texture(col, vec3(p * 0.40, 5.0)).rgb / mean[5] * vec3(0.150, 0.118, 0.084), dust); float damp = smoothstep(0.52, 0.66, low) * 0.62 * (1.0 - rain); c *= mix(1.0, 0.52, damp); ro = mix(ro, ro * 0.40, damp); c *= mix(1.0, 0.45, pud); ro = mix(ro, 0.04, pud); }
	vec2 b = (1.0 - pud) * (q.xy * 2.0 - 1.0) * k * smoothstep(70.0, 8.0, dist); vec3 W = normalize((cloth ? normalize(soft) : n) + tu * b.x + tv * b.y); NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(W, 0.0)).xyz);
	ALBEDO = clamp(c, 0.0, 0.88); ROUGHNESS = clamp(ro, 0.05, 1.0); AO = mix(1.0, q.a, k); AO_LIGHT_AFFECT = 0.3; SPECULAR = steel ? 0.6 : 0.35;
	if (COLOR.a < 0.9) { ALBEDO = pow(v, vec3(1.5)); EMISSION = ALBEDO * 1.6; }
}
