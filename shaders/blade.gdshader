shader_type spatial;
render_mode cull_disabled;
// Grass, reeds and heather: thin blades coloured along their length.
uniform bool lawn = false; uniform float reach = 40.0;
varying float up;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = UV.y; float s = sin(TIME * 1.6 + w.x * 0.55 + w.z * 0.4) * 0.6 + sin(TIME * 3.3 + w.z * 1.4 + w.x) * 0.25; VERTEX.xz += vec2(0.09, 0.05) * s * UV.y * UV.y * max(VERTEX.y, 0.0) * 2.2;
	if (lawn) { float d = length(w.xz - CAMERA_POSITION_WORLD.xz); VERTEX.y *= smoothstep(reach, reach * 0.72, d); }
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.55));
}
void fragment() { if (!FRONT_FACING) NORMAL = -NORMAL; vec3 c = COLOR.rgb; if (lawn) { c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.78) * vec3(1.16, 0.98, 0.80); c *= mix(0.42, 1.30, up); } ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.04; BACKLIGHT = c * 0.8; AO = lawn ? mix(0.45, 1.0, up) : 1.0; AO_LIGHT_AFFECT = 0.5; }
