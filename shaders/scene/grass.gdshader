shader_type spatial;
render_mode cull_disabled;
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable; varying float v; varying float up;
void vertex() { vec3 w = MODEL_MATRIX[3].xyz; v = texture(noise, w.xz * 0.05).r; up = VERTEX.y; float s = sin(TIME * 1.7 + w.x * 0.7 + w.z * 0.5) * 0.5 + sin(TIME * 3.1 + w.z * 1.3) * 0.25; VERTEX.xz += vec2(0.10, 0.05) * s * VERTEX.y * VERTEX.y * 4.0; NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65)); }
void fragment() { vec3 c = texture(col, UV).rgb; if (max(c.r, c.g) < 0.018) discard; ALBEDO = c * mix(vec3(0.55, 0.72, 0.34), vec3(0.95, 0.98, 0.52), v) * mix(0.45, 1.0, smoothstep(0.0, 0.14, up)); ROUGHNESS = 0.62; SPECULAR = 0.35; BACKLIGHT = c * vec3(0.55, 0.60, 0.25); if (!FRONT_FACING) NORMAL = -NORMAL; }
