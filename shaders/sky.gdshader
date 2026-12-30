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
uniform vec2 eye = vec2(0.0);  // the clouds slide past when you fly
uniform vec3 zenith = vec3(0.10, 0.20, 0.40);
uniform vec3 horizon = vec3(0.46, 0.55, 0.66);
uniform vec3 shade = vec3(0.30, 0.36, 0.45);
uniform vec3 lift = vec3(0.36, 0.43, 0.55); // the blue light on top of the clouds
uniform float gap = 1.0;    // 1: the sun always finds a gap, 0: closed cover
uniform float high = 0.42;  // thin cloud far above
uniform float stars = 0.0;
uniform float disc = 60.0;
uniform float tick = 0.0;
uniform float grain = 1.0;
uniform bool full = false; // clouds at full size, one ray for every pixel of the screen
uniform bool direct = false; // the simple renderer cannot draw the clouds at half size
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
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
	p.xz += eye; vec2 w = (p.xz + wind) * 0.000038; float wx = texture(weather, w).r; float big = texture(weather, w * 0.31 + 0.37).r;
	float c = clamp(cover + (wx - 0.5) * 1.5 + (big - 0.5) * 0.9, 0.0, 1.0);
	c *= mix(1.0, mix(0.12, 1.0, smoothstep(250.0, 1500.0, length(p.xz - eye - sun_dir.xz / max(sun_dir.y, 0.1) * p.y) + (wx - 0.5) * 1400.0)), gap); // the sun always finds a gap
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
			vec3 col = sun_col * 2.9 * beer * powder * ph + mix(shade * mix(0.24, 0.95, smoothstep(0.75, 0.10, s)), lift, h * h); float a = 1.0 - exp(-s * dt * 0.0062);
			L += T * a * col; far += T * a * t; fw += T * a; T *= 1.0 - a; if (T < 0.015) break;
		}
		t += dt;
	}
	float a = 1.0 - T; if (a < 0.001) return vec4(0.0); far /= max(fw, 0.0001); L /= a;
	L = mix(L, air(d), 1.0 - exp(-far * 0.000040)); a *= smoothstep(0.012, 0.055, d.y); return vec4(L, a);
}
// Blue mountains far beyond the edge of the land.
float r1(float x, float o, float per) { float i = floor(x); float f = x - i; f = f * f * (3.0 - 2.0 * f); return mix(hash(vec2(mod(i, per), o)), hash(vec2(mod(i + 1.0, per), o)), f); }
float ridge(float a, float n, float o) { // sharp peaks, broken up finer and finer; it meets itself after a full turn
	float h = r1(a * n, o, n) * 0.50 + (1.0 - abs(r1(a * n * 3.0, o + 1.0, n * 3.0) * 2.0 - 1.0)) * 0.30 + (1.0 - abs(r1(a * n * 8.0, o + 2.0, n * 8.0) * 2.0 - 1.0)) * 0.13;
	return h + (1.0 - abs(r1(a * n * 21.0, o + 3.0, n * 21.0) * 2.0 - 1.0)) * 0.05 + r1(a * n * 60.0, o + 4.0, n * 60.0) * 0.02; }
vec3 hills(vec3 c, vec3 d, float eye_h) {
	d.y += clamp(eye_h, 0.0, 2500.0) / 5200.0; // the higher you fly, the lower they stand
	if (d.y > 0.20 || d.y < -0.1) return c;
	float a = atan(d.z, d.x) / 6.2831853 + 0.5;
	for (int i = 0; i < 2; i++) {
		float n = i == 0 ? 11.0 : 17.0; float o = i == 0 ? 3.0 : 13.0; float s = i == 0 ? 0.215 : 0.115; float b = i == 0 ? -0.034 : -0.018; float h = ridge(a, n, o) * s + b;
		float in_ = smoothstep(h + 0.0008, h - 0.0008, d.y); if (in_ <= 0.0) continue;
		float q = a + (h - d.y) * 0.16 * (r1(a * n * 8.0, o + 2.0, n * 8.0) - 0.5); float e = 0.0009; float side = (ridge(q + e, n, o) - ridge(q - e, n, o)) * 9.0 * (sun_dir.z * d.x - sun_dir.x * d.z); // which side of each spur the sun is on
		float rough = textureLod(noise, vec2(a * 37.0, d.y * 13.0 + o * 0.1), 1.0).r - 0.5; float lit = clamp(0.45 - side * 0.5 + rough * 0.55, 0.0, 1.0);
		vec3 rock = mix(shade * 0.40, sun_col * 0.34 + shade * 0.35, lit); float snow = i == 0 ? smoothstep(0.086, 0.104, d.y + rough * 0.022) : 0.0; rock = mix(rock, sun_col * 0.75 * lit + shade * 0.60, snow * 0.85);
		float haze = mix(i == 0 ? 0.40 : 0.32, 1.0, smoothstep(i == 0 ? 0.060 : 0.036, -0.006, d.y)); c = mix(c, mix(rock, horizon, haze), in_);
	}
	return c;
}
void sky() {
	if (AT_CUBEMAP_PASS) { vec4 c = clouds(EYEDIR, 0.5, 14); COLOR = hills(mix(air(EYEDIR), c.rgb, c.a), EYEDIR, POSITION.y); }
	else if (AT_HALF_RES_PASS) { if (full) { COLOR = vec3(0.0); ALPHA = 0.0; } else { vec4 c = clouds(EYEDIR, 0.5 + (fract(hash(FRAGCOORD.xy + vec2(0.7)) + tick * 0.618) - 0.5) * grain, steps); COLOR = c.rgb; ALPHA = c.a; } }
	else {
		vec3 c = air(EYEDIR); float s = dot(EYEDIR, sun_dir); vec4 cl = direct ? clouds(EYEDIR, hash(FRAGCOORD.xy), 14) : (full ? clouds(EYEDIR, 0.5 + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * grain, steps) : HALF_RES_COLOR);
		if (stars > 0.01 && EYEDIR.y > 0.0) { vec2 g = vec2(atan(EYEDIR.z, EYEDIR.x) * 95.0, asin(EYEDIR.y) * 95.0); vec2 id = floor(g); float hs = hash(id); vec2 o = vec2(hash(id + 7.1), hash(id + 3.7)) * 0.7 + 0.15; float d = length((g - id - o) * vec2(cos(asin(EYEDIR.y)), 1.0)); c += vec3(0.8, 0.88, 1.0) * step(0.80, hs) * smoothstep(0.11, 0.0, d) * stars * pow(hash(id + 1.3), 3.0) * 0.9 * smoothstep(0.0, 0.2, EYEDIR.y); }
		if (EYEDIR.y > 0.02) { vec2 q = EYEDIR.xz / (EYEDIR.y + 0.12); float ci = texture(weather, q * vec2(0.05, 0.16) + 0.2).r * texture(weather, q * vec2(0.21, 0.55)).r; c = mix(c, lift * 1.7 + sun_col * 0.25, smoothstep(0.24, 0.62, ci) * high * smoothstep(0.02, 0.22, EYEDIR.y)); }
		c += sun_col * smoothstep(0.99990, 0.99997, s) * disc;
		c = mix(c, cl.rgb, cl.a); c += sun_col * (pow(max(s, 0.0), 420.0) * 1.1 + pow(max(s, 0.0), 40.0) * 0.10) * (1.0 - cl.a * 0.8); COLOR = hills(c, EYEDIR, POSITION.y);
	}
}
