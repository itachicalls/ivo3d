"""Fears: coal, copperplate, cut glass and vellum."""
from cast_mesh import *
from cast_people import crack, seam


def eye(p, s, r, c=spark):
    d = norm(V([s*.71,.14,1]))
    oval(p,r*1.28,"201223",m=.43,n=12)
    oval(p+d*r*.43,r,c,2.28,.32,n=12)
    oval(p+d*r*1.09+Y*r*.16,r*.46,"ffeb99",3.12,n=9)


def fur(g, colors, steps=3, length=6, width=2.12):
    for j in range(1,len(g)-steps,steps):
        for k in range(j%3,len(g[j]),4):
            p = g[j,k]
            a = norm(g[j,(k+1)%len(g[j])] - g[j,k-1])
            b = norm(g[j+steps,k]-p)
            d = norm(np.cross(a,b))
            q = p+b*u(.75,1.41)*length+d*u(.09,.59)*length+a*u(-1,1)
            feather(p-d*.62,q,width*rand.uniform(.63,1.24),rand.choice(colors),a,d*.7,depth=.31,n=5)


def quadruped(role):
    cat = role=="wickling"
    fox = role=="ink_blot"
    coat = "2d2227 433038 191722 412a2c" if cat else "291d40 523565 232149 191934"
    colors = ["291e26 4d3630","1b1823 392a34","2a2029 181828"] if cat else [
        "171537 49407f","231e46 353469","301945 7c355c","2e2151 48326c"]
    # Uneven backs, narrow flanks, heavy chests.
    neck = 60 if cat else 73 if fox else 59
    body = tube([(0,neck,40),(0,neck-5,31),(0,54,21),(0,50,8),(0,49,-11),
                 (0,53,-26),(0,51,-36),(0,49,-41)],
                [11,12,13,11,9,13,10,3] if cat else
                [9,11,12,10,7.4,12,9,3] if fox else [13,17,18,16,12,16,11,4],
                coat,n=28,sub=5,depth=[1,1.13,1.37,1.41,1.25,1.12,1,1],flutes=.052)
    fur(body,colors,3,8 if not cat else 5.5,2.75)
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
            for j in range(3):
                line = []
                for t in np.linspace(0,1,56):
                    k = int(t*27)+3
                    a = s*(1+j*2)
                    line.append(body[k,a]+Y*(1.35*sin(t*45)+.72*sin(t*71))+X*s*1.03)
                tube(line,.134,gold,.54,.65,n=4,sub=1)
    for s in both:
        for front in [True,False]:
            z = 22 if front else -26
            w = (7.65 if front else 10.15) if cat or fox else 11.75
            dz = s*(4 if cat else 7)
            paw = V([s*w*1.08,3.8,z+dz+2.37])
            if front:
                joints = [(s*w*.72,52,z),(s*w,45,z),(s*w*1.18,34,z-4),
                          (s*w*1.18,25,z-2+dz*.5),paw+Y*6-Z*1.4,paw]
            else:
                joints = [(s*w*.68,54,z),(s*w,47,z),(s*w,34,z+8),
                          (s*w*1.16,20,z-6+dz*.53),paw+Y*6-Z*3,paw]
            leg = tube(joints,V([5,7 if front else 9,4.45,3.37,2.78,3.72])*(.93 if cat else 1.13),
                       coat,n=14,sub=4,depth=1.18)
            fur(leg,colors,5,4.13,1.85)
            if cat:
                crack(leg,0,3,r=.159)
            oval(paw,(4.42,3.4,5.67),coat)
            for j in range(-1,2):
                toe = paw+X*j*2.78+Z*(4.34-abs(j)*.42)-Y
                oval(toe,(1.89,2.48,3.44),coat,n=8)
                oval(toe+Z*2.6-Y*.56,(.75,.92,1.47),"965247" if cat else "ad7a65",n=6)
    part("trail",(0,53,-36))
    if cat:
        line=[(0,53,-35),(0,48,-49),(-3,42,-62),(-7,45,-78),(-8,58,-89),(-3,70,-93),
              (4,75,-101),(7,84,-98)]
        tail=tube(line,[4.15,5.77,8.11,12.48,13.9,9,5.79,.18],
                  "281625 5e2d27 44222a 211b2a",n=20,sub=4,flutes=.152,twist=1.52)
        for j in range(0,20,3):
            crack(tail,j,3,r=.48)
        for j in range(13):
            p=tail[rand.randint(11,23),rand.randrange(20)]
            d=V([u(-8,8),u(12,22),u(-6,4)])
            tube([p,p+d*.42,p+d*.74+X*4,p+d], [5,4.48,2,.05],"31202b 643130 281725")
            tube([p+Z*4,p+d*.42+Z*4.35,p+d*.74+X*4+Z*2,p+d],
                 [.37,.27,.15,.024],"f85014 b03313",1.04,n=5)
        for j in range(14):
            oval(tail[rand.randint(11,22),rand.randrange(20)],u(.31,1.05),spark,2.13,n=5)
    else:
        tail=tube([(0,53,-36),(-3,45,-52),(-8,30,-66),(-13,20,-83),(-16,22 if fox else 11,-96),
                   (-12,35 if fox else 9,-108)], [4.58,8.46,10.43,9.15,5.15,.1],coat,n=20,sub=4)
        fur(tail,colors,2,9,3.42)
    part("crown",(0,neck,34))
    h = V([0,neck+7,43])
    head=tube([h+Z*12,h+Z*8,h+Z,h-Z*6,h-Z*12],[7,13,16,14,8],coat,
              n=24,sub=4,depth=1 if cat else .84)
    fur(head,colors,3,6,2.41)
    end=h+Z*(18 if cat else 30)-Y*(5 if cat else 9)
    tube([h-Y*3,h+Z*10-Y*4.61,end],[10.1,8.32,4.37 if cat else 5.36],coat,n=16,sub=5,depth=.74)
    oval(end,(3.63,2.57,2.37),"291421 773e38",m=.6)
    for s in both:
        a=h+X*s*9.52+Y*7-Z*2
        tip=a+Y*(19 if cat or fox else 13)+X*s*4-Z*5
        tube([a-Y*5,a,a*.52+tip*.48,tip],[6,7.45,4.39,.41],coat,n=14,depth=.74,sub=4)
        feather(a+Z*5.58,tip*.94+a*.06+Z,4.33,"d0521d 73311e 38212b" if cat else "692342 211a37",
                curve=Z*1.52,e=.45 if cat else .1,depth=.38)
        eye(h+V([s*8.72,.64,10.34]),s,3.21 if cat else 1.96)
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
            for j in range(3):
                p=end+X*s*(3.22+j)-Z*(3+j*3)-Y*.84
                q=p-Y*u(12,39)
                tube([p,(p+q)*.5,q],[.77,.19,.09],"ff6814 ffcc6d",1.93,n=5)
                oval(q,(.72,1.38,.72),hot,2.23,n=7)


def insect_leg(s,j,glass):
    c = "43306b 6ddbe0 9284e3" if glass else "21182b 452338 202333"
    z = j*(15 if glass else 25)
    a = V([s*10,37 if glass else 31,z+6])
    reach = [36,46,24][j+1] if glass else [42,51,36][j+1]
    b = V([s*(reach*.69),28 if glass else 26,z+2])
    knee = V([s*(reach*.82),43+j*4 if glass else 19,z+j*13])
    ankle = V([s*reach,11 if glass else 7,z+j*20])
    toe = V([s*(reach+3),1,z+j*22+8])
    for p,q in [(a,b),(b,knee),(knee,ankle),(ankle,toe)]:
        if glass and q is toe:
            direction = V([s,0,j*2])
            tube([p,p-Y*6+direction,q,q+direction*2.5+Y*.42],
                 [1.73,1.5,.91,.041],"486797 8ce8e2 7d5fb2",m=.58,n=9,sub=3)
            oval(p,1.97,gold,m=.63,n=9)
            continue
        tube([p,p*.73+q*.27,p*.22+q*.78,q],V([2.1,2.57,1.7,1.44])*(1 if glass else 2.36),
             c,m=.5,n=9)
        oval(p,2.83 if glass else 4.57,gold if glass else coal,m=.56,n=9)
        if glass:
            tube([p+Z*1.56,(p+q)*.5+Z*2.04,q+Z*1.49],.25,gilt,m=.7,n=5)
    if not glass:
        for i in [-1,0,1]:
            oval(toe+V([i*3,0,2]),(2.16,2.21,4.56),coal,n=8)


def beetle():
    oval((0,34,-5),(32,26,51),"28182b 392134 182236",n=28)
    dome = lathe([(29,34,44,-10),(34,38,49,-12),(50,36,47,-14),(65,28,38,-15),
                  (73,16,22,-17),(76,.8,1,-17)],
                 "4c243a 942f81 381e48 183952 427780",m=.65,n=44,sub=5)
    dome[:,:,1] += 3*np.cos(np.arange(44)*tau/44*4)*np.linspace(1,0,len(dome))[:,None]
    for i in range(0,44,5):
        crack(dome,i,1,r=.21,c="ce622a",e=.86)
    for j in [0,1,3]:
        seam(dome[j],.68,"925235")
    for i in [0,22]:
        tube(dome[:,i],.68,gold,m=.62,n=6,sub=1)
    for s in both:
        for j in [-1,0,1]:
            insect_leg(s,j,False)
    part("crown",(0,35,27))
    oval((0,42,32),(29,24,24),"39182d 13223a 3b7074",m=.64,n=24)
    oval((0,32,49),(24,17,20),"171928 382336 152b3d",m=.53,n=22)
    loop(V([0,39,48]),X*24,Y*16-Z*4,1.15,gold)
    for s in both:
        eye(V([s*16,36,62]),s,4.31)
    tube([(0,25,58),(0,28,68),(0,33,75),(0,45,79)],
         [9,6.2,4.16,.18],"312237 484452 271d30",m=.73,n=16,sub=4)


def mantis():
    glass = "402468 7760bd 3fc1d9 9df5e7"
    # Long tapered amethyst abdomen, cloisonne ribs and mosaic dorsal saddle.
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
    neck=tube([(0,37,7),(0,45,14),(0,51,21),(0,49,30)],[9,12,9,7],glass,.19,.53,n=18,sub=4)
    for j in range(2,len(neck),3):
        seam(neck[j],.72,gold)
    for s in both:
        part("body")
        for j in [-1,0,1]:
            insect_leg(s,j,True)
        part("wing_l" if s<0 else "wing_r",(s*8,54,10))
        # Cambered wing in curved bands; a raised wire separates each stained cell.
        a = np.linspace(0,1,35)[:,None]
        w = np.linspace(-1,1,15)[None,:]
        r = np.sin(pi*a)**.87
        x = s*(8+37*a+12*r+4*r*w)
        y = 55+61*a+10*r*w
        z = 10-52*a-8*r+13*r*w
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
               [7,14,10,.21],glass,.19,.53,n=20,depth=.7)
    seam(skull[2],.69,gold)
    for s in both:
        oval((s*9,51,40),(5.78,4.48,5.18),gold,m=.71)
        oval((s*9.55,51,41.3),(5.18,3.93,4.64),"401076 961ec5 281353",.41,.59)
        oval((s*10,51,45),(.96,3.2,1.15),ink)
        oval((s*11,52,44.8),.92,bone,1.01)
        tube([(s*11,54,32),(s*16,55,42),(s*20,52,53),(s*24,53,63),(s*22,57,68)],
             [3.6,2.37,1.39,.88,.05],"3098a9 96ecd9 f8ce72",.27,.71,n=10,sub=4)
        feather((s*5,47,37),(s*8,35,57),3,"85ead4 683f9e",Y,Z*3,m=.62,depth=.53)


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
    body=tube([(0,13,5),(0,8,4),(0,1,1),(0,-8,-3),(0,-21,-9),(0,-34,-15)],
              [3,6,7,5.2,3.46,.32],fluff,n=18,sub=4)
    fur(body,[fluff,"2d1b39 795067"],3,4,1.47)
    for j in [11,14,17]:
        seam(body[j],.37,trim)
    oval((0,11,5),(5.56,5.72,5.13),fluff)
    if dark:
        oval((0,1,8),(4.45,7,2.72),gold,m=.73)
        flames((0,-3,10),10)
    for s in both:
        part("body")
        eye(V([s*3.7,11,8]),s,1.94,ink if loom else hot)
        tube([(s*1.6,13,5),(s*5,22,8),(s*14,30,9),(s*18,36,11)],
             [.52,.94,1.36,.07],trim,sub=4)
        for j in range(7):
            p=V([s*(5+j*1.48),22+j*1.45,8+j*.21])
            feather(p,p+V([s*4,.8,1]),.48,trim,Y)
        for j in range(3):
            p = V([s*4,5-j*4,4-j*1.48])
            tube([p,p+V([s*3,-3,5]),p+V([s*1,-8,9])],[.63,.46,.04],trim,n=6)
        part("wing_l" if s<0 else "wing_r",(s*4,2,0))
        for top in (False,True):
            rows, cols = (17,23) if small else (31,39)
            a = np.linspace(0,1,rows)[:,None]
            w = np.linspace(0,1,cols)[None,:]
            theta = (.08+w*.91 if top else -1.35+w*1.46)
            edge = (49+21*w+15*np.sin(w*pi) if top else 44+11*np.sin(w*pi))
            if not top and dark:
                edge += 17*np.exp(-((w-.062)*16)**2)
            if top:
                edge += (10 if dark else 3)*w
            edge += (3.64 if burning else 1.49)*np.sin(w*41)**2
            length = a*(edge-8*w**7)
            x = 4+length*np.cos(theta)
            y = 1+length*np.sin(theta)-3*a+5*a*w
            z = -a*(21 if top else 31)+6*np.sin(pi*a)+a*np.sin(6*w)*3.39
            if loom:
                z -= 16*a
                y += 6*a
            panel = np.stack([s*x,y,z],-1)
            grain = rng_jitter(panel,.049)
            col = palette(cloth,a+.056*np.sin(w*7+a*4)+grain)
            spot = ((a-.58+.09*np.sin(w*4))/.15)**2+((w-.46)/.34)**2
            if not (loom or dark):
                col[spot+grain*6<1] = rgb("9fa14c")
            if loom:
                col[np.abs(spot-.94)<.19] = rgb(gold)
            surface(panel,col,.126,.23,False,False,flip=s>0)
            tube(panel[-1],.46,spark if burning else trim,1.73 if burning else .19,.62,n=6,sub=1)
            for j in np.linspace(0,cols-1,7,dtype=int):
                tube(panel[:,j],.59 if j in [0,cols-1] else .218,trim,.11,.53,n=5,sub=1)
                if burning:
                    crack(panel,j,rows-7,r=.32)
            if loom:
                p=panel[18,17]
                for k in [1,2,3]:
                    loop(p,X*k*2,Y*k*1.54,.34,gold,.26)
                oval(p,(3,2.29,2.44),gilt,.47,.59)
                for j in range(3,cols-3,5):
                    ring=panel[24,j]
                    loop(ring,X*1.48,Y*1.64,.28,gold,.24,steps=10)
            if dark:
                for j in ([11,23] if top else [17]):
                    p=panel[19,j]
                    oval(p,(2.62,2.15,2.36),gold,.19,.73)
                    flames(p+Z*1.65,7)
