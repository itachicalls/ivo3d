"""Rebuild the two scenery maps with numpy, scipy and Pillow; no external art."""
from pathlib import Path
from math import sin, cos, pi

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates

OUT = Path(__file__).resolve().parents[1] / "game" / "scenery"
rng = np.random.default_rng(6226)
rand = rng.uniform
N = 1024
y, x = np.mgrid[:N, :N] / N


def noise(nx, ny, u=x, v=y):
    grid = rng.normal(size=(ny, nx))
    return map_coordinates(grid, [v * ny, u * nx], mode="grid-wrap", order=3)


def relief():
    # R: cambium ridges, G: bark tone & lichen, B: isotropic stone/metal patina.
    # Warp a periodic field at several scales, so a fissure can fork and heal.
    grain = sum(noise(n, n) * (6 / n) ** .45 for n in (6, 13, 29, 61, 130, 278, 512))
    u = x + .021*noise(6, 4) + .005*noise(21, 9) + .0016*grain
    v = y + .014*noise(5, 7) + .004*grain
    folds = noise(21, 4, u, v)
    split = np.abs(noise(39, 6, u, v)) + .08 * grain
    seam = np.exp(-5 * np.abs(split)) * np.clip(.62 + .55*noise(17, 10), 0, 1)
    fibre = noise(124, 21, u, v) + .49*noise(310, 56, u, v)
    height = .53 + .118*folds + .06*fibre + .037*grain - .39*seam
    bark = .51 + .094*folds + .092*fibre - .42*seam + .16*np.maximum(grain-.4, 0)
    stone = .5 + .156*grain + .08*noise(350, 350)
    img = np.stack([height, bark, stone], -1)
    Image.fromarray((255 * img.clip(0, 1)).astype("uint8")).save(OUT / "relief.png")


# Draw from stem to tip in a 512-unit cell, then supersample the fine veins.
S = 3
sheet = Image.new("RGBA", (N*S, N*S))
draw = ImageDraw.Draw(sheet)


def pts(points):
    return [(round((p.real + offset.real)*S), round((p.imag + offset.imag)*S)) for p in points]


def line(path, width, color=(156, 158, 109)):
    draw.line(pts(path), color, width=max(1, int(width*S)), joint="curve")


def leaf(base, reach, width, tone, bend=0, bloom=False):
    axis = reach / abs(reach) * 1j

    def loc(t, side):
        r = sin(pi * t)**.71 * width * (.79 + .42*t)
        if bloom:
            r *= (.58 + t) * (1 + .03*sin(20*t))
        return base + t*reach + axis * (r*side + bend*sin(t*pi))

    for sign in (-1, 1):
        edge = [loc(t/40, sign*rand(.95, 1.04)) for t in range(41)]
        rib = [loc(t/40, -.02*sign) for t in reversed(range(41))]
        tint = np.array((255, 228, 246) if bloom else (213, 235, 184)) * tone
        draw.polygon(pts(edge+rib), tuple(np.clip(tint*(1+sign*.085), 1, 255).astype(int)))
        for t in np.linspace(.12, .79, 9):
            line([loc(t, 0), loc(t+.08, .53*sign), loc(t+.17, .92*sign)], width*.027,
                 tuple(np.clip(tint*1.21, 1, 255).astype(int)))
    line([loc(t/32, 0) for t in range(31)], width*.049,
         (255, 212, 168) if bloom else (218, 218, 142))


def atlas():
    global offset
    offset = 0j
    # Fern: shorter, paler pinnae at the head and a twisting rachis.
    path = [256 + 467j - 397j*t + 37*sin(4*t) for t in np.linspace(0, 1, 35)]
    line([256 + 510j] + path, 6)
    for i in range(1, 32):
        t = i/32
        sign = (-1)**i
        r = (1-t)**.58 * (1 + .21*sin(t*6)) * rand(.87, 1.06)
        leaf(path[i], sign*142*r - 1j*(44 + 42*r), 8+11*r, .67+t*.32, -sign*r*13)
    leaf(path[31], -22-78j, 14, 1.05)
    offset = 512
    # A lateral branchlet with paired leaves, not a radial star.
    stem = [256+509j, 251+391j, 280+265j, 249+156j, 269+90j]
    line(stem, 8)
    for i in range(1, 4):
        for sign in (-1, 1):
            end = stem[i] + (sign * (162-i*20)) - 1j*rand(35, 65)
            line([stem[i], end], 4)
            for j in range(5):
                pos = stem[i]+(end-stem[i])*(.17 + .2*j)
                reach = sign*rand(49, 91) + 1j*(rand(31, 74) if j % 2 else -rand(59, 90))
                leaf(pos, reach, rand(18, 32), rand(.65, 1.1), rand(-13, 13))
    leaf(stem[3], 35-128j, 39, 1.06, -18)
    offset = 512j
    line([256+511j, 260+420j], 10)
    leaf(255+480j, 24-458j, 173, .99, -30)
    offset = 512+512j
    # Stargazer blossoms, staggered secondary stem and buds.
    for top in (158+213j, 345+170j, 238+92j):
        knee = 255+349j
        line([256+509j, knee, top], 6)
        leaf(knee, .9*(top.real-245)-102j, 23, .77, rand(-28, 28))
        for j in range(7):
            a = j*2*pi/7 + top.real
            leaf(top, complex(cos(a), sin(a))*rand(56, 79), 25, rand(.83, 1.02), 9, True)
        for j in range(23):
            bud = top+complex(cos(j*2.4), sin(j*2.4))*4*j**.5
            line([bud, bud+6j], 7, (255, int(rand(148, 218)), 68))
    img = np.asarray(sheet.resize((N, N), Image.Resampling.LANCZOS)).copy()
    mottling = 1 + .055*noise(32, 32) + .035*noise(140, 140) + .036*noise(380, 380)
    img[:, :, :3] = (img[:, :, :3]*mottling[:, :, None]).clip(0, 255)
    Image.fromarray(img).save(OUT / "herbarium.png")


if __name__ == "__main__":
    relief()
    atlas()
