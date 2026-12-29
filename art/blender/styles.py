"""What each car wears on top of its shape from scripts/carsmith.gd. Views: front, back, side and over look straight at the body; front35/20 looks from 35 degrees round and 20 up. All in metres.
lamps: (view, outline, corner radius, depth, what is inside). grilles: (view, outline, radius, depth, kind, mirrored). trims: (view, outline, radius, height off the body, thickness, material, mirrored)."""
def rect(u0, v0, u1, v1, *r): return [(u0, v0, *r), (u1, v0, *r), (u1, v1, *r), (u0, v1, *r)]
def ring(x, z, r, n=28):
    from math import cos, sin, pi
    return [(x + r * cos(2 * pi * i / n), z + r * sin(2 * pi * i / n), 0) for i in range(n)]
STYLE = {
    "Marlowe Estate": {"handlem": "paint", "crease": [((0.74, 0.80), 0.012, -2.1, 1.9, 0.05)], "skirt": 0.07, "wheel": {"k": "multi", "n": 10, "m": "bright", "size": 0.70},
        "lamps": [("front30/10", [(0.86, 0.555, .03), (1.17, 0.60, .02), (1.14, 0.685, .03), (0.88, 0.665, .02)], 0.02, 0.06, {"proj": [(0.94, 0.612, 0.032), (1.03, 0.625, 0.028)], "amber": [rect(1.09, 0.625, 1.13, 0.655)]})],
        "grilles": [("front", [(-0.42, 0.45, .03), (0.42, 0.45, .03), (0.47, 0.62, .03), (-0.47, 0.62, .03)], 0.03, 0.06, {"k": "slats", "frame": "bright", "step": 0.034, "w": 0.009}, False), ("front", [(-0.52, 0.30, .03), (0.52, 0.30, .03), (0.46, 0.385, .03), (-0.46, 0.385, .03)], 0.03, 0.05, {"k": "mesh", "frame": "plastic", "step": 0.03}, False)],
        "platef": 0.418, "plateb": 0.60, "tails": [("back30", [(0.90, 0.62, .02), (1.14, 0.66, .02), (1.14, 0.80, .03), (0.92, 0.80, .02)], 0.02, {"inner": [(rect(0.94, 0.70, 1.10, 0.73), "plate")]})], "pipes": [(0.58, 0.27, 0.034)], "lines": [("back", [(0.70, 0.90), (0.72, 0.56), (0, 0.56)])]},
}
