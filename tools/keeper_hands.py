"""Closed subdivision cages in millimetres. X runs index to pinky, Y is dorsal,
D is distance down the hand. The thumb grows from an opening in the radial
edge; a common edge between adjacent finger loops forms each interdigital web.
"""
from math import cos, sin, pi, tau, exp, hypot

import bpy
import bmesh
from mathutils import Vector as V


def glove(obj, leather, uv, carrying):
    def cage(closed):
        verts, faces = [], []
        tailoring = {}

        def vertex(p):
            x, y, d = p
            verts.append(V((x, y, -d) if carrying else (-y, -x, -d)) * .001)
            return len(verts)-1

        def bridge(a, b, count=None):
            for i in range(count or len(a)):
                j = (i+1) % len(a)
                faces.append((a[i], a[j], b[j], b[i]))

        # Asymmetric palm arch, fleshy thenar pad, metacarpal ridges and
        # hollow behind the knuckles. Rings start on the back at index side.
        palm = []
        rows = [(-39, 33, 25), (-20, 31, 23), (-5, 29, 21), (6, 30, 21),
                (18, 35, 22), (32, 39, 22), (45, 41, 20), (54, 42, 18),
                (63, 42, 16), (71, 42, 16), (79, 42, 13)]
        for k, (d, w, h) in enumerate(rows):
            ring = []
            for i in range(40):
                if i < 16:
                    x, y = i/8-1, 1
                elif i < 20:
                    x, y = 1, 1-(i-16)/2
                elif i < 36:
                    x, y = 1-(i-20)/8, -1
                else:
                    x, y = -1, (i-36)/2-1
                fan = max(0, d/79)
                arch = 3.5*x*x + 2*x
                tendon = (.5-.5*cos(4*pi*x)) if y > 0 else 0
                pad = max(0, -x) * (1 if y < 0 else .1) * sin(fan*pi)
                px = w*x*(1-(.19-.14*fan)*y*y)
                py = h*y*(1-(.24-.14*fan)*x*x)-fan*arch - 6*pad
                py += (8 if closed else 1)*fan**2 + 2.7*tendon*fan**2
                pd = d-(6*x+6*x*x)*fan**3
                ring.append(vertex((px, py, pd)))
            if k:
                bridge(palm[-1], ring, 36 if 3 < k <= 7 else 40)
            palm.append(ring)
        faces.append(tuple(reversed(palm[0])))

        def digit(root, path, azimuth, axis, direction):
            """Transport a flattened section along the bent phalanges."""
            points = [V(p[:3]) for p in path]
            loop = root
            for i, (center, section) in enumerate(zip(points, path)):
                t = (points[min(i+1, len(points)-1)]-points[max(i-1, 0)]).normalized()
                axis = (axis-t*axis.dot(t)).normalized()
                cross = t.cross(axis)
                ring = []
                for j in range(16):
                    a = azimuth+direction*tau*j/16
                    index = vertex(center+section[3]*cos(a)*axis+section[4]*sin(a)*cross)
                    ring.append(index)
                    tailoring[index] = (cos(a), sin(a), i+1.)
                bridge(loop, ring)
                loop = ring
            faces.append(tuple(loop))

        end = palm[-1]
        webs = [[end[i] for i in (0, 39, 38, 37, 36)]]
        for j in range(1, 4):
            a, b = verts[end[4*j]], verts[end[36-4*j]]
            mid = []
            for t in (.25, .5, .75):
                p = a.lerp(b, t)
                p.z += .003*sin(pi*t)
                mid.append(len(verts))
                verts.append(p)
            webs.append([end[4*j], *mid, end[36-4*j]])
        webs.append(end[16:21])
        for j, (length, size) in enumerate(((76, 1.), (82, 1.02), (77, .965), (62, .87))):
            root = (end[4*j:4*j+4]+webs[j+1][:4]+end[32-4*j:36-4*j]+webs[j][:0:-1])
            x = -31.5+21*j
            base = (79, 81, 77, 70)[j]
            path = []
            if closed:
                # A power grip: the PIP rises over the bar, the DIP flexes
                # beneath it, and the distal pad turns back towards the palm.
                for y, d, r in [(6, 86, 11), (2, 94, 10.4), (-2, 97, 10), (-6, 100, 10.1),
                                (-12, 103, 10.8), (-17, 103, 10.7), (-21, 102, 10),
                                (-29, 100, 9.6), (-35, 95, 9.9), (-37, 91, 9.6),
                                (-38, 87, 9.1), (-38, 78, 9.2), (-36, 71, 7.1),
                                (-34, 68, 4.3), (-33, 67, 1.5)]:
                    t = max(0, min(1, (6-y)/43))
                    # The little finger arrives from lower on the palm but
                    # has to go around the same cylinder as the other three.
                    pd = d+(base-79)*(1-t)**5*.52+(82-length)*t*t*.34
                    path.append((x+(1.4-j)*1.1*t, y-j*.26, pd, r*size, r*size*1.07))
            else:
                # Distal flexion accumulates from index to little finger.
                y, d = 1-1.6*j, base
                prev = 0
                for f, angle, r in [(.08, .03, 10.6), (.18, .12, 10.1), (.32, .13, 9.5),
                                    (.39, .16, 9.9), (.44, .26, 10.1), (.49, .42, 9.7),
                                    (.56, .51, 9.1), (.66, .52, 8.6), (.72, .56, 8.8),
                                    (.77, .67, 8.5), (.82, .76, 8), (.91, .79, 8.2),
                                    (.965, .82, 6.9), (.993, .83, 4.1), (1., .83, 1.6)]:
                    bend = angle*(.69+.29*j)
                    y -= (f-prev)*length*sin(bend)
                    d += (f-prev)*length*cos(bend)
                    path.append((x+(j-1.35)*f*3.9, y, d, r*size, r*size*1.04))
                    prev = f
            digit(root, path, pi*.75, V((1, 0, 0)), -1)

        socket = (palm[3][36:]+[palm[i][0] for i in range(3, 7)]+
                  [palm[7][i] for i in (0, 39, 38, 37)]+[palm[i][36] for i in range(7, 3, -1)])
        if closed:
            thumb = [(-42, -9, 32, 16, 19), (-46, -19, 38, 15, 17),
                     (-47, -30, 46, 14, 15), (-46, -37, 51, 13, 14),
                     (-43, -43, 56, 13, 14), (-38, -48, 61, 12, 13),
                     (-31, -51, 68, 11, 12), (-27, -52, 72, 11.7, 12.3),
                     (-22, -53, 76, 11, 11.6), (-15, -54, 80, 10.8, 11.3),
                     (-10, -54, 83, 9, 9), (-7, -54, 85, 5, 5), (-6, -54, 86, 2, 2)]
        else:
            thumb = [(-42, -8, 35, 17, 18), (-46, -15, 44, 15, 17),
                     (-49, -21, 53, 14, 15), (-50, -25, 59, 14, 15),
                     (-51, -28, 65, 13, 14), (-52, -31, 72, 12, 13),
                     (-52, -33, 81, 11, 12), (-51, -34, 87, 11.7, 12.3),
                     (-50, -35, 92, 11, 11.6), (-47, -36, 101, 10.8, 11.3),
                     (-45, -36, 107, 9, 9), (-44, -36, 110, 5, 5), (-43, -36, 111, 2, 2)]
        # Here axis is Y, t cross Y points toward -D.
        digit(socket, thumb, .75*pi, V((0, 1, 0)), -1)
        mesh = bpy.data.meshes.new("GloveCage")
        mesh.from_pydata(verts, [], faces)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        assert all(e.is_manifold for e in bm.edges)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        if bm.calc_volume(signed=True) < 0:
            bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        guide = mesh.attributes.new("Tailoring", 'FLOAT_VECTOR', 'POINT')
        for index, coords in tailoring.items():
            guide.data[index].vector = coords
        obj.data = mesh
        mod = obj.modifiers.new("Sculpt", 'SUBSURF')
        mod.levels = 2
        deps = bpy.context.evaluated_depsgraph_get()
        result = bpy.data.meshes.new_from_object(obj.evaluated_get(deps))
        obj.modifiers.remove(mod)
        # Displace the actual connected skin, including the release shape,
        # so that seams cannot float away from a bent knuckle.
        guide = result.attributes["Tailoring"]
        normals = [v.normal.copy() for v in result.vertices]
        for v, normal, sample in zip(result.vertices, normals, guide.data):
            u, w, arc = sample.vector
            if arc > .5:
                edge = abs(w+.035*sin(arc*2.1))
                welt = .49*exp(-(edge/.108)**2)-.26*exp(-((edge-.16)/.07)**2)
                fold = 0
                for bend in (5., 9.1):
                    p = arc-bend-.22*u
                    fold += .35*exp(-((p-.42)/.31)**2)-.45*exp(-(p/.23)**2)
                    fold -= .19*exp(-((p+.49)/.18)**2)
                relief = (welt+fold*abs(w))*max(0, min(1, arc-.5, 12.5-arc))
                v.co += normal*(.001*relief)
            else:
                # Three pressed points on the back of each glove.
                x, y, d = v.co.x*1000, v.co.y*1000, -v.co.z*1000
                if not carrying:
                    x, y = -y, -x
                if y > 10 and 3 < d < 65:
                    for j in (-1, 0, 1):
                        e = abs(x-j*(11+d*.127))
                        seam = 1.14*exp(-(e/1.45)**2)-.51*exp(-((e-2.4)/1.26)**2)
                        v.co += normal*(.001*seam*sin(pi*(d-3)/62))
            if closed:
                # Soft contact constraint: compress the pads against the bar
                # with 0.12 mm of purchase, easing into the uncompressed skin.
                # The free glove is mirrored and turned a quarter turn.
                # Its hanging bar runs on Blender Y, the lamp bar on X.
                y = (v.co.y if carrying else -v.co.x)+.016
                z = v.co.z+.081
                r = hypot(y, z)
                if r < .01246:
                    t = max(0., (r-.0109)/.00156)
                    factor = (.01168+.00078*t*t)/r
                    if carrying:
                        v.co.y = y*factor-.016
                    else:
                        v.co.x = .016-y*factor
                    v.co.z = z*factor-.081
        result.attributes.remove(guide)
        result.update()
        if closed:
            for i in range(4):
                nearest = min(hypot((v.co.y if carrying else -v.co.x)+.016, v.co.z+.081)
                              for v in result.vertices
                              if abs((v.co.x if carrying else -v.co.y)+.0315-.021*i) < .007)
                assert .01167 <= nearest < .01199, (i, nearest)
        return result

    surface = cage(carrying)
    alternate = cage(not carrying)
    obj.data = surface
    surface.name = obj.name
    surface.materials.append(leather)
    for face in surface.polygons:
        face.use_smooth = True
    layer = surface.uv_layers.new(name="Paint")
    for loop in surface.loops:
        x, y, z = surface.vertices[loop.vertex_index].co
        layer.data[loop.index].uv = uv(9, .5+(x-.43*y)*5.6, .27-3.9*z+1.45*y)
    obj.shape_key_add(name="Basis")
    key = obj.shape_key_add(name="Uncurl" if carrying else "Grasp")
    key.value = 0.
    assert len(key.data) == len(alternate.vertices)
    for p, v in zip(key.data, alternate.vertices):
        p.co = v.co
