"""Models the weapons the asset pack does not have, and bakes worn metal, plastic and grime onto them.
blender -b --factory-startup -P arsenal.py -- <name> <out folder> <guns folder with smg_9mm.glb and sniper_bolt.glb> <picture folder> [texture size]
Shapes are given as in the game: z is negative towards the muzzle, y is up."""
import bpy, sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import forge as F
from forge import Vector, Matrix, pi, sin, cos, radians
name, out, packs, pics = sys.argv[sys.argv.index("--") + 1:][:4]; SIZE = int((sys.argv[sys.argv.index("--") + 5:] or [2048])[0])
F.reset(); random.seed(7); cur = "body"
# colour, roughness, metal, grain (how coarse the surface is), wear (how much bare metal shows on edges)
MAT = {"metal": ((.040, .042, .046), .42, .9, .25, 1.0), "dark": ((.018, .019, .021), .38, .9, .2, .9), "grey": ((.085, .088, .092), .40, .9, .25, .9), "steel": ((.46, .47, .48), .26, 1.0, .1, .3), "satin": ((.36, .37, .38), .34, 1.0, .15, .5),
    "poly": ((.022, .023, .025), .62, 0.0, .8, .25), "grip": ((.014, .015, .016), .78, 0.0, 1.6, .1), "tan": ((.205, .162, .105), .46, .55, .35, .8), "tan2": ((.150, .120, .078), .62, 0.0, .9, .5), "olive": ((.060, .066, .038), .6, 0.0, .7, .4),
    "hole": ((.004, .004, .004), .9, 0.0, 0, 0), "brass": ((.62, .38, .13), .28, 1.0, .1, .2), "copper": ((.55, .22, .10), .32, 1.0, .1, .2), "gold": ((.62, .42, .14), .3, 1.0, .1, .4), "leather": ((.050, .022, .011), .7, 0.0, 1.2, .5), "white": ((.55, .55, .52), .6, 0.0, 0, 0), "blade": ((.60, .61, .62), .16, 1.0, .05, .0), "red": ((.45, .02, .015), .5, 0.0, 0, 0)}
for k in MAT: F.mat(k)
F.mat("smoke", (.10, .075, .045), .12, 0.0); F.mats["smoke"].node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = .42; F.mats["smoke"].blend_method = "BLEND"

def pr(m, zy, w, x=0.0, bev=.0014, r=.0025, holes=(), mirror=False):
    pts = lambda q: [(q[i], q[i + 1]) for i in range(0, len(q), 2)]
    F.plate(pts(zy), [pts(h) for h in holes], t=w, bev=bev, r=r, seg=2, f=lambda u, v, t: (x + t, -u, v), m=m, part=cur)
    if mirror: F.plate(pts(zy), [pts(h) for h in holes], t=w, bev=bev, r=r, seg=2, f=lambda u, v, t: (-x + t, -u, v), m=m, part=cur)
def bx(m, c, s, bev=.0008, rot=(0, 0, 0), mirror=False): F.box((s[0], s[2], s[1]), (c[0], -c[2], c[1]), m, cur, rot, bev, 2, mirror)
def la(m, zr, y, x=0.0, n=40): F.lathe([(-zr[i], zr[i + 1]) for i in range(0, len(zr), 2)], (x, 0, y), m, cur, 'y', n)
def rod(m, z0, z1, r, y, x=0.0, n=24): la(m, [z0, 0, z0, r * .8, z0 + r * .2, r, z1 - r * .2, r, z1, r * .8, z1, 0], y, x, n)
def pin(m, c, r, l, n=20): F.lathe([(-l / 2, 0), (-l / 2, r * .85), (-l / 2 + r * .15, r), (l / 2 - r * .15, r), (l / 2, r * .85), (l / 2, 0)], (c[0], -c[2], c[1]), m, cur, 'x', n)
def post(m, c, r, l, n=20): F.lathe([(-l / 2, 0), (-l / 2, r * .85), (-l / 2 + r * .15, r), (l / 2 - r * .15, r), (l / 2, r * .85), (l / 2, 0)], (c[0], -c[2], c[1]), m, cur, 'z', n)
def screw(x, y, z, r=.0032, m="satin"):
    """A slotted or hex screw on both sides."""
    for s in (-1, 1): pin(m, (s * x, y, z), r, .0016); bx("hole", (s * (x + .0007), y, z), (.0006, r * .35, r * 1.5), .0001, (random.uniform(0, 180), 0, 0))
def pipe(m, pts, r, x=0.0, mirror=False, bend=.008): F.tube([(x, -pts[i], pts[i + 1]) for i in range(0, len(pts), 2)], r, m, cur, mirror, 5, bend)
def rail(z0, z1, at, face=0, m="metal"):
    """Slotted accessory rail. face turns it round the barrel in degrees: 0 on top, 90 left, -90 right, 180 below."""
    a = radians(face); u = Vector((-sin(a), 0, cos(a))); s = Vector((cos(a), 0, sin(a))); o = Vector((at[0], 0, at[1]))
    def P(p, w, t0, t1, bev): F.plate([(-w / 2, p), (w / 2, p), (w / 2, p + .0015), (w / 2 - .0022, p + .0036), (-w / 2 + .0022, p + .0036), (-w / 2, p + .0015)], t=t1 - t0, bev=bev, r=.0004, seg=1, f=lambda i, j, t: o + s * i + u * j + Vector((0, (t0 + t1) / 2 + t, 0)), m=m, part=cur)
    c = o + u * .0008; F.box((.0156, z1 - z0, .0034), (c.x, -(z0 + z1) / 2, c.z), m, cur, (0, -face, 0), .0003, 1)
    n = int((z1 - z0) / .010)
    for i in range(n): t = -(z0 + .0045 + i * .010); P(.0016, .0212, t - .0026, t + .0026, .0004)
def trigger(z, y, m="satin", w=.0065): pr(m, [z - .005, y + .008, z + .004, y + .008, z + .003, y - .004, z - .003, y - .015, z - .008, y - .021, z - .0105, y - .019, z - .006, y - .010], w, 0, .0015, .002)
def text(t, z, y, x, h, m="white", side=1, thick=.00015):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = t; cu.size = h; cu.extrude = thick; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.resolution_u = 2
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    me.transform(Matrix.Translation((side * x, -z, y)) @ Matrix.Rotation(side * pi / 2, 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X")); me.materials.clear(); F.put(me, m, cur)
def ribs(m, z0, z1, n, c, s, bev=.0006, mirror=False):
    for i in range(n): bx(m, (c[0], c[1], z0 + (z1 - z0) * i / max(n - 1, 1)), s, bev, mirror=mirror)
def round_(z, y, x, k=1.0, side=False):
    """One cartridge: case, shoulder and bullet."""
    p = [0, 0, 0, .0047, .001, .0047, .0016, .0041, .0022, .0047, .034, .0045, .037, .0032, .043, .0032]; b = [.043, .0029, .050, .0024, .057, 0]
    for m, q in (("brass", p), ("copper", b)):
        if side: F.lathe([(q[i] * k - .028 * k, q[i + 1] * k) for i in range(0, len(q), 2)], (x, -z, y), m, cur, 'x', 14)
        else: F.lathe([(q[i] * k, q[i + 1] * k) for i in range(0, len(q), 2)], (x, -z, y), m, cur, 'y', 14)
def grip(z, y, m="grip", w=.030):
    pr(m, [z, y, z + .042, y, z + .045, y - .018, z + .052, y - .046, z + .064, y - .086, z + .060, y - .095, z + .029, y - .099, z + .021, y - .072, z + .016, y - .058, z + .018, y - .050, z + .008, y - .030], w, 0, .008, .006)
    pr("poly", [z + .014, y - .012, z + .038, y - .012, z + .046, y - .048, z + .055, y - .082, z + .033, y - .086, z + .026, y - .062], w + .0012, 0, .001, .005)
    for i in range(11): bx(m, (0, y - .018 - i * .006, z + .029 + i * .0021), (w + .0022, .0022, .018), .0005)
    pr("poly", [z + .026, y - .096, z + .064, y - .091, z + .065, y - .097, z + .027, y - .102], w - .002, 0, .0015, .002)

def m249():
    global cur
    pr("metal", [-.17, -.02, .135, -.02, .14, -.012, .14, .036, -.17, .036], .040, 0, .0022, .004)
    pr("grey", [-.12, .034, .1, .034, .1, .05, .086, .061, -.1, .061, -.12, .051], .044, 0, .004, .005); rail(-.095, .08, (0, .0605))
    for z in (-.085, -.045, .05): pr("metal", [z, .052, z + .022, .052, z + .018, .058, z + .004, .058], .0452, 0, .0006, .001)
    for z in (-.155, -.12, -.075, -.03, .015, .06, .11): screw(.0202, -.013, z, .0028)
    for s in (-1, 1): pr("metal", [-.165, .006, .125, .006, .125, .015, -.165, .015], .0022, s * .0205, .0007, .002)
    pin("steel", (0, .046, .108), .0042, .049); pin("satin", (0, -.006, .125), .004, .046); text("WARDEN 5.56", .045, .0, .0203, .0085); text("SAFE   FIRE", .088, -.013, .0203, .0042, side=-1); text("CAL 5.56 BELT FED", .045, .0245, .0203, .0045)
    bx("dark", (.0212, .022, -.02), (.003, .010, .13), .0008); pin("satin", (.032, .022, .025), .005, .024); pin("grip", (.044, .022, .025), .0068, .012)
    pr("dark", [-.075, .028, -.01, .028, -.01, .046, -.075, .046], .010, -.024, .002, .003); pr("hole", [-.07, .031, -.015, .031, -.015, .043, -.07, .043], .0105, -.0242, .0003, .002)
    cur = "mag" # the belt, folding down into its box
    for i in range(9):
        a = min(i / 5.0, 1.0); x = -.022 - .034 * sin(a * pi / 2) - .002 * max(0, i - 5); y = .038 - .036 * (1 - cos(a * pi / 2)) - .0115 * max(0, i - 5)
        round_(-.012, y, x, .92); pr("dark", [-.040, y - .0052, -.026, y - .0052, -.026, y + .0052, -.040, y + .0052], .0108, x, .0012, .003)
    pr("olive", [-.13, -.03, 0, -.03, .004, -.036, .004, -.142, -.004, -.15, -.126, -.15, -.134, -.142, -.134, -.036], .088, -.018, .006, .008)
    pr("olive", [-.136, -.028, .006, -.028, .006, -.040, -.136, -.040], .092, -.018, .003, .004)
    for i in range(5): pr("olive", [-.119 + i * .025, -.050, -.107 + i * .025, -.050, -.107 + i * .025, -.138, -.119 + i * .025, -.138], .0915, -.018, .0016, .004)
    for s in (-1, 1): bx("dark", (-.018 + s * .047, -.044, -.065), (.003, .020, .018), .001)
    text("200 CARTRIDGES", -.065, -.100, .0643, .0085, "white", -1); text("5.56 MM  LINKED", -.065, -.112, .0643, .0065, "white", -1); cur = "body"
    pr("poly", [-.302, -.022, -.17, -.026, -.168, .018, -.296, .016], .048, 0, .010, .010); ribs("grip", -.288, -.185, 9, (0, -.004), (.0496, .024, .005), .0012)
    la("dark", [-.44, 0, -.44, .0095, -.437, .0108, -.17, .0108, -.17, 0], .003); la("metal", [-.452, 0, -.452, .0075, -.44, .0085, -.44, 0], .003)
    la("dark", [-.55, 0, -.55, .0092, -.435, .0098, -.43, .0125, -.17, .0135, -.17, 0], .034)
    pr("metal", [-.405, .034, -.195, .034, -.195, .053, -.40, .051], .036, 0, .007, .006); ribs("hole", -.385, -.215, 9, (0, .0522), (.020, .002, .011), .0004)
    for i in range(7): pr("hole", [-.392 + i * .026, .039, -.376 + i * .026, .039, -.376 + i * .026, .046, -.392 + i * .026, .046], .0366, 0, .0002, .003)
    pr("dark", [-.458, -.008, -.43, -.008, -.43, .046, -.45, .050, -.458, .044], .023, 0, .003, .004); pin("satin", (0, .018, -.444), .0035, .025)
    pr("dark", [-.452, .044, -.434, .044, -.439, .088, -.447, .088], .008, 0, .001, .002); post("dark", (0, .092, -.443), .0013, .016)
    for s in (-1, 1): pr("dark", [-.451, .078, -.435, .078, -.438, .103, -.448, .103], .0026, s * .008, .0008, .003)
    bx("dark", (0, .079, -.443), (.0185, .004, .014))
    la("dark", [-.606, .0052, -.605, .0112, -.600, .0122, -.558, .0122, -.553, .0098, -.55, .0092], .034); la("hole", [-.6055, .0052, -.57, .0052, -.57, 0], .034, 0, 18)
    for i in range(6): a = pi * 2 * i / 6; F.box((.0032, .032, .0016), (sin(a) * .0119, .584, .034 + cos(a) * .0119), "hole", cur, (0, math.degrees(a), 0), .0002)
    for s in (-1, 1): # folded bipod
        rod("metal", -.43, -.205, .0052, -.02, s * .021); rod("dark", -.30, -.17, .0068, -.02, s * .021); pr("grip", [-.178, -.029, -.160, -.031, -.158, -.012, -.176, -.012], .014, s * .021, .003, .004)
        for z in (-.36, -.34, -.32): bx("hole", (s * .021, -.0145, z), (.004, .001, .006), .0002)
    pr("dark", [-.442, -.032, -.416, -.032, -.416, -.004, -.442, -.004], .056, 0, .004, .004); screw(.0282, -.018, -.429, .0045)
    pipe("dark", [-.196, .048, -.206, .074, -.192, .087, -.10, .087], .0036, .012); la("grip", [-.190, 0, -.190, .008, -.185, .0105, -.115, .0105, -.110, .008, -.110, 0], .087, .012)
    for i in range(9): la("grip", [-.181 + i * .008, .0102, -.180 + i * .008, .0113, -.177 + i * .008, .0113, -.176 + i * .008, .0102], .087, .012, 28)
    trigger(.018, -.022); pipe("metal", [-.022, -.016, -.022, -.048, .036, -.050, .052, -.030], .0035); pr("poly", [-.028, -.014, .10, -.014, .098, -.026, .044, -.030, -.022, -.026], .030, 0, .004, .004); grip(.049, -.018)
    la("metal", [.13, 0, .13, .0165, .17, .0165, .17, 0], .010)
    pr("poly", [.15, .034, .20, .036, .336, .036, .345, .030, .347, -.082, .336, -.090, .318, -.086, .262, -.026, .17, -.012, .15, -.008], .038, 0, .009, .008, [[.232, .012, .318, .012, .320, -.046, .306, -.050, .262, -.006, .232, .000]])
    pr("grip", [.342, .034, .356, .030, .358, -.084, .344, -.091], .040, 0, .004, .004); ribs("grip", 0, 0, 0, (0, 0), (0, 0, 0))
    for i in range(9): bx("grip", (0, .024 - i * .0125, .3575), (.034, .005, .003), .0008)
    pipe("satin", [.30, -.074, .302, -.094, .318, -.094, .320, -.084], .0016, .0); dot(.037, .018)

def scar():
    global cur
    pr("tan", [-.30, .004, .128, .004, .134, .012, .134, .05, .126, .058, -.296, .058, -.302, .052, -.302, .012], .036, 0, .0045, .005); rail(-.298, .122, (0, .0572), 0, "dark"); rail(-.296, -.15, (0, .0045), 180, "dark")
    for s in (-1, 1):
        rail(-.296, -.2, (s * .0175, .032), -90 * s, "dark")
        for i in range(4): pr("hole", [-.190 + i * .021, .027, -.176 + i * .021, .027, -.176 + i * .021, .037, -.190 + i * .021, .037], .0010, s * .0178, .0002, .005)
        pr("tan2", [-.10, .008, .125, .008, .125, .013, -.10, .013], .0016, s * .0182, .0005, .001)
    for z in (-.245, -.11, .045, .115): screw(.0181, .018 if z > 0 else .012, z, .003)
    pr("hole", [-.070, .026, .008, .026, .008, .045, -.070, .045], .0008, .0179, .0002, .003); pr("steel", [-.066, .028, .004, .028, .004, .043, -.066, .043], .0014, .0179, .0004, .003); ribs("satin", -.05, -.01, 5, (.0186, .0355), (.0008, .010, .003), .0002)
    pr("dark", [.012, .024, .028, .028, .028, .046, .012, .046], .007, .020, .002, .002); bx("hole", (-.0181, .043, -.09), (.0010, .007, .105), .0002)
    cur = "slide"; pin("dark", (-.027, .043, -.128), .0052, .022); la("dark", [0, 0], .0, 0) if False else None; pin("grip", (-.038, .043, -.128), .0066, .007); cur = "body"
    pr("tan2", [-.112, .007, .122, .007, .122, -.008, .10, -.018, .05, -.024, -.02, -.022, -.024, -.050, -.108, -.056, -.112, -.010], .0315, 0, .003, .005)
    for z in (-.094, -.078, -.062, -.046): pr("tan2", [z, -.014, z + .008, -.014, z + .008, -.045, z, -.046], .0330, 0, .0009, .002)
    pr("tan2", [-.114, -.044, -.022, -.040, -.022, -.052, -.114, -.058], .0345, 0, .002, .002); screw(.0160, -.003, .09, .0034); screw(.0160, -.002, -.104, .0034)
    pin("dark", (0, -.004, .056), .0058, .036); pr("dark", [.05, -.001, .058, 0, .036, .010, .032, .006], .004, -.0182, .001, .001, mirror=True); pin("dark", (.0165, -.009, -.012), .0046, .004); pr("dark", [-.010, .003, .012, .003, .012, -.012, .004, -.016, -.004, -.006], .003, -.0168, .0008, .002)
    text("TALON 7.62", -.066, -.030, .0168, .0082, "hole"); text("TALON 7.62", -.066, -.030, .0168, .0082, "hole", -1); text("SAFE", .068, .001, .0160, .0036); text("AUTO", .040, -.010, .0160, .0036); text("SN TR-0417", .02, .0165, .0181, .0045, "hole"); text("7.62 x 51", .03, .051, .0181, .0042, "hole")
    trigger(.012, -.018); pipe("tan2", [-.026, -.044, -.018, -.053, .032, -.053, .050, -.030], .0036); grip(.040, -.016)
    cur = "mag"; pr("grey", [-.1, -.03, -.032, -.03, -.04, -.158, -.109, -.146], .0245, 0, .003, .003)
    for q in (0, .021, .042): pr("grey", [-.094 + q, -.06, -.084 + q, -.06, -.091 + q, -.140, -.101 + q, -.139], .0264, 0, .0010, .003)
    pr("dark", [-.113, -.143, -.037, -.1565, -.038, -.166, -.114, -.152], .028, 0, .002, .002); round_(-.034, -.0285, 0, 1.15); text("20", -.070, -.050, .0123, .006, "white"); cur = "body"
    pr("tan", [.13, .05, .2, .052, .3, .05, .352, .046, .356, -.08, .34, -.088, .3, -.084, .255, -.035, .2, -.01, .13, .002], .036, 0, .007, .008, [[.272, -.012, .325, -.006, .327, -.055, .310, -.058]])
    pr("tan2", [.165, .048, .295, .048, .288, .064, .172, .064], .031, 0, .005, .005); pr("tan2", [.150, .040, .25, .042, .245, .010, .20, .004, .150, .010], .0372, 0, .0015, .006); screw(.0186, .025, .165, .005); bx("dark", (0, .000, .150), (.030, .012, .016), .002)
    for i in range(5): bx("tan2", (0, .038 - i * .006, .222), (.0386, .003, .030), .0008)
    pr("grip", [.35, .046, .364, .042, .366, -.082, .354, -.089], .038, 0, .004, .004)
    # what you see from behind it: the seam where the stock joins, a ribbed cheek rest, its catch, and the bolts that hold it
    bx("hole", (0, .0578, .1325), (.0345, .0016, .0016), .0002); bx("dark", (0, .0535, .1405), (.0372, .010, .008), .0016)
    for i in range(11): bx("grip", (0, .0643, .186 + i * .0098), (.024, .0016, .0050), .0007)
    for s in (-1, 1):
        bx("hole", (s * .0181, .031, .1325), (.0008, .050, .0014), .0002); pr("dark", [.146, .046, .160, .046, .160, .052, .146, .052], .003, s * .0184, .0008, .002); bx("hole", (s * .0181, .0505, -.09), (.0007, .0012, .40), .0002)
        bx("dark", (s * .0100, .0585, .1285), (.006, .003, .006), .0008)
    pin("satin", (0, .0565, .160), .0030, .0385); pr("satin", [.128, .0585, .1335, .0585, .1335, .0640, .128, .0640], .012, 0, .0010, .0015)
    for i in range(9): bx("grip", (0, .034 - i * .0135, .3655), (.032, .005, .003), .0008)
    la("dark", [-.505, 0, -.505, .0088, -.36, .0092, -.355, .0105, -.29, .0108, -.29, 0], .03); pr("metal", [-.354, .016, -.318, .016, -.314, .03, -.318, .054, -.348, .054, -.356, .04], .022, 0, .004, .005); pin("satin", (0, .046, -.336), .0045, .026); pr("dark", [-.346, .052, -.326, .052, -.33, .062, -.344, .062], .012)
    la("dark", [-.548, .0050, -.548, .0105, -.544, .0118, -.508, .0118, -.502, .0088, -.502, 0], .03); la("hole", [-.5475, .0050, -.52, .0050, -.52, 0], .03, 0, 18)
    for i in range(6): a = pi * 2 * i / 6; F.box((.003, .026, .0016), (sin(a) * .0114, .527, .03 + cos(a) * .0114), "hole", cur, (0, math.degrees(a), 0), .0002)
    pr("grip", [-.278, .001, -.172, .001, -.178, -.012, -.2, -.040, -.216, -.046, -.262, -.014], .027, 0, .007, .008); ribs("poly", -.187, -.206, 4, (0, -.022), (.0284, .003, .008))
    pr("dark", [-.285, .062, -.262, .062, -.266, .070, -.281, .070], .018, 0, .002, .002); dot(.0335, .0)

def p90():
    global cur
    pr("poly", [-.168, .012, -.178, .028, -.17, .046, -.15, .054, .25, .054, .264, .042, .266, -.082, .25, -.096, .2, -.092, .135, -.05, .11, -.012, 0, -.004, -.11, -.002], .046, 0, .010, .012)
    pr("grip", [.014, .004, .062, .004, .062, -.036, .076, -.084, .066, -.096, .036, -.092, .026, -.044], .033, 0, .009, .008); pr("poly", [.05, -.078, .07, -.097, .21, -.096, .21, -.078, .14, -.076], .032, 0, .008, .006)
    pr("grip", [-.112, .004, -.068, .004, -.066, -.028, -.054, -.066, -.066, -.079, -.094, -.062, -.108, -.03], .033, 0, .009, .008); pr("poly", [-.07, -.06, -.064, -.077, .036, -.09, .04, -.074], .029, 0, .006, .005)
    for i in range(6): bx("grip", (0, -.014 - i * .0085, -.092 + i * .0062), (.0345, .003, .022), .0008); bx("grip", (0, -.018 - i * .0095, .045 + i * .003), (.0345, .003, .020), .0008)
    trigger(-.010, -.004, "satin", .008); pin("dark", (0, -.010, .012), .0085, .030)
    for s in (-1, 1):
        pr("grip", [-.12, .013, .21, .013, .23, .001, .232, -.05, .22, -.05, .215, -.006, .2, .004, -.12, .004], .0026, s * .0228, .0008, .004)
        for i in range(7): pr("grip", [.240, .034 - i * .018, .260, .034 - i * .018, .260, .026 - i * .018, .240, .026 - i * .018], .003, s * .0222, .0008, .002)
        pr("dark", [-.064, .03, -.024, .03, -.030, .088, -.056, .088], .006, s * .0235, .0018, .004, [[-.052, .046, -.036, .046, -.038, .066, -.050, .066]]); rail(-.056, .012, (s * .0268, .074), -90 * s, "dark")
        pr("dark", [.10, .020, .20, .020, .20, .036, .10, .036], .0014, s * .0228, .0004, .003)
    screw(.0232, .034, .05, .0042); screw(.0232, .022, -.135, .0042); screw(.0232, -.07, .225, .0042); text("HORNET", .15, .028, .0238, .010); text("HORNET", .15, .028, .0238, .010, "white", -1); text("5.7 x 28   SN H9-2210", -.02, .0205, .0232, .0042)
    cur = "slide"; pin("dark", (0, .032, -.098), .0060, .062); pin("grip", (0, .032, -.098), .0074, .058); pin("poly", (0, .032, -.098), .0085, .044); cur = "body"
    la("dark", [-.205, 0, -.205, .0082, -.15, .0098, -.15, 0], .03); la("dark", [-.245, .0046, -.245, .0102, -.24, .0118, -.208, .0118, -.203, .0082, -.203, 0], .03); la("hole", [-.2445, .0046, -.22, .0046, -.22, 0], .03, 0, 18); la("metal", [-.182, .0092, -.180, .0135, -.170, .0135, -.168, .0095], .03)
    for i in range(6): a = pi * 2 * i / 6; F.box((.003, .020, .0016), (sin(a) * .0114, .226, .03 + cos(a) * .0114), "hole", cur, (0, math.degrees(a), 0), .0002)
    cur = "mag"; pr("smoke", [-.152, .05, .214, .05, .222, .058, .222, .074, .214, .080, -.152, .074], .036, 0, .004, .003)
    for i in range(47): round_(-.140 + i * .0075, .0640, .002, .58, True)
    pr("dark", [.212, .049, .232, .049, .234, .07, .226, .081, .212, .081], .038, 0, .003, .003); pr("dark", [-.162, .049, -.148, .049, -.148, .076, -.162, .073], .0375, 0, .002, .002); ribs("grip", .216, .228, 3, (0, .081), (.030, .002, .002), .0004); cur = "body"
    pr("dark", [-.070, .084, .012, .084, .012, .090, -.070, .090], .054, 0, .002, .002); rail(-.066, .008, (0, .0895), 0, "dark"); dot(.0655, -.002)
    pr("poly", [.247, .044, .262, .038, .270, -.078, .256, -.094], .042, 0, .005, .005)
    for i in range(8): bx("grip", (0, .026 - i * .0145, .2665 + .0003 * i), (.038, .006, .004), .001)

def m82():
    global cur
    pr("metal", [-.22, -.012, .22, -.012, .226, 0, .226, .044, .214, .053, -.22, .053], .044, 0, .0045, .005); pr("metal", [-.385, .002, -.2, -.002, -.2, .052, -.38, .05], .038, 0, .007, .006); rail(-.20, .16, (0, .0525), 0, "dark")
    for s in (-1, 1):
        for i in range(5): z = -.366 + i * .032; pr("hole", [z, .018, z + .005, .012, z + .017, .012, z + .022, .018, z + .022, .032, z + .017, .038, z + .005, .038, z, .032], .001, s * .0188, .0002, .003)
        pr("grey", [-.2, .003, .2, .003, .2, .010, -.2, .010], .0024, s * .022, .0008, .002); pr("metal", [-.12, .046, .20, .046, .20, .050, -.12, .050], .0014, s * .0222, .0004, .001)
    for z in (-.19, -.135, .0, .06, .13, .205): screw(.0222, -.005, z, .0036)
    text("THUNDERBOLT .50", .125, .0265, .0222, .0125); text("THUNDERBOLT .50", .125, .0265, .0222, .0125, "white", -1); text("CAL .50   SN TB-0050", .125, .0155, .0222, .0052)
    la("dark", [-.73, 0, -.73, .0135, -.4, .0165, -.37, .0176, -.37, 0], .026); la("metal", [-.392, .0168, -.390, .021, -.374, .021, -.372, .0175], .026)
    for i in range(8): a = pi * 2 * i / 8; F.box((.0036, .25, .0024), (sin(a) * .0150, .545, .026 + cos(a) * .0150), "hole", cur, (0, math.degrees(a), 0), .0006)
    def brake(p, t, y0, m="dark", bev=.003): F.plate(p, t=t, bev=bev, r=.003, seg=2, f=lambda u, v, w: (v, -u, y0 + w), m=m, part=cur) # drawn from above
    brake([(-.815, -.015), (-.815, .015), (-.72, .015), (-.72, -.015)], .031, .026)
    for o in (0, .044): brake([(-.817 + o, -.013), (-.817 + o, .013), (-.785 + o, .037), (-.772 + o, .037), (-.784 + o, .013), (-.784 + o, -.013), (-.772 + o, -.037), (-.785 + o, -.037)], .034, .026, "dark", .002); brake([(-.780 + o, .010), (-.776 + o, .032), (-.770 + o, .032), (-.768 + o, .010)], .024, .026, "hole", .0005); brake([(-.780 + o, -.010), (-.776 + o, -.032), (-.770 + o, -.032), (-.768 + o, -.010)], .024, .026, "hole", .0005)
    la("hole", [-.8175, .0070, -.76, .0070, -.76, 0], .026, 0, 20); la("satin", [-.8176, .0070, -.8180, .0100, -.812, .0105], .026)
    cur = "mag"; pr("grey", [-.105, -.008, -.01, -.008, -.013, -.1, -.104, -.09], .036, 0, .004, .004)
    for q in (0, .026, .052): pr("grey", [-.094 + q, -.024, -.079 + q, -.024, -.080 + q, -.086, -.094 + q, -.084], .0384, 0, .0014, .003)
    pr("dark", [-.108, -.087, -.009, -.0975, -.010, -.108, -.108, -.098], .0400, 0, .002, .002); round_(-.006, -.0075, 0, 1.75); text(".50", -.058, -.016, .0181, .008); cur = "body"
    trigger(.034, -.010); pipe("metal", [.0, -.010, .006, -.046, .056, -.048, .072, -.026], .0038); grip(.054, -.008, "grip", .033)
    pr("metal", [.218, .046, .302, .046, .302, -.05, .27, -.05, .25, -.014, .218, -.008], .036, 0, .006, .006, [[.262, .030, .290, .030, .290, -.030, .278, -.030, .262, .004]]); pr("grip", [.298, .052, .32, .047, .322, -.066, .3, -.074], .044, 0, .007, .006)
    for i in range(8): bx("grip", (0, .038 - i * .0135, .3215), (.038, .006, .003), .001)
    pr("grip", [.236, -.006, .275, -.042, .272, -.082, .25, -.086, .238, -.04], .027, 0, .008, .008); pr("poly", [.17, .05, .222, .05, .218, .072, .176, .072], .034, 0, .007, .006)
    bx("dark", (0, -.004, -.358), (.056, .022, .028), .004); screw(.0285, -.004, -.358, .006)
    for s in (-1, 1): rod("metal", -.352, -.13, .0062, -.012, s * .023); rod("dark", -.24, -.125, .0082, -.012, s * .023); la("grip", [-.128, 0, -.128, .008, -.122, .0105, -.110, .0100, -.106, 0], -.012, s * .023)
    pr("hole", [-.085, .020, .026, .020, .026, .043, -.085, .043], .001, .0219, .0002, .003); pr("steel", [-.080, .022, .022, .022, .022, .041, -.080, .041], .002, .0219, .0005, .003); ribs("satin", -.06, -.02, 5, (.0232, .031), (.0008, .012, .003), .0002)
    cur = "slide"; pin("satin", (.034, .032, .01), .0060, .026); la("steel", [0, 0, .001, .001], 0) if False else None; pin("grip", (.050, .032, .01), .0092, .014); cur = "body"
    pack("sniper_bolt", .0285, -.02, lambda l, h, c: "x" if l.z > .0268 and -.16 < c.x < .27 and h.z > .036 else None)

def deagle():
    global cur
    pr("satin", [-.166, .006, -.16, .004, -.03, .004, -.03, .042, -.15, .042, -.166, .03], .029, 0, .006, .004); bx("satin", (0, .0425, -.092), (.015, .004, .118), .001); ribs("hole", -.142, -.042, 11, (0, .0445), (.0152, .0012, .0045), .0002)
    la("hole", [-.1664, .0066, -.14, .0066, -.14, 0], .024, 0, 24); la("steel", [-.1655, .0066, -.1672, .0072, -.1672, .0096, -.1655, .0104], .024)
    for s in (-1, 1): pr("satin", [-.158, .012, -.036, .012, -.036, .016, -.158, .016], .0010, s * .0146, .0003, .001)
    text("EMBER .50", -.098, .0245, .0146, .0105, "hole"); text("EMBER .50", -.098, .0245, .0146, .0105, "hole", -1)
    cur = "slide"; pr("satin", [-.034, .004, .07, .004, .077, .012, .077, .034, .062, .043, -.034, .043], .0325, 0, .0055, .005)
    for s in (-1, 1):
        pr("satin", [-.15, .0045, -.03, .0045, -.03, .0115, -.146, .0115], .003, s * .0148, .0009, .002)
        for i in range(8): pr("dark", [.034 + i * .0046, .011, .0362 + i * .0046, .011, .0378 + i * .0046, .037, .0356 + i * .0046, .037], .0008, s * .0162, .0002, .0005)
        pr("dark", [.006, .027, .026, .023, .026, .015, .010, .016], .005, s * .0178, .0014, .002); screw(.0162, .010, .0, .0022)
    pr("hole", [-.032, .023, .004, .023, .004, .040, -.032, .040], .0010, .0160, .0002, .002); pr("steel", [-.030, .025, .002, .025, .002, .038, -.030, .038], .0014, .0160, .0003, .002)
    pr("dark", [.046, .041, .066, .041, .062, .0535, .050, .0535], .022, 0, .001, .001); bx("hole", (0, .0515, .056), (.0036, .0050, .018), .0001); [pin("white", (x, .0495, .0655), .0010, .0010) for x in ()]
    for s in (-1, 1): F.lathe([(0, 0), (.0004, .0011), (.0004, 0)], (s * .0055, -.0645, .0490), "white", cur, 'y', 12)
    cur = "body"; pr("dark", [-.160, .043, -.142, .043, -.146, .0535, -.156, .0535], .0036, 0, .0005, .001); F.lathe([(0, 0), (.0004, .0011), (.0004, 0)], (0, .1435, .0500), "white", cur, 'y', 12)
    pr("satin", [-.152, .0065, .068, .0065, .08, .001, .074, -.014, .062, -.027, 0, -.025, -.03, -.012, -.152, -.007], .0285, 0, .004, .004); rail(-.145, -.07, (0, -.0065), 180, "satin")
    pr("satin", [-.036, -.008, -.044, -.034, -.035, -.047, .004, -.049, .019, -.036, .014, -.018], .013, 0, .003, .008, [[-.028, -.012, -.036, -.033, -.031, -.0405, .002, -.0425, .011, -.034, .006, -.018]]); trigger(-.004, -.016, "gold", .0075)
    pr("satin", [.012, -.018, .064, -.02, .07, -.04, .086, -.1, .087, -.112, .038, -.114, .028, -.082, .016, -.046], .026, 0, .004, .006)
    for s in (-1, 1):
        pr("grip", [.018, -.026, .062, -.026, .0665, -.044, .082, -.1, .081, -.108, .041, -.109, .031, -.08, .02, -.048], .008, s * .0145, .0035, .006)
        for i in range(9):
            for j in range(4): F.box((.0010, .0042, .0042), (s * .0186, -(.0285 + j * .0072 + i * .0024), -.040 - i * .0072), "grip", cur, (45, 0, 0), .0003, 1)
        pin("satin", (s * .0186, -.098, .0705), .0032, .002); pin("gold", (s * .0186, -.034, .030), .0058, .0016); pin("satin", (s * .0186, -.034, .030), .0044, .0022)
    pr("dark", [.066, .012, .074, .01, .088, .026, .087, .034, .079, .034, .07, .022], .009, 0, .002, .002); ribs("hole", .080, .086, 3, (0, .0342), (.0085, .001, .0012), .0002)
    pin("dark", (-.0148, -.026, .012), .0042, .006); pin("steel", (0, -.002, -.05), .0036, .0300); pr("dark", [-.012, .003, .018, .003, .016, -.004, -.008, -.003], .003, -.0150, .0008, .001); text("SN EM-0500", -.09, .0005, .0144, .0040, "hole")
    cur = "mag"; pr("dark", [.026, -.03, .054, -.03, .079, -.112, .044, -.113], .019, 0, .002, .002); pr("grip", [.036, -.111, .0885, -.109, .09, -.118, .038, -.121], .0295, 0, .003, .003); round_(.056, -.0300, 0, .5); cur = "body"

def sword():
    n = 40; V = []; Fc = []; prof = lambda z: .021 - .0045 * (z - .09) / .53 if z < .62 else (.0165 - .003 * (z - .62) / .12 if z < .74 else .0135 * max(0, 1 - ((z - .74) / .08) ** 1.6))
    zs = [.07 + .67 * i / n for i in range(n)] + [.74 + .08 * i / 14 for i in range(15)] # broad blade with a hollow down the middle and ground edges
    for z in zs:
        w = prof(z); t = .0034 * min(1, w / .008 + .1); f = max(0, min(1, (.56 - z) / .08)); h = t * (1 - .55 * f)
        V += [(-w, z, 0), (-w * .72, z, t), (-w * .30, z, t), (-w * .18, z, h), (w * .18, z, h), (w * .30, z, t), (w * .72, z, t), (w, z, 0), (w * .72, z, -t), (w * .30, z, -t), (w * .18, z, -h), (-w * .18, z, -h), (-w * .30, z, -t), (-w * .72, z, -t)]
    k = 14
    for i in range(len(zs) - 1):
        for j in range(k): a = i * k + j; b = i * k + (j + 1) % k; Fc.append((a, b, b + k, a + k))
    me = bpy.data.meshes.new("b"); me.from_pydata(V, [], Fc); me.update(); bm = F.bmesh.new(); bm.from_mesh(me); F.bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); F.bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); F.put(me, "blade", cur, smooth=12)
    F.lathe([(-.108, 0), (-.107, .006), (-.103, .0095), (-.097, .0110), (-.091, .0095), (-.087, .0068), (-.080, .0062), (-.050, .0066), (-.028, .0080), (-.020, .0105), (0, .0118), (.020, .0105), (.028, .0080), (.050, .0066), (.080, .0062), (.087, .0068), (.091, .0095), (.097, .0110), (.103, .0095), (.107, .006), (.108, 0)], (0, .080, 0), "gold", cur, 'x', 32)
    F.box((.050, .022, .016), (0, .082, 0), "gold", cur, (0, 0, 0), .004, 3); F.box((.030, .006, .010), (0, .095, 0), "gold", cur, (0, 0, 0), .002, 2)
    for s in (-1, 1): F.lathe([(0, .0072), (.0018, .0066), (.0030, .0040), (.0034, 0)], (0, .082, s * .0078), "red", cur, 'z', 24, rot=(0, 0 if s > 0 else 180, 0)); F.lathe([(0, .0090), (.0014, .0090), (.0018, .0072), (0, .0070)], (0, .082, s * .0078), "gold", cur, 'z', 24, rot=(0, 0 if s > 0 else 180, 0))
    p = [(.070, .0112), (.066, .0125), (.060, .0118)]
    for i in range(30): y = .060 - i * .0044; r = .0118 + .0022 * sin(pi * min(1, i / 29.0)); p += [(y, r - .0008), (y - .0014, r + .0006), (y - .0030, r + .0006)]
    F.lathe(p + [(-.074, .0112), (-.074, 0)], (0, 0, 0), "leather", cur, 'y', 32)
    for y in (.062, .020, -.022, -.068): F.lathe([(y - .0022, .0120), (y - .0012, .0146), (y + .0012, .0146), (y + .0022, .0120)], (0, 0, 0), "gold", cur, 'y', 32)
    F.lathe([(-.072, .0100), (-.078, .0130), (-.084, .0185), (-.094, .0215), (-.104, .0185), (-.110, .0110), (-.112, .0060), (-.116, .0055), (-.118, 0)], (0, 0, 0), "gold", cur, 'y', 36)

extra = []
def pack(file, up, back, rule):
    """Borrows a sight from one of the pack's guns."""
    sys.argv = ["x", "--", packs, out, "none"]; import importlib.util as u
    src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "guns.py"), encoding="utf8").read().split("RULE = {")[0]; g = {"__name__": "g"}; exec(src, g)
    o = g["split"](g["load"](f"{packs}/{file}.glb"), rule)["x"]; o.data.transform(Matrix.Translation((0, -back, up)) @ Matrix.Rotation(pi / 2, 4, "Z")); extra.append(o)
def dot(up, back): pack("smg_9mm", up, back, lambda l, h, c: "x" if l.z > .0285 and -.02 < c.x < .07 else None)

{"m249": m249, "scar_h": scar, "p90": p90, "m82": m82, "deagle": deagle, "sword": sword}[name]()

# ------------------------------------------------------------ joining, unwrapping and baking
def tree(m, col, rough, metal, grain, wear):
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = lambda t, **k: _set(nt.nodes.new(t), k); L = nt.links.new
    geo = N("ShaderNodeNewGeometry"); tc = N("ShaderNodeTexCoord")
    def noise(s, d=6, r=.6, st=None):
        n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = s; n.inputs["Detail"].default_value = d; n.inputs["Roughness"].default_value = r
        if st: q = N("ShaderNodeMapping"); q.inputs["Scale"].default_value = st; q.inputs["Rotation"].default_value = (.5, .3, .7); L(tc.outputs["Object"], q.inputs[0]); L(q.outputs[0], n.inputs["Vector"])
        else: L(tc.outputs["Object"], n.inputs["Vector"])
        return n.outputs["Fac"]
    def ramp(f, a, b, lo=0.0, hi=1.0): n = N("ShaderNodeMapRange"); L(f, n.inputs[0]); [setattr(n.inputs[i + 1], "default_value", v) for i, v in enumerate((a, b, lo, hi))]; return n.outputs[0]
    def op(k, a, b): n = N("ShaderNodeMath", operation=k); [L(v, n.inputs[i]) if not isinstance(v, (int, float)) else setattr(n.inputs[i], "default_value", v) for i, v in enumerate((a, b))]; return n.outputs[0]
    def mix(f, a, b):
        n = N("ShaderNodeMix", data_type="RGBA"); L(f, n.inputs[0])
        for i, v in ((6, a), (7, b)): setattr(n.inputs[i], "default_value", (*v, 1)) if isinstance(v, tuple) else L(v, n.inputs[i])
        return n.outputs[2]
    bev = N("ShaderNodeBevel", samples=6); bev.inputs["Radius"].default_value = .0011
    d = N("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L(bev.outputs[0], d.inputs[0]); L(geo.outputs["Normal"], d.inputs[1])
    edge = ramp(d.outputs["Value"], .995, .90); big = noise(38); fine = noise(420, 3); scr = noise(160, 2, .5, (14, .5, 5))
    e = op("MULTIPLY", op("MULTIPLY", edge, ramp(noise(120), .40, .62)), wear); s = op("MULTIPLY", op("MULTIPLY", ramp(scr, .70, .74), ramp(big, .50, .62)), min(1.0, wear * .55)); worn = op("MAXIMUM", e, s)
    ao = N("ShaderNodeAmbientOcclusion", samples=8); ao.inputs["Distance"].default_value = .018; occ = ao.outputs["AO"]
    grime = op("MULTIPLY", ramp(occ, .75, .30), ramp(big, .35, .6, .35, 1.0))
    bare = tuple(min(.62, .30 + c * .6) for c in (.30, .29, .28)) if metal > .5 else tuple(min(.8, c * 1.9 + .035) for c in col)
    base = mix(ramp(big, .3, .7), tuple(c * .80 for c in col), tuple(c * 1.22 for c in col)); base = mix(worn, base, bare); base = mix(op("MULTIPLY", grime, .55 if wear > 0 else 0), base, (.030, .024, .017))
    ro = op("ADD", rough, ramp(big, .3, .7, -.09, .10)); ro = op("ADD", ro, op("MULTIPLY", worn, -.10)); ro = op("ADD", ro, op("MULTIPLY", grime, .25)); ro = op("ADD", ro, ramp(fine, .3, .7, -.04, .04))
    me = op("MULTIPLY", metal if metal > 0 else 0.0, op("SUBTRACT", 1.0, op("MULTIPLY", grime, .5))); orm = N("ShaderNodeCombineColor"); L(op("MAXIMUM", ramp(occ, 0, 1, .25, 1), 0), orm.inputs[0]); L(ro, orm.inputs[1]); L(me, orm.inputs[2])
    bmp = N("ShaderNodeBump"); bmp.inputs["Strength"].default_value = min(1.0, .15 + grain * .35); bmp.inputs["Distance"].default_value = .00025; L(noise(900 if grain > .5 else 1500, 3), bmp.inputs["Height"]); L(bev.outputs[0], bmp.inputs["Normal"])
    bs = N("ShaderNodeBsdfDiffuse"); L(bmp.outputs[0], bs.inputs["Normal"]); em = N("ShaderNodeEmission"); o = N("ShaderNodeOutputMaterial"); im = N("ShaderNodeTexImage"); nt.nodes.active = im; return nt, base, orm.outputs[0], bs, em, o, im
def _set(n, k):
    for a, v in k.items(): setattr(n, a, v)
    return n
objs = {}
for part, obs in F.parts.items():
    for tag, l in (("", [o for o in obs if o.data.materials[0].name != "smoke"]), ("~", [o for o in obs if o.data.materials[0].name == "smoke"])):
        if not l: continue
        with bpy.context.temp_override(active_object=l[0], object=l[0], selected_objects=l, selected_editable_objects=l): bpy.ops.object.join()
        l[0].name = part + tag; objs[part + tag] = l[0]
solid = [o for k, o in objs.items() if "~" not in k]
for o in bpy.data.objects: o.select_set(o in solid)
bpy.context.view_layer.objects.active = solid[0]
for o in solid:
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name="UVMap")
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=radians(62), island_margin=.0012, area_weight=.2); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(margin=.0016, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")
tris = {k: sum(len(p.vertices) - 2 for p in o.data.polygons) for k, o in objs.items()}; print("TRIS", name, tris)
T = {k: tree(F.mats[k], *v) for k, v in MAT.items()}; sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 6; sc.cycles.use_denoising = False; sc.render.threads_mode = "FIXED"; sc.render.threads = 5
img = {k: bpy.data.images.new(f"{name}_{k}", SIZE, SIZE, is_data=k != "color") for k in ("color", "orm", "normal")}
for k in img:
    for nt, base, orm, bs, em, o, im in T.values():
        im.image = img[k]; nt.nodes.active = im
        if k == "normal": nt.links.new(bs.outputs[0], o.inputs[0])
        else: nt.links.new(base if k == "color" else orm, em.inputs[0]); nt.links.new(em.outputs[0], o.inputs[0])
    for i, ob in enumerate(solid):
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob; bpy.ops.object.bake(type="NORMAL" if k == "normal" else "EMIT", margin=6, use_clear=i == 0)
    print("BAKED", name, k, flush=True)
m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; t = {}
for k in img: t[k] = nt.nodes.new("ShaderNodeTexImage"); t[k].image = img[k]
nt.links.new(t["color"].outputs[0], b.inputs["Base Color"]); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t["orm"].outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"]); nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t["normal"].outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
for o in solid: o.data.materials.clear(); o.data.materials.append(m); [setattr(p, "material_index", 0) for p in o.data.polygons]
def join(l):
    bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.join(); return l[0]
res = {}
for p in F.parts: res[p] = join([o for o in [objs.get(p), objs.get(p + "~")] + (extra if p == "body" else []) if o]); res[p].name = p; res[p].data.name = p
def save(path, l):
    bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in l]
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_image_format="JPEG", export_jpeg_quality=88, export_animations=False, export_tangents=True, export_yup=True)
save(f"{out}/{name}.glb", list(res.values()))
F.picture(f"{pics}/{name}.jpg", (.62, .30, .22) if name not in ("deagle",) else (.27, .13, .10), (0, .12 if name != "sword" else .3, 0) if name != "deagle" else (0, .04, -.02), 42, (1200, 675), 24) if False else None
low = []
for o in res.values(): c = o.copy(); c.data = o.data.copy(); sc.collection.objects.link(c); low.append(c)
w = join(low); w.name = "whole"; n = len(w.data.polygons); d = w.modifiers.new("d", "DECIMATE"); d.ratio = min(1.0, 14000 / max(1, sum(len(p.vertices) - 2 for p in w.data.polygons))); bpy.context.view_layer.objects.active = w; bpy.ops.object.modifier_apply(modifier="d")
for i in img.values(): i.scale(1024, 1024)
save(f"{out}/{name}_low.glb", [w]); print("DONE", name)
