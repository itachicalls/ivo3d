"""Read-only GLB checks: python -B beast_proof.py preview [--pose] [species ...]."""
import sys
import json
import struct
from pathlib import Path

from PIL import Image, ImageDraw
import numpy as np
from cast_build import decode, mesh
from cast_beasts import ENVELOPE


def rotations(kind, name, sign):
    """Local test pose in degrees; simulate runtime parenting, not playback."""
    if name.startswith("leg_"):
        if name[4].isdigit():
            return (0,sign*(-17 if name[4]=="1" else 17),sign*9)
        return ((-23 if "b" in name else 23)*sign,0,sign*4)
    if name.startswith("shin_"):
        return (22 if "b" in name else -22,0,0)
    if name.startswith("paw_"):
        return (8,0,0)
    if kind=="heron" and name in ("neck","crown"):
        return (43 if name=="neck" else -41,0,0)
    if name.startswith("wing_"):
        span = {"chorister":68,"heron":22,"mantis":-23,"mask_gull":-25}.get(kind,4)
        return (0,sign*(-32 if "moth" in kind else -6),sign*span)
    return {
        "tip": (0,sign*4,sign*11), "claw": (31,-sign*9,0),
        "neck": (-11,0,0), "crown": (-12,-10,0),
        "trail": (12,17,0), "tail": (9,10,0),
    }.get(name.split("_")[0], (0,0,0))


def check(kind, pose=False):
    p,n,c,tri = decode(kind)
    extents = np.array([p[:,0].min(),p[:,0].max(),p[:,2].min(),p[:,2].max()])
    assert np.allclose(extents,ENVELOPE[kind],atol=.0001), (kind,extents)
    raw = (mesh.OUT/(kind+".glb")).read_bytes()
    doc = json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    nodes = doc["nodes"][1:]
    assert doc["nodes"][0]["children"]==list(range(1,len(nodes)+1))
    pivots = {a["name"]:np.array(a["translation"]) for a in nodes}
    assert len(pivots)==len(nodes)
    required = {"body"}
    if kind in ("wickling","ink_blot","margin_hound"):
        required.update(("trail","tail_tip","crown"))
        required.update(f"{k}_{z}{s}" for k in ("leg","shin","paw") for z in "fb" for s in "lr")
        for z in "fb":
            for s in "lr":
                leg,shin,paw=(pivots[f"{k}_{z}{s}"] for k in ("leg","shin","paw"))
                assert leg[1]>shin[1]>paw[1]>0 and leg[2]*(1 if z=="f" else -1)>0
    elif kind in ("heron","chorister","mask_gull"):
        required.update(("leg_l","leg_r","wing_l","wing_r","tip_l","tip_r","neck","crown","trail"))
    elif kind=="bell_jelly":
        required.update(("trail","tail_tip"))
    else:
        required.add("crown")
        required.update(f"leg_{i}{s}" for i in range(3) for s in "lr")
        if kind!="snuff_beetle":
            required.update(("wing_l","wing_r","trail"))
        if kind=="mantis":
            required.update(("claw_l","claw_r"))
    assert required==pivots.keys(), required^pivots.keys()
    offset = 0
    for a in nodes:
        name = a["name"]
        assert not {"children","scale","rotation","matrix"}.intersection(a)
        prim = doc["meshes"][a["mesh"]]["primitives"][0]
        count = doc["accessors"][prim["attributes"]["POSITION"]]["count"]
        sl = slice(offset,offset+count)
        offset += count
        assert count>0
        if name.endswith(("_l","_r","fl","fr","bl","br")) or name.startswith("leg_"):
            assert pivots[name][0]*(-1 if name.endswith("l") else 1)>0
        if not pose:
            continue
        while name in pivots:
            sign = -1 if name.endswith("l") else 1
            angles = rotations(kind,name,sign)
            for axis, angle in enumerate(angles):
                i,j = (axis+1)%3,(axis+2)%3
                ct,st = np.cos(np.radians(angle)),np.sin(np.radians(angle))
                matrix = np.eye(3)
                matrix[i,i]=matrix[j,j]=ct
                matrix[i,j],matrix[j,i] = st,-st
                p[sl] = (p[sl]-pivots[name])@matrix+pivots[name]
                n[sl] = n[sl]@matrix
            root,_,suffix = name.partition("_")
            name = {"shin":"leg_"+suffix,"paw":"shin_"+suffix,"tail":"trail",
                    "tip":"wing_"+suffix,"crown":"neck"}.get(root,"")
    assert offset==len(p) and np.isfinite(p).all()
    print(kind,len(nodes),"groups,",len(tri),"triangles")
    return p,n,c,tri


def proof(kinds, label, pose=False, profile=False):
    size = 880
    cols = min(len(kinds),4 if len(kinds)>9 else 3)
    rows = (len(kinds)+cols-1)//cols
    im = Image.new("RGB",(cols*size,rows*size),"#282335")
    draw = ImageDraw.Draw(im)
    for k,kind in enumerate(kinds):
        p,n,c,tri = check(kind,pose)
        front = "moth" in kind or kind=="mask_gull"
        view = mesh.norm(np.array([-.12,.08,1] if front else [-1,.13,.19 if profile else .85]))
        x = mesh.norm(np.cross(mesh.Y,view))
        projected = p@np.stack([x,np.cross(x,view),view]).T
        xy = projected[:,:2]
        xy = (xy-.5*(xy.max(0)+xy.min(0)))*size*.92/np.ptp(xy,axis=0).max()
        xy += size*np.array([k%cols+.5,k//cols+.5])
        rim = (1-np.abs(n@view))**3
        light = n@mesh.norm(np.array([-.6,1,.5]))
        color = c*(.68+.49*np.maximum(light,0)+.4*rim)[:,None]+rim[:,None]*[.09,.13,.19]
        color = np.clip(255*color[tri].mean(1),0,255).astype("uint8")
        order = np.argsort(projected[tri,2].mean(1))
        for pts,col in zip(xy[tri[order]].reshape(-1,6).tolist(),color[order].tolist()):
            draw.polygon(pts,tuple(col))
    im.resize((size*cols//2,size*rows//2),Image.Resampling.LANCZOS).save(
        Path(__file__).with_name("beast_proof_"+label+".png"))


if __name__=="__main__":
    proof([k for k in sys.argv[2:] if not k.startswith("--")] or list(ENVELOPE),sys.argv[1],
          "--pose" in sys.argv,"--profile" in sys.argv)
