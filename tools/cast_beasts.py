"""Fears: coal, copperplate, cut glass and vellum."""
import cast_mesh as mesh
from cast_mesh import *
from cast_people import crack, seam


# Rest silhouettes in units of standing height, measured from the previous
# portraits. Keep the origin on the spine and preserve +Z attack reach.
ENVELOPE = {
    "wickling": (-.2825, .2630, -1.1252, .6665),
    "ink_blot": (-.2504, .2364, -1.0465, .7125),
    "margin_hound": (-.2914, .2913, -1.2916, .8781),
    "moth": (-.6689, .6689, -.3249, .1217),
    "moth_small": (-.6663, .6663, -.3256, .1218),
    "ink_moth": (-.5804, .5804, -.2723, .1018),
    "loom_moth": (-.6689, .6689, -.4743, .1217),
    "husk_moth": (-.6674, .6674, -.3162, .1182),
    "mantis": (-.4416, .4416, -.5610, .5832),
    "snuff_beetle": (-.7520, .7520, -.7959, 1.0110),
    "chorister": (-.2373, .2373, -.5289, .5691),
    "heron": (-.2196, .2196, -.4895, .4589),
    "mask_gull": (-1.2317, 1.2317, -.3828, .2864),
    "bell_jelly": (-.2286, .2286, -.2286, .2286),
}


def fit_portrait():
    """Fit in portrait space before save() makes each mesh pivot-relative."""
    vertices = [v[:, :3] for _, batches in mesh.parts.values() for v, _ in batches]
    points = np.vstack(vertices)
    xmin, xmax, zmin, zmax = ENVELOPE[mesh.kind]
    height = np.ptp(points[:, 1])
    lo = V([xmin*height/points[:,0].min(), 1, zmin*height/points[:,2].min()])
    hi = V([xmax*height/points[:,0].max(), 1, zmax*height/points[:,2].max()])
    for v in vertices:
        v *= np.where(v < 0, lo, hi)
    for name, (pivot, batches) in mesh.parts.items():
        mesh.parts[name] = pivot*np.where(pivot < 0, lo, hi), batches


def side(s):
    return "l" if s < 0 else "r"


def eye(p, s, r, c=spark):
    d = norm(V([s*.71,0,1]))
    across = np.cross(Y,d)
    oval(p,r*V([1.33,1.18,.86]),"0e0c1b 32182b",m=.48,n=18,yaw=s*.62)
    lens = p+d*r*.56
    oval(lens,r*V([1,.92,.58]),"ff4911 ffbb46 ed4314" if c==spark else c,
         1.68 if c!=ink else .03,.41,n=18,yaw=s*.62)
    oval(lens+d*r*.54,r*V([.15,.61,.09]),ink,m=.68,n=10,yaw=s*.62)
    oval(lens+(d*.53+Y*.32-across*.27)*r,r*.205,bone,2.8,n=9)
    lid = [p+r*(across*t + Y*(1.03-.62*t*t+.19*s*t) + d*(.77-.48*t*t))
           for t in np.linspace(-1.25,1.25,11)]
    tube(lid,.14*r,coal,m=.29,n=7,sub=1,axis=Y)


def fur(g, colors, steps=3, length=6, width=2.12):
    """Lay tapered, overlapping locks along the local grain of the loft."""
    for j in range(1,len(g)-steps,steps):
        for k in range(rand.randrange(4),len(g[j]),4):
            p = g[j,k]
            a = norm(g[j,(k+1)%len(g[j])] - g[j,k-1])
            b = norm(g[j+steps,k]-p)
            d = norm(np.cross(a,b))
            sweep = b*u(.89,1.42)*length+d*u(.11,.28)*length+a*u(-1,1)
            w = width*u(.65,1.09)
            # Fine bifurcating ends rather than a chain of round scales.
            t = np.array([0,.28,.56,.82,1])[:,None]
            center = p+t*sweep+d*(.81*np.sin(pi*t)-.53*(1-t))
            span = w*V([.17,.79,.61,.32,.007])[:,None]
            ridge = center+d*span*.24
            rim = np.stack([center-a*span,ridge,center+a*span],axis=1)
            surface(rim,rand.choice(colors),loop=False,caps=False)
            if rand.random()<.58:
                tip = center[-1]+a*w*.47+b*u(.52,2.11)
                tube([ridge[1],ridge[3]+a*.31,tip],[.26,.21,.018],rand.choice(colors),
                     n=5,sub=1)


def stride(s, front, cat, fox, coat, colors):
    label = ("f" if front else "b")+side(s)
    w = (7.65 if front else 10.15) if cat or fox else 11.75
    z = 22 if front else -26
    step = s*(4 if cat else 6)*(1 if front else -1)
    hip = V([s*w*.78,52 if front else 54,z])
    knee = V([s*w*1.13,32 if front else 33,z+(-5 if front else 8)+step*.28])
    ankle = V([s*w*1.11,9,z+step])
    pad = ankle-Y*5.2+Z*2.37
    k = .91 if cat else 1 if fox else 1.19
    # Extend each flexible joint under its neighbour so the bent leg has
    # a continuous silhouette, even when the paw counter-rotates.
    part("leg_"+label, hip)
    thigh = tube([hip+Y*5,hip,hip+V([s*.7,-7,2]),knee+Y*5,knee,knee-Y*2.6],
                 k*V([3.3,6.3,6.83 if front else 7.8,5.6,4.23,2.32]),coat,n=18,sub=4,
                 depth=[1,1.19,1.35,1.23,1.1,1])
    fur(thigh,colors,5,5,2.04)
    if cat:
        crack(thigh,0,3,r=.16)
    part("shin_"+label,knee)
    hock = V([s*w*1.18,18,z+step*.77-(1 if front else 6.4)])
    calf = tube([knee+Y*2,knee,knee*.53+hock*.47,hock,ankle,ankle-Y*1.72],
                k*V([2.52,4.15,3.84,2.93,2.64,1.88]),coat,n=16,sub=4,depth=1.16)
    fur(calf,colors,6,3.6,1.37)
    part("paw_"+label,ankle)
    tube([ankle+Y*1.83,ankle,ankle-Y*3,pad],[1.68,2.8,3.15,3.77],coat,n=16,sub=3)
    oval(pad,(4.42,3.4,5.67),coat,n=18)
    for j in (-1,0,1):
        toe = pad+X*j*2.73+Z*(4.34-abs(j)*.64)-Y
        oval(toe,(1.89,2.48,3.44),coat,n=12,yaw=.16*j)
        tube([toe+Z*2,toe+Z*3.37-Y*.38,toe+Z*4.36-Y*1.72],
             [.72,.67,.035],"55333b bb7e58 512232",m=.43,n=8,sub=3)


def brush(cat, fox, coat, colors):
    part("trail",(0,53,-36))
    if cat:
        joint = V([-7,45,-78])
        root=tube([(0,53,-35),(0,48,-49),(-3,42,-62),joint,joint-Z*5+Y*2],
                  [4.15,5.77,8.11,11.31,7.76],"281625 5e2d27 44222a",n=26,sub=5,flutes=.078)
        for j in range(0,26,4):
            crack(root,j,3,r=.38)
        part("tail_tip",joint)
        plume=tube([joint+Z*6-Y*2,joint,(-8,58,-89),(-3,70,-93),(4,75,-101),(7,84,-98)],
                   [6.6,11.67,13.9,9,5.79,.18],"44222a 762e23 42212a 211b2a",
                   n=28,sub=5,flutes=.115,twist=1.52)
        for j in range(0,28,4):
            crack(plume,j,2,r=.52)
        for j in range(14):
            p=plume[rand.randint(4,16),j*2]
            d=V([u(-7,7),u(12,22),u(-11,2)])
            bend=X*u(-3,3)+Z*u(3,6)
            lick=tube([p,p+d*.34-bend*.43,p+d*.71+bend*.45,p+d],
                      [4.2,3.69,1.68,.04],"73302c 9b3321 361726",n=12,sub=4)
            for i in (0,6):
                tube(lick[:,i],np.linspace(.49,.025,len(lick)),"ffad23 f74311 9e2221",
                     1.44,n=5,sub=1)
            oval(p,u(.31,1.05),spark,2.13,n=6)
    else:
        joint=V([-8,30,-66])
        root=tube([(0,53,-36),(-3,45,-52),joint,joint-Y*4-Z*6],
                  [4.58,8.46,10.43,6.34],coat,n=24,sub=5)
        fur(root,colors,2,8,3.25)
        part("tail_tip",joint)
        plume=tube([joint+Y*4+Z*4,joint,(-13,20,-83),(-16,22 if fox else 11,-96),
                    (-12,35 if fox else 9,-108)], [6,10.57,9.15,5.15,.1],coat,n=24,sub=5)
        fur(plume,colors,2,9,3.42)


def quadruped(role):
    cat = role=="wickling"
    fox = role=="ink_blot"
    coat = "2d2227 433038 191722 412a2c" if cat else "291d40 523565 232149 191934"
    colors = ["291e26 4d3630","1b1823 392a34","2a2029 181828"] if cat else [
        "171537 49407f","231e46 353469","301945 59315e","2e2151 48326c"]
    # Uneven backs, narrow flanks, heavy chests.
    neck = 60 if cat else 73 if fox else 59
    body = tube([(0,neck,40),(0,neck-5,31),(0,54,21),(0,50,8),(0,49,-11),
                 (0,53,-26),(0,51,-36),(0,49,-41)],
                [11,12,13,11,9,13,10,3] if cat else
                [9,11,12,10,7.4,12,9,3] if fox else [13,17,18,16,12,16,11,4],
                coat,n=32,sub=5,depth=[1,1.13,1.37,1.41,1.25,1.12,1,1],flutes=.027)
    fur(body,colors,2,9 if not cat else 6.7,2.46)
    if cat:
        for j in [0,4,11,15,21,25]:
            crack(body,j,1,1,.207,"ec5416",1.36)
        for i in range(3,31,3):
            for j in [0,2,11,14,17,21,24,26]:
                p=body[i,j]
                lift=norm(p-V([0,50,p[2]]))
                q=p-Z*u(4,9)+lift*u(1.14,4.47)
                tube([p-lift*.45,(p+q)*.5+lift,q],[.78,.57,.032],
                     rand.choice(["341f24 8a452b","231c26 654338","201925 352936"]),.12,n=5)
    else:
        for s in both:
            for j in range(4):
                ring = 0 if s>0 else 16
                line = []
                for k in range(3,31):
                    r = ring+s*(j*2-4)
                    wave = sin(k*.52+j)
                    line.append(body[k,r]+(body[k,r+1]-body[k,r-1])*.5*wave+X*s*.27)
                tube(line,np.linspace(.22,.037,len(line)),"5b3659 725285 602950",.12,.35,n=5,sub=1)
    for s in both:
        for front in [True,False]:
            stride(s,front,cat,fox,coat,colors)
    brush(cat,fox,coat,colors)
    part("crown",(0,neck,34))
    h = V([0,neck+7,43])
    head=tube([h+Z*13,h+Z*9,h+Z,h-Z*6,h-Z*13],
              [5,12,16,14,7] if cat else [4,9.6,13.45,12,7],coat,
              n=32,sub=5,depth=1 if cat else .9)
    fur(head,colors,3,6,2.41)
    end=h+Z*(18 if cat else 30)-Y*(5 if cat else 9)
    tube([h-Y*3,h+Z*10-Y*4.61,end-Z*3,end],[10.1,8.32,5.2,3.44],coat,n=24,sub=5,depth=.69)
    oval(end,(3.63,2.57,2.37),"291421 773e38",m=.6,n=20)
    if not cat:
        tube([h-Y*7,h+Z*10-Y*10,end-Y*6.33-Z*2,end-Y*5.3+Z*.28],
             [7.2,6.53,4.6,2.54],"2f2548 603052 241b34",n=20,sub=5,depth=.44)
    for s in both:
        a=h+X*s*9.52+Y*7-Z*2
        tip=a+Y*(19 if cat or fox else 13)+X*s*4-Z*5
        tube([a-Y*5,a,a*.52+tip*.48,tip],[6,7.45,4.39,.14],coat,n=20,depth=.69,sub=5)
        feather(a+Z*5.58,tip*.94+a*.06+Z,4.33,"d0521d 73311e 38212b" if cat else "692342 211a37",
                curve=Z*1.52,e=.45 if cat else .1,depth=.38)
        eye(h+V([s*(8.72 if cat else 7.28),.64,10.34]),s,3.21 if cat else 2.08)
        oval(end+V([s*1.73,.15,1.89]),(.76,.52,.41),ink,m=.35,n=10,yaw=s*.4)
        if cat:
            oval(end+V([3.3*s,-1,-3.92]),(4.82,3.21,4.11),"221822 43292b",n=12)
            for j in range(6):
                p=h+V([s*(9+j*.92),-4+j*.97,7])
                feather(p,p+V([s*5,-4,-7]),1.47,rand.choice(colors),Y,X*s*1.47)
        feather(h+V([s*4.76,3,11.3]),h+V([s*14.42,8,6.38]),2.21,coat,Y,Z*2)
        for j in range(3):
            p=end+X*s*2-Z*3-Y*(.72+j)
            tube([p,p+V([s*10,0,0]),p+V([s*23,-4+j*3,-3])],
                 [.22,.16,.018],"aa7253" if cat else gold,.42,n=5)
        if not cat:
            tube([h+V([s*6.43,-7,11]),end+V([s*5,-3.1,-7]),end+V([s*3,-3,0])],
                 [1.16,.86,.24],"451535 e04319 ff9c26",.69,n=9,sub=5)
            for j in range(4):
                p=end+V([s*(4.11+j*.53),-2.51,-3-j*2.58])
                tube([p,p-Y*1.16,p-Y*(4.04 if j==1 else 2.46)-Z*.73],
                     [.82,.64,.04],"b9663d ffcd8e",.44,n=8,sub=3)
            for j in range(3):
                p=end+X*s*(3.22+j)-Z*(3+j*3)-Y*.84
                q=p-Y*u(12,39)
                tube([p,(p+q)*.5,q],[.77,.19,.09],"ff6814 ffcc6d",1.93,n=5)
                oval(q,(.72,1.38,.72),hot,2.23,n=7)
    fit_portrait()


def insect_leg(s,j,glass):
    c = "43306b 6ddbe0 9284e3" if glass else "21182b 452338 202333"
    z = j*(15 if glass else 25)
    a = V([s*6,41,z+2]) if glass else V([s*16,28,z+3])
    # Pair zero leads (+Z); the long rear pair braces behind the abdomen.
    part(f"leg_{1-j}"+side(s),a)
    reach = [36,46,24][j+1] if glass else [42,51,36][j+1]
    b = V([s*(reach*.55),28 if glass else 20,z+2])
    knee = V([s*(reach*.82),43+j*4 if glass else 26,z+j*13])
    ankle = V([s*reach,11 if glass else 7,z+j*20])
    toe = V([s*(reach+3),1.4,z+j*23+3])
    for i,(p,q) in enumerate(((a,b),(b,knee),(knee,ankle))):
        k = (1 if glass else 2.03)*(1.17-.17*i)
        arc = Y*1.4 if i<2 else X*s*1.23
        g=tube([p,p*.73+q*.27+arc,p*.22+q*.78+arc*.41,q],
               V([1.92,2.52,1.73,1.33])*k,c,m=.58,n=12,sub=3,axis=Z,depth=.84)
        oval(p,2.39*k,gold if glass else "361f2c 62352c 211c28",m=.63,n=12)
        tube(g[:,0],.21 if glass else .32,gilt if glass else "a55130",m=.7,n=5,sub=1)
        if i==2:
            for h in (2,4,6):
                d=g[h,0]
                tube([d,d+V([s*.68,-.96,1.12]),d+V([s*1.06,-3.4,1.82])],
                     k*V([.73,.52,.03]),"976950 542536",m=.63,n=6)
    direction=V([s,0,j*1.2])
    tube([ankle,ankle-Y*4+direction,toe,toe+direction*2.5-Y*.91],
         V([1.73,1.5,.91,.041])*(1 if glass else 1.74),
         "486797 8ce8e2 7d5fb2" if glass else "482735 8f4935 211429",m=.58,n=10,sub=4)
    oval(ankle,1.97 if glass else 2.91,gold if glass else coal,m=.63,n=10)
    if not glass:
        for t in (-1,1):
            tube([toe-direction*1.3,toe+Z*t*1.58+Y*.94,toe+direction*2+Z*t*2.68-Y*1.23],
                 [1.22,1.04,.046],"51283a b26941 23172b",m=.54,n=8,sub=3)


def beetle():
    oval((0,34,-5),(32,26,51),"28182b 392134 182236",n=28)
    dome = lathe([(29,34,44,-10),(34,38,49,-12),(50,36,47,-14),(65,28,38,-15),
                  (73,16,22,-17),(76,.8,1,-17)],
                 "4c243a 942f81 381e48 183952 427780",m=.69,n=72,sub=7)
    dome[:,:,1] += 3*np.cos(np.arange(72)*tau/72*4)*np.linspace(1,0,len(dome))[:,None]
    for i in range(0,72,9):
        crack(dome[:24],i,1,r=.22,c="ce622a",e=.68)
    for j in [0,1,3]:
        seam(dome[j],.68,"925235")
    for i in [0,36]:
        tube(dome[:,i],.68,gold,m=.62,n=6,sub=1)
    for i in range(3,72,6):
        tube(dome[4:30,i],np.linspace(.37,.02,26),"7f3052 391e43 528c91",m=.78,n=6,sub=1)
        for j in (5,8,12,16,20):
            oval(dome[j,i],u(.33,.79),"f1a253" if j==5 else "68517a",.12,.76,n=6)
    for s in both:
        for j in [-1,0,1]:
            insect_leg(s,j,False)
    part("crown",(0,35,27))
    oval((0,42,32),(29,24,24),"39182d 13223a 3b7074",m=.64,n=36)
    oval((0,32,49),(24,17,20),"171928 382336 152b3d",m=.53,n=32)
    loop(V([0,39,48]),X*23.6,Y*16-Z*4,.54,"bc7746")
    for s in both:
        eye(V([s*16,36,62]),s,4.31)
        tube([(s*12,23,57),(s*12,20,67),(s*8,22,73),(s*5,26,75)],
             [4.86,3.43,2.05,.08],"1b1c31 754335 281929",m=.7,n=14,sub=5)
        tube([(s*19,43,46),(s*24,48,52),(s*30,48,58),(s*35,52,61)],
             [1.96,1.4,.62,.18],"633541 a66533 512438",m=.56,n=9,sub=4)
    horn=tube([(0,25,58),(0,28,68),(0,33,75),(0,45,79)],
              [9,6.2,4.16,.09],"312237 754333 484452 271d30",m=.73,n=24,sub=7)
    for i in [0,4,8,12,16,20]:
        tube(horn[:,i],np.linspace(.39,.022,len(horn)),"8b4437 dba559",m=.71,n=5,sub=1)
    fit_portrait()


def sickle(s):
    base = V([s*6,46,23])
    part("claw_"+side(s),base)
    elbow = V([s*20,32,38])
    wrist = V([s*26,47,57])
    tube([base,base+V([s*6,-4,7]),elbow],[3.61,3.08,2.26],
         "423679 5fa6c2 225b90",m=.59,n=16,sub=5)
    oval(elbow,3.28,gold,m=.74,n=14)
    femur=tube([elbow,(elbow+wrist)*.5-Y*1.68,wrist],[2.31,4.82,2.35],
               "392774 a477dd 7cead3",.18,.53,n=16,sub=6,depth=.74)
    tube(femur[:,0],.39,gilt,m=.74,n=6,sub=1)
    blade=tube([wrist-Y*2,wrist+Z*4,wrist+Z*7-Y*8,wrist+Z*5-Y*16,wrist-Z*2-Y*22],
               [2.6,3.27,2.38,1.46,.05],"b47846 47afcb b8ffdf fff4bb",.29,.74,
               n=16,sub=5,depth=1.38)
    for i in (0,8):
        tube(blade[:,i],np.linspace(.54,.03,len(blade)),gold,m=.73,n=6,sub=1)
    for i in (8,11,14,17):
        p = blade[i].mean(0)
        tube([p,p-Z*3,p-Z*5+Y*1.3],[1.14,.73,.02],"a56948 f8da89",m=.66,n=8)


def mantis():
    glass = "402468 7760bd 3fc1d9 9df5e7"
    # Long tapered amethyst abdomen, cloisonne ribs and mosaic dorsal saddle.
    part("trail",(0,44,10))
    g = tube([(0,44,14),(0,49,0),(0,45,-18),(0,35,-36),(0,20,-51),(0,10,-65)],
             [9,15,20,16,9,.13],"242352 60349c b352d2 76359d 432957",
             .21,.5,n=32,sub=6,depth=1.04)
    for i in range(3,29,5):
        seam(g[i],.39,"b07343",.72)
    # First ring basis points +X, the upper surface is at index 24.
    ids = list(range(17,32))+[0]
    saddle=g[:,ids].copy()
    saddle[:,:,1]+=1.07
    saddle[:,:,0]*=1.03
    rows,cols=saddle.shape[:2]
    k=np.arange(cols)[None,:]
    t=np.linspace(0,1,rows)[:,None]
    color=palette("4858ac 8ceee9 47b3c7 a189ef",.45+.28*np.sin(k*.7+t*14))
    color[np.broadcast_to((k%5==2),color.shape[:2])]=rgb(gilt)
    surface(saddle,color,.2,.57,False,False)
    for i in [0,3,6,9,12,15]:
        tube(saddle[:,i],.48,gold,m=.73,n=6,sub=1)
    for i in range(1,rows,5):
        tube(saddle[i],.45,gold,m=.73,n=6,sub=1)
    part("body")
    oval((0,44,2),(11.7,9,20),"311e5c 435495 47b3c7",m=.56,n=24)
    neck=tube([(0,37,7),(0,45,14),(0,51,21),(0,49,30)],[9,12,9,7],glass,.19,.53,n=24,sub=5)
    for j in range(2,len(neck),3):
        seam(neck[j],.72,gold)
    for s in both:
        for j in [-1,0,1]:
            insect_leg(s,j,True)
        sickle(s)
        part("wing_l" if s<0 else "wing_r",(s*8,54,10))
        # Cambered wing in curved bands; a raised wire separates each stained cell.
        a = np.linspace(0,1,35)[:,None]
        w = np.linspace(-1,1,15)[None,:]
        r = np.sin(pi*a)**.87
        x = s*(8+37*a+10*r+4*r*w)
        y = 55+61*a+10*r*w
        z = 10-52*a-8*r+13*r*w+2.66*r*(1-w*w)
        panel = np.stack([x,y,z],-1)
        color = palette("7746b3 d580d9 339ddd 91fbeb 2197a9 f6b546 ffe297",
                        .5+.48*w+.037*np.sin(a*24)+rng_jitter(panel,.054))
        surface(panel,color,.24,.49,False,False,flip=s<0)
        for j in [0,2,6,10,14]:
            tube(panel[:,j],.84 if j in [0,14] else .41,gold,m=.74,n=6,sub=1)
        for j in range(3,30,4):
            tube([panel[j+abs(h-7)//2,h] for h in range(15)],.31,gold,m=.69,n=5,sub=1)
        for j in range(6,32,4):
            oval(panel[j,10],.68,gilt,.39,.76,n=6)
    part("crown",(0,49,27))
    skull=tube([(0,51,26),(0,51,34),(0,47,43),(0,42,52)],
               [7,14,10,.21],glass,.19,.53,n=26,sub=5,depth=.7)
    seam(skull[2],.69,gold)
    for s in both:
        oval((s*9,51,40),(5.78,4.48,5.18),gold,m=.71)
        oval((s*9.55,51,41.3),(5.18,3.93,4.64),"401076 961ec5 281353",.41,.59)
        oval((s*10,51,45),(.96,3.2,1.15),ink)
        oval((s*11,52,44.8),.92,bone,1.01)
        tube([(s*7,54,32),(s*11,60,42),(s*15,61,53),(s*19,59,63),(s*18,62,68)],
             [1.83,1.32,.91,.51,.05],"3098a9 96ecd9 f8ce72",.27,.71,n=10,sub=4)
        feather((s*5,47,37),(s*8,35,57),3,"85ead4 683f9e",Y,Z*3,m=.62,depth=.53)
    fit_portrait()


def rng_jitter(panel, amount):
    return np.array([[u(-amount,amount) for _ in row] for row in panel])


def moth(role):
    loom = role=="loom_moth"
    burning = role=="husk_moth"
    dark = role=="ink_moth"
    small = role=="moth_small"
    cloth = ("271b3d 443478 402463 25152e" if dark else
             "482b4e 875496 efbc84 8a5779 f0b960" if loom else
             "301b41 825297 c684be 7951a0 3e224c")
    trim = "985533" if dark else gold if loom else "eab995"
    fluff = "4d2c4b d99850 e6b963" if loom else "251732 503052 996977"
    body=tube([(0,13,5),(0,8,4),(0,1,1),(0,-8,-3),(0,-12,-5)],
              [3,6,7,5.2,2.3],fluff,n=20,sub=4)
    fur(body,[fluff,"2d1b39 795067"],3,4,1.47)
    part("trail",(0,-6,-2))
    abdomen=tube([(0,-4,-1),(0,-10,-4),(0,-19,-8),(0,-27,-12),(0,-34,-15)],
                 [3.6,5.12,3.84,2.37,.14],fluff,n=18,sub=4)
    for j in [4,7,10,13]:
        seam(abdomen[j],.26,trim)
    part("body")
    if dark:
        oval((0,1,8),(4.45,7,2.72),gold,m=.73)
        flames((0,-3,10),10)
    part("crown",(0,9,4))
    oval((0,11,5),(5.56,5.72,5.13),fluff,n=20)
    tube([(0,11,8),(0,8,12),(0,4,12),(0,4,9),(0,6,10)],
         [.87,.63,.41,.32,.047],trim,m=.47,n=8,sub=4)
    for s in both:
        part("crown")
        eye(V([s*3.7,11,8]),s,1.94,ink if loom else hot)
        antenna=tube([(s*1.6,13,5),(s*5,22,8),(s*14,30,9),(s*18,36,11)],
                     [.62,.76,.64,.03],trim,n=9,sub=6)
        for j in range(5,17):
            p=antenna[j].mean(0)
            feather(p,p+V([s*3.77,-.75,1])*sin(j*pi/18),.38,trim,Y)
        for j in range(3):
            p = V([s*3.5,6-j*4,5-j*1.48])
            part(f"leg_{j}"+side(s),p)
            knee = p+V([s*(4+j*1.3),1-j*2,4])
            toe = p+V([s*(2+j*2),-7-j*2,8])
            tube([p,knee,(knee+toe)*.5+Z*1.18,toe,toe+V([-s,-2,-1])],
                 [.78,.69,.41,.26,.03],trim,n=8,sub=3)
            oval(knee,.81,fluff,m=.32,n=8)
        part("wing_l" if s<0 else "wing_r",(s*4,2,0))
        for top in (False,True):
            rows, cols = (19,31) if small else (33,55)
            a = np.linspace(0,1,rows)[:,None]
            w = np.linspace(0,1,cols)[None,:]
            theta = (.045+w*.96 if top else -1.35+w*1.49)
            edge = (43+24*w+19*np.sin(w*pi*.84) if top else 38+17*np.sin(w*pi)**.77)
            if not top and dark:
                edge += 17*np.exp(-((w-.062)*16)**2)
            if top:
                edge += (10 if dark else 3)*w
            # Scalloped fringe, lifted costa and ripples between radial veins.
            ribs = np.sin(w*6*pi)**2
            edge += (3.64 if burning else 1.51)*ribs
            if not top and loom:
                edge += 5*(1-ribs)**4
            length = a*(edge-12*w**10)
            x = 4+length*np.cos(theta)
            y = 1+length*np.sin(theta)-3*a+5*a*w
            z = -a*(21 if top else 31)+6*np.sin(pi*a)+a*np.sin(6*w)*3.39+1.19*ribs*a
            if loom:
                z -= 16*a
                y += 6*a
            panel = np.stack([s*x,y,z],-1)
            grain = rng_jitter(panel,.043)
            drift = .064*np.sin(w*7+a*4)+.024*np.cos(a*47+5*w)+grain
            col = palette(cloth,a+drift)
            spot = ((a-.58+.09*np.sin(w*4))/.174)**2+((w-.46)/.35)**2
            if not (loom or dark):
                moss = palette("cdae79 98a052 684174",spot*.57+drift)
                blend = np.clip(1.48-spot+grain*5,0,1)[...,None]
                col = col*(1-blend)+moss*blend
            if loom:
                col[np.abs(spot-.94)<.17] = rgb(gold)
            col *= (.91+.11*ribs+.06*np.sin(a*58+w*16))[...,None]
            col[(a>.84)&(a<.92)&(ribs>.76)] = rgb("9f6533" if dark else "edc490")
            surface(panel,col,.126,.23,False,False,flip=s>0)
            tube(panel[-1],.46,spark if burning else trim,1.73 if burning else .19,.62,n=6,sub=1)
            for j in np.linspace(0,cols-1,7,dtype=int):
                thickness = .79 if j in [0,cols-1] else .36
                tube(panel[:,j],np.linspace(thickness,.082,rows),trim,.11,.53,n=5,sub=1)
                if not small and j<cols-1:
                    branch=[panel[i,j+round(4*(i-17)/15)] for i in range(17,rows)]
                    tube(branch,np.linspace(.19,.027,len(branch)),trim,.09,.46,n=5,sub=1)
                if burning:
                    crack(panel,j,rows-7,r=.32)
            if loom:
                p=panel[18,24]
                for k in [1,2,3]:
                    loop(p,(X*s-Z*.46)*k*2,Y*k*1.54,.34,gold,.26)
                oval(p,(3,2.29,2.44),gilt,.47,.59)
                for j in range(4,cols-3,9):
                    ring=panel[24,j]
                    loop(ring,X*1.48,Y*1.64,.28,gold,.24,steps=10)
            if dark:
                for j in ([15,33] if top else [24]):
                    p=panel[19,j]
                    oval(p,(2.62,2.15,2.36),gold,.19,.73)
                    flames(p+Z*1.65,7)
    fit_portrait()
