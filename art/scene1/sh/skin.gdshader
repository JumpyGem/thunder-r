shader_type spatial;
// Any painted or plain surface, with dust, mud splashes, scratches and grime added by where it is on the object.
uniform vec3 base : source_color = vec3(0.3); uniform float rough = 0.5; uniform float metal = 0.0; uniform float coat = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D mud_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D mud_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float mud = 0.0; uniform float mud_h = 0.9; uniform float dust = 0.3; uniform float wear = 0.0; uniform float grain = 0.0; uniform vec3 under : source_color = vec3(0.32, 0.31, 0.30); uniform vec3 off = vec3(0.0);
varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX + off; on = NORMAL; }
float tri(vec3 p, vec3 w) { return texture(noise, p.zy).r * w.x + texture(noise, p.xz).r * w.y + texture(noise, p.xy).r * w.z; }
vec3 tric(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
void fragment() {
	vec3 w = pow(abs(normalize(on)), vec3(4.0)); w /= w.x + w.y + w.z; float a = tri(op * 0.55, w); float b = tri(op * 2.3 + 0.3, w); float c = tri(op * 9.0 + 0.7, w); float f = tri(op * 31.0, w);
	vec3 col = base * mix(0.90, 1.08, a) * mix(1.0, mix(0.8, 1.2, f), grain); float ro = rough + (b - 0.5) * 0.12 + (c - 0.5) * 0.06; float me = metal; float ct = coat;
	vec3 e = fwidth(normalize(NORMAL)); float curve = clamp(length(e) / max(length(fwidth(VERTEX)), 0.0001) * 0.010, 0.0, 1.0);
	float sc = smoothstep(0.70, 0.76, texture(noise, vec2(op.z * 0.9 + op.x * 3.0, op.y * 14.0)).r * 0.6 + c * 0.4) * 0.35; float wr = clamp((curve * smoothstep(0.42, 0.62, b * 0.6 + c * 0.4) + sc * smoothstep(0.5, 0.7, a)) * wear, 0.0, 1.0); col = mix(col, under, wr); me = mix(me, 0.6, wr); ro = mix(ro, 0.48, wr); ct *= 1.0 - wr;
	float up = clamp(on.y, 0.0, 1.0); float ds = clamp(dust * (0.06 + 0.60 * up + 0.42 * smoothstep(1.4, 0.3, op.y)) * mix(0.45, 1.25, a * 0.5 + b * 0.5), 0.0, 1.0); vec3 dc = vec3(0.20, 0.180, 0.150); col = mix(col, dc, ds * 0.50); ro = mix(ro, 0.92, ds * 0.75); ct *= 1.0 - ds;
	float hh = op.y / mud_h; float spl = smoothstep(0.50, 0.66, c * 0.45 + b * 0.40 + a * 0.15 + (0.62 - hh) * 0.55); float m = clamp(spl * mud * smoothstep(1.35, 0.7, hh), 0.0, 1.0);
	vec3 mc = tric(mud_d, op * 0.9, w); mc = mix(vec3(dot(mc, vec3(0.35, 0.5, 0.15))), mc, 0.22) * vec3(0.98, 0.82, 0.64) * mix(0.55, 1.15, f); col = mix(col, mc * 0.85, m); ro = mix(ro, 0.74, m); me = mix(me, 0.0, m); ct *= 1.0 - m;
	ALBEDO = col; ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = me * (1.0 - ds * 0.7); CLEARCOAT = ct; CLEARCOAT_ROUGHNESS = 0.08; SPECULAR = 0.5;
	float bh = (c * 0.5 + f * 0.5) * 0.0010 * m + f * grain * 0.0004; vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1); vec3 g = sign(det) * (dFdx(bh) * r1 + dFdy(bh) * r2); NORMAL = normalize(abs(det) * NORMAL - g);
}
