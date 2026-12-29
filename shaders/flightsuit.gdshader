shader_type spatial;
render_mode cull_disabled;
// The pilot's own sleeves: woven cloth in their military's colours.
uniform vec3 camo : source_color = vec3(0.3); uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec2 q = vec2(atan(op.z, op.x) * 0.055, op.y); float a = texture(noise, q * 1.7).r; float b = texture(noise, q * 3.1 + 0.4).r; float c = texture(noise, q * 14.0).r;
	vec3 col = mix(camo * 0.62, camo * 0.34, smoothstep(0.49, 0.53, a)); col = mix(col, camo * 0.85 + vec3(0.03, 0.025, 0.015), smoothstep(0.56, 0.60, b)); col = mix(col, vec3(0.045, 0.042, 0.036), smoothstep(0.62, 0.66, texture(noise, q * 2.3 + 0.7).r));
	vec2 w = q * 1500.0; float px = max(fwidth(w.x), fwidth(w.y)); float weave = sin(w.x) * sin(w.y) * clamp(1.0 - px * 0.6, 0.0, 1.0); col *= 0.90 + 0.12 * weave + (c - 0.5) * 0.25;
	float hem = smoothstep(0.0012, 0.0, abs(op.y - 0.021)) + smoothstep(0.0012, 0.0, abs(op.y - 0.004)); col *= 1.0 - 0.4 * clamp(hem, 0.0, 1.0);
	ALBEDO = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, 0.62) * 0.62; ROUGHNESS = 0.92; SPECULAR = 0.2;
}
