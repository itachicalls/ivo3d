"""The choir, bells and carried lights."""
from cast_mesh import *
from cast_beasts import eye, fur
from cast_people import crack, seam


def votive(p,k=1):
    oval(p,k*V([3.4,4.65,2.75]),"a55d27 ffcd69 b27639",.13,.64)
    for s in both:
        oval(p+k*V([s*1.36,.38,2.48]),k*V([1.06,.27,.19]),"422132",rot=s*.18)
        tube([p+k*V([s*x,y,z]) for x,y,z in [(.39,1,2.76),(1.32,1.35,2.42),(2.49,.91,1.86)]],
             k*.19,gilt,m=.77,n=5)
    feather(p+k*V([0,1.2,2.66]),p+k*V([0,-1.26,3.61]),k*.58,gilt,depth=.68,m=.57)
    oval(p+k*V([0,-2.15,2.43]),k*V([.93,.23,.22]),"793535")


def gull():
    coat="493650 385870 71969b"
    oval((0,36,0),(12.74,20,13.52),coat,n=20)
    for i in range(-4,5):
        q=V([i*4,abs(i)*2.56,-31+abs(i)*2])
        feather((i,28,-6),q,3.73,coat if abs(i)!=3 else gold,curve=Y*4,m=.3)
        oval(q-Y,(.46,1.77,.44),teal,1.1,n=7)
    for s in both:
        part("body")
        for j in range(3):
            tube([(s*4,27,4),(s*5,18,5),(s*(5+j),11+j,10+j)],
                 [1.04,.71,.068],gold,m=.62)
        part("wing_l" if s<0 else "wing_r",(s*9,42,0))
        path = [(s*7,42,0),(s*25,53,-5),(s*43,62,-2),(s*65,66,1),(s*88,72,-6)]
        tube(path,[6,6.21,5.75,3.74,.13],coat,n=12,axis=Y,depth=1.5)
        for layer in [0,1,2]:
            for j in range(16-layer*2):
                t=j/(15-layer*2)
                p=V([s*(8+56*t),41+25*t+6*sin(pi*t)+layer*1.29,-3+layer*3.26])
                q=p+V([s*(4+33*t**3),-24+36*t**3,-16+4*t])*(1-layer*.265)
                feather(p,q,4.35-layer*.57,
                        "745147 f2ae52" if j in [4,12] and not layer else
                        "162f44 446780 a7b5ad" if layer else "1f3f54 588090 845e87",
                        V([s,-.54*t,0]),Y*2+Z*2,depth=.31)
                tube([p,(p+q)*.5+Y*2+Z*3.17,q],[.34,.24,.03],gold,m=.45,n=5)
    part("crown",(0,44,5))
    oval((0,48,9),(10.25,11.73,10),coat,n=20)
    votive(V([0,46,16]),2.05)
    loop(V([0,46,17]),X*7.47,Y*9.72,.58,gilt)


def bird(choir):
    coat = "13152a 1f394b 186074 284858" if choir else "27374b 35747a 80b8a9 396572"
    plumage = [coat,"143044 395876","1c354c 368495"] if choir else [coat,"365969 6e9b90"]
    belly=V([0,41 if choir else 56,0])
    oval(belly,(18,25,19) if choir else (12,17,14),coat,tilt=.57,n=24)
    for s in both:
        for j in range(3):
            p=V([s*(3+j*2),belly[1],-10])
            q=V([s*(6+j*3),1+j*3 if choir else 17+j*2,-50 if choir else -33])
            feather(p,q,6.14,coat if j!=1 else "713338 cf5431 412438" if choir else gold,X,-Z*5)
        foot=V([s*7,2.24,2+s*3])
        knee=foot+Y*(10 if choir else 24)-Z*6
        tube([foot,knee,belly+X*s*7-Y*8],[1.68,1.27,2.71] if choir else [.97,1.08,1.76],
             "744239 cc9c50 583736",m=.53,sub=1)
        oval(knee,2.24 if choir else 1.64,gold,m=.62)
        for j in range(-1,2):
            toe=foot+V([j*5,-.78,12-abs(j)*3])
            tube([foot,foot*.47+toe*.53+Y*.44,toe,toe+Z*2-Y],[1.25,.93,.54,.05],gold,m=.53)
        for j in range(7):
            loop(foot*(1-.11*j)+knee*.11*j,X*1.47,Z*1.47,.24,gold,steps=10)
        shoulder=belly+V([s*10,9,2])
        oval(shoulder-Y*9-Z*6,(6.82,17,15),coat,tilt=.43)
        for layer in range(3):
            for j in range(9):
                p = shoulder+V([s*(1+j*.36+layer*1.1),j*1.33-8,5-j*2.12])
                q = p+V([s*(4-.6*j),-33-j*1.43,-12-j*3.52])*(1-layer*.272)
                feather(p,q,4.34,rand.choice(plumage),Z,X*s*4.41,depth=.43)
                tube([p,(p+q)*.5+X*s*6.12,q],[.24,.22,.04],gold,m=.36,n=5)
        if choir:
            for j in range(8):
                p=shoulder+V([s*9,3-j*.63,1.2-j*2.5])
                q=p+V([s*1.25,-11-j*1.46,-7-j*.39])
                tube([q,p],.98,"c78949 785038 f8c776",m=.78,n=9)
                oval(q-Y*.14,(.76,.42,.82),ink,n=8)
                loop(q,X,Z-Y*.5,.16,gilt,steps=9)
    if choir:
        for i in range(-3,4):
            for j in range(3-abs(i)//2):
                p=V([i*4.03,48-j*6.33+abs(i)*2.84,20-abs(i)**2*.42])
                tube([V([i*4,56+abs(i)*2,14]),p],.43,"a45139",m=.41,n=6)
                votive(p,.56)
        neck=[(0,51,3),(0,64,1),(0,75,0),(0,83,7),(0,84,19),(0,79,32)]
        rs=[13,10,10,10,9,8]
    else:
        neck=[(0,59,3),(0,67,11),(0,77,12),(0,85,1),(0,94,3),(0,96,13)]
        rs=[9,6,4.26,4.35,5.43,6.2]
    g=tube(neck,rs,coat,n=24,sub=5)
    fur(g,plumage,4,4,2.21)
    for s in both:
        if choir:
            ribbon=g[6:23,0 if s>0 else 12]
            tube(ribbon,2.38,"e56a35 9e2e37 ff7943",.41,.53,sub=1)
            for i in range(1,len(ribbon),2):
                oval(ribbon[i]+X*s*1.86,.83,gilt,.31,.6,n=6)
        else:
            loop(V([0,67,10]),X*6.68,Z*6.42-Y*4,.46,gold)
            feather((s*5.73,66,12),(s*8,49,17),2.24,"daa04f ffd78a",curve=Z*2,m=.74)
    h=V(neck[-1])
    part("crown",neck[-2])
    oval(h,(9.6,9.45,12) if choir else (6.42,6,9),coat,n=22)
    if choir:
        tube([h+Z*5,h+Z*13-Y*4,h+Z*19-Y*11,h+Z*17-Y*21],
             [6.79,5.9,3.11,.05],"955736 ffcb65 a96432",m=.71,n=14,sub=5)
        feather(h+Z*5-Y*5,h+Z*10-Y*20,3.69,"753d33 bc6b3a",depth=.57)
    else:
        tube([h+Z*5,h+Z*11-Y*2,h+Z*34-Y*14],[4.68,3.54,.04],
             "983727 d05532 9d2e2d",m=.64,n=10,sub=3)
        tube([h+Z*6+Y*3,h+Z*13,h+Z*34-Y*14],[.62,.41,.05],gold,m=.54)
    for s in both:
        if choir:
            eye(h+V([s*6.45,.67,8]),s,1.91)
        else:
            oval(h+V([s*5,.6,3]),(1.75,2.86,5.43),gold,m=.71,tilt=.29,yaw=-s*.24)
            oval(h+V([s*5.8,.62,3]),(1.44,2,4.26),ink,tilt=.29,yaw=-s*.24)
        for j in range(6):
            p=h+V([s*(j+.12),5-.24*j,4])
            q=p+V([s*(2+j),7-j*2 if choir else -12-j,-24-2*j])
            feather(p,q,2.21,gold if not choir and j%3==0 else coat,X,Y*6,m=.38)


def jelly():
    cap=lathe([(51,23,23,0),(54,22,22,0),(63,17,17,0),(77,16,16,0),
               (85,10,10,0),(87,3,3,0)],"9b6034 22575a 408c83 256268",m=.57,n=32,sub=4)
    for j in [0,2,12,18]:
        seam(cap[j],.84,gold,.74)
    loop(V([0,91,0]),X*4,Y*5,1.48,gold)
    loop(V([0,98,0]),Z*4,Y*5,1.26,gold)
    for j in range(0,32,4):
        tube(cap[:,j],.36,gold,m=.61,n=5,sub=1)
    part("trail",(0,52,0))
    for j in range(8):
        a=tau*j/8
        d=X*cos(a)+Z*sin(a)
        path=[d*(15+4*sin(i*1.44+a))+Y*(52-i*(5.38+1.34*cos(a))) for i in range(8)]
        tube(path,[1,2.42,2,3,2.2,2,1,.14],"936131 ffdb7e b46439",m=.53,axis=norm(np.cross(d,Y)),
             twist=3,depth=.27)
    tube([(0,53,0),(1,40,0),(7,26,0),(-4,12,0),(-7,0,0)],[7.63,6,8,4,.11],
         "71fff2 279eaa fc6368 ed366a f7bc65",.77,.29,n=16,sub=5,flutes=.1,twist=2)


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
