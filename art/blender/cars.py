"""Every road car except the Ridgeback. blender -b -P cars.py -- "<model>" <out.glb> [picture folder]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from coach import *
from styles import STYLE
from shapes import SHAPE, MODERN, STERN
arg = sys.argv[sys.argv.index("--") + 1:]; MODEL = arg[0]; T = table()
def look(m): d = dict(T[m]); return {**T[d["like"]], **d} if "like" in d else d
S = look(MODEL); Y = {}
def dig(n):
    d = dict(STYLE[n]); return {**dig(d.pop("like")), **d} if "like" in d else d
Y = dig(MODEL); g = Y.get
def digs(n): d = dict(SHAPE.get(n, {})); return {**digs(d.pop("like")), **d} if "like" in d else d
reset()
for n, c, r, me, gl in (("paint", (0.25, 0.03, 0.03), .3, .3, 0), ("paint2", (0.03, 0.03, 0.03), .3, 0, 0), ("plastic", (.018, .018, .019), .6, 0, 0), ("rubber", (.013, .013, .013), .85, 0, 0), ("steel", (.1, .1, .105), .5, .7, 0), ("bright", (.75, .75, .77), .15, 1, 0), ("red", (.4, .01, .01), .12, 0, 0), ("amber", (.75, .25, .01), .12, 0, 0), ("seat", (.035, .032, .028), .8, 0, 0), ("under", (.012, .012, .012), .95, 0, 0), ("rim", (.12, .12, .125), .35, .6, 0), ("plate", (.7, .7, .66), .4, 0, 0), ("leather", (.2, .1, .06), .55, 0, 0), ("screen", (.02, .1, .13), .1, 0, 0), ("gloss", (.01, .01, .01), .1, 0, 0), ("caliper", (.4, .02, .01), .3, 0, 0), ("carbon", (.02, .02, .02), .3, 0, 0), ("canvas", (.16, .14, .09), .9, 0, 0), ("glass", (.02, .03, .03), .02, 0, 1), ("tint", (.01, .01, .01), .02, 0, 1), ("lens", (.9, .92, .95), .02, 0, 1)): mat(n, c, r, me, glass=bool(gl))
RISE = digs(MODEL).get("rise", {}) # a straighter bonnet than the hitbox has: distance from the middle -> (wing height, bonnet height)
B = sorted([[-r[0], *r[1:3], RISE.get(r[0], (r[3],))[0], r[4], RISE.get(r[0], (0, r[5]))[1]] for r in S["body"]]); ys = [r[0] for r in B]; hw, zb, zs, dw, zc = (spline(ys, [r[i] for r in B]) for i in range(1, 6)); Y0, Y1 = ys[0], ys[-1]
AX = [-a for a in S["ax"]]; R = S["r"]; TW = S["tw"]; C0, C1, C2, C3 = (-S["cab"][i] for i in range(4)); H, RX = S["cab"][4], S["cab"][5]; LIFT = S.get("lift", 0.0); SEAT = -S["seat"]; REAR = -S["rear"] if "rear" in S else None; GAP = g("gap", 0.045); SQ = g("square", 0.0)
if REAR is None and not S.get("open") and not S.get("bed"): H += 0.05 # two-seaters get a slightly taller roof than their hitbox, so that there is a window to look out of
# ------------------------------------------------ the lower body
SH = {"belt": 0.66, "beltr": 0.015, "hollow": 0.022, "sill": 0.05, "shoulder": 0.035, "lean": 0.030, "wing": (0.030, 0.030), "wingl": (0.62, 0.70), "wingx": 0.52, "ridge": 0.012, "ridgex": 0.62, "ridger": 0.05, "valley": 0.35, "taper": (0.10, 0.07), "taperl": (0.60, 0.50), "waist": 0.012, "sweep": 0.0, "nose": MODERN, "tail": STERN, **digs(MODEL)}
def fillet(P, k=3, m=2): # a line through the points with each corner rounded by its own radius; always the same number of points, so that rows can be joined up
    q = []; n = len(P); ins = []
    for i, (x, z, r) in enumerate(P):
        p = Vector((x, z, 0))
        if i in (0, n - 1): ins.append((p, p, p)); continue
        a = Vector((*P[i - 1][:2], 0)) - p; b = Vector((*P[i + 1][:2], 0)) - p; ins.append((p + a.normalized() * min(r, a.length * 0.48) if a.length > 1e-6 else p, p, p + b.normalized() * min(r, b.length * 0.48) if b.length > 1e-6 else p))
    for i, (a, p, b) in enumerate(ins):
        if i in (0, n - 1): q.append(p)
        else: q += [a * (1 - t) ** 2 + p * 2 * t * (1 - t) + b * t * t for t in [j / k for j in range(k + 1)]]
        if i < n - 1: e = ins[i + 1][0]; q += [b.lerp(e, j / (m + 1)) for j in range(1, m + 1)]
    return q
NOSE, TAIL = (spline([p[0] for p in SH[k]], [p[1] for p in SH[k]]) for k in ("nose", "tail"))
def bump(y, a, half): t = min(1, abs(y - a) / half); return (1 - t * t) ** 2
def section(y):
    """Half of a slice through the car: sill, hollow door, fold line, shoulder, wing top, then the bonnet with its own ridge."""
    w, b, s, d, c = hw(y), zb(y), zs(y), dw(y), max(zc(y), zs(y) + 0.004)
    for e, tp, tl in ((Y1, SH["taper"][0], SH["taperl"][0]), (Y0, SH["taper"][1], SH["taperl"][1])): f = max(0, 1 - abs(y - e) / tl); w -= tp * f ** 2.2; d -= tp * 0.6 * f ** 2.2
    mid = bump(y, (AX[0] + AX[1]) / 2, (AX[0] - AX[1]) * 0.42); w -= SH["waist"] * mid; h = s - b; wf = SH["wing"][0] * bump(y, AX[0], SH["wingl"][0]) + SH["wing"][1] * bump(y, AX[1], SH["wingl"][1])
    hol = SH["hollow"] * (0.35 + 0.65 * mid); bl = b + (SH["belt"] + SH["sweep"] * (AX[0] - y) / (AX[0] - AX[1])) * h; on = min(1, max(0, (y - C0 + 0.15) / 0.35)); xw = d + (w - d) * SH["wingx"]
    return fillet([(0, b, 0), (w * 0.70, b, 0.05), (w - SH["sill"], b + 0.015, 0.03), (w - 0.012, b + 0.13 * h, 0.05), (w - hol - 0.006, b + 0.38 * h, 0.13), (w, bl, SH["beltr"]), (w - SH["lean"], s - 0.012, SH["shoulder"]), (xw, s + 0.012 + wf, 0.055), (d, s + (c - s) * SH["valley"] + wf * 0.25, 0.05), (d * SH["ridgex"], s + (c - s) * 0.80 + SH["ridge"] * on * min(1, max(0, (Y1 - y) / 0.6)), SH["ridger"]), (d * SH["ridgex"] * 0.62, c - 0.002, 0.05), (0, c, 0)])
def section_old(y, n=25):
    w, b, s, d, c = hw(y), zb(y), zs(y), dw(y), max(zc(y), zs(y) + 0.004); h = s - b; k = SQ
    P = [(0, b), (w * 0.6, b), (w - 0.05, b), (w - 0.012, b + 0.05 * h), (w, b + 0.22 * h), (w + g("belly", 0.0), b + 0.52 * h), (w - 0.004 - g("lean", 0.012), b + 0.80 * h), (w - (0.035 - 0.022 * k), s - 0.03 + 0.02 * k), (d + (w - d) * (0.45 + 0.4 * k), s + (c - s) * 0.25 + 0.012), (d * 0.86, s + (c - s) * 0.62 + 0.008), (d * 0.45, c), (0, c)]
    q = bspline([(x, z, 0) for x, z in P], n); q[0].x = 0; q[-1].x = 0; return q
def body():
    bm = bmesh.new(); rows = []; N = 112; yy = [Y0 + (Y1 - Y0) * (0.5 - 0.5 * cos(pi * (0.35 * (i / N) + 0.65 * (0.5 - 0.5 * cos(pi * i / N))))) if False else Y0 + (Y1 - Y0) * (0.62 * i / N + 0.38 * (0.5 - 0.5 * cos(pi * i / N))) for i in range(N + 1)]
    ends = []
    for e, y0, sg in ((0, Y0, -1), (1, Y1, 1)): ends.append([(y0 + sg * g("bulge", 0.03) * (1 - (1 - a) ** 2), 1 - a ** 1.6) for a in (0.15, 0.32, 0.5, 0.68, 0.84)])
    allr = [(p, k) for p, k in ends[0][::-1]] + [(y, 1.0) for y in yy] + ends[1]
    for y, k in allr:
        yc = min(max(y, Y0), Y1); q = section(yc); mz = (q[0].y + q[-1].y) / 2; ring = [Vector((p.x * k, y, mz + (p.y - mz) * k)) for p in q]
        for p in ring: # wheel arches swell a little
            for a in range(2):
                rr = math.hypot(p.y - AX[a], p.z - R[a]) - R[a] - GAP
                if rr > -0.12 and p.x > 0.5 * hw(yc): p.x += g("arch", 0.022) * math.exp(-(max(rr, 0) / 0.085) ** 2) * min(1, max(0, (hw(yc) * 1.0 - 0.0) and (p.z - zb(yc)) / 0.1))
            for zl, dep, ya, yb, wd in (): # the fold is part of the section now
                # folds pressed into the side
                if p.x > 0.7 * hw(yc) and ya < y < yb: f = min(1, (y - ya) / 0.35, (yb - y) / 0.35); z = zl[0] + (zl[1] - zl[0]) * (y - ya) / (yb - ya); t = (p.z - z) / wd; p.x -= dep * f * math.exp(-t * t) * (1 if t < 0 else 1 / (1 + 6 * t))
        for e, sg, pr in ((Y1, 1, NOSE), (Y0, -1, TAIL)): # the face leans and steps as the real one does, fading out along the wings
            f = max(0, 1 - max(0, (e - y) * sg) / (0.30 + 2.2 * max(p[1] for p in SH["nose" if sg > 0 else "tail"]))) ** 1.4
            if f > 0:
                for p in ring: p.y -= sg * f * pr(min(1, max(0, (p.z - zb(yc)) / (max(zc(yc), zs(yc)) - zb(yc)))))
        rows.append([bm.verts.new(p) for p in ring] + [bm.verts.new((-p.x, p.y, p.z)) for p in ring[-2:0:-1]])
    for A, B_ in zip(rows, rows[1:]):
        for i in range(len(A)): j = (i + 1) % len(A); bm.faces.new((A[i], A[j], B_[j], B_[i]))
    for r, y in ((rows[0], None), (rows[-1], None)):
        c = sum((v.co for v in r), Vector()) / len(r); c = bm.verts.new((0, c.y, c.z))
        for i in range(len(r)): bm.faces.new((r[i], r[(i + 1) % len(r)], c))
    near = [v for v in bm.verts if v.co.y > Y1 - g("soft", 0.14) or v.co.y < Y0 + g("soft", 0.14)]
    for _ in range(g("smooth", 1)): bmesh.ops.smooth_vert(bm, verts=near, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    return Skin(bm)
BODY = body()
# ------------------------------------------------ the cabin
deck = lambda y: zc(min(max(y, Y0), Y1))
base = lambda y: zs(y) + 0.012
kn = [(C3, deck(C3) - 0.005), (C2 + (C3 - C2) * 0.45, deck(C3) + (H - 0.02 - deck(C3)) * g("tail", 0.62)), (C2, H - 0.022), ((C1 + C2) / 2, H), (C1, H - 0.028), (C1 + (C0 - C1) * 0.5, deck(C0) + (H - 0.028 - deck(C0)) * g("screen", 0.56)), (C0, deck(C0) - 0.005)]
_h = spline([p[0] for p in kn], [p[1] for p in kn])
def top(y): return _h(y) if C3 <= y <= C0 else (deck(C0) - 0.005 - (y - C0) * 0.8 if y > C0 else deck(C3) - 0.005 - (C3 - y) * 0.8)
bw = lambda y: dw(y) + g("wide", 0.0)
def cabin(inn=0.0):
    bm = bmesh.new(); rows = []; N = 76; M = 21; e = 2 / g("corner", 5.0); ya, yb = C3 - 0.10, C0 + 0.10; mid = (C1 + C2) / 2; sweep = g("sweep", 0.16)
    for i in range(N + 1):
        y = ya + (yb - ya) * i / N; row = []; b0 = base(y) - 0.08
        lid = BODY.tree.ray_cast(Vector((0, y, 3)), Vector((0, 0, -1)))[0]; drop_ = max(0.0, base(y) - lid.z - 0.015) if lid and y < C3 + 0.12 else 0.0 # where a round tail falls away, the roof dives under it
        b0 -= drop_ * 1.5; sink = drop_ * 2.2 if drop_ else 0.0
        for k in range(M + 1):
            a = pi / 2 * k / M; cx = max(cos(a), 0) ** e; sz = max(sin(a), 0) ** e
            yh = y + sweep * cx * cx * (1 if y > mid else -0.6) * min(1, abs(y - mid) / 0.45); tz = max(top(yh) - inn - sink, b0 + 0.01) - 0.028 * cx * cx; z = b0 + (tz - b0) * sz
            xe = bw(y) - max(0, z - base(y)) / max(H - base(mid), 0.1) * (bw(mid) - RX) - inn; row.append(Vector((xe * cx, y, z)))
        rows.append([bm.verts.new(p) for p in row] + [bm.verts.new((-p.x, p.y, p.z)) for p in row[-2::-1]])
    for A, B_ in zip(rows, rows[1:]):
        for i in range(len(A) - 1): bm.faces.new((A[i], A[i + 1], B_[i + 1], B_[i]))
        bm.faces.new((A[-1], A[0], B_[0], B_[-1]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if v.co.z > base(min(max(v.co.y, Y0), Y1)) + 0.06], factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True); return Skin(bm)
CAB = cabin()
if os.environ.get("CLAY"): # only the shape, in seconds: CLAY=folder
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    def clay(bm, col):
        me = bpy.data.meshes.new("c"); bm.to_mesh(me); [setattr(p, "use_smooth", True) for p in me.polygons]; o = bpy.data.objects.new("c", me); o.color = (*col, 1); bpy.context.scene.collection.objects.link(o)
    clay(BODY.bm, (.55, .12, .10)); clay(CAB.bm, (.10, .11, .13))
    for a in range(2):
        for s in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=R[a] + GAP, depth=0.02, location=(s * (hw(AX[a]) - 0.03 + 0.045), AX[a], R[a]), rotation=(0, pi / 2, 0)); bpy.context.object.color = (.01, .01, .01, 1)
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=R[a], depth=TW[a], location=(s * (hw(AX[a]) - TW[a] / 2 + 0.035), AX[a], R[a]), rotation=(0, pi / 2, 0)); bpy.context.object.color = (.05, .05, .05, 1)
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light = "STUDIO"; sh.studio_light = "studio.sl"; sh.color_type = "OBJECT"; sh.show_cavity = True; sh.show_specular_highlight = True; sc.render.resolution_x, sc.render.resolution_y = 800, 420; sc.render.image_settings.file_format = "JPEG"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60
    for v, at in (("f", (4.4, 6.6, 2.0)), ("s", (9.0, 0, 0.9)), ("b", (-4.4, -6.6, 2.2))): cam.location = at; cam.rotation_euler = (Vector((0, 0, 0.55)) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.environ["CLAY"] + "/" + MODEL.replace(" ", "_") + "_" + v + ".jpg"; bpy.ops.render.render(write_still=True)
    sys.stdout.flush(); os._exit(0)
side, front, back, over = (View(BODY, n, u) for n, u in (((1, 0, 0), (0, 0, 1)), ((0, 1, 0), (0, 0, 1)), ((0, -1, 0), (0, 0, 1)), ((0, 0, 1), (0, 1, 0))))
cside, cover = View(CAB, (1, 0, 0)), View(CAB, (0, 0, 1), (0, 1, 0))
VIEWS = {"side": side, "front": front, "back": back, "over": over, "cside": cside, "cover": cover}
def view(v): # "front30" looks from 30 degrees round to the right, "front30/40" also from 40 degrees up
    if v in VIEWS: return VIEWS[v]
    b = "front" if v.startswith("front") else "back"; q = v[len(b):].split("/"); a = radians(float(q[0] or 0)); p = radians(float(q[1])) if len(q) > 1 else 0; sg = 1 if b == "front" else -1
    ye = Y1 - 0.12 if b == "front" else Y0 + 0.12; z = zs(ye) - 0.08; VIEWS[v] = View(BODY, (sin(a) * cos(p), sg * cos(a) * cos(p), sin(p))).corner((hw(ye), ye, z), z); return VIEWS[v]
# ---- windows: follow the roof line, a pillar's width inside it
def windows():
    P = min(g("pillar", 0.075), 0.050 if REAR is None else 0.062); C = [Vector((y, top(y) - 0.012)) for y in [C3 + (C0 - C3) * i / 160 for i in range(161)]]; inn = []
    for i in range(1, 160): t = (C[i + 1] - C[i - 1]).normalized(); inn.append(C[i] + Vector((t.y, -t.x)) * P)
    inn.sort(key=lambda p: p.x); lo = lambda y: base(y) + g("sill", 0.016)
    def zt(y):
        for a, b in zip(inn, inn[1:]):
            if a.x <= y <= b.x: return a.y + (b.y - a.y) * (y - a.x) / max(b.x - a.x, 1e-6)
        return -1
    wins = []
    for a, b in SPLIT:
        yy = [a + (b - a) * i / 60 for i in range(61)]; ok = [y for y in yy if zt(y) > lo(y) + g("tip", 0.05)]
        if len(ok) < 6 or ok[-1] - ok[0] < 0.10: continue
        tops = ok[::4] + ([ok[-1]] if (len(ok) - 1) % 4 else []); wins.append([(y, zt(y), 0.02 if 0 < i < len(tops) - 1 else 0.035) for i, y in enumerate(tops)][::-1] + [(y, lo(y), 0.03 if i in (0, 4) else 0) for i, y in enumerate([ok[0] + (ok[-1] - ok[0]) * k / 4 for k in range(5)])])
    return wins
TWO = REAR is None; BP = (SEAT + (REAR if REAR is not None else SEAT - 0.75)) / 2 + 0.08 # middle pillar
WEND = max(-S["cab"][6], C3 + 0.05) if S["cab"][6] < 8 else C3 + 0.05; OPEN = S.get("open", False)
SPLIT = [(WEND, C0)] if TWO else [(BP + 0.045, C0), (WEND + g("cpillar", 0.0), BP - 0.045)]
if g("quarter"): SPLIT = [SPLIT[0], (g("quarter") + 0.03, BP - 0.045), (WEND, g("quarter") - 0.03)]
WIN = [] if OPEN else windows()
def screen(ya, yb, inset, sgn):
    """The front or rear glass, seen square on."""
    a = Vector((0, ya, top(ya))); b = Vector((0, yb, top(yb))); d = (b - a).normalized(); n = Vector((0, -d.z, d.y)); n = n if n.z > 0 else -n; v = View(CAB, n, (0, 0, 1)); q = []
    def edge(y): z = top(y); return bw(y) - max(0, z - base(y)) / max(H - base((C1 + C2) / 2), 0.1) * (bw((C1 + C2) / 2) - RX)
    pa = v.flat(a + d * 0.055); pb = v.flat(b - d * g("header", 0.06)); wa = edge(ya) - inset; wb = edge(yb) - inset
    return v, [(-wa, pa[1], 0.05), (wa, pa[1], 0.05), (wb, pb[1], 0.06), (-wb, pb[1], 0.06)]
WS, ws = screen(C0, C1, g("apillar", 0.115), 1); RS, rs = screen(C3, C2, g("rpillar", 0.15), -1)
ribs = g("louvres") # some fast cars have slats instead of rear glass
def openings(d):
    q = [prism(cside, w, d, 0.03, "rubber") for w in WIN] + [prism(WS, ws, d, 0.05, "rubber", False)] + ([] if OPEN or g("norear") else [prism(RS, rs, d, 0.05, "rubber", False)]); q = [c for p in q for c in p]
    if OPEN: q.append(block((-1.5, Y0 - 0.2, 0.3), (1.5, C1 - 0.05, 3), "rubber"))
    return q
CAB2 = "paint2" if "roof" in S or g("roof2") else "paint"
under_ = lambda f: f.normal.z < -0.7 and all(v.co.z < base(min(max(v.co.y, Y0), Y1)) - 0.04 for v in f.verts)
shell(CAB, 0, CAB2, CAB2, openings(0.026), drop=lambda f, m, d: under_(f) if m != "rubber" else min(d) > 0.012 or (OPEN and abs(f.normal.y) > 0.9))
if "lining" not in mats: mat("lining", (.30, .29, .27), .9)
if "cream" not in mats: mat("cream", (.6, .61, .6), .4)
LOW3 = ("Vantiro GT", "Zenith", "Manta 427") # their pillars lie so flat that the trim has to reach further up into the roof
post = lambda f: bool(WIN) and MODEL not in LOW3 and f.calc_center_median().y > C1 + g("header", 0.06) + .015 and max(abs(v.co.x) for v in f.verts) > ws[2][0] - .10 # beside the windscreen
if not OPEN: shell(cabin(0.005), 0, "lining", "lining", openings(0.030), drop=lambda f, m, d: m == "rubber" or under_(f) or post(f), flip=True) # close behind the outer skin, so that no sky shows between it and the lining
LINE = cabin(0.024); shell(LINE, 0, "lining", "lining", openings(0.12), drop=lambda f, m, d: m == "rubber" or under_(f) or post(f), flip=True) # the windscreen pillars get their own smooth trim below
def unwrap(objs): # a side window's frame turns the corner at the front: cut off what lies over the windscreen
    for o in objs:
        bm = bmesh.new(); bm.from_mesh(o.data); bad = []
        for f in bm.faces:
            q = f.calc_center_median(); u, h = WS.flat(q); u -= WS.o[0]; h -= WS.o[1]; k = (h - ws[1][1]) / (ws[2][1] - ws[1][1])
            if q.y > C1 - .02 and -.15 < k < 1.12 and abs(u) < ws[1][0] + (ws[2][0] - ws[1][0]) * k - .004: bad.append(f)
        if bad: bmesh.ops.delete(bm, geom=bad, context="FACES"); bm.to_mesh(o.data)
        bm.free()
def pane(v, w, m, r=0.03, mir=True, trim="rubber"):
    n0 = len(parts.get("hull", ()))
    lay(v, grow(w, 0.022 if mir else 0.018), [grow(w, -0.010 if mir else -0.004)], t=0.016, off=-0.036, m="lining", r=r + 0.02, mirror=mir, bev=0.005) # the moulding round the window indoors
    for o in parts["hull"][n0:]: o["inside"] = 1
    lay(v, grow(w, 0.007), [grow(w, -0.013)], t=0.012, off=0.001, m=trim, r=r, mirror=mir, bev=0.004); lay(v, grow(w, -0.002), t=0.004, off=-0.008, m=m, part="glass", r=r, mirror=mir, bev=0.001, step=0.10, seg=1)
    if mir: unwrap(parts["hull"][n0:])
for i, w in enumerate(WIN): pane(cside, w, "glass" if i == 0 else g("privacy", "glass"), trim=g("wintrim", "rubber"))
pane(WS, ws, "glass", 0.05, False)
if not OPEN and not g("norear"): pane(RS, rs, g("privacy", "glass"), 0.05, False)
def wtop(w, y): # the top edge of a side window
    q = sorted(p[:2] for p in w[:-5]); return next((a[1] + (b[1] - a[1]) * (y - a[0]) / max(b[0] - a[0], 1e-6) for a, b in zip(q, q[1:]) if a[0] <= y <= b[0]), q[0][1] if y < q[0][0] else q[-1][1])
def strip(rows, m, part="hull"): # a smooth sheet through rows of points, seen from the seats
    for s in (1, -1):
        bm = bmesh.new(); vs = [[bm.verts.new((p.x * s, p.y, p.z)) for p in r] for r in rows]; mid = Vector((0, (C0 + C2) / 2, H - 0.45))
        for A, B_ in zip(vs, vs[1:]):
            for i in range(len(A) - 1): bm.faces.new((A[i], A[i + 1], B_[i + 1], B_[i]))
        bm.normal_update()
        if sum((mid - f.calc_center_median()).dot(f.normal) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        me = bpy.data.meshes.new("strip"); bm.to_mesh(me); bm.free(); put(me, m, part, smooth=80); parts[part][-1]["inside"] = 1
if WIN and not OPEN:
    w0 = WIN[0]; yf = max(p[0] for p in w0); lo_ = lambda y: base(y) + g("sill", 0.016); ye = yf
    while ye > yf - 0.20 and wtop(w0, ye) - lo_(ye) < 0.15: ye -= 0.01
    if yf - ye > 0.03: # the sharp front corner of the window is a solid panel, which carries the mirror
        q = [(ye, lo_(ye) - .004, 0), (yf + .004, lo_(yf) - .004, 0), (yf + .004, wtop(w0, yf) + .004, 0)] + [(yf + (ye - yf) * i / 4, wtop(w0, yf + (ye - yf) * i / 4) + .006, 0) for i in range(1, 5)]
        lay(cside, q, t=.010, off=-.001, m="plastic", r=0, step=.05); n0 = len(parts["hull"]); lay(cside, grow(q, .012), t=.010, off=-.048, m="plastic", r=0, step=.05); unwrap(parts["hull"][n0:])
        for o in parts["hull"][n0:]: o["inside"] = 1
    up_ = .13 if MODEL in LOW3 else 0.0; tp = [p for p in ([(yf + .01, wtop(w0, yf))] + [p[:2] for p in w0[:-5]]) if p[0] > C1 - .02 - up_]; tp.append((C1 - .03 - up_, wtop(w0, C1 - .03 - up_))); rows = [] # the trim down the windscreen pillar, from glass to glass
    def along(P, t):
        L_ = [math.dist(a, b) for a, b in zip(P, P[1:])]; d = t * sum(L_)
        for a, b, l in zip(P, P[1:], L_):
            if d <= l or b is P[-1]: k = min(1, d / max(l, 1e-6)); return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)
            d -= l
    for i in range(25):
        t = i / 24; a, na = WS.hit(ws[1][0] + (ws[2][0] - ws[1][0]) * t - .030, ws[1][1] + (ws[2][1] + .03 + up_ * .7 - ws[1][1]) * t); u, v_ = along(tp, t); b, nb = cside.hit(u, v_ - .008)
        rows.append([a - na * .022, a - na * .042, a.lerp(b, .3) - na.lerp(nb, .3).normalized() * .050, a.lerp(b, .7) - na.lerp(nb, .7).normalized() * .050, b - nb * .042, b - nb * .022])
    import numpy as np
    ts = [i / 24 for i in range(25)]; te = [-.07 + 1.10 * i / 24 for i in range(25)]; fit = [[np.polyval(np.polyfit(ts, [r_[k][ax] for r_ in rows], 3), te if k < 3 else [min(t, 1.0) for t in te]) for ax in range(3)] for k in range(6)] # one clean curve for each edge
    rows = [[Vector((fit[k][0][i], fit[k][1][i], fit[k][2][i])) for k in range(6)] for i in range(25)]
    strip(rows, "lining")
if not TWO: # black middle pillar
    zt = top(BP) - 0.075; zl = base(BP) + 0.02; lay(cside, [(BP - 0.044, zl, 0), (BP + 0.044, zl, 0), (BP + 0.040, zt, 0), (BP - 0.040, zt, 0)], t=0.006, off=0.002, m="gloss", r=0.004)
# ------------------------------------------------ holes in the body
cuts = []
for a in range(2):
    for s in (-1, 1): cuts.append(drum((AX[a], R[a]), R[a] + GAP, *( (0.50, 1.4) if s > 0 else (-1.4, -0.50))))
TUB = (C3 + 0.10 if not TWO else max(C3 + 0.1, SEAT - 0.52)) if not S.get("bed") else C3 + 0.06
x0 = min(dw(C0), dw(TUB), dw(SEAT)) - 0.035
ty = [TUB + (C0 - 0.05 - TUB) * i / 12 for i in range(13)]; cuts.append(prism(over, [(-dw(y) + 0.014, y) for y in ty] + [(dw(y) - 0.014, y) for y in ty[::-1]], 0.16, 0.0, "plastic", False)[0]) # the opening follows the curve of the doors
if S.get("bed"): b = S["bed"]; cuts.append(block((-dw(-2) + 0.02, -b[1] + 0.06, b[2] - 0.12), (dw(-2) - 0.02, -b[0] - 0.05, 2.5), "paint"))
HOLES = []
def hole(vn, q, depth, r, m="under", mir=True): cuts.extend(prism(view(vn), q, depth, r, m, mir))
for L in g("lamps", ()): hole(L[0], L[1], L[3] if len(L) > 3 else 0.055, L[2])
for L in g("tails", ()): hole(L[0], L[1], 0.03, L[2])
for G in g("grilles", ()): hole(G[0], G[1], G[3], G[2], "under", G[5])
shell(BODY, 0.018, "paint", "under", cuts)
# ---- lamps
def ell(cx, cy, r, n=24): return [(cx + r * cos(2 * pi * i / n), cy + r * sin(2 * pi * i / n), 0) for i in range(n)]
def bulb(v, c, r, deep, kind):
    p, n = v.hit(*c); n = (n * 0.3 + v.n).normalized(); 
    for s in (1, -1):
        at = p - n * deep; ax = n.copy()
        if s < 0: at = Vector((-at.x, at.y, at.z)); ax.x *= -1
        M = Matrix.Translation(at) @ ax.to_track_quat('X', 'Z').to_matrix().to_4x4()
        def spin(prof, m, k=28):
            nn = len(parts.get("_t", [])); lathe(prof, (0, 0, 0), m, "_t", 'x', k)
            for o in parts.pop("_t"): o.data.transform(M); parts.setdefault("hull", []).append(o)
        if kind == "proj": spin([(-0.03, 0.0), (-0.03, r * 1.12), (0.008, r * 1.25), (0.010, r * 1.05), (0.0, r)], "bright"); spin([(-0.005, r), (0.008, r * 0.85), (0.018, r * 0.5), (0.021, 0)], "lamp")
        else: spin([(-0.05, 0), (-0.045, r * 0.4), (-0.02, r * 0.85), (0.012, r)], "bright", 36); spin([(-0.045, r * 0.30), (0.0, r * 0.28), (0.006, 0)], "lamp")
mats["lamp"] = mat("lamp", (0.9, 0.95, 1.0), 0.05)
for L in g("lamps", ()):
    v = view(L[0]); q = L[1]; kind = L[4] if len(L) > 4 else {}; dp = L[3] if len(L) > 3 else 0.055
    lay(v, grow(q, 0.004), [grow(q, -0.007)], t=0.008, off=0.0005, m=kind.get("rim", "gloss"), r=L[2], bev=0.002, step=0.04)
    lay(v, grow(q, -0.003), t=0.003, off=-0.004, m="lens", part="glass", r=L[2], bev=0.001, step=0.04)
    for c in kind.get("round", ()): bulb(v, c[:2], c[2], dp * 0.55, "round")
    for c in kind.get("proj", ()): bulb(v, c[:2], c[2], dp * 0.6, "proj")
    for d in kind.get("strip", ()): lay(v, d, t=0.012, off=-0.022, m="lamp", r=0.004, step=0.04)
    for d in kind.get("amber", ()): lay(v, d, t=0.012, off=-0.022, m="amber", r=0.006, step=0.04)
for L in g("tails", ()):
    v = view(L[0]); q = L[1]; kind = L[3] if len(L) > 3 else {}
    lay(v, grow(q, -0.002), t=0.012, off=-0.006, m=kind.get("m", "red"), r=L[2], bev=0.004, step=0.04)
    for d, m in kind.get("inner", ()): lay(v, d, t=0.006, off=0.002, m=m, r=0.008, step=0.04)
    if kind.get("rim"): lay(v, grow(q, 0.006), [grow(q, -0.004)], t=0.010, off=0.001, m=kind["rim"], r=L[2], bev=0.003, step=0.04)
# ---- grilles: a frame and something behind it
for vn, q, r, deep, kind, mir in g("grilles", ()):
    v = view(vn); us = [p[0] for p in q]; vs = [p[1] for p in q]; u0, u1, v0, v1 = min(us), max(us), min(vs), max(vs); fr = kind.get("frame", "gloss")
    if fr: lay(v, grow(q, kind.get("fw", 0.010)), [grow(q, -0.004)], t=0.014, off=0.002, m=fr, r=r, mirror=mir, step=0.05)
    inside = lambda x, z: sum(((q[i][1] > z) != (q[i - 1][1] > z)) and (x < (q[i - 1][0] - q[i][0]) * (z - q[i][1]) / (q[i - 1][1] - q[i][1]) + q[i][0]) for i in range(len(q))) % 2 == 1
    m = kind.get("m", "plastic"); st = kind.get("step", 0.035); k = kind["k"]; w = kind.get("w", 0.006); dd = -deep * 0.45
    def runs(fixed, a, b, up): # the lengths of a straight line that lie inside the shape
        pts = [a + (b - a) * i / 60 for i in range(61)]; on = [inside(*((fixed, t) if up else (t, fixed))) for t in pts]; out = []; s0 = None
        for t, o in zip(pts, on):
            if o and s0 is None: s0 = t
            if not o and s0 is not None: out.append((s0, t)); s0 = None
        if s0 is not None: out.append((s0, pts[-1]))
        return [x for x in out if x[1] - x[0] > 0.015]
    if k in ("slats", "mesh", "egg"):
        n = max(1, int((v1 - v0) / st))
        for i in range(1, n + 1):
            z = v0 + (v1 - v0) * (i - 0.5) / n
            for a, b in runs(z, u0, u1, False): lay(v, [(a, z - w / 2, 0), (b, z - w / 2, 0), (b, z + w / 2, 0), (a, z + w / 2, 0)], t=kind.get("t", 0.012), off=dd, m=m, r=0, mirror=mir, bev=0.001, step=0.12, seg=1)
    if k in ("bars", "mesh", "egg"):
        n = max(1, int((u1 - u0) / st))
        for i in range(1, n + 1):
            x = u0 + (u1 - u0) * (i - 0.5) / n
            for a, b in runs(x, v0, v1, True): lay(v, [(x - w / 2, a, 0), (x + w / 2, a, 0), (x + w / 2, b, 0), (x - w / 2, b, 0)], t=kind.get("t", 0.012), off=dd - (0.004 if k != "bars" else 0), m=m, r=0, mirror=mir, bev=0.001, step=0.12, seg=1)
# ---- shut lines
db = lambda y: zb(y) + 0.085 + g("doorlow", 0.0); dz = lambda y: zs(y) - 0.004
DF, DR = C0 + g("doorfront", 0.03), (max(SEAT - 0.46, AX[1] + R[1] + GAP + 0.06) if TWO else BP)
def door(a, b, ra=0): # a in front, b behind
    top_ = [(b, dz(b)), (b, db(b) + 0.05), (b + 0.05, db(b)), (a - 0.05, db(a)), (a, db(a) + 0.05), (a + g("doorlean", 0.0), dz(a))]; line(side, top_)
door(DF, DR)
if not TWO: E = max(C2 + 0.02, AX[1] - 0.02); line(side, [(E, dz(E))] + [(AX[1] + (R[1] + GAP + 0.035) * cos(radians(t)), R[1] + (R[1] + GAP + 0.035) * sin(radians(t))) for t in range(84, 20, -6) if AX[1] + (R[1] + GAP + 0.035) * cos(radians(t)) > E - 0.0] + [(max(E, AX[1] + (R[1] + GAP + 0.05)), db(BP) + 0.02 if db(BP) + 0.02 > 0 else 0), (BP, db(BP))])
for ln in g("lines", ()): line(view(ln[0]), ln[1], ln[2] if len(ln) > 2 else 0.006, mirror=ln[3] if len(ln) > 3 else True)
for v, ye, sg, ax, k in ((front, Y1, -1, 0, "bumpf"), (back, Y0, 1, 1, "bumpr")): # where the bumpers join
    if g(k) == 0: continue
    y = ye + sg * 0.16; z = g(k, zb(y) + 0.60 * (zs(y) - zb(y))); w = hw(y) - 0.03; line(v, [(-w, z), (w, z)], mirror=False); a = AX[ax] - sg * (R[ax] + GAP + 0.03); line(side, [(a, z), (ye + sg * 0.12, z)])
    z = zb(ye) + 0.035; w = hw(ye) * 0.9; lay(v, [(-w, z, .01), (w, z, .01), (w * 0.96, z + 0.05, .01), (-w * 0.96, z + 0.05, .01)], t=0.014, off=0.002, m=g("valance", "plastic"), r=0.01, mirror=False)
bx = lambda y, k=0.035: dw(y) + k
if not g("nobonnet"): ya, yb = C0 + 0.02, Y1 - max(g("bonnet", 0.22), SH["nose"][-1][1] * 1.25 + 0.14); line(over, [(bx(ya), ya)] + [(bx(ya + (yb - ya) * i / 8), ya + (yb - ya) * i / 8) for i in range(1, 9)] + [(bx(yb) * 0.6, yb + 0.03), (0, yb + 0.035)])
if g("boot") and not S.get("bed"): ya, yb = C3 - 0.02, Y0 + 0.05 + SH["tail"][-1][1] * 1.2; dq = SH["taper"][1] + 0.01; line(over, [(bx(ya, 0.0), ya), (bx(yb, 0.0), yb)]); line(back, [(dw(yb) - dq, zs(Y0) - 0.05), (dw(yb) - 0.02 - dq, g("boot")), (0, g("boot"))])
for a in range(2): # rolled lip round each wheel
    q = [(AX[a] + (R[a] + GAP + k) * cos(radians(t)), R[a] + (R[a] + GAP + k) * sin(radians(t)), 0) for k, ts in ((-0.001, range(-14, 195, 6)), (g("lip", 0.012), range(194, -15, -6))) for t in ts if R[a] + (R[a] + GAP + k) * sin(radians(t)) > zb(AX[a]) + 0.0]
    lay(side, q, t=g("lipt", 0.010), off=0.001, m=g("lipm", "paint"), r=0, step=0.5, bev=0.004)
    bm = bmesh.new(); rr = R[a] + GAP + 0.004; rows = [[bm.verts.new((x, AX[a] + rr * cos(radians(t)), R[a] + rr * sin(radians(t)))) for x in (0.42, hw(AX[a]) - 0.012)] for t in range(-20, 201, 10)]
    for A, B_ in zip(rows, rows[1:]): bm.faces.new((A[0], A[1], B_[1], B_[0]))
    bm.faces.new([r_[0] for r_ in rows]); bm2 = bm.copy(); bmesh.ops.reverse_faces(bm2, faces=bm2.faces); me = bpy.data.meshes.new("t"); bm2.to_mesh(me); bm.from_mesh(me); bm2.free(); mm = bpy.data.meshes.new("liner")
    for s in (1, -1):
        for vv in bm.verts: vv.co.x = abs(vv.co.x) * s
        mm = bpy.data.meshes.new("liner"); bm.to_mesh(mm); put(mm, "under", "hull")
    bm.free()
# ---- sills, handles, mirrors, wipers, plates, pipes
if g("skirt"): y0, y1 = AX[1] + R[1] + GAP + 0.015, AX[0] - R[0] - GAP - 0.015; k = g("skirt"); lay(side, [(y0, zb(0) + 0.012, 0), (y1, zb(0) + 0.012, 0), (y1, zb(0) + k, 0.02), (y0, zb(0) + k, 0.02)], t=0.022, off=0.004, m=g("skirtm", "plastic"), r=0.01, bev=0.008)
for i, y in enumerate([DR + 0.14] + ([] if TWO else [E + 0.15])):
    z = zs(y) - g("handle", 0.085); lay(side, [(y - 0.095, z - 0.022), (y + 0.095, z - 0.022), (y + 0.095, z + 0.022), (y - 0.095, z + 0.022)], t=0.004, off=0.0, m="under", r=0.018, step=0.05)
    if g("handlek", "bar") == "bar": p, n = side.hit(y, z); box((0.016, 0.175, 0.020), p + n * 0.020, g("handlem", "paint"), mirror=True, bev=0.007, seg=3); [box((0.024, 0.02, 0.016), side.hit(y + d, z)[0] + n * 0.008, g("handlem", "paint"), mirror=True, bev=0.004) for d in (-0.07, 0.07)]
    else: lay(side, [(y - 0.082, z - 0.013), (y + 0.082, z - 0.013), (y + 0.082, z + 0.013), (y - 0.082, z + 0.013)], t=0.008, off=0.003, m=g("handlem", "paint"), r=0.011, step=0.05)
my = C0 - g("mirror", 0.36); mz = base(my) + 0.075 + g("mirrorup", 0.0); mx = dw(my) + 0.16 + g("mirrorout", 0.0)
box((0.20, 0.10, 0.125) if not SQ else (0.17, 0.09, 0.19), (mx, my, mz + SQ * 0.04), g("mirrorm", "paint"), mirror=True, bev=0.042, seg=5, rot=(0, 0, 10)); box((0.17, 0.006, 0.098) if not SQ else (0.14, 0.006, 0.16), (mx - 0.009, my - 0.0505 if not SQ else my - 0.046, mz + SQ * 0.04), "bright", mirror=True, bev=0.0025, rot=(0, 0, 10)); rod((dw(my) - 0.02, my + 0.03, base(my) + 0.015), (mx - 0.05, my + 0.015, mz - 0.03), 0.014, "plastic", n=8, mirror=True)
for s in g("wipers", (-1, 1)):
    a = WS.at(0.012); vb = ws[0][1]; wx = ws[1][0]; p0 = Vector(a(s * wx * 0.18 + 0.12, vb + 0.0, 0)); p1 = Vector(a(s * wx * 0.18 - wx * 0.35, vb + 0.10, 0)); rod(p0, p1, 0.006, "plastic", n=6); f = WS.at(0.008); q = [Vector(f(s * wx * 0.18 - wx * 0.62 + wx * 0.85 * i / 6, vb + 0.055 + 0.01 * i / 6, 0)) for i in range(7)]; tube(q, 0.006, "rubber", n=1, bend=0.005)
for o in [o for o in parts["hull"] if o.data.materials[0].name == "bright"][-2:]: o["inside"] = 1 # nobody drives with dirty mirrors
fz = g("platef"); bz = g("plateb", zb(Y0) + 0.18)
def number(v, z, s):
    """A number plate on a plinth, clear of the bodywork along its whole width."""
    ys = [v.hit(x, z + dz)[0].y for x in (-0.23, -0.12, 0, 0.12, 0.23) for dz in (-0.055, 0, 0.055)]; far = max(ys, key=lambda y: y * s); near = min(ys, key=lambda y: y * s); d = min(abs(far - near), 0.08)
    box((0.48, 0.012 + d, 0.12), (0, far - s * (d / 2 - 0.004), z), "plastic", bev=0.004); box((0.46, 0.010, 0.10), (0, far + s * 0.011, z), "plate", bev=0.003)
if fz: number(front, fz, 1)
number(back, bz, -1)
for x, z, r in g("pipes", ()):
    p, n = back.hit(x, z); y = p.y - 0.02
    for s in ((1, -1) if x else (1,)): lathe([(0.0, r), (0.10, r), (0.10, r * 0.86), (0.0, r * 0.84), (0.0, r)], (s * x, y, z), "bright", axis='y', n=28); lathe([(0.03, r * 0.85), (0.031, 0)], (s * x, y, z), "under", axis='y', n=20)
# ---- anything laid on: stripes, vents, bumpers, badges
for vn, q, r, off, t, m, mir in g("trims", ()): lay(view(vn), q, t=t, off=off, m=m, r=r, mirror=mir, step=0.05, bev=min(0.006, t * 0.4))
for a in g("boxes", ()): box(a[0], a[1], a[2], rot=a[3] if len(a) > 3 else (0, 0, 0), bev=a[4] if len(a) > 4 else 0.01, seg=3, mirror=a[5] if len(a) > 5 else True)
for a in g("tubes", ()): tube(a[0], a[1], a[2], mirror=a[3], bend=a[4])
# ------------------------------------------------ inside
N0 = len(parts["hull"])
L = LIFT; FZ = 0.19 + L; EYE = (0.36, H - (0.19 if REAR is not None and not LIFT else 0.13), SEAT - 0.02)
wide = dw(SEAT) - 0.05; DASH = EYE[2] + 0.60; dt = min(zs(DASH) - 0.0, EYE[1] - 0.30); SW = (-0.36, EYE[2] + 0.40, EYE[1] - 0.45)
trim = g("trim", "leather")
YK = REAR - 0.30 if REAR is not None else TUB; KICK = 0.20 if TUB < YK - 0.08 else 0.0; YK = YK if KICK else TUB # behind the back seat the floor steps up over the axle, as the bodywork under it does
box((wide * 2 + 0.05, C0 + 0.18 - YK, 0.02), (0, (C0 + 0.18 + YK) / 2, FZ), "seat", bev=0); box((wide * 2, 0.02, 0.9), (0, C0 + 0.12, FZ + 0.40 - 0.05), "under", bev=0) if False else None
if KICK: box((wide * 2, YK - TUB, 0.02), (0, (YK + TUB) / 2, FZ + KICK), "seat", bev=0); box((wide * 2, 0.02, KICK), (0, YK, FZ + KICK / 2), "seat", bev=0)
yb = TUB + 0.03; wb_ = min(wide * 2 + 0.04, bw(yb) * 2 - 0.12); hits = [BODY.tree.ray_cast(Vector((x, y, 3)), Vector((0, 0, -1)))[0] for x in (wb_ / 2, wb_ / 2 - 0.08) for y in (yb - 0.015, yb + 0.015)]; tb_ = min([zs(yb) - 0.04] + [q.z - 0.03 for q in hits if q]) # its corners stay under the bodywork
box((wb_, 0.03, tb_ - FZ - KICK + 0.02), (0, yb, (tb_ + FZ + KICK) / 2), "seat", bev=0.008)
if not OPEN and not S.get("bed") and TUB - C3 > 0.12: # carpet over the bodywork behind the seats, or its paint shows indoors
    y_ = next((C3 + k * 0.02 for k in range(200) if top(C3 + k * 0.02) - zs(C3 + k * 0.02) > 0.13), TUB) # only where the roof is well clear of it, or it would show outside
    yy_ = [y_ + (TUB + 0.03 - y_) * k / 8 for k in range(9)]; lay(over, [(-(bw(y) - 0.060), y, 0) for y in yy_] + [(bw(y) - 0.060, y, 0) for y in yy_[::-1]], t=0.006, off=0.006, m="seat", r=0, mirror=False, bev=0.001, step=0.08)
fw = max(C0 + 0.02, DASH + 0.25); box((wide * 2, 0.02, dt - FZ - 0.05), (0, fw, (dt + FZ) / 2 - 0.03), "under", bev=0)
if True: # door cards with an armrest, a pull, switches, a speaker and a pocket
    y0, y1 = TUB + 0.02, C0 + 0.02; 
    def zt_(y): # never higher than the bodywork just outside it, which falls away at a round tail
        q = BODY.tree.ray_cast(Vector((dw(y) - 0.05, y, 3)), Vector((0, 0, -1)))[0]; z = base(min(max(y, Y0), Y1)) + 0.012; return min(z, q.z + 0.012) if q and y < C3 + 0.40 else z
    plate([(y0, FZ, 0), (y1, FZ, 0), (y1, zt_(y1) - 0.02, 0)] + [(y1 + (y0 - y1) * i / 6, zt_(y1 + (y0 - y1) * i / 6) - 0.02, 0) for i in range(1, 6)] + [(y0, zt_(y0) - 0.02, 0)], t=0.02, bev=0.004, f=lambda u, v, w: (dw(u) - 0.035 - 0.0 * v + w, u, v), cuts=[('u', [y0 + (y1 - y0) * k / 14 for k in range(1, 14)])], m="plastic", r=0, mirror=True)
    sill = lambda y: zs(y) + max(0.012, (max(zc(y), zs(y) + 0.004) - zs(y)) * max(SH["valley"], 0) + 0.25 * max(SH["wing"][0] * bump(y, AX[0], SH["wingl"][0]) + SH["wing"][1] * bump(y, AX[1], SH["wingl"][1]), 0)) + 0.006
    ys_ = max(y0, min(p[0] for w in WIN for p in w) + 0.07) if WIN else y0; sy_ = [ys_ + (y1 - ys_) * i / 16 for i in range(17)]; tube([(min(dw(y) - 0.040, bw(y) - 0.052), y, sill(y) - 0.022) for y in sy_], 0.034, "plastic", mirror=True, n=12, bend=0) # a padded top to the door, right up to the glass
    def card(a, b): # a in front, b behind
        h = dt - FZ; ln = a - b; mid = (a + b) / 2; pl = lambda q, off, m, t_=0.014, r=0.03: plate([(y, z, r) for y, z in q], t=t_, bev=0.005, f=lambda u, v, w: (dw(u) - off + w, u, v), cuts=[('u', [b + ln * k / 8 for k in range(1, 8)])], m=m, r=r, mirror=True)
        pl([(b + .04, FZ + .50 * h), (a - .04, FZ + .56 * h), (a - .06, FZ + .84 * h), (b + .05, FZ + .84 * h)], 0.050, trim); pl([(b + .05, FZ + .05), (a - .22, FZ + .05), (a - .26, FZ + .25 * h), (b + .07, FZ + .25 * h)], 0.074, "plastic", 0.012); pl([(b + .05, FZ + .03), (a - .03, FZ + .03), (a - .03, FZ + .36 * h), (b + .05, FZ + .36 * h)], 0.048, "seat", 0.010, 0.02)
        am = b + ln * 0.44; box((0.085, ln * 0.62, 0.050), (dw(am) - 0.088, am, FZ + .46 * h), trim, bev=0.020, seg=4, mirror=True); tube([(dw(am) - .055, am + ln * .20, FZ + .47 * h), (dw(am) - .098, am + ln * .22, FZ + .62 * h), (dw(am) - .098, am + ln * .30, FZ + .70 * h), (dw(am) - .055, am + ln * .33, FZ + .72 * h)], 0.011, "plastic", mirror=True, n=8, bend=0.03)
        for k in range(3): box((0.024, 0.026, 0.008), (dw(am) - 0.092, am + ln * 0.24 - k * 0.036, FZ + .46 * h + 0.027), "gloss", bev=0.003, mirror=True)
        hy = a - ln * 0.20; box((0.006, 0.120, 0.040), (dw(hy) - 0.060, hy, FZ + .74 * h), "plastic", bev=0.010, mirror=True); box((0.012, 0.085, 0.016), (dw(hy) - 0.068, hy - .008, FZ + .745 * h), "bright", bev=0.005, seg=3, mirror=True)
        py = a - .115
        if ln > .55: lathe([(0, .078), (-.010, .078), (-.012, .070), (-.004, .068)], (dw(py) - 0.056, py, FZ + .20 * h + .02), "steel", axis='x', n=36, mirror=True); lathe([(-.005, .069), (-.006, 0)], (dw(py) - 0.056, py, FZ + .20 * h + .02), "under", axis='x', n=36, mirror=True); [lathe([(-.007, rr), (-.010, rr - .003), (-.007, rr - .006)], (dw(py) - 0.056, py, FZ + .20 * h + .02), "steel", axis='x', n=28, mirror=True) for rr in (.056, .042, .028, .014)]
    card(min(DF, DASH + 0.02), DR if TWO else BP)
    if not TWO: card(BP - 0.06, max(TUB + 0.05, REAR - 0.30))
# dashboard: a soft top, a cowl over the dials, a screen, vents and a glovebox
box((wide * 2 + 0.02, fw - DASH + 0.05, 0.07), (0, (fw + DASH) / 2 - 0.02, dt - 0.035), "plastic", bev=0.03, seg=4); box((wide * 2, 0.16, 0.20), (0, DASH + 0.075, dt - 0.15), "plastic", bev=0.04, seg=4); box((wide * 2 - 0.02, 0.03, 0.055), (0, DASH - 0.008, dt - 0.115), trim, bev=0.012, seg=3)
box((0.36, 0.20, 0.035), (-0.36, DASH - 0.010, dt + 0.052), "plastic", bev=0.016, seg=4); box((0.32, 0.10, 0.115), (-0.36, DASH + 0.008, dt - 0.012), "plastic", bev=0.02, seg=3); 
if g("dials", "screen") == "screen": box((0.28, 0.008, 0.092), (-0.36, DASH - 0.044, dt - 0.012), "gloss", bev=0.003); box((0.26, 0.006, 0.076), (-0.36, DASH - 0.048, dt - 0.012), "screen", bev=0.002)
else:
    for x in (-0.43, -0.29): lathe([(0.0, 0.043), (0.014, 0.046), (0.014, 0.038), (0.002, 0.037)], (x, DASH - 0.040, dt - 0.012), "bright", axis='y', n=28, rot=(0, 0, 180)); lathe([(0.0, 0.038), (0.003, 0.0)], (x, DASH - 0.044, dt - 0.012), "screen", axis='y', n=24, rot=(0, 0, 180))
if g("dials", "screen") == "screen": box((0.26, 0.014, 0.15), (0.02, DASH - 0.058, dt - 0.035), "gloss", bev=0.006); box((0.24, 0.004, 0.13), (0.02, DASH - 0.066, dt - 0.035), "screen", bev=0.001)
else: box((0.20, 0.012, 0.06), (0.02, DASH - 0.022, dt - 0.16), "gloss", bev=0.004)
for x in (-0.62, -0.10, 0.14, 0.62):
    if abs(x) < wide - 0.08:
        box((0.095, 0.012, 0.045), (x, DASH - 0.012, dt - 0.17 if abs(x) < 0.3 else dt - 0.075), "gloss", bev=0.008)
        for i in range(3): box((0.08, 0.008, 0.004), (x, DASH - 0.020, (dt - 0.17 if abs(x) < 0.3 else dt - 0.075) - 0.012 + i * 0.012), "steel", bev=0.001)
CY0, CY1 = SEAT - 0.30, DASH + 0.05; box((0.21, CY1 - CY0, 0.24), (0, (CY0 + CY1) / 2, FZ + 0.12), "plastic", bev=0.03, seg=3); box((0.19, 0.30, 0.06), (0, SEAT - 0.10, FZ + 0.27), trim, bev=0.025, seg=4); box((0.15, 0.34, 0.006), (0, SEAT + 0.26, FZ + 0.242), "gloss", bev=0.002)
rod((0.0, SEAT + 0.30, FZ + 0.24), (0.0, SEAT + 0.28, FZ + 0.35), 0.008, "bright"); lathe([(-0.03, 0), (-0.025, 0.018), (0.0, 0.024), (0.022, 0.016), (0.027, 0)], (0.0, SEAT + 0.28, FZ + 0.365), "gloss", axis='z', n=18)
def seat(x, y, sport, top_):
    hb = max(0.46, min(0.62, top_ - (FZ + 0.30) - 0.20)); sb = -14 if not sport else -20
    box((0.47, 0.50, 0.13), (x, y + 0.03, FZ + 0.16), trim, bev=0.05, seg=4, rot=(5, 0, 0)); [box((0.085, 0.46, 0.10), (x + s * 0.205, y + 0.02, FZ + 0.215), trim, bev=0.04, seg=4, rot=(5, 0, 0)) for s in (-1, 1)]
    M = Matrix.Translation((x, y - 0.20, FZ + 0.20)) @ Matrix.Rotation(radians(-sb), 4, 'X')
    def b(size, at, m, bev, seg=4): box(size, (0, 0, 0), m, "_s", bev=bev, seg=seg); o = parts.pop("_s")[0]; o.data.transform(M @ Matrix.Translation(at)); parts["hull"].append(o)
    b((0.46, 0.12, hb), (0, -0.02, hb / 2), trim, 0.05); [b((0.08, 0.12, hb * 0.78), (s * 0.20, 0.045, hb * 0.45), trim, 0.036) for s in (-1, 1)]; b((0.30, 0.02, hb * 0.8), (0, -0.085, hb * 0.5), "plastic", 0.008)
    for i in range(3): b((0.26, 0.012, hb * 0.18), (0, 0.040, hb * (0.26 + i * 0.22)), trim, 0.005, 2)
    if sport: b((0.27, 0.085, 0.17), (0, -0.01, hb + 0.045), trim, 0.036)
    else: b((0.27, 0.085, 0.16), (0, 0.0, hb + 0.10), trim, 0.036); [b((0.012, 0.012, 0.10), (s * 0.06, -0.01, hb + 0.02), "bright", 0.002, 1) for s in (-1, 1)]
for sx in (-0.36, 0.36): seat(sx, SEAT - 0.02, TWO, H - 0.08)
if REAR is not None:
    if g("bench", 1): # one long seat in the back
        w = min(wide * 2 - 0.16, 1.24); box((w, 0.48, 0.15), (0, REAR + 0.02, FZ + 0.16), trim, bev=0.05, seg=4, rot=(5, 0, 0)); box((w, 0.13, 0.58), (0, REAR - 0.27, FZ + 0.45), trim, bev=0.05, seg=4, rot=(14, 0, 0)); [box((0.25, 0.08, 0.15), (x, REAR - 0.36, min(FZ + 0.80, H - 0.24)), trim, bev=0.035, seg=4) for x in (-0.36, 0.36)]; [box((0.012, 0.02, 0.50), (x, REAR - 0.198, FZ + 0.45), "under", bev=0.002, rot=(14, 0, 0)) for x in (-0.2, 0.2)]
sy = min(REAR - 0.36, C2 - 0.02) if REAR is not None else SEAT - 0.45; bk = max(C3 + 0.02, TUB)
if sy > bk + 0.05: # the parcel shelf, its corners under the bodywork
    ws_ = min(dw(sy) * 2 - 0.08, dw(bk) * 2 - 0.16); hits = [BODY.tree.ray_cast(Vector((ws_ / 2 * k, y, 3)), Vector((0, 0, -1)))[0] for k in (1, 0.85, 0.6) for y in (bk - 0.02, bk + 0.04, bk + 0.12)]
    box((ws_, sy - bk + 0.07, 0.03), (0, (sy + bk + 0.03) / 2, min([zs(bk) - 0.015, zs(sy) - 0.015] + [q.z - 0.035 for q in hits if q]), ), "seat", bev=0.006)
def strap(P, w=.046): # a seat belt
    for a, b in zip(P, P[1:]):
        a, b = Vector(a), Vector(b); bm = bmesh.new(); n = (b - a).cross(Vector((0, 1, 0))).normalized() * .0015; y_ = Vector((0, w / 2, 0)); v = [bm.verts.new(p + i * y_ + j * n) for p in (a, b) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): bm.faces.new([v[k] for k in f])
        forge._done(bm, "under", "hull", (0, 0, 0), (0, 0, 0), True, 30)
if not OPEN: # what every real roof has: sun visors, a lamp, handles to hold, and belts on the pillars
    vx = min(.56, ws[2][0] - .02); lay(cover, [(.17, C1 - .035), (vx, C1 - .045), (vx - .01, C1 - .175), (.17, C1 - .175)], t=.016, off=-.052, m="lining", r=.025, bev=.007, seg=3); rod(cover.at(-.050)(.17, C1 - .045, 0), cover.at(-.050)(.13, C1 - .045, 0), .006, "plastic", n=8, mirror=True)
    lay(cover, [(-.075, C1 - .20), (.075, C1 - .20), (.065, C1 - .33), (-.065, C1 - .33)], t=.022, off=-.044, m="cream", r=.02, mirror=False, bev=.008, seg=3); lay(cover, [(.010, C1 - .235), (.052, C1 - .235), (.050, C1 - .295), (.010, C1 - .295)], t=.006, off=-.058, m="plate", r=.008, bev=.002)
    for y_ in ([SEAT + .02] if TWO else [SEAT + .06, REAR + .02]):
        w_ = next((w for w in WIN if min(p[0] for p in w) < y_ - .1 and max(p[0] for p in w) > y_ + .1), None)
        if w_:
            pt_ = lambda y, d, k=.035: (lambda h: h[0] - h[1] * d)(cside.hit(y, wtop(w_, y) + k)); tube([pt_(y_ - .10, .030), pt_(y_ - .09, .070), pt_(y_ + .09, .070), pt_(y_ + .10, .030)], .0085, "lining", mirror=y_ == REAR + .02 if not TWO else False, n=6, bend=.02) # none over the driver, as in real cars
    ya_ = BP if not TWO else max(TUB + .06, SEAT - .42); za_ = (top(BP) - .20) if not TWO else zs(ya_) + .02; p_, n_ = cside.hit(ya_, max(za_, base(ya_) + .03)); a_ = p_ - n_ * .066; b_ = Vector((dw(ya_) - .080, ya_ + .02, FZ + .16))
    strap([a_, b_]); box((.022, .060, .085), a_ + Vector((.012, 0, 0)), "plastic", bev=.009, seg=3, mirror=True); box((.012, .040, .062), a_.lerp(b_, .45) - Vector((.004, 0, 0)), "bright", bev=.004, mirror=True); [box((.030, .022, .11), (x + s * .235 * (1 if x < 0 else -1), SEAT - .12, FZ + .27), m, bev=.006) for x in (-.36, .36) for s, m in ((1, "plastic"),)]
if not OPEN: box((0.22, 0.025, 0.06), (0, C1 + 0.02, top(C1) - 0.085), "gloss", bev=0.02, seg=4); box((0.20, 0.003, 0.048), (0, C1 + 0.006, top(C1) - 0.085), "bright", bev=0.001)
else: box((0.22, 0.025, 0.06), (0, C1 + 0.06, top(C1) - 0.09), "plastic", bev=0.02, seg=4); [tube([(s * 0.36 - 0.13, SEAT - 0.46, zs(SEAT) - 0.05), (s * 0.36 - 0.13, SEAT - 0.44, zs(SEAT) + 0.13), (s * 0.36 + 0.13, SEAT - 0.44, zs(SEAT) + 0.13), (s * 0.36 + 0.13, SEAT - 0.46, zs(SEAT) - 0.05)], 0.018, "bright", bend=0.08) for s in (-1, 1)]
# steering wheel
def torus(R0, r, m, part, at, n=48):
    bm = bmesh.new(); rr = [[bm.verts.new(((R0 + r * cos(b)) * cos(a), r * sin(b), (R0 + r * cos(b)) * sin(a))) for b in [2 * pi * j / 10 for j in range(10)]] for a in [2 * pi * i / n for i in range(n)]]
    for i in range(n):
        for j in range(10): bm.faces.new((rr[i][j], rr[i][(j + 1) % 10], rr[(i + 1) % n][(j + 1) % 10], rr[(i + 1) % n][j]))
    forge._done(bm, m, part, at, (0, 0, 0), False, 60)
torus(0.178, 0.0145, g("rimm", "plastic"), "sw", SW); box((0.12, 0.045, 0.10), SW, "plastic", "sw", bev=0.028, seg=4); lathe([(0, 0.016), (0.004, 0.014), (0.005, 0)], (SW[0], SW[1] - 0.023, SW[2]), "bright", "sw", 'y', 20, rot=(0, 0, 180))
for a in (188, 352, 270): e = Vector(SW) + Vector((0.172 * cos(radians(a)), 0, 0.172 * sin(radians(a)))); m_ = (Vector(SW) + e) / 2; box((0.12, 0.014, 0.032), m_, g("spokem", "steel"), "sw", rot=(0, -a, 0), bev=0.005)
rod(Vector(SW) + Vector((0, 0.02, 0)), (SW[0], DASH + 0.10, dt - 0.12), 0.028, "plastic")
for s in (-1, 1): rod(Vector(SW) + Vector((s * 0.04, 0.05, 0.0)), Vector(SW) + Vector((s * 0.15, 0.055, 0.02)), 0.006, "plastic", n=6)
for o in parts["hull"][N0:] + parts.get("sw", []): o["inside"] = 1 # no road dirt in here
# ------------------------------------------------ wheels
def wheel(part, at, s, r, w):
    k = g("wheel", {}); RR = r * k.get("size", 0.72); h = w / 2; tw_ = h - 0.004; q = "_w"; rm = k.get("m", "rim"); D = k.get("dish", 0.03)
    pr = [(-h + 0.022, RR), (-h + 0.006, RR + 0.008), (-h + 0.001, (RR + r) / 2 - 0.004), (-h + 0.004, r - 0.030), (-h + 0.016, r - 0.010), (-h + 0.034, r - 0.002)]; n = 4
    for i in range(n): x = -h + 0.045 + (w - 0.09) * (i + 0.5) / n; pr += [(x - 0.0065, r), (x - 0.0045, r - 0.007), (x + 0.0045, r - 0.007), (x + 0.0065, r)]
    pr += [(-x, rr) for x, rr in pr[5::-1]]; lathe(pr, (0, 0, 0), "rubber", q, n=72)
    for i in range(48): a = 2 * pi * i / 48; [box((0.030, 0.0035, 0.004), (x * (h - 0.030), (r - 0.0035) * cos(a), (r - 0.0035) * sin(a)), "under", q, rot=(math.degrees(a) - 90, 0, x * 14), bev=0) for x in (-1, 1)]
    if k.get("white"): lathe([(s * (h - 0.001), RR + 0.035), (s * (h + 0.0015), RR + 0.036), (s * (h + 0.0015), RR + 0.052), (s * (h - 0.001), RR + 0.053)], (0, 0, 0), "plate", q, n=64)
    x1 = h - 0.012 # rim lip and barrel
    lathe([(s * (x1 - 0.004), RR + 0.012), (s * x1, RR + 0.010), (s * (x1 + 0.002), RR + 0.002), (s * (x1 - 0.008), RR - 0.010), (s * (x1 - 0.030), RR - 0.016), (-s * (h - 0.03), RR - 0.022), (-s * (h - 0.02), RR + 0.010)], (0, 0, 0), k.get("lip", rm), q, n=64)
    n = k.get("n", 5); kd = k.get("k", "twin"); RO = RR - 0.010
    def df(u, v, t): rr = math.hypot(u, v) / RO; return (s * (x1 - 0.016 - D * max(0, 1 - rr ** 2) ** 1.5 * (1 if kd != "steel" else 0.4) + t), u, v)
    def spoke(a, w0, w1, r0=0.045, r1=None, t=0.022, skew=0.0, m=None):
        r1 = r1 or RO; c, d = cos(a), sin(a); e = [(r0, -w0), (r0 + (r1 - r0) * 0.5, -(w0 + w1) / 2 + skew * 0.5), (r1, -w1 + skew), (r1, w1 + skew), (r0 + (r1 - r0) * 0.5, (w0 + w1) / 2 + skew * 0.5), (r0, w0)]
        plate([(p * c - o * d, p * d + o * c, 0.002) for p, o in e], t=t, bev=0.005, f=df, cuts=[], m=m or rm, part=q, seg=2)
    hole = lambda c, rr, a, k_=16: [(c * cos(a) + rr * cos(2 * pi * j / k_), c * sin(a) + rr * sin(2 * pi * j / k_), 0) for j in range(k_)]
    disc = lambda rr: [(rr * cos(2 * pi * i / 48), rr * sin(2 * pi * i / 48), 0) for i in range(48)]; gr = [('u', [i * 0.05 for i in range(-5, 6)]), ('v', [i * 0.05 for i in range(-5, 6)])]
    if kd == "twin":
        for i in range(n): a = 2 * pi * i / n + pi / 2; b = k.get("split", 0.14); spoke(a - b * 0.5, 0.016, 0.011, skew=-0.022 * r / 0.35); spoke(a + b * 0.5, 0.016, 0.011, skew=0.022 * r / 0.35)
    elif kd == "star": [spoke(2 * pi * i / n + pi / 2, k.get("w0", 0.030), k.get("w1", 0.020)) for i in range(n)]
    elif kd == "multi": [spoke(2 * pi * i / n + pi / 2, 0.011, 0.008, skew=k.get("skew", 0.0)) for i in range(n)]
    elif kd == "mesh":
        for i in range(n): a = 2 * pi * i / n; spoke(a, 0.008, 0.006, skew=0.055); spoke(a, 0.008, 0.006, skew=-0.055)
    elif kd == "steel": plate(disc(RO), [hole(RO * 0.70, RO * 0.115, 2 * pi * i / n) for i in range(n)], t=0.008, bev=0.003, f=df, cuts=gr, m=rm, part=q)
    elif kd == "cover": # a wheel trim with slots round the edge
        plate(disc(RO), [[((RO * 0.62) * cos(a - .10), (RO * 0.62) * sin(a - .10), .008), ((RO * 0.90) * cos(a - .15), (RO * 0.90) * sin(a - .15), .012), ((RO * 0.90) * cos(a + .15), (RO * 0.90) * sin(a + .15), .012), ((RO * 0.62) * cos(a + .10), (RO * 0.62) * sin(a + .10), .008)] for a in [2 * pi * i / n for i in range(n)]], t=0.010, bev=0.004, f=df, cuts=gr, m=rm, part=q)
    elif kd == "aero":
        plate(disc(RO), [[((RO * 0.45) * cos(a), (RO * 0.45) * sin(a), .006), ((RO * 0.93) * cos(a + .16), (RO * 0.93) * sin(a + .16), .01), ((RO * 0.93) * cos(a + .40), (RO * 0.93) * sin(a + .40), .01)] for a in [2 * pi * i / n for i in range(n)]], t=0.010, bev=0.004, f=df, cuts=gr, m=rm, part=q)
    elif kd == "dish": plate(disc(RO), t=0.010, bev=0.004, f=df, cuts=gr, m=rm, part=q); lathe([(s * (x1 - 0.012), RO * 0.86), (s * (x1 - 0.001), RO * 0.84), (s * (x1 - 0.012), RO * 0.80)], (0, 0, 0), "bright", q, n=48)
    hx = x1 - 0.016 - D * (1 if kd != "steel" else 0.4); lathe([(s * (hx - 0.03), 0.062), (s * (hx + 0.008), 0.060), (s * (hx + 0.013), 0.050), (s * (hx + 0.011), 0.030)], (0, 0, 0), rm, q, n=32); lathe([(s * hx, 0.029), (s * (hx + 0.016), 0.027), (s * (hx + 0.019), 0)], (0, 0, 0), k.get("cap", "gloss"), q, n=24)
    if kd not in ("cover", "dish"): [lathe([(s * hx, 0.0085), (s * (hx + 0.017), 0.0085), (s * (hx + 0.020), 0.005), (s * (hx + 0.020), 0)], (0, 0.047 * cos(2 * pi * i / 5), 0.047 * sin(2 * pi * i / 5)), "bright", q, n=6, smooth=20) for i in range(5)]
    dr = RR * 0.84; lathe([(-s * 0.012, 0.05), (-s * 0.012, dr), (s * 0.010, dr), (s * 0.010, 0.05)], (0, 0, 0), "bright" if kd != "steel" else "steel", q, n=56); lathe([(-s * 0.02, 0.07), (s * 0.016, 0.068), (s * 0.018, 0.0)], (0, 0, 0), "steel", q, n=24)
    for o in parts.pop(q): o.data.transform(Matrix.Translation(at)); parts.setdefault(part, []).append(o)
hubs = {}
for i in range(4):
    e = i // 2; s = -1 if i % 2 == 0 else 1; x = max(side.hit(AX[e], R[e] + R[e] * 0.9 + GAP)[0].x, hw(AX[e])) - TW[e] / 2 - g("tuck", 0.012); hubs["w%d" % i] = (s * x, AX[e], R[e]); wheel("w%d" % i, hubs["w%d" % i], s, R[e], TW[e])
    RR = R[e] * g("wheel", {}).get("size", 0.72); d = RR * 0.68; a = 2.6 if e == 0 else 0.5 # brakes stay with the car while the wheel turns
    box((0.075, 0.075, 0.17), (s * (x + 0.004), AX[e] + d * cos(a), R[e] + d * sin(a)), "caliper" if g("sporty", TWO) else "steel", rot=(math.degrees(a), 0, 0), bev=0.018, seg=3)
rod((-0.6, AX[1], R[1]), (0.6, AX[1], R[1]), 0.035, "under"); rod((-0.6, AX[0], R[0]), (0.6, AX[0], R[0]), 0.030, "under")
if len(arg) > 2:
    [print("PART", k_, sum(len(o.data.polygons) for o in v_)) for k_, v_ in parts.items()]
    n = MODEL.replace(" ", "_"); picture(arg[2] + f"/bl_{n}_f.jpg", (3.9, 5.2, 1.7), (0, 0, 0.55), 40, (960, 540), 20); picture(arg[2] + f"/bl_{n}_b.jpg", (-4.0, -5.0, 1.9), (0, 0, 0.55), 40, (960, 540), 20)
if arg[1] != "-":
    for o in [o for o in bpy.data.objects if o.name.startswith("Plane") or o.type == 'CAMERA']: bpy.data.objects.remove(o)
    finish_car(arg[1], {**hubs, "sw": SW}); print("EYE", EYE)
