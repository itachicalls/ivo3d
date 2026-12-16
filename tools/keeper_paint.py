"""Make the keeper's single UV sheet. Invoked by keeper.py using desktop Python."""
from pathlib import Path
from math import cos, sin, tau
from random import Random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
rand = Random(44)
rng = np.random.default_rng(44)
atlas = Image.new("RGB", (2048, 2048))
source = Image.open(ROOT / "game/assets/paintings/characters/ivo_cloak.png")
# Reuse the actual palette-knife marks, away from the transparent cut edges.
paint = source.crop((320, 338, 398, 507)).convert("L")


def wash(size, stops):
    colors = [[int(s[i:i+2], 16) for i in range(0, 6, 2)] for t, s in stops]
    row = np.array([np.interp(np.linspace(0, 1, size[1]), [t for t, s in stops], chan)
                    for chan in zip(*colors)]).T
    return Image.fromarray(row[:, None, :].astype("uint8")).resize(size)


def finish(im, dest, weight=1.0):
    w, h = im.size
    tooth = np.zeros((h, w), dtype=np.float32)
    for scale, amount in ((65, 7), (24, 6), (10, 4), (3, 3), (1, 3)):
        grain = rng.normal(0, amount, (h//scale + 1, w//scale + 1)).astype("float32")
        tooth += np.asarray(Image.fromarray(grain).resize(im.size, Image.Resampling.BICUBIC))
    brush = np.array(paint.resize((202, 416)), dtype=np.float32)
    brush -= np.array(paint.filter(ImageFilter.GaussianBlur(6)).resize((202, 416)))
    brush = np.hstack([brush, brush[:, ::-1]])
    brush = np.vstack([brush, brush[::-1]])
    tooth += np.tile(brush, (h//832 + 1, w//404 + 1))[:h, :w] * .85
    # Hand-loom twill with a drifting 2/2 crossing and intermittent slubs.
    # The finer, submillimetre normal field is evaluated at runtime.
    if dest[0] < 1024 or dest[1] == 0:
        y, x = np.indices((h, w), dtype="float32")
        weft = (x+.4*np.sin(.081*y)) * tau / 3.35
        warp = (y+.6*np.sin(.057*x)) * tau / 3.72
        crossing = .5+.5*np.sin((weft+warp)*.25)
        tooth += (np.sin(weft)*crossing+np.sin(warp)*(1-crossing))*10
    rgb = np.asarray(im, dtype=np.float32)
    rgb += tooth[:, :, None] * weight * (.35 + rgb / 148)
    atlas.paste(Image.fromarray(rgb.clip(0, 255).astype("uint8")), dest)


def path(draw, pts, width, gold="#dfb673"):
    draw.line(pts, "#392338", width + 5, joint="curve")
    draw.line(pts, "#906044", width + 2, joint="curve")
    draw.line(pts, gold, width, joint="curve")


def vein(draw, pts, width):
    # Bent branches and missing lengths of gold thread.
    chain = []
    for (x, y), (xx, yy) in zip(pts, pts[1:]):
        divisions = max(1, int(abs(y-yy)/19))
        for j in range(divisions):
            f = j/divisions
            chain.append((x*(1-f)+xx*f+rand.uniform(-5, 5), y*(1-f)+yy*f))
    chain.append(pts[-1])
    path(draw, chain, width, "#d5ab6a")
    for x, y in chain[::2]:
        if rand.random() < .4:
            draw.line((x, y, x+9, y+21, x+23, y+26, x+31, y+47), "#ddb67b", 2)


def jewel(draw, x, y, size):
    draw.polygon([(x, y-size*1.7), (x+size*.65, y), (x, y+size*1.7),
                  (x-size*.65, y)], "#f5d69a")


def wing():
    im = wash((1024, 1536), [(0, "241831"), (.18, "51336a"), (.36, "73568d"),
             (.6, "655682"), (.76, "718257"), (.86, "a1ad66"), (.94, "594e61"), (1, "281938")])
    d = ImageDraw.Draw(im)
    def scallop(x):
        return 1120 - .32*x - 32*abs(sin(x*.015)) - 150*sin(x*.003)
    for n, color in [(0, "#30223f"), (-9, "#c59e62"), (-17, "#37283e"),
                     (-45, "#9d9967"), (-56, "#526851"), (-90, "#634b74"),
                     (-120, "#65517c")]:
        d.line([(x, scallop(x)+n) for x in range(1024)], color, 38)
    for x in range(50, 1024, 48):
        d.line((x, scallop(x)-57, x-13, scallop(x)+17), "#f5cf8a", 3)
    for i in range(6):
        x = i*199 + 22
        y = scallop(x)
        d.polygon([(x, y+30), (x+97, y+100), (x+135, y+230), (x+93, 1380),
                   (x+37, y+240)], "#839659")
        d.polygon([(x+56, y+200), (x+110, y+154), (x+95, 1250)], "#b4bd78")
        vein(d, [(x-30, y+10), (x+15, y+120), (x+3, 1230), (x-45, 1540)], 3)
        jewel(d, x+84, 1324, 13)
    for x, y, end in [(56, 596, 52), (120, 565, 212), (274, 413, 380),
                      (473, 296, 643), (768, 311, 842), (914, 325, 985)]:
        vein(d, [(70+x*.62, 0), (x, y), (end-51, scallop(end)-104),
                 (end, scallop(end)+14)], 4)
    # The paired markings are mirrored across the back seam. Eccentric rings
    # leave a crescent instead of a pupil, repeated in the clasp and glass.
    for x, y, r in [(335, 584, 1), (746, 489, .49)]:
        for a, b, dx, dy, color in [(158, 221, 0, 0, "#3c304e"), (149, 211, 0, 0, "#dcb571"),
            (140, 201, 0, 0, "#453145"), (124, 183, 0, 0, "#a6b880"),
            (118, 158, 0, -6, "#698475"), (105, 138, 4, -19, "#35223e"),
            (84, 105, 7, -19, "#e4c27e"), (81, 100, 18, -37, "#231a36"),
            (61, 71, 24, -38, "#432948")]:
            pts = []
            for t in np.linspace(0, tau, 120):
                v = b*sin(t)+dy
                pts.append((x+r*(a*cos(t)*(1+.16*sin(t))+dx-.22*v), y+r*v))
            d.polygon(pts, color)
        jewel(d, x-6, y-37*r, 23*r)
        for i in range(5):
            jewel(d, x+(157-27*i)*r, y+(140+38*i)*r, (11-i)*r)
    for i in range(350):
        x, y = rand.randrange(1024), rand.randrange(1536)
        if abs(x-335) > 167 or abs(y-584) > 218:
            jewel(d, x, y, rand.uniform(1, 5))
    for x in (17, 998):
        path(d, [(x, 0), (x, 1536)], 6)
        for y in range(0, 1536, 35):
            d.line((x-9, y+7, x+9, y), "#ecd085", 4)
    finish(im, (0, 0))


def trimmings():
    mantle = wash((1024, 512), [(0, "281b37"), (.28, "4f355f"), (.63, "634379"),
                               (.9, "39234d"), (1, "986755")])
    d = ImageDraw.Draw(mantle)
    for x in range(0, 1025, 128):
        d.line((x-64, 85, x-44, 286, x, 396, x+44, 286, x+64, 85), "#b28969", 3)
        jewel(d, x, 316, 13)
    for y in (442, 473):
        path(d, [(0, y), (1024, y)], 6)
    finish(mantle, (0, 1536))
    skirt = wash((512, 1024), [(0, "342342"), (.36, "573566"), (.6, "413158"),
                          (.78, "535b54"), (.91, "747949"), (.99, "3f2844")])
    d = ImageDraw.Draw(skirt)
    for x in range(0, 560, 76):
        vein(d, [(x, 72), (x+22, 644), (x-23, 835), (x+21, 998)], 2)
    finish(skirt, (1024, 0))
    hood = wash((512, 1024), [(0, "251933"), (.27, "613e66"), (.57, "564168"),
                                     (.89, "3d2b4c"), (1, "24172c")])
    finish(hood, (1536, 0), 1.2)
    mask = wash((512, 512), [(0, "c4a893"), (.27, "fff4df"), (.52, "ede2cd"),
                                     (.84, "ebd7b9"), (1, "bca893")])
    d = ImageDraw.Draw(mask)
    for x, y, direction in [(0, 67, 1), (176, 0, 1), (512, 153, -1),
                             (426, 0, -1), (60, 512, 1), (512, 390, -1)]:
        for i in range(13):
            xx, yy = x+direction*rand.randrange(-7, 24), y+rand.randrange(-8, 31)
            if y > 469:
                yy = y-19
            d.line((x, y, xx, yy), "#937d6e", 1)
            if i % 5 == 1:
                d.line((xx, yy, xx-27, yy+11, xx-31, yy+28), "#b3967e", 1)
            x, y = xx, yy
    # Hairline crazing at the periphery of the glaze.
    for _ in range(47):
        x, y = rand.choice((rand.randrange(82), rand.randrange(430, 512))), rand.randrange(512)
        angle = rand.random()*tau
        for _ in range(rand.randrange(3, 15)):
            angle += rand.uniform(-.85, .85)
            xx, yy = x+cos(angle)*rand.uniform(2, 13), y+sin(angle)*rand.uniform(2, 13)
            d.line((x, y, xx, yy), "#c2ac94", 1)
            x, y = xx, yy
    finish(mask, (1024, 1024), .22)
    for i, c in enumerate(["211727", "382338", "704c43", "bc8552", "f4cb87", "362d44",
                           "745982", "929760", "52413b", "ae9280", "ddc7a9", "bfd6b3"]):
        x, y = i % 4, i // 4
        if y == 0:
            pos = (1536+x*128, 1024)
        else:
            pos = (1024+x*256, 1536+(y-1)*256)
        size = (128, 512) if y == 0 else (256, 256)
        material = wash(size, [(0, c), (1, c)])
        if i == 9:
            # Soft buckskin, not the cloudy pigment used on the panels.
            grain = rng.normal(0., 5., (256, 256, 1))
            material = Image.fromarray((np.array(material)+grain).clip(0, 255).astype("uint8"))
        finish(material, pos, .23 if i == 9 else .73)


if __name__ == "__main__":
    wing()
    trimmings()
    atlas.save(sys.argv[1])
