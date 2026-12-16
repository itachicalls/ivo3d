"""python -B cast_hands_proof.py [role ...] — decode-only portrait + pivot check."""
from pathlib import Path
import json
import sys
import numpy as np
from PIL import Image, ImageDraw
import cast_build as c


def portrait(kind):
    p, normal, color, tri = c.decode(kind)
    raw = (c.mesh.OUT / (kind+".glb")).read_bytes()
    doc = json.loads(raw[20:20+int.from_bytes(raw[12:16],"little")])
    nodes = doc["nodes"]
    assert nodes[0]["children"] == list(range(1,len(nodes)))
    pivots = {node["name"]:np.array(node["translation"]) for node in nodes[1:]}
    for side,sign in [("l",-1),("r",1)]:
        sh,el,w,hip = [pivots[name+"_"+side] for name in ("arm","fore","hand","leg")]
        assert all(j[0]*sign>0 for j in [sh,el,w,hip])
        assert .125 < np.linalg.norm(sh-el) < .19 and .117 < np.linalg.norm(el-w) < .19
    return (p,normal,color,tri), pivots


def render(data, center, view, span, w, h):
    # Vectorized depth buffer with barycentric interpolation of vertex lighting.
    p,n,color,tri = data
    v = c.mesh.norm(np.array(view))
    right = c.mesh.norm(np.cross(c.mesh.Y,v))
    camera = np.stack([right,np.cross(right,v),v]).T
    xyz = (p-center)@camera*(h/span)+[w/2,h/2,0]
    shade = .51+.61*np.maximum(0,n@c.mesh.norm(np.array([-.64,.84,1.])))+.33*(1-abs(n@v))**3
    lit = color*shade[:,None]
    lo = np.maximum(0,np.ceil(xyz[tri,:2].min(axis=1)).astype(int))
    wh = np.minimum([w,h],np.floor(xyz[tri,:2].max(axis=1)).astype(int)+1)-lo
    ids = np.flatnonzero((wh>0).all(axis=1))
    zbuf = np.full(w*h,-1.e6)
    rgb = np.full((w*h,3),[.16,.15,.21])
    blocks = np.cumsum(wh[ids].prod(1))//180000
    for group in np.split(ids,np.flatnonzero(np.diff(blocks))+1):
        counts = wh[group].prod(1)
        i = np.repeat(group,counts)
        offset = np.arange(len(i))-np.repeat(counts.cumsum()-counts,counts)
        x = lo[i,0]+offset%wh[i,0]
        y = lo[i,1]+offset//wh[i,0]
        a,b,d = xyz[tri[group]].transpose(1,0,2)
        b,d = b-a,d-a
        k = np.repeat(np.arange(len(group)),counts)
        det = (b[:,0]*d[:,1]-b[:,1]*d[:,0])[k]
        dx,dy = x-a[k,0],y-a[k,1]
        with np.errstate(divide="ignore", invalid="ignore"):
            u = (dx*d[k,1]-dy*d[k,0])/det
            t = (dy*b[k,0]-dx*b[k,1])/det
            good = (u>=0)&(t>=0)&(u+t<=1)
        j = y[good]*w+x[good]
        k,u,t = k[good],u[good],t[good]
        z = a[k,2]+u*b[k,2]+t*d[k,2]
        np.maximum.at(zbuf,j,z)
        front = z>=zbuf[j]
        weights = np.stack([1-u-t,u,t],1)[front]
        rgb[j[front]] = np.einsum("ij,ijk->ik",weights,lit[tri[group[k[front]]]])
    return Image.fromarray(np.clip(255*rgb.reshape(h,w,3),0,255).astype("uint8"))


def proof(kinds):
    sheet = Image.new("RGB",(1110,450*len(kinds)))
    for i,kind in enumerate(kinds):
        data,pivots = portrait(kind)
        w = pivots["hand_r"]
        chin = pivots["crown"]
        shots = [([0,.5,0],[-.26,.02,1],1.035,310),
                 (w+[0,-.031,.02],[.52,-.21,1],.212,400),
                 (chin+[0,.042,.035],[.63,.03,1],.223,400)]
        x = 0
        for center,view,span,width in shots:
            im = render(data,center,view,span,width*2,900)
            sheet.paste(im.resize((width,450),Image.Resampling.LANCZOS),(x,i*450))
            x+=width
        ImageDraw.Draw(sheet).text((8,i*450+7),kind,fill="#f0c286")
    sheet.save(Path(__file__).with_name("cast_hands_proof.png"))


if __name__ == "__main__":
    proof(sys.argv[1:] or ["maren","auditor","borrower","ivo"])
