"""Anatomical lofts in portrait space. No nested transforms in the GLB."""
from cast_mesh import V, X, Y, Z, norm, part, spline, surface, tube, palette, rgb, gold
import numpy as np
from math import sin, cos, tau


def joint(name, s, p, aux=False):
    part(name + ("_aux" if aux else "") + ("_l" if s < 0 else "_r"), p)


def frame(direction, across):
    d = norm(direction)
    b = norm(np.cross(d, across))
    return d, np.cross(b, d), b


def fingers(w, d, a, palm, scale, pose):
    """Little to index, then thumb. Both skin models use the same rest bones."""
    grip = pose == "grip"
    for j, (x, y, z, length, r) in enumerate([
            (-1.54,4.42,.48,3.65,.455), (-.54,4.97,.09,4.42,.513),
            (.54,5.13,-.03,4.78,.538), (1.6,4.95,.19,4.33,.519)]):
        curl = (1.02, .81, .63, .42)[j]
        if grip:
            angles = (.81, 2.24, 3.34)
        elif pose == "support":
            angles = (.02, .12+curl*.19, .33+curl*.33)
        else:
            angles = (.12+curl*.28, .21+curl*.88, .33+curl*1.19)
        spread = (j-1.5)*(.021 if grip else .044)
        p = w + scale*(a*x+d*y+palm*z)
        path = [p]
        for l, angle in zip((.47,.292,.238), angles):
            path.append(path[-1]+scale*l*length*norm(d*cos(angle)+palm*sin(angle)+a*spread))
        yield path, r*scale, a, -palm*cos(angles[-1])+d*sin(angles[-1])

    thumb = [(1.06,1.53,.27),(1.95,2.75,.86),(2.62,3.79,1.27),(2.74,5.23,1.81)]
    if grip:
        thumb = [(1.04,1.67,.3),(1.84,2.62,1.2),(1.81,3.81,2.29),(1.23,4.94,2.89)]
    elif pose == "support":
        thumb = [(1.1,1.51,.2),(2.35,2.57,.72),(2.91,3.88,1.47),(2.8,5.06,2.22)]
    path = [w+scale*(a*x+d*y+palm*z) for x,y,z in thumb]
    yield path, .666*scale, palm, a


def hand(w, s, skin, direction, radial, scale=1, pose="rest", nails=True, aux=False,
         maren=False):
    """Radial points to the thumb. Flexion is towards the palm on BOTH hands."""
    joint("hand", s, w, aux)
    d, a, b = frame(direction, radial)
    palm = b*s
    base = palette(skin, .62)
    if maren:
        from cast_maren import sculpt
        bones = list(fingers(np.zeros(3), Y, X, Z, 1, pose))
        sculpt(w, s, scale*V([a, d, palm]), base, bones)
        return w + scale*(d*4.73+palm*1.83)

    warm = base * [1., .88, .87] if nails else base
    # Wrist flare, thenar mass, shallow cup and staggered line of knuckles.
    h, width, thick, shift = spline([
        (-1.13, .92, .68, 0), (-.36, 1.47, 1.09, -.03), (.65, 1.59, 1.15, .02),
        (1.85, 2.04, 1.23, .19), (3.15, 2.19, 1.08, .14), (4.4, 2.24, .9, .04),
        (5.04, 2.12, .75, .04), (5.43, 1.94, .44, .045), (5.6, 1.56, .1, .04)
    ], 3).T[:, :, None]
    t = np.arange(28)*tau/28
    x = np.cos(t)
    knuckle = np.clip((h-2.8)/2.6, 0, 1)
    y = h - knuckle*(.49*x*x-.31*x)
    z = thick*np.sin(t)*s + knuckle*(.53*x*x-.12*x)
    z += .4*np.exp(-((h-2.4)/1.55)**2)*np.maximum(x, 0)*np.maximum(s*np.sin(t), 0)
    # Shallow ridges of the extensor tendons widen into the four knuckles.
    ridge = np.exp(-((h-4.62)/.51)**2)*.16+.063*np.exp(-((h-3.4)/1.46)**2)
    z -= ridge*np.maximum(-s*np.sin(t),0)*(.5-.5*np.cos(4*np.pi*x))
    grid = w+scale*(y[..., None]*d+(width*x+shift)[..., None]*a+z[..., None]*palm)
    surface(grid, base + (warm-base)*knuckle[..., None]*.69)

    for i, (path, r, axis, outward) in enumerate(fingers(w, d, a, palm, scale, pose)):
        if i == 4:
            tube(path[:2]+[path[1]*.58+path[2]*.42], scale*V([1.01,.87,.53]),
                 base, n=14, sub=4, axis=a, depth=.95)
        # Broader PIP joint, narrower DIP, round terminal pad and inset nail.
        p, q, f, tip = path
        end = tip-f
        points = [p, p*.49+q*.51, q, q*.43+f*.57, f, f+.49*end, f+.81*end,
                  f+.95*end, tip]
        radii = V([1.02, .92, .955, .801, .827, .79, .696, .435, .101])*r
        tint = V([base, warm, base, warm, base, warm, warm, warm, warm])
        tube(points, radii, spline(tint, 2)[:, None], n=12, sub=2, axis=axis, depth=1.045)
        if nails:
            up = norm(outward-norm(end)*np.dot(outward, norm(end)))
            tube([f+l*end+up*k*r for l,k in [(.18,.75),(.33,.76),(.69,.73),(.86,.64)]],
                 r*V([.23,.53,.514,.35]), (base*.7+rgb("f8c1b0")*.3)[None,None],
                 n=8, axis=np.cross(up,end), depth=.2, m=.14)
    return w + scale*(d*4.73+palm*1.83)


def limb(start, end, axis, profile, color, wrinkles=0., v0=.5, v1=.5, n=28):
    """Sections: distance along the bone (fraction), half width/depth, offset."""
    d, a, b = frame(end-start, axis)
    length = np.linalg.norm(end-start)
    h, width, depth, offset = spline(profile, 3).T[:, :, None]
    t = np.arange(n)*tau/n
    # Bias-cut cloth: diagonal gathers bunch inside the bend and die out on
    # the long side. Keep the joint overlap and sleeve openings circular.
    keep = np.sin(np.pi*np.clip(h, 0, 1))**.64
    bend = np.exp(-((h-(.8 if v0>v1 else .23))/.24)**2)
    fold = .27*np.cos(6*t+3*h)+.18*np.sin(9*t-4*h)
    fold = fold + bend*(.68+.4*np.sin(t))*np.sin(43*h+2.7*np.cos(t)+.6*np.sin(3*t))
    f = 1+wrinkles*keep*fold
    p = (start + (h*length)[...,None]*d + (width*f*np.cos(t)+offset)[...,None]*a
         + (depth*f*np.sin(t))[...,None]*b)
    dye = palette(color, v0+(v1-v0)*np.clip(h,0,1))
    return surface(p, dye*(1+wrinkles*keep*fold*1.32)[...,None])


def arm(s, shoulder, elbow, wrist, skin, cloth=None, scale=1, trim=gold,
        short=False, aux=False):
    """Rounded caps overlap at the elbow, with the wrist inside the cuff."""
    sh, el, w = map(V, (shoulder, elbow, wrist))
    joint("arm", s, sh, aux)
    long = cloth and not short
    def shape(rows):
        return V(rows)*[1,scale,scale,scale]
    upper = limb(sh, el, X, shape([
        (-.21,.28,.33,0),(-.18,1.84,2.18,0),(-.11,2.96,3.35,0),
        (.02,3.48,3.92,0),(.19,3.53,3.94,.2*s),(.38,3.07,3.53,.19*s),
        (.57,2.96,3.42,.06*s),(.73,2.78,3.04,0),(.88,2.55,2.7,0),
        (.99,2.48,2.53,0),(1.065,2.1,2.03,0),(1.12,1.18,1.13,0),(1.14,.32,.3,0)
    ]), cloth if long else skin, .149 if long else 0, .73 if long else .6, .52)
    if short and cloth:
        sleeve = limb(sh, el, X, shape([
            (-.24,.57,.6,0),(-.2,2.52,2.71,0),(-.05,3.96,4.23,0),
            (.15,4.32,4.71,0),(.33,3.84,4.3,0),(.44,4.33,4.48,0)
        ]), cloth,.175,.85,.4)
        tube(np.vstack((sleeve[-1], sleeve[-1,0])), .145, trim, n=6, sub=1, axis=norm(el-sh))

    joint("fore", s, el, aux)
    bare = [
        (-.155,.27,.29,0),(-.11,1.73,1.89,0),(-.05,2.26,2.35,0),
        (.06,2.42,2.42,0),(.22,2.66,2.56,.12*s),(.36,2.52,2.33,.16*s),
        (.63,1.93,1.8,.13*s),(.84,1.43,1.54,.09*s),(.96,1.21,1.54,0),
        (1.009,1.14,1.43,0),(1.061,.76,.97,0),(1.082,.32,.4,0)
    ]
    # Under long sleeves only model the visible wrist. Thick wool should
    # change cuff volume without inflating the underlying anatomy.
    if long:
        bare = V(bare[6:])*[1,min(1,1/scale),min(1,1/scale),1]
    fore = limb(el, w, X, shape(bare), skin, 0, .52, .62)
    if long:
        sleeve = limb(el, w, X, shape([
            (-.15,.44,.48,0),(-.11,1.98,2.04,0),(-.04,2.53,2.66,0),
            (.068,2.79,2.73,0),(.21,3.12,3.01,.12*s),(.36,3.02,2.98,.16*s),
            (.57,2.8,2.71,.1*s),(.67,2.87,2.85,0),(.72,2.52,2.55,0),
            (.74,2.35,2.47,0)
        ]), cloth, .162,.52,.68)
        cuff = limb(el, w, X, shape([
            (.685,2.58,2.74,0),(.705,2.74,2.84,0),(.75,2.67,2.74,0),
            (.835,2.59,2.69,0),(.856,2.64,2.74,0),(.868,2.57,2.61,0),
            (.865,2.18,2.31,0),(.8,1.64,1.77,0)
        ]), cloth, 0,.37,.57)
        d = norm(w-el)
        for i, r in [(3,.095),(10,.052),(14,.13)]:
            tube(np.vstack((cuff[i],cuff[i,0])), r, trim, n=6, sub=1, axis=d, m=.46)
        for i in range(0,28,2):
            thread = [cuff[5,i-1],cuff[8,i],cuff[5,i+1]]
            tube(thread,.045,trim,m=.35,n=5,axis=d)
        for g in (upper, sleeve):
            tube(g[5:-2,0 if s>0 else 14], .067*scale, palette(cloth,.71)*1.26,
                 n=5, sub=1, axis=Z)
    return upper, sleeve if long else fore
