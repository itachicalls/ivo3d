"""Blender 5: --background --factory-startup --python-exit-code 1 --python tools/keeper.py
Optional -- --proof makes a studio turntable still under tools, never in the game.
Desktop Python (Pillow, numpy) paints the atlas. All rest coordinates here are
metres, +Y facing the audience. glTF's Y-up transform makes this Godot -Z.
"""
from math import cos, sin, pi, tau, exp
from pathlib import Path
from random import Random
import json
import struct
import subprocess
import sys
import tempfile

import bpy
from mathutils import Vector as V, Matrix


HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
from keeper_hands import glove

DEST = HERE.parent / "game/keeper"
DEST.mkdir(exist_ok=True)
rand = Random(122)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
with tempfile.TemporaryDirectory(prefix="keeper_", dir=HERE) as temp:
    sheet = Path(temp) / "keeper_sheet.png"
    subprocess.run(["python", str(HERE / "keeper_paint.py"), str(sheet)], check=True)
    (DEST / "keeper_keeper_sheet.png").write_bytes(sheet.read_bytes())
    atlas = bpy.data.images.load(str(sheet))
    atlas.pack()


def material(name, color=None, rough=.77, metal=0, emission=0, alpha=1.):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    tree = mat.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if color:
        bsdf.inputs["Base Color"].default_value = (*color, 1)
        bsdf.inputs["Emission Color"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = emission
    else:
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = atlas
        tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if alpha < 1.:
        mat.surface_render_method = 'BLENDED'
        mat.use_backface_culling = True
        bsdf.inputs["Alpha"].default_value = alpha
    return mat


INK = material("Dyeworks", rough=.78)
GILT = material("OldGold", rough=.29, metal=.76)
GLAZE = material("Porcelain", rough=.245)
LEATHER = material("Kidskin", rough=.51)
CHAR = material("Fracture", (.044, .016, .011), rough=.63)
FISSURE = material("Fissure", (1., .29, .038), emission=3.6)
FLAME = material("Flame", (1., .34, .04), emission=5.)
GLASS = material("Bubble", (.08, .57, .51), .16, .08, .38, .37)
LUSTER = material("Glint", (.58, 1., .87), .23, .12, .65)

PATCH = {"wing": (0, 0, 1024, 1536), "cape": (0, 1536, 1024, 512),
         "dress": (1024, 0, 512, 1024), "hood": (1536, 0, 512, 1024),
         "face": (1024, 1024, 512, 512)}
for i in range(12):
    PATCH[i] = ((1536+i*128, 1024, 128, 512) if i < 4
                else (1024+(i%4)*256, 1536+(i//4-1)*256, 256, 256))


def uv(tile, u, v):
    x, y, w, h = PATCH[tile]
    return ((x+7+u*(w-14))/2048, 1-(y+7+v*(h-14))/2048)


def mix(a, b, t):
    return a+(b-a)*t


def ease(t):
    t = min(max(t, 0.), 1.)
    return t*t*(3-2*t)


def sample(rows, t):
    p = t*(len(rows)-1)
    i = min(int(p), len(rows)-2)
    return [mix(a, b, p-i) for a, b in zip(rows[i], rows[i+1])]


def spline(rows, t):
    p = min(1., max(t, 0.))*(len(rows)-1)
    i = min(int(p), len(rows)-2)
    u = p-i
    return [b+.5*u*(c-a+u*(2*a-5*b+4*c-d+u*(3*(b-c)+d-a)))
            for a, b, c, d in zip(rows[max(i-1, 0)], rows[i], rows[i+1], rows[min(i+2, len(rows)-1)])]


class Part:
    """One mesh per moving joint. Join details by material as we build."""
    def __init__(self, name, pivot, parent=None):
        self.pivot = V(pivot)
        self.verts, self.faces, self.tex, self.slots, self.ids = [], [], [], [], []
        self.mesh = bpy.data.meshes.new(name)
        self.obj = bpy.data.objects.new(name, self.mesh)
        scene.collection.objects.link(self.obj)
        self.obj.location = self.pivot
        if parent:
            self.obj.parent = parent.obj
            self.obj.location -= parent.pivot

    def grid(self, n, m, pos, tile, mat=INK, flip=False, wrap=False, loop=False):
        if mat not in self.slots:
            self.slots.append(mat)
        slot = self.slots.index(mat)
        base = len(self.verts)
        cols, rows = n+1-int(wrap), m+1-int(loop)
        for j in range(rows):
            for i in range(cols):
                self.verts.append(V(pos(i/n, j/m))-self.pivot)
        for j in range(m):
            for i in range(n):
                corners = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]
                if flip:
                    corners.reverse()
                self.faces.append(tuple(base+y%rows*cols+x%cols for x, y in corners))
                self.tex.extend(uv(tile, x/n, y/m) for x, y in corners)
                self.ids.append(slot)

    def shape(self, center, profile, tile, n=16, mat=INK, pleat=0, smooth=1):
        # Rows are (height, lateral radius, depth[, fore/aft offset]), bottom up.
        def ring(u, v):
            z, rx, ry, *offset = (spline if smooth > 1 else sample)(profile, v)
            a = u*tau
            w = 1+pleat*sin(7*a+v*1.8)
            return V(center)+V((rx*w*sin(a), -ry*w*cos(a)+(offset[0] if offset else 0), z))
        self.grid(n, (len(profile)-1)*smooth, ring, tile, mat, wrap=True)

    def oval(self, c, r, tile, n=12, m=8, mat=INK):
        def point(u, v):
            a, b = u*tau, (v-.5)*(pi-.012)
            return V(c)+V((r[0]*sin(a)*cos(b), -r[1]*cos(a)*cos(b), r[2]*sin(b)))
        self.grid(n, m, point, tile, mat, wrap=True)

    def cord(self, points, width, tile=3, mat=INK, n=8, closed=False):
        points = [V(p) for p in points]
        k = len(points)
        frames = []
        for j, p in enumerate(points):
            tangent = (points[(j+1)%k if closed else min(k-1, j+1)] -
                       points[j-1 if closed else max(j-1, 0)]).normalized()
            if j == 0:
                side = tangent.orthogonal().normalized()
            side = (side-side.dot(tangent)*tangent).normalized()
            frames.append((side.copy(), tangent.cross(side)))
        def point(u, v):
            j = round(v*(k-int(not closed)))
            x, y = frames[j]
            r = width(v) if callable(width) else width
            return points[j]+r*(x*cos(u*tau)+y*sin(u*tau))
        self.grid(n, k-int(not closed), point, tile, mat, wrap=True, loop=closed)

    def ring(self, c, rx, ry, r, tile=3, mat=INK, n=20, tilt=0):
        self.cord([V(c)+V((rx*cos(i*tau/n), ry*sin(i*tau/n), tilt*cos(i*tau/n)))
                   for i in range(n)], r, tile, mat, closed=True)

    def seal(self):
        for mat in self.slots:
            self.mesh.materials.append(mat)
        self.mesh.from_pydata(self.verts, [], self.faces)
        for face, idx in zip(self.mesh.polygons, self.ids):
            face.use_smooth = True
            face.material_index = idx
        self.mesh.uv_layers.new(name="Paint").data.foreach_set("uv", [c for pair in self.tex for c in pair])
        self.mesh.update()
        assert not self.mesh.validate(), self.obj.name


def line(fn, count):
    return [fn(i/count) for i in range(count+1)]


def circuit(fn, count):
    return [fn(i*tau/count) for i in range(count)]


def head(parent):
    h = Part("Bonnet", (0, .012, 1.32), parent)
    h.oval((0, .036, 1.468), (.139, .144, .155), 0, 24, 16)
    # Swept, crumpled cap, shaped along the front-back axis, pinched at nape.
    hood = [(-.233, 1.424, .002, .003), (-.19, 1.451, .056, .048),
            (-.144, 1.47, .096, .097), (-.096, 1.481, .132, .132),
            (-.034, 1.488, .151, .151), (.022, 1.488, .156, .156),
            (.072, 1.486, .152, .151), (.099, 1.484, .141, .141),
            (.105, 1.48, .132, .136)]
    def bonnet(u, v):
        y, z, rx, rz = spline(hood, v)
        a = u*tau
        wrinkle = .014*cos(13*a+5*v)+.018*cos(6*a-5*v)
        return V((rx*(1+wrinkle)*cos(a)+.053*(1-v)**3, y-(.046*sin(a)+.013*cos(3*a))*ease(v),
                  z-rz*(1+wrinkle)*sin(a)))
    h.grid(96, 40, bonnet, "hood", wrap=True)
    for v, width, col in [(.79, .009, 5), (.831, .002, 3), (.88, .007, 6), (.914, .003, 4)]:
        h.cord(circuit(lambda a: bonnet(a/tau, v), 96), width, col, closed=True)
    for j in range(13):
        h.cord(line(lambda t: bonnet((j+.65*t)/13, .07+.74*t), 17),
               lambda t: .001+.004*sin(pi*t), 5 if j%3 else 2)
    h.cord(circuit(lambda a: bonnet(a/tau, .066), 24), .005, 3, GILT, closed=True)
    for j in range(5):
        def streamer(u, v):
            a = (j+.5*u)*tau/5
            width = sin(pi*v)*.024+.002
            return V((.049+v*.051+(width+.035*v)*cos(a), -.208-(.035+.014*j)*v,
                      1.438-.072*v*v+(width+.041*v)*sin(a)))
        h.grid(6, 8, streamer, "hood")
    # A continuous cambered shell, with inset eye beds and a low, sharp nose.
    contour = [(1.624, .008, .147), (1.617, .065, .17), (1.594, .104, .191),
               (1.554, .128, .203), (1.512, .135, .207), (1.471, .133, .2),
               (1.434, .121, .194), (1.397, .093, .192), (1.361, .061, .18),
               (1.348, .024, .163), (1.348, .002, .156)]
    def mask(u, v, offset=0.):
        z, w, depth = spline(contour, v)
        a = (u-.5)*2.83
        x = sin(a)*w
        y = mix(.078, depth, cos(a)**.83)
        y += .031*exp(-(x/.017)**2-((v-.557)/.096)**2)
        y -= .011*exp(-((abs(x)-.061)/.032)**2-((v-.445)/.049)**2)
        y += .006*exp(-((abs(x)-.075)/.035)**2-((v-.53)/.043)**2)
        y += .004*exp(-((abs(x)-.054)/.044)**2-((v-.378)/.044)**2)
        return V((x+offset*sin(a), y+offset*cos(a), z))
    h.grid(112, 100, mask, "face", GLAZE)
    for s in (-1, 1):
        def slit(u, v):
            return mask(.5+s*(.06+.253*u), .452-.012*u+.014*sin(pi*u)
                        +(.047*v-.024)*sin(pi*u)**.75, .002)
        h.grid(36, 8, slit, 0, flip=s < 0)
        h.cord(line(lambda u: slit(u, 0), 36), lambda t: .00015+.0026*sin(t*pi), 8)
        h.cord(line(lambda u: slit(u, .85), 36), lambda t: .00005+.00042*sin(t*pi), 4, FISSURE)
        h.cord(line(lambda t: mask(.5+s*.498, t, .001), 80), .0027, 3, GILT)
    chips = Random(93)
    def crack(points, r, glow):
        uv_points = []
        for a, b in zip(points, points[1:]):
            steps = max(2, int(90*max(abs(a[0]-b[0]), abs(a[1]-b[1]))))
            for i in range(steps):
                u, v = sample((a, b), i/steps)
                uv_points.append((u, v+chips.uniform(-.002, .002) if i else v))
        uv_points.append(points[-1])
        def width(t):
            return r*(.08+sin(pi*t)**.58)*(.85+.16*cos(t*103)+.12*sin(t*49))
        # Dark chipped bevel with a narrower, irregular molten core.
        h.cord([mask(u, v, .00019) for u, v in uv_points], width, 2, CHAR)
        if glow:
            h.cord([mask(u, v, .0004+width(i/(len(uv_points)-1))*.86)
                    for i, (u, v) in enumerate(uv_points)], lambda t: width(t)*.53, 4, FISSURE)
    crack([(.945, .56), (.856, .568), (.8, .602), (.733, .593), (.64, .629),
           (.596, .624), (.556, .648), (.451, .655), (.382, .677), (.3, .662),
           (.231, .679), (.17, .67)], .0031, True)
    crack([(.733, .593), (.701, .55), (.664, .54), (.673, .494)], .001, False)
    crack([(.382, .677), (.419, .729), (.398, .742), (.46, .807)], .001, False)
    for branch in [[(.419, .729), (.473, .71), (.487, .714), (.519, .692)],
                   [(.596, .624), (.574, .579), (.597, .553)],
                   [(.8, .602), (.793, .638), (.737, .659), (.75, .707)],
                   [(.231, .679), (.246, .623), (.204, .59), (.209, .56)],
                   [(.701, .55), (.759, .522), (.766, .493)]]:
        crack(branch, .00064, False)
    h.seal()


def costume(chest):
    chest.shape((0, 0, 0), [(.64, .072, .065), (.735, .157, .12), (.885, .129, .101),
            (1.02, .137, .11), (1.16, .178, .127), (1.225, .195, .119),
            (1.271, .116, .101), (1.33, .086, .083), (1.413, .08, .082)], 5, 24, pleat=.046)
    silk = Part("Silk", (0, 0, 1.24), chest)
    def bib(u, v):
        a = (u-.5)*1.24
        return V((sin(a)*(.123+.15*v), cos(a)*(.129+.05*v),
                  1.158-.575*v-.106*v*v*cos(a*4)))
    silk.grid(36, 28, bib, "cape")
    silk.cord(line(lambda u: bib(u, 1), 36), .004, 3)
    for j in range(4):
        silk.oval(bib(.5, .14+.149*j), (.01, .008, .016), 3, 8, 5)
    # The bell opens over the knees. The two outer vanes have different losses
    # along their edges but share one mirrored, painted wing.
    for side in (-1, 1):
        for outer in (False, True):
            n = 96 if outer else 72
            damage = [rand.uniform(0, .037) if i%3 else rand.uniform(-.064, .018)
                      for i in range(n+1)]
            def panel(u, v):
                if outer:
                    a = side*(-.063+.079*v+u*(2.19-.24*v) + .032*sin(6*v+u*5))
                    hem = .31 + .09*u - .154*exp(-((u-.345)/.104)**2) - .14*exp(-((u-.85)/.095)**2)
                    hem += .045*sin(19*u+.2*side)+.035*sin(34*u)
                    hem += .018*side
                else:
                    a = side*(-.05+u*(3.15-.49*v*v))
                    hem = .257+.033*cos(u*31)+.21*ease((u-.7)/.3)
                hem += damage[round(u*n)]
                z = mix(1.248, .315, v)+(hem-.315)*v**6
                k = (1.248-z)/.94
                wave = .026*sin(a*9-1.6*k)+.012*sin(a*17+k*2)+.01*sin(a*5+k*4)
                extra = (.033+.018*k if outer else 0)+wave*(.31+.84*k)-.069*(1-ease(k/.265))
                rx = .178+.206*k+.03*k*k+extra
                ry = .125+.159*k+.045*k*k+extra
                if outer and side == 1:
                    ry += .011
                return V((sin(a)*rx, -cos(a)*ry-.109*k*k, z))
            silk.grid(n, 38, panel, "wing" if outer else "dress", flip=side > 0)
            silk.cord(line(lambda u: panel(u, 1), n), .003 if outer else .002, 3 if outer else 2)
            silk.cord(line(lambda v: panel(1, v), 38), .004, 3)
            if outer:
                silk.cord(line(lambda v: panel(0, v), 38), .004, 3)
                for i in (10, 27, 33, 48, 68, 84, 92):
                    root = panel(i/n, 1)
                    silk.cord([root, root+V((.005*side, 0, -.027)), root+V((-.011*side, -.018, -.071))],
                              lambda t: .0036*(1.01-t), 3)
    silk.seal()
    # Three nested scalloped capes and standing neck roll.
    for tier in range(3):
        def collar(u, v):
            a = u*tau
            flare = sin(v*1.4)
            rx = .097+.008*tier+(.206-.037*tier)*flare
            ry = .093+.008*tier+(.137-.021*tier)*flare
            z = 1.318+.018*tier-(.191-.034*tier)*v
            z += (.042*abs(sin(a))-.023*cos(6*a)-.026*cos(a))*v*v
            return V((sin(a)*rx, -cos(a)*ry-.032*max(cos(a), 0)*flare, z))
        chest.grid(112, 15, collar, "cape", flip=True, wrap=True)
        chest.cord(circuit(lambda a: collar(a/tau, 1.), 112), .004, 3, GILT, closed=True)
        chest.cord(circuit(lambda a: collar(a/tau, .93), 112), .0015, 2, closed=True)
    for j in range(3):
        chest.ring((0, .008, 1.29+.023*j), .116, .115, .024, 5 if j != 1 else 6, n=48, tilt=.012*(j-1))
    chest.oval((0, .219, 1.192), (.039, .018, .053), 3, mat=GILT)
    chest.oval((0, .234, 1.192), (.026, .012, .039), 7)
    for s in (-1, 1):
        chest.cord([(0, .246, 1.195), (.037*s, .227, 1.226), (.076*s, .21, 1.228),
                    (.047*s, .226, 1.19), (.01*s, .24, 1.18)], .006, 4, GILT)
    chest.seal()


def leg(side, tag):
    x = side*.091
    thigh = Part("Thigh"+tag, (x, 0, .812))
    thigh.shape(thigh.pivot, [(-.407, .03, .03), (-.374, .066, .067), (-.271, .075, .081),
                (-.143, .091, .095), (0, .085, .092), (.049, .024, .023)], 1, pleat=.04)
    thigh.seal()
    shin = Part("Shin"+tag, (x, 0, .437), thigh)
    shin.shape(shin.pivot, [(-.389, .04, .035), (-.334, .063, .064),
                (-.26, .058, .055), (-.184, .064, .067), (-.12, .071, .071),
                (0, .06, .065), (.032, .041, .042)], 5, pleat=.04)
    for j in range(6):
        z = .08+.028*j
        r = .066-j*.001
        shin.shape((x, 0, z), [(-.01, r-.003, r-.003), (0, r+.004, r+.004),
                   (.023, r+.002, r+.003), (.033, r-.003, r)], 9, pleat=.026)
        shin.ring((x, 0, z+.009), r+.002, r+.003, .005, 10 if j%2 else 8,
                  n=14, tilt=.02*sin(j*1.1))
    shin.seal()
    boot = Part("Boot"+tag, (x, 0, .09), shin)
    boot.shape((x, 0, 0), [(0, .053, .116, .05), (.009, .07, .137, .061),
               (.024, .071, .137, .062), (.031, .066, .134, .062)], 8, 20)
    boot.shape((x, 0, 0), [(.021, .068, .14, .063), (.044, .071, .13, .055),
               (.058, .069, .116, .046), (.084, .066, .088, .017),
               (.119, .063, .06, 0), (.126, .053, .05, -.002)], 9, 20)
    for j in range(5):
        y = .043+.029*j
        def band(t):
            a = t*pi
            return (x+(.068-.002*j)*cos(a), y-.017*cos(a),
                    .022+(.087-.013*j)*sin(a))
        boot.cord(line(band, 12), .006, 10 if j%2 else 8)
    boot.seal()


def lantern(hand, pivot, lower):
    chain = Part("Chain", pivot, hand)
    chain.obj.rotation_euler = lower.inverted().to_euler()
    c = V(pivot)-V((0, 0, .305))
    # The hanging bail pivots on the axis of the actual grip, held between
    # the palm and the distal pads. Keep the end stops outside the thumb.
    chain.cord(line(lambda t: pivot+V((.144*t-.072, 0, 0)), 24), .0118, 8, LEATHER, 24)
    for s in (-1, 1):
        for x in (.058, .062, .07):
            chain.cord(circuit(lambda a: pivot+V((s*x, .012*sin(a), .012*cos(a))), 24),
                       .0018, 3, GILT, closed=True)
        chain.oval(pivot+V((s*.072, 0, 0)), (.01, .015, .015), 3, 20, 12, GILT)
    chain.cord(line(lambda t: pivot+V((.072*cos(pi*t), 0, -.083*sin(pi*t))), 48), .0055, 3, GILT, 12)
    for i in range(2):
        def link(a):
            return V(pivot)+V((sin(a)*(.013 if i%2 else .004),
                              sin(a)*(.002 if i%2 else .013), .017*cos(a)-.093-.022*i))
        chain.cord(circuit(link, 24), .0037, 3 if i%2 else 8, GILT, closed=True)
    chain.shape(c, [(.089, .065, .065), (.102, .076, .076), (.126, .077, .077),
                   (.129, .095, .095), (.144, .085, .085), (.159, .066, .066),
                   (.168, .031, .031), (.185, .018, .018), (.188, .001, .001)], 8, 64, GILT)
    chain.shape(c, [(-.143, .001, .001), (-.14, .079, .079), (-.133, .09, .09),
                    (-.102, .09, .09), (-.093, .079, .079)], 8, 64, GILT)
    for z, r in [(.171, .028), (.13, .094), (.108, .078), (.094, .073),
                 (-.099, .087), (-.131, .09), (-.139, .081)]:
        chain.ring(c+V((0, 0, z)), r, r, .004, 3, GILT, 64)
    for i in range(12):
        a = i*tau/12
        for r, z in [(.077, .116), (.09, -.114)]:
            chain.oval(c+V((cos(a)*r, sin(a)*r, z)), (.006, .006, .008), 4, 7, 4, GILT)
    for s in (-1, 1):
        for j in (-1, 1):
            # Forked bronze stirrups, open through the front and back.
            def rib(t):
                return c+V((s*(.077+.061*sin(pi*t)**.78), j*(.016+.031*sin(pi*t)), .115-.226*t))
            chain.cord(line(rib, 18), .0055, 3, GILT)
        for z in (.112, -.11):
            chain.oval(c+V((s*.085, 0, z)), (.014, .019, .015), 3, 10, 6, GILT)
    chain.shape(c, [(-.1, .061, .061), (-.087, .043, .043), (-.078, .019, .019),
                    (-.055, .012, .012)], 3, 16, GILT)
    chain.seal()
    bubble = Part("Glass", c, chain)
    bubble.shape(c, [(-.105, .073, .073), (-.09, .09, .09), (-.067, .11, .11),
                  (-.034, .125, .125), (.001, .128, .128), (.038, .12, .12),
                  (.062, .106, .106), (.084, .084, .084), (.104, .069, .069)], 11, 80, GLASS, smooth=4)
    for s in (-1, 1):
        def glint(t):
            a = .19+t*.59
            return c+V((s*.083*cos(a), s*.1*cos(a), .12*sin(a)-.004))
        bubble.cord(line(glint, 24), lambda t: .0001+.0017*sin(pi*t), 11, LUSTER)
        bubble.oval(glint(0)-V((0, 0, .012)), (.003, .003, .004), 11, 7, 4, LUSTER)
    bubble.seal()
    fire = Part("Wick", c-V((0, 0, .068)), bubble)
    def tongue(u, v):
        z, r, x = sample([(0, .012, 0), (.02, .039, 0), (.05, .045, .003), (.078, .032, .011),
                          (.096, .021, .009), (.13, .009, -.009), (.161, .0001, .004)], v)
        return fire.pivot+V((x+r*cos(u*tau), r*sin(u*tau), z))
    fire.grid(32, 30, tongue, 4, FLAME, wrap=True)
    for i in range(7):
        fire.oval(c+V((rand.uniform(-.062, .062), rand.uniform(-.043, .043),
                        rand.uniform(-.024, .072))), (.0026, .0026, .005), 4, 6, 4, FLAME)
    fire.seal()


def arm(chest, side, tag):
    upper = Part("Sleeve"+tag, (side*.17, .019, 1.218), chest)
    elbow = upper.pivot-V((0, 0, .286))
    lower = Part("Bracer"+tag, elbow, upper)

    def tailored(part, profile, tile, folds):
        def cloth(u, v):
            z, rx, ry, off = spline(profile, v)
            a = u*tau
            # Bias-cut puckering gathering into the elbow and the wrist.
            crease = .0018*sin(8*a+6*v)+.0014*cos(13*a-3*v)
            for center, width, depth in folds:
                t = (z-center-.012*cos(2*a+9*v)-.008*sin(3*a-6*v))/width
                crease += depth*(exp(-t*t)-.58*exp(-(t+1.45)**2))*(.64+.36*cos(3*a+center*53))
            return part.pivot+V(((rx+crease)*sin(a), off-(ry+crease)*cos(a), z))
        part.grid(56, 56, cloth, tile, wrap=True)
        for angle in (.21, .73):
            def seam(t):
                return cloth(angle+.021*sin(4*t), .12+.77*t)
            part.cord(line(seam, 48), .00145, 1)
            for i in range(33):
                part.cord(line(lambda t: seam((i+.63*t)/33), 2), .00156, 6, n=5)

    tailored(upper, [(-.35, .006, .005, -.004), (-.337, .043, .045, -.005),
             (-.313, .061, .064, -.006), (-.284, .069, .07, -.005),
             (-.245, .066, .069, 0), (-.208, .072, .076, .005),
             (-.145, .082, .085, .009), (-.086, .086, .087, .004),
             (-.034, .093, .094, 0), (.023, .077, .073, 0), (.06, .017, .016, 0)],
             "hood", [(-.255, .009, .005), (-.219, .012, .009), (-.181, .013, .005),
                      (-.084, .018, .007)])
    tailored(lower, [(-.215, .039, .036, 0), (-.167, .044, .045, 0), (-.144, .05, .052, 0),
             (-.106, .055, .06, .003), (-.064, .063, .067, .002), (-.021, .068, .068, 0),
             (.018, .061, .059, 0), (.043, .046, .047, 0), (.062, .006, .006, 0)],
             5, [(-.143, .007, .004), (-.125, .009, .005), (-.051, .012, .004),
                 (-.025, .008, .005)])
    # Turn the cuff back on itself: lining, rolled edge, bound leather band.
    lower.shape(elbow, [(-.183, .03, .026), (-.222, .032, .028),
                (-.229, .037, .034), (-.229, .046, .043), (-.223, .049, .046),
                (-.191, .047, .045), (-.159, .052, .052), (-.153, .051, .05),
                (-.155, .041, .041)], 8, 56, LEATHER, smooth=3)
    for z, rx, ry, r in [(.223, .049, .046, .0025), (.217, .049, .046, .001),
                         (.166, .051, .05, .001), (.159, .052, .052, .0028)]:
        lower.ring(elbow-V((0, 0, z)), rx, ry, r, 3, GILT, n=56)
    for i in range(28):
        def stitch(t):
            a = (i+t*.66)*tau/28
            return elbow+V((.048*sin(a), .046*cos(a), -.211+.002*t))
        lower.cord(line(stitch, 3), .00078, 10, n=5)
    for j in range(2):
        lower.oval(elbow+V((side*.047, 0, -.181-.019*j)), (.004, .006, .006), 3, 16, 8, GILT)
    upper.seal()
    lower.seal()
    wrist = elbow-V((0, 0, .239))
    hand = Part("Hand"+tag, wrist, lower)
    glove(hand.obj, LEATHER, uv, side > 0)

    def bend(pitch, spread):
        return Matrix.Rotation(pitch, 3, 'X') @ Matrix.Rotation(-spread, 3, 'Y')
    a = bend(.17, .71) if side > 0 else bend(-.17, -.47)
    b = bend(1.24, .46) if side > 0 else bend(.48, -.24)
    upper.obj.rotation_euler = a.to_euler()
    lower.obj.rotation_euler = (a.inverted() @ b).to_euler()
    if side > 0:
        grip = Matrix.Rotation(-.45, 3, 'Z') @ Matrix.Rotation(1.38, 3, 'X')
        hand.obj.rotation_euler = (b.inverted() @ grip).to_euler()
        lantern(hand, wrist+V((0, -.016, -.081)), grip)


def check_export(path):
    """Catch exporter setting changes before they break the animation bindings."""
    with path.open("rb") as stream:
        ident, version, total, length, chunk = struct.unpack("<4sIII4s", stream.read(20))
        assert (ident, version, chunk) == (b"glTF", 2, b"JSON")
        assert total == path.stat().st_size
        gltf = json.loads(stream.read(length))
    nodes = gltf["nodes"]
    by_name = {node["name"]: node for node in nodes}
    for lineage in ("Torso Bonnet", "Torso Silk", "Torso SleeveL BracerL HandL",
                    "Torso SleeveR BracerR HandR Chain Glass Wick",
                    "ThighR ShinR BootR", "ThighL ShinL BootL"):
        names = lineage.split()
        for parent, child in zip(names, names[1:]):
            assert child in [nodes[i]["name"] for i in by_name[parent]["children"]], child
    assert by_name["SleeveR"]["translation"][0] > 0
    assert by_name["Bonnet"]["translation"][2] < 0
    assert gltf["meshes"][by_name["HandR"]["mesh"]]["extras"]["targetNames"] == ["Uncurl"]
    assert gltf["meshes"][by_name["HandL"]["mesh"]]["extras"]["targetNames"] == ["Grasp"]
    assert gltf["meshes"][by_name["HandR"]["mesh"]]["weights"] == [0]
    assert abs(by_name["Glass"]["translation"][1]+.305) < .0001
    assert len(gltf["images"]) == 1 and "bufferView" in gltf["images"][0]
    assert any(m.get("alphaMode") == "BLEND" for m in gltf["materials"])
    surfaces = [p for m in gltf["meshes"] for p in m["primitives"]]
    assert all({"POSITION", "NORMAL", "TEXCOORD_0"} <= set(p["attributes"]) for p in surfaces)
    tris = sum(gltf["accessors"][p["indices"]]["count"]//3 for p in surfaces)
    print(f"Verified {len(nodes)} joints, {len(surfaces)} surfaces, {tris} triangles, {total} bytes")


def proof():
    # Keep studio lights and cameras strictly outside the runtime file.
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 6
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 1700, 1060
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (.115, .085, .16)
    for obj in list(scene.objects):
        if not obj.parent:
            obj.location.x += .73
    clones = {}
    for obj in list(scene.objects):
        duplicate = obj.copy()
        clones[obj] = duplicate
        scene.collection.objects.link(duplicate)
    for obj, duplicate in clones.items():
        if obj.parent:
            duplicate.parent = clones[obj.parent]
        else:
            duplicate.location.x *= -1
            duplicate.rotation_euler.z = pi
    for pos, color, power in [((2, 2, 4), (1., .87, .72), 280), ((0, -2, 3), (.57, .73, 1.), 400),
                              ((-3, 3, 1), (.65, .77, 1.), 140)]:
        bpy.ops.object.light_add(type="AREA", location=pos)
        light = bpy.context.object
        light.data.energy, light.data.color, light.data.size = power, color, 3.
        light.rotation_euler = (V((0, 0, .85))-V(pos)).to_track_quat('-Z', 'Y').to_euler()
    bpy.ops.object.camera_add(location=(.75, 6., 1.76))
    scene.camera = camera = bpy.context.object
    camera.rotation_euler = (V((0, 0, .82))-camera.location).to_track_quat('-Z', 'Y').to_euler()
    camera.data.type, camera.data.ortho_scale = "ORTHO", 2.94
    scene.render.filepath = str(HERE / "keeper_proof.png")
    bpy.ops.render.render(write_still=True)


torso = Part("Torso", (0, 0, .812))
costume(torso)
head(torso)
for sign, name in [(-1, "L"), (1, "R")]:
    arm(torso, sign, name)
    leg(sign, name)
bpy.context.view_layer.update()
zs = [(obj.matrix_world @ vertex.co).z for obj in scene.objects for vertex in obj.data.vertices]
print(f"Keeper vertical bounds: {min(zs):.4f} .. {max(zs):.4f} m")
assert abs(min(zs)) < .0001 and abs(max(zs)-1.65) < .012
bpy.ops.export_scene.gltf(filepath=str(DEST/"keeper.glb"), export_format="GLB",
                          export_yup=True, export_animations=False, export_cameras=False,
                          export_texcoords=True, export_normals=True, export_materials="EXPORT")
check_export(DEST/"keeper.glb")
if "--proof" in sys.argv:
    proof()
