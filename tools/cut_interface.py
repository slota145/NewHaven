"""Cuts the parts of the interface out of the concept pictures (assets/concepts/ui) and prepares the pictures made by
tools/make_icons.gd. Usage: python3 tools/cut_interface.py <folder with the pictures of make_icons.gd>   (Pillow, NumPy, SciPy)
With the word letters instead of a folder: only the pictures of the letters and the book.
Everything goes to assets/ui/: frames as big as on a 1280 x 720 screen, symbols and pictures twice as big."""
import glob, os, sys
import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
C, D = os.path.join(ROOT, 'assets/concepts/ui/'), os.path.join(ROOT, 'assets/ui/')
PARTS, SYMBOLS, SCREEN, MENU, BACK = (Image.open(C + n + '_v01.jpg').convert('RGB') for n in ('parts', 'symbols', 'screen', 'menu', 'menu_back'))


def cut(img, box):
    """Without the magenta: colours multiplied by alpha, floats."""
    a = np.asarray(img.crop(box)).astype(float) / 255
    m = np.clip(np.minimum(a[..., 0], a[..., 2]) - a[..., 1], 0, 1)
    al = np.clip(1 - (m - .14) / .5, 0, 1)[..., None]
    c = np.where(al > .02, (a - np.array([1, 0, 1.]) * (1 - al)) / np.maximum(al, .02), 0).clip(0, 1)
    return np.dstack([c * al, al])


def thinner(p, by=5):
    """Less of the edge, where the magenta has mixed with the dark outline."""
    al = np.asarray(Image.fromarray((p[..., 3] * 255).astype('uint8')).filter(ImageFilter.MinFilter(by))) / 255.
    k = (al / np.maximum(p[..., 3], 1e-3)).clip(0, 1)[..., None]
    return p * k


def trim(p):
    ys, xs = np.where((p[..., 3] > .5).any(1))[0], np.where((p[..., 3] > .5).any(0))[0]
    return p[max(ys[0] - 1, 0):ys[-1] + 2, max(xs[0] - 1, 0):xs[-1] + 2]


def scaled(p, k):
    h, w = p.shape[:2]
    n = (max(1, round(w * k)), max(1, round(h * k)))
    q = np.dstack([np.asarray(Image.fromarray(p[..., i].astype('float32')).resize(n, Image.BOX if k <= .6 else Image.LANCZOS)) for i in range(4)])
    al = np.where(q[..., 3:] < .06, 0, q[..., 3:])
    return Image.fromarray((np.dstack([np.where(al > 0, q[..., :3] / np.maximum(q[..., 3:], 1e-3), 0), al]).clip(0, 1) * 255 + .5).astype('uint8'))


def rgba(img, box, mask=None):
    a = np.asarray(img.crop(box)).astype(float) / 255
    al = np.ones(a.shape[:2] + (1,)) if mask is None else mask
    return np.dstack([a * al, al])


def frames(kind, normal, gold, pressed):
    """The golden one has a glow that mixes with the background: it takes the outline of the plain one."""
    w, h = normal[2] - normal[0], normal[3] - normal[1]
    plain = thinner(cut(PARTS, normal))
    scaled(plain, .5).save(D + kind + '.png')
    if gold:
        scaled(rgba(PARTS, (gold[0], gold[1], gold[0] + w, gold[1] + h), plain[..., 3:]), .5).save(D + kind + '_gold.png')
    if pressed:
        scaled(rgba(PARTS, (pressed[0], pressed[1], pressed[0] + w, pressed[1] + h), plain[..., 3:]), .5).save(D + kind + '_pressed.png')
        off = plain.copy()
        grey = off[..., :3].mean(2, keepdims=True)
        off[..., :3] = (off[..., :3] * .35 + grey * .65) * .8
        off *= .92
        scaled(off, .5).save(D + kind + '_off.png')


def shapes():
    frames('button', (48, 616, 634, 743), (681, 616), (1311, 616))
    frames('round', (48, 780, 197, 931), (250, 780), (453, 780))
    frames('card', (1014, 964, 1286, 1288), (1335, 964), None)
    scaled(trim(thinner(cut(PARTS, (1015, 30, 1775, 500)))), .5).save(D + 'parchment.png')
    scaled(trim(thinner(cut(PARTS, (1800, 30, 2545, 500)))), .5).save(D + 'wood.png')
    scaled(trim(thinner(cut(PARTS, (36, 958, 964, 1082)))), .5).save(D + 'plank.png')
    # the round brass frame without its foot
    ring = PARTS.crop((1208, 773, 1368, 933)).convert('RGBA')
    mask = Image.new('L', (640, 640), 0)
    ImageDraw.Draw(mask).ellipse((8, 8, 631, 631), fill=255)
    ring.putalpha(mask.resize((160, 160), Image.LANCZOS))
    ring.save(D + 'ring.png')
    # the chest: its rim and its front, from the free places between the buttons of the whole screen
    top, low, rim = 972, 1159, 1014
    pieces = [SCREEN.crop((711, top, 775, low)), SCREEN.crop((926, top, 950, low)), SCREEN.crop((1802, top, 1867, low))]
    chest = Image.new('RGBA', (sum(p.width for p in pieces), low - top))
    x = 0
    for p in pieces:
        chest.paste(p, (x, 0))
        x += p.width
    for y in range(rim - top, chest.height):
        for x in list(range(0, 23)) + list(range(chest.width - 23, chest.width)):
            chest.putpixel((x, y), (0, 0, 0, 0))
    chest.resize((chest.width // 2, chest.height // 2), Image.BOX).save(D + 'chest.png')


def controls():
    """Ribbon, seal, tabs, bars, sliders and check boxes."""
    scaled(trim(thinner(cut(PARTS, (1660, 1120, 2315, 1280)))), .5).save(D + 'ribbon.png')
    scaled(trim(thinner(cut(PARTS, (2345, 1105, 2540, 1295)))), .5).save(D + 'seal.png')
    scaled(trim(thinner(cut(PARTS, (1690, 966, 2095, 1056)))), .5).save(D + 'tab.png')
    scaled(trim(thinner(cut(PARTS, (2098, 954, 2508, 1056)), 15)), .5).save(D + 'tab_gold.png')
    scaled(trim(thinner(cut(PARTS, (964, 1316, 1519, 1412)))), .36).save(D + 'bar.png')
    # what fills the bar: gold with a clear edge as wide as the frame
    gold = PARTS.crop((1650, 1345, 1690, 1383)).resize((40, 13), Image.BOX).convert('RGBA')
    fill = Image.new('RGBA', (56, 27))
    fill.paste(gold, (8, 7))
    fill.save(D + 'bar_fill.png')
    knob = PARTS.crop((737, 1329, 805, 1403)).convert('RGBA')
    mask = Image.new('L', (68 * 4, 74 * 4), 0)
    w, h, c = 68 * 4 - 5, 74 * 4 - 5, 76
    ImageDraw.Draw(mask).polygon([(c, 4), (w - c, 4), (w, c), (w, h - c), (w - c, h), (c, h), (4, h - c), (4, c)], fill=255)
    knob.putalpha(mask.resize(knob.size, Image.LANCZOS))
    knob.resize((41, 44), Image.LANCZOS).save(D + 'knob.png')
    for n, x in (('check_off', 2148), ('check_on', 2279)):
        scaled(thinner(cut(PARTS, (x, 1312, x + 102, 1412)), 3), .42).save(D + n + '.png')


def menu():
    """The hanging sign (beam and board apart), the buttons and the living picture behind them."""
    a, b = (np.asarray(i).astype(float) for i in (MENU, BACK))
    box = (0, 48, 700, 462)
    part = a[box[1]:box[3], box[0]:box[2]]
    r, g, bl = part[..., 0], part[..., 1], part[..., 2]
    differs = np.abs(part - b[box[1]:box[3], box[0]:box[2]]).max(2)
    wood = (differs > 26) & (r > bl * 1.12) & (r > g * 1.05)
    wood = ndimage.binary_closing(wood, iterations=4)
    wood = ndimage.binary_opening(ndimage.binary_fill_holes(wood), iterations=3)
    lab, n = ndimage.label(wood)
    sizes = ndimage.sum(wood, lab, range(1, n + 1))
    wood = np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 3000])
    # the board is a plain shape: no holes, no loose edges
    al = ndimage.gaussian_filter(wood.astype(float), 1.1)
    al = ((al - .45) / .5).clip(0, 1)
    out = Image.fromarray(np.dstack([part, al * 255]).round().astype('uint8'))
    # the forest between the ropes is not wood; the ropes hang from the beam at 90
    line = 90
    beam, board = np.asarray(out).copy(), np.asarray(out).copy()
    rope = np.abs(xs := np.arange(part.shape[1]) - 220) < 24, np.abs(xs - 361) < 24
    beam[81:, 160:][:, ~(rope[0] | rope[1])[160:]] = 0
    beam[line:, 160:] = 0
    beam[125:, 105:] = 0
    board[:line] = 0
    thin = np.abs(xs - 1) < 17, np.abs(xs - 358) < 17
    board[:139][:, ~(thin[0] | thin[1])] = 0
    green = (g > r * .92) | (r + g + bl < 90)
    board[:139][green[:139]] = 0
    board[:, :112] = 0
    Image.fromarray(beam).save(D + 'menu_beam.png')
    Image.fromarray(board).save(D + 'menu_sign.png')
    w, h, c = 437, 80, 15
    mask = Image.new('L', (w * 4, h * 4), 0)
    ImageDraw.Draw(mask).polygon([(x * 4, y * 4) for x, y in ((c, 1), (w - c, 1), (w - 2, c), (w - 2, h - c), (w - c, h - 2), (c, h - 2), (1, h - c), (1, c))], fill=255)
    for name, place in (('menu_button', (180, 592, 617, 672)), ('menu_button_gold', (179, 491, 619, 577))):
        s = MENU.crop(place).resize((w, h), Image.LANCZOS).convert('RGBA')
        s.putalpha(mask.resize((w, h), Image.LANCZOS))
        s.resize((270, 50), Image.LANCZOS).save(D + name + '.png')
    # painted gulls out of the sky: real ones fly there
    k = 2576 / 2000
    back = b.copy()
    for x, y, rx, ry in ((1362, 112, 24, 16), (1558, 160, 28, 18), (1487, 201, 36, 26), (1874, 181, 42, 24), (1508, 310, 28, 15)):
        x0, x1, y0, y1 = int((x - rx) * k), int((x + rx) * k), int((y - ry) * k), int((y + ry) * k)
        t = np.linspace(0, 1, x1 - x0)[None, :, None]
        left, right = back[y0:y1, x0 - 6:x0].mean(1, keepdims=True), back[y0:y1, x1:x1 + 6].mean(1, keepdims=True)
        soft = ndimage.gaussian_filter1d(left * (1 - t) + right * t, 3, axis=0)
        back[y0:y1, x0:x1] = soft + np.random.default_rng(1).normal(0, 1.2, soft.shape)
    H = 1152
    Image.fromarray(back[:H].clip(0, 255).astype('uint8')).save(D + 'menu_back.jpg', quality=93)
    # what moves: red = water, green = the brig
    f = back[:H]
    r, g, bl = f[..., 0], f[..., 1], f[..., 2]
    yy, xx = np.mgrid[0:H, 0:2576] / k
    water = (bl > r + 12) & (yy > 268) & (xx > 820)
    water = ndimage.binary_opening(water, iterations=2)
    water = ndimage.gaussian_filter(ndimage.binary_erosion(ndimage.binary_closing(water, iterations=3), iterations=5).astype(float), 5)
    def spot(cx, cy, rx, ry, soft):
        d = np.maximum(np.abs(xx - cx) / rx, np.abs(yy - cy) / ry)
        return (1 - (d - 1) / soft).clip(0, 1) ** 1.0
    ship = spot(1672, 440, 236, 300, .22)
    water *= 1 - ship * (yy < 690)
    m = np.dstack([water, ship, water * 0]).clip(0, 1) * 255
    Image.fromarray(m.astype('uint8')).resize((644, 288), Image.BOX).save(D + 'menu_mask.png')


def gulls(folder):
    """All the pictures of the gull on one sheet: a row for every position of the wings."""
    fs = sorted(glob.glob(folder + '/gull_*.png'))
    if fs:
        turns, flaps = 16, len(fs) // 16
        sheet = Image.new('RGBA', (turns * 80, flaps * 80))
        for i, f in enumerate(fs):
            im = ImageEnhance.Brightness(Image.open(f).convert('RGBA')).enhance(1.3).resize((80, 80), Image.LANCZOS)
            sheet.paste(im, (i // flaps * 80, i % flaps * 80))
        sheet.save(D + 'gulls.png')


def symbols():
    names = 'road house bread hammer anchor flowers spring summer autumn winter moon bell people heart cradle rings book letter pause play fast gear speaker note'.split()
    for i, n in enumerate(names):
        x, y = [90, 505, 905, 1310, 1705, 2105][i % 6], [50, 390, 745, 1090][i // 6]
        p = trim(cut(SYMBOLS, (x, y, x + 390, y + (330 if i // 6 < 3 else 320))))
        s = scaled(p, 92 / max(p.shape[:2]))
        if n in ('pause', 'play'):  # they lie on wood: nearly cream
            s = Image.composite(Image.blend(s, Image.new('RGBA', s.size, (255, 241, 214, 255)), .72), Image.new('RGBA', s.size), s.getchannel('A'))
        o = Image.new('RGBA', (96, 96))
        o.paste(s, ((96 - s.width) // 2, (96 - s.height) // 2))
        o.save(D + 'symbols/' + n + '.png')


def pictures(folder):
    for f in sorted(glob.glob(folder + '/*.png')):
        n = os.path.basename(f)
        if n.startswith('gull_'):
            continue
        good = n.startswith('good_')
        symbol = n.startswith('symbol_')
        size, line = (80, 3) if good else (96, 3) if symbol else (208, 0)
        im = Image.open(f).convert('RGBA')
        im = im.crop(im.getbbox())
        im = ImageEnhance.Color(ImageEnhance.Brightness(im).enhance(1.22)).enhance(1.12)
        k = (size - 2 * line) / max(im.size)
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        o = Image.new('RGBA', (size, size))
        o.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
        if good or symbol:  # a dark outline like that of the symbols
            edge = o.getchannel('A').filter(ImageFilter.MaxFilter(2 * line - 1)).filter(ImageFilter.GaussianBlur(.6))
            back = Image.new('RGBA', o.size, (74, 44, 26, 0))
            back.putalpha(edge)
            o = Image.alpha_composite(back, o)
        if n == 'road_remove.png':
            big = Image.new('RGBA', (size * 4, size * 4))
            d = ImageDraw.Draw(big)
            for w, c in ((92, (90, 26, 22, 255)), (62, (206, 62, 48, 255))):
                for a, b in (((250, 250), (582, 582)), ((582, 250), (250, 582))):
                    d.line((a, b), fill=c, width=w)
            o = Image.alpha_composite(o, big.resize(o.size, Image.LANCZOS))
        o.save(D + ('symbols/' + n[7:] if symbol else 'icons/' + n))


def letters():
    """Letters from the Old Continent: paper, envelopes, seals, a coin, and the people who write them in round brass frames."""
    parts = Image.open(C + 'letters_parts_v01.jpg').convert('RGB')
    os.makedirs(D + 'letters', exist_ok=True)
    for n, box, k in (('paper', (716, 496, 1068, 736), .7), ('sealed', (1108, 494, 1468, 740), .75), ('opened', (1504, 494, 1860, 740), .75)):
        scaled(trim(thinner(cut(parts, box), 7)), k).save(D + 'letters/' + n + '.png')
    for i, n in enumerate(('crown', 'sun', 'ship', 'ladle', 'heart')):
        x = 900 + round(i * 157.3)
        scaled(trim(thinner(cut(parts, (x, 1278, x + 148, 1428)))), .75).save(D + 'letters/seal_' + n + '.png')
    for name, box, size in (('symbols/letter_new', (1578, 1154, 1704, 1252), 96), ('symbols/gold', (1292, 1139, 1420, 1269), 96), ('icons/good_gold', (1434, 1144, 1562, 1266), 80)):
        p = trim(thinner(cut(parts, box), 7))
        s = scaled(p, (size - 4) / max(p.shape[:2]))
        o = Image.new('RGBA', (size, size))
        o.paste(s, ((size - s.width) // 2, (size - s.height) // 2))
        o.save(D + name + '.png')
    people = Image.open(os.path.join(ROOT, 'assets/concepts/people/letter_writers_v01.jpg')).convert('RGB')
    a = np.asarray(people).astype(float)
    far = np.abs(a - 228).max(2) < 20
    lab, _ = ndimage.label(far)
    ground = lab == lab[5, 5]
    alpha = ndimage.gaussian_filter((~ndimage.binary_dilation(ground, iterations=2)).astype(float), 1)
    ring = PARTS.crop((1208, 773, 1368, 933)).convert('RGBA').resize((240, 240), Image.LANCZOS)
    yy, xx = np.mgrid[0:240, 0:240] - 119.5
    r = np.hypot(xx, yy)
    backs = {'king': '#7a2f35', 'cook': '#4f7a6a', 'aunt': '#7d6a9a', 'captain': '#5f8fa8', 'merchant': '#b98a4a', 'builder': '#5f7f9a', 'scholar': '#8a9a5a', 'admiral': '#a8604a'}
    for n, (x0, y0, x1) in {'king': (94, 182, 458), 'cook': (707, 180, 1081), 'aunt': (1328, 220, 1664), 'captain': (1921, 206, 2290),
            'merchant': (95, 799, 442), 'builder': (711, 842, 1078), 'scholar': (1332, 829, 1662), 'admiral': (1915, 800, 2295)}.items():
        side, left, top = 392, (x0 + x1 - 392) // 2, y0 - 26
        if n == 'admiral':  # with the cat on his shoulder
            side, left, top = 440, 1872, y0 - 30
        box = (left, top, left + side, top + side)
        face, al = people.crop(box), Image.fromarray((alpha * 255).astype('uint8')).crop(box)
        back = np.array([int(backs[n][i:i + 2], 16) for i in (1, 3, 5)], float)
        disc = Image.fromarray((back * (1.18 - r[..., None] / 120 * .4)).clip(0, 255).astype('uint8')).convert('RGBA')
        disc.paste(face.resize((204, 204), Image.LANCZOS), (18, 22), al.resize((204, 204), Image.LANCZOS))
        out = np.asarray(disc).astype(float).copy()
        rim = np.asarray(ring).astype(float)
        k = ((r - 92) / 2).clip(0, 1)[..., None]
        out[..., :3] = out[..., :3] * (1 - k) + rim[..., :3] * k
        out[..., 3] = (117 - r).clip(0, 1) * 255
        Image.fromarray(out.astype('uint8')).resize((176, 176), Image.LANCZOS).save(D + 'letters/' + n + '.png')


def book():
    """The Book of Privileges: the open book, bookmarks, medallions, symbols, and the pictures of its pages
    (tools/screenshot.gd, part book_pictures, saves them; here only the plan of the ship is drawn, from the concept)."""
    parts = Image.open(C + 'letters_parts_v01.jpg').convert('RGB')
    os.makedirs(D + 'book', exist_ok=True)
    p = scaled(trim(thinner(cut(parts, (708, 30, 1446, 474)))), 1)
    p.resize((1060, 570), Image.LANCZOS).save(D + 'book/open.png')
    for i, n in enumerate(('port', 'fields', 'crafts', 'town', 'beauty')):
        x = 608 + round(i * 279.3)
        scaled(trim(thinner(cut(parts, (x, 756, x + 122, 912)))), .8).save(D + 'book/mark_' + n + '.png')
        scaled(trim(thinner(cut(parts, (x + 120, 756, x + 242, 964)))), .8).save(D + 'book/mark_' + n + '_on.png')
    for i, n in enumerate(('planned', 'open', 'chosen', 'granted')):
        x = 604 + round(i * 165.6)
        scaled(trim(thinner(cut(parts, (x, 976, x + 146, 1122)), 9)), 1).resize((128, 128), Image.LANCZOS).save(D + 'book/medal_' + n + '.png')
    # the plan of the ship: ink on old paper
    sheet = Image.open(os.path.join(ROOT, 'assets/concepts/ships/brig_sheet_v01.jpg')).convert('L')
    page = Image.new('L', (800, 280), int(np.median(sheet)))
    for box, at, size in (((225, 745, 700, 1092), (24, 14), (345, 252)), ((880, 745, 1066, 1092), (390, 14), (135, 252)), ((1450, 850, 1985, 1024), (540, 75), (246, 80))):
        page.paste(sheet.crop(box).resize(size, Image.LANCZOS), at)
    g = np.asarray(page).astype(float)
    dark = ndimage.maximum_filter(g, 3) - g  # edges as pen strokes
    ink = (np.clip(dark / 110, 0, 1) * .85 + np.clip((205 - g) / 205, 0, 1) * .22).clip(0, .9)
    yy, xx = np.mgrid[0:280, 0:800]
    ink = np.maximum(ink, .09 * ((xx % 40 == 0) | (yy % 40 == 0)))[..., None]
    paper = np.array([233, 212, 170.]) * (1 - .1 * (np.hypot((xx - 400) / 400, (yy - 140) / 140) ** 3)[..., None])
    Image.fromarray((paper * (1 - ink) + np.array([70, 42, 28.]) * ink).clip(0, 255).astype('uint8')).save(D + 'book/ship_plan.png')
    for name, box in (('wheat', (736, 1138, 856, 1268)), ('rose', (1166, 1136, 1266, 1268)), ('ship', (1856, 1134, 1990, 1270)), ('crate', (1728, 1132, 1834, 1270))):
        q = trim(thinner(cut(parts, box), 7))
        s = scaled(q, 92 / max(q.shape[:2]))
        o = Image.new('RGBA', (96, 96))
        o.paste(s, ((96 - s.width) // 2, (96 - s.height) // 2))
        o.save(D + 'symbols/' + name + '.png')


for sub in ('symbols', 'icons'):
    os.makedirs(D + sub, exist_ok=True)
letters()
book()
if sys.argv[1:2] == ['book']:  # and the pictures from the game: a strip of the middle
    for n in ('deep_harbour', 'big_fields', 'black_powder'):
        p = Image.open(os.path.join(sys.argv[2], n + '.png')).convert('RGB')
        w = p.width
        h = round(w * .35)
        top = (p.height - h) // 2
        p.crop((0, top, w, top + h)).resize((800, 280), Image.LANCZOS).save(D + 'book/' + n + '.png')
    sys.exit()
if sys.argv[1:] == ['letters']:  # only these
    sys.exit()
shapes()
controls()
menu()
symbols()
if len(sys.argv) > 1:
    pictures(sys.argv[1])
    gulls(sys.argv[1])
