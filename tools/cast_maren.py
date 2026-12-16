"""Maren's close-up hands. A closed subdivision cage in radial, distal, palm axes."""
import numpy as np
import cast_mesh as mesh
from cast_mesh import V, X, Z, norm


def subdivide(points, faces):
    """One Catmull-Clark pass; interpolate warmth with the same weights as skin."""
    count = np.array([len(face) for face in faces])
    face_id = np.repeat(np.arange(len(count)), count)
    v, corner = np.unique(np.concatenate(faces), return_inverse=True)
    points = points[v]
    first = count.cumsum()-count
    after = np.arange(len(corner))+1
    after[first+count-1] = first
    before = np.argsort(after)
    edges = np.sort(np.stack([corner, corner[after]], axis=1), axis=1)
    pairs, edge, uses = np.unique(edges, axis=0, return_inverse=True, return_counts=True)
    assert np.all(uses == 2), "open or non-manifold hand cage"
    center = np.add.reduceat(points[corner], first, axis=0)/count[:, None]
    split = points[pairs].sum(axis=1)
    np.add.at(split, edge, center[face_id])
    split *= .25
    degree = np.bincount(corner)[:, None]
    around = np.zeros_like(points)
    np.add.at(around, corner, center[face_id]+points[corner[after]])
    smooth = (around/degree+(degree-2)*points)/degree
    edge += len(points)
    quads = np.stack([corner, edge, face_id+len(points)+len(split), edge[before]], axis=1)
    return np.vstack([smooth, split, center]), quads


def sculpt(wrist, side, basis, base, bones):
    points, faces = [], []

    def vertex(p, warmth):
        points.append((*p, warmth))
        return len(points)-1

    def join(a, b, skip=()):
        for i in range(len(a)):
            if i not in skip:
                j = (i+1) % len(a)
                faces.append([a[i], a[j], b[j], b[i]])

    # Twenty points around the wrist. Nine on the back, nine on the palm,
    # one at each edge. Fan the tendons out as they rise towards the knuckles.
    rings = []
    for row, (y, width, depth, arch, pad, cord) in enumerate([
            (-1.14, .99, .73, 0, 0, 0), (-.26, 1.58, 1.15, 0, 0, 0),
            (.83, 1.77, 1.14, .06, .13, .02), (2.34, 2.13, 1.02, .21, .46, .09),
            (3.72, 2.22, .84, .42, .24, .18)]):
        back, front = [], []
        for i, u in enumerate(np.linspace(-.91, .91, 9)):
            x = width*u
            h = y-arch*(u*u-.4*u)
            z = arch*(u*u-.31*u)
            r = depth*np.sqrt(1-(u*(1-.5*arch))**2)
            back.append(vertex((x, h, z-r-cord*(i%2)), .12*row))
            thenar = pad*np.exp(-((u-.6)/.42)**2)
            front.append(vertex((x, h, z+r+thenar), .13*row))
        right = vertex((width, y, .72*arch), .12*row)
        left = vertex((-width, y-1.4*arch, 1.31*arch), .12*row)
        ring = back+[right]+front[::-1]+[left]
        if rings:
            join(rings[-1], ring, (9, 10) if row in (3, 4) else ())
        else:
            faces.append(ring[::-1])
        rings.append(ring)

    # The thumb takes the boundary of a 2 x 2 opening in the radial edge.
    low, mid, high = rings[2:]
    opening = low[9:12]+[mid[11]]+high[11:8:-1]+[mid[9]]
    # Hollow the saddle under the index so the thumb clears the palm.
    points[high[9]] = (2.04, 3.45, 0, .48)
    points[high[10]] = (1.78, 3.55, .46, .52)
    points[high[11]] = (1.33, 3.68, .79, .52)
    # Sweep out from the thenar pad before turning along the thumb shaft.
    thumb = [vertex(p, .58) for p in [
        (2.57, 2.19, .56), (2.36, 2.06, 1.19), (1.95, 2.14, 1.61),
        (1.67, 2.63, 1.63), (1.57, 3.26, 1.21), (1.85, 3.21, .81),
        (2.27, 3.08, .44), (2.63, 2.83, .43)]]
    join(opening, thumb)

    # Dorsal knuckle peaks reach farther back than the soft palmar webs.
    # Each pair of digits shares three vertices down the cleft, not two caps.
    for web in (False, True):
        back, front = [], []
        for i, x in enumerate([-1.94, -1.54, -1.05, -.54, 0, .54, 1.08, 1.60, 2.04]):
            h = [4.62, 4.77, 4.86, 5.37, 5.37, 5.56, 5.37, 5.39, 5.23][i]
            z = [.62, .48, .28, .09, .02, -.03, .04, .19, .29][i]
            peak = i%2
            if web:
                h += .04
                z += .13
                depth = .36+.245*peak
            else:
                h -= .55
                depth = .61+.31*peak
            back.append(vertex((x, h, z-depth), .5+.44*peak))
            front.append(vertex((x, h+.28, z+.83*depth), .68))
        right = vertex((2.19, h+.12, z), .64)
        left = vertex((-2.11, h-.36, .69), .64)
        ring = back+[right]+front[::-1]+[left]
        join(rings[-1], ring)
        rings.append(ring)
    clefts = [left]
    for i in (2, 4, 6):
        p = np.mean([points[back[i]], points[front[i]]], axis=0)
        clefts.append(vertex(p[:3], 1.15))
    clefts.append(right)

    def digit(root, path, radius, thumb=False):
        p, q, f, tip = path
        a, b, c = norm(np.diff(path, axis=0))
        # Finger shafts pinch gently before the joints. Each joint has a
        # raised dorsal ridge and a flatter, warmer crease on its inside.
        sections = [
            (p+.62*(q-p), a, .95, .46),
            (p+.80*(q-p), a, .89, .29),
            (q-.12*a, norm(2*a+b), .98, .82),
            (q+.12*b, norm(a+2*b), .98, .92),
            (q+.46*(f-q), b, .83, .38),
            (q+.76*(f-q), b, .80, .38),
            (f, norm(b+c), .91, .88),
            (f+.28*(tip-f), c, .84, .54),
            (f+.60*(tip-f), c, .86, .68),
            (f+.80*(tip-f), c, .78, .84),
            (f+.95*(tip-f), c, .48, .94),
            (tip, c, .21, .84)]
        if thumb:
            sections = [(q+.46*(f-q)+.135*Z, b, .83, .38),
                        (q+.76*(f-q)+.09*Z, b, .80, .38)] + sections[6:]
        # The thumb boundary starts on the wrist side of the opening.
        t = (np.arange(8)+(2 if thumb else -1))*np.pi/4
        x, z = np.sin(t), -np.cos(t)
        for center, axis, size, warmth in sections:
            across = norm(np.cross(axis, Z)) if thumb else norm(X-axis*axis[0])
            inward = np.cross(across, axis)
            dz = z*(1.07 if size >= .95 else 1.02) + .04*z*z
            ring = [vertex(center+radius*size*(u*across+v*inward), warmth)
                    for u, v in zip(x, dz)]
            join(root, ring)
            root = ring
        faces.append(root)

    for i, (path, radius, _, _) in enumerate(bones[:4]):
        j = 2*i
        root = back[j:j+3]+[clefts[i+1]]+front[j:j+3][::-1]+[clefts[i]]
        digit(root, path, radius)
    digit(thumb, bones[4][0], bones[4][1], True)

    skin, quads = subdivide(V(points), faces)
    # Relax only the four webs. Equalize short edges at the forks without
    # rounding away the knuckle ridges or shrinking the pads under the nails.
    x, y = skin[:, :2].T
    webs = [(-1.1, 5.24), (0, 5.78), (1.1, 5.78), (2, 3.4)]
    weight = .69*np.max([np.exp(-((x-a)**2+(y-b)**2)/.28) for a,b in webs], axis=0)
    i, j = quads.ravel(), np.roll(quads, -1, axis=1).ravel()
    degree = np.bincount(i)[:, None]
    for _ in range(4):
        total = np.zeros_like(skin)
        np.add.at(total, i, skin[j])
        skin += weight[:, None]*(total/degree-skin)
    skin, quads = subdivide(skin, quads)
    triangles = quads[:, [0, 1, 2, 0, 2, 3]].reshape(-1, 3)
    if side < 0:
        triangles = triangles[:, ::-1]
    pos = wrist+skin[:, :3]@basis
    color = base*(1-skin[:, 3:4]*[.012, .143, .153])
    mesh.active.append((np.column_stack([pos, color, np.zeros((len(pos), 2))]), triangles))

    # Arched plates, turned down at the lateral folds and set into the pad.
    lacquer = base*.7+mesh.rgb("f8c1b0")*.3
    t = np.arange(16)*np.pi/8
    for path, radius, _, outward in bones:
        f, tip = path[-2:]
        axis = norm(tip-f)
        up = norm(outward-axis*np.dot(axis, outward))
        across = np.cross(up, axis)
        u, width, height = mesh.spline([
            (.17, .18, .69), (.25, .42, .73), (.38, .51, .74),
            (.65, .52, .72), (.77, .48, .66), (.86, .29, .54)], 2).T[:, :, None]
        x = width*np.cos(t)
        y = height+.113*np.sin(t)-.67*x*x
        plate = f+u[..., None]*(tip-f)+radius*(x[..., None]*across+y[..., None]*up)
        mesh.surface(wrist+plate@basis, lacquer, m=.14, flip=side > 0)
