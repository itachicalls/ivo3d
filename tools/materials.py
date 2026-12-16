"""Bake metre-scale tileable relief for the atelier (NumPy, SciPy, Pillow).

Linear data: RG = signed surface slope, B = pigment and cavity occlusion,
A = roughness. Everything, including derivatives, wraps at the tile edge.
Run offline, never while loading a room.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = Path(__file__).resolve().parents[1] / "game" / "atelier"
SIZE = 1024
y, x = np.indices((SIZE, SIZE), dtype=np.float32) / SIZE
rng = np.random.default_rng(741208)


def blur(a, width):
    return gaussian_filter(a, width, mode="wrap")


def field(n, m=None, u=x, v=y):
    m = m or n
    a = rng.standard_normal((m, n)).astype(np.float32)
    a = map_coordinates(a, [v * m, u * n], order=3, mode="grid-wrap")
    return (a - a.mean()) / a.std()


def fractal(n, levels, decay=.58):
    return sum(field(n << j) * decay**j for j in range(levels))


def relief(name, height, pigment, roughness):
    # Recesses lose light at both flake and pebble scales.
    shade = np.maximum(blur(height, 3) - height, 0) * .27
    shade += np.maximum(blur(height, 13) - height, 0) * .14
    dx, dy = [(np.roll(height, 1, k) - np.roll(height, -1, k)) * .5 for k in (1, 0)]
    channels = [.5 + dx, .5 + dy, pigment - shade, roughness + shade * .34]
    data = np.round(np.clip(np.stack(channels, -1), 0, 1) * 255).astype("uint8")
    assert np.isfinite(height).all()
    # A non-periodic bake shows up as a large boundary step.
    for axis in (0, 1):
        delta = np.abs(data.astype(float) - np.roll(data, 1, axis=axis))
        assert np.mean(delta.take(0, axis=axis)) < np.mean(delta) * 2
    Image.fromarray(data).save(OUT / (name + ".png"))
    print(name, "mean / deviation (RGBA)", data.mean((0, 1)).round(1), data.std((0, 1)).round(1))


def gravel(n):
    """Rounded, variably buried aggregate; render across seams modulo SIZE."""
    a = np.zeros_like(x)
    for _ in range(n):
        px, py = rng.integers(SIZE, size=2)
        r = rng.uniform(1.6, 4) + 17 * rng.random()**5
        d = int(np.ceil(r * 1.5))
        j, i = np.mgrid[-d:d + 1, -d:d + 1]
        t = rng.uniform(0, np.pi)
        u = (i * np.cos(t) + j * np.sin(t)) / r
        v = (j * np.cos(t) - i * np.sin(t)) / (r * rng.uniform(.36, .96))
        b = np.maximum(1 - u*u - v*v, 0)**.65 * rng.uniform(.25, .95)
        loc = (j + py) % SIZE, (i + px) % SIZE
        a[loc] = np.maximum(a[loc], b)
    return blur(a, .65)


grain = rng.standard_normal(x.shape).astype(np.float32)
grit = field(344) * .55 + grain * .45
base = fractal(5, 7, .67)
water = fractal(3, 6) * .085
holes = np.clip((grit + base * .26 - 1.1) * 1.4, 0, 1)
u = x + fractal(4, 7) * .023
v = y + fractal(4, 7) * .023
seam = np.abs(field(6, 4, u, v))
fracture = np.exp(-seam * 38) * np.clip(field(5) + .6, 0, 1)
mineral = np.exp(-np.abs(seam - .23) * 18)
strata = field(19, 65, u, v) + field(88, 148) * .45
flake = np.tanh(base * 2.3 + strata * .8)
relief("shale", base * .36 + flake * .26 + strata * .13 + grit * .19 - holes * .33 - fracture * .8,
       .54 + base * .069 + flake * .054 + strata * .035 + mineral * .19 + grit * .067 - fracture * .34,
       .57 + water + grit * .087 + flake * .08 + holes * .2)

flow = field(4, 13, u, v) + field(6, 20, u, v) * .44
lace = np.exp(-np.abs(flow) * 19) + np.exp(-np.abs(flow - .41) * 32) * .51
cloud = fractal(8, 6) + flow * .47
relief("alabaster", cloud * .14 + lace * .12 + grit * .105 - holes * .24 - fracture * .64,
       .52 + cloud * .059 + lace * .38 + mineral * .18 + grit * .05 - fracture * .24,
       .43 + water + grit * .046 + holes * .3 + cloud * .042)

chips = gravel(11000)
moss = np.clip(field(7) + base * .65 + .5, 0, 1)
roots = np.exp(-np.abs(field(12, 9, u, v)) * 14) * (1 - moss * .8)
earth = fractal(21, 5, .78)
relief("loam", earth * .34 + roots * .57 + chips * 1.35 + grit * .19 + moss * .47,
       .54 + earth * .084 + roots * .36 + chips * .41 + grit * .103 + moss * .095,
       .75 + water + moss * .11 - chips * .35 + grit * .069)

curl = x + .005 * field(10, 3) + .001 * field(64, 8)
wood = field(142, 6, curl, y) + .62 * field(320, 27, curl, y)
ring = np.sin(curl * np.pi * 72 + field(12, 3))
split = np.maximum(field(148, 8, curl, y) - 1.7, 0)
relief("heartwood", wood * .14 + ring * .14 - split * .34 + grit * .088,
       .52 + wood * .052 + ring * .05 + base * .04 - split * .24 + grit * .047,
       .49 + water + wood * .048 + split * .21)
