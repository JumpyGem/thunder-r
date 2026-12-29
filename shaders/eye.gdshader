shader_type spatial;
// live is the same as in face.gdshaderinc; here the ball turns to where the person looks.
uniform vec4 live = vec4(0.0); varying float over;
// An eyeball. UV is how far a point is from the middle of the pupil, sideways and up, as a share of the ball's radius.
uniform vec3 iris : source_color = vec3(0.25, 0.16, 0.09); uniform float male = 1.0;
void vertex() {
	vec3 c = mix(vec3(0.0329, -0.1069, -0.1215), vec3(0.0329, -0.1107, -0.1218), male); vec3 p = mix(CUSTOM0.xyz, VERTEX, male); c.x *= sign(p.x); vec3 d = p - c; vec3 n = NORMAL;
	float a = -live.y; float b = live.z; mat3 ry = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a))); mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	d = ry * (rx * d); NORMAL = ry * (rx * n); VERTEX = c + d; over = d.y / 0.0119;
}
void fragment() {
	float r = length(UV); float a = atan(UV.y, UV.x); float f = 0.5 + 0.5 * sin(a * 41.0 + sin(a * 13.0) * 3.0) * 0.6 + 0.2 * sin(a * 97.0);
	vec3 w = vec3(0.52, 0.48, 0.45) * mix(1.0, 0.72, smoothstep(0.5, 1.0, r)); w = mix(w, vec3(0.62, 0.36, 0.32), smoothstep(0.55, 1.0, abs(UV.x)) * 0.5);
	vec3 i = iris * mix(0.75, 1.7, f) * mix(1.35, 0.75, smoothstep(0.18, 0.46, r)); i = mix(i, iris * 0.18, smoothstep(0.43, 0.53, r)); vec3 c = mix(i, w, smoothstep(0.505, 0.555, r)); c = mix(vec3(0.004), c, smoothstep(0.165, 0.195, r));
	c *= mix(0.22, 1.0, smoothstep(0.42, 0.05, over)) * mix(0.6, 1.0, smoothstep(-0.55, -0.35, over)); ALBEDO = c; ROUGHNESS = 0.06; SPECULAR = 0.6; NORMAL = normalize(NORMAL);
}
