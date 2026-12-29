"""The vans, lorry, army truck, bus and fire engine. blender -b -P trucks.py -- "City bus" out.glb [picture folder]   (out.glb may be - for pictures only)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wagon import *
import random
arg = sys.argv[sys.argv.index("--") + 1:]; M = arg[0]; setup(); random.seed(7)

def van():
    """A box body on a van chassis: parcels, ice cream or an ambulance."""
    ICE, AMB = M == "Ice cream van", M == "Ambulance"; p = (-0.5, 0.56, -1.0); W = 0.985; FA, RA, R = 1.98, -1.72, 0.39; AR = 0.485; BZ = 0.42; T = 2.14
    tum = lambda z: 0.030 * max(0, (0.72 - z) / 0.32) ** 2 + max(0, z - 1.18) * 0.085
    LS = Skin(W, 2.76, 0.44, lean=lambda z: 1.1 * max(0, z - 0.86) ** 2 + .25 * max(0, .52 - z) ** 2, y1=1.6, tum=tum, bow=0.11)
    US = Skin(W, 1.96, 0.17, lean=lambda z: max(0, z - 1.20) * 0.70, y1=0.45, tum=tum, T=T, R=0.11, bow=0.07)
    zf = lambda y: 1.215 - 0.15 * (y - 1.86) - 0.13 * max(0, y - 1.95) ** 2 # the line where wings and bonnet meet
    def nose(u): z = 1.1; [z := zf(LS.pt(u, z)[1]) for _ in range(6)]; return z
    edge = lambda z, k=0.0: US.pt(US.b + 0.055 + k, z)[1] # where the windscreen pillar ends
    ua = lambda y, z=.8: LS.U(y, z)
    # ---- wings and grille panel, all the way round the front
    ur = ua(1.862, 1.0); n = 26; top = [(ur - 2 * ur * i / n) for i in range(n + 1)]
    low = [(ua(FA + AR * cos(radians(a)), BZ + AR * sin(radians(a))), BZ + AR * sin(radians(a)), 0) for a in range(103, 37, -6)]
    outer = [(u, nose(abs(u)), 0) for u in top] + [(-u, z, 0) for u, z, _ in low] + [(-u, .735, 0) for u in (LS.b, LS.a, .3)] + [(u, .735, 0) for u in (.3, LS.a, LS.b)] + low[::-1]
    hl = [(.60, .80, .03), (1.10, .845, .05), (1.20, 1.00, .05), (.66, .955, .03)]; gr = [(-.53, .775, .04), (.53, .775, .04), (.50, .955, .05), (-.50, .955, .05)]
    LS.lay(outer, [hl, [(-u, z, r) for u, z, r in hl][::-1], gr], r=0, t=.022, bev=.006)
    lamps(LS, hl, [(.70, .878, .052), (.86, .895, .058)], amber=[(1.03, .86), (1.13, .875), (1.15, .97), (1.05, .955)])
    LS.lay(grown(gr, .03), t=.01, off=-.06, m="under"); LS.lay(grown(gr, .004), [grown(gr, -.022)], t=.05, off=-.012, m="gloss", bev=.006)
    for i in range(3): z = .812 + i * .052; LS.lay([(-.51, z - .013, .008), (.51, z - .013, .008), (.51, z + .013, .008), (-.51, z + .013, .008)], t=.022, off=-.014, m="plastic", r=.008, bev=.006); LS.lay([(-.50, z - .004, 0), (.50, z - .004, 0), (.50, z + .004, 0), (-.50, z + .004, 0)], t=.006, off=.0, m="bright", r=0, bev=.002)
    lathe([(0, .052), (.012, .050), (.016, .040), (.012, .034), (.010, 0)], LS.pt(0, .862, -.004), "bright", axis='y', n=32)
    # ---- bumper: dark plastic, with fog lamps, a low intake and steps
    ub = lambda z: ua(FA + math.sqrt(max(0, AR ** 2 - (z - BZ) ** 2)) + .008, z); fog = [(.70, .47, .03), (.88, .47, .03), (.88, .57, .03), (.70, .57, .03)]; intake = [(-.46, .44, .03), (.46, .44, .03), (.42, .55, .03), (-.42, .55, .03)]
    bq = [(ub(z), z, 0) for z in (.34, .42, .50, .58, .66, .722)]
    LS.lay(bq + [(-u, z, 0) for u, z, _ in bq[::-1]], [intake, fog, [(-u, z, r) for u, z, r in fog][::-1]], t=.026, off=.012, m="plastic", r=0, bev=.007, seg=3)
    LS.lay(grown(intake, .03), t=.01, off=-.05, m="under"); [LS.lay(rect(-.45, .468 + i * .030, .45, .476 + i * .030, 0), t=.02, off=-.015, m="plastic", r=0, bev=.002) for i in range(3)]
    LS.lay(grown(fog, .02), t=.01, off=-.03, m="gloss", mirror=True); lathe([(0, 0), (0, .030), (.018, .036), (.022, .030), (.024, 0)], LS.pt(.79, .52, -.028), "lens", part="lamps", axis='y', n=24, mirror=True)
    LS.lay(rect(-.56, .60, .56, .625, .01), t=.02, off=.022, m="gloss", r=.01, bev=.006); plates(LS.pt(0, .66, .038)[1], .665, -2.795, .60)
    # ---- bonnet, crowned, with two creases
    N = 22; uc = LS.U(1.95, 1.2); rim = [LS.pt(uc * i / N, nose(uc * i / N) if i else nose(.001), -.004) for i in range(N + 1)]
    ring_ = [(q[0], q[1], 0) for q in rim] + [(.92, 1.90, 0)] + [(-.92, 1.90, 0)] + [(-q[0], q[1], 0) for q in rim[::-1][:-1]]
    half = lambda y: max([q[0] for q in rim if q[1] <= y + .06] or [.9]); front = rim[0][1]
    def hood(u, v, w):
        e = min(1, abs(u) / W); b = v + .11 * e * e; k = min(1, max(0, (front - b) / .25)); return (u, v, zf(b) + .010 + w + .040 * (1 - e ** 2.4) * k + .010 * k * math.exp(-((abs(u) - .52 - .10 * (1.95 - v)) / .045) ** 2))
    plate(ring_, t=.02, bev=.005, f=hood, cuts=[('u', [i * .035 for i in range(-26, 27)]), ('v', [1.95 + i * .05 for i in range(16)])], r=0, m="paint")
    ext([(1.95, 1.05), (2.55, .95), (2.55, .92), (1.95, 1.0)], -.9, .9, "under", r=0)
    # ---- windscreen, pillars and roof
    ue = US.b + .050; zt = 1.225; wst = 2.005; w0, w1 = US.b - .012, US.b - .020
    scr = [(-w0, 1.262, .05), (w0, 1.262, .05), (w1, wst, .06), (-w1, wst, .06)]
    US.lay([(-ue, zt, 0), (ue, zt, 0), (ue, US.top, 0), (-ue, US.top, 0)], [scr], t=.03, r=0, bev=.006); US.window(scr, uv=True, dark=True, r=.05)
    US.lay([(-.80, 1.200), (.80, 1.200), (.80, 1.262), (-.80, 1.262)], t=.012, off=.028, m="plastic"); ext([(1.86, 1.19), (2.03, 1.175), (2.03, 1.205), (1.90, 1.235)], -.88, .88, "plastic", bev=.008); [box((.030, .07, .006), (-.75 + i * .0625, 1.985, 1.206), "under", bev=.001) for i in range(25)]
    wipers(US, (.62, -.10), 1.262, .56)
    US.panel([(edge(1.225, .004), 1.225, 0)] + [(edge(z, .004), z, 0) for z in (1.4, 1.6, 1.8, 1.95, 2.03)] + [(edge(2.03, .004), US.top, 0), (.57, US.top, 0), (.57, 2.045, 0), (edge(2.03, .004) - .02, 2.045, 0)] + [(edge(z, .012), z, 0) for z in (2.0, 1.8, 1.6, 1.4, 1.225)], r=0, t=.03)
    US.roof(crown=.02, y0=.55)
    # ---- doors: the wheel arch bites into the bottom corner
    z0 = .43; da = [(FA + AR * cos(radians(a)) - .0, BZ + AR * sin(radians(a)), 0) for a in range(178, 104, -6)]; wd = [(.70, 1.245, .04), (edge(1.245, .055), 1.245, .02), (edge(1.99, .055), 1.99, .04), (.70, 1.99, .05)]
    door = [(.655, z0, .02), (FA - AR - .0, z0, 0)] + da[1:] + [(1.850, 1.0, 0), (1.850, 1.205, .01), (edge(1.225, .020), 1.225, .01)] + [(edge(z, .020), z, 0) for z in (1.4, 1.6, 1.8, 1.95)] + [(edge(2.032, .020), 2.032, .02), (.655, 2.032, .03)]
    LS.panel(door, [wd], t=.026, r=0); LS.window(wd, off=.002)
    LS.panel([(.57, z0), (.645, z0), (.645, 2.035), (.57, 2.035)], r=.004); LS.panel([(.55, .45), (1.45, .45), (1.80, 1.0), (1.80, 1.2), (.55, 1.2)], t=.01, off=-.045, m="under", r=0)
    LS.panel([(.70, .985, .02), (1.80, .985, .02), (1.80, 1.012, .02), (.70, 1.012, .02)], t=.012, off=.008, r=.012, bev=.005, m="paint") # a crease along the side
    LS.panel([(.665, .615), (1.60, .615), (1.68, .715), (.665, .715)], t=.018, off=.012, m="plastic", bev=.007, r=.012); handle(LS, .82, 1.10)
    LS.panel([(1.90, .975), (2.06, .975), (2.06, 1.005), (1.90, 1.005)], t=.008, off=.008, m="plastic", r=.012)
    ms = [(edge(1.26, .04) - .005, 1.25), (edge(1.26, .04) - .17, 1.25), (edge(1.42, .04) - .01, 1.42)]; LS.panel(ms, t=.024, off=.006, m="plastic", r=.02); mirrors(US, 1.60, 1.40, arm=1)
    arch(FA, BZ, AR + .01, .45, .955, 2, 184); LS.panel(arc(FA, BZ, AR + .040, 34, 172, 26) + arc(FA, BZ, AR - .004, 172, 34, 26), t=.026, off=.010, m="plastic", r=0, bev=.009); arch(RA, BZ, AR + .03, .45, 1.06, 0, 180)
    ext([(-.55, .36), (.55, .36), (1.42, .36), (1.42, .42), (.55, .42)], .80, .985, "plastic", r=0, mirror=True) if False else box((.17, .86, .05), (.89, 1.04, .395), "plastic", bev=.012, mirror=True)
    for i in range(5): box((.10, .02, .006), (.92, .75 + i * .14, .423), "steel", bev=.001, mirror=True)
    # ---- the box behind
    H = 2.56; HW = 1.09; Y0, Y1 = .55, -2.74; BS = Skin(HW, Y0, .05, B=Y1, rr=.05, T=H, R=.07, net=.35); by = .60
    wins = [[(-.42, 1.45, .05), (-1.45, 1.45, .05), (-1.45, 2.08, .05), (-.42, 2.08, .05)]] if AMB else []
    ak = [(RA + (AR + .03) * cos(radians(a)), BZ + (AR + .03) * sin(radians(a)), 0) for a in range(22, 159, 8)]
    skirt = lambda: [(.53, .50, 0)] + [(-2.67, .50, 0)]
    base = [(.50, by, 0)] + ak[:1] * 0
    pan = [(Y0 - .055, by, 0), (Y0 - .055, BS.top, 0), (Y1 + .055, BS.top, 0), (Y1 + .055, by, 0)] + ak[::-1]
    if ICE:
        hatch = [(-1.60, 1.24, .03), (.02, 1.24, .03), (.02, 2.16, .03), (-1.60, 2.16, .03)]
        for sd in (1, -1):
            f0 = BS.at(0.0); fx = (lambda u, v, w: f0(u, v, w)) if sd > 0 else (lambda u, v, w: (-f0(u, v, w)[0],) + tuple(f0(u, v, w)[1:]))
            plate(BS.side(pan, 0), [BS.side(hatch, .03)], t=.03, f=fx, cuts=BS.cuts(), m="paint", r=0)
            f1 = (lambda u, v, w, s_=sd: (s_ * (HW + .004 + w), u, v))
            plate(grown(hatch, .012), [grown(hatch, -.028)], t=.05, f=f1, m="bright" if sd < 0 else "plate", r=.03, bev=.008)
            if sd < 0: plate(grown(hatch, -.02), t=.006, f=lambda u, v, w: (-(HW - .008) + w, u, v), m="glass", part="glass", r=.02, bev=.001); box((.03, .03, .90), (-(HW + .004), -.79, 1.70), "bright", bev=.008)
    else: BS.panel(pan, wins, r=0, t=.03); [BS.window(q, r=.05, dark=True) for q in wins]
    BS.lay([(-BS.b - .004, 2.02, 0), (BS.b + .004, 2.02, 0), (BS.b + .004, BS.top, 0), (-BS.b - .004, BS.top, 0)], r=0, t=.03); BS.lay([(BS.a - .10, by, 0), (BS.b + .004, by, 0), (BS.b + .004, 2.02, 0), (BS.a - .10, 2.02, 0)], r=0, t=.03, mirror=True); BS.roof(crown=.012)
    for y in [Y0 - .4 - i * .55 for i in range(6)]: box((HW * 2 - .2, .035, .012), (0, y, H + .006), "paint", bev=.005)
    ext([(-2.72, .52), (-2.72, .61), (.54, .61), (.54, .52)], HW - .035, HW + .012, "trim" if False else "bright" if ICE else "steel", mirror=True, bev=.006, r=.01) if False else None
    for a, b in ((.54, RA + AR + .06), (RA - AR - .06, -2.72)): ext([(b, .47, .02), (a, .47, .02), (a, .605, .008), (b, .605, .008)], HW - .03, HW + .012, "steel", mirror=True, bev=.008)
    ext(arc(RA, BZ, AR + .095, 14, 166, 24) + arc(RA, BZ, AR + .030, 160, 20, 24), HW - .03, HW + .016, "plastic", r=0, bev=.010, mirror=True)
    # a fairing over the cab: smooth, and the cab's roof runs up into it
    fa = Skin(1.02, 1.12, .34, lean=lambda z: max(0, z - 2.06) * .80, y1=.20, tum=lambda z: max(0, z - 2.06) * .10, T=H - .01, R=.09, bow=.10)
    ff = fa.U(.54, 2.1); fa.lay([(-ff, 2.085, 0), (ff, 2.085, 0), (fa.U(.54, H - .03), fa.top, 0), (-fa.U(.54, H - .03), fa.top, 0)], r=0, t=.025); fa.roof(y0=.44)
    # ---- the back
    zb0, zb1 = .62, 2.47; hw = HW - .055; wall([(-hw, zb0 - .06, .01), (hw, zb0 - .06, .01), (hw, H - .015, .04), (-hw, H - .015, .04)], Y1 - .004, Y1 + .03, holes=[rect(-.99, zb0 + .02, .99, zb1 - .04, .02)])
    BS.lay([(BS.c - .004, by, 0), (BS.d + .004, by, 0), (BS.d + .004, BS.top, 0), (BS.c - .004, BS.top, 0)], r=0, t=.03, mirror=True); BS.lay([(BS.d, H - .10, 0), (BS.e, H - .10, 0), (BS.e, BS.top, 0), (BS.d, BS.top, 0)], r=0, t=.02, mirror=True)
    if not (ICE or AMB):
        for i in range(17): z = zb0 + .075 + i * .1055; ext([(Y1 + .004, z - .050, .012), (Y1 - .012, z - .038, .012), (Y1 - .012, z + .038, .012), (Y1 + .004, z + .050, .012), (Y1 + .012, z + .050, 0), (Y1 + .012, z - .050, 0)], -.985, .985, "plate", r=.01, bev=.003)
        wall(rect(-1.0, zb0, 1.0, zb1, 0), Y1 + .020, Y1 + .028, 'plate', r=0); box((.34, .03, .035), (0, Y1 - .025, zb0 + .10), "steel", bev=.01); box((.09, .03, .12), (0, Y1 - .025, zb0 + .23), "steel", bev=.01); box((.05, .012, .03), (0, Y1 - .042, zb0 + .23), "bright", bev=.004)
        for x in (-.60, .60): tube([(x, Y1 - .01, zb0 + .12), (x, Y1 - .045, zb0 + .12), (x, Y1 - .045, zb0 + .30), (x, Y1 - .01, zb0 + .30)], .010, "plastic", bend=.02)
    else:
        for s in (-1, 1):
            q = rect(min(s * .985, s * .006), zb0 + .025, max(s * .985, s * .006), zb1 - .045, .02); w_ = rect(min(s * .86, s * .13), 1.42, max(s * .86, s * .13), 2.12, .05)
            wall(q, Y1 - .012, Y1 + .018, holes=[w_], bev=.006); wall(grown(w_, .010), Y1 - .020, Y1 - .006, "gloss", holes=[grown(w_, -.020)], r=.05); wall(grown(w_, -.004), Y1 - .006, Y1, "glass", "glass", r=.05, bev=.001)
            for z in (.85, 1.55, 2.25): box((.10, .03, .045), (s * .985, Y1 - .022, z), "steel", bev=.008); rod((s * 1.03, Y1 - .026, z - .035), (s * 1.03, Y1 - .026, z + .035), .012, "steel")
        box((.035, .03, .22), (.075, Y1 - .035, 1.22), "plastic", bev=.01); rod((-.06, Y1 - .022, zb0 + .05), (-.06, Y1 - .022, zb1 - .08), .009, "steel"); [box((.05, .02, .03), (-.06, Y1 - .022, z), "steel", bev=.004) for z in (.75, 1.3, 1.9, 2.35)]
    rearlamps(1.015, Y1 - .010, 1.02, w=.10); box((.30, .05, .05), (0, Y1 - .012, H - .06), "red", bev=.012, seg=3); [box((.06, .03, .035), (s * x, Y1 - .012, H - .05), "red", bev=.01) for s in (-1, 1) for x in (.94,)]
    ext([(Y1 - .10, .40, .02), (Y1 - .10, .52, .02), (Y1 + .06, .54, .01), (Y1 + .06, .42, .01)], -1.05, 1.05, "plastic", bev=.012); [box((.24, .006, .035), (s * .82, Y1 - .102, .47), "red", bev=.004) for s in (-1, 1)]; [box((.20, .10, .006), (x, Y1 - .03, .535), "steel", bev=.002) for x in (-.7, -.35, 0, .35, .7)]
    for y in (.30, -.95, -2.55): box((.012, .07, .035), (HW + .008, y, .64), "amber", mirror=True, bev=.004)
    # ---- underneath
    box((.075, 5.0, .14), (.40, -.15, .47), "under", mirror=True, bev=.01); [box((.80, .06, .10), (0, y, .47), "under") for y in (1.5, .6, -.4, -1.2, -2.3)]
    box((.44, .85, .28), (-.72, -.62, .40), "under", bev=.05, seg=3); lathe([(-.42, 0), (-.40, .10), (.40, .10), (.42, 0)], (.55, -.50, .42), "steel", axis='y', n=20); tube([(.3, 1.4, .36), (.35, .2, .34), (.55, -.05, .40)], .032, "steel"); tube([(.55, -.95, .42), (.60, -1.15, .56), (.75, -2.2, .56), (.80, -2.62, .36)], .032, "steel", bend=.1)
    box((1.9, 1.45, .02), (0, 1.25, .52), "under", bev=0); box((2.10, 3.24, .06), (0, -1.10, .585), "under", bev=0)
    for s in (-1, 1): box((.30, .015, .26), (s * .93, RA - .58, .40), "rubber", bev=.004); box((.26, .015, .20), (s * .86, FA - .56, .38), "rubber", bev=.004)
    # ================ inside
    fl = .56; trimz = lambda y: 1.245
    with indoors():
        box((1.90, 1.30, .02), (0, 1.22, fl - .004), "seat", bev=0); [box((.52, .62, .012), (s * .5, 1.42, fl + .010), "rubber", bev=.005) for s in (-1, 1)]; [box((.012, .50, .008), (s * .5 + k * .08, 1.42, fl + .018), "rubber", bev=0) for s in (-1, 1) for k in range(-2, 3)]
        LS.panel([(.57, .56), (1.70, .56), (1.84, 1.22)] + [(edge(z, .0), z, 0) for z in (1.24, 1.5, 1.8, 2.06)] + [(.57, 2.06)], [grown(wd, .004)], off=-.036, t=.008, m="plastic", r=0)
        LS.panel(grown(wd, .014), [grown(wd, -.004)], off=-.022, t=.034, m="plastic", r=.04, bev=.002)
        US.lay([(-ue - .02, 1.23, 0), (ue + .02, 1.23, 0), (ue + .02, 2.10, 0), (-ue - .02, 2.10, 0)], [grown(scr, .004)], off=-.032, t=.012, m="lining", r=0)
        US.lay([(-.62, 2.0), (.62, 2.0), (.62, 2.09), (-.62, 2.09)], off=-.05, t=.03, m="lining", r=.02, bev=.01); box((1.72, .72, .02), (0, .87, T - .065), "lining", bev=0); box((1.70, .30, .10), (0, 1.13, T - .09), "lining", bev=.03, seg=3) if False else None
        for s in (-1, 1): box((.46, .012, .15), (s * .46, 1.19, 1.995), "lining", rot=(-62, 0, 0), bev=.005)
        box((.20, .05, .075), (0, 1.26, 1.955), "gloss", bev=.018, seg=4); box((.18, .004, .055), (0, 1.233, 1.955), "bright", bev=.001); rod((0, 1.28, 1.96), (0, 1.34, 2.02), .010, "plastic"); box((.16, .10, .02), (0, 1.00, T - .080), "plate", bev=.006)
        box((.34, .52, .20), (0, 1.02, fl + .10), "plastic", bev=.04, seg=4); [lathe([(0, .042), (.012, .042), (.012, .034), (-.05, .033)], (x, 1.17, fl + .20), "gloss", axis='z', n=24) for x in (-.07, .07)]; box((.24, .20, .05), (0, .93, fl + .215), "plastic", bev=.015)
    doorcard(LS, 1.66, .67, fl + .04, 1.235, off=.045)
    seat(p, belt=-1, m="seat"); seat((.5, .56, -1.0), belt=1, m="seat"); dash(p, .925, 1.93, 1.255); sw = steer(p, 1.72)
    # ---- the room at the back
    a, b = .52, Y1 + .06; hole = rect(-.44, .64, .44, 1.96, .06)
    with indoors():
        inner = [(a, .62, 0), (a, 2.44, 0), (b, 2.44, 0), (b, .62, 0)] + [(RA + (AR + .06) * cos(radians(t)), BZ + (AR + .06) * sin(radians(t)), 0) for t in range(154, 25, -8)]
        if ICE:
            for s in (1, -1): plate(inner, [grown(hatch, .002)], t=.012, f=lambda u, v, w, s_=s: (s_ * (HW - .040) + w, u, v), m="cream", r=0); plate(grown(hatch, .012), [grown(hatch, -.012)], t=.036, f=lambda u, v, w, s_=s: (s_ * (HW - .024) + w, u, v), m="cream", r=.02)
        else:
            ext(inner, HW - .046, HW - .034, "cream", r=0, mirror=True, holes=[grown(q, .004) for q in wins]); [ext(grown(q, .014), HW - .044, HW - .010, "cream", r=.04, mirror=True, holes=[grown(q, -.006)], bev=.003) for q in wins]
        wall([(-1.05, .62, 0), (1.05, .62, 0), (1.05, 2.44, 0), (-1.05, 2.44, 0)], a - .012, a + .012, "cream", r=0, holes=[hole]); wall([(-.94, .56, 0), (.94, .56, 0), (.90, 2.09, 0), (-.90, 2.09, 0)], .570, .584, "lining", r=0, holes=[hole]); wall(grown(hole, .02), .505, .594, "plastic", holes=[grown(hole, -.012)], r=.06, bev=.01)
        box((2.10, a - b, .02), (0, (a + b) / 2, .625), "steel" if not AMB else "seat", bev=0); box((2.06, a - b, .02), (0, (a + b) / 2, 2.445), "cream", bev=0)
        for y in ((-.35, -1.75) if not ICE else (-.5, -1.9)): box((.24, .62, .035), (0, y, 2.425), "plate", bev=.012); box((.20, .56, .006), (0, y, 2.405), "lamp", bev=.002)
        ext([(RA - .62, .62), (RA - .60, .985), (RA + .60, .985), (RA + .62, .62)], .55, HW - .04, "cream" if AMB else "steel", mirror=True, r=.03)
    return dict(sw=sw, hubs=wheels(R, .24, .94, [FA, RA], .215, ["van", "van"], nuts=6), HW=HW, H=H, Y0=Y0, Y1=Y1, LS=LS, US=US, a=a, b=b)

def parcel(d):
    HW, Y1 = d["HW"], d["Y1"]
    with indoors(): # shelves of parcels
        for s in (-1, 1):
            for z in (.98, 1.44, 1.90):
                box((.44, 2.75, .022), (s * .80, -1.02, z), "steel", bev=.004); box((.018, 2.75, .06), (s * .58, -1.02, z + .02), "steel", bev=.004); y = .22
                while y > -2.25:
                    l, w, h = random.uniform(.22, .48), random.uniform(.24, .36), random.uniform(.14, .36); m = random.choice(["card", "card", "card", "plate", "canvas"]); y -= l / 2; c = (s * (.61 + w / 2 + random.uniform(0, .04)), y, z + .012 + h / 2)
                    box((w, l - .02, h), c, m, rot=(0, 0, random.uniform(-4, 4)), bev=.006)
                    if m == "card": box((.05, l - .018, h + .003), c, "plate" if random.random() < .3 else "canvas", bev=.004); box((.004, .10, .07), (c[0] - s * (w / 2 + .003), y + .02, c[2]), "plate", bev=0)
                    y -= l / 2 + random.uniform(.01, .06)
            for y in (.33, -.60, -1.50, -2.38): box((.035, .035, 1.76), (s * .60, y, 1.50), "steel", bev=.005)
        box((.34, .42, .30), (.05, -1.5, .79), "card", rot=(0, 0, 12), bev=.006); box((.30, .30, .24), (.02, -1.95, .76), "card", rot=(0, 0, -8), bev=.006); box((.26, .34, .20), (.06, -1.47, 1.04), "card", rot=(0, 0, -6), bev=.006)
    # ---- a sweeping band and lettering
    for s, f in ((1, 'r'), (-1, 'l')):
        x = s * (HW + .018); FX = lambda u, v, w, s_=s: (s_ * (HW + .0165 + w), u, v)
        plate([(.50, 1.02, 0), (-2.68, 1.36, 0), (-2.68, 1.60, 0), (.50, 1.12, 0)], t=.003, bev=.001, f=FX, m="paint2", r=0); plate([(.50, .975, 0), (-2.68, 1.27, 0), (-2.68, 1.315, 0), (.50, .995, 0)], t=.003, bev=.001, f=FX, m="plate", r=0)
        text("Fernway", .46, (x, -.98, 2.02), f, "plate", shear=.18); text("PARCELS   next day, every day", .115, (x, -.98, 1.69), f, "plate", wide=1.25)
        box((.004, .20, .13), (x, .33, 1.62), "card", bev=.001) if False else None
    text("Fernway", .20, (0, d["Y0"] + .30, 2.33), 'f', "plate", shear=.18) if False else None
    for s in (-1, 1): text("Fernway", .13, (s * (.985 + .004), 1.16, .90), 'r' if s > 0 else 'l', "plate", shear=.18)
    text("Fernway", .30, (0, Y1 - .016, 1.96), 'b', "caliper", shear=.18)

def icecream(d):
    HW, H, Y1 = d["HW"], d["H"], d["Y1"]
    # ---- counter, awning and the little window's frame on the serving side
    box((.34, 1.72, .035), (HW + .15, -.79, 1.225), "bright", bev=.012, seg=3); [ext([(y_ := -.15 - i * 1.28, 1.02), (y_ + .03, 1.02), (y_ + .03, 1.21), (y_, 1.21)], HW, HW + .24, "steel", r=0) for i in range(2)]
    n = 11; L = 1.86
    for i in range(n):
        y0 = .14 - L * i / n; y1 = .14 - L * (i + 1) / n; m = "paint2" if i % 2 == 0 else "plate"
        plate([(0, y1, 0), (.70, y1, 0), (.70, y0, 0), (0, y0, 0)], t=.012, bev=.002, f=lambda u, v, w: (HW + .01 + u, v, 2.30 - .30 * u - .22 * u * u + w), cuts=[('u', [.1 * k for k in range(1, 7)])], m=m, r=0)
        c = (y0 + y1) / 2; plate([(y1, 0, 0), (y0, 0, 0)] + [(c + (L / n / 2) * cos(radians(a)), -.075 - .035 * sin(radians(a)), 0) for a in range(0, 181, 20)], t=.010, bev=.002, f=lambda u, v, w: (HW + .712 + w, u, 1.985 + v), m=m, r=0)
    for y in (.10, -1.68): rod((HW + .02, y, 1.72), (HW + .66, y, 2.02), .012, "bright")
    # ---- inside: freezer, soft ice cream machine, tubs, cones, sauces
    with indoors():
        box((.62, 1.75, .88), (-.70, -.80, 1.08), "cream", bev=.03, seg=3); box((.64, 1.77, .03), (-.70, -.80, 1.53), "bright", bev=.008)
        for i in range(4): box((.10, .006, .04), (-.385, -.10 - i * .44, 1.36), "bright", bev=.004) if False else box((.006, .28, .03), (-.385, -.18 - i * .42, 1.36), "bright", bev=.004)
        box((.50, 1.66, .60), (.74, -.80, .92), "cream", bev=.02); box((.52, 1.68, .03), (.74, -.80, 1.235), "bright", bev=.006)
        for i, m in enumerate(("paint2", "cream", "card", "canvas", "caliper")): y = -.12 - i * .30; box((.26, .24, .05), (.76, y, 1.262), "steel", bev=.01); box((.23, .21, .05), (.76, y, 1.278), m, bev=.024, seg=4)
        box((.36, .42, .70), (-.72, -.36, 1.90), "bright", bev=.03, seg=3); box((.02, .34, .20), (-.53, -.36, 2.08), "gloss", bev=.004); [lathe([(-.05, .022), (.03, .026), (.04, .012)], (-.50, -.36 + k * .10, 1.82), "bright", axis='z', n=16) for k in (-1, 1)]; box((.16, .32, .02), (-.50, -.36, 1.60), "steel", bev=.004)
        for k in range(3): [lathe([(j * .03, .034), (j * .03 + .028, .036)], (-.62, -.92 - k * .12, 1.56), "card", axis='z', n=16) for j in range(9)]
        for k, m in enumerate(("caliper", "card", "paint2", "amber")): lathe([(0, .030), (.13, .030), (.16, .010), (.20, .006), (.20, 0)], (-.60, -1.30 - k * .09, 1.55), m, axis='z', n=16)
        ext([(-.05, 2.22), (-1.55, 2.22), (-1.55, 2.25), (-.05, 2.25)], -1.03, -.80, "bright", r=0); [box((.20, .16, .13), (-.90, -.2 - i * .28, 2.315), random.choice(["card", "plate", "paint2"]), bev=.008) for i in range(5)]
    # ---- livery
    pics = ("paint2", "plate", "card", "caliper", "led")
    for s, f in ((1, 'r'), (-1, 'l')):
        FX = lambda u, v, w, s_=s: (s_ * (HW + .0165 + w), u, v); x = s * (HW + .018)
        w_ = [(.50 - 3.18 * i / 40, 1.075 + .035 * sin(i * pi / 4), 0) for i in range(41)]; plate([(.50, .62, 0)] + w_ + [(-2.68, .62, 0)] + [(-1.72 + .585 * cos(radians(t)), .42 + .585 * sin(radians(t)), 0) for t in range(160, 19, -7)], t=.003, bev=.001, f=FX, m="paint2", r=0); plate([(p[0], p[1] + .028, 0) for p in w_] + [(p[0], p[1] + .008, 0) for p in w_[::-1]], t=.003, bev=.001, f=FX, m="plate", r=0)
        text("Frostie Fern's", .235, (x, -.84, 2.345 if s < 0 else 2.40), f, "caliper", shear=.15, wide=1.05)
        text("ICES", .34, (x, -2.15, 1.90), f, "caliper"); text("99s  LOLLIES", .092, (x, -2.15, 1.66), f, "caliper", wide=1.05)
        for i in range(34):
            y = random.choice([random.uniform(-2.62, -1.70), random.uniform(.08, .46)]); z = random.uniform(1.20, 1.52) if y < 0 else random.uniform(1.2, 2.2); a_ = random.uniform(0, pi); c, sn = cos(a_) * .034, sin(a_) * .034
            rod((x - s * .004, y - c, z - sn), (x - s * .004, y + c, z + sn), .008, pics[i % 4], n=8)
    text("Frostie Fern's", .21, (0, Y1 - .016, 1.24), 'b', "caliper", shear=.15); text("MIND THE CHILDREN", .115, (0, Y1 - .016, 2.24), 'b', "caliper", wide=1.1); text("ICES", .20, (0, 1.045, 2.36), 'f', "caliper", t=.10) if False else None
    for i in range(12): [lathe([(0, .012), (.012, .026), (.030, .028), (.048, .018), (.054, 0)], (-.94 + i * .171, y, H + .004), "led" if i % 2 else "plate", axis='z', n=14) for y in (d["Y0"] - .10, Y1 + .12)]
    # ---- the giant cone on the roof
    c = (0, -1.0, H + .02); lathe([(0, .24), (.03, .24), (.04, .20), (.04, 0)], c, "bright", axis='z', n=32); lathe([(.03, .075), (.05, .09), (.40, .235), (.42, .262), (.47, .270), (.49, .250), (.49, 0)], c, "card", axis='z', n=36)
    for i in range(14):
        for k in (-1, 1): tube([(c[0] + (.092 + .145 * t) * cos(2 * pi * i / 14 + k * t * 1.1), c[1] + (.092 + .145 * t) * sin(2 * pi * i / 14 + k * t * 1.1), c[2] + .05 + .35 * t) for t in (0, .25, .5, .75, 1)], .007, "card", n=1, bend=.01)
    sp = []; N = 150 # a swirl of ice cream
    for i in range(N + 1): t = i / N; r_ = .185 * (1 - t) ** .75 + .004; sp.append((c[0] + r_ * cos(t * 2 * pi * 4.2), c[1] + r_ * sin(t * 2 * pi * 4.2), c[2] + .52 + .44 * t))
    for i in range(N): t = i / N; rod(sp[i], sp[i + 1], .092 * (1 - t) ** .8 + .012, "cream", n=14)
    lathe([(.40, .22), (.52, .235), (.60, .17), (.80, .09), (.90, 0)], c, "cream", axis='z', n=28)
    rod((.09, -1.03, H + .72), (.25, -1.08, H + 1.02), .042, "card", n=16)

def ambulance(d):
    HW, H, Y1 = d["HW"], d["H"], d["Y1"]; LS = d["LS"]
    with indoors():
        for x in (-.72, .72): seat((x, .62, .35), belt=1 if x < 0 else -1, floor=.63)
        # the stretcher, its rail and its red blanket
        box((.58, 1.95, .05), (0, -1.55, .92), "bright", bev=.012); box((.56, 1.30, .11), (0, -1.86, 1.00), "leather", bev=.04, seg=4); box((.56, .66, .11), (0, -.93, 1.09), "leather", rot=(22, 0, 0), bev=.04, seg=4); box((.40, .28, .09), (0, -.78, 1.22), "cream", rot=(22, 0, 0), bev=.04, seg=4); box((.60, .85, .13), (0, -2.02, 1.01), "caliper", bev=.045, seg=4); box((.605, .12, .135), (0, -1.60, 1.012), "cream", bev=.045, seg=4)
        for y in (-.95, -2.15): [rod((s * .24, y, .70), (s * -.24, y + .0, .90), .014, "bright") for s in (-1, 1)]; [lathe([(-.02, .06), (.02, .06), (.02, 0)], (s * .24, y, .695), "rubber", n=18) for s in (-1, 1)]
        for s in (-1, 1): tube([(s * .31, -1.05, .95), (s * .31, -1.05, 1.16), (s * .31, -1.80, 1.16), (s * .31, -1.80, .95)], .011, "bright", bend=.05)
        # cupboards with clear doors, drawers, oxygen, monitor, bins
        box((.34, 1.05, .56), (-.86, -2.05, 2.10), "cream", bev=.02); [box((.008, .32, .46), (-.686, -1.71 - i * .34, 2.10), "gloss", bev=.004) for i in range(3)]; box((.36, 1.05, .78), (-.85, -2.05, 1.27), "cream", bev=.02); [box((.008, .98, .15), (-.666, -2.05, 1.02 + i * .17), "plate", bev=.006) for i in range(4)]; [box((.02, .16, .018), (-.655, -2.05, 1.05 + i * .17), "steel", bev=.004) for i in range(4)]
        for y in (-2.22, -2.46): lathe([(0, .085), (.02, .095), (.60, .095), (.68, .06), (.72, .028), (.78, .028), (.78, 0)], (.90, y, 1.0), "rim", axis='z', n=24); lathe([(.60, .096), (.68, .061), (.72, .029)], (.90, y, 1.0), "cream", axis='z', n=24)
        box((.12, .34, .28), (.96, -1.72, 1.26), "gloss", bev=.02); box((.006, .28, .20), (.895, -1.72, 1.28), "screen", bev=.002) if False else box((.006, .28, .20), (.895, -1.72, 1.28), "led", bev=.002) if False else box((.006, .28, .20), (.897, -1.72, 1.28), "blue", bev=.002)
        tube([(.45, .30, 2.36), (.45, -2.4, 2.36)], .014, "led" if False else "bright"); [rod((.45, y, 2.36), (.45, y, 2.44), .010, "bright") for y in (.2, -.7, -1.6, -2.3)]; box((.20, .15, .24), (.93, -1.72, 1.62), "paint2", bev=.02)
        for i in range(4): box((.10, .13, .20), (-.96, .22 - i * .16, 1.90), random.choice(["plate", "caliper", "blue"]), bev=.01) if False else None
    # ---- chequers in yellow and green, crosses and lettering
    for s, f in ((1, 'r'), (-1, 'l')):
        x = s * (HW + .0175); n = 12; w = 3.18 / n
        for k in range(2):
            for i in range(n):
                y = .50 - w * (i + .5); z = .86 + k * .22
                if abs(y + 1.72) < .62 and k == 0: continue
                box((.003, w - .001, .219), (x, y, z), "paint2" if (i + k) % 2 else "caliper", bev=0)
        text("AMBULANCE", .27, (x, -.95, 2.27), f, "caliper", wide=1.15); y = -2.12
        for a_ in (0, 60, 120): box((.004, .105, .46), (x, y, 1.80), "blue", rot=(a_, 0, 0), bev=.001)
        box((.006, .012, .30), (x + s * .001, y, 1.80), "plate", bev=0); text("999", .20, (x, .16, 2.28), f, "caliper") if False else None
        for i in range(5): y = 1.72 - .215 * (i + .5); LS.panel([(y - .107, .78, 0), (y + .107, .78, 0), (y + .107, .965, 0), (y - .107, .965, 0)], t=.003, off=.0125, m="paint2" if i % 2 else "caliper", r=0, mirror=False, bev=.001) if s > 0 else None
    for s in (-1, 1):
        for i in range(5): y = 1.72 - .215 * (i + .5); box((.003, .214, .185), (s * .9985, y, .872), "paint2" if i % 2 else "caliper", bev=0) if s < 0 and y < 1.52 else None
    text("AMBULANCE", .19, (0, 0, 0), 'f', "caliper", part="_t", wide=1.05); o = parts.pop("_t")[0]
    for v in o.data.vertices: # written backwards, for the mirror of the car in front, and laid on the bonnet
        x = -v.co.x; z = v.co.z; y = 2.33 + z * .9; v.co = Vector((x, y, 0)); hit = None
        dg = bpy.context.evaluated_depsgraph_get(); ok, loc, *_ = bpy.context.scene.ray_cast(dg, Vector((x, y, 1.75)), Vector((0, 0, -1))); v.co = Vector((x, y, (loc.z if ok else 1.2) + .003))
    o.data.flip_normals() if False else None; parts["hull"].append(o)
    text("AMBULANCE", .22, (0, Y1 - .0165, 2.28), 'b', "caliper", wide=1.05)
    for s in (-1, 1):
        for i in range(6): wall([(s * (.93 - i * .16), .70, 0), (s * (.85 - i * .16), .70, 0), (s * (.62 - i * .16 + .02), 1.30, 0), (s * (.70 - i * .16 + .02), 1.30, 0)], Y1 - .0165, Y1 - .0135, "paint2" if i % 2 == 0 else "caliper", r=0, bev=.0005) if .62 - i * .16 > .02 else None
    # ---- lights on the roof
    box((1.72, .32, .05), (0, .34, H + .025), "plastic", bev=.015, seg=3); [box((.52, .27, .11), (s * .54, .34, H + .095), "blue", bev=.035, seg=4) for s in (-1, 1)]; box((.50, .25, .09), (0, .34, H + .085), "plate", bev=.02, seg=3); [box((.22, .13, .09), (s * .86, Y1 + .12, H + .045), "blue", bev=.03, seg=4) for s in (-1, 1)]
    for s in (-1, 1): p_ = LS.pt(.33, .665, .03); box((.12, .02, .035), (s * .36, LS.pt(.36, .69, .02)[1], .692), "blue", bev=.006); box((.012, .16, .05), (s * (HW + .02), -2.45, 2.40), "blue", bev=.005); box((.010, .20, .06), (s * (HW + .02), .30, 2.40), "plate", bev=.005)

if __name__ == "__main__":
    import time; t0 = time.time()
    if M in ("Parcel van", "Ice cream van", "Ambulance"): d = van(); {"Parcel van": parcel, "Ice cream van": icecream, "Ambulance": ambulance}[M](d); L_, E_ = 5.6, (-.5, 1.08, 1.83)
    print("BUILT %.0fs" % (time.time() - t0), sum(len(o.data.polygons) for v in parts.values() for o in v))
    if len(arg) > 2:
        n = M.replace(" ", "_"); P = arg[2]; k = L_ / 5.6
        view(P, n + "_f", (3.9 * k, 5.6 * k, 1.9), (0, .1, 1.2), 40); view(P, n + "_b", (-4.0 * k, -5.4 * k, 2.2), (0, -.1, 1.2), 40); view(P, n + "_s", (7.6 * k, 0, 1.6), (0, 0, 1.25), 40); view(P, n + "_n", (1.6, 4.9 * k, 1.7), (.1, 2.0 * k, 1.05), 40)
        for q, look in (("i0", (E_[0], 9, 1.0)), ("i1", (-9, 1.5, 1.0)), ("i2", (9, 2.5, 1.0)), ("i3", (1.5, -4, 1.3))): view(P, n + "_" + q, E_, look, 18)
    if arg[1] != "-": done(arg[1], d["hubs"], d["sw"])
