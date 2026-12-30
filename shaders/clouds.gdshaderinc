// The shadows of clouds sliding over the land. They are painted, not cast, so they are faint close to you, where people and cars have none.
global uniform float cloud_patch;
// Whole numbers, so that every piece of land and every tree gets exactly the same answer. A sine here comes out differently from one mesh to the next.
float cs_h(vec2 p) { ivec2 i = ivec2(p); uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u; n = (n ^ (n >> 15u)) * 2246822519u; n ^= n >> 13u; return float(n & 65535u) / 65535.0; }
float cs_n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(cs_h(i), cs_h(i + vec2(1.0, 0.0)), f.x), mix(cs_h(i + vec2(0.0, 1.0)), cs_h(i + vec2(1.0, 1.0)), f.x), f.y); }
float cloud_shade(vec2 p, float dist) { vec2 q = (p + TIME * vec2(9.0, 4.0)) * 0.00135; float n = cs_n(q) * 0.66 + cs_n(q * 2.7 + 9.0) * 0.34; return 1.0 - smoothstep(0.50, 0.66, n) * cloud_patch * mix(0.10, 0.62, smoothstep(50.0, 420.0, dist)); }
