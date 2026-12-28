shader_type spatial;
// Camouflage sleeves pulled towards the military's own colour. The dark gloves stay as they are.
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 camo : source_color = vec3(0.2);
void fragment() {
	vec3 c = texture(col, UV).rgb; vec3 o = texture(orm, UV).rgb; float l = dot(c, vec3(0.3, 0.6, 0.1));
	float sleeve = smoothstep(0.10, 0.17, l);
	c = mix(c, camo * (0.30 + l * 1.7), sleeve * 0.6);
	ALBEDO = c; ROUGHNESS = o.g; METALLIC = o.b; AO = o.r; NORMAL_MAP = texture(nor, UV).rgb;
}
