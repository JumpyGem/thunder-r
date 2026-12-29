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

// What a living face does. live: how shut the eyes are (0-1), looking right, looking up (both radians), how open the mouth is (0-1).
uniform vec4 live = vec4(0.0); uniform float smile = 0.0;
vec3 eye_at() { return mix(vec3(0.0329, -0.1069, -0.1215), vec3(0.0329, -0.1107, -0.1218), male); }
vec3 alive(vec3 p, float seam) { // seam: the height on the man's scan, which tells upper from lower lip on everybody
	vec3 q = vec3(abs(p.x), p.yz); vec3 c = eye_at(); vec3 d = q - c; float r = length(d); // measured on the scans: where each lid's edge is, as an angle around the eyeball
	if (r < 0.024 && d.z < 0.002) {
		float a = atan(d.y, -d.z); float x = d.x; float up = radians(mix(26.0 - 5.0 * smoothstep(0.0, 0.009, x) - 11.0 * smoothstep(0.0, 0.009, -x), 17.0 - 6.0 * smoothstep(0.0, 0.009, x) - 15.0 * smoothstep(0.0, 0.009, -x), male)); float low = radians(mix(-24.0 - 6.0 * smoothstep(0.0, 0.009, x), -29.0 - 11.0 * smoothstep(0.0, 0.009, x), male));
		float w = (1.0 - smoothstep(0.0155, 0.023, r)) * (1.0 - smoothstep(0.0105, 0.016, abs(x))); float turn = 0.0;
		if (a > (up + low) * 0.5) turn = -clamp(live.x * (up - low) * 0.93 - live.z * 0.55, -0.2, up - low) * clamp(1.0 - (a - up) / 0.95, 0.0, 1.0);
		else turn = (live.x * (up - low) * 0.07 + live.z * 0.25 + smile * 0.05) * clamp(1.0 - (low - a) / 0.7, 0.0, 1.0);
		turn *= w; float cs = cos(turn); float sn = sin(turn); vec2 yz = vec2(d.y * cs - d.z * sn, d.y * sn + d.z * cs); if (d.z < 0.0) { yz = vec2(d.y * cs + (-d.z) * sn, -((-d.z) * cs - d.y * sn)); }
		q.yz = c.yz + yz;
	}
	float line = mix(-0.1742, -0.1815, male); float corner = smoothstep(0.017, 0.029, q.x); // the lower jaw turns about a joint below the ear
	float jaw = mix(step(seam, -0.1815), smoothstep(line + 0.012, line - 0.014, p.y), corner) * smoothstep(-0.285, -0.235, p.y) * smoothstep(-0.055, -0.105, p.z) * smoothstep(0.085, 0.05, q.x);
	float t = live.w * 0.13 * jaw; vec2 h = q.yz - vec2(-0.135, -0.04); q.yz = vec2(-0.135, -0.04) + vec2(h.x * cos(t) + h.y * sin(t), h.y * cos(t) - h.x * sin(t));
	float m = exp(-dot((q.xy - vec2(0.029, line)) / vec2(0.013, 0.012), (q.xy - vec2(0.029, line)) / vec2(0.013, 0.012))) * smoothstep(-0.09, -0.115, p.z); q += vec3(0.0028, 0.0034, 0.0016) * smile * m;
	float ch = exp(-dot((q - vec3(0.046, line + 0.032, -0.118)) / vec3(0.02, 0.014, 0.03), (q - vec3(0.046, line + 0.032, -0.118)) / vec3(0.02, 0.014, 0.03))); q += vec3(0.001, 0.0016, -0.0018) * smile * ch;
	float br = exp(-dot((q.xy - vec2(0.030, c.y + 0.020)) / vec2(0.02, 0.009), (q.xy - vec2(0.030, c.y + 0.020)) / vec2(0.02, 0.009))) * smoothstep(-0.10, -0.12, p.z); q.y += br * live.z * 0.008;
	return vec3(p.x < 0.0 ? -q.x : q.x, q.yz);
}
