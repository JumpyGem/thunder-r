shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, unshaded;
// One soft puff of smoke, dust or fire, always facing you. It boils, thins out from the edges as it ages, and cools from white-hot to soot.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float heat = 0.0; uniform vec3 sun = vec3(1.0, 0.93, 0.82); uniform sampler2D deep : hint_depth_texture, filter_nearest;
varying vec4 tint; varying float age; varying float seed; varying vec3 lightdir;
void vertex() {
	age = INSTANCE_CUSTOM.y; seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453); tint = COLOR;
	float a = INSTANCE_CUSTOM.x + seed * 6.2831 + age * (seed - 0.5) * 1.6; float s = length(MODEL_MATRIX[0].xyz);
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), MODEL_MATRIX[3]);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(0, 0, 0, 1) + vec4(p, 0, 0));
	lightdir = vec3(0.45 * cos(a) + 0.8 * sin(a), 0.8 * cos(a) - 0.45 * sin(a), 0.4);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; vec2 o = vec2(seed * 7.3, seed * 3.1);
	float n = texture(noise, UV * 0.55 + o + vec2(0.0, age * 0.10)).r * 0.6 + texture(noise, UV * 1.5 + o.yx - vec2(age * 0.16, 0.0)).r * 0.4;
	float n2 = texture(noise, (UV + lightdir.xy * vec2(0.07, -0.07)) * 0.55 + o + vec2(0.0, age * 0.10)).r;
	float d = 1.0 - length(q) + (n - 0.5) * 1.1; float a = smoothstep(0.02 + age * 0.22, 0.34 + age * 0.40, d) * tint.a;
	float shade = clamp(0.62 + dot(vec3(q.x, -q.y, 0.5), normalize(lightdir)) * 0.34 + (n - n2) * 2.0, 0.22, 1.25);
	vec3 c = tint.rgb * shade * sun;
	float t = clamp(heat * (1.0 - age * 1.9) * (0.10 + n * 1.9) * smoothstep(-0.1, 0.7, d), 0.0, 1.0);
	c += vec3(5.0, 1.15, 0.10) * t * t * t + vec3(5.0, 3.6, 1.5) * pow(t, 7.0);
	float z = texture(deep, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); a *= clamp((-v.z / v.w + VERTEX.z) / 0.8, 0.0, 1.0);
	ALBEDO = c; ALPHA = clamp(a, 0.0, 1.0);
}
