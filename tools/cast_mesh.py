"""Small Y-up loft modeller. Each moving assembly becomes one indexed GLB primitive."""
from functools import lru_cache
from math import sin, cos, pi, tau, sqrt
from pathlib import Path
import json
import struct
import random
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game" / "cast"
V = np.asarray
X, Y, Z = np.eye(3)
O = np.zeros(3)
both = (-1, 1)
gold = "ce9453"
gilt = "ffda89"
ink = "1b1427"
bone = "ffedcd"
coal = "241c29"
spark = "ff731c"
hot = "ffd77c"
teal = "71ebdb"
rand = random.Random()
u = rand.uniform


def norm(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-10)


@lru_cache(None)
def rgb(c):
    return np.array(list(bytes.fromhex(c))) / 255.


def palette(c, t):
    ramp = np.stack([rgb(k) for k in c.split()])
    x = np.clip(t, 0, 1) * (len(ramp) - 1)
    i = np.asarray(x, int)
    return ramp[i] + (ramp[np.minimum(i+1, len(ramp)-1)] - ramp[i]) * (x-i)[..., None]


def start(name):
    global kind, parts, rng
    kind = name
    parts = {}
    rand.seed(name)
    rng = np.random.default_rng(sum(name.encode()))
    part("body")


def part(name, pivot=O):
    global active
    active = parts.setdefault(name, (V(pivot), []))[1]


@lru_cache(None)
def topology(rows, n, loop, caps):
    i = np.arange((rows-1)*n).reshape(-1, n)
    j = np.roll(i, -1, axis=1)
    if not loop:
        i, j = i[:, :-1], j[:, :-1]
    i, j = i.ravel(), j.ravel()
    tri = [[i, j, i+n], [j, j+n, i+n]]
    if caps:
        a = np.arange(1, n-1)
        b = n*(rows-1)
        tri.extend([[a*0, a+1, a], [a*0+b, b+a, b+a+1]])
    return np.concatenate([np.stack(t, axis=1) for t in tri])


def surface(p, c, e=0, m=0, loop=True, caps=True, flip=False):
    """Cyclic sections, or a two-sided open fabric. UV encodes emission and polish."""
    rows, n = p.shape[:2]
    tri = topology(rows, n, loop, caps)
    if flip:
        tri = tri[:, ::-1]
    if isinstance(c, str):
        c = palette(c, np.linspace(0, 1, rows)[:, None])
    diffuse = np.broadcast_to(c, p.shape)
    uv = np.empty((rows, n, 2))
    uv[..., 0] = e
    uv[..., 1] = m
    batch = np.concatenate([p, diffuse, uv], axis=-1)
    active.append((batch.reshape(-1, 8), tri))
    # The returned lattice is live so a modeller can sculpt the surface before
    # adding its edgework (notably the trailing lip of the snuff-beetle shell).
    return batch[..., :3]


def spline(points, sub):
    a = np.array(points, float)
    if sub <= 1 or len(a) < 3:
        return a
    b = np.vstack([a[:1], a, a[-1:]])
    p, q, r, s = [b[i:i+len(a)-1, None, :] for i in range(4)]
    t = np.arange(sub)[None, :, None] / sub
    out = q + .5*t*((r-p)+t*((2*p-5*q+4*r-s)+t*(3*(q-r)+s-p)))
    return np.vstack([out.reshape(-1, a.shape[1]), a[-1]])


def tube(points, radii, c, e=0, m=0, n=9, sub=2, axis=X, depth=1, twist=0, flutes=0):
    xyz = np.array(points, float)
    rs = np.broadcast_to(radii, (len(xyz),))
    a = spline(np.column_stack([xyz, rs, rs*depth]), sub)
    path = a[:, :3]
    d = norm(np.gradient(path, axis=0))
    # Transport the section across a bend instead of flipping it at a pole.
    side = np.empty_like(d)
    v = axis
    for i, tangent in enumerate(d):
        v = v - tangent * np.dot(tangent, v)
        if v @ v < 1e-5:
            v = np.cross(tangent, np.eye(3)[np.argmin(np.abs(tangent))])
        v = v / max(np.linalg.norm(v), 1e-9)
        side[i] = v
    t = np.arange(n)[None, :]*tau/n
    f = 1 + flutes*np.sin(t*5 + np.linspace(0, 2, len(path))[:, None])
    t = t + twist*np.linspace(0, 1, len(path))[:, None]
    widths = np.maximum(a[:, 3:], .002)
    p = (path[:, None] + (np.cos(t)*f*widths[:, :1])[..., None]*side[:, None]
         + (np.sin(t)*f*widths[:, 1:])[..., None]*np.cross(d, side)[:, None])
    return surface(p, c, e, m)


def oval(center, size, c, e=0, m=0, n=14, rot=0, tilt=0, yaw=0):
    t = np.linspace(-1.54, 1.54, n//2+2)[:, None]
    a = np.arange(n)*tau/n
    x, y, z = np.broadcast_arrays(np.cos(t)*np.sin(a), np.sin(t), np.cos(t)*np.cos(a))
    x, y, z = (np.stack([x, y, z], -1)*size).transpose(2, 0, 1)
    x, y = x*cos(rot)-y*sin(rot), x*sin(rot)+y*cos(rot)
    z, y = z*cos(tilt)+y*sin(tilt), y*cos(tilt)-z*sin(tilt)
    z, x = z*cos(yaw)-x*sin(yaw), x*cos(yaw)+z*sin(yaw)
    return surface(np.stack([x, y, z], -1)+center, c, e, m)


def lathe(rows, c, e=0, m=0, n=24, folds=0, pleats=9, sub=2):
    """Rows (height, width radius, depth radius, forward offset)."""
    a = spline(rows, sub)
    ang = np.arange(n)*tau/n
    r = 1+folds*np.cos(pleats*ang+np.linspace(0, 2, len(a))[:, None])
    x = r*a[:, 1:2]*np.sin(ang)
    z = r*a[:, 2:3]*np.cos(ang)+a[:, 3:4]
    return surface(np.stack([x, np.broadcast_to(a[:, :1], x.shape), z], -1), c, e, m)


def loop(center, a, b, r, c, e=0, m=.65, steps=24):
    t = np.arange(steps+1)[:, None] * tau/steps
    tube(center+np.cos(t)*a+np.sin(t)*b, r, c, e, m, 6, 1, norm(np.cross(a, b)))


def feather(p, q, width, c, axis=X, curve=O, e=0, m=0, depth=.22, n=7):
    p, q = V(p), V(q)
    path = [p+(q-p)*t+4*t*(1-t)*curve for t in (0, .25, .56, .84, 1)]
    tube(path, V([.16, .84, 1, .54, .015])*width, c, e, m, n, 1, axis, depth)


def flames(center, h):
    p = V(center)
    tube([p, p+Y*h*.26, p+Y*h*.65+X*h*.09, p+Y*h-X*h*.05],
         V([.06, .215, .105, .003])*h, "f6580c ffcc53 ffa20a", 2.8)
    oval(p+h*Y*.26, h*V([.12, .22, .22]), "fff7cb", 3, n=9)


def arrays():
    for name, (pivot, batches) in parts.items():
        verts = np.vstack([v for v, _ in batches])
        idx = np.vstack([tri+offset for (_, tri), offset in zip(batches,
                         np.cumsum([0]+[len(v) for v, _ in batches]))])
        pos = verts[:, :3]
        a, b, c = pos[idx].transpose(1, 0, 2)
        normals = np.cross(b-a, c-a)
        keep = np.linalg.norm(normals, axis=1) > 1e-10
        idx = idx[keep]
        normal = np.zeros_like(pos)
        for k in range(3):
            np.add.at(normal, idx[:, k], normals[keep])
        normal[np.linalg.norm(normal, axis=1)<1e-10] = Y
        normal = norm(normal)
        # Slightly cool undersides, scumbled colour changes along the length.
        x, y, z = pos.T
        patina = (.96 + .064*normal[:, 1] + .04*np.sin(x*1.74+z*.91+y*.38)
                  + rng.normal(0, .034, len(x)))
        color = np.clip(verts[:, 3:6]*patina[:, None], 0, 1)
        yield name, pivot, pos, normal, color, verts[:, 6:], idx


def save():
    pieces = list(arrays())
    lo = min(p[:, 1].min() for _, _, p, *_ in pieces)
    hi = max(p[:, 1].max() for _, _, p, *_ in pieces)
    doc = dict(asset={"version":"2.0", "generator":"IVO · Company"}, scene=0,
               scenes=[{"nodes":[0]}], nodes=[dict(name="portrait", children=[])],
               meshes=[], bufferViews=[], accessors=[],
               materials=[dict(name="Pigment", doubleSided=True)])
    buf = bytearray()

    def put(a, bounds=False):
        assert np.isfinite(a).all()
        count, dim = a.shape
        assert len(buf)%4 == 0
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(buf), byteLength=a.nbytes))
        buf.extend(a.tobytes())
        buf.extend(bytes((-len(buf))%4))
        desc = dict(bufferView=len(doc["bufferViews"])-1, count=count,
                    type=["", "SCALAR", "VEC2", "VEC3", "VEC4"][dim],
                    componentType={"f":5126, "I":5125, "H":5123, "B":5121}[a.dtype.char])
        if a.dtype.char == "B":
            desc["normalized"] = True
        if bounds:
            desc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        doc["accessors"].append(desc)
        return len(doc["accessors"])-1

    for name, pivot, pos, normal, col, uv, idx in pieces:
        assert idx.max() < len(pos) and idx.min() >= 0
        # TEXCOORD_0 is paint metadata, constant across many triangles. Supply
        # a real orthonormal frame so importers never derive one from zero UV area.
        axis = np.where(np.abs(normal[:, 1:2]) < .9, Y, X)
        tangent = np.column_stack((norm(np.cross(axis, normal)), np.ones(len(pos))))
        # glTF colour is linear. Float RGB preserves near-black soot and ink gradients.
        attrs = dict(POSITION=put(((pos-pivot)/(hi-lo)).astype("f"), True),
                     NORMAL=put(normal.astype("f")),
                     TANGENT=put(tangent.astype("f")),
                     COLOR_0=put(np.where(col<.04045, col/12.92, ((col+.055)/1.055)**2.4).astype("f")),
                     TEXCOORD_0=put(uv.astype("f")))
        index = put(idx.reshape(-1, 1).astype("H" if len(pos)<65535 else "I"))
        doc["nodes"][0]["children"].append(len(doc["nodes"]))
        doc["nodes"].append(dict(name=name, mesh=len(doc["meshes"]),
                                 translation=((pivot-Y*lo)/(hi-lo)).tolist()))
        doc["meshes"].append(dict(name=name, primitives=[dict(attributes=attrs,
                                  material=0, indices=index)]))
    doc["buffers"] = [dict(byteLength=len(buf))]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text)%4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28+len(text)+len(buf), len(text), b"JSON")
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / (kind+".glb")).write_bytes(header+text+struct.pack("<I4s", len(buf), b"BIN\0")+buf)
    print(kind, sum(len(p[-1]) for p in pieces), "triangles,", len(buf)//1024, "KiB")
