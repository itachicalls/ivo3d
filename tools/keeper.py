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
DEST = HERE.parent / "game/keeper"
DEST.mkdir(exist_ok=True)
rand = Random(122)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
with tempfile.TemporaryDirectory(prefix="keeper_", dir=HERE) as temp:
    sheet = Path(temp) / "keeper_sheet.png"
    subprocess.run(["python", str(HERE / "keeper_paint.py"), str(sheet)], check=True)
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


INK = material("Dyeworks")
GILT = material("OldGold", rough=.37, metal=.57)
GLAZE = material("Porcelain", rough=.41)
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

    def shape(self, center, profile, tile, n=16, mat=INK, pleat=0):
        # Rows are (height, lateral radius, depth[, fore/aft offset]), bottom up.
        def ring(u, v):
            z, rx, ry, *offset = sample(profile, v)
            a = u*tau
            w = 1+pleat*sin(7*a+v*1.8)
            return V(center)+V((rx*w*sin(a), -ry*w*cos(a)+(offset[0] if offset else 0), z))
        self.grid(n, len(profile)-1, ring, tile, mat, wrap=True)

    def oval(self, c, r, tile, n=12, m=8, mat=INK):
        def point(u, v):
            a, b = u*tau, (v-.5)*(pi-.012)
            return V(c)+V((r[0]*sin(a)*cos(b), -r[1]*cos(a)*cos(b), r[2]*sin(b)))
        self.grid(n, m, point, tile, mat, wrap=True)

    def cord(self, points, width, tile=3, mat=INK, n=5, closed=False):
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
        y, z, rx, rz = sample(hood, v)
        a = u*tau
        wrinkle = .014*cos(13*a+5*v)+.018*cos(6*a-5*v)
        return V((rx*(1+wrinkle)*cos(a)+.053*(1-v)**3, y-(.046*sin(a)+.013*cos(3*a))*ease(v),
                  z-rz*(1+wrinkle)*sin(a)))
    h.grid(52, 24, bonnet, "hood", wrap=True)
    for v, width, col in [(.79, .009, 5), (.831, .002, 3), (.88, .007, 6), (.914, .003, 4)]:
        h.cord(circuit(lambda a: bonnet(a/tau, v), 52), width, col, closed=True)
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
        z, w, depth = sample(contour, v)
        a = (u-.5)*2.83
        x = sin(a)*w
        y = mix(.078, depth, cos(a)**.83)
        y += .029*exp(-(x/.018)**2-((v-.557)/.096)**2)
        y -= .009*exp(-((abs(x)-.061)/.032)**2-((v-.445)/.049)**2)
        return V((x+offset*sin(a), y+offset*cos(a), z))
    h.grid(54, 50, mask, "face", GLAZE)
    for s in (-1, 1):
        def slit(u, v):
            return mask(.5+s*(.06+.253*u), .452-.012*u+.014*sin(pi*u)
                        +(.047*v-.024)*sin(pi*u)**.75, .002)
        h.grid(20, 4, slit, 0, flip=s < 0)
        h.cord(line(lambda u: slit(u, 0), 20), lambda t: .00025+.0026*sin(t*pi), 8)
        h.cord(line(lambda t: mask(.5+s*.498, t, .001), 40), .0027, 3, GILT)
    def crack(points, r, glow):
        pts = []
        for i in range((len(points)-1)*4+1):
            u, v = sample(points, i/((len(points)-1)*4))
            pts.append(mask(u, v, .001))
        h.cord(pts, r, 2)
        if glow:
            h.cord([p+V((0, .0016, 0)) for p in pts], r*.63, 4, FISSURE)
    crack([(.945, .56), (.856, .568), (.8, .602), (.733, .593), (.64, .629),
           (.596, .624), (.556, .648), (.451, .655), (.382, .677), (.3, .662),
           (.231, .679), (.17, .67)], .0034, True)
    crack([(.733, .593), (.701, .55), (.664, .54), (.673, .494)], .001, False)
    crack([(.382, .677), (.419, .729), (.398, .742), (.46, .807)], .001, False)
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
    silk.grid(18, 16, bib, "cape")
    silk.cord(line(lambda u: bib(u, 1), 18), .004, 3)
    for j in range(4):
        silk.oval(bib(.5, .14+.149*j), (.01, .008, .016), 3, 8, 5)
    # The bell opens over the knees. The two outer vanes have different losses
    # along their edges but share one mirrored, painted wing.
    for side in (-1, 1):
        for outer in (False, True):
            n = 64 if outer else 48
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
            silk.grid(n, 26, panel, "wing" if outer else "dress", flip=side > 0)
            silk.cord(line(lambda u: panel(u, 1), n), .003 if outer else .002, 3 if outer else 2)
            silk.cord(line(lambda v: panel(1, v), 26), .004, 3)
            if outer:
                silk.cord(line(lambda v: panel(0, v), 26), .004, 3)
                for i in (7, 18, 22, 32, 45, 56, 61):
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
        chest.grid(72, 9, collar, "cape", flip=True, wrap=True)
        chest.cord(circuit(lambda a: collar(a/tau, 1.), 72), .004, 3, GILT, closed=True)
    for j in range(3):
        chest.ring((0, .008, 1.29+.023*j), .116, .115, .024, 5 if j != 1 else 6, tilt=.012*(j-1))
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
    for i in range(5):
        def link(a):
            return V(pivot)+V((sin(a)*(.013 if i%2 else .004),
                              sin(a)*(.002 if i%2 else .013), .023*cos(a)-.026*i))
        chain.cord(circuit(link, 12), .0042, 3 if i%2 else 8, GILT, closed=True)
    chain.shape(c, [(.089, .065, .065), (.102, .076, .076), (.126, .077, .077),
                   (.129, .095, .095), (.144, .085, .085), (.159, .066, .066),
                   (.168, .031, .031), (.185, .018, .018), (.188, .001, .001)], 8, 28, GILT)
    chain.shape(c, [(-.143, .001, .001), (-.14, .079, .079), (-.133, .09, .09),
                    (-.102, .09, .09), (-.093, .079, .079)], 8, 28, GILT)
    for z, r in [(.171, .028), (.13, .094), (.108, .078), (.094, .073),
                 (-.099, .087), (-.131, .09), (-.139, .081)]:
        chain.ring(c+V((0, 0, z)), r, r, .004, 3, GILT, 28)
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
                  (.062, .106, .106), (.084, .084, .084), (.104, .069, .069)], 11, 36, GLASS)
    for s in (-1, 1):
        def glint(t):
            a = .19+t*.59
            return c+V((s*.088*cos(a), s*.098*cos(a), .124*sin(a)-.004))
        bubble.cord(line(glint, 14), lambda t: .0002+.0045*sin(pi*t), 11, LUSTER)
        bubble.oval(glint(0)-V((0, 0, .012)), (.003, .003, .004), 11, 7, 4, LUSTER)
    bubble.seal()
    fire = Part("Wick", c-V((0, 0, .068)), bubble)
    def tongue(u, v):
        z, r, x = sample([(0, .012, 0), (.02, .039, 0), (.05, .045, .003), (.078, .032, .011),
                          (.096, .021, .009), (.13, .009, -.009), (.161, .0001, .004)], v)
        return fire.pivot+V((x+r*cos(u*tau), r*sin(u*tau), z))
    fire.grid(16, 18, tongue, 4, FLAME, wrap=True)
    for i in range(7):
        fire.oval(c+V((rand.uniform(-.062, .062), rand.uniform(-.043, .043),
                        rand.uniform(-.024, .072))), (.0026, .0026, .005), 4, 6, 4, FLAME)
    fire.seal()


def arm(chest, side, tag):
    upper = Part("Sleeve"+tag, (side*.17, .019, 1.218), chest)
    upper.shape(upper.pivot, [(-.328, .033, .036), (-.289, .073, .074),
                (-.22, .081, .08), (-.126, .091, .091), (-.045, .092, .09),
                (.016, .073, .071), (.053, .024, .024)], "hood", 24, pleat=.06)
    elbow = upper.pivot-V((0, 0, .286))
    lower = Part("Bracer"+tag, elbow, upper)
    lower.shape(elbow, [(-.224, .061, .06), (-.221, .075, .07), (-.173, .069, .067),
                (-.068, .076, .078), (0, .074, .077), (.046, .044, .045)], 5, 20, pleat=.07)
    for i in range(3):
        lower.ring(elbow-V((0, 0, .177+i*.021)), .071, .067, .006, 3 if i != 1 else 7)
    fist = elbow-V((0, 0, .274))
    lower.oval(fist+V((0, 0, .013)), (.047, .047, .069), 8)
    for i in range(4):
        lower.oval(fist+V((side*(.031-.021*i), .026, -.011)),
                   (.014, .031, .032), 9, 8, 6)
    lower.oval(fist+V((-side*.035, .026, .01)), (.022, .024, .037), 9, 8, 6)
    upper.seal()
    lower.seal()
    def bend(pitch, spread):
        return Matrix.Rotation(pitch, 3, 'X') @ Matrix.Rotation(-spread, 3, 'Y')
    a = bend(.17, .74) if side > 0 else bend(-.21, -.36)
    b = bend(1.24, .48) if side > 0 else bend(.46, -.12)
    upper.obj.rotation_euler = a.to_euler()
    lower.obj.rotation_euler = (a.inverted() @ b).to_euler()
    if side > 0:
        lantern(lower, fist, b)


def check_export(path):
    """Catch exporter setting changes before they break the animation bindings."""
    with path.open("rb") as stream:
        ident, version, total, length, chunk = struct.unpack("<4sIII4s", stream.read(20))
        assert (ident, version, chunk) == (b"glTF", 2, b"JSON")
        assert total == path.stat().st_size
        gltf = json.loads(stream.read(length))
    nodes = gltf["nodes"]
    by_name = {node["name"]: node for node in nodes}
    for lineage in ("Torso Bonnet", "Torso Silk", "Torso SleeveL BracerL",
                    "Torso SleeveR BracerR Chain Glass Wick",
                    "ThighR ShinR BootR", "ThighL ShinL BootL"):
        names = lineage.split()
        for parent, child in zip(names, names[1:]):
            assert child in [nodes[i]["name"] for i in by_name[parent]["children"]], child
    assert by_name["SleeveR"]["translation"][0] > 0
    assert by_name["Bonnet"]["translation"][2] < 0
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
