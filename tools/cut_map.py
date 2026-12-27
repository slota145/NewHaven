"""Cuts the captain's table, the gull, the biscuit and the symbols of the map of the coast out of the concept pictures
(assets/concepts/map) into assets/ui/map/. Usage: python3 tools/cut_map.py   (Pillow, NumPy, SciPy)
The table: cabin.jpg, the picture of the choose-where-to-settle screen without its drawing, gull, biscuit and card;
paper.png tells where the paper is free (the game paints its own coast there)."""
import os
import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
C, D = os.path.join(ROOT, 'assets/concepts/map/'), os.path.join(ROOT, 'assets/ui/map/')
os.makedirs(D, exist_ok=True)
TABLE, LANDS, SYMBOLS = (Image.open(C + n + '_v01.jpg').convert('RGB') for n in ('map_choose', 'map_lands', 'map_symbols'))
W, H = TABLE.size
# the picture of the table: pixels of the concept -> of the game's, and how much wood is added on each side
K, SIDE = .75, 340
rng = np.random.default_rng(7)


def mask(polys, scale=1., at=(0, 0), soft=1.2, size=(W, H)):
    m = Image.new('L', size, 0)
    d = ImageDraw.Draw(m)
    for p in polys:
        d.polygon([(x / scale + at[0], y / scale + at[1]) for x, y in p], fill=255)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(soft))) / 255.


def circle(x, y, r):
    return [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 40)]


# inside of the drawn frame of the map
MAP = [(198, 291), (1675, 180), (1698, 280), (1743, 467), (1774, 573), (1810, 707), (1894, 973), (1996, 1274), (206, 1414)]
SPYGLASS = [(256, 110), (268, 56), (320, 33), (374, 56), (500, 114), (552, 126), (690, 190), (735, 181), (774, 203), (985, 288), (1060, 296), (1124, 336), (1142, 400), (1124, 473), (1062, 540), (1010, 557), (956, 544), (906, 504), (680, 385), (645, 374), (630, 332), (488, 267), (450, 243), (436, 218), (310, 170), (270, 154)]
WEIGHT = [(296, 370), (345, 346), (400, 375), (393, 410), (400, 432), (430, 465), (425, 498), (355, 523), (285, 503), (281, 458), (316, 430), (298, 400)]
COMPASSES = [[(540, 520), (600, 460), (636, 480), (628, 502), (570, 560)], circle(525, 571, 53),
             [(470, 575), (482, 630), (128, 930), (102, 950), (14, 1025), (80, 918), (126, 866)],
             [(495, 605), (555, 630), (320, 1043), (204, 1138), (250, 1043), (296, 978), (426, 743)],
             [(280, 668), (300, 650), (334, 678), (410, 731), (530, 771), (560, 763), (566, 800), (545, 830), (518, 814), (400, 774), (346, 738), (298, 695)]]
WEIGHT_2 = [(1876, 1163), (1908, 1146), (1936, 1163), (1931, 1200), (1947, 1220), (1939, 1244), (1900, 1252), (1864, 1242), (1861, 1213), (1882, 1194)]
DIVIDER = [(60, 1120), (90, 1103), (114, 1118), (258, 1340), (304, 1346), (304, 1380), (336, 1441), (268, 1400), (220, 1368), (226, 1338)]
INK = [(168, 372), (176, 298), (221, 275), (214, 245), (236, 226), (270, 218), (370, 0), (480, 0), (394, 152), (334, 230), (342, 260), (334, 280), (379, 293), (389, 382), (285, 443), (238, 435)]
LANTERN = [(541, 0), (698, 0), (694, 108), (729, 155), (724, 182), (704, 202), (742, 350), (739, 382), (694, 402), (722, 440), (704, 474), (600, 491), (506, 469), (499, 418), (526, 390), (483, 360), (511, 192), (501, 155), (541, 108)]
BISCUIT = [(850, 790), (880, 745), (940, 712), (1010, 708), (1070, 730), (1110, 775), (1119, 825), (1100, 870), (1060, 905), (1010, 919), (962, 918), (968, 880), (955, 850), (930, 832), (900, 822), (888, 803), (860, 812)]
GULL = [(682, 206), (689, 164), (748, 136), (752, 95), (788, 69), (835, 64), (882, 83), (908, 125), (913, 190), (1000, 213), (1062, 243), (1112, 280), (1200, 288), (1236, 296), (1197, 336), (1221, 350), (1206, 377), (1120, 390), (1060, 427), (1000, 457), (972, 472), (966, 492), (960, 522), (948, 575), (960, 647), (882, 648), (848, 604), (918, 573), (933, 510), (929, 470), (870, 464), (868, 500), (857, 540), (858, 575), (832, 591), (764, 578), (742, 540), (833, 529), (841, 462), (778, 427), (738, 381), (713, 310), (723, 250), (749, 205), (754, 192), (735, 190), (695, 220)]

T = np.asarray(TABLE).astype(float) / 255
left = mask([SPYGLASS, WEIGHT] + COMPASSES, 2., (60, 130))
right = mask([INK, LANTERN], 1.5, (1180, 0))
low = mask([WEIGHT_2, DIVIDER])
biscuit = mask([BISCUIT], 1.5, (1180, 0), .8)
gull = mask([GULL], 2., (1860, 40), .7)
things = np.clip(left + right + low, 0, 1)


def sprite(m, name, box, k=K):
    a = np.dstack([T, m])
    al = Image.fromarray((a * 255 + .5).clip(0, 255).astype('uint8'), 'RGBA').crop(box)
    al.resize((round(al.width * k), round(al.height * k)), Image.LANCZOS).save(D + name + '.png')
    print(name, box)


def table():
    out = T.copy()
    # blank paper instead of the drawing, with the grain of the free paper
    inside = mask([MAP], soft=1.)
    kept = mask([[(1230, 270), (1400, 285), (1610, 430), (1610, 690), (1802, 690), (1676, 182)]], soft=26)
    blank = T[560:700, 1520:1700]
    base = blank.mean((0, 1))
    grain = blank - ndimage.gaussian_filter(blank, (14, 14, 0))
    tile = np.concatenate([grain, grain[::-1]], 0)
    tile = np.concatenate([tile, tile[:, ::-1]], 1)
    tile = np.tile(tile, (H // tile.shape[0] + 1, W // tile.shape[1] + 1, 1))[:H, :W]
    clouds = ndimage.gaussian_filter(rng.standard_normal((H, W)), 60)
    clouds += .6 * ndimage.gaussian_filter(rng.standard_normal((H, W)), 22) * 22 / 60
    clouds /= clouds.std()
    paper = base * (1 + .018 * clouds[..., None] * np.array([.7, 1, 1.5])) + tile
    shadow = ndimage.gaussian_filter(np.roll(things * (1 - right), (17, 13), (0, 1)), 9)
    paper *= 1 - .34 * shadow[..., None] * np.array([.85, .95, 1.])
    m = (inside * (1 - things) * (1 - kept))[..., None]
    out = out * (1 - m) + paper * m
    # no rim of the old sea around the things
    solid = things > .5
    rim = ndimage.binary_dilation(solid, iterations=5) & ~ndimage.binary_erosion(solid, iterations=10) & (out[..., 1:].mean(2) > out[..., 0] + .012) & (inside > .5)
    out[rim] = np.minimum(out.mean(2)[rim][:, None] * base / base.mean(), 1)
    # the biscuit's place: the edge of the map from further down
    at = mask([[(842, 800), (870, 740), (940, 704), (1010, 698), (1080, 722), (1122, 775), (1133, 835), (1110, 890), (1060, 922), (960, 930), (905, 925), (885, 860), (846, 832), (834, 770)]], 1.5, (1180, 0), 3)[..., None]
    spot = out.copy()
    yy, xx = np.mgrid[0:H, 0:W]
    grey = ndimage.gaussian_filter(rng.standard_normal((H, W)), 9)
    wobble = grey / grey.std() * .9
    t = (yy - 453) / 177.
    inner, outer, end = 1742 + 48 * t, 1755 + 48 * t, 1793 + 60 * t + wobble
    wood = np.concatenate([out[:, 1928:1946], out[:, 1928:1946][:, ::-1]], 1)
    wood = ndimage.gaussian_filter1d(np.tile(wood, (1, W // 36 + 1, 1))[:, :W], 40, 1)
    margin = base * np.array([.965, .95, .925]) + tile
    spot = np.where((xx < end)[..., None], margin, wood)
    spot = np.where((xx < outer)[..., None], base * .99 + tile, spot)
    spot = np.where((xx < inner)[..., None], paper, spot)
    for line, wide, dark in [(inner, 1.3, .55), (outer, 1.3, .55), (end, 2.4, .8)]:
        spot *= 1 - dark * np.exp(-((xx - line) / wide) ** 2)[..., None] * np.array([.8, .95, 1.05])
    out = out * (1 - at) + spot * at
    # the gull's: sky, sea and sill
    hole = mask([GULL, [(620, 480), (700, 420), (960, 480), (1196, 610), (1192, 660), (1080, 694), (880, 690), (620, 540)]], 2., (1860, 40), 1.) > .02
    hole = ndimage.binary_dilation(hole, iterations=4)
    yy, xx = np.mgrid[0:H, 0:W]
    on_sill = (yy - 40) * 2 > 180 + ((xx - 1860) * 2 - 440) * .596
    fill = out.copy()
    smooth = ndimage.gaussian_filter1d(out, 2, 1)
    for y in np.where(hole.any(1))[0]:
        xs = np.where(hole[y] & ~on_sill[y])[0]
        if len(xs) == 0:
            continue
        a, b = xs[0] - 5, xs[-1] + 6
        if on_sill[y, max(b - 3, 0)] or b > 2500:
            b = a
        if on_sill[y, max(a, 0)] or a < 2130 and y > 110:
            a = b
        t = np.clip((xs - xs[0]) / max(len(xs), 1), 0, 1)[:, None]
        fill[y, xs] = smooth[y, a] * (1 - t) + smooth[y, b] * t
    waves = ndimage.gaussian_filter(rng.standard_normal((H, W)), (2, 16))
    waves = waves / waves.std() * .02 * (yy > 113)
    sea = hole & ~on_sill
    fill[sea] = ndimage.gaussian_filter(fill, (1.2, 9, 0))[sea] + waves[sea][:, None]
    sill = hole & on_sill
    for x in np.where(sill.any(0))[0]:
        ys = np.where(sill[:, x])[0]
        fill[ys, x] = fill[ys - 72, x - 121]
    m = ndimage.gaussian_filter(hole.astype(float), 1.5)[..., None]
    out = out * (1 - m) + fill * m
    # the card without its picture and buttons: the game puts its own there
    parchment = out[745:1110, 1972:1996].mean((0, 1)) * (1 + .012 * clouds[..., None]) + tile
    m = mask([[(1978, 412), (2474, 412), (2474, 724), (1978, 724)], [(2012, 1140), (2446, 1140), (2446, 1346), (2012, 1346)]], soft=7)[..., None]
    out = out * (1 - m) + parchment * m
    # more wood on both sides for wide screens
    a = out[:, 2:58]
    wood_l = np.concatenate([a[:, ::-1] if i % 2 == 0 else a for i in range(7)][::-1], 1)[:, -SIDE:]
    wood_r = wood_l[:, ::-1]
    fade = np.linspace(1, .35, SIDE)[None, :, None]
    out[:, -110:] *= np.linspace(1, .5, 110)[None, :, None]
    wide = np.concatenate([wood_l * fade[:, ::-1], out, wood_r * fade * .5], 1)
    img = Image.fromarray((wide * 255 + .5).clip(0, 255).astype('uint8'))
    img = img.resize((round(img.width * K), round(H * K)), Image.LANCZOS)
    img.save(D + 'cabin.jpg', quality=90)
    free = (inside * (1 - things) * 255).astype('uint8')
    Image.fromarray(free).resize((W // 2, H // 2), Image.LANCZOS).save(D + 'paper.png')
    print('cabin', img.size)


def cut_white(box, name, height, tol=.09, pockets=0):
    """A symbol from the white sheet: white joined to the edge of the box goes away."""
    a = np.asarray(SYMBOLS.crop(box)).astype(float) / 255
    dark = 1 - a.min(2)
    lab, _ = ndimage.label(dark < tol)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    out = np.isin(lab, edge[edge > 0])
    if pockets:  # white shut in: between legs and sticks, in the rigging, inside the rose
        n = np.bincount(lab.ravel())
        n[0] = 0
        out |= np.isin(lab, np.where(n > pockets)[0])
    al = np.where(ndimage.binary_dilation(out, iterations=2), np.clip((dark - .02) / .35, 0, 1), 1.)
    col = np.where(al[..., None] > .02, (a - (1 - al[..., None])) / np.maximum(al[..., None], .02), 0).clip(0, 1)
    save(col, al, name, height)


def cut_poly(img, box, poly, name, height, fade=0, k=2., side=0):
    """A symbol from a painted sample; its foot melts into the paper, and its sides where the sample ended."""
    a = np.asarray(img.crop(box)).astype(float) / 255
    m = mask([poly], k, (0, 0), .7, (box[2] - box[0], box[3] - box[1]))
    if fade:
        rows = np.where(m.max(1) > .5)[0]
        m *= np.clip((rows[-1] - np.arange(m.shape[0])) / fade, 0, 1)[:, None] ** .8
    if side:
        cols = np.where(m.max(0) > .5)[0]
        x = np.arange(m.shape[1])
        t = np.clip(np.minimum(x - cols[0], cols[-1] - x) / side, 0, 1)
        m *= (t * t * (3 - 2 * t))[None, :]
    save(a, m, name, height)


def save(col, al, name, height):
    ys, xs = np.where(al.max(1) > .1)[0], np.where(al.max(0) > .1)[0]
    s = (slice(ys[0], ys[-1] + 1), slice(xs[0], xs[-1] + 1))
    p = np.dstack([col[s] * al[s][..., None], al[s]])
    k = height / p.shape[0]
    n = (max(1, round(p.shape[1] * k)), height)
    q = np.dstack([np.asarray(Image.fromarray(p[..., i].astype('float32')).resize(n, Image.LANCZOS)) for i in range(4)]).clip(0, 1)
    q[..., :3] = np.where(q[..., 3:] > .004, q[..., :3] / np.maximum(q[..., 3:], .004), 0)
    Image.fromarray((q.clip(0, 1) * 255 + .5).astype('uint8')).save(D + name + '.png')
    print(name, n)


table()
sprite(gull, 'gull', (2195, 66, 2485, 370))
sprite(biscuit, 'biscuit', (1742, 468, 1930, 618))
m1 = (1920, 100, 2510, 710)
cut_poly(LANDS, m1, [(425, 830), (500, 750), (605, 688), (660, 700), (735, 635), (808, 585), (870, 640), (945, 685), (1000, 662), (1060, 700), (1148, 725), (1148, 800), (1050, 880), (930, 885), (860, 895), (800, 930), (640, 900), (560, 880)], 'mountain_a', 50, 24, side=26)
cut_poly(LANDS, m1, [(15, 440), (60, 405), (150, 353), (230, 385), (345, 290), (420, 355), (500, 435), (545, 425), (640, 510), (740, 560), (690, 620), (520, 650), (420, 670), (300, 650), (160, 600), (15, 600)], 'mountain_b', 53, 24, side=46)
cut_poly(LANDS, m1, [(15, 1008), (135, 936), (190, 955), (297, 875), (380, 945), (470, 955), (530, 1000), (640, 1045), (600, 1110), (480, 1150), (300, 1150), (120, 1140), (15, 1100)], 'mountain_c', 44, 20, side=46)
cut_poly(LANDS, (1040, 120, 1270, 300), [(90, 130), (105, 85), (145, 62), (180, 85), (189, 145), (178, 172), (155, 178), (158, 206), (130, 206), (132, 178), (98, 172)], 'leafy_a', 20, 0, 3.)
cut_poly(LANDS, (1040, 120, 1270, 300), [(208, 230), (215, 180), (235, 160), (235, 130), (283, 105), (328, 130), (330, 165), (355, 200), (357, 235), (335, 275), (298, 280), (302, 324), (262, 322), (268, 280), (222, 270)], 'leafy_b', 23, 0, 3.)
cut_poly(LANDS, (1040, 120, 1270, 300), [(384, 150), (392, 95), (445, 55), (510, 90), (513, 150), (495, 190), (465, 200), (466, 236), (438, 236), (440, 200), (400, 190)], 'leafy_c', 21, 0, 3.)
t = (1320, 480, 1600, 710)
cut_poly(LANDS, t, [(1310 - 700, 225), (1330 - 700, 300), (1345 - 700, 370), (1360 - 700, 405), (1310 - 700, 415), (1265 - 700, 405), (1285 - 700, 350), (1295 - 700, 290)], 'conifer_a', 21, 0, 2.5)
cut_poly(LANDS, t, [(1203 - 700, 212), (1225 - 700, 300), (1240 - 700, 370), (1256 - 700, 438), (1210 - 700, 445), (1208 - 700, 490), (1186 - 700, 490), (1188 - 700, 445), (1150 - 700, 435), (1170 - 700, 370), (1190 - 700, 290)], 'conifer_b', 24, 0, 2.5)
# foam (waterfall, whirlpool) and smoke stay white
POCKETS = ('scouts', 'rose', 'cog', 'caravel', 'brig', 'galleon', 'stones', 'wreck', 'oak', 'pin')
for name, box, h in [('camp', (85, 100, 425, 330), 90), ('rose', (90, 1145, 315, 1412), 190), ('serpent', (70, 940, 410, 1130), 96), ('whale', (465, 940, 785, 1130), 80),
                     ('cog', (70, 695, 315, 905), 92), ('ribbon', (1080, 1250, 1385, 1342), 60), ('ribbon_long', (1412, 1245, 1752, 1342), 60), ('paws', (1935, 960, 2205, 1145), 84), ('puff', (1565, 940, 1890, 1150), 110),
                     ('hamlet', (465, 85, 845, 348), 170), ('village', (880, 70, 1325, 348), 190), ('port', (1345, 50, 1845, 392), 210), ('city', (1858, 40, 2505, 391), 220), ('question', (2250, 935, 2495, 1150), 150),
                     ('pin', (2195, 1225, 2300, 1365), 60), ('caravel', (370, 685, 632, 905), 98), ('brig', (662, 685, 950, 905), 104), ('galleon', (985, 665, 1300, 916), 118),
                     ('scouts', (1640, 715, 1875, 890), 120), ('sleepers', (1932, 712, 2236, 905), 100), ('ruin', (825, 395, 1090, 642), 130), ('stones', (1112, 425, 1480, 636), 100),
                     ('waterfall', (1508, 408, 1792, 658), 124), ('oak', (1845, 388, 2148, 655), 130), ('spring', (2192, 428, 2492, 642), 104), ('wreck', (1192, 945, 1518, 1152), 104), ('whirlpool', (832, 970, 1158, 1148), 84)]:
    cut_white(box, name, h, pockets=0 if name not in POCKETS else 150 if name == 'wreck' else 20)
# the chosen pin has a golden head
pin = np.asarray(Image.open(D + 'pin.png')).copy()
blue = pin[..., 2].astype(int) > pin[..., 0].astype(int) + 6
pin[blue] = np.dstack([np.clip(pin[..., 2] * 1.5 + 50., 0, 255), np.clip(pin[..., 2] * 1.25 + 25., 0, 255), np.clip(pin[..., 0] * .9, 0, 255), pin[..., 3]]).astype('uint8')[blue]
Image.fromarray(pin).save(D + 'pin_gold.png')
# a rock, from the card
r = np.asarray(TABLE.crop((2014, 822, 2072, 874))).astype(float) / 255
m = mask([[(5, 30), (16, 14), (30, 7), (44, 14), (52, 32), (50, 40), (36, 46), (14, 44), (5, 38)]], 1., (0, 0), .8, (58, 52))
save(r, m, 'rock', 48)
