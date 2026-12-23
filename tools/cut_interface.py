"""Cuts the parts of the interface out of the concept pictures (assets/concepts/ui) and prepares the pictures made by
tools/make_icons.gd. Usage: python3 tools/cut_interface.py <folder with the pictures of make_icons.gd>   (Pillow, NumPy)
Everything goes to assets/ui/: frames as big as on a 1280 x 720 screen, symbols and pictures twice as big."""
import glob, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
C, D = os.path.join(ROOT, 'assets/concepts/ui/'), os.path.join(ROOT, 'assets/ui/')
PARTS, SYMBOLS, SCREEN = (Image.open(C + n + '_v01.jpg').convert('RGB') for n in ('parts', 'symbols', 'screen'))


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
        good = n.startswith('good_')
        size, line = (80, 3) if good else (208, 0)
        im = Image.open(f).convert('RGBA')
        im = im.crop(im.getbbox())
        im = ImageEnhance.Color(ImageEnhance.Brightness(im).enhance(1.22)).enhance(1.12)
        k = (size - 2 * line) / max(im.size)
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        o = Image.new('RGBA', (size, size))
        o.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
        if good:  # a dark outline like that of the symbols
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
        o.save(D + 'icons/' + n)


for sub in ('symbols', 'icons'):
    os.makedirs(D + sub, exist_ok=True)
shapes()
symbols()
if len(sys.argv) > 1:
    pictures(sys.argv[1])
