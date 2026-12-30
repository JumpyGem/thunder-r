shader_type spatial;
render_mode cull_disabled;
// Grass, reeds and heather: thin blades coloured along their length.
uniform bool lawn = false; uniform float reach = 40.0;
varying float up; varying flat float bloom;
float bh(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float bn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(bh(i), bh(i + vec2(1.0, 0.0)), f.x), mix(bh(i + vec2(0.0, 1.0)), bh(i + 1.0), f.x), f.y); }
void vertex() {
	bloom = 0.0; if (lawn && UV.x > 1.5) { vec2 o = MODEL_MATRIX[3].xz; float k = bh(floor(o * 31.0)); if (k < smoothstep(0.56, 0.80, bn(o * 0.045)) * 0.20) bloom = 1.0 + floor(bn(o * 0.021 + 40.0) * 2.0 + k * 3.3); else VERTEX = vec3(0.0); }
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = UV.y; float s = sin(TIME * 1.6 + w.x * 0.55 + w.z * 0.4) * 0.6 + sin(TIME * 3.3 + w.z * 1.4 + w.x) * 0.25; VERTEX.xz += vec2(0.09, 0.05) * s * UV.y * UV.y * max(VERTEX.y, 0.0) * 2.2;
	if (lawn) { float d = length(w.xz - CAMERA_POSITION_WORLD.xz); VERTEX.y *= smoothstep(reach, reach * 0.72, d); }
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.55));
}
void fragment() {
	if (bloom > 0.5) { vec2 r = vec2(UV.x - 3.0, UV.y * 2.0 - 1.0); float l = length(r); if (l > 0.75 + 0.25 * cos(atan(r.y, r.x) * 5.0)) discard; }
	if (!FRONT_FACING) NORMAL = -NORMAL; vec3 c = COLOR.rgb; if (lawn) { c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.78) * vec3(1.16, 0.98, 0.80); c *= mix(0.42, 1.30, up); } if (bloom > 0.5) c = bloom < 1.5 ? vec3(0.72, 0.70, 0.62) : (bloom < 2.5 ? vec3(0.70, 0.50, 0.04) : vec3(0.30, 0.16, 0.50)); ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.04; BACKLIGHT = c * 0.8; AO = lawn ? mix(0.45, 1.0, up) : 1.0; AO_LIGHT_AFFECT = 0.5; }
