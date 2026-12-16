"""Wardrobe, faces and hands. All measurements are in hundredths of a figure."""
from cast_mesh import *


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


def hand(w, s, c, factor=1, bent=False):
    w = V(w)
    d = (V([-s*.22, .45, 1]) if bent else V([-s*.06, -1, .11])) * factor
    a = (X*s if bent else Z)*factor
    tube([w, w+d, w+d*2.8], [1.15*factor, 1.52*factor, 1.35*factor], c,
         axis=norm(a), depth=.64)
    for j, size in enumerate([1.5, 2.1, 2.25, 1.93]):
        p = w+d*2.45+a*(j-1.5)*.67
        tube([p, p+d*size*.61, p+d*size-X*s*.48*factor], V([.43,.37,.18])*factor, c, n=6)
    tube([w+d, w+d*1.8+a*1.85, w+d*2.95+a*1.9-X*s*.4], V([.62,.5,.23])*factor, c, n=6)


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
    part("crown", at(0,-5,-1))
    profile = [(-7.5, .9, 1.4, 3.2), (-6.8, 2.45, 3.14, 2.55),
               (-5.1, 3.85, 4.64, 1.32), (-2.1, 5.13, 6.16, .36),
               (.35, 5.57, 6.54, -.23), (3.3, 5.23, 6.04, -.63),
               (5.62, 3.45, 4.26, -.74), (6.6, .36, .52, -.6)]
    base = lathe([(y+h*scale, a*scale, b*scale, z+f*scale) for h,a,b,f in profile],
                 skin, n=32, sub=4)
    if role == "cinder":
        for i in [5,13,24]:
            crack(base, i, 4, 1, .095, "ee4b12", 1.2)
        line([(0,6,-.25),(0,8,.2),(.42,9.25,1.25),(.8,9,2.76),(.9,8.26,3.1)],
             [.94,.74,.55,.47,.064], "241d24 513735 261722", n=12, sub=4)
    if role in ("registrar","ivo","rehearsal","auditor"):
        crack(base, 2, 2, 1, .105, "8e3428" if role != "ivo" else hot, .06 if role != "ivo" else 2.2)
    if role == "registrar":
        ball((1.9,-1.5,6.12), (1.61,1.61,.81), gold, m=.88)
        ball((1.94,-1.47,6.49), (1.22,1.22,.73), hot, e=1.8)
    for s in both:
        if not mask:
            ball((s*5.17,-1,-.52), (.73,1.51,1.03), skin, tilt=-.28)
            ball((s*5.62,-1,-.26), (.39,.97,.6), "473040" if role!="cinder" else ink)
        if role == "cinder":
            ball((s*2.38,-1.16,5.82), (1.19,1.13,.54), "491d19", yaw=s*.39)
            ball((s*2.43,-1.18,6.14), (.58,.67,.42), spark, e=3.4)
            ball((s*2.54,-1.14,6.43), (.27,.38,.21), hot, e=4)
        if role == "ivo":
            ball((s*2.14,-.92,5.93), (1.52,.31,.39), ink, rot=s*.14, yaw=s*.46)
        if not blank:
            sad = role in ("borrower","draft_daughter","auditor")
            closed = role in ("rehearsal","draft_daughter")
            ball((s*2.22,-1.16,5.85), (1.37,.82,.38), "77505a", yaw=s*.39)
            if not closed:
                ball((s*2.19,-1.1,6.03), (1.05,.49,.37), "ead6c2", yaw=s*.39)
                ball((s*2.23,-1.23,6.32), (.44,.44,.2), "251726", yaw=s*.39)
                ball((s*2.11,-1.09,6.49), .105, bone, e=.34, n=6)
            line([(s*1.04,-1.11,6.33),(s*2.1,-1.31 if closed else -.77,6.42),
                  (s*3.05,-1.12,5.81),(s*3.64,-.96,5.26)], [.045,.16,.19,.04], "352032")
            line([(s*.94,.46 if sad else -.32,6.33),(s*2,.04,6.17),(s*3.38,-.22,5.33),
                  (s*4,-.52,4.44)], [.18,.29,.18,.02], "55404b")
            if old:
                for j in range(3):
                    line([(s*1.5,-1.82-j*.39,6.33),(s*2.84,-2-j*.38,5.59),
                          (s*4.14,-1.57-j*.36,4.03)], [.038,.083,.014], "946a65", n=5)
                line([(s*.87,-3.3,6.22),(s*1.88,-4.58,5.67),(s*2,-5.67,5.01)],
                     [.068,.109,.033], "855753")
            if role=="draft_daughter":
                line([(s*2,-1.6,6.04),(s*2.45,-2.51,5.86),(s*2.28,-4.3,5.42)],
                     [.17,.47,.12], gold, e=.46)
    if not blank:
        line([(0,.6,5.9),(0,-1,6.3),(0,-2.7,7.43 if old else 6.87),
              (0,-3.42,7.67 if old else 6.78),(0,-3.62,6.11)],
             [.53,.57,.82,.61,.56], skin, depth=1.1)
        for s in both:
            ball((s*.67,-3.19,6.34), (.51,.38,.47), skin)
            ball((s*.54,-3.44,6.56), (.27,.138,.21), "593239", n=7)
        if role=="draft_daughter":
            ball((0,-5.13,5.87), (2.14,1.91,.65), "812b47", tilt=.16)
            ball((0,-5.15,6.12), (1.97,1.71,.64), "250f25", tilt=.2)
            ball((0,-6.21,6.35), (1.27,.49,.35), "9c4762")
        else:
            ball((0,-4.92,5.79), (1.31,.34,.35), "a45e5d")
            line([(-1.56,-5.12,5.51),(-.57,-4.74,6.08),(0,-4.85,6.15),
                  (.57,-4.74,6.08),(1.63,-5,5.47)], [.045,.14,.1,.14,.04], "4d2733")
        if old:
            for j in range(3):
                line([(-3,1+j*.71,5-j*.29),(0,1.26+j*.69,6.22-j*.3),
                      (3,1.12+j*.73,5.06-j*.29)], [.025,.092,.021], "9f796e", n=5)
    if not hair:
        return
    ball((0,2.95,-1.69), (5.93,4.45,6.24), hair, tilt=.31, n=22)
    ball((0,.95,-4.2), (5.38,5.58,4.17), hair)
    ball((0,2,-8.11), (3.45,3.42,2.63), hair)
    for s in both:
        for j in range(9):
            t = j/8
            path = [(-1.2, 3.87+t*2.59,4.7-t*3), (s*(3.92-t),1.39+t*5.13,3.73-t*2.6),
                    (s*(5.68-t*2.5),-.07+t*6.52,-.32-t*2),
                    (s*4.04, -.86+t*5.32,-5.28),(s*1.16,1+t*2,-8.45)]
            line(path,[.47,.92,.85,1.04,.55], hair, sub=4, n=8)
            line([(x+s*.52,h+.54,d+.36) for x,h,d in path],
                 [.085,.154,.19,.12,.07], hair.split()[-1], n=5, sub=4)
        for j in range(5):
            a = .39*j-1.1
            line([(s*2,3,-6),(s*3.33,2+2*sin(a),-8),
                  (s*1.81,2+3*sin(a),-8-2.4*cos(a)),(0,2+2*sin(a+.45),-10.33)],
                 [.75,.71,.58,.28], hair)


def cinder():
    soot = "1c1822 443239 231e28 503539"
    grid = lathe([(40,2,3,0),(43,5.5,4,0),(49,5.27,4,0),(54,4.44,3.63,-.8),
                  (60,5.53,4.01,-.76),(67,7.32,5.19,0),(71,7.58,4.6,0),
                  (74,5.34,3.94,0),(76,3.01,2.85,.56),(83,3.37,3.17,2.27)],
                 soot, n=34, folds=.028, sub=4)
    for i in [0,3,8,14,19,23,26,31]:
        crack(grid, i, rand.randint(1,12), 1, u(.09,.23))
    oval((.9,67,5), (.86,1.12,.47), spark, 2)
    for s in both:
        part("body")
        p = s*3.31
        leg = tube([(s*2.87,45,0),(p,39,-.24),(p*1.19,31,.24),(p*1.17,24,1.9),
                    (p*1.15,19,.03),(p*1.13,9,-1.21),(p*1.25,3,.43)],
                   [3.28,3.32,2.81,2.44,2.62,1.71,1.92],soot,n=16,sub=5)
        for i in [1,6,12]:
            crack(leg,i,2,r=.124)
        foot = V([p*1.25,2,2.18])
        oval(foot,(2.47,1.94,5),soot,tilt=.18)
        for j in range(5):
            oval(foot+V([s*(j-1.87)*.85,-1,4.18-.21*j]),(.62,.71,1.25),soot,n=7)
        part("arm_l" if s<0 else "arm_r",(s*6.62,70,0))
        arm = tube([(s*5.58,71,0),(s*7.26,69,0),(s*8.41,62,-.63),(s*8.65,55,-.79),
                    (s*8.79,52,.28),(s*8.95,43,2.49)],
                   [2.04,3.22,2.28,2.05,2.16,1.39],soot,n=16,sub=5)
        for i in [0,6,10]:
            crack(arm,i,1,r=.13)
        hand((s*8.95,43,2.49),s,soot,1.22)
        oval((s*9,40.45,4.37),.35,spark,2)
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


def robe(rows, color, torn=False, trim=gold, pins=False, cape=False, depth=.072):
    n = 72
    a = spline(rows,3)
    t = np.arange(n)*tau/n
    v = np.linspace(0,1,len(a))[:,None]
    folds = np.cos(t*12+v*1.95+.42*np.cos(t*5-v*4))
    r = 1+depth*(1-v*.76)*(folds+.41*np.sin(t*7+v*3))
    x = a[:,1:2]*np.sin(t)*r
    z = a[:,2:3]*np.cos(t)*r+a[:,3:4]
    y = a[:,:1] + (.4*np.sin(t*7)+.46*np.cos(t*2))*(1-v)**3
    if torn:
        y += (1-v)**3*(2.8*np.sin(9*t)+1.77*np.cos(21*t)+1.37*np.sin(33*t))
    if cape:
        y += (1-v)**2*20*np.exp(-8*(1-np.cos(t)))
    col = palette(color,v+.034*np.sin(t*11+v*3)+.047*np.sin(t*4-v*5))
    col *= 1+folds[...,None]*.116
    g = surface(np.stack([x,y,z],-1),col,caps=False)
    seam(g[0],.176,trim)
    seam(g[-1],.17,trim)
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
        shoe(s,skin,skin,True,offset=s*1.7)
        tube([(s*7,73,0),(s*9.32,70,0),(s*10.68,58,-.37),(s*11.5,47,3)],
             [2.1,3.15,2.18,1.5],skin,n=12,sub=4)
        hand((s*11.5,47,3),s,skin,1.16)
        if draft:
            tube([(s*7,74,0),(s*9.32,70,0),(s*10.1,64,-.1)],[1.8,3.6,3.88],dress,n=18,flutes=.09)
    robe([(22,14,11,0),(26,13.86,10.87,0),(42,10.47,8.69,0),
          (58,8.3,6.32,.4),(66,8.66,6,.4),(72,8,4,0),(74,4.76,4,0)],
         dress,draft,"e2b977",depth=.095)
    tube([(0,71,0),(0,75,.14),(0,83,1.9)],[4.47,3.46,3.96],skin)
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


def adult(role):
    maren = role=="maren"
    verger = role=="verger"
    quill = role=="quill_librarian"
    registrar = role=="registrar"
    book = quill or registrar
    keeper = role in ("ivo","rehearsal")
    wrapped = role=="ivo"
    pale = "b98f7a e1b797 f2d3ab" if maren else "b7998e f9e8d5 e5c9ae"
    if keeper:
        cloth = "513460 b0b957 66538a 442959 56386c"
    elif maren:
        cloth = "362238 4e324e 63405a 744d65 51374a"
    elif verger:
        cloth = "28353d 356165 234453 3d6769"
    elif quill:
        cloth = "a7614b 584795 302e68 4e4a9e 847db5"
    else:
        cloth = "a94b63 422039 2c1c35 3f273e"
    for s in both:
        shoe(s,"8c776c" if wrapped else "2b1c26 493643 735344",
             "54334d" if maren else "2d2335",wraps=wrapped,offset=1.2*s)
    tube([(0,72,0),(0,82,1),(0,89,4)],[6.7,4.32,4],pale if not quill else cloth,n=16)
    hem = 17 if maren else 14 if verger else 8
    width = 15.8 if maren else 18 if verger else 23 if keeper else 19 if quill else 15
    robe([(hem,width,width*.77,-1.5),(hem+1,width*.99,width*.77,-1.5),
          (28,width*.85,width*.66,-1.23),(46,12.41,9.3,-.76),(60,10.84,8,0),
          (69,12.17,8.78,.41),(75,12.8,7.68,.23),(79,10.53,6.23,.38),(81,5.15,5.37,.8)],
         cloth,keeper or quill,"c9995a" if not verger else "927357",maren,keeper,.042 if maren else .078)
    # Standing collar and lapels frame the neck from behind, too.
    robe([(76,12.4,7.47,.33),(79,9.35,7.25,.4),(81,7.3,6.37,.72),
          (85,8.55,7.74,.72)],cloth,trim="c39862",depth=.047)
    for s in both:
        line = [(s*7.8,85,4.8),(s*8.32,79,5.34),(s*5.27,76,7.61),
                (s*6.04,74,7.32),(s*.22,62,8.74)]
        tube(line,[.34,2.53,2.41,2.85,.21],cloth,depth=.24,n=8,sub=1)
        tube(line,.21,gold,m=.71,n=6,sub=1)
        arm = [(s*9.26,76,.39),(s*12.77,73,0),(s*14.45,61,-1.8)]
        if maren or verger:
            arm.extend([(s*14.36,56,-1.61),(s*12.64,51,4),(s*9.25,49,6.39)])
        elif book:
            arm.extend([(s*14.45,59,2.11),(s*12.23,61,10),(s*8.25,63,16.47)])
        else:
            arm.extend([(s*14.79,58,0),(s*14.87,51,3),(s*15.48,46,5.76)])
        cuff = V(arm[-1])
        r = 4.64 if maren or verger else 3.56
        sleeve = tube(arm,[2.97,r,r*.97,r*1.06,r*.87,r*1.01],cloth,n=20,flutes=.053,sub=4)
        seam(sleeve[-1],.254,gold)
        seam(sleeve[-3],.16,gold)
        if maren:
            brooch(V([s*14.76,51.3,7.3]),X,Y,2.33)
            brooch(V([s*17.36,69,.4]),-Z*s,Y,2.03)
            tube([(s*6.4,51,8.73),(s*9.4,45,6.76),(s*12.39,48,3.1)],
                 [.22,.46,.22],"482c37 b88e58 6b4235",m=.3)
        if not maren and not verger:
            hand(cuff,s,cloth if quill else pale,1.14,book)
        if keeper or quill:
            for j in range(5):
                a = .41+j*.61
                p = V([s*6*sin(a),80,1+6*cos(a)])
                q = V([s*(18+j*.96)*sin(a),48+sin(3*j)*9,-1+14*cos(a)])
                feather(p,q,5.14,cloth,V([s*cos(a),0,-sin(a)]),V([s*4*sin(a),3,4*cos(a)]))
                tube([p,(p+q)*.5+V([s*4.54*sin(a),3,4.54*cos(a)]),q],.13,gold,m=.6,n=5)
    for j in range(7):
        oval((.88,70-j*5,9.21 if j<2 else 8.66),.53,gold,m=.71,n=8)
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
    if book:
        for s in both:
            for j in range(5):
                # Four corners of a folded page, with a curved spine.
                page = np.array([[[s*x,65+y+.29*x+j*.22-sin(x*.35),21-y*.81]
                                   for x in [0,2,5,9,12]] for y in [-3,1,4,7]],float)
                surface(page,"4f2731 915333" if j==0 else "ac7142 ffe7a4",.13,loop=False,caps=False,flip=s<0)
            for j in range(5):
                tube([V([s*x,66.2+j*.99+.3*x-sin(x*.35),21.1-j*.76]) for x in [1,3,5,8,10]],
                     .086,"865036",n=5)
    if quill:
        for s in both:
            path=[(s*8,66,-3),(s*16,61,-7),(s*23,65,-3),(s*25,70,0)]
            tube(path,[3.8,4.3,2.47,1.8],cloth,n=7)
            p=V(path[-1])
            if s>0:
                oval(p,(3.6,.65,3.6),gold,m=.81)
                tube([p,p+Y*5],.84,bone)
                flames(p+Y*5,3)
            else:
                feather(p-X*2,p-X*11+Y*7,6,bone,Z,Y,depth=.04)
        part("crown",(0,84,1))
        tube([(0,80,1),(0,87,3),(0,92,2),(0,96,1)],[3,3.83,6.2,.38],cloth,n=6)
        for s in both:
            for j in range(4):
                feather((0,94-j,5),(s*(8-j*.62),94-j*2,-6-j),3.6,cloth,Y,n=4)
            feather((s*2,93,3),(0,87,14),1.93,"9c86bc e3c3b4",X,n=4,depth=.68)
            oval((s*2.63,92,5),(.92,.31,.76),hot,1.6)
        feather((3,92,3),(13,107,-7),2.1,"875140 fff2cd",X,m=.23)
        tube([(3,92,3),(8,99.5,-2),(13,107,-7)],.2,gold,m=.56)
    else:
        hair = "66536a 97818c ceafa8" if maren else "9c877b efdbc3" if verger else None
        if keeper:
            hair = "2e2036 4a2d54 664164"
            part("charm",(-15,42,6))
            lantern(V([-16,26,7.4]),1.06)
        face(92.24,5.88 if registrar else 3.54,1.09,role,bone if wrapped or registrar else pale,hair)


def mannequin():
    wood = "955f4e d7a679 f0cb9a"
    for s in both:
        foot = V([5*s,2,s*4])
        oval(foot+Z*3,(3,2.1,7),wood)
        knee = V([6*s,25,5+s*4])
        hip = V([5*s,48,-3])
        shoulder = V([11*s,75,10])
        elbow = V([14*s,58,13])
        wrist = V([8*s,44,21])
        for a,b,r in [(foot,knee,3),(knee,hip,4.18),(shoulder,elbow,3.26),(elbow,wrist,2.31)]:
            tube([a,(a+b)*.5,b],[r*.64,r,r*.79],wood,n=13,sub=4)
        hand(wrist,s,wood)
        for p in [knee,hip,shoulder,elbow,foot,wrist]:
            oval(p,2.71,wood)
            oval(p+X*s*2.25,1.45,"8e2337",m=.47)
            for j in range(12):
                t = tau*j/12
                oval(p+X*s*2.16+(Y*cos(t)+Z*sin(t))*1.87,u(.37,1.02),bone,n=5)
    tube([(0,46,-3),(0,52,-3),(0,62,0),(0,72,7),(0,77,11),(0,84,18)],
         [6.46,8,6.74,10.84,6,4.1],wood,n=24,depth=.81)
    for j in range(4):
        tube([(-6,39-j*4,-12),(1,52-j,-10),(10,60-j,1),(9,72-j,13),(7,79,10),
              (0,70-j,14),(-10,62-j,3),(-3,47-j,4),(1,29-j*4,-6)],
             [.14,3.33,3.1,2.73,3,3.36,3.36,2.67,.1],"381b39 7d3862 462049",depth=.57)
    face(87,20,1.19,"salt_mannequin",wood)
