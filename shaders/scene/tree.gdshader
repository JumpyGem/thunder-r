shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : filter_linear_mipmap_anisotropic; varying float v; varying mat3 M;
void vertex() { v = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 43758.5); M = mat3(normalize((MODEL_MATRIX * vec4(1, 0, 0, 0)).xyz), vec3(0, 1, 0), normalize((MODEL_MATRIX * vec4(0, 0, 1, 0)).xyz)); VERTEX.x += sin(TIME * 0.9 + v * 40.0) * 0.004 * VERTEX.y; }
void fragment() { vec4 t = texture(col, UV); if (t.a < 0.42) discard; vec3 n = texture(nor, UV).xyz * 2.0 - 1.0; vec3 wn = normalize(M * vec3(n.x, n.z * 0.9 + 0.25, n.y)); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); ALBEDO = pow(t.rgb, vec3(1.05)) * mix(vec3(0.42, 0.54, 0.42), vec3(0.74, 0.76, 0.52), v); ROUGHNESS = 0.85; SPECULAR = 0.25; BACKLIGHT = vec3(0.05, 0.07, 0.02); }
