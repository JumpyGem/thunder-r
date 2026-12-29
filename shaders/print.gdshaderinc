uniform vec3 pal[5] : source_color; uniform sampler2D blots : repeat_enable, filter_linear_mipmap;
// Printed cloth: four layers of blotches, looked up from three sides so that nothing is smeared. p is where the cloth is on someone standing with their arms down.
vec3 sides(vec3 p) { vec3 n = abs(normalize(cross(dFdx(p), dFdy(p)))); n = n * n * n; return n / (n.x + n.y + n.z + 0.0001); }
vec3 print_(vec3 p, out float grey) {
	vec3 n = sides(p); vec3 s = p * vec3(1.15, 2.1, 1.15);
	vec4 h = texture(blots, s.xy) * n.z + texture(blots, s.zy + 0.37) * n.x + texture(blots, s.xz + 0.71) * n.y; float w = clamp(length(fwidth(p)) * 5.0, 0.015, 0.2); vec3 c = pal[0];
	c = mix(c, pal[2], smoothstep(0.62 - w, 0.62 + w, h.r)); c = mix(c, pal[3], smoothstep(0.76 - w, 0.76 + w, h.g)); c = mix(c, pal[1], smoothstep(0.82 - w, 0.82 + w, h.b)); grey = h.r + h.b - 1.0; return mix(c, pal[4], smoothstep(0.88 - w, 0.88 + w, h.a));
}
