shader_type spatial;
// Old plaster over brick: it has come off in patches, more near the ground and round the damage, with soot and water stains.
uniform sampler2D br_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D br_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D br_a : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pl_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D pl_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D pl_a : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform vec3 tint : source_color = vec3(1.0); uniform float plaster = 1.0; uniform vec3 blast = vec3(2.25, 1.62, -2.3); uniform float br_s = 1.05; uniform float pl_s = 0.40;
varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; vec3 a = abs(NORMAL); if (a.x > a.y && a.x > a.z) { UV = vec2(VERTEX.z * -sign(NORMAL.x), -VERTEX.y); TANGENT = vec3(0.0, 0.0, -sign(NORMAL.x)); BINORMAL = vec3(0.0, 1.0, 0.0); } else if (a.z >= a.y) { UV = vec2(VERTEX.x * sign(NORMAL.z), -VERTEX.y); TANGENT = vec3(sign(NORMAL.z), 0.0, 0.0); BINORMAL = vec3(0.0, 1.0, 0.0); } else { UV = VERTEX.xz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); } }
void fragment() {
	float a = texture(noise, UV * 0.13).r; float b = texture(noise, UV * 0.55 + 0.3).r; float c = texture(noise, UV * 2.7).r; float f = texture(noise, UV * 9.0).r; float bd = length(op - blast);
	float h = a * 0.42 + b * 0.36 + c * 0.16 + f * 0.06; float lim = 0.315 + 0.16 * exp(-op.y * 1.9) + 0.50 * exp(-bd * 1.9); float d = (h - lim) * 22.0; float k = clamp(d, 0.0, 1.0) * plaster;
	vec3 bc = texture(br_d, UV * br_s).rgb * 0.88; vec3 pc = texture(pl_d, UV * pl_s).rgb * tint; vec3 col = mix(bc, pc, k); vec3 ba = texture(br_a, UV * br_s).rgb; vec3 pa = texture(pl_a, UV * pl_s).rgb; vec3 ar = mix(ba, pa, k); vec3 n = mix(texture(br_n, UV * br_s).xyz, texture(pl_n, UV * pl_s).xyz, k);
	float lip = smoothstep(0.0, 0.5, d) * smoothstep(1.6, 0.6, d) * plaster; col = mix(col, vec3(0.50, 0.46, 0.40), lip * 0.45); col *= mix(1.0, 0.55, smoothstep(-1.1, -0.05, d) * (1.0 - k) * plaster);
	float st = texture(noise, vec2(UV.x * 1.7, UV.y * 0.10)).r; float run = smoothstep(0.50, 0.74, st) * smoothstep(0.6, 3.0, op.y); col *= mix(vec3(1.0), vec3(0.52, 0.49, 0.43), run * 0.75);
	float foot = smoothstep(0.95, 0.05, op.y + (b - 0.5) * 0.9); col = mix(col, col * vec3(0.44, 0.38, 0.30), foot * 0.85); float soot = exp(-bd * 1.25) * smoothstep(0.25, 0.7, b + 0.15 * step(1.6, op.y)); col *= mix(1.0, 0.20, clamp(soot * 1.25, 0.0, 0.9));
	ALBEDO = col; ROUGHNESS = mix(ar.g, 0.62, foot * 0.5); AO = ar.r; AO_LIGHT_AFFECT = 0.3; vec2 sl = vec2(dFdx(clamp(d, 0.0, 1.0)), dFdy(clamp(d, 0.0, 1.0))); NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.3;
}
