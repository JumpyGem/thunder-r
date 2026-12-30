shader_type spatial;
// Rocks and bark.
uniform sampler2DArray col : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2DArray nra : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 mean[16]; uniform float wet = 0.0;
uniform int layer = 3; uniform bool mapped = false; uniform bool birch = false; uniform float size = 0.32; uniform vec3 tint = vec3(1.0);
varying vec3 op; varying vec3 on; varying float v;
void vertex() { op = VERTEX; on = NORMAL; v = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 43758.5); }
void fragment() {
	vec3 c; vec4 q; vec3 n = normalize(on); float l = float(layer);
	if (mapped) { c = texture(col, vec3(UV, l)).rgb; q = texture(nra, vec3(UV, l)); if (birch) { float g = dot(c, vec3(0.34)) / dot(mean[layer], vec3(0.34)); float scar = smoothstep(0.60, 0.70, texture(noise, vec2(UV.x * 0.35, op.y * 0.9)).r); c = vec3(0.50, 0.48, 0.44) * mix(0.75, 1.1, clamp(g, 0.0, 1.0)) * mix(1.0, 0.13, scar) * mix(0.30, 1.0, smoothstep(0.1, 1.6, op.y)); } vec2 b = q.xy * 2.0 - 1.0; vec3 S = normalize(cross(vec3(0.05, 1.0, 0.0), n)); n = normalize(n + S * b.x + vec3(0.0, 1.0, 0.0) * b.y); }
	else { vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z; vec3 p = op * size + v * 3.0; c = texture(col, vec3(p.zy, l)).rgb * w.x + texture(col, vec3(p.xz, l)).rgb * w.y + texture(col, vec3(p.xy, l)).rgb * w.z; q = texture(nra, vec3(p.zy, l)) * w.x + texture(nra, vec3(p.xz, l)) * w.y + texture(nra, vec3(p.xy, l)) * w.z; vec2 b = q.xy * 2.0 - 1.0; n = normalize(n + vec3(b.x, b.y, -b.x) * 0.7);
		c = mix(vec3(dot(c, vec3(0.33))), c, 0.30);
		float moss = smoothstep(0.72, 0.95, n.y + (texture(noise, op.xz * 0.21 + v).r - 0.5) * 0.9); c = mix(c, vec3(0.060, 0.075, 0.028) * (0.5 + dot(c, vec3(1.2))), moss * 0.7 * step(layer == 3 ? COLOR.r : 9.0, 1.05)); }
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz); ALBEDO = clamp(c * tint * COLOR.rgb * mix(0.8, 1.15, v), 0.0, 0.9); ROUGHNESS = clamp(q.z, 0.3, 1.0); AO = q.a; SPECULAR = 0.3;
}
