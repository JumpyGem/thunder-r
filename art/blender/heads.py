"""Turns the scanned heads in Blender's CC0 human base meshes into game heads.
blender -b --factory-startup human_base_meshes_bundle.blend -P heads.py -- <out folder>
The man and woman share one topology, so every array has the same order for both and faces can be blended.
Axes are the game's: x right, y up, facing -z. Heights count down from the top of the head (y = 0).
Writes raw little-endian arrays; art/heads_out.gd packs them for the game."""
import bpy, sys, json, numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
out = sys.argv[-1]; rng = np.random.default_rng(7)
DEEP = .30; AX = -.03          # how much neck to keep, and where the upright axis of the head is

def level(o, l):
    o.modifiers[0].levels = l; bpy.context.view_layer.update(); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = e.to_mesh(); n = len(me.vertices)
    a = np.empty(n * 3); me.vertices.foreach_get('co', a); b = np.empty(n * 3); me.vertices.foreach_get('normal', b); me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get('vertices', t)
    e.to_mesh_clear(); g = lambda q: np.stack([-q[:, 0], q[:, 2], q[:, 1]], 1); return g(a.reshape(-1, 3)), g(b.reshape(-1, 3)), t.reshape(-1, 3)[:, ::-1]   # a mirror turns the triangles round

sc = bpy.data.scenes.new('t'); bpy.context.window.scene = sc; H = {}
for w, cn in (('man', 'Body Male - Realistic'), ('woman', 'Body Female - Realistic')):
    c = bpy.data.collections[cn]; sc.collection.children.link(c); o = next(x for x in c.all_objects if x.modifiers); d = {}
    for l in (0, 1, 3): d[l] = level(o, l)
    top = d[1][0][:, 1].max(); eye = []
    for e in (x for x in c.all_objects if '.eye' in x.name):
        q = np.array([e.matrix_world @ v.co for v in e.data.vertices]); m = (q.min(0) + q.max(0)) / 2; eye.append([-(m[0] - o.matrix_world.translation.x), m[2] - top, m[1] - o.matrix_world.translation.y])
    for l in d: d[l][0][:, 1] -= top
    p3, n3, _ = d[3]; k = np.where(p3[:, 1] > -DEEP - .02)[0]; kd = KDTree(len(k)); [kd.insert(p3[i], int(i)) for i in k]; kd.balance()
    H[w] = {'lv': d, 'kd': kd, 'n3': n3, 'eye': sorted(eye)}; sc.collection.children.unlink(c); print(w, 'eyes', np.round(H[w]['eye'], 4).tolist())

def uv(p):
    a = np.arctan2(p[:, 0], -(p[:, 2] - AX)); return a / (2 * np.pi) + .5, -p[:, 1] / DEEP
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
HL = np.array([[0, .030], [22, .033], [38, .050], [56, .082], [68, .098], [74, .140], [84, .138], [90, .092], [112, .090], [124, .130], [138, .185], [180, .205]]).T
def scalp(p):
    a = np.degrees(np.abs(np.arctan2(p[:, 0], -(p[:, 2] - AX)))); return np.interp(a, HL[0], HL[1]) + p[:, 1]   # above 0: inside the hairline, in metres

info = {}
for l in (1, 0):
    pm, nm, tr = H['man']['lv'][l]; pw, nw, _ = H['woman']['lv'][l]
    R = np.hypot(pm[:, 0], pm[:, 2] - AX); keep = (pm[:, 1] > -DEEP + .004) & ((R < .098) | (pm[:, 1] > -.235)); tr = tr[keep[tr].all(1)]
    # split along the back so that the picture does not wrap
    u, v = uv(pm); wrap = (u[tr].max(1) - u[tr].min(1)) > .5; T = tr.copy(); extra = {}; src = list(range(len(pm))); U = list(u)
    for f in np.where(wrap)[0]:
        for c in range(3):
            i = tr[f, c]
            if u[i] < .5:
                if i not in extra: extra[i] = len(src); src.append(i); U.append(u[i] + 1)
                T[f, c] = extra[i]
    used, inv = np.unique(T, return_inverse=True); src = np.array(src)[used]; U = np.array(U)[used]; T = inv.reshape(-1, 3)
    P = {'man': pm[src], 'woman': pw[src]}; N = {}
    for w in P: N[w] = np.array([H[w]['n3'][H[w]['kd'].find(q)[1]] for q in P[w]])
    p = P['man']; n = N['man']; ey = np.array(H['man']['eye'][1]); my = -.1815      # the mouth line
    bvh = BVHTree.FromPolygons([Vector(q) for q in p], T.tolist()); D = rng.normal(size=(24, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; ao = np.ones(len(p))
    for i in range(len(p)):
        q = Vector(p[i] + n[i] * .0008); hit = 0; cnt = 0
        for d in D:
            d = d if d @ n[i] > 0 else -d; cnt += 1; hit += bvh.ray_cast(q, Vector(d), .035)[0] is not None
        ao[i] = 1 - .85 * hit / cnt
    ax = np.abs(p[:, 0]); y = p[:, 1]; front = p[:, 2] < -.09
    up = .0088 * np.clip(1 - (ax / .030) ** 2, 0, 1) ** .7 * (1 - .22 * np.exp(-(ax / .0035) ** 2)); lo = .0112 * np.clip(1 - (ax / .029) ** 2, 0, 1) ** .75
    lip = sm(-.0012, .0012, np.minimum(my + up - y, y - my + lo)) * front * (ax < .031)
    g = lambda c, r: np.exp(-((p - np.array(c)) ** 2 / np.array(r) ** 2).sum(1))
    red = .8 * (g([.045, -.143, -.115], [.020, .018, .03]) + g([-.045, -.143, -.115], [.020, .018, .03])) + .9 * g([0, -.143, -.165], [.016, .013, .02]) + .8 * (ax > .078) * sm(-.17, -.15, y) * sm(-.085, -.10, y)
    ed = np.linalg.norm(np.stack([ax - ey[0], y - ey[1], p[:, 2] - ey[2]], 1), axis=1); lid = sm(.0142, .0123, ed) * (.45 + .55 * sm(-.001, .003, y - ey[1])); shade = g([ey[0], ey[1] - .013, ey[2] - .008], [.014, .006, .02]) + g([-ey[0], ey[1] - .013, ey[2] - .008], [.014, .006, .02])
    col = np.stack([lip, np.clip(red + .35 * shade, 0, 1), np.clip(lid, 0, 1), ao], 1)
    nm_ = 'near' if l == 1 else 'mid'
    for k_, a, ty in (('uv', np.stack([U, v[src]], 1), '<f4'), ('col', col, '<f4'), ('idx', T, '<i4'), *((f'pos_{w}', P[w], '<f4') for w in P), *((f'nrm_{w}', N[w], '<f4') for w in N)): a.astype(ty).tofile(f'{out}/{nm_}_{k_}.bin')
    info[nm_] = [len(p), len(T)]; print(nm_, len(p), 'verts', len(T), 'tris')
    if l == 1: near = (P, N, T, U, v[src], col)
# far away: a few hundred triangles
P, N, T, U, V, col = near; me = bpy.data.meshes.new('f'); me.from_pydata(P['man'].tolist(), [], T.tolist()); o = bpy.data.objects.new('f', me); sc.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = 900 / len(T); bpy.context.view_layer.update()
e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); q = np.array([v.co for v in e.vertices]); e.calc_loop_triangles(); t = np.array([x.vertices for x in e.loop_triangles]); kd = KDTree(len(P['man'])); [kd.insert(x, i) for i, x in enumerate(P['man'])]; kd.balance(); j = np.array([kd.find(x)[1] for x in q])
for k_, a, ty in (('uv', np.stack([U[j], V[j]], 1), '<f4'), ('col', col[j], '<f4'), ('idx', t, '<i4'), ('pos_man', P['man'][j], '<f4'), ('pos_woman', P['woman'][j], '<f4'), ('nrm_man', N['man'][j], '<f4'), ('nrm_woman', N['woman'][j], '<f4')): a.astype(ty).tofile(f'{out}/far_{k_}.bin')
info['far'] = [len(q), len(t)]

# the picture: red eyebrows, green beard, blue scalp
W, Hh = 2048, 1024; kd = KDTree(len(P['man'])); [kd.insert((U[i], V[i] * .55, 0), i) for i in range(len(U))]; kd.balance()
gx, gy = np.meshgrid((np.arange(256) + .5) / 256, (np.arange(128) + .5) / 128); pos = np.empty((128, 256, 3))
for a in range(128):
    for b in range(256): pos[a, b] = P['man'][kd.find((gx[a, b], gy[a, b] * .55, 0))[1]]
f = pos.reshape(-1, 3); ax = np.abs(f[:, 0]); y = f[:, 1]; an = np.degrees(np.arctan2(ax, -(f[:, 2] - AX)))
line = np.interp(an, [0, 14, 20, 34, 60, 74, 82, 100], [-.158, -.160, -.176, -.186, -.172, -.140, -.140, -.30]); beard = sm(-.004, .006, line - y) * sm(-.262, -.238, y) * sm(88, 78, an)
beard *= 1 - sm(-.002, .001, np.minimum(-.1815 + .010 * np.clip(1 - (ax / .031) ** 2, 0, 1) - y, y + .1815 + .0125 * np.clip(1 - (ax / .031) ** 2, 0, 1))); beard *= 1 - .75 * np.exp(-((ax - .016) / .009) ** 2 - ((y + .199) / .006) ** 2)
hair = sm(-.004, .006, scalp(f))
def big(a):
    a = a.reshape(128, 256)
    for _ in range(3): a = (np.roll(a, 1, 1) + 2 * a + np.roll(a, -1, 1)) / 4; e = np.pad(a, ((1, 1), (0, 0)), 'edge'); a = (e[:-2] + 2 * e[1:-1] + e[2:]) / 4
    yy = np.clip((np.arange(Hh) + .5) / 8 - .5, 0, 127); xx = np.clip((np.arange(W) + .5) / 8 - .5, 0, 255); y0 = yy.astype(int); x0 = xx.astype(int); y1 = np.minimum(y0 + 1, 127); x1 = np.minimum(x0 + 1, 255); fy = (yy - y0)[:, None]; fx = (xx - x0)[None]
    return (a[y0][:, x0] * (1 - fx) + a[y0][:, x1] * fx) * (1 - fy) + (a[y1][:, x0] * (1 - fx) + a[y1][:, x1] * fx) * fy
img = np.zeros((Hh, W, 4), np.float32); img[..., 3] = 1; img[..., 1] = big(beard); img[..., 2] = big(hair)
Y0 = ey[1]
def draw(x0, y0, x1, y1, wd, st):
    # a hair, from metres across the face and down it
    ux = lambda x: (np.arctan2(x, .108) / (2 * np.pi) + .5) * W; uy = lambda q: -q / DEEP * Hh; a = np.array([ux(x0), uy(y0)]); b = np.array([ux(x1), uy(y1)]); lo_ = np.floor(np.minimum(a, b) - 3).astype(int); hi_ = np.ceil(np.maximum(a, b) + 3).astype(int); yy, xx = np.mgrid[lo_[1]:hi_[1], lo_[0]:hi_[0]]; q = np.stack([xx + .5, yy + .5], -1); d = b - a; t_ = np.clip(((q - a) @ d) / (d @ d), 0, 1); dist = np.linalg.norm(q - a - t_[..., None] * d, axis=-1)
    c = np.clip(wd * (1 - .7 * t_) + .5 - dist, 0, 1) * st; s = img[lo_[1]:hi_[1], lo_[0]:hi_[0], 0]; s[...] = 1 - (1 - s) * (1 - c)
for side in (-1, 1):
    for _ in range(520):
        t_ = rng.beta(1.0, 1.15); x = .0125 + .043 * t_; mid = Y0 + .0155 + .0085 * np.sin(min(t_ / .68, 1) * np.pi / 2) - .009 * max(0, t_ - .68) / .32; th = np.interp(t_, [0, .15, .6, 1], [.0038, .0046, .0036, .0008]); y_ = mid + rng.uniform(-1, 1) * th; an_ = np.interp(t_, [0, .2, .6, 1], [75, 40, 14, -22]) + rng.normal(0, 9); ln = rng.uniform(.005, .009) * (1 - .3 * t_)
        draw(side * x, y_, side * (x + ln * np.cos(np.radians(an_))), y_ + ln * np.sin(np.radians(an_)), .75, rng.uniform(.45, .9))
im = bpy.data.images.new('m', W, Hh, alpha=False, float_buffer=False); im.colorspace_settings.name = 'Non-Color'; im.pixels.foreach_set(img[::-1].ravel()); im.filepath_raw = f'{out}/mask.png'; im.file_format = 'PNG'; im.save()
info['eye'] = {w: H[w]['eye'] for w in H}; json.dump(info, open(f'{out}/info.json', 'w')); print(info)
