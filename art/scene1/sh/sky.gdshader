shader_type sky;
render_mode use_half_res_pass;
// Real 3D clouds: every pixel walks through the cloud layer and works out how much sun gets that deep.
uniform sampler3D shape : repeat_enable, filter_linear_mipmap;
uniform sampler3D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.5, 0.4, -0.7);
uniform vec3 sun_col = vec3(1.0, 0.82, 0.62);
uniform float cover = 0.555;
uniform int steps = 72;
uniform float dense = 1.0;
uniform vec2 wind = vec2(0.0);
uniform vec3 zenith = vec3(0.10, 0.20, 0.40);
uniform vec3 horizon = vec3(0.46, 0.55, 0.66);
uniform vec3 shade = vec3(0.30, 0.36, 0.45);
const float LO = 1300.0; const float HI = 3300.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 air(vec3 d) {
	float h = max(d.y, 0.0); float s = max(dot(d, sun_dir), 0.0);
	vec3 c = mix(horizon, zenith, 1.0 - exp(-h * 4.2));
	c += sun_col * (pow(s, 6.0) * 0.12 + pow(s, 48.0) * 0.16 + pow(s, 700.0) * 0.6) * mix(1.0, 0.75, h);
	return mix(c, c * 0.35 + horizon * 0.1, smoothstep(0.0, -0.25, d.y));
}
float dens(vec3 p, bool fine) {
	float h = (p.y - LO) / (HI - LO); if (h < 0.0 || h > 1.0) return 0.0;
	vec2 w = (p.xz + wind) * 0.000038; float wx = texture(weather, w).r; float big = texture(weather, w * 0.31 + 0.37).r;
	float c = clamp(cover + (wx - 0.5) * 1.5 + (big - 0.5) * 0.9, 0.0, 1.0);
	c *= mix(0.12, 1.0, smoothstep(250.0, 1500.0, length(p.xz - sun_dir.xz / max(sun_dir.y, 0.1) * p.y) + (wx - 0.5) * 1400.0)); // the sun always finds a gap
	float top = mix(0.35, 1.0, wx); float prof = smoothstep(0.0, 0.07, h) * smoothstep(top, top * 0.45, h);
	vec3 q = (p + vec3(wind.x, 0.0, wind.y)) * 0.000235; float n = textureLod(shape, q, 0.0).r * 0.72 + textureLod(shape, q * 2.7 + 0.3, 0.0).r * 0.28;
	float d = smoothstep(1.0 - c * prof, 1.0 - c * prof + 0.30, n); if (d <= 0.0) return 0.0;
	if (fine) { float e = textureLod(detail, q * 7.1, 0.0).r * 0.62 + textureLod(detail, q * 17.0, 0.0).r * 0.38; d = clamp(d - e * mix(0.62, 0.30, h) * (1.0 - d), 0.0, 1.0); }
	return d * dense * mix(0.55, 1.25, h);
}
float hg(float c, float g) { return (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * c, 1.5) * 0.0796; }
vec4 clouds(vec3 d, float jit, int count) {
	if (d.y < 0.012) return vec4(0.0);
	float k = 1.0 / (d.y + 0.035 * exp(-d.y * 9.0)); float t0 = LO * k; float t1 = min(HI * k, t0 + 14000.0); float dt = (t1 - t0) / float(count); float t = t0 + dt * jit;
	float c = dot(d, sun_dir); float ph = mix(hg(c, 0.78), hg(c, -0.18), 0.45) * 7.0 + 0.55; ph = ph / (1.0 + ph * 0.28) * 1.25; vec3 L = vec3(0.0); float T = 1.0; float far = 0.0; float fw = 0.0;
	for (int i = 0; i < count; i++) {
		vec3 p = vec3(d.x * t, LO + (HI - LO) * (t - t0) / max(HI * k - t0, 1.0), d.z * t); float s = dens(p, true);
		if (s > 0.004) {
			float o = 0.0; float l = 60.0; vec3 q = p; for (int j = 0; j < 5; j++) { q += sun_dir * l; o += dens(q, j < 2) * l; l *= 1.75; }
			float beer = max(exp(-o * 0.0068), exp(-o * 0.0014) * 0.26); float powder = 1.0 - exp(-s * 9.0) * 0.55; float h = (p.y - LO) / (HI - LO);
			vec3 col = sun_col * 2.9 * beer * powder * ph + mix(shade * mix(0.24, 0.95, smoothstep(0.75, 0.10, s)), vec3(0.50, 0.60, 0.76) * 0.72, h * h); float a = 1.0 - exp(-s * dt * 0.0062);
			L += T * a * col; far += T * a * t; fw += T * a; T *= 1.0 - a; if (T < 0.015) break;
		}
		t += dt;
	}
	float a = 1.0 - T; if (a < 0.001) return vec4(0.0); far /= max(fw, 0.0001); L /= a;
	L = mix(L, air(d), 1.0 - exp(-far * 0.000040)); a *= smoothstep(0.012, 0.055, d.y); return vec4(L, a);
}
void sky() {
	if (AT_CUBEMAP_PASS) { vec4 c = clouds(EYEDIR, 0.5, 14); COLOR = mix(air(EYEDIR), c.rgb, c.a); }
	else if (AT_HALF_RES_PASS) { vec4 c = clouds(EYEDIR, hash(FRAGCOORD.xy + vec2(0.7)), steps); COLOR = c.rgb; ALPHA = c.a; }
	else {
		vec3 c = air(EYEDIR); float s = dot(EYEDIR, sun_dir); vec4 cl = HALF_RES_COLOR;
		if (EYEDIR.y > 0.02) { vec2 q = EYEDIR.xz / (EYEDIR.y + 0.12); float ci = texture(weather, q * vec2(0.05, 0.16) + 0.2).r * texture(weather, q * vec2(0.21, 0.55)).r; c = mix(c, vec3(0.86, 0.89, 0.94) + sun_col * 0.25, smoothstep(0.24, 0.62, ci) * 0.42 * smoothstep(0.02, 0.22, EYEDIR.y)); }
		c += sun_col * smoothstep(0.99990, 0.99997, s) * 60.0;
		c = mix(c, cl.rgb, cl.a); c += sun_col * (pow(max(s, 0.0), 420.0) * 1.1 + pow(max(s, 0.0), 40.0) * 0.10) * (1.0 - cl.a * 0.8); COLOR = c;
	}
}
