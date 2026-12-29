shader_type spatial;
// Bare hands and gloves. Vertex colour: red creases (0.5 is flat), green nails, blue hand rather than sleeve.
uniform vec3 base : source_color = vec3(0.7, 0.5, 0.4); uniform float glove = 0.0; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = vec3(UV, 0.0); VERTEX += NORMAL * 0.0014 * glove; }
void fragment() {
	float n1 = texture(noise, UV * 9.0).r - 0.5; float n2 = texture(noise, UV * 47.0 + 0.3).r - 0.5; float cav = COLOR.r - 0.5; float nail = smoothstep(0.35, 0.65, COLOR.g);
	float dark = 1.0 - smoothstep(0.03, 0.35, dot(base, vec3(0.3, 0.6, 0.1))); vec3 c; float ro;
	if (glove > 0.5) { // knitted back, tougher palm and fingertips
		vec2 u = UV * 900.0; float fade = 1.0 - smoothstep(0.25, 0.7, max(length(dFdx(u)), length(dFdy(u)))); float w = sin(u.x * 6.283) * sin(u.y * 6.283);
		c = base * (1.0 + n1 * 0.35 + n2 * 0.2 + w * 0.12 * fade); c *= 1.0 + clamp(cav, -0.5, 0.35) * 0.9; ro = 0.82;
	} else {
		c = base * 0.94 * (1.0 + n1 * 0.18 + n2 * 0.10); c = mix(c, c * mix(vec3(1.06, 0.78, 0.72), vec3(0.8, 0.68, 0.62), dark), clamp(abs(cav) * 1.5, 0.0, 0.7));
		c = mix(c, mix(c, vec3(0.80, 0.60, 0.54), 0.40) * 1.04, nail); ro = mix(0.55 + n2 * 0.2, 0.28, nail);
	}
	ALBEDO = c; ROUGHNESS = clamp(ro, 0.25, 1.0); SPECULAR = mix(0.4, 0.22, glove); AO = clamp(1.0 + min(cav, 0.0) * 1.4, 0.3, 1.0); AO_LIGHT_AFFECT = 0.5;
}
