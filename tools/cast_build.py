"""python -B tools/cast_build.py [--proof | --turn] [species ...]  (NumPy and Pillow).

No editor or Blender add-on is required. Dimensions are checked by decoding the
actual GLBs. --proof writes an optional orthographic mesh proof beside this tool.
"""
import json
import struct
import sys
from pathlib import Path
from PIL import Image, ImageDraw
import numpy as np
import cast_mesh as mesh
import cast_people as people
import cast_beasts as beasts
import cast_aviary as aviary


def sculpt(kind):
    mesh.start(kind)
    if kind in ("maren","verger","registrar","auditor","rehearsal","quill_librarian","ivo"):
        people.adult(kind)
    elif kind=="ivo_boots":
        for s in mesh.both:
            people.shoe(s,"938175","",wraps=True,offset=s*2,boots_only=True)
    elif kind in ("borrower","draft_daughter"):
        people.child(kind=="draft_daughter")
    elif kind in ("wickling","ink_blot","margin_hound"):
        beasts.quadruped(kind)
    elif kind in ("moth","moth_small","ink_moth","loom_moth","husk_moth"):
        beasts.moth(kind)
    elif kind in ("chorister","heron"):
        aviary.bird(kind=="chorister")
    else:
        {
            "cinder":people.cinder, "salt_mannequin":people.mannequin, "mantis":beasts.mantis,
            "snuff_beetle":beasts.beetle, "mask_gull":aviary.gull, "lantern":people.lantern,
            "bell_jelly":aviary.jelly, "pear":aviary.pear,
        }[kind]()
    mesh.save()


def strokes():
    """Looping impasto. Tilted dry-brush drag and stipple, not a world-space wash."""
    rng=np.random.default_rng(105)
    h,w=np.mgrid[0:512,0:512]
    def noise(rx,ry):
        knots=rng.standard_normal((ry,rx))
        y,x=h*ry/512,w*rx/512
        i,j=y.astype(int),x.astype(int)
        f,g=y-i,x-j
        return ((knots[i,j]*(1-g)+knots[i,(j+1)%rx]*g)*(1-f)+
                (knots[(i+1)%ry,j]*(1-g)+knots[(i+1)%ry,(j+1)%rx]*g)*f)
    warp=noise(9,11)*7+noise(21,16)*3
    scumble=noise(69,29)*.39+noise(276,54)*.44+noise(18,15)*.49+noise(512,512)*.16
    bristles=scumble[h,(w+warp.astype(int)+h)%512]
    img=np.stack([bristles,np.roll(bristles,1,1)-bristles,noise(256,256)],-1)
    Image.fromarray(np.clip(img*58+128,0,255).astype("uint8")).save(mesh.OUT/"bristle.png")


def decode(kind):
    data=(mesh.OUT/(kind+".glb")).read_bytes()
    magic,ver,total,size,tag=struct.unpack_from("<4sIII4s",data)
    assert (magic,ver,total,tag)==(b"glTF",2,len(data),b"JSON")
    doc=json.loads(data[20:20+size])
    assert doc["buffers"][0]["byteLength"]==len(data)-28-size
    def get(index):
        acc=doc["accessors"][index]
        view=doc["bufferViews"][acc["bufferView"]]
        dt={5126:"<f4",5123:"<u2",5125:"<u4"}[acc["componentType"]]
        start=28+size+view["byteOffset"]
        return np.frombuffer(data[start:start+view["byteLength"]],dt).reshape(acc["count"],-1)
    positions, normals, colors, indices=[],[],[],[]
    offset=0
    for node in doc["nodes"][1:]:
        prim=doc["meshes"][node["mesh"]]["primitives"][0]
        attrs=prim["attributes"]
        pos=get(attrs["POSITION"])+node["translation"]
        n=get(attrs["NORMAL"])
        idx=get(prim["indices"]).reshape(-1,3).astype(int)
        assert idx.max()<len(pos)
        assert np.allclose(np.linalg.norm(n,axis=1),1,atol=1.e-5)
        tangent=get(attrs["TANGENT"])[:,:3]
        assert np.allclose(np.linalg.norm(tangent,axis=1),1,atol=1.e-5)
        assert np.allclose(np.sum(tangent*n,axis=1),0,atol=1.e-5)
        c=get(attrs["COLOR_0"])
        emit=get(attrs["TEXCOORD_0"])[:,:1]
        positions.append(pos)
        normals.append(n)
        colors.append(c**.4545*(1+emit*.32))
        indices.append(idx+offset)
        offset+=len(pos)
    p=np.vstack(positions)
    assert abs(p[:,1].min())<1.e-6 and abs(p[:,1].max()-1)<1.e-6
    return p,np.vstack(normals),np.vstack(colors),np.vstack(indices)


def proof(kinds, turn=False):
    # Painter's algorithm proof for proportion and assembly checks, not a game capture.
    columns=min(4,len(kinds))
    views=[[-.69,.16,1.]]
    if turn:
        views=[[0,.02,1.],[-1,.015,0],[.48,.2,-1]]
    cells=[(kind,direction) for direction in views for kind in kinds]
    canvas=Image.new("RGB",(columns*520,((len(cells)+columns-1)//columns)*520),"#302942")
    for i,(kind,direction) in enumerate(cells):
        p,n,color,tri=decode(kind)
        view=mesh.norm(np.array(direction))
        side=mesh.norm(np.cross(mesh.Y,view))
        camera=np.stack([side,np.cross(side,view),view]).T
        xyz=p@camera
        scale=440/max(np.ptp(xyz[:,:2],axis=0))
        xy=(xyz[:,:2]-(xyz[:,:2].max(0)+xyz[:,:2].min(0))*.5)*scale
        xy=xy+np.array([260+520*(i%columns),245+520*(i//columns)])
        shade=.7+.46*np.maximum(0,n@mesh.norm(np.array([-.6,1,1])))+.36*(1-abs(n@view))**3
        colors=np.clip((color*shade[:,None])[tri].mean(1)*255,0,255).astype("uint8")
        order=np.argsort(xyz[tri,2].mean(1))
        draw=ImageDraw.Draw(canvas)
        for pts,c in zip(xy[tri[order]].reshape(-1,6).tolist(),colors[order].tolist()):
            draw.polygon(pts,tuple(c))
        draw.text((28+520*(i%columns),478+520*(i//columns)),kind,fill="#e2c39e")
    canvas.save(Path(__file__).with_name("cast_proof.png"))


if __name__=="__main__":
    args=sys.argv[1:]
    paintings=mesh.OUT.parent/"assets"/"paintings"/"characters"
    kinds=[x for x in args if not x.startswith("--")] or sorted(
        x.stem for x in paintings.glob("*.png") if not x.stem.endswith("_n") and x.stem!="ivo_cloak")
    for kind in kinds:
        sculpt(kind)
        decode(kind)
    strokes()
    if "--proof" in args or "--turn" in args:
        proof(kinds, "--turn" in args)
