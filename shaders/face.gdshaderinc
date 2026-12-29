// Shapes a head: mix between the woman's and the man's, then the sliders from the character editor, each -1 to 1.
uniform float male = 1.0; uniform float s[14];
float G(vec3 p, vec3 c, vec3 r) { vec3 d = (p - c) / r; return exp(-dot(d, d)); }
vec3 shape(vec3 p, float lip) {
	float sg = p.x < 0.0 ? -1.0 : 1.0; vec3 q = vec3(abs(p.x), p.yz); float ear = smoothstep(0.076, 0.084, q.x) * smoothstep(-0.075, -0.045, q.z);
	q.x *= 1.0 + 0.16 * s[0] * smoothstep(-0.13, -0.19, p.y) * smoothstep(-0.275, -0.235, p.y) * (1.0 - ear);
	float w = G(q, vec3(0.0, -0.225, -0.13), vec3(0.04, 0.03, 0.05)); q.y -= 0.010 * s[1] * w; q.z -= 0.004 * s[1] * w;
	w = G(q, vec3(0.052, -0.165, -0.095), vec3(0.024, 0.028, 0.04)); q.x += 0.008 * s[2] * w; q.z -= 0.003 * s[2] * w;
	w = G(q, vec3(0.055, -0.128, -0.105), vec3(0.018, 0.014, 0.03)); q.x += 0.005 * s[3] * w; q.z -= 0.004 * s[3] * w;
	q.x *= 1.0 + 0.35 * s[4] * G(q, vec3(0.0, -0.142, -0.155), vec3(0.028, 0.014, 0.03));
	q.z -= 0.009 * s[5] * G(q, vec3(0.0, -0.138, -0.17), vec3(0.014, 0.016, 0.022));
	q.z -= 0.006 * s[6] * G(q, vec3(0.0, -0.118, -0.148), vec3(0.010, 0.016, 0.025));
	q.z -= 0.004 * s[7] * lip; q.y += sign(p.y + 0.1815) * smoothstep(0.0012, 0.0065, abs(p.y + 0.1815)) * 0.0024 * s[7] * lip;
	q.x *= 1.0 + 0.16 * s[8] * G(q, vec3(0.0, -0.1815, -0.145), vec3(0.04, 0.014, 0.04));
	q.y += (p.y + 0.1107) * 0.28 * s[9] * G(q, vec3(0.033, -0.1107, -0.135), vec3(0.020, 0.012, 0.02));
	w = G(q, vec3(0.030, -0.092, -0.140), vec3(0.026, 0.010, 0.03)); q.z -= 0.005 * s[10] * w; q.y -= 0.003 * s[10] * w;
	q.x += (q.x - 0.074) * 0.5 * s[11] * ear;
	q.x *= 1.0 + 0.07 * s[12] * smoothstep(-0.26, -0.20, p.y);
	q.x *= 1.0 + 0.25 * s[13] * G(q, vec3(0.0, -0.222, -0.14), vec3(0.035, 0.016, 0.05));
	return vec3(q.x * sg, q.yz);
}
