shader_type spatial;
// The guns' own worn texture, with an optional coat of paint. Scratches and dirt still show through it.
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float paint = 0.0; uniform float bright = 1.0; uniform float camo = 0.0; uniform float shine = 0.5; uniform float rough = 0.4;
uniform vec3 hard : source_color = vec3(0.1); uniform vec3 soft : source_color = vec3(0.05);
varying vec3 at;
void vertex() { at = VERTEX; }
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float blob(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y), mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }
void fragment() {
	vec3 c = texture(col, UV).rgb * bright; vec3 o = texture(orm, UV).rgb;
	float met = o.b; float ro = o.g;
	if (paint > 0.0) {
		float l = dot(c, vec3(0.3, 0.6, 0.1)); float is_hard = smoothstep(0.35, 0.6, met);
		vec3 h = hard;
		if (camo > 0.5) { float n = blob(at * 26.0) * 0.65 + blob(at * 61.0) * 0.35; h = mix(h, vec3(0.018, 0.021, 0.013), smoothstep(0.52, 0.55, n)); h = mix(h, vec3(0.19, 0.14, 0.065), smoothstep(0.38, 0.35, n)); }
		vec3 p = mix(camo > 0.5 ? h : soft, h, is_hard) * clamp(0.72 + l * 3.0, 0.6, 1.15);
		float worn = smoothstep(0.22, 0.45, l) * is_hard * 0.55;
		float shell = smoothstep(0.1, 0.18, c.r) * smoothstep(0.6, 0.7, 1.0 - c.g / max(c.r, 0.001)) * (1.0 - smoothstep(1.4, 2.0, c.g / max(c.b, 0.001))); worn = max(worn, shell); // red cartridges are not painted
		c = mix(p, c, worn); ro = mix(clamp(rough + (ro - 0.45) * 0.4, 0.08, 1.0), ro, max(worn, 1.0 - max(is_hard, camo))); met = mix(met, mix(shine, met, worn), is_hard);
	}
	// the finish itself is left exactly as it was baked: evening it out makes steel look like plastic
	float deep = o.r * o.r; if (paint < 0.5) c *= mix(1.0, 0.86, smoothstep(0.3, 0.7, met) * (1.0 - smoothstep(0.05, 0.2, dot(c, vec3(0.3, 0.6, 0.1)))));
	ALBEDO = c; ROUGHNESS = ro; METALLIC = met; AO = deep; AO_LIGHT_AFFECT = 0.35; NORMAL_MAP = texture(nor, UV).rgb;
}
