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
    ext([(-2.72, .52), (-2.72, .61), (.54, .61), (.54, .52)], HW - .035, HW + .012, "plate" if False else "bright" if ICE else "steel", mirror=True, bev=.006, r=.01) if False else None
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

def lorry():
    """A cab over engine lorry with a curtain sided body."""
    p = (-.62, 1.10, -2.55); W = 1.16; F = 3.70; FA, RA, R = 2.72, -2.10, .48; AR = .62; WZ = .50
    S, E, EY = cab(p, W, F, 1.92, 2.92, 1.76, 2.64, 1.145, FA, AR, WZ, .42, doors=[(3.4, 2.13, None)])
    ed = lambda z, k=0.0: S.pt(S.b + .03 + k, z)[1]; ue = S.b + .025; U = S.U
    # ---- grille panel, corner wind deflectors
    g = [(-.70, .88, .05), (.70, .88, .05), (.78, 1.53, .10), (-.78, 1.53, .10)]; ub = S.a + .02
    S.lay([(-ub, .83, .02), (ub, .83, .02), (ub, 1.675, .02), (-ub, 1.675, .02)], [g], r=.02, t=.026, bev=.008); S.lay(grown(g, .03), t=.01, off=-.07, m="under"); S.lay(grown(g, .005), [grown(g, -.03)], t=.07, off=-.014, m="gloss", bev=.012, r=.09)
    for i in range(6): z = .945 + i * .098; x = .68 + .012 * i; S.lay(rect(-x, z - .030, x, z + .030, .02), t=.030, off=-.022, m="plastic", r=.02, bev=.010); S.lay(rect(-x, z + .018, x, z + .026, 0), t=.010, off=-.004, m="bright", r=0, bev=.002)
    lathe([(0, .085), (.014, .083), (.020, .070), (.014, .062), (.012, 0)], S.pt(0, 1.605, .0), "bright", axis='y', n=36)
    S.lay([(ub + .008, .83, .02), (ue + .10, .83, .03), (ue + .06, 1.675, .03), (ub + .008, 1.675, .02)], [[(ub + .09, 1.0, .02), (ue - .02, 1.0, .03), (ue - .04, 1.52, .03), (ub + .09, 1.52, .02)]], t=.026, r=.02, mirror=True, bev=.008); S.lay([(ub + .06, .97), (ue + .005, .97), (ue - .015, 1.55), (ub + .06, 1.55)], t=.012, off=-.032, m="gloss", mirror=True)
    # ---- bumper with the lights in it, steps behind
    hl = [(.70, .585, .03), (S.b - .02, .625, .05), (S.b - .01, .765, .04), (.72, .735, .03)]; fg = [(.62, .455, .03), (.92, .455, .03), (.92, .545, .03), (.62, .545, .03)]; it = [(-.52, .47, .04), (.52, .47, .04), (.52, .60, .04), (-.52, .60, .04)]; bu = U(FA + AR + .015, .6)
    S.lay([(-bu, .385, 0), (-S.a, .345, .1), (S.a, .345, .1), (bu, .385, 0), (bu, .80, .02), (-bu, .80, .02)], [hl, [(-u, z, r) for u, z, r in hl][::-1], fg, [(-u, z, r) for u, z, r in fg][::-1], it], t=.035, off=.018, m="paint", r=.02, bev=.010, seg=2)
    lamps(S, hl, [(.79, .665, .054), (.93, .680, .056)], deep=.08, amber=[(1.03, .645), (1.13, .655), (1.13, .735), (1.03, .725)]); S.lay(grown(fg, .02), t=.01, off=-.03, m="gloss", mirror=True); lathe([(0, 0), (0, .032), (.022, .038), (.026, .030), (.028, 0)], S.pt(.77, .50, -.026), "lens", part="lamps", axis='y', n=24, mirror=True)
    S.lay(grown(it, .03), t=.01, off=-.05, m="under"); [S.lay(rect(-.50, .495 + i * .035, .50, .507 + i * .035, 0), t=.03, off=-.02, m="plastic", r=0) for i in range(3)]; plates(S.pt(0, .70, .05)[1], .70, -3.72, .62)
    S.lay(rect(-.62, .35, .62, .385, .01), t=.03, off=.03, m="plastic")
    # steps up to the door, in the corner behind the bumper
    st = [(FA + AR + .01, .83), (ed(1.1), .83), (ed(1.1), 1.135), (FA + .22, 1.135)] + [(FA + AR * cos(radians(a)) , WZ + AR * sin(radians(a)), 0) for a in (68, 58, 48, 40, 33)]
    S.panel(st, t=.026, r=.0); box((.07, .20, .035), (W - .015, 3.29, .90), "steel", mirror=True, bev=.006); box((.10, .18, .035), (W - .045, 3.37, .50), "steel", mirror=True, bev=.006)
    rb = [(FA + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in range(118, 176, 8)]; S.panel([(FA - .27, 1.135, 0)] + rb + [(FA - AR + .0, .50, 0), (1.99, .50, 0), (1.99, 1.135, 0)], t=.026, r=0); S.panel([(p_[0], p_[1], 0) for p_ in arc(FA, WZ, AR + .035, 24, 172, 30) + arc(FA, WZ, AR - .006, 172, 24, 30)], t=.034, off=.014, m="plastic", r=0, bev=.012)
    arch(FA, WZ, AR + .01, .50, W - .03, 0, 184); S.panel([(1.99, 1.137), (FA + .30, 1.137), (FA + .30, 1.143), (1.99, 1.143)], t=.01, off=-.02, m="under", r=0)
    # ---- sun visor, marker lights, mirrors, deflectors on the roof and sides
    vis = lambda u, v, w: (S.pt(u, 2.665, 0)[0], S.pt(u, 2.665, .02 + v + w * .3)[1], 2.70 - .35 * v + w); plate([(-.98, 0, 0)] + [(.98, 0, 0), (.92, .24, .06), (-.92, .24, .06)], t=.012, f=vis, cuts=[('u', [i * .1 for i in range(-9, 10)])], m="gloss")
    for x in (-.78, -.26, .26, .78): box((.13, .05, .035), (x, S.pt(x, 2.80, .012)[1], 2.80), "amber", bev=.012, seg=3)
    mirrors(S, ed(2.35) - .02, 2.30, h=.52, w=.21, out=.14); box((.20, .10, .16), (.70, S.pt(.7, 2.55, .16)[1], 2.56), "plastic", bev=.035, seg=4); rod((.70, S.pt(.7, 2.7, 0)[1], 2.72), (.70, S.pt(.7, 2.55, .16)[1], 2.62), .012, "plastic")
    H = 3.36; fa = Skin(1.10, 3.36, .32, B=1.90, lean=lambda z: max(0, z - 2.90) * 1.75, y1=1.95, tum=lambda z: max(0, z - 2.9) * .12, T=H, R=.09, bow=.10); fu = fa.U(1.93, 2.95)
    fa.lay([(-fu, 2.895, 0), (fu, 2.895, 0), (fa.U(1.93, H), fa.top, 0), (-fa.U(1.93, H), fa.top, 0)], r=0, t=.025); fa.roof(y0=1.93)
    ext([(1.92, 1.16, .02), (1.62, 1.16, .04), (1.62, 3.0, .06), (1.92, 2.75, .02)], W - .035, W - .005, "paint", mirror=True, bev=.01)
    for x in (.40, .48): rod((x, 3.0, 2.95), (x, 3.32, 2.98), .030, "bright") if False else lathe([(-.18, .028), (.10, .032), (.16, .055), (.17, .055), (.12, .02), (.12, 0)], (x - .04, 3.10 - (x - .4), 3.01), "bright", axis='y', n=20) if x < .45 else None
    # ================ the cab's inside
    seat(p, belt=-1); seat((.62, 1.10, -2.55), belt=1); dash(p, W - .075, F - .10, E - .575); sw = steer(p, 3.38, R=.215)
    with indoors(): # a bunk with a rolled blanket, a curtain rail, net pockets
        box((2.10, .16, .10), (0, 2.03, 2.0), "leather", bev=.03, seg=3); lathe([(-.40, 0), (-.40, .09), (.40, .09), (.40, 0)], (.4, 2.05, 2.13), "caliper", n=20); tube([(-1.04, 2.02, 2.70), (1.04, 2.02, 2.70)], .010, "bright"); [sheet([[(s * (1.05 - .015 * (j % 2)), 2.02 + j * .012, 2.70), (s * (1.05 - .02 * (j % 2)), 2.02 + j * .012, 1.95)] for j in range(9)], m="leather") for s in (-1, 1)]
    # ================ the body
    HW, Y0, Y1, Z0, Z1 = 1.25, 1.58, -3.62, 1.08, 3.30; L = Y0 - Y1
    box((HW * 2, L, .10), (0, (Y0 + Y1) / 2, Z0 + .03), "steel", bev=.01); ext([(Y1, Z0 - .06, .01), (Y0, Z0 - .06, .01), (Y0, Z0 + .10, .01), (Y1, Z0 + .10, .01)], HW - .03, HW + .012, "steel", mirror=True, bev=.008)
    for i in range(int(L / .30)): box((.006, .16, .035), (HW + .014, Y0 - .20 - i * .30, Z0 + .055), "red" if i % 2 else "plate", mirror=True, bev=.001)
    wall([(-HW + .01, Z0, .03), (HW - .01, Z0, .03), (HW - .01, Z1, .06), (-HW + .01, Z1, .06)], Y0 - .03, Y0, "cream", bev=.008); [box((.04, .02, 2.0), (x, Y0 + .008, 2.18), "cream", bev=.006) for x in (-.9, -.45, 0, .45, .9)]
    ext([(Y1, Z1 - .13, .01), (Y0, Z1 - .13, .01), (Y0, Z1 + .02, .03), (Y1, Z1 + .02, .03)], HW - .05, HW + .014, "plate", mirror=True, bev=.012); box((HW * 2 - .06, L, .02), (0, (Y0 + Y1) / 2, Z1), "cream", bev=0); [box((HW * 2 - .1, .03, .012), (0, Y0 - .4 - i * .58, Z1 + .014), "cream", bev=.005) for i in range(9)]
    for y in (Y0 - .035, Y1 + .045): ext([(y - .045, Z0 + .08, .01), (y + .045, Z0 + .08, .01), (y + .045, Z1 - .1, .01), (y - .045, Z1 - .1, .01)], HW - .05, HW + .016, "plate", mirror=True, bev=.012)
    n = 9; st_ = (L - .18) / n # curtains: cloth pulled in at every strap
    def cl(y, z): t = ((Y0 - .09 - y) / st_) % 1.0; k = (z - Z0) / (Z1 - Z0); return HW - .012 + .026 * sin(pi * t) ** .8 + .004 * sin(y * 23 + z * 3) * sin(pi * t) - .012 * math.exp(-((k - .02) / .05) ** 2)
    for s in (-1, 1): sheet([[(s * cl(y, z), y, z) for z in [Z0 + .10 + (Z1 - .20 - Z0) * j / 14 for j in range(15)]][::s] for y in [Y0 - .08 - (L - .16) * i / 90 for i in range(91)]], m="paint", two=False, smooth=80)
    with indoors(): [box((.01, L - .1, Z1 - Z0 - .1), (s * (HW - .05), (Y0 + Y1) / 2, (Z0 + Z1) / 2), "under", bev=0) for s in (-1, 1)]
    for i in range(n + 1):
        y = Y0 - .09 - st_ * i; y = min(Y0 - .10, max(Y1 + .10, y)); box((.006, .045, 2.02), (HW + .004, y, 2.17), "rubber", mirror=True, bev=.001); box((.022, .055, .13), (HW + .014, y, Z0 + .22), "bright", mirror=True, bev=.006); rod((HW + .016, y, Z0 + .13), (HW + .022, y, Z0 - .02), .007, "bright", mirror=True, n=6); box((.016, .05, .03), (HW + .012, y, Z0 + .13), "steel", mirror=True, bev=.004)
    for s, f in ((1, 'r'), (-1, 'l')): text("BRACKEN", .62, (s * (HW + .034), -1.02, 2.46), f, "plate", wide=1.25, t=.004); text("HAULAGE  &  STORAGE", .235, (s * (HW + .034), -1.02, 1.90), f, "paint2", wide=1.25, t=.004)
    # ---- back doors with locking bars
    wall([(-HW, Z0 - .06, .01), (HW, Z0 - .06, .01), (HW, Z1 + .02, .04), (-HW, Z1 + .02, .04)], Y1 - .01, Y1 + .04, "plate", holes=[rect(-HW + .07, Z0 + .10, HW - .07, Z1 - .10, .01)], bev=.01)
    for s in (-1, 1):
        a_, b_ = sorted((s * .005, s * (HW - .078))); wall([(a_, Z0 + .105, .01), (b_, Z0 + .105, .01), (b_, Z1 - .105, .01), (a_, Z1 - .105, .01)], Y1 - .004, Y1 + .03, "cream", bev=.006)
        for x in (.22, .72): rod((s * x, Y1 - .035, Z0 + .04), (s * x, Y1 - .035, Z1 - .04), .015, "bright"); [box((.07, .035, .05), (s * x, Y1 - .018, z), "steel", bev=.006) for z in (Z0 + .16, 1.75, 2.5, Z1 - .16)]; box((.05, .02, .05), (s * x, Y1 - .035, Z0 + .03), "bright", bev=.006); tube([(s * x, Y1 - .05, 1.42), (s * (x + .02), Y1 - .06, 1.42), (s * (x + .30), Y1 - .045, 1.40)], .012, "bright", bend=.02)
        for z in (1.35, 1.95, 2.55, 3.05): box((.13, .025, .05), (s * (HW - .07), Y1 - .016, z), "steel", bev=.006); rod((s * (HW - .035), Y1 - .025, z - .045), (s * (HW - .035), Y1 - .025, z + .045), .014, "steel")
        for z in range(9): box((.006, .012, .16), (s * (HW - .035), Y1 - .014, 1.35 + z * .20), "red" if z % 2 else "plate", bev=.001) if False else None
    [text("Bracken", .085, (s * .47, Y1 - .009, 2.86), 'b', "paint", wide=1.1) for s in (-1, 1)]
    # ---- chassis, tanks, guards, lights
    underside(2.0, -3.6, .80); sideguard(.72, -1.32, 1.17); box((2.30, .09, .13), (0, -3.60, .55), "steel", bev=.015); [box((.07, .10, .42), (s * .62, -3.55, .74), "steel", bev=.01) for s in (-1, 1)]; [box((.10, .006, .12), (s * (.12 + i * .20), -3.647, .55), "red" if i % 2 else "plate", bev=.001) for i in range(6) for s in (-1, 1)]
    rearlamps(.86, -3.63, .80, w=.42, h=.0) if False else None
    for s in (-1, 1):
        box((.46, .07, .15), (s * .88, -3.60, .80), "plastic", bev=.015, seg=3)
        for k, (m, w) in enumerate((("red", .14), ("red", .11), ("amber", .09), ("plate", .07))): box((w - .012, .02, .115), (s * (1.09 - [.07, .195, .295, .375][k]), -3.640, .80), m, bev=.008, seg=3)
    lathe([(-.60, 0), (-.60, .22), (-.57, .26), (.57, .26), (.60, .22), (.60, 0)], (-.86, 1.10, .74), "bright", axis='y', n=36); [box((.545, .05, .545), (-.86, 1.10 + k, .74), "steel", bev=.20, seg=4) for k in (-.32, .32)]; lathe([(0, .05), (.05, .05), (.06, .03), (.06, 0)], (-.98, 1.45, .97), "plastic", axis='z', n=20); box((.12, .95, .02), (-.86, 1.10, 1.01), "steel", bev=.004)
    box((.44, .62, .44), (.90, 1.25, .72), "plastic", bev=.03, seg=3); lathe([(-.24, 0), (-.23, .14), (.23, .14), (.24, 0)], (.90, .66, .74), "steel", axis='y', n=24); lathe([(-.30, 0), (-.29, .19), (.29, .19), (.30, 0)], (.82, 1.82, .62), "steel", axis='x', n=24)
    mudguard(RA, R, .60, .66, 1.22); flap(RA - .66, .94); flap(FA - .70, .90, w=.32); wheel("hull", (.0, -1.05 if False else -.55, .62), 1, .001, .001, .001) if False else None
    ax = wheels(R, .30, .98, [FA, RA], .285, ["front", "rear"], nuts=10, cap="steel", face="plate"); box((1.9, 1.2, .02), (0, 2.75, .66), "under", bev=0); box((.78, 1.1, .5), (0, 2.75, .82), "under", bev=.04)
    return dict(hubs=ax, sw=sw, L=7.5, eye=(-.62, 2.63, 2.37), H=3.3)

def army():
    """A six wheeled army truck with a canvas back."""
    p = (-.66, 1.06, -2.3); W = 1.17; F = 3.50; R = .52; FA = 2.35; WZ = .56; AR = .66; B = 1.80
    S, E, EY = cab(p, W, F, B, 2.80, 1.78, 2.52, 1.235, FA, AR, WZ, .60, rc=.09, lean=.10, tum=.045, R=.05, bow=.02, doors=[(3.3, 1.98, None)], army=True, wip=(.95, -.15), wiplen=.42)
    ed = lambda z, k=0.0: S.pt(S.b + .03 + k, z)[1]; ue = S.b + .025
    # ---- the flat front: slatted grille, bolted panels, brush guard, big bumper
    g = rect(-.60, 1.02, .60, 1.56, .03); S.lay(rect(-ue, .86, ue, 1.70, .01), [g], t=.026, r=.01, bev=.005); S.lay(grown(g, .02), t=.01, off=-.06, m="under"); [S.lay(rect(-.59, 1.05 + i * .062, .59, 1.082 + i * .062, .004), t=.045, off=-.020, m="paint", r=.004, bev=.004) for i in range(9)]; [S.lay(rect(x - .018, 1.02, x + .018, 1.56, .004), t=.012, off=.006, m="paint", r=.004) for x in (-.2, .2)]
    for x, z in [(x_, z_) for x_ in (-1.0, -.82, -.66, .66, .82, 1.0) for z_ in (.92, 1.64)] + [(x_, 1.30) for x_ in (-.66, .66)]: lathe([(0, .012), (.006, .011), (.008, 0)], S.pt(x, z, .013), "steel", axis='y', n=6)
    for s in (-1, 1): tube([S.pt(s * .84, 1.12, 0), S.pt(s * .84, 1.12, .06), S.pt(s * .84, 1.46, .06), S.pt(s * .84, 1.46, 0)], .012, "steel", bend=.03); box((.20, .03, .10), S.pt(s * .84, 1.0, .0), "steel", bev=.01)
    by = F + .10; box((2.40, .20, .30), (0, by - .02, .72), "paint", bev=.02, seg=3); box((2.36, .30, .02), (0, by - .10, .88), "steel", bev=.004); [box((.05, .02, .012), (-1.0 + .1 * i, by - .06, .892), "steel", bev=.002) for i in range(21)]
    for s in (-1, 1): # lights sunk in the bumper, tow hooks and shackles
        box((.44, .02, .22), (s * .90, by + .08, .73), "gloss", bev=.02, seg=3); lathe([(0, 0), (.002, .055), (.025, .082), (.032, .084), (.036, .078)], (s * .82, by + .085, .73), "bright", axis='y', n=32); lathe([(.002, .034), (.026, .032), (.034, .02), (.036, 0)], (s * .82, by + .085, .73), "lens", part="lamps", axis='y', n=20); lathe([(.030, .080), (.040, .05), (.044, 0)], (s * .82, by + .085, .73), "lens", part="glass", axis='y', n=28); lathe([(0, .042), (.022, .040), (.030, .025), (.032, 0)], (s * 1.02, by + .085, .77), "amber", axis='y', n=20); lathe([(0, .034), (.022, .032), (.030, .02), (.032, 0)], (s * 1.02, by + .085, .675), "lens", part="lamps", axis='y', n=20)
        tube([(s * .905 - .21, by + .11, .63), (s * .905 - .21, by + .16, .63), (s * .905 - .21, by + .16, .84), (s * .905 - .21, by + .11, .84)], .011, "steel", bend=.03); tube([(s * .905 + .21, by + .11, .63), (s * .905 + .21, by + .16, .63), (s * .905 + .21, by + .16, .84), (s * .905 + .21, by + .11, .84)], .011, "steel", bend=.03); [rod((s * .905 - .21, by + .16, z), (s * .905 + .21, by + .16, z), .009, "steel") for z in (.69, .78)]
        box((.05, .16, .14), (s * .42, by + .12, .66), "steel", bev=.015); tube([(s * .42 - .05, by + .16, .66), (s * .42 - .05, by + .26, .64), (s * .42 + .05, by + .26, .64), (s * .42 + .05, by + .16, .66)], .016, "caliper", bend=.045); rod((s * .42 - .07, by + .165, .66), (s * .42 + .07, by + .165, .66), .014, "steel")
    box((.50, .012, .12), (0, by + .088, .76), "gloss", bev=.004); text("TR 47 206", .085, (0, by + .096, .76), 'f', "plate", wide=1.2)
    # ---- arch, step box, exhaust, mirrors, roof kit
    ar_ = arc(FA, WZ, AR + .05, 12, 168, 26) + arc(FA, WZ, AR - .004, 168, 12, 26); S.panel([(1.87, .74, 0)] + [(FA + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in range(164, 11, -6)] + [(S.pt(S.b, 1)[1] - .01, .70, 0), (S.pt(S.b, 1)[1] - .01, 1.225, 0), (1.87, 1.225, 0)], t=.026, r=0); ext(ar_, W - .02, W + .06, "paint", r=0, bev=.012, mirror=True); arch(FA, WZ, AR + .01, .50, W, 0, 182)
    box((.10, .34, .03), (W + .02, 3.22, .60), "steel", mirror=True, bev=.005); [box((.012, .03, .22), (W + .05, 3.22 + k, .70), "steel", mirror=True, bev=.004) for k in (-.14, .14)]; tube([S.pt(S.U(1.93, 1.4), 1.4, 0), (W + .06, 1.90, 1.4), (W + .06, 1.90, 2.2), S.pt(S.U(1.93, 2.2), 2.2, 0)], .012, "steel", mirror=True, bend=.03)
    mirrors(S, ed(2.25) - .02, 2.20, h=.44, w=.19, out=.17, m="plastic"); [box((.13, .05, .04), (x, S.pt(x, 2.70, .012)[1], 2.70), "amber", bev=.012, seg=3) for x in (-.95, -.12, 0, .12, .95)]
    lathe([(0, .40), (.03, .40), (.05, .37), (.05, .32), (.03, .31), (.03, 0)], (.45, 2.55, 2.80), "paint", axis='z', n=32); lathe([(.03, .30), (.07, .29), (.09, .20), (.10, 0)], (.45, 2.55, 2.80), "paint", axis='z', n=32); box((.16, .05, .03), (.45, 2.40, 2.91), "steel", bev=.008); rod((-1.0, 1.90, 2.80), (-1.02, 1.80, 4.0), .005, "plastic", n=6); lathe([(0, .03), (.06, .026), (.10, .008)], (-1.0, 1.90, 2.78), "plastic", axis='z', n=12)
    tube([(-.98, 1.62, .75), (-.98, 1.62, 1.6), (-.98, 1.62, 2.75), (-1.02, 1.50, 2.92)], .055, "steel", bend=.08, n=6); lathe([(0, .10), (.02, .115), (.80, .115), (.82, .10)], (-.98, 1.62, 1.55), "steel", axis='z', n=24); [box((.012, .16, .05), (-1.10, 1.62, z), "paint", bev=.004) for z in (1.65, 1.95, 2.25)]
    lathe([(0, .16), (.03, .17), (.50, .17), (.55, .13), (.55, 0)], (.95, 1.60, 1.75), "plastic", axis='z', n=28); tube([(.95, 1.60, 1.8), (.95, 1.60, 1.4), (.6, 1.65, 1.2)], .06, "rubber", bend=.12)
    # ================ inside the cab: a plain steel place
    seat(p, belt=-1, m="canvas", m2="canvas"); seat((.66, 1.06, -2.3), belt=1, m="canvas", m2="canvas"); dash(p, W - .075, F - .06, E - .575, glove=False); sw = steer(p, 3.12, R=.215)
    with indoors():
        box((.26, .22, .16), (.60, 3.10, 1.60), "paint", bev=.012); [lathe([(0, .020), (.018, .018), (.018, 0)], (.52 + i * .055, 2.985, 1.58), "gloss", axis='y', n=16, rot=(0, 0, 180)) for i in range(4)]; box((.10, .006, .04), (.55, 2.988, 1.635), "led", bev=.002); tube([(.70, 2.98, 1.62), (.78, 2.88, 1.50), (.74, 2.90, 1.42)], .008, "rubber", bend=.03); box((.05, .05, .11), (.74, 2.90, 1.38), "plastic", bev=.012)
        box((.09, .09, .34), (1.02, 1.93, 1.45), "caliper", bev=.04, seg=4); box((.30, .10, .22), (.25, 1.90, 2.15), "canvas", bev=.03, seg=3); box((.34, .04, .20), (-.35, 1.87, 2.2), "plastic", bev=.006)
    # ================ the load bed
    Y0, Y1, Z, HW = 1.42, -3.52, 1.16, 1.22; L = Y0 - Y1; n = 4; pl = L / n
    box((HW * 2, L, .07), (0, (Y0 + Y1) / 2, Z), "card", bev=.004); [box((.006, L, .004), (-1.1 + i * .22, (Y0 + Y1) / 2, Z + .036), "under", bev=0) for i in range(11)]; ext([(Y1, Z - .16, .01), (Y0, Z - .16, .01), (Y0, Z + .04, .01), (Y1, Z + .04, .01)], HW - .05, HW + .015, "paint", mirror=True, bev=.008); [box((HW * 2, .09, .13), (0, Y0 - .2 - i * .56, Z - .10), "under", bev=.01) for i in range(9)]
    for i in range(n): # ribbed drop sides with latches and hinges
        a, b = Y0 - pl * i - .02, Y0 - pl * (i + 1) + .02
        ext([(b, Z + .05, .01), (a, Z + .05, .01), (a, 1.78, .02), (b, 1.78, .02)], HW - .035, HW - .005, "paint", mirror=True, bev=.006)
        for z in (1.31, 1.47, 1.63): ext([(b + .05, z - .035, .03), (a - .05, z - .035, .03), (a - .05, z + .035, .03), (b + .05, z + .035, .03)], HW - .01, HW + .018, "paint", mirror=True, bev=.012)
        for y in (a - .16, b + .16): box((.03, .07, .09), (HW + .012, y, Z + .03), "steel", mirror=True, bev=.008)
        for y in (a - .03, b + .03): box((.02, .03, .10), (HW + .012, y, 1.70), "steel", mirror=True, bev=.005)
    for i in range(n + 1): y = Y0 - pl * i; y = min(Y0 - .03, max(Y1 + .03, y)); box((.07, .07, .70), (HW - .01, y, 1.47), "paint", mirror=True, bev=.008); box((.012, .05, .05), (HW + .03, y, 1.24), "amber" if i < n else "red", mirror=True, bev=.005)
    wall(rect(-HW, Z + .05, HW, 1.80, .02), Y0 - .035, Y0, "paint"); wall(rect(-HW + .03, Z + .05, HW - .03, 1.74, .02), Y1, Y1 + .035, "paint"); [wall(rect(-1.1, z - .03, 1.1, z + .03, .025), Y1 - .02, Y1 + .01, "paint", bev=.010) for z in (1.32, 1.46, 1.60)]; [box((.04, .03, .10), (s * 1.15, Y1 - .01, 1.66), "steel", bev=.006) for s in (-1, 1)]
    # canvas over five hoops: tight at the hoops, sagging between, gathered at the bottom
    hoop = fillet([(HW - .02, 1.66, 0), (HW - .02, 2.52, .30), (.86, 2.93, .34), (-.86, 2.93, .34), (-HW + .02, 2.52, .30), (-HW + .02, 1.66, 0)], seg=7); H_ = []
    for a, b in zip(hoop, hoop[1:]): m_ = max(1, int((b - a).length / .16)); H_ += [a + (b - a) * i / m_ for i in range(m_)]
    H_.append(hoop[-1]); N = 72
    def cloth(i, q, k=0.0):
        y = Y0 + .03 - (L + .02) * i / N; t = (i / N * n) % 1.0; sg = sin(pi * t) if 0 < i < N else 0; z = q[1]; d = Vector((q[0], (z - 2.1))).normalized(); low = max(0, 1 - (z - 1.66) / .5)
        r_ = -.050 * sg * (1 - low * .5) + .006 * sin(i * 1.9 + z * 9) * low + .005 * sin(i * .9 + q[0] * 7) + k; x_ = q[0] + d.x * r_; o_ = min(1, max(0, (2.06 - z) / .22)); o_ = o_ * o_ * (3 - 2 * o_); x_ = x_ * (1 - o_) + (HW + .040 + .010 * sin(i * 1.7) * low) * o_ * (1 if x_ > 0 else -1); return (x_, y, z + d.y * r_ * (1 if z > 2.2 else .1))
    sheet([[cloth(i, q) for q in H_] for i in range(N + 1)], m="canvas", t=.012, smooth=70)
    for i in range(n + 1): y = Y0 + .03 - (L + .02) * i / n; tube([(q[0] * .985, min(Y0 - .02, max(Y1 + .05, y)), q[1] - .012) for q in H_], .018, "steel", n=3, bend=.02)
    for i in range(1, N, 6): c_ = cloth(i, H_[0]); [tube([(s * (abs(c_[0]) + .004), c_[1], 1.70), (s * (HW + .045), c_[1] + .01, 1.60), (s * (HW + .024), c_[1], 1.47)], .005, "card", n=2, bend=.02) for s in (-1, 1)]; [lathe([(0, .014), (.004, .012), (.004, .007)], (s * (abs(c_[0]) + .002), c_[1], 1.70), "bright", n=12) if s > 0 else None for s in (-1, 1)]
    sheet([[(q[0] * k_, Y0 + .032 + .02 * (1 - k_), 1.72 + (q[1] - 1.72) * k_) for q in H_] for k_ in (1.0, .7, .35, .01)], m="canvas", t=.012) # the front end
    lathe([(-.98, 0), (-.98, .055), (-.6, .062), (0, .055), (.6, .062), (.98, .055), (.98, 0)], (0, Y1 - .02, 2.84), "canvas", n=20); [box((.04, .15, .15), (x, Y1 - .02, 2.84), "card", bev=.06, seg=4) for x in (-.6, 0, .6)] # the back flap rolled up
    with indoors(): # benches and stores
        for s in (-1, 1): [box((.10, L - .5, .022), (s * (HW - .16 - k * .12), (Y0 + Y1) / 2, 1.62), "card", bev=.005) for k in range(3)]; [box((.03, .04, .42), (s * (HW - .30), Y0 - .4 - i * 1.0, 1.40), "steel", bev=.004) for i in range(5)]
        for x, y, w, l, h, m in ((-.18, .70, .62, 1.0, .50, "canvas"), (.30, -.30, .55, .9, .42, "card"), (-.25, -.45, .45, .8, .55, "paint"), (.05, -1.45, .70, .70, .60, "card"), (.02, 1.10 - .0, .0, .0, .0, "")):
            if not m: continue
            box((w, l, h), (x, y, Z + .04 + h / 2), m, bev=.010); [box((w + .012, .05, h + .012), (x, y + d * l, Z + .04 + h / 2), "steel" if m != "card" else "canvas", bev=.004) for d in (-.32, .32)]; text("STORES", .10, (x, y - l / 2 - .002, Z + .04 + h * .6), 'b', "plate", t=.002)
        for i in range(3): box((.18, .34, .46), (-.35 + i * .21, -2.55, Z + .28), "paint", bev=.03, seg=3); lathe([(0, .03), (.04, .03), (.04, 0)], (-.35 + i * .21, -2.45, Z + .50), "steel", axis='z', n=14)
        sheet([[(-.4 + .10 * i, .70 + .55 - 1.1 * j / 6, Z + .555 + .02 * sin(i * 2 + j)) for i in range(5)] for j in range(7)], m="canvas") if False else None
    # ---- chassis, spare wheel, tanks, rear
    underside(3.2, -3.5, .92, h=.26); box((2.36, .14, .20), (0, -3.50, .82), "steel", bev=.015); [rearlamps(s * .94, -3.575, .84, w=.28, h=.15) if s > 0 else None for s in (-1, 1)]; box((.5, .01, .11), (0, -3.575, .82), "gloss", bev=.003); text("TR 47 206", .08, (0, -3.582, .82), 'b', "plate", wide=1.2)
    for s in (-1, 1): tube([(s * .55 - .05, -3.55, .74), (s * .55 - .05, -3.68, .72), (s * .55 + .05, -3.68, .72), (s * .55 + .05, -3.55, .74)], .016, "steel", bend=.04); flap(-3.28, .98, w=.40, h=.42, z=.58) if s > 0 else None
    lathe([(0, .10), (.06, .10), (.10, .05), (.14, .05), (.16, 0)], (0, -3.57, .98), "steel", axis='y', n=20, rot=(0, 0, 180)); box((.44, 1.0, .46), (.98, .45, .80), "paint", bev=.05, seg=4); [box((.46, .04, .48), (.98, .45 + k, .80), "steel", bev=.05, seg=4) for k in (-.3, .3)]; lathe([(0, .05), (.05, .05), (.05, 0)], (1.05, .75, 1.03), "steel", axis='z', n=18)
    lathe([(-.42, 0), (-.41, .15), (.41, .15), (.42, 0)], (-.95, .55, .86), "steel", axis='y', n=24); lathe([(-.42, 0), (-.41, .15), (.41, .15), (.42, 0)], (-.95, .55, .58) if False else (-.66, .55, .70), "steel", axis='y', n=24); box((.36, .40, .30), (-1.0, -.10, .82), "paint", bev=.012); box((.02, .30, .20), (-1.185, -.10, .82), "steel", bev=.006)
    for ya in (-1.3, -2.45): arch(ya, R, .60, .70, 1.20, 30, 150) if False else None
    for y in (3.0,): box((1.8, .9, .02), (0, 2.9, .90), "under", bev=0)
    ax = wheels(R, .34, 1.0, [FA, -1.3, -2.45], .27, ["front", "front", "front"], nuts=10, chunky=True)
    return dict(hubs=ax, sw=sw, L=7.2, eye=(-.66, 2.38, 2.33), H=2.95)

def bus():
    """A single deck city bus."""
    p = (-.78, .62, -3.55); W, F, B, R = 1.25, 4.76, -4.72, .47; FA, RA = 2.65, -2.35; AR = .57; WZ = .49; T = 2.96; G0, G1 = 1.17, 2.46; Y1 = -4.50; E, EY = 1.89, 3.63
    S = Skin(W, F, .34, B=B, rr=.18, lean=lambda z: max(0, z - 1.0) * .10 + .12 * max(0, .8 - z) ** 2, y1=3.7, tum=lambda z: max(0, z - 1.2) * .022, T=T, R=.13, bow=.14, net=.30)
    U = lambda y, z, s: s * S.U(y, z); sd = lambda q, s: [(U(a[0], a[1], s), a[1], 0) for a in (q if s > 0 else q[::-1])]; yf = 4.30; uf = S.U(yf, 1.0); ar = lambda y, a0, a1: [(y + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in range(a0, a1, -8 if a1 < a0 else 8)]
    # ---- lower sides: separate skirt panels between dark shut lines, with a rub rail
    for s in (1, -1):
        ye = 3.24 if s > 0 else yf - .008; q = [(Y1, .36, 0), (Y1, G0 - .01, 0), (ye, G0 - .01, 0), (ye, .36, 0)] + ([(FA + AR + .0, .36, 0)] if s < 0 else []) + ar(FA, 0 if s < 0 else 4, 181) + [(FA - AR, .36, 0), (RA + AR, .36, 0)] + ar(RA, 0, 181) + [(RA - AR, .36, 0)]
        if s > 0: q = [(Y1, .36, 0), (Y1, G0 - .01, 0), (3.24, G0 - .01, 0), (3.24, .56, 0)] + ar(FA, 8, 181) + [(FA - AR, .36, 0), (RA + AR, .36, 0)] + ar(RA, 0, 181) + [(RA - AR, .36, 0)]
        S.lay(sd([tuple(x) for x in steps(q, 0, .3)], s), r=0, t=.026)
        for a, b in ((3.22, 3.24),) if s > 0 else (): pass
        for z, a, b in [(.72, 1.96, -1.66), (.72, -3.04, Y1)] + ([(.72, yf - .02, 3.30)] if s < 0 else []): S.lay(sd(steps(rect(b, z - .004, a, z + .004, 0), 0, .3), s), t=.004, off=.0135, m="under", r=0, bev=.0005)
        for y in (1.2, .3, -.6, -1.45, -3.35, -3.95): S.lay(sd(rect(y - .004, .37, y + .004, .72, 0), s), t=.004, off=.0135, m="under", r=0, bev=.0005)
        for a, b in [(1.98, -1.68), (-3.0, Y1 + .02)] + ([(yf - .05, 3.28)] if s < 0 else []): S.lay(sd(steps(rect(b, .955, a, .995, 0), 0, .3), s), t=.018, off=.016, m="steel", r=0, bev=.006)
        for k in range(5): S.lay(sd(rect(-3.90 + .0, .42 + k * .05, -3.42, .445 + k * .05, .004), s), t=.008, off=.014, m="under", r=.004) if s < 0 else None
        # ---- the glass: a dark band of windows, each one bonded in, with an opening top
        ed_ = [3.18, 2.02, .74, -.54, -1.82, -3.10, -4.42]; pn = [(a - .025, b + .025) for a, b in zip(ed_, ed_[1:])] + ([(yf - .07, 3.23)] if s < 0 else []); ho = [rect(b, G0 + .055, a, G1 - .035, .04) for a, b in pn]; y9 = 3.24 if s > 0 else yf - .008
        S.lay(sd(steps(rect(Y1, G0, y9, G1, 0), 0, .3), s), [sd(steps(h, .04), s) for h in ho], t=.028, off=.0, m="gloss", r=0)
        for h, (a, b) in zip(ho, pn):
            S.lay(sd(steps(grown(h, -.003), .04, .3), s), t=.005, off=.004, m="glass", part="glass", r=0, bev=.001)
            if a < 2.1: S.lay(sd(steps(rect(b + .02, 2.075, a - .02, 2.105, .005), .005, .3), s), t=.016, off=.006, m="gloss", r=0); S.lay(sd(rect((a + b) / 2 - .05, 2.13, (a + b) / 2 + .05, 2.155, .01), s), t=.016, off=-.012, m="steel", r=.0)
        S.lay(sd(steps(rect(Y1, G1 + .008, 4.36, S.top, 0), 0, .3), s), r=0, t=.026, m="cream")
        S.lay(sd(steps(rect(Y1, G1 + .008, 3.6, G1 + .035, 0), 0, .3), s), r=0, t=.010, off=.014, m="paint", bev=.002)
    # ---- corners at the back, back panel, window, engine grille, lights
    S.lay([(S.U(Y1 - .006, 1), .36, 0), (S.d + .02, .36, 0), (S.d + .02, S.top, 0), (S.U(Y1 - .006, 1), S.top, 0)], r=0, t=.026, mirror=True)
    yb = B; hw = W - .20; rw = rect(-.96, 1.42, .96, 2.32, .10); wall(rect(-hw, .40, hw, 2.86, .02), yb - .012, yb + .014, holes=[rw, rect(-.72, .52, .72, 1.02, .03)]); wall(grown(rw, .012), yb - .018, yb + .0, "gloss", holes=[grown(rw, -.035)], r=.10); wall(grown(rw, -.01), yb - .008, yb - .003, "glass", "glass", r=.09, bev=.001)
    S.lay([(S.d + .02, 2.80, 0), (S.e, 2.80, 0), (S.e, S.top, 0), (S.d + .02, S.top, 0)], r=0, t=.026, mirror=True); wall(rect(-.74, .50, .74, 1.04, .03), yb + .02, yb + .03, "under"); [box((1.42, .03, .012), (0, yb - .004, .555 + i * .046), "plastic", rot=(35, 0, 0), bev=.003) for i in range(10)]
    wall([(-hw, 1.115, 0), (hw, 1.115, 0), (hw, 1.125, 0), (-hw, 1.125, 0)], yb - .015, yb - .010, "under", r=0); [box((.05, .02, .03), (x, yb - .018, 1.10), "gloss", bev=.005) for x in (-.5, .5)]
    for s in (-1, 1):
        box((.13, .03, .56), (s * .965, yb - .016, .82), "gloss", bev=.02, seg=3)
        for z, m in ((1.02, "amber"), (.875, "red"), (.73, "red"), (.60, "plate")): lathe([(0, .052), (.014, .050), (.022, .035), (.025, 0)], (s * .965, yb - .030, z), m, axis='y', n=28, rot=(0, 0, 180))
        box((.05, .02, .13), (s * .965, yb - .014, 2.62), "red", bev=.008)
    box((.46, .02, .045), (0, yb - .016, 2.70), "red", bev=.008); text("Bramble Buses", .15, (0, yb - .014, 1.25), 'b', "cream", shear=.12); box((.42, .02, .20), (.60, yb - .014, 2.53) if False else (0, yb - .014, 2.50), "gloss", bev=.01); text("12", .16, (0, yb - .026, 2.50), 'b', "led")
    S.lay([(-S.e, .345, 0)] if False else [(S.c - .05, .345, .02), (S.e, .345, .0), (S.e + .01, .47, 0), (S.c - .05, .47, .02)], t=.05, off=.02, m="plastic", r=.02, mirror=True, bev=.014)
    # ---- the front: tall curved windscreen, number and destination above it, lights in the corners
    ws0, ws1 = 1.075, 2.44; uw = S.a + .22; scr = [(-uw, ws0, .14), (uw, ws0, .14), (uw, ws1, .08), (-uw, ws1, .08)]
    hl = [(.66, .60, .05), (1.13, .64, .06), (1.17, .84, .06), (.72, .78, .05)]; fg = [(.74, .42, .03), (.96, .42, .03), (.96, .50, .03), (.74, .50, .03)]
    S.lay([(-uf, .36, 0), (uf, .36, 0), (uf, 1.045, 0), (-uf, 1.045, 0)], [hl, [(-u, z, r) for u, z, r in hl][::-1], fg, [(-u, z, r) for u, z, r in fg][::-1]], t=.03, r=0, bev=.007, zs=(.5, .7, .9)); lamps(S, hl, [(.79, .695, .058), (.94, .715, .062)], amber=[(1.055, .665), (1.115, .67), (1.13, .80), (1.07, .79)])
    S.lay(grown(fg, .02), t=.01, off=-.03, m="gloss", mirror=True); lathe([(0, 0), (0, .032), (.02, .036), (.026, .028), (.028, 0)], S.pt(.85, .46, -.028), "lens", part="lamps", axis='y', n=22, mirror=True)
    S.lay(rect(-1.2, .575, 1.2, .583, 0), t=.004, off=.0155, m="under", r=0, bev=.001); S.lay(rect(-.46, .87, .46, .985, .03), t=.012, off=.012, m="gloss"); [S.lay(rect(-.44, .885 + i * .032, .44, .893 + i * .032, 0), t=.006, off=.02, m="bright", r=0, bev=.001) for i in range(3)]; lathe([(0, .07), (.012, .068), (.018, .055), (.012, .048), (.010, 0)], S.pt(0, .73, .014), "bright", axis='y', n=32); plates(S.pt(0, .5, .03)[1], .49, yb - .03, .455 if False else .40)
    us = S.U(yf + .004, 1.7); S.lay([(-us, 1.05, 0), (us, 1.05, 0), (us, 2.803, 0), (-us, 2.803, 0)], [scr], t=.03, m="gloss", r=0, bev=.006); S.lay(grown(scr, -.004), t=.006, off=.004, m="glass", part="glass", r=.08, bev=.001); S.lay([(-us - .02, 2.80, 0), (us + .02, 2.80, 0), (us + .02, S.top, 0), (-us - .02, S.top, 0)], t=.026, off=.004, r=0, m="cream")
    curved(S, .017, s="12", size=.23, x=.66, z=2.62, m="led", wide=1.05); curved(S, .017, s="Town Centre", size=.185, x=-.12, z=2.62, m="led"); wipers(S, (.52, -.30), 1.09, .78, rise=.10); S.roof(m="cream", crown=.02)
    text("Bramble Buses", .15, (0, S.pt(0, 1.02, .02)[1], .0), 'f') if False else None
    for s in (-1, 1): # long mirror arms reaching forward
        q = S.pt(s * (S.a + .22), 2.62, 0); tube([q, (s * (W + .06), q[1] + .22, 2.68), (s * (W + .13), q[1] + .24, 2.58), (s * (W + .13), q[1] + .22, 2.40)], .020, "plastic", bend=.08); box((.20, .10, .42), (s * (W + .11), q[1] + .19, 2.20), "plastic", bev=.045, seg=5); box((.165, .006, .26), (s * (W + .11), q[1] + .138, 2.26), "bright", bev=.002); box((.165, .006, .10), (s * (W + .11), q[1] + .138, 2.06), "bright", bev=.002)
    # ---- the doors by the driver: two glazed leaves in black frames
    for a, b in ((yf - .012, 3.782), (3.774, 3.25)):
        o = rect(b, .42, a, G1 + .0, .04); h1 = rect(b + .065, .52, a - .065, 2.36, .05); S.panel(o, [h1], t=.030, off=.002, m="gloss", mirror=False); S.panel(grown(h1, -.003), t=.005, off=.0, m="glass", part="glass", mirror=False, r=.05, bev=.001); y = b + .05 if b < 3.5 else a - .05
        S.panel(rect(a - .004, .42, a + .008, G1, 0) if False else rect(b - .004, .44, b + .006, G1 - .02, 0), t=.036, off=.002, m="rubber", mirror=False, r=0); yy = (a + b) / 2; tube([(1.19, a - .10, 1.0), (1.10, a - .10, 1.02), (1.10, b + .10, 1.30), (1.18, b + .10, 1.32)], .014, "paint2", bend=.03)
    ext([(3.25, .36, .02), (yf, .36, .02), (yf, .415, 0), (3.25, .415, 0)], 1.02, W + .004, "steel", r=.01); text("PLEASE PAY DRIVER", .045, (W + .004, 3.98, 1.5), 'r', "plate") if False else None
    # ---- lettering and side number
    for s, f in ((1, 'r'), (-1, 'l')): text("Bramble Buses", .27, (s * (W + .015), .25, .835), f, "cream", shear=.12); text("your town, every ten minutes", .10, (s * (W + .015), -3.72, .85), f, "cream", wide=1.05) if False else None; S.lay(sd(rect(2.05, 2.20, 3.10, 2.40, .02), s), t=.01, off=-.022, m="gloss", r=0); text("12 Town Centre", .125, (s * (W - .034 + .0), 2.575, 2.30), f, "led", wide=.95)
    # ---- roof: air conditioning and hatches
    box((1.60, 1.90, .16), (0, -2.7, T + .07), "cream", bev=.07, seg=5); [box((1.2, .02, .02), (0, -3.3 + i * .10, T + .155), "plastic", bev=.004) for i in range(5)]; [lathe([(0, .30), (.02, .29), (.02, .05), (.03, .04), (.03, 0)], (x, -2.35, T + .145), "steel", axis='z', n=36) for x in (-.40, .40)]; [box((.72, .72, .05), (0, y, T + .03), "cream", bev=.025, seg=4) for y in (.4, 2.6)]
    # ---- wheels, arches, underneath
    for y in (FA, RA): arch(y, WZ, AR + .012, .60, W - .02, 0, 184); ext(arc(y, WZ, AR + .035, 6, 174, 28) + arc(y, WZ, AR - .004, 174, 6, 28), W - .012, W + .010, "rubber", r=0, bev=.006, mirror=True)
    box((1.9, 1.1, .04), (0, 3.9, .40), "under", bev=0); box((2.36, 3.7, .04), (0, .13, .39), "under", bev=0); box((2.3, 1.7, .04), (0, -3.80, .39), "under", bev=0); [box((1.16, 1.3, .04), (0, y, .52), "under", bev=0) for y in (FA, RA)]
    # ================ inside
    fl = .60; X = lambda y, z, d: S.pt(S.U(y, z), z, -d)
    with indoors():
        inlay(S, fl - .002, -4.64, "seat", .045, .02); box((.44, 7.0, .006), (.22, -.35, fl + .011), "steel", bev=.001); [box((.02, 7.0, .008), (.22 + k * .23, -.35, fl + .012), "paint2", bev=.001) for k in (-1, 1)]
        ext([(3.26, .40), (yf, .40), (yf, .50), (3.26, .50)], .72, 1.22, "steel", r=0) if False else box((.05, 1.0, .012), (1.06, 3.78, fl + .012), "paint2", bev=.002)
        ho2 = lambda s: [rect(b, G0 + .055, a, G1 - .035, .04) for a, b in zip([v - .025 for v in ed_], [v + .025 for v in ed_[1:]])] + ([rect(3.23, G0 + .055, yf - .07, G1 - .035, .04)] if s < 0 else [])
        for s in (1, -1):
            y9 = 3.23 if s > 0 else 4.36; av = lambda y, a0: [(y + .605 * cos(radians(a)), WZ + .605 * sin(radians(a)), 0) for a in range(a0, 170, 6)]; S.lay(sd([tuple(v) for v in steps([(-4.62, fl, 0), (-4.62, 2.70, 0), (y9, 2.70, 0)] + ([(y9, fl, 0)] if s < 0 else []) + av(FA, 11 if s < 0 else 18) + av(RA, 11), 0, .3)], s), [sd(steps(grown(h, .004), .04, .3), s) for h in ho2(s)], off=-.050, t=.012, m="lining", r=0)
            for h in ho2(s): S.lay(sd(steps(grown(h, .020), .05, .3), s), [sd(steps(grown(h, -.004), .04, .3), s)], off=-.034, t=.046, m="gloss", r=0, bev=.003)
            [S.lay(sd(steps(rect(a_, fl + .12, b_, fl + .22, .02), .02, .3), s), off=-.085, t=.06, m="steel", r=0, bev=.01) for a_, b_ in ((-4.6, RA - .72), (RA + .72, FA - .72))]
            a_ = [(s * 1.17, 2.50), (s * 1.14, 2.62), (s * 1.02, 2.76), (s * .92, 2.80)]; sheet([[(x, y, z) for x, z in a_][::s] for y in (3.2, -4.6)], m="cream", smooth=60); [sheet([[(s * 1.155, y, 2.545), (s * 1.045, y, 2.725)][::s] for y in (y0, y0 - .52)], m=m, t=.004) for y0, m in ((1.9, "caliper"), (1.3, "paint2"), (.4, "blue"), (-.6, "plate"), (-1.3, "card"), (-2.3, "caliper"))]
        box((2.1, 8.0, .02), (0, -.65, T - .085), "lining", bev=0); inlay(S, T - .10, 3.35, "lining", .06, .02); [box((.16, 6.6, .02), (x, -.8, T - .098), "lamp", bev=.004) for x in (-.72, .72)]
        wall([(-1.16, fl, 0), (1.16, fl, 0), (1.12, T - .09, 0), (-1.12, T - .09, 0)], B + .09, B + .10, "lining", holes=[grown(rw, .01)], r=0); wall(grown(rw, .02), B + .0, B + .11, "gloss", holes=[grown(rw, -.02)], r=.09)
        S.lay([(-us, 1.06, 0), (us, 1.06, 0), (us, 2.80, 0), (-us, 2.80, 0)], [grown(scr, .004)], off=-.034, t=.012, m="plastic", r=0); S.lay([(-us, fl + .02, 0), (us, fl + .02, 0), (us, 1.062, 0), (-us, 1.062, 0)], off=-.034, t=.012, m="plastic", r=0); S.lay(grown(scr, .016), [grown(scr, -.004)], off=-.020, t=.052, m="gloss", r=.10, bev=.002); box((2.0, .30, .02), (0, 4.36, 2.50), "plastic", bev=.004); ext([(4.20, 2.44, .02), (4.20, 2.80, .02), (4.24, 2.80, 0), (4.24, 2.44, 0)], -1.0, 1.0, "lining")
        for y, r_ in ((FA, .64), (RA, .64)): q_ = [(y - .70, fl, 0), (y - .68, 1.10, 0), (y - .64, 1.14, 0), (y + .64, 1.14, 0), (y + .68, 1.10, 0), (y + .70, fl, 0)]; ext(q_, .64, .67, "lining", mirror=True, r=0, bev=.004); ext(q_ + [(y + .605 * cos(radians(a)), WZ + .605 * sin(radians(a)), 0) for a in range(11, 170, 6)], .66, 1.19, "lining", mirror=True, r=0, bev=.004)
        # seats: a moulded shell, a patterned cushion and a yellow grab rail on the back
        for x, _, z_ in [q for q in [(-.95, 0, z) for z in (-1.7, -.85, 0, .85, 1.7)] + [(.95, 0, z) for z in (-1.7, -.85, 0, .85, 1.7)] + [(-.48, 0, z) for z in (-1.7, -.85, 0, .85, 1.7)]]:
            y = -z_ + .08; z = E - .86; box((.45, .46, .05), (x, y, z - .02), "plastic", bev=.02, seg=3); box((.43, .44, .06), (x, y, z + .035), "leather", bev=.028, seg=4); box((.44, .05, .66), (x, y - .275, z + .36), "plastic", rot=(10, 0, 0), bev=.022, seg=3); box((.41, .05, .60), (x, y - .235, z + .37), "leather", rot=(10, 0, 0), bev=.024, seg=4)
            tube([(x - .17, y - .33, z + .62), (x - .17, y - .355, z + .76), (x + .17, y - .355, z + .76), (x + .17, y - .33, z + .62)], .013, "paint2", bend=.05); rod((x, y - .05, z - .04), (x * 1.0, y - .10, fl), .022, "steel"); box((.30, .28, .02), (x, y - .08, fl + .012), "steel", bev=.004); [box((.05, .05, .004), (x + (i % 3 - 1) * .11, y - .12 + (i // 3) * .12, z + .067), "paint2" if i % 2 else "caliper", rot=(0, 0, 45), bev=.001) for i in range(9)]
        for i, y in enumerate((2.0, .47, -.38, -1.25, -2.1)): rod((-.205, y - .34, fl), (-.205, y - .34, T - .09), .017, "paint2"); box((.05, .06, .10), (-.205, y - .34, 1.62), "paint2", bev=.02, seg=3); box((.012, .035, .035), (-.235 if False else -.178, y - .34, 1.62), "caliper", bev=.008)
        for x in (-.205, .62): tube([(x, 3.0, 2.86), (x, 3.0, 2.50), (x, -2.6, 2.50), (x, -2.6, 2.86)], .015, "paint2", bend=.06)
        for i in range(12): y = 2.6 - i * .44; tube([(.62, y, 2.50), (.62, y, 2.42)], .010, "rubber"); tube([(.62, y - .045, 2.33), (.62, y, 2.42), (.62, y + .045, 2.33)], .009, "plastic", bend=.01, closed=True)
        # the driver's place: a half height wall with a clear screen, a ticket machine and a change tray
        seat(p, belt=-1, m="seat"); wall(rect(-1.17, fl, -.36, 1.45, .04), 2.96, 2.99, "plastic", bev=.008); wall(rect(-1.15, 1.45, -.38, 2.50, .05), 2.972, 2.978, "glass", "glass", bev=.001); rod((-.36, 2.975, fl), (-.36, 2.975, 2.80), .017, "paint2")
        ext([(3.02, fl), (3.02, 1.32, .08), (3.66, 1.32, .08), (3.66, fl)], -.36, -.33, "plastic", bev=.008); box((.20, .26, .34), (-.20, 3.95, 1.42), "gloss", bev=.03, seg=3); box((.15, .006, .11), (-.20, 3.816, 1.50), "led", bev=.002); box((.10, .02, .06), (-.20, 3.815, 1.34), "steel", bev=.004); box((.16, .20, .70), (-.20, 3.97, .92), "plastic", bev=.02)
        tube([(.34, 4.18, fl), (.34, 4.18, 1.45), (.34, 3.35, 1.45), (.34, 3.35, fl)], .017, "paint2", bend=.08); wall(rect(.72, fl, 1.18, 1.40, .05), 3.17, 3.20, "plastic", bev=.008); wall(rect(.74, 1.42, 1.15, 2.30, .05), 3.182, 3.188, "glass", "glass", bev=.001); rod((.70, 3.185, fl), (.70, 3.185, 2.80), .017, "paint2")
        doorcard(S, 4.10, 3.10, fl + .1, 1.20, off=.066) if False else None; box((.20, .10, .28), (.95, -4.45, 1.0), "caliper", bev=.03) if False else None
    n0 = len(parts["hull"]); dash((-.78, .62, -3.55), .72, S.pt(.8, 1.1)[1] - .10, E - .60, glove=False)
    for o in parts["hull"][n0:]: # only as wide as the driver's corner
        for v in o.data.vertices: v.co.x = min(-.30 + max(0, v.co.x + .30) * .02, v.co.x) if v.co.x > -.30 else max(-1.16, v.co.x)
    with indoors(): ext([(4.12, fl), (4.12, 1.03, .06), (S.pt(.9, 1.05)[1] - .06, 1.05, .02), (S.pt(.9, 1.05)[1] - .06, fl)], -.33, 1.16, "plastic", bev=.02) if False else ext([(4.46, fl), (4.46, 1.05, .05), (4.58, 1.05, .02), (4.58, fl)], -.30, 1.02, "plastic", bev=.02)
    sw = steer(p, S.pt(.8, 1)[1] - .30, R=.235)
    return dict(hubs=wheels(R, .28, 1.06, [FA, RA], .285, ["front", "rear"], face="plate"), sw=sw, L=9.6, eye=(-.78, 3.63, 1.89), H=2.95)

def fire():
    """A fire engine: crew cab, lockers behind roller shutters, a ladder on the roof and the pump at the back."""
    p = (-.62, .98, -2.95); W, F, B = 1.22, 3.92, 1.22; FA, RA, R = 2.55, -2.15, .48; AR = .575; WZ = .50
    low = [(1.36, .50, 0), (FA - AR, .50, 0)] + [(FA + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in range(172, 121, -8)] + [(2.248, 1.0, 0)]
    S, E, EY = cab(p, W, F, B, 2.72, 1.64, 2.50, 1.09, FA, AR, WZ, .44, doors=[(3.6, 2.262, None), (2.248, 1.36, low)], lean=.12)
    ed = lambda z, k=0.0: S.pt(S.b + .03 + k, z)[1]; ue = S.b + .025; ub = S.a + .02; U = S.U
    # ---- front: black grille with bright bars, white bumper, lights
    g = [(-.66, .90, .05), (.66, .90, .05), (.72, 1.36, .08), (-.72, 1.36, .08)]; S.lay([(-ue - .09, .83, .02), (ue + .09, .83, .02), (ue + .045, 1.555, .02), (-ue - .045, 1.555, .02)], [g], t=.026, r=.02, bev=.007); S.lay(grown(g, .03), t=.01, off=-.07, m="under"); S.lay(grown(g, .005), [grown(g, -.03)], t=.07, off=-.014, m="gloss", bev=.012, r=.07)
    for i in range(5): z = .955 + i * .088; S.lay(rect(-.65, z - .026, .65, z + .026, .015), t=.028, off=-.022, m="plastic", r=.015, bev=.009); S.lay(rect(-.65, z + .014, .65, z + .022, 0), t=.010, off=-.004, m="bright", r=0, bev=.002)
    lathe([(0, .072), (.014, .070), (.020, .056), (.014, .048), (.012, 0)], S.pt(0, 1.46, .008), "bright", axis='y', n=32); text("ERIF", .16, (.0, S.pt(0, 1.0)[1], 1.0), 'f') if False else None
    hl = [(.70, .575, .03), (S.b - .02, .615, .05), (S.b - .01, .755, .04), (.72, .73, .03)]; it = [(-.50, .47, .04), (.50, .47, .04), (.50, .60, .04), (-.50, .60, .04)]; bu = U(FA + AR + .012, .6)
    S.lay([(-bu, .39, 0), (-S.a, .345, .1), (S.a, .345, .1), (bu, .39, 0), (bu, .805, .02), (-bu, .805, .02)], [hl, [(-u, z, r) for u, z, r in hl][::-1], it], t=.035, off=.022, m="plate", r=.02, bev=.010, seg=2); lamps(S, hl, [(.80, .655, .054), (.95, .670, .056)], deep=.08, amber=[(1.07, .64), (1.17, .65), (1.17, .725), (1.07, .715)])
    S.lay(grown(it, .03), t=.01, off=-.05, m="under"); [S.lay(rect(-.48, .495 + i * .035, .48, .507 + i * .035, 0), t=.03, off=-.02, m="plastic", r=0) for i in range(3)]; plates(S.pt(0, .70, .055)[1], .70, -3.96, .60)
    st = [(FA + AR + .01, .825), (ed(1.0) - .07, .825), (ed(1.06) - .07, 1.083), (FA + .20, 1.083)] + [(FA + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in (70, 60, 50, 42, 35)]; S.panel(st, t=.026, r=0) if False else None
    S.panel([(FA - .285, 1.083, 0), (ed(.95, .092), 1.083, 0), (ed(.95, .092), .825, 0), (FA + AR * cos(radians(35)), .825, 0)] + [(FA + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in range(42, 119, 8)], t=.026, r=0)
    S.panel(arc(FA, WZ, AR + .035, 10, 170, 30) + arc(FA, WZ, AR - .006, 170, 10, 30), t=.034, off=.014, m="plastic", r=0, bev=.012); arch(FA, WZ, AR + .01, .50, W - .03, 0, 184); box((.14, .55, .035), (W - .06, 1.66, .43), "steel", mirror=True, bev=.006); box((.12, .28, .035), (W - .045, 3.30, .48), "steel", mirror=True, bev=.006)
    for y in (ed(1.9) - .10,): pass
    for a in (1.30, 2.255): tube([S.pt(U(a, 1.15), 1.15, .0), S.pt(U(a, 1.15), 1.15, .07), S.pt(U(a, 1.58), 1.58, .07), S.pt(U(a, 1.58), 1.58, 0)], .014, "paint2", mirror=True, bend=.03)
    mirrors(S, ed(2.2) - .02, 2.16, h=.48, w=.20, out=.14); S.lay(rect(-.80, 2.545, .80, 2.665, .02), t=.012, off=.012, m="plate"); text("FIRE", .115, (0, S.pt(0, 2.605, .024)[1], 2.605), 'f', "caliper", wide=2.0, t=.02)
    # ---- blue lights: the flashing halves of the roof bar, and one each side of the grille
    for n_, s in (("bar_r", -1), ("bar_b", 1)): box((.80, .28, .13), (s * .50, 3.25, 2.835), "blue", n_, bev=.05, seg=5); box((.15, .03, .07), (s * .42, S.pt(.42, 1.46, .02)[1], 1.46), "blue", n_, bev=.012, seg=3); box((.12, .03, .06), (s * (W + .0), 1.02, 2.62), "blue", n_, bev=.01); box((.20, .16, .11), (s * 1.02, -3.80, 2.73), "blue", n_, bev=.04, seg=4)
    box((1.92, .32, .06), (0, 3.25, 2.755), "plastic", bev=.02, seg=3); [box((.05, .05, .06), (s * .8, 3.25, 2.72), "steel") for s in (-1, 1)]; [lathe([(-.16, .09), (-.12, .085), (-.05, .035), (.10, .03), (.10, 0)], (s * .28, 3.52, 2.80), "bright", axis='y', n=24, rot=(0, 0, 180)) for s in (-1, 1)]
    # ================ inside
    seat(p, belt=-1, m2="seat"); seat((.62, .98, -2.95), belt=1, m2="seat"); [seat((x, .98, -1.75), belt=(-1 if x < 0 else 1), m2="seat") for x in (-.80, -.27, .27, .80)]; dash(p, W - .075, F - .10, E - .575); sw = steer(p, 3.62, R=.215)
    with indoors():
        for x in (-.80, -.27, .27, .80): lathe([(-.28, 0), (-.27, .07), (.22, .08), (.27, .05), (.30, .02), (.30, 0)], (x, 1.335, 1.75), "paint2", axis='z', n=20) # breathing sets behind the seats
        tube([(-W + .05, 2.26, 1.95), (W - .05, 2.26, 1.95)], .016, "steel"); tube([(-.95, 2.75, 2.60), (.95, 2.75, 2.60)], .012, "bright"); [lathe([(0, .13), (.05, .135), (.11, .11), (.14, .06), (.15, 0)], (x, 2.42, 2.06) if False else (x, 1.36, 2.42), "paint2" if x < 0 else "plate", axis='z', n=24) for x in (-.55, .55)]
    # ================ the body and its lockers
    Y0, Y1, Z0, Z1, HW = 1.14, -3.92, .52, 2.58, 1.24; ak = [(RA + AR * cos(radians(a)), WZ + AR * sin(radians(a)), 0) for a in range(0, 181, 8)]; lk = [(1.04, .02, .70), (-.08, -1.42, .70), (-1.52, -2.80, 1.22), (-2.90, -3.80, .70)]; ho = [rect(b, z, a, 2.32, .03) for a, b, z in lk]
    ext([(Y1, Z0, 0), (Y1, Z1, .05), (Y0, Z1, .03), (Y0, Z0, 0), (RA + AR, Z0, 0)] + ak[1:-1] + [(RA - AR, Z0, 0)], HW - .03, HW, "paint", holes=ho, r=0, bev=.006, mirror=True)
    for (a, b, z), h in zip(lk, ho):
        ext(grown(h, .012), HW - .05, HW + .008, "leather", holes=[grown(h, -.028)], mirror=True, bev=.006); n = int((2.32 - z - .06) / .062); [ext([(b + .02, z + .035 + i * .062, .01), (a - .02, z + .035 + i * .062, .01), (a - .02, z + .092 + i * .062, .018), (b + .02, z + .092 + i * .062, .018)], HW - .045, HW - .022, "leather", mirror=True, r=.01, bev=.007, smooth=50) for i in range(n)]
        ext([(b + .02, z + .03), (a - .02, z + .03), (a - .02, 2.30), (b + .02, 2.30)], HW - .06, HW - .05, "under", mirror=True, r=0); box((.022, a - b - .20, .028), (HW + .002, (a + b) / 2, z + .075), "bright", mirror=True, bev=.009, seg=3); [box((.03, .02, .03), (HW - .012, (a + b) / 2 + k * (a - b - .24) / 2, z + .075), "bright", mirror=True, bev=.003) for k in (-1, 1)]
    wall(rect(-HW + .01, Z0, HW - .01, Z1, .02), Y0 - .02, Y0, "paint"); ext(arc(RA, WZ, AR + .05, 4, 176, 28) + arc(RA, WZ, AR - .004, 176, 4, 28), HW - .02, HW + .022, "plastic", r=0, bev=.010, mirror=True); arch(RA, WZ, AR + .01, .60, HW - .02, 0, 184)
    # reflecting squares along the side, a white line, and lettering
    for s, f in ((1, 'r'), (-1, 'l')):
        FX = lambda u, v, w, s_=s: (s_ * (HW + .0015 + w), u, v)
        for a, b, z0_, z1_ in ((1.12, -1.44, .535, .665),): n = 8; w = (a - b) / n; [plate(rect(b + w * i, z0_, b + w * (i + 1), z1_, 0), t=.003, bev=.0005, f=FX, m="paint2" if i % 2 else "plate", r=0) for i in range(n)]
        plate(rect(-3.90, 2.345, 1.12, 2.385, 0), t=.003, bev=.0005, f=FX, m="paint2", r=0); text("FIRE  AND  RESCUE", .155, (s * (HW + .002), -1.40, 2.475), f, "plate", wide=1.55)
        n = 6; [S.lay([(s * U(a, z), z, 0) for a, z in (rect(ed(1.2) - .06 - w - .36 * i, 1.13 + .13 * k, ed(1.2) - .06 - .36 * i, 1.26 + .13 * k, 0) if s < 0 else rect(ed(1.2) - .06 - w - .36 * i, 1.13 + .13 * k, ed(1.2) - .06 - .36 * i, 1.26 + .13 * k, 0)) for a, z in [(a, z)]] if False else [(s * U(q_[0], q_[1]), q_[1], 0) for q_ in (rect(ed(1.2) - .42 - .36 * i, 1.13 + .13 * k, ed(1.2) - .06 - .36 * i, 1.26 + .13 * k, 0))], t=.003, off=.0145, m="paint2", r=0, bev=.0005) for i in range(n) for k in range(2) if (i + k) % 2 == 0]
    # ---- the back: pump panel in an open bay, gauges, valves, hose couplings
    bay = rect(-.70, .78, .70, 2.02, .03); wall(rect(-HW, Z0, HW, Z1, .04), Y1 - .012, Y1 + .02, "paint", holes=[bay]); wall(grown(bay, .012), Y1 - .022, Y1 + .22, "leather", holes=[grown(bay, -.022)], bev=.006); wall(rect(-.72, .76, .72, 2.04, 0), Y1 + .20, Y1 + .22, "leather", r=0); lathe([(-.68, .07), (.68, .07), (.68, 0)], (0, Y1 + .06, 1.95), "leather", n=20); box((1.36, .02, .05), (0, Y1 + .02, 1.86), "bright", bev=.006)
    yp = Y1 + .195
    for i, x in enumerate((-.50, -.24, .02, .28, .52)): r_ = .095 if i in (1, 2) else .07; c = (x, yp, 1.66); lathe([(0, r_), (.022, r_), (.026, r_ - .008), (.014, r_ - .012)], c, "bright", axis='y', n=32, rot=(0, 0, 180)); lathe([(.012, r_ - .01), (.013, 0)], c, "plate", axis='y', n=28, rot=(0, 0, 180)); box((.006, .004, r_ * .8), (x + .012, yp - .017, 1.66 + r_ * .25), "caliper", rot=(0, 25 - 20 * i, 0), bev=0)
    for i, x in enumerate((-.48, -.16, .16, .48)):
        c = Vector((x, yp, 1.04)); lathe([(0, .10), (.03, .10), (.035, .07), (.13, .066), (.135, .082), (.16, .082), (.165, .06), (.165, 0)], c, "bright", axis='y', n=28, rot=(0, 0, 180)); [box((.03, .03, .05), c + Vector((.088 * cos(a), -.148, .088 * sin(a))), "bright", rot=(0, -math.degrees(a), 0), bev=.006) for a in (.6, 2.6, 4.7)]
        c = Vector((x, yp, 1.32)); rod(c, c + Vector((0, -.09, 0)), .014, "steel"); ring(.058, .010, "caliper" if i % 2 else "paint2", "hull", tuple(c + Vector((0, -.09, 0))), n=28); [rod(c + Vector((0, -.09, 0)), c + Vector((.056 * cos(a), -.09, .056 * sin(a))), .006, "steel", n=6) for a in (0, 2.1, 4.2)]
    for i in range(7): box((.035, .012, .02), (-.36 + i * .12, yp - .006, 1.50), "amber" if i % 3 == 0 else "gloss", bev=.004); box((.06, .003, .012), (-.36 + i * .12, yp - .002, 1.47), "plate", bev=0)
    for s in (-1, 1): # chevrons, lights, grab rails
        q0, q1 = (.76, HW - .02); st_ = [(q0, z0, q1, z0 + .28) for z0 in [.60 + .155 * i for i in range(11)]]
        for i, (a, z, b, z2) in enumerate(st_):
            if i % 2: continue
            wall([(s * a, min(z2, 2.5), 0), (s * b, min(z, 2.5), 0), (s * b, min(z + .155, 2.5), 0), (s * a, min(z2 + .155, 2.5), 0)][::s], Y1 - .0155, Y1 - .0125, "paint2", r=0, bev=.0005) if z2 + .155 < 2.52 else None
        box((.12, .05, .50), (s * 1.10, Y1 - .030, .86), "gloss", bev=.015, seg=3); [lathe([(0, .048), (.014, .046), (.022, .03), (.024, 0)], (s * 1.10, Y1 - .052, z), m, axis='y', n=26, rot=(0, 0, 180)) for z, m in ((1.03, "amber"), (.91, "red"), (.79, "red"), (.68, "plate"))]; tube([(s * .82, Y1 - .01, 1.2), (s * .82, Y1 - .075, 1.2), (s * .82, Y1 - .075, 2.1), (s * .82, Y1 - .01, 2.1)], .014, "paint2", bend=.04)
    wall(rect(-.72, 2.10, .72, 2.30, .02), Y1 - .016, Y1 - .012, "plate"); text("KEEP BACK 50 METRES", .105, (0, Y1 - .018, 2.20), 'b', "caliper", wide=1.02); ext([(Y1 - .16, .46, .02), (Y1 - .16, .58, .02), (Y1 + .02, .60, .01), (Y1 + .02, .44, .01)], -1.20, 1.20, "steel", bev=.012); [box((.30, .13, .008), (x, Y1 - .07, .592), "steel", bev=.002) for x in (-.9, -.45, 0, .45, .9)]; [box((.22, .006, .05), (s * 1.0, Y1 - .163, .52), "red", bev=.003) for s in (-1, 1)]
    # ---- roof: deck, rails, ladder on its gantry, hose reel, chests, searchlight
    zr = Z1; box((HW * 2 - .06, Y0 - Y1 - .04, .02), (0, (Y0 + Y1) / 2, zr - .012), "steel", bev=0); [box((HW * 2 - .5, .03, .006), (0, Y0 - .2 - i * .30, zr + .002), "leather", bev=.001) for i in range(16)]; tube([(HW - .05, Y0 - .08, zr), (HW - .05, Y0 - .10, zr + .16), (HW - .05, Y1 + .12, zr + .16), (HW - .05, Y1 + .10, zr)], .016, "bright", mirror=True, bend=.06); [rod((HW - .05, y, zr), (HW - .05, y, zr + .16), .011, "bright", mirror=True) for y in (.2, -.8, -1.8, -2.8)]
    for y in (.75, -1.3, -3.35): box((.07, .07, .24), (.10, y, zr + .12), "steel", bev=.008); box((.07, .07, .24), (.78, y, zr + .12), "steel", bev=.008); box((.80, .07, .05), (.44, y, zr + .24), "steel", bev=.008); lathe([(-.36, .025), (.36, .025), (.36, 0), (-.36, 0)][:2], (.44, y, zr + .285), "rubber", n=16)
    for w_, z, a, b in ((.29, zr + .345, 1.05, -4.10), (.235, zr + .435, 1.30, -3.75)):
        for s in (-1, 1): ext([(b, z - .04, .015), (a, z - .04, .015), (a, z + .04, .015), (b, z + .04, .015)], .44 + s * w_ - .016, .44 + s * w_ + .016, "leather", bev=.006)
        n = int((a - b) / .29); [rod((.44 - w_, a - .15 - i * .29, z), (.44 + w_, a - .15 - i * .29, z), .014, "leather", n=10) for i in range(n)]
        [box((.045, .10, .05), (.44 + s * w_, e_, z), "caliper", bev=.01) for s in (-1, 1) for e_ in (a - .02, b + .02)]
    box((.62, 1.9, .30), (-.64, -.20, zr + .15), "leather", bev=.02); box((.64, 1.92, .03), (-.64, -.20, zr + .31), "leather", bev=.008); [box((.05, .012, .06), (-.64 + .0, -.20 + k, zr + .26) if False else (-.315, -.20 + k, zr + .27), "bright", bev=.004) for k in (-.6, .6)]; c = (-.64, -2.1, zr + .24); lathe([(-.26, 0), (-.26, .24), (-.24, .24), (-.235, .10), (.235, .10), (.24, .24), (.26, .24), (.26, 0)], c, "leather", n=36); [lathe([(-.23 + i * .051, .19), (-.205 + i * .051, .215), (-.18 + i * .051, .19)], c, "caliper", n=36) for i in range(9)]; [box((.03, .30, .10), (c[0] + s * .29, c[1], zr + .06), "steel", bev=.008) for s in (-1, 1)]
    lathe([(-.30, 0), (-.30, .10), (.9, .10), (.9, 0)], (-.95, -3.2, zr + .13), "leather", axis='y', n=20) if False else box((.5, .9, .22), (-.66, -3.1, zr + .11), "paint", bev=.02); rod((-1.02, .92, zr), (-1.02, .92, zr + .30), .02, "steel"); lathe([(-.05, 0), (-.05, .06), (.03, .10), (.05, .10), (.05, 0)], (-1.02, .94, zr + .36), "steel", axis='y', n=24); lathe([(.05, .09), (.055, 0)], (-1.02, .94, zr + .36), "lens", part="lamps", axis='y', n=24)
    # ---- underneath
    underside(3.6, -3.85, .74); box((2.3, .5, .02), (0, .3, .56), "under", bev=0); box((2.4, 1.9, .02), (0, -.4, .54), "under", bev=0); box((2.4, .9, .02), (0, -3.35, .54), "under", bev=0); box((1.9, 1.2, .02), (0, 2.6, .60), "under", bev=0); flap(RA - .64, .95); [lathe([(-.45, 0), (-.44, .16), (.44, .16), (.45, 0)], (s * .80, .35, .42), "steel", axis='y', n=24) for s in (-1, 1)]
    return dict(hubs=wheels(R, .30, 1.04, [FA, RA], .285, ["front", "rear"], face="plate"), sw=sw, L=8.0, eye=(-.62, 3.03, 2.25), H=3.1)

if __name__ == "__main__":
    import time; t0 = time.time()
    if M in ("Parcel van", "Ice cream van", "Ambulance"): d = van(); {"Parcel van": parcel, "Ice cream van": icecream, "Ambulance": ambulance}[M](d); L_, E_ = 5.6, (-.5, 1.08, 1.83)
    else: d = {"Hauler lorry": lorry, "Supply truck": army, "City bus": bus, "Fire engine": fire}[M](); L_, E_ = d["L"], d["eye"]
    print("BUILT %.0fs" % (time.time() - t0), sum(len(o.data.polygons) for v in parts.values() for o in v))
    if len(arg) > 2:
        n = M.replace(" ", "_"); P = arg[2]; k = L_ / 5.6
        view(P, n + "_f", (3.9 * k, 5.6 * k, 1.9), (0, .1, 1.2), 40); view(P, n + "_b", (-4.0 * k, -5.4 * k, 2.2), (0, -.1, 1.2), 40); view(P, n + "_s", (7.6 * k, 0, 1.6), (0, 0, 1.25), 40); view(P, n + "_n", (1.6, 4.9 * k, 1.7), (.1, 2.0 * k, 1.05), 40)
        for q, look in (("i0", (E_[0], 9, 1.0)), ("i1", (-9, 1.5, 1.0)), ("i2", (9, 2.5, 1.0)), ("i3", (1.5, -4, 1.3))): view(P, n + "_" + q, E_, look, 18)
    if arg[1] != "-": done(arg[1], d["hubs"], d["sw"])
