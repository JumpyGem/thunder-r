shader_type spatial;
// Everything solid on an aircraft. Vertex colour red says what a piece is made of (the list is IDS in art/blender/forge.py), green is how much sky it sees.
uniform float tone = 0.62; uniform vec3 paint : source_color = vec3(0.3); uniform vec3 paint2 : source_color = vec3(0.2); uniform vec3 belly : source_color = vec3(0.5); uniform float split = 1.55; // height where the pale underside starts
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform float camo = 1.0; uniform float grime = 0.5; uniform float hot = 5.0; uniform float shine = 0.0; instance uniform float muck : instance_index(1) = 0.0;
varying vec3 op; varying vec3 on; varying flat int id; varying float ao;
void vertex() { op = VERTEX; on = NORMAL; id = int(COLOR.r * 25.5 + 0.5); ao = mix(id == 0 ? 0.5 : 0.3, 1.0, COLOR.g); }
float tri(vec3 p, vec3 w) { return texture(noise, p.zy).r * w.x + texture(noise, p.xz).r * w.y + texture(noise, p.xy).r * w.z; }
// A thin seam every so often; it fades out before it would shimmer.
float seam(float x, float every, float wide) { float d = abs(fract(x / every + 0.5) - 0.5) * every; float px = fwidth(x) + 0.00001; return (1.0 - smoothstep(wide, wide + px, d)) * clamp(wide * 2.5 / px, 0.0, 1.0); }
float rivets(float along, float x, float every) { float d = abs(fract(x / every + 0.5) - 0.5) * every - 0.018; float a = (fract(along / 0.045) - 0.5) * 0.045; float px = max(fwidth(along), fwidth(x)); return (1.0 - smoothstep(0.0035, 0.0035 + px, length(vec2(a, d)))) * clamp(0.006 / max(px, 0.0001) - 0.4, 0.0, 1.0); }
void fragment() {
	vec3 col = vec3(0.02); float ro = 0.6; float me = 0.0; vec3 glow = vec3(0.0); vec3 n = normalize(on); vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	float a = tri(op * 0.13, w); float b = tri(op * 0.9 + 0.3, w); float c = tri(op * 5.0 + 0.7, w); bool skin = false;
	switch (id) {
		case 0: case 14: {
			skin = true; col = id == 14 ? paint2 : mix(paint, mix(paint, paint2, 0.72), smoothstep(0.488, 0.512, texture(noise, op.xz * 0.052 + vec2(0.31, 0.12)).r * 0.82 + texture(noise, op.zy * 0.11).r * 0.18) * camo);
			float low = smoothstep(0.02, -0.02, op.y - split + (b - 0.5) * 0.10 * camo) * smoothstep(0.35, -0.05, n.y); low = max(low, smoothstep(-0.55, -0.75, n.y) * camo); if (id == 0) col = mix(col, belly, low);
			col = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, tone + 0.2) * tone; ro = mix(0.52, 0.28, shine); break; }
		case 1: col = vec3(0.075, 0.080, 0.085); ro = 0.55; break;
		case 2: col = vec3(0.018); ro = 0.88; break;
		case 3: col = vec3(0.17, 0.165, 0.16); ro = 0.42; me = 0.85; break;
		case 4: col = vec3(0.75); ro = 0.12; me = 1.0; break;
		case 5: col = vec3(0.6, 0.01, 0.01); ro = 0.1; glow = vec3(1.0, 0.04, 0.02) * 1.6; break;
		case 6: col = vec3(0.01, 0.5, 0.08); ro = 0.1; glow = vec3(0.05, 1.0, 0.25) * 1.3; break;
		case 7: col = vec3(0.035, 0.036, 0.034); ro = 0.85; break;
		case 8: col = vec3(0.012); ro = 0.9; break;
		case 9: col = vec3(0.10, 0.095, 0.09); ro = 0.38; me = 0.8; break;
		case 10: col = vec3(0.075, 0.085, 0.045); ro = 0.6; break;
		case 11: col = vec3(0.62, 0.63, 0.62); ro = 0.38; break;
		case 12: col = vec3(0.55, 0.60, 0.65); ro = 0.05; break;
		case 13: col = vec3(0.9); ro = 0.1; glow = vec3(1.0, 0.95, 0.85) * 3.0; break;
		case 22: col = vec3(0.27, 0.285, 0.265) * (0.88 + 0.24 * b); ro = 0.75; break;
		case 15: col = vec3(0.16, 0.11, 0.07); ro = 0.6; break;
		case 16: col = vec3(0.02, 0.05, 0.04); ro = 0.08; glow = vec3(0.02, 0.16, 0.06); break;
		case 17: col = vec3(0.03, 0.032, 0.034); ro = 0.4; break;
		case 18: col = vec3(0.55, 0.32, 0.02); ro = 0.4; break;
		case 19: { float t = fract(atan(op.y - 1.75, op.x) * 2.0); col = mix(vec3(0.115, 0.095, 0.085), vec3(0.075, 0.08, 0.10), b); ro = 0.36 + 0.2 * c; me = 0.9; break; }
	}
	if (skin) {
		float side = w.x + w.z; float body = 1.0 - smoothstep(0.9, 1.3, abs(op.x)); // round the body the seams run as hoops, on the wings along the ribs
		float s1 = max(seam(op.z + 0.21, 0.94, 0.0028), seam(op.z - 0.13, 2.31, 0.0036)) * (1.0 - w.z); float s2 = side * seam(op.y - 1.92, 0.46, 0.0028) * step(0.5, side); float s3 = w.y * mix(seam(op.x, 0.38, 0.0024) * step(0.05, abs(op.x)), seam(op.x - 0.12, 0.83, 0.0028), 1.0 - body);
		float sm = max(max(s1, s2), s3); float rv = max(rivets(op.y + op.x, op.z + 0.21, 0.94) * (1.0 - w.z), w.y * (1.0 - body) * rivets(op.z, op.x - 0.12, 0.83));
		float panel = fract(sin(dot(vec3(floor((op.z + 0.21) / 0.94), floor((op.y - 1.92) / 0.46) * side, floor((op.x - 0.12) / 0.83) * (1.0 - body)), vec3(12.99, 78.23, 37.7))) * 4375.5); // no two panels have aged alike
		col *= 0.93 + 0.14 * panel; ro += (panel - 0.5) * 0.07; col *= 1.0 - 0.72 * sm; col = mix(col, col * 0.6 + 0.03, rv * 0.55);
		float streak = texture(noise, vec2(op.z * 0.10, (op.x + op.y) * 1.3)).r; col *= 1.0 - grime * 0.20 * smoothstep(0.52, 0.85, streak * 0.6 + b * 0.4); col = mix(col, vec3(dot(col, vec3(0.33))) * 1.25, grime * 0.22 * smoothstep(0.45, 0.8, a * 0.4 + c * 0.6) * clamp(n.y, 0.0, 1.0));
		float leak = texture(noise, vec2(op.z * 0.35 + 0.2, op.x * 2.6 + op.y * 2.6)).r; float from_seam = 1.0 - fract((op.z + 0.21) / 0.94); col *= 1.0 - grime * 0.42 * smoothstep(0.60, 0.80, leak) * from_seam * from_seam * (0.4 + 0.6 * max(0.0, -n.y + side)); // oil running back from the seams
		float worn = smoothstep(0.66, 0.78, c * 0.55 + b * 0.45) * max(smoothstep(0.03, 0.0, abs(fract((op.z + 0.21) / 0.94) - 0.5) - 0.44), 0.35); col = mix(col, vec3(0.34, 0.34, 0.33), worn * grime * 0.45); me = mix(me, 0.6, worn * grime * 0.5); ro = mix(ro, 0.42, worn * grime);
		float soot = smoothstep(hot - 1.3, hot + 0.9, op.z) * body * (0.35 + 0.65 * b); col = mix(col, vec3(0.028, 0.026, 0.024), soot * 0.75 * grime); ro = mix(ro, 0.7, soot * 0.5);
	}
	if (muck > 0.0) { // dust over the top, clods thrown up from the tracks
		float up = clamp(n.y, 0.0, 1.0); float dsv = clamp(muck * (0.25 + 0.5 * up + 0.6 * smoothstep(1.5, 0.2, op.y)) * (0.5 + b), 0.0, 0.8); col = mix(col, vec3(0.20, 0.17, 0.13), dsv * 0.55); ro = mix(ro, 0.95, dsv); me *= 1.0 - dsv * 0.6;
		float md = smoothstep(0.50, 0.62, c * 0.5 + b * 0.35 + a * 0.15 + (0.75 - op.y) * 0.35) * min(1.0, muck * 1.5) * smoothstep(1.7, 0.7, op.y); col = mix(col, vec3(0.115, 0.085, 0.058) * (0.7 + 0.6 * c), md); ro = mix(ro, 0.85, md); me *= 1.0 - md;
	}
	ro += (c - 0.5) * 0.14;
	ALBEDO = col; ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = me; SPECULAR = mix(0.15, 0.5, ao); CLEARCOAT = skin ? shine : 0.0; CLEARCOAT_ROUGHNESS = 0.06; EMISSION = glow; AO = ao; AO_LIGHT_AFFECT = 0.35;
}
