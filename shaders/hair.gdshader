shader_type spatial;
render_mode cull_disabled;
// Strips and tubes of hair. Vertex colour: how light this strip is, how far along the hair, solid tube.
uniform sampler2D tex : filter_linear_mipmap_anisotropic; uniform vec3 hair : source_color = vec3(0.1, 0.06, 0.04); uniform float top = 9.0; uniform float wide = 0.0; uniform vec3 swing = vec3(0.0); varying vec3 at; varying vec3 up_v;
void vertex() { at = VERTEX; float hang = smoothstep(-0.15, -0.45, VERTEX.y) * COLOR.g; VERTEX += swing * hang; VERTEX.x *= 1.0 + 0.07 * wide * smoothstep(-0.26, -0.20, VERTEX.y); up_v = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
void fragment() {
	if (at.y - at.z * 0.12 > top) discard;
	vec4 t = texture(tex, UV); vec2 q = UV * vec2(textureSize(tex, 0)); float lod = max(0.0, 0.5 * log2(max(dot(dFdx(q), dFdx(q)), dot(dFdy(q), dFdy(q)))));
	ALPHA = COLOR.b > 0.5 ? 1.0 : clamp(t.g * (1.0 + lod * 0.45), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	{ float strand = fract(sin(floor(UV.x * 160.0) * 12.9898) * 43758.5453); if (COLOR.b <= 0.5) ALPHA *= smoothstep(0.0, 0.05 + strand * 0.22, COLOR.g + 0.02); } // hairs start one by one, not in a straight cut
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL); if (dot(n, VIEW) < 0.0) n = normalize(n - VIEW * dot(n, VIEW) * 1.6);
	float k = mix(0.55, 1.25, t.r) * mix(0.75, 1.2, COLOR.r) * mix(0.42, 1.08, smoothstep(0.0, 0.55, COLOR.g)); vec3 c = hair * k * 0.82;
	float band = pow(clamp(1.0 - abs(dot(normalize(VIEW + vec3(0.0, 0.5, 0.0)), up_v) - 0.35 - (t.r - 0.5) * 0.35), 0.0, 1.0), 10.0);
	ALBEDO = c + (hair * 0.55 + 0.012) * band * 0.45 * t.r; NORMAL = n; ROUGHNESS = 0.55; SPECULAR = 0.22; BACKLIGHT = hair * 0.15; AO = mix(0.45, 1.0, smoothstep(0.0, 0.5, COLOR.g)); AO_LIGHT_AFFECT = 0.4;
}
