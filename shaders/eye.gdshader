shader_type spatial;
// An eyeball. UV is how far a point is from the middle of the pupil, sideways and up, as a share of the ball's radius.
uniform vec3 iris : source_color = vec3(0.25, 0.16, 0.09); uniform float male = 1.0;
void vertex() { VERTEX = mix(CUSTOM0.xyz, VERTEX, male); }
void fragment() {
	float r = length(UV); float a = atan(UV.y, UV.x); float f = 0.5 + 0.5 * sin(a * 41.0 + sin(a * 13.0) * 3.0) * 0.6 + 0.2 * sin(a * 97.0);
	vec3 w = vec3(0.52, 0.48, 0.45) * mix(1.0, 0.72, smoothstep(0.5, 1.0, r)); w = mix(w, vec3(0.62, 0.36, 0.32), smoothstep(0.55, 1.0, abs(UV.x)) * 0.5);
	vec3 i = iris * mix(0.75, 1.7, f) * mix(1.35, 0.75, smoothstep(0.18, 0.46, r)); i = mix(i, iris * 0.18, smoothstep(0.43, 0.53, r)); vec3 c = mix(i, w, smoothstep(0.505, 0.555, r)); c = mix(vec3(0.004), c, smoothstep(0.165, 0.195, r));
	c *= mix(0.22, 1.0, smoothstep(0.50, 0.0, UV.y)); ALBEDO = c; ROUGHNESS = 0.06; SPECULAR = 0.6; NORMAL = normalize(NORMAL);
}
