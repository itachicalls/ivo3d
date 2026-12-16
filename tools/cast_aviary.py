"""The choir, bells and carried lights."""
from cast_mesh import *
from cast_beasts import eye, fur, side, fit_portrait
from cast_people import crack, seam


def votive(p,k=1):
    oval(p,k*V([3.4,4.65,2.75]),"a55d27 ffcd69 b27639",.13,.64,n=28 if k>1 else 12)
    for s in both:
        oval(p+k*V([s*1.36,.38,2.48]),k*V([1.06,.27,.19]),"422132",rot=s*.18)
        tube([p+k*V([s*x,y,z]) for x,y,z in [(.39,1,2.76),(1.32,1.35,2.42),(2.49,.91,1.86)]],
             k*.19,gilt,m=.77,n=5)
    feather(p+k*V([0,1.2,2.66]),p+k*V([0,-1.26,3.61]),k*.58,gilt,depth=.68,m=.57)
    oval(p+k*V([0,-2.15,2.43]),k*V([.93,.23,.22]),"793535")


def plume(p,q,width,coat,axis,bow,quill=False):
    """Asymmetric flight feather with a cupped vane and a pale raised rachis."""
    t = np.linspace(0,1,10)[:,None]
    center = p+t*(q-p)+4*t*(1-t)*bow
    tangent = norm(np.gradient(center,axis=0))
    ridge = norm(np.cross(tangent,axis))
    across = np.cross(ridge,tangent)
    ang = np.arange(8)*tau/8
    breadth = width*(.045+.955*np.sin(pi*t)**.61)*(1.13-.31*t)
    w = breadth*np.cos(ang)
    d = breadth*(.19*np.sin(ang)-.24*np.cos(ang)**2)
    pos = center[:,None]+(w*(1+.13*np.cos(ang)))[...,None]*across[:,None]+d[...,None]*ridge[:,None]
    dye = palette(coat,t+.09*np.abs(np.cos(ang)))
    dye[:,[0,4]] *= .74
    dye[:,[2,6]] *= 1.19
    surface(pos,dye,m=.29)
    if quill:
        tube(pos[:,2],np.linspace(.27,.024,len(pos)),gold,m=.48,n=5,sub=1)


def gull():
    coat="493650 385870 71969b"
    oval((0,36,0),(12.74,20,13.52),coat,n=28)
    part("trail",(0,27,-6))
    for i in range(-4,5):
        q=V([i*4,abs(i)*2.56,-31+abs(i)*2])
        plume(V([i,28,-6]),q,3.73,coat if abs(i)!=3 else "713338 e3a647",X,Y*4,True)
        oval(q-Y,(.46,1.77,.44),teal,1.1,n=7)
    for s in both:
        hip=V([s*4,27,4])
        foot=V([s*6,15,7])
        part("leg_"+side(s),hip)
        tube([hip,hip-Y*5-Z*2,foot],[2.33,1.28,.81],"453646 93643e e4ad53",m=.48,n=12,sub=5)
        for j in (-1,0,1):
            toe=foot+V([j*2.7,-3,6-abs(j)])
            tube([foot,foot*.52+toe*.48+Y,toe,toe-Y*2.21-Z*.46],
                 [.68,.57,.32,.03],"ffcf69 935332 452137",m=.54,n=8,sub=3)
        shoulder=V([s*8,42,0])
        wrist=V([s*41,61,-1])
        part("wing_"+side(s),shoulder)
        tube([shoulder-X*s*3,shoulder,(s*24,54,-4),wrist,wrist+X*s*5],
             [4,6.7,6.3,5.1,3],coat,n=18,sub=4,axis=Y,depth=1.37)
        part("tip_"+side(s),wrist)
        tube([wrist-X*s*4,wrist,(s*65,65,1),(s*88,72,-6)],
             [2.8,5,3.55,.08],coat,n=16,sub=5,axis=Y,depth=1.37)
        for layer in range(3):
            count=17-layer*2
            for j in range(count):
                t=j/(count-1)
                x=8+56*t
                part(("tip_" if x>=41 else "wing_")+side(s))
                p=V([s*x,41+24*t+5*sin(pi*t)+layer*1.14,-3+layer*2.86])
                q=p+V([s*(5+32*t**2),-24+36*t**3.7,-16+4*t])*(1-layer*.29)
                plumage=("714241 fcbb61" if j in [4,13] and not layer else
                         "162f44 446780 a7b5ad" if layer else "1f3f54 588090 845e87")
                plume(p,q,4.64-layer*.45,plumage,V([1,-s*t,0]),-Y*(3*t)+Z*3,not layer)
    part("neck",(0,39,1))
    collar=tube([(0,36,0),(0,40,5),(0,45,8)],[10.6,12.12,9.1],coat,n=24,sub=5)
    fur(collar,[coat,"3d586d 8eb3aa"],3,5,2.3)
    part("crown",(0,44,5))
    oval((0,48,9),(10.25,11.73,10),coat,n=28)
    votive(V([0,46,16]),2.05)
    loop(V([0,46,17]),X*7.47,Y*9.72,.58,gilt)
    for s in both:
        for j in range(4):
            p=V([s*(6+j),51-2*j,14])
            plume(p,p+V([s*6,7-3*j,-14]),2.49,coat,Y,Z*2)
    fit_portrait()


def stilt(s,belly,choir):
    hip=belly+X*s*6-Y*7
    foot=V([s*7,2.24,2+s*3])
    hock=foot+Y*(10 if choir else 24)-Z*6
    part("leg_"+side(s),hip)
    k=1.26 if choir else .89
    tube([hip,hip-Y*7+Z,hock+Y*3,hock,(foot+hock)*.5,foot],
         V([2.72,1.7,1.24,1.49,1.05,1.36])*k,
         "624036 b17843 5e3435 b88446 744139",m=.53,n=14,sub=4)
    oval(hock,1.84*k,gold,m=.62,n=14)
    for j in (-1,0,1,2):
        toe=foot+(V([j*5,-.78,12-abs(j)*3]) if j!=2 else V([-s,-.78,-5]))
        tube([foot,foot*.47+toe*.53+Y*.44,toe,toe+Z*(2 if j!=2 else -2)-Y],
             k*V([1.25,.93,.61,.05]),"b77542 d9a24e 4d2932",m=.53,n=10,sub=4)
    for j in range(7):
        loop(foot*(1-.11*j)+hock*.11*j,X*1.14*k,Z*1.14*k,.17,gold,steps=12)


def folded_wing(s,belly,choir,coat,plumage):
    shoulder=belly+V([s*10,9,2])
    wrist=shoulder+V([s*5,-9,-13])
    part("wing_"+side(s),shoulder)
    mantle=tube([shoulder-X*s*3,shoulder,shoulder+V([s*4,-4,-6]),wrist,wrist-Y*5-Z*5],
                [3.7,5.6,6.47,5.83,2.1],coat,n=24,sub=5,depth=1.51)
    fur(mantle,plumage,4,6.14,2.21)
    part("tip_"+side(s),wrist)
    oval(wrist-Y*2+Z*2,(4.71,7.24,11.8),coat,n=18,tilt=.38)
    # Short coverts slide over the bases of the wrist-mounted primaries.
    for layer in range(3):
        for j in range(9):
            t=j/8
            if layer:
                p=shoulder+V([s*(3+j*.39),j*.92-7+layer*1.57,4-j*2.11])
                q=p+V([s*(4-.6*j),-33-j*1.43,-12-j*3.52])*(1-layer*.28)
                arc=X*s*(4.24+layer*.61)
            else:
                p=wrist+V([s*(t-.5),8*t-5,11-16*t])
                q=shoulder+V([s*(4.7-t*2),-34-t*11,-9-t*47])
                arc=X*s*3.83
            plume(p,q,4.72-layer*.38,rand.choice(plumage),Z,arc,layer!=2)
        part("wing_"+side(s))
    if choir:
        for j in range(8):
            p=shoulder+V([s*9,3-j*.63,1.2-j*2.5])
            q=p+V([s*1.25,-11-j*1.46,-7-j*.39])
            tube([q,p],.98,"c78949 785038 f8c776",m=.78,n=12)
            oval(q-Y*.14,(.76,.42,.82),ink,n=8)
            loop(q,X,Z-Y*.5,.16,gilt,steps=9)


def bird(choir):
    coat = "13152a 1f394b 186074 284858" if choir else "27374b 35747a 80b8a9 396572"
    plumage = [coat,"143044 395876","1c354c 368495"] if choir else [coat,"365969 6e9b90"]
    belly=V([0,41 if choir else 56,0])
    oval(belly,(18,25,19) if choir else (12,17,14),coat,tilt=.57,n=32)
    for s in both:
        part("trail",belly-Z*9)
        for j in range(3):
            p=V([s*(3+j*2),belly[1],-10])
            q=V([s*(6+j*3),1+j*3 if choir else 17+j*2,-50 if choir else -33])
            plume(p,q,5.42,coat if j!=1 else "713338 cf5431 412438" if choir else gold,X,-Z*5)
        stilt(s,belly,choir)
        folded_wing(s,belly,choir,coat,plumage)
    part("body")
    if choir:
        for i in range(-3,4):
            for j in range(3-abs(i)//2):
                p=V([i*4.03,48-j*6.33+abs(i)*2.84,19.5-abs(i)**2*.53])
                tube([V([i*3,51+abs(i),7]),p+Y*3,p],[.58,.45,.24],"a45139",m=.41,n=6)
                votive(p,.56)
        neck=[(0,51,3),(0,64,1),(0,75,0),(0,83,7),(0,84,19),(0,79,32)]
        rs=[13,10,10,10,9,8]
    else:
        neck=[(0,59,3),(0,67,11),(0,77,12),(0,85,1),(0,94,3),(0,96,13)]
        rs=[9,6,4.26,4.35,5.43,6.2]
    part("neck",neck[0])
    g=tube(neck,rs,coat,n=28,sub=6)
    # Bury the cap inside the skull as the heron counter-rotates its head.
    # Keep the joint on the centreline, independent of the taper.
    joint=g[-4].mean(0)
    for row,scale in zip(g[-3:],(.89,.63,.32)):
        center=row.mean(0)
        row[:]=center+(row-center)*scale
    # Edge filaments follow the S-curve without bulking up the thin throat.
    for j in (0,2,12,14,16,26):
        tube(g[4:28,j],np.linspace(.36,.083,24),
             "227589 80393f" if choir else "57bdae ca9961",m=.32,n=6,sub=1)
    if not choir:
        loop(V([0,67,10]),X*6.68,Z*6.42-Y*4,.46,gold)
    for s in both:
        if choir:
            ribbon=g[6:27,0 if s>0 else 14]
            tube(ribbon,1.88,"e56a35 9e2e37 ff7943",.41,.53,sub=1)
            for i in range(1,len(ribbon),2):
                oval(ribbon[i]+X*s*1.86,.83,gilt,.31,.6,n=6)
        else:
            feather((s*5.73,66,12),(s*8,49,17),2.24,"daa04f ffd78a",curve=Z*2,m=.74)
    h=V(neck[-1])
    part("crown",joint)
    oval(h,(9.6,9.45,12) if choir else (6.42,6,9),coat,n=28)
    if choir:
        beak=tube([h+Z*5,h+Z*13-Y*4,h+Z*19-Y*11,h+Z*19-Y*17,h+Z*16-Y*21],
                  [6.79,5.9,3.11,1.49,.05],"955736 ffcb65 a96432",m=.71,n=20,sub=5)
        tube([h+Z*5-Y*5,h+Z*10-Y*10,h+Z*10-Y*20],
             [4.84,2.68,.06],"753d33 bc6b3a",m=.61,n=16,sub=5,depth=.62)
    else:
        beak=tube([h+Z*5,h+Z*11-Y*2,h+Z*34-Y*14],[4.68,3.54,.04],
                  "983727 d05532 9d2e2d",m=.64,n=20,sub=6)
        tube(beak[:,5],np.linspace(.52,.028,len(beak)),gold,m=.54,n=7,sub=1)
    for s in both:
        tube(beak[:,0 if s>0 else 10],np.linspace(.41,.025,len(beak)),ink,m=.47,n=6,sub=1)
        if choir:
            eye(h+V([s*6.45,.67,8]),s,1.91)
        else:
            oval(h+V([s*5,.6,3]),(1.75,2.86,5.43),gold,m=.71,tilt=.29,yaw=-s*.24)
            oval(h+V([s*5.8,.62,3]),(1.44,2,4.26),ink,tilt=.29,yaw=-s*.24)
            oval(h+V([s*6.86,.6,4.2]),(.68,1.18,1.22),hot,1.09,.39,n=12)
            oval(h+V([s*7.37,.65,4.5]),(.29,.73,.38),ink,m=.61,n=10)
        for j in range(6):
            p=h+V([s*(j+.12),5-.24*j,4])
            q=p+V([s*(2+j),7-j*2 if choir else -12-j,-24-2*j])
            plume(p,q,2.21,gold if not choir and j%3==0 else coat,X,Y*6)
    fit_portrait()


def jelly():
    cap=lathe([(51,23,23,0),(54,22,22,0),(63,17,17,0),(77,16,16,0),
               (85,10,10,0),(87,3,3,0)],"9b6034 22575a 408c83 256268",
              m=.57,n=64,sub=6,folds=.022,pleats=8)
    for j in [0,3,18,27]:
        seam(cap[j],.84,gold,.74)
    loop(V([0,91,0]),X*4,Y*5,1.48,gold,steps=36)
    loop(V([0,98,0]),Z*4,Y*5,1.26,gold,steps=36)
    for j in range(0,64,8):
        tube(cap[:,j],.28,gold,m=.61,n=6,sub=1)
        # Repousse teardrops and pendant arches follow the patinated bell.
        arch = [cap[9-round(4*sin(i*pi/8)),(i+j)%64] for i in range(9)]
        tube(arch,.29,"b97134 eabc76 895633",m=.67,n=6)
        d=norm(cap[13,j+4]*V([1,0,1]))
        oval(cap[13,j+4],(1.6,2.7,1.6),gold,m=.72,n=12)
        oval(cap[13,j+4]+d*.82,(1.14,2.1,1.14),teal,.83,.42,n=10)
    part("trail",(0,52,0))
    for j in range(8):
        a=tau*j/8
        d=X*cos(a)+Z*sin(a)
        across=np.cross(d,Y)
        path=[d*(14+3.5*sin(i*1.44+a))+Y*(54-i*(5.38+1.34*cos(a)))+
              across*3.3*sin(i*.87+a) for i in range(8)]
        ribbon=tube(path,[1,2.42,2,3,2.2,2,1,.08],"936131 ffdb7e b46439",m=.53,
                    axis=across,twist=4,depth=.24,n=10,sub=5)
        tube(ribbon[:,0],np.linspace(.31,.04,len(ribbon)),gilt,.28,.56,n=5,sub=1)
    core=tube([(0,53,0),(1,40,0),(6,29,0),(5,24,0)],
              [7.63,6,8,5.4],"71fff2 279eaa fc6368",.74,.29,n=26,sub=6,flutes=.085,twist=1)
    for j in range(0,26,5):
        tube(core[:,j],.29,"8bfffa ffcc7d",.98,n=5,sub=1)
    part("tail_tip",(6,29,0))
    tongue=tube([(6,34,0),(6,29,0),(2,19,0),(-5,10,0),(-7,0,0)],
                [4.81,8.04,6.48,3.25,.04],"fc6368 ed366a f7bc65",.82,.29,
                n=26,sub=6,flutes=.1,twist=1.83)
    for j in range(0,26,5):
        tube(tongue[:,j],np.linspace(.38,.016,len(tongue)),hot,1.34,n=5,sub=1)
    fit_portrait()


def pear():
    skin=lathe([(2,7,7,0),(10,22,22,0),(26,29,29,0),(45,26,26,0),
                (64,16,16,0),(79,12,12,0),(84,4,4,0)],
               "4e6a83 9dd9de c6f1ed 70bfc8 d6f4eb",.22,.64,n=32,sub=6)
    for j in range(0,32,4):
        crack(skin,j,1,r=.51,c="563138",e=.08)
    tube([(0,82,0),(0,90,0),(-4,96,0)],[2.65,1.78,1.45],coal,m=.7)
    for j in range(9):
        d=X*sin(tau*j/9)+Z*cos(tau*j/9)
        tube([d*6+Y*5,d*18+Y*3,d*33],[2.3,1.3,.12],"7c5750 c09d83",m=.41)
    for s in both:
        oval((0,33,25*s),(12,14,6),"954629 ffb438 8c4125",1.41,.47)
