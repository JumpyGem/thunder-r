shader_type spatial;
// The guns' own worn texture, with an optional coat of paint. Scratches and dirt still show through it.
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float paint = 0.0; uniform float bright = 1.0; uniform float camo = 0.0; uniform float shine = 0.5; uniform float rough = 0.4;
uniform vec3 hard : source_color = vec3(0.1); uniform vec3 soft : source_color = vec3(0.05);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at; varying vec3 facing;
void vertex() { at = VERTEX; facing = NORMAL; }
// Hairline scratches, long and thin, running mostly along the gun.
float hair(float n, float w) { return 1.0 - smoothstep(0.0, w, abs(n - 0.5)); }
float scratch(vec2 p) { return hair(texture(noise, vec2(p.x * 7.0 + p.y * 0.9, p.y * 0.8)).r, 0.010) * 0.8 + hair(texture(noise, vec2(p.x * 1.1 + p.y * 3.0, p.y * 6.0 - p.x * 2.0) + 0.31).r, 0.007) * 0.6; }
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
	float close = 1.0 - smoothstep(1.2, 2.2, length(VERTEX)); // only worth working out in your own hands
	if (close > 0.0) {
		vec3 w = abs(facing); vec2 p = w.x > w.y && w.x > w.z ? at.yz : (w.y > w.z ? at.xz : at.xy);
		float metal = smoothstep(0.3, 0.7, met) * close; float grime = texture(noise, p * 5.0).r; float fine = texture(noise, p * 60.0).r; float l = dot(c, vec3(0.3, 0.6, 0.1));
		// rubbed corners show in the texture as lighter patches; polish them back to bare steel
		float bare = smoothstep(0.10, 0.30, l) * metal; float line = scratch(p) * metal * smoothstep(0.35, 0.6, grime);
		c = mix(c, c * vec3(1.32, 1.24, 1.12) + vec3(0.012, 0.010, 0.007), metal); c = mix(c, max(c, vec3(0.46, 0.43, 0.39)), clamp(bare * 0.34 + line * 0.16, 0.0, 1.0)); c *= mix(1.0, mix(0.80, 1.12, grime) * mix(0.93, 1.07, fine), close);
		ro = clamp(ro + close * ((grime - 0.5) * 0.30 + (fine - 0.5) * 0.12) - bare * 0.16 - line * 0.12 - metal * 0.06, 0.10, 1.0);
		CLEARCOAT = metal * mix(0.15, 0.55, smoothstep(0.65, 0.35, grime)); CLEARCOAT_ROUGHNESS = 0.22 + grime * 0.25; // a thin film of oil
	}
	ALBEDO = c; ROUGHNESS = ro; METALLIC = met; AO = o.r; NORMAL_MAP = texture(nor, UV).rgb;
}
