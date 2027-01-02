# Trims the pictures of make_smithy_icons.gd make_pot_icons.gd or make_bread_icons.gd (folder given) and puts them into assets/ui, with a dark outline like the others.
import sys, os
from PIL import Image, ImageFilter
UI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/ui')
for name, folder, size in [('forged_hook', 'icons', 160), ('forged_shoe', 'icons', 160), ('forged_axe', 'icons', 160), ('forged_sword', 'icons', 160), ('bellows', 'symbols', 96), ('grindstone', 'symbols', 96)] + [(f'thrown_{k}', 'icons', 160) for k in ('bowl', 'jug', 'vase', 'own')] + [(f'baked_{k}', 'icons', 160) for k in ('loaf', 'braid', 'pretzel', 'own')]:
    if not os.path.exists(f'{sys.argv[1]}/{name}.png'):
        continue
    p = Image.open(f'{sys.argv[1]}/{name}.png').convert('RGBA')
    p = p.crop(p.getbbox())
    inner = size - 8
    k = inner / max(p.size)
    p = p.resize((max(1, round(p.width * k)), max(1, round(p.height * k))), Image.LANCZOS)
    out = Image.new('RGBA', (size, size))
    out.paste(p, ((size - p.width) // 2, (size - p.height) // 2))
    edge = out.getchannel('A').point(lambda a: 255 if a > 90 else 0).filter(ImageFilter.MaxFilter(5))
    dark = Image.new('RGBA', (size, size), (43, 28, 18, 255))
    dark.putalpha(edge)
    Image.alpha_composite(dark, out).save(f'{UI}/{folder}/{name}.png')
