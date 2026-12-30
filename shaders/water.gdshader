shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D deep_tex : hint_depth_texture, filter_nearest, repeat_disable; uniform float rough_sea = 0.3; uniform float day = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { float t = TIME; return texture(noise, p * 0.011 + vec2(t * 0.004, t * 0.002)).r * 0.8 + texture(noise, p.yx * 0.037 - vec2(t * 0.008, -t * 0.006)).r * 0.34 + texture(noise, p * 0.16 + vec2(-t * 0.02, t * 0.024)).r * 0.12 + texture(noise, p.yx * vec2(0.55, 0.41) + vec2(t * 0.05, -t * 0.04)).r * 0.035; }
void fragment() {
	vec2 p = wp.xz; float dist = length(VERTEX); float e = 0.12 + dist * 0.004; float a = h(p); vec2 g = vec2(h(p + vec2(e, 0.0)) - a, h(p + vec2(0.0, e)) - a) / e * mix(0.55, 2.4, rough_sea) * mix(1.0, 0.22, smoothstep(12.0, 500.0, dist));
	vec3 W = normalize(vec3(-g.x, 1.0, -g.y)); NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	float z = texture(deep_tex, SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	#else
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	#endif
	float d = max(0.0, (length(q.xyz / q.w) - dist)) * clamp(abs(dot(normalize(VERTEX), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)) + 0.05, 0.05, 1.0);
	float foam = smoothstep(0.35, 0.0, d + (texture(noise, p * 0.31 + TIME * 0.01).r - 0.5) * 0.7) * 0.55; vec3 c = mix(vec3(0.045, 0.085, 0.075), vec3(0.008, 0.026, 0.034), smoothstep(0.0, 5.0, d));
	ALBEDO = mix(c, vec3(0.55, 0.58, 0.58), foam); ROUGHNESS = mix(mix(0.05, 0.16, smoothstep(50.0, 1200.0, dist)), 0.7, foam); SPECULAR = 0.5; ALPHA = clamp(smoothstep(0.0, 0.10, d) * (0.55 + smoothstep(0.0, 1.2, d) * 0.44), 0.0, 1.0);
}
