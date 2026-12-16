"""Wardrobe, faces and hands. All measurements are in hundredths of a figure."""
from cast_mesh import *
from cast_hands import arm, hand, joint


def seam(ring, r=.17, c=gold, m=.4):
    tube(np.vstack([ring, ring[0]]), r, c, m=m, n=5, sub=1, axis=Y)


def crack(grid, i, start=0, step=1, r=.13, c=spark, e=1.8):
    # A branching thread of incandescent coal, laid on the actual curved envelope.
    path = []
    for row in grid[start::step]:
        i = (i+rand.choice([-1, 0, 0, 1])) % len(row)
        path.append(row[i])
    if len(path) > 2:
        tube(path, np.linspace(r, .025, len(path)), c, e, n=5, sub=1)
        for p in path[1::4]:
            oval(p, r*1.34, hot, e, n=5)


def shoe(s, c, sock, bare=False, wraps=False, offset=0, boots_only=False):
    p = V([s*4.5, 0, offset])
    if boots_only:
        tube([p+Y*2,p+Y*6,p+Y*11.5],[2.43,2.34,2.58],c,n=16)
    else:
        tube([p+Y*2, p+Y*6, p+Y*11, p+Y*20, p+Y*29+Z*2, p+Y*49],
             [2.4, 2.15, 2.36, 3.1, 2.78, 3.35], sock, n=14, sub=3)
    toe = p+Y*1.85+Z*4+X*s*.8
    oval(toe, (3.05, 1.66, 6.35), c, yaw=s*.14, tilt=.076)
    oval(p+Y*2.6+Z, (2.72, 2.55, 3.75), c, tilt=.22)
    if bare:
        for j in range(5):
            oval(toe+V([s*(j-1.35), -.81, 5.47-j*.32]), (.73-j*.055, .81, 1.3), c, n=8)
    else:
        oval(toe-Y*1.24, (3.19, .68, 6.8), "20182a 4a3341", yaw=s*.14)
        oval(p+Y*.75, (2.87,.86,2.92), "332431")
        for j in range(6 if wraps else 2):
            loop(p+Y*(4.3+j*1.28), X*2.37+Y*sin(j*2)*.62, Z*2.47-Y*.4,
                 .29, "baab98" if wraps else c, m=.12, steps=14)
        for j in range(3):
            tube([toe+V([i, 2.12-.15*j-.23*i*i, j-1]) for i in range(-2,3)],
                 .22, "bcab97" if wraps else "af875d", n=5)
        if not wraps:
            oval(toe+Y*2.04, (.87,.31,.89), gold, m=.74, n=8)


def face(y, z, scale, role, skin, hair=None):
    """Tapered jaw, projected bridge, eyelids and swept locks around a bun."""
    def at(x, h, d):
        return V([0,y,z])+V([x,h,d])*scale
    def ball(p, r, c, **kw):
        return oval(at(*p), V(r)*scale, c, **kw)
    def line(points, radii, c, **kw):
        return tube([at(*p) for p in points], V(radii)*scale, c, **kw)
    old = role == "maren"
    mask = role in ("registrar", "verger", "ivo", "salt_mannequin")
    blank = mask or role == "cinder"
    sad = role in ("borrower","draft_daughter","auditor")
    closed = role in ("rehearsal","draft_daughter")
    child = role in ("borrower","draft_daughter")
    nose = .86 if child else 1.08 if old else 1
    part("crown", at(0,-5,-1))
    profile = spline([(-7.47,.43,.83,3.43),(-7.19,1.64,2.14,3.16),(-6.51,2.63,3.46,2.35),
                      (-5.13,3.94,4.88,1.19),(-3.57,4.61,5.77,.53),(-2.1,5.14,6.19,.31),
                      (.35,5.53,6.54,-.23),(3.3,5.21,6.17,-.63),(5.62,3.45,4.26,-.74),
                      (6.39,1.94,2.59,-.68),(6.66,.31,.42,-.6)],6)
    if child:
        # A shorter lower face with a rounded cheek, a little less chin.
        profile[:,1] *= 1+.082*np.exp(-((profile[:,0]+4.12)/2.42)**2)
    elif role=="auditor":
        profile[:,1] *= 1-.062*np.exp(-((profile[:,0]+3.8)/1.61)**2)
    h, rx, rz, center = profile.T[:,:,None]
    # Concentrate samples at the front plane of the head, around the lids,
    # alar cartilage and mouth. Reuse the relief function for attached details.
    t = np.linspace(-pi,pi,121 if not blank else 73)[:-1]
    t -= .62*np.sin(t)
    x = rx*np.sin(t)
    def form(x,h):
        a = np.abs(x)
        def pad(mid,level,width,height):
            return np.exp(-((a-mid)/width)**2-((h-level)/height)**2)
        if blank and role!="ivo":
            return x*0
        cheek = .39*pad(2.86,-2.2,1.42,.94) + .25*pad(1.94,.02,1.69,.46)
        if child:
            cheek += .27*pad(2.73,-3.31,1.12,1.25)
        socket = -.4*pad(2.16,-1.02,1.39,.76)
        bridge = .68*pad(0,-1.84,.58,1.7)+1.19*pad(0,-2.98,.72,.54)
        ala = .58*pad(.69,-3.16,.43,.36)-.16*pad(.53,-3.47,.29,.16)
        lips = .29*pad(.04,-4.51,1.62,.79)+.15*pad(.31,-4,.18,.48)
        chin = .36*pad(.06,-6.37,1.54,.6)-.14*pad(0,-5.73,1.51,.26)
        return cheek+socket+nose*(bridge+ala)+lips+chin
    def front(x,h):
        r, depth, offset = [np.interp(h,profile[:,0],col) for col in profile.T[1:]]
        return offset+depth*np.sqrt(np.maximum(0,1-(x/r)**2))+form(x,h)
    def trace(points, radii, color, lift=.018, **kw):
        line([(a,b,front(a,b)+lift) for a,b in points],radii,color,**kw)
    relief = form(x,h)
    d = center+rz*np.cos(t)+np.where(np.cos(t)>0,relief,0)
    hue = palette(skin,np.clip((h+7.5)/14.1,0,1))
    if not blank:
        eye = np.exp(-((abs(x)-2.18)/1.6)**2-((h+1.16)/.98)**2)
        flush = np.exp(-((abs(x)-2.84)/1.56)**2-((h+2.76)/1.04)**2)
        blush = flush[...,None]*[.024,.133,.093]+eye[...,None]*[.28,.36,.33]
        hue = hue*(1-blush*(np.cos(t)>0)[...,None])
    base = surface(V([0,y,z])+np.stack(np.broadcast_arrays(x,h,d),-1)*scale,hue)
    if role == "cinder":
        for i in [21,45,60]:
            crack(base, i, 4, 1, .095, "ee4b12", 1.2)
        line([(0,6,-.25),(0,8,.2),(.42,9.25,1.25),(.8,9,2.76),(.9,8.26,3.1)],
             [.94,.74,.55,.47,.064], "241d24 513735 261722", n=12, sub=4)
    if role in ("registrar","ivo","rehearsal","auditor"):
        crack(base, len(t)//2+9, 2, 1, .065, "8e3428" if role != "ivo" else hot, .06 if role != "ivo" else 2.2)
    if role == "registrar":
        ball((1.9,-1.5,6.12), (1.61,1.61,.81), gold, m=.88)
        ball((1.94,-1.47,6.49), (1.22,1.22,.73), hot, e=1.8)
    for s in both:
        if not mask:
            ball((s*5.17,-1,-.52), (.77,1.57,1.03), skin, tilt=-.28,n=20)
            ball((s*5.72,-1,-.26), (.24,.99,.59), "915957" if role!="cinder" else ink)
            line([(s*5.72,-1.94,.05),(s*5.95,-1.4,-.43),(s*5.97,-.6,-.61),
                  (s*5.81,-.28,-.22),(s*5.87,-.67,.03)], [.1,.15,.12,.13,.067],skin,sub=4)
        if role == "cinder":
            ball((s*2.38,-1.16,5.57), (1.15,1.1,.48), "491d19", yaw=s*.39)
            ball((s*2.43,-1.18,5.92), (.58,.67,.36), spark, e=3.4)
            ball((s*2.54,-1.14,6.18), (.27,.38,.17), hot, e=4)
        if role == "ivo":
            slit = [(s*i,-1.23+.17*(i-1)) for i in np.linspace(.98,3.67,8)]
            trace(slit,[.04,.19,.26,.28,.24,.17,.1,.012],ink,depth=.51)
            trace([(x,h-.14) for x,h in slit[1:-1]],[.018,.064,.085,.063,.043,.01],spark,.16,e=1.2)
        if not blank:
            # Paint the iris inside an almond-shaped corneal patch, never on
            # a sphere protruding through the lids. Lashes follow its rim.
            u1 = np.linspace(-1,1,35)
            xx = s*(2.16+u1*(1.14 if child else 1.07))
            arch = (1-u1*u1)**.86
            lower = -1.16+.06*u1-.23*arch
            upper = lower if closed else -1.16+.06*u1+(.224 if old else .362)*arch
            if not closed:
                v1 = np.linspace(0,1,13)[:,None]
                yy = lower+v1*(upper-lower)
                zz = front(xx,yy)+.045+.145*arch+.064*arch*np.sin(pi*v1)
                eye = np.stack(np.broadcast_arrays(xx,yy,zz),-1)
                r = np.hypot(xx-s*2.1,yy+1.12)
                dye = palette("190f1a 231927 674438 936247 291824 c09486 e1cbbb",
                              np.interp(r,[0,.148,.22,.309,.36,.391,.47],np.linspace(0,1,7)))
                surface(V([0,y,z])+eye*scale,dye,m=.23,loop=False,caps=False,flip=s<0)
                ball((s*2.1-.087,-1.039,front(s*2.1-.087,-1.039)+.267),.061,bone,e=.49,n=8)
                line(list(zip(xx,lower,zz[0])),.026+.059*arch,"a97468",n=7,sub=1)
            edge = front(xx,upper)+.048+(.036 if closed else .145)*arch
            line(list(zip(xx,upper,edge)),.012+.076*arch,"442632",n=8,sub=1)
            trace(zip(xx,upper+.305*arch),.008+.039*arch,"895753",n=6,sub=1)
            trace([(s*.94,.44 if sad else -.32),(s*1.57,.16 if sad else -.092),
                   (s*2.36,.04),(s*3.17,-.17),(s*3.82,-.52)],
                  [.082,.171,.159,.096,.01],"685255" if old else "553844",sub=3)
            if old:
                for j in range(3):
                    trace([(s*i,-1.59-.23*j-.3*sin(i-1.2)) for i in np.linspace(1.3+j*.42,3.9,7)],
                          [.01,.042,.053,.049,.042,.034,.006],"9f6c5a",n=5)
                trace([(s*.87,-3.3),(s*1.48,-3.91),(s*1.78,-4.58),(s*1.9,-5.53)],
                      [.018,.064,.053,.01],"925f52")
            if role=="draft_daughter":
                trace([(s*2,-1.47),(s*2.46,-2.04),(s*2.45,-2.51),(s*2.28,-4.3)],
                      [.08,.23,.37,.07],gold,e=.46)
            trace([(s*.31,-3.48),(s*.53,-3.44),(s*.73,-3.39),(s*.88,-3.29)],
                  [.031,.092,.069,.012],"673e3c",.052)
    if role=="ivo":
        trace([(i,-4.94+.12*i*i) for i in np.linspace(-1.97,1.97,11)],
              [.02,.067,.099,.112,.13,.14,.122,.102,.08,.042,.009],hot,e=1.5)
    if not blank:
        if role=="draft_daughter":
            ball((0,-5.24,5.89), (1.66,1.67,.64), "812b47", tilt=.26,n=26)
            ball((0,-5.26,6.14), (1.48,1.47,.56), "250f25", tilt=.26,n=26)
            ball((0,-6.21,6.17), (1.08,.32,.24), "9c4762",n=20)
        else:
            x = np.linspace(-1.43,1.43,27)
            curve = 1-(x/1.43)**2
            mid = -4.85-.136*x*x+.055*np.sin(x*3.1)**2+.036*x
            cupid = .087*np.exp(-((abs(x)-.39)/.31)**2)
            h = mid+np.stack([-.31*curve,-.17*curve,curve*0,.12*curve,.19*curve+cupid])
            d = front(x,h)+curve*V([[0],[.211],[.118],[.201],[0]])
            lips = np.stack(np.broadcast_arrays(x,h,d),-1)
            surface(V([0,y,z])+lips*scale,"a2635b ca8575 6a3739 9f5650 b77668",loop=False,caps=False)
            line(list(zip(x,mid,d[2]+.022)),.013+.041*curve,"592f32",n=6,sub=1)
        if old:
            for j in range(3):
                trace([(i,.89+j*.51+.13*cos(i*1.51)) for i in np.linspace(-3,3,11)],
                      .025,"bc9076",n=5,sub=1)
    if not hair:
        return
    # Root every strand in a continuous scalp shell. The swept part follows
    # the temples down to the ears, with flyaways converging at the nape.
    a = np.arange(96)*tau/96
    v = np.linspace(0,1,32)[:,None]
    edge = 3.65*np.cos(a)-.52*np.exp(-((np.sin(a)+.13)/.27)**2)+.11*np.sin(7*a)
    h = edge+(6.66-edge)*np.sin(v*pi*.5)
    rx,rz,cz = [np.interp(h,profile[:,0],col) for col in profile.T[1:]]
    wave = .56*np.cos(17*a-v*12)+.38*np.sin(25*a+v*11)+.19*np.cos(34*a+v*9)
    k = .977+.165*np.minimum(1,v*17)+.025*wave
    height = h+.96*v+.087*wave*np.sin(pi*v)
    head = np.stack([rx*np.sin(a)*k,height,cz+rz*np.cos(a)*k-.44*v],-1)
    head[-1,:,0] *= .07
    head[-1,:,2] = -1.04+.07*(head[-1,:,2]+1.04)
    surface(V([0,y,z])+head*scale,palette(hair,.21+.47*v+.155*wave),caps=False)
    ball((0,-.23,-4.82),(5.12,4.91,3.46),hair,n=24)
    ball((0,1.19,-8.11),(3.5,3.42,2.63),hair,n=22)
    for s in both:
        for j in range(12):
            path = []
            for i in range(17):
                f = i/16
                row = round(1+(j*1.76+2.2*sin(f*pi*2+j*.23))*(1-.34*f)+4.3*f)
                col = round(-2+s*(42*f+max(0,7-j)*1.69*(1-f)))
                path.append(head[max(row,0),col])
            path += [V([s*1.8,1.4,-8.23])]
            r = .036+(.17+.095*cos(j*2.4))*np.sin(np.linspace(0,pi,len(path)))
            line(path,r,hair,n=7,sub=1)
            line([p+norm(p)*r1*.83 for p,r1 in zip(path,r)],r*.19,
                 hair.split()[-1],n=5,sub=1)
        for j in range(3):
            line([(s*4.2,2.45,3.7),(s*(5.47+.12*j),1.2,1.5),(s*(5.53+.18*j),-.65,1.23),
                  (s*(5.1+.25*j),-1.75-.52*j,.62)], [.015,.124,.093,.012],hair,n=7,sub=5)
        for j in range(5):
            a = .39*j-1.1
            line([(s*2,2,-6),(s*3.33,1+2*sin(a),-8),
                  (s*1.81,1+3*sin(a),-8-2.4*cos(a)),(0,1+2*sin(a+.45),-10.33)],
                 [.75,.71,.58,.28], hair,sub=4)


def cinder():
    soot = "1c1822 443239 231e28 503539"
    ash = "1a1721 48323a 2d2631 443337 211f29"
    # Closed, opaque coal felt over leggings. The glow is pigment, never alpha.
    lathe([(69,6,4,0),(74,4.3,3.7,0),(76,3.01,2.85,.56),(83,3.37,3.17,2.27)],
          soot,n=32,sub=4)
    grid = lathe([(33,9.6,6.5,0),(34,9.57,6.47,0),(43,8.59,5.84,0),(50,7.39,5.6,0),
                  (54,6.26,4.95,-.5),(63,7.13,5.55,-.44),(70,8.45,5.28,.1),
                  (73,7,4.5,0),(75,4.21,3.83,.34),(77,4.29,3.85,.68)],
                 ash, n=48, folds=.056, sub=4)
    for i in [0,4,12,20,28,33,40,46]:
        crack(grid, i, rand.randint(1,12), 1, u(.09,.23))
    for i in [0,3,15,17,-1]:
        seam(grid[i],.16,"7d4b3c",.1)
    oval((.9,67,5.46), (.86,1.12,.47), spark, 2)
    for s in both:
        p = s*3.31
        joint("leg",s,(s*2.87,45,0))
        leg = tube([(s*2.87,45,0),(p,39,-.24),(p*1.19,31,.24),(p*1.17,24,1.9),
                    (p*1.15,19,.03),(p*1.13,9,-1.21),(p*1.25,3,.43)],
                   [3.28,3.32,2.81,2.44,2.62,1.71,1.92],soot,n=16,sub=5)
        for i in [1,6,12]:
            crack(leg,i,2,r=.124)
        foot = V([p*1.25,2,2.18])
        oval(foot,(2.47,1.94,5),soot,tilt=.18)
        for j in range(5):
            oval(foot+V([s*(j-1.87)*.85,-1,4.18-.21*j]),(.62,.71,1.25),soot,n=7)
        w = V([s*11.22,42,3.8])
        upper, fore = arm(s,(s*7.91,70.67,0),(s*10.45,55.5,-.96),w,soot,ash,.81,"714439",True)
        for g,segment,start in [(upper,"arm",16),(fore,"fore",2)]:
            joint(segment,s,O)
            for i in [1,10,18]:
                crack(g,i,start,r=.088)
        hand(w,s,soot,-Y+.12*Z,Z-.52*s*X,.89,nails=False)
        oval(w+V([1.13*s,-2.41,.98]),.233,spark,2)
    face(89,3.08,1.29,"cinder",soot)


def brooch(p, a, b, size):
    """Miniature articulated-wing brass moth pins on Maren's coat."""
    d = norm(np.cross(a,b))
    for s in both:
        for j in [0,1]:
            q = p+size*(s*a*(1.21-.42*j)+b*(.71-j*1.24)+d*.56)
            feather(p,q,size*(.39-j*.059),"735235 eac47a b69761",b,d*size*.12,m=.74)
            oval(p*.3+q*.7+d*.172*size,.145*size,gilt,.27,.72,n=6)
            if not j:
                tube([p+d*.17,(p+q)*.5+d*.2*size,q],size*.047,"67402f",n=5,sub=1)
        tube([p,p+size*b*.42,p+size*(b*.79+s*a*.28+d*.13)],size*.042,gilt,m=.57,n=5)
    tube([p-b*.63*size,p,p+b*size*.47],V([.05,.18,.15])*size,"503136 fcd382",m=.8,n=6)


def robe(rows, color, torn=False, trim=gold, pins=False, cape=False, depth=.072, collar=False):
    n = 72
    a = spline(rows,3)
    t = np.arange(n)*tau/n
    v = np.linspace(0,1,len(a))[:,None]
    folds = np.cos(t*12+v*1.95+.42*np.cos(t*5-v*4))
    r = 1+depth*(1-v*.76)*(folds+.41*np.sin(t*7+v*3))
    if not collar:
        # Stretched fabric at the waist, falling into wider folds at the skirt.
        bias = np.sin(t*3+v*8)*.7+np.cos(t*5+v*3)
        r += .034*np.sin(40*v+bias*1.47)*np.exp(-((v-.53)/.112)**2)
    x = a[:,1:2]*np.sin(t)*r
    z = a[:,2:3]*np.cos(t)*r+a[:,3:4]
    y = a[:,:1] + (.4*np.sin(t*7)+.46*np.cos(t*2))*(1-v)**3
    if torn:
        y += (1-v)**3*(2.8*np.sin(9*t)+1.77*np.cos(21*t)+1.37*np.sin(33*t))
    if cape:
        y += (1-v)**2*20*np.exp(-8*(1-np.cos(t)))
    if collar:
        y -= (v**1.34)*6.26*np.exp(-3.36*(1-np.cos(t)))
        z -= .67*v*np.cos(t)
    col = palette(color,v+.034*np.sin(t*11+v*3)+.047*np.sin(t*4-v*5))
    col *= 1+folds[...,None]*.116
    g = surface(np.stack([x,y,z],-1),col,caps=False)
    seam(g[0],.176,trim)
    seam(g[-1],.17,trim)
    if collar:
        seam(g[-2],.074,trim)
        return g
    for i in ([1,-1,12,-12,36] if not pins else [0,2,35]):
        tube(g[:,i],.129,trim,m=.39,n=5,sub=1)
    if pins:
        # Each front panel and the centre back get their own staggered pattern.
        # No double pins in the same patch, or jewellery hidden under the arms.
        for j in range(40):
            tier = j//8
            row = 2+tier*4+rand.randrange(3)
            i = (j*9+4+(tier%2)*3+rand.randrange(-2,3))%n
            if tier>1 and (14<i<22 or 50<i<58):
                continue
            a1 = norm(g[row,(i+1)%n]-g[row,i-1])
            b1 = norm(g[row+1,i]-g[row-1,i])
            tilt = u(-.74,.74)
            brooch(g[row,i],a1*cos(tilt)+b1*sin(tilt),b1*cos(tilt)-a1*sin(tilt),u(1.29,2.52))
    return g


def child(draft):
    skin = "8f6672 c09385 e3ba9e" if draft else "d1a395 fbe1c4 e8c8b2"
    dress = "552447 a74968 eeb14b 7a4566 53334f 946976" if draft else "a87540 ffe392 dfb85f fdebaf"
    for s in both:
        joint("leg",s,(s*4.5,49,s*1.7))
        shoe(s,skin,skin,True,offset=s*1.7)
        w = V([s*12.79,44.6+.38*s,4.1+s])
        arm(s,(s*8.2,71.2,0),(s*11.57,57,-.73),w,skin,dress if draft else None,.81,"cc9865",True)
        hand(w,s,skin,-Y+.13*Z,Z-.61*s*X,.86)
    part("body")
    robe([(22,14,11,0),(26,13.86,10.87,0),(42,10.47,8.69,0),
          (58,8.3,6.32,.4),(66,8.66,6,.4),(72,8,4,0),(74,4.76,4,0)],
         dress,draft,"e2b977",depth=.095)
    tube([(0,71,0),(0,75,.14),(0,83,1.9)],[4.47,3.46,3.96],skin,n=28,sub=4)
    for j in range(3):
        loop(V([0,64+j*.53,.37]), X*8.92, Z*6.42, .24,"b48353",m=.16,steps=46)
    for s in both:
        tube([(s*3.2,74,3.1),(s*5.41,73.7,2.3),(s*7.56,72.8,.71),
              (s*6.3,72.6,-2.9),(s*3.4,73,-3.4)], [1,1.6,1.58,1.34,1.02],
             dress,axis=Y,depth=.67,n=18,sub=4)
    face(89,3,1.46,"draft_daughter" if draft else "borrower",skin,
         "321f36 753c57 503341" if draft else "554038 87634a c0996b")


def bell(p, k):
    tube([p+Y*k*j for j in [0,.43,1.75,3.24,3.56]],V([2,1.72,1.29,1,.34])*k,
         "eec06b 986037 c99b56 fdd980",m=.71,n=16)
    loop(p,X*2*k,Z*2*k,.19*k,gilt)
    oval(p-Y*.24*k,k*.57,gold,m=.8)


def lantern(p=O, scale=1):
    for j,r in [(0,3.41),(.7,3.84),(1,3.65),(9,3.26),(9.45,3.57),(10,2.73),(10.62,1.55)]:
        oval(p+Y*j*scale,V([r,.58,r])*scale,"302437 926242 302636",m=.73)
    oval(p+Y*4.88*scale,V([4.49,5,4.49])*scale,"fca943 6cebdc 2c9eac",.96,.39,n=24)
    for j in range(6):
        a = tau*j/6
        d = X*cos(a)+Z*sin(a)
        tube([p+scale*(Y*h+d*r) for h,r in [(1,3.52),(3,4.34),(5,4.55),(7,4.19),(9,3.22)]],
             scale*.124,gold,m=.74)
    for j in range(3):
        loop(p+Y*(11.6+j*1.67)*scale,(X if j%2==0 else Z)*scale*.78,Y*1.25*scale,.189*scale,gold)


def folio():
    """Both halves are one solid prop; the negative-X hand drives it."""
    def leaf(s,x,z,h=0):
        return V([s*x,65.36+(20-z)*.55+x*.21-.44*sin(.42*x)+h,z])
    for s in both:
        leaves = []
        for j in range(6):
            edge = 12 if not j else 11.63-.047*j
            page = np.array([[leaf(s,x,z,j*.27) for x in [0,1,2.5,4,6,8,10,edge]]
                             for z in [23.7,21,18,15,12.5,10.5]])
            leaves.append(page)
            surface(page,"402437 723937" if not j else "be844e f9dfaa",.09,loop=False,caps=False,flip=s<0)
            if not j:
                for path in [page[-1],page[:, -1],page[0]]:
                    tube(path,.16,gold,m=.68,n=8,sub=1,axis=Y)
        stack = np.array(leaves)
        for rim in [stack[:,0],stack[:,-1],stack[:,:,-1]]:
            surface(rim,"4d2730 b37b46 f2d395 b5824d f9dfaa",loop=False,caps=False)
        for j in range(8):
            tube([leaf(s,x,12+j*1.22,1.41) for x in [1,3,5,8,10-.74*(j%3)]],
                 .073,"804431",n=5,axis=Y)
    tube([leaf(1,0,z,.38) for z in [23.7,16,10.5]],.79,"4d2730 915341",n=18)


def adult(role):
    maren = role=="maren"
    verger = role=="verger"
    quill = role=="quill_librarian"
    registrar = role=="registrar"
    book = quill or registrar
    keeper = role in ("ivo","rehearsal")
    wrapped = role=="ivo"
    pale = "bf9782 e1b797 f2d3ab" if maren else "c5aa99 f3ddc6 e5c9ae"
    if keeper:
        cloth = "513460 839344 655289 442959 56386c"
    elif maren:
        cloth = "362238 4e324e 63405a 744d65 51374a"
    elif verger:
        cloth = "28353d 356165 234453 3d6769"
    elif quill:
        cloth = "a7614b 584795 302e68 4e4a9e 847db5"
    else:
        cloth = "a94b63 422039 2c1c35 3f273e"
    for s in both:
        joint("leg",s,(s*4.5,49,1.2*s))
        shoe(s,"8c776c" if wrapped else "2b1c26 493643 735344",
             "54334d" if maren else "2d2335",wraps=wrapped,offset=1.2*s)
    part("body")
    tube([(0,72,0),(0,79,.6),(0,83,1.48),(0,89,4)],[6.7,4.26,3.45,3.89],
         pale if maren or verger else cloth,n=32,sub=4)
    hem = 17 if maren else 14 if verger else 8
    width = 15.8 if maren else 18 if verger else 23 if keeper else 19 if quill else 15
    coat = robe([(hem,width,width*.77,-1.5),(hem+1,width*.99,width*.77,-1.5),
          (28,width*.85,width*.66,-1.23),(46,12.41,9.3,-.76),(60,10.84,8,0),
          (69,12.17,8.78,.41),(75,12.8,7.68,.23),(79,10.53,6.23,.38),(81,5.15,5.37,.8)],
         cloth,keeper or quill,"c9995a" if not verger else "927357",maren,keeper,.042 if maren else .078)
    # Standing collar and lapels frame the neck from behind, too.
    collar = robe([(76,11.7,7.37,.33),(79,9.35,7.08,.4),(81,7.1,6.22,.72),
                   (85,7.64,7.06,.72)],cloth,trim="c39862",depth=.035,collar=True)
    lathe([(77,6.64,6.53,.31),(80,5.72,5.72,.71),(81.2,4.98,4.99,.94),
           (82.7,4.14,4.22,1.34)],"271d30 4b3543 36243b",n=40,sub=4,folds=.031)
    for s in both:
        part("body")
        # Roll each lapel forward along the edge so the facing and piping
        # stay clear of the chest, including on the taller coat variants.
        edges = np.array([[collar[-1,s*10],collar[-1,s*6]],
                          [(s*9.14,78.6,5.53),(s*4.13,78.6,7.06)],
                          [(s*6.46,76.4,7.43),(s*3.12,76.4,8.14)],
                          [(s*7.58,76.04,6.88),(s*3,76.04,8.39)],
                          [(s*5.24,71.7,8.95),(s*2.17,71.7,9.53)],
                          [(s*2.3,66.6,9.5),(s*.89,66.6,9.47)],
                          [(s*.36,62,8.7),(s*.06,62,8.69)]])
        v = np.linspace(0,1,9)[None,:,None]
        fold = edges[:,0:1]*(1-v)+edges[:,1:2]*v+Z*np.sin(v*pi)*.48
        surface(fold,palette(cloth,.59+.34*v[...,0]),loop=False,caps=False,flip=s<0)
        for i in [0,-1]:
            tube(fold[:,i],.119,"be945d",m=.66,n=7,sub=1)
        sh = V([s*11.76,75.5,.31])
        el = V([s*14.64,58.18,-1.18])
        grip = keeper and s<0
        skin = "584077 9585bc 736391" if quill else pale
        weight = 1.2 if maren or verger else 1.01
        if maren or verger:
            el += V([s*.69,.51,-.82])
            w = V([s*9.79,51.65+s*1.14,10.68])
            direction, radial = V([-.87*s,-.58,.31]), Y+.11*Z
        elif book:
            el += V([s*.39,1.16,3.9])
            w = V([s*11.65,66.37,15.61])
            direction, radial = V([-.59*s,-.34,1]), s*X+.62*Z
        else:
            if keeper:
                el += V([s*1.23,.53,3.69])
            w = V([s*(18.14 if keeper else 15.33),44.47+.4*s,10.38 if keeper else 5.6])
            direction, radial = -Y+.13*Z, Z-(.12 if grip else .71 if keeper else .61)*s*X
        upper, lower = arm(s,sh,el,w,skin,cloth,weight,"bb8458" if not keeper else "b99c63")
        if maren:
            for segment,grid,i,j in [("fore",lower,14,26 if s>0 else 16),
                                     ("arm",upper,14,2 if s>0 else 12)]:
                joint(segment,s,O)
                a = norm(grid[i,j+1]-grid[i,j-1])
                b = norm(grid[i+1,j]-grid[i-1,j])
                brooch(grid[i,j],a,b,1.68)
            part("body")
            tube([(s*6.4,51,8.73),(s*9.4,45,6.76),(s*12.39,48,3.1)],
                 [.22,.46,.22],"482c37 b88e58 6b4235",m=.3)
        hold = hand(w,s,skin,direction,radial,pose="support" if book else "grip" if grip else "rest",
                    nails=not quill,maren=maren)
        if grip:
            lantern(hold-Y*16.03,1.06)
            tube([hold+Z*i-Y*(.58+.096*i*i) for i in [-3,-2,0,2,3]],
                 .236,gold,m=.8,n=10)
        if book and s<0:
            folio()
        part("body")
        if keeper or quill:
            for j in range(5):
                a = 1.24+j*.44
                p = V([s*6*sin(a),80,1+6*cos(a)])
                q = V([s*(18+j*.96)*sin(a),48+sin(3*j)*9,-1+14*cos(a)])
                feather(p,q,5.14,cloth,V([s*cos(a),0,-sin(a)]),V([s*4*sin(a),3,4*cos(a)]))
                tube([p,(p+q)*.5+V([s*4.54*sin(a),3,4.54*cos(a)]),q],.13,gold,m=.6,n=5)
    for j in range(7):
        h = 69-j*4.77
        p = V([.86,h,np.interp(h,coat[:,1,1],coat[:,1,2])])
        oval(p+Z*.085,(.53,.53,.28),"744027 d69250",m=.67,n=12)
        loop(p+Z*.254,X*.389,Y*.389,.067,gilt,steps=12)
        oval(p+Z*.31,(.23,.23,.084),gold,m=.72,n=8)
    if verger:
        lathe([(58,11.76,8.67,0),(60.5,11.53,8.64,0),(62,11.57,8.8,0)],
              "614238 8a6746 4b3033",m=.31)
        for j in range(4):
            rope = [(10+j,26+4*j,-10),(12,58,-9.42),(9+j,75,-6),
                    (7+j,81,.24),(8+j,78,7),(5,70-j,10),(-10,64-j,8.6),(-12,67,-1)]
            tube(rope,.87,"806043 c29565 624636",n=9,sub=5,twist=11,flutes=.21)
        for s in both:
            tube([(s*6,60,7.53),(s*6.55,57,8.11),(s*6,53,9.28)],.31,gold)
            bell(V([s*6,48.8,9.28]),1.19)
    if quill:
        for s in both:
            w = V([s*26.3,65.7,-1.73])
            arm(s,(s*8,68,-3),(s*17,57.44,-8),w,skin,cloth,.86,aux=True)
            hand(w,s,skin,s*X+.43*Y+.28*Z,-Z,.79,"support",False,True)
            p=w+s*X*3.42+Y*2.44+Z*.95
            if s>0:
                oval(p,(3.6,.65,3.6),gold,m=.81)
                tube([p,p+Y*5],.84,bone)
                flames(p+Y*5,3)
            else:
                feather(p+X*2,p-X*11+Y*7,6,bone,Z,Y,depth=.04)
        part("crown",(0,84,1))
        tube([(0,80,1),(0,87,3),(0,92,2),(0,96,1)],[3,3.83,6.2,.38],cloth,n=12,sub=4)
        for s in both:
            for j in range(4):
                feather((0,94-j,5),(s*(8-j*.62),94-j*2,-6-j),3.6,cloth,Y,n=4)
            feather((s*1.57,92,4),(0,87,14),1.88,"9c86bc e3c3b4",X,n=8,depth=.68)
            tube([(s*.52,93.62,7.46),(s*3.2,93.71,6.94),(s*6,93,2.88)],
                 [.18,.74,.031],cloth,axis=Y,n=8,sub=4)
            oval((s*2.84,92.5,7.03),(1.24,.56,.56),ink,yaw=s*.44)
            oval((s*2.77,92.5,7.44),(.82,.23,.34),hot,1.6,yaw=s*.44)
        feather((3,92,3),(13,107,-7),2.1,"875140 fff2cd",X,m=.23)
        tube([(3,92,3),(8,99.5,-2),(13,107,-7)],.2,gold,m=.56)
    else:
        hair = "66536a 97818c ceafa8" if maren else "9c877b efdbc3" if verger else None
        if keeper:
            hair = "2e2036 4a2d54 664164"
        face(92.24,5.88 if registrar else 3.54,1.09,role,bone if wrapped or registrar else pale,hair)


def mannequin():
    wood = "955f4e d7a679 f0cb9a"
    for s in both:
        foot = V([5*s,2,s*4])
        knee = V([6*s,25,5+s*4])
        hip = V([5*s,48,-3])
        shoulder = V([11*s,75,10])
        elbow = V([14*s,58,13])
        wrist = V([8*s,44,21])
        joint("leg",s,hip)
        oval(foot+Z*3,(3,2.1,7),wood)
        for a,b,r in [(foot,knee,3),(knee,hip,4.18)]:
            tube([a,(a+b)*.5,b],[r*.64,r,r*.79],wood,n=22,sub=5)
        arm(s,shoulder,elbow,wrist,wood)
        hand(wrist,s,wood,V([-.21*s,-1,.38]),Z-.41*s*X,nails=False)
        for p,segment in [(knee,"leg"),(hip,"leg"),(shoulder,"arm"),(elbow,"fore"),
                          (foot,"leg"),(wrist,"hand")]:
            joint(segment,s,O)
            k = .66 if p is wrist else 1
            oval(p,2.71*k,wood,n=20)
            oval(p+X*s*2.25*k,1.45*k,"8e2337",m=.47)
            for j in range(12):
                t = tau*j/12
                oval(p+(X*s*2.16+(Y*cos(t)+Z*sin(t))*1.87)*k,u(.37,1.02)*k,bone,n=6)
    part("body")
    tube([(0,46,-3),(0,52,-3),(0,62,0),(0,72,7),(0,77,11),(0,84,18)],
         [6.46,8,6.74,10.84,6,4.1],wood,n=24,depth=.81)
    for j in range(4):
        tube([(-6,39-j*4,-12),(1,52-j,-10),(10,60-j,1),(9,72-j,13),(7,79,10),
              (0,70-j,14),(-10,62-j,3),(-3,47-j,4),(1,29-j*4,-6)],
             [.14,3.33,3.1,2.73,3,3.36,3.36,2.67,.1],"381b39 7d3862 462049",depth=.57)
    face(87,20,1.19,"salt_mannequin",wood)
