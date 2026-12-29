"""Poses the hand from Blender's CC0 human base meshes: blender -b --factory-startup human_base_meshes_bundle.blend -P hands.py -- <out folder>
A right hand hanging down: wrist at the middle, fingers towards -y, palm facing -z, thumb towards +x (the game's axes). art/hands_out.gd packs the result and mirrors it for the left.
Colour: red creases and shade, green nails, blue 1 on the hand and 0 up the sleeve."""
import bpy, sys, json, math, numpy as np
from mathutils import Vector, Matrix
out = sys.argv[-1]; src = next(o for o in bpy.data.objects if o.name.startswith("Hand  - Real")); sc = bpy.data.scenes.new("t"); bpy.context.window.scene = sc; o = src.copy(); o.data = src.data.copy(); o.matrix_world = Matrix.Identity(4); sc.collection.objects.link(o)
def level(l):
    o.modifiers[0].levels = l; bpy.context.view_layer.update(); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = e.to_mesh(); n = len(me.vertices); a = np.empty(n * 3); me.vertices.foreach_get("co", a); me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", t); e.to_mesh_clear(); return a.reshape(-1, 3), t.reshape(-1, 3)
base = np.array([v.co for v in o.data.vertices]); c0 = base.mean(0); P = 0.3 / 640
px = lambda x, y: (c0[0] - (x - 960) * P, c0[2] - (y - 320) * P)       # measured on a picture of the palm
V1, T1 = level(1)
def joint(x, y, r=0.009):
    a, b = px(x, y); d = np.hypot(V1[:, 0] - a, V1[:, 2] - b); q = V1[d < r]; return np.array([a, (q[:, 1].min() + q[:, 1].max()) / 2, b])
def chain(m, t, f=(0.44, 0.72)): L = lambda k: joint(m[0] + (t[0] - m[0]) * k, m[1] + (t[1] - m[1]) * k); return [L(0), L(f[0]), L(f[1]), joint(*t, 0.012)]
WR = joint(980, 158, 0.02)
CH = [[joint(918, 205, .012), joint(862, 268), joint(824, 322), joint(792, 368, .012)], chain((903, 350), (867, 535)), chain((948, 355), (940, 566)), chain((993, 356), (1006, 543)), chain((1036, 342), (1088, 484))]
palm = np.array([0, 1.0, 0])
nrm = lambda v: v / np.linalg.norm(v)
def rot(axis, a, p): return Matrix.Translation(Vector(p)) @ Matrix.Rotation(a, 4, Vector(axis)) @ Matrix.Translation(-Vector(p))
# fold: how far each joint bends, knuckle first; swing: sideways towards the middle finger. thumb: across the palm, in front of it, then its two joints
POSE = {"relax": {"fold": [(18, 24, 12), (26, 30, 15), (32, 34, 18), (36, 38, 18)], "swing": (7, 0, -5, -14), "thumb": (22, 18, 12, 14)},
    "fist": {"fold": [(58, 72, 34), (62, 76, 36), (64, 78, 36), (66, 74, 34)], "swing": (6, 0, -5, -12), "thumb": (30, 42, 24, 34)},
    "trigger": {"fold": [(22, 22, 8), (56, 82, 40), (60, 84, 40), (62, 80, 38)], "swing": (2, 0, -5, -12), "thumb": (26, 40, 16, 22)},
    "hold": {"fold": [(38, 44, 22), (40, 48, 24), (42, 50, 24), (44, 48, 24)], "swing": (4, 0, -4, -10), "thumb": (4, 34, 10, 14)},
    "flat": {"fold": [(4, 4, 3), (4, 4, 3), (4, 4, 3), (4, 5, 3)], "swing": (9, 1, -6, -17), "thumb": (34, 8, 4, 6)}}
def frames(p):
    """For every finger, how each of its three bones has moved."""
    res = []
    for i, ch in enumerate(CH):
        M = Matrix.Identity(4); F = []; J = ch
        if i == 0:
            a, b, c, d = p["thumb"]; dr = nrm(J[1] - J[0]); M = rot((0, 1, 0), math.radians(a), J[0]); q = np.array((M.to_3x3() @ Vector(dr))); ax = nrm(np.cross(q, palm)); M = rot(ax, math.radians(b), J[0]) @ M; F.append(M.copy())
            hinge = nrm(np.cross(nrm(J[2] - J[1]), nrm(np.array([-0.75, 0.6, -0.2]))))
            for k, an in ((1, c), (2, d)): at = M @ Vector(J[k]); axw = M.to_3x3() @ Vector(hinge); M = rot(axw, math.radians(an), at) @ M; F.append(M.copy())
        else:
            f = p["fold"][i - 1]; M = rot((0, 1, 0), math.radians(p["swing"][i - 1]), J[0])
            for k in range(3): dr = M.to_3x3() @ Vector(nrm(J[k + 1] - J[k])); at = M @ Vector(J[k]); ax = Vector(np.cross(np.array(dr), np.array([0, 1.0, 0]))).normalized() if k == 0 else ax; M = rot(ax, math.radians(f[k]), at) @ M; F.append(M.copy())
        res.append(F)
    return res
def weights(V):
    """Which finger each point belongs to, and how far each joint carries it."""
    n = len(V); D = np.zeros((n, 5)); S = np.zeros((n, 5, 3)); smooth = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
    for i, J in enumerate(CH):
        root = J[0] + (WR - J[0]) * 0.55; pts = [root] + J; best = np.full(n, 9.0); s = np.zeros(n); at = 0.0; L0 = np.linalg.norm(J[0] - root)
        for a, b in zip(pts, pts[1:]): d = b - a; l = np.linalg.norm(d); t = np.clip(((V - a) @ d) / l / l, 0, 1); q = np.linalg.norm(V - a - t[:, None] * d, axis=1); m = q < best; best[m] = q[m]; s[m] = at + t[m] * l; at += l
        D[:, i] = best; js = L0
        for k in range(3): w = 0.011 if k else (0.016 if i else 0.022); S[:, i, k] = smooth((s - js) / (2 * w) + 0.5); js += np.linalg.norm(J[k + 1] - J[k])
    W = np.exp(-(D - D.min(1, keepdims=True)) / 0.0022); W /= W.sum(1, keepdims=True); return W, S
def bend(V, F, W, S):
    H = np.concatenate([V, np.ones((len(V), 1))], 1); res = np.zeros_like(V)
    for i in range(5):
        M = [np.eye(4)] + [np.array(m) for m in F[i]]; a = S[:, i]; w = [1 - a[:, 0], a[:, 0] * (1 - a[:, 1]), a[:, 0] * a[:, 1] * (1 - a[:, 2]), a[:, 0] * a[:, 1] * a[:, 2]]
        res += W[:, i, None] * sum(w[k][:, None] * (H @ M[k].T)[:, :3] for k in range(4))
    return res
def normals(V, T):
    f = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); n = np.zeros_like(V)
    for k in range(3): np.add.at(n, T[:, k], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
def near(T, n):
    E = np.unique(np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1), axis=0); c = np.zeros(n); np.add.at(c, E[:, 0], 1); np.add.at(c, E[:, 1], 1)
    def avg(q): r = np.zeros_like(q); np.add.at(r, E[:, 0], q[E[:, 1]]); np.add.at(r, E[:, 1], q[E[:, 0]]); return r / c.reshape((-1,) + (1,) * (q.ndim - 1))
    return avg
game = lambda q: np.stack([q[:, 0], q[:, 2], -q[:, 1]], 1).astype(np.float32); info = {}
for lod, l in (("near", 1), ("far", 0)):
    V, T = level(l); ed = V[:, 2] < px(0, 60)[1]; T = T[ed[T].all(1)]; used = np.unique(T); m = np.full(len(V), -1); m[used] = np.arange(len(used)); V = V[used]; T = m[T]; W, S = weights(V); avg = near(T, len(V))
    hand = np.clip((WR[2] + 0.018 - V[:, 2]) / 0.036, 0, 1); N0 = normals(V, T); nail = np.zeros(len(V))
    for J in CH: # nails: the back of each fingertip
        d = nrm(J[3] - J[2]); ref = J[3] - d * 0.001; q = V - ref; along = q @ d; back = N0 @ (nrm(palm - d * (palm @ d)) * -1 if J is not CH[0] else nrm(np.array([0.55, -0.8, 0.1]))); nail = np.maximum(nail, ((np.linalg.norm(q, axis=1) < 0.012) & (back > 0.72) & (along > -0.009)) * 1.0)
    for name, p in POSE.items():
        F = frames(p); Q = bend(V, F, W, S); near_j = np.clip(sum(W[:, i] * sum(4 * S[:, i, k] * (1 - S[:, i, k]) for k in range(3)) for i in range(5)), 0, 1)
        for _ in range(3): Q += (avg(Q) - Q) * (near_j * 0.45)[:, None]
        n = normals(Q, T); lap = ((avg(Q) - Q) * n).sum(1); cav = np.clip(0.5 + lap * 420, 0, 1)
        open(f"{out}/{lod}_{name}_pos.bin", "wb").write(game(Q - WR).tobytes()); open(f"{out}/{lod}_{name}_nrm.bin", "wb").write(game(n).tobytes())
        open(f"{out}/{lod}_{name}_col.bin", "wb").write(np.stack([cav, nail, hand, np.ones(len(V))], 1).astype(np.float32).tobytes())
        if lod == "near": # the middle of whatever the fingers are closed round
            pts = [np.array(F[2][0] @ Vector(CH[2][0]))] + [np.array(F[2][k] @ Vector(CH[2][k + 1])) for k in range(3)]; mid = np.mean(pts, 0); info[name] = [round(float(x), 4) for x in game((mid - WR)[None])[0]]
            info[name + "_pts"] = [[round(float(x), 4) for x in r] for r in game(np.array(pts) - WR)]
    open(f"{out}/{lod}_idx.bin", "wb").write(T[:, ::-1].astype(np.int32).tobytes()); print("HAND", lod, len(V), len(T))
print("HAND", json.dumps(info))
