"""Draws the LittleRoots mark and every icon, splash and store graphic from it. Run from the project root: python3 tool/make_icons.py"""
import json, os
from PIL import Image, ImageDraw, ImageFont

FOREST, SAGE, CREAM, WOOD = '#526D50', '#8FA67F', '#FAF6ED', '#A57F5B'
SS = 4


def bez(p0, p1, p2, p3, n=48):
    return [tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3)) for t in (i / n for i in range(n + 1))]


def stroke(d, pts, w0, w1, col, m):
    for i, (x, y) in enumerate(pts):
        r = (w0 + (w1 - w0) * i / (len(pts) - 1)) / 2
        d.ellipse([m(x - r, y - r), m(x + r, y + r)], fill=col)


def mark(size, scale=1.0, mono=None):
    """Two leaves opening above three roots, on a 100-unit square."""
    n = size * SS
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = n / 100 * scale
    m = lambda x, y: (n / 2 + (x - 50) * k, n / 2 + (y - 50) * k)
    leaf1, leaf2, stem, root = (mono,) * 4 if mono else (FOREST, SAGE, FOREST, WOOD)
    line = lambda a, b, c, e, w0, w1, col: stroke(d, bez(a, b, c, e, 160), w0, w1, col, m)
    line((50, 62), (50, 74), (50, 84), (50, 95), 5, 2.2, root)
    line((50, 62), (48, 74), (38, 76), (27, 86), 5, 2.2, root)
    line((50, 62), (52, 74), (62, 76), (73, 86), 5, 2.2, root)
    line((50, 63), (50, 54), (50, 48), (50, 38), 5, 5, stem)
    for flip, col in ((1, leaf1), (-1, leaf2)):
        f = lambda x: 50 + (x - 50) * flip
        out = bez((f(50), 46), (f(50), 22), (f(68), 9), (f(91), 8)) + bez((f(91), 8), (f(93), 32), (f(76), 48), (f(50), 46))
        d.polygon([m(*p) for p in out], fill=col)
    return im.resize((size, size), Image.LANCZOS)


def tile(size, scale, bg=CREAM):
    im = Image.new('RGBA', (size, size), bg)
    im.alpha_composite(mark(size, scale))
    return im


def save(im, path, rgb=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (im.convert('RGB') if rgb else im).save(path)


save(mark(640), 'assets/brand/logo.png')
R = 'android/app/src/main/res'
for name, f in (('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)):
    save(tile(int(48 * f), .74), f'{R}/mipmap-{name}/ic_launcher.png')
    # Adaptive layers are 108 dp; only the middle 66 dp is always visible.
    save(mark(int(108 * f), .5), f'{R}/mipmap-{name}/ic_launcher_foreground.png')
    save(mark(int(108 * f), .5, '#000000'), f'{R}/mipmap-{name}/ic_launcher_monochrome.png')
    save(mark(int(144 * f), .8), f'{R}/drawable-{name}/splash_logo.png')
save_xml = lambda p, s: (os.makedirs(os.path.dirname(p), exist_ok=True), open(p, 'w').write(s))
save_xml(f'{R}/mipmap-anydpi-v26/ic_launcher.xml', '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/cream"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''')
A = 'ios/Runner/Assets.xcassets'
for i in json.load(open(f'{A}/AppIcon.appiconset/Contents.json'))['images']:
    px = round(float(i['size'].split('x')[0]) * int(i.get('scale', '1x')[0]))
    save(tile(px, .74), f"{A}/AppIcon.appiconset/{i['filename']}", rgb=True)
for s, x in ((1, ''), (2, '@2x'), (3, '@3x')):
    save(mark(160 * s), f'{A}/LaunchImage.imageset/LaunchImage{x}.png')
save(tile(512, .74), 'docs/store/graphics/icon-512.png', rgb=True)
save(tile(1024, .74), 'docs/store/graphics/icon-1024.png', rgb=True)

g = Image.new('RGBA', (1024, 500), CREAM)
d = ImageDraw.Draw(g)
d.rectangle([0, 410, 1024, 430], fill='#DFC5A5'); d.rectangle([0, 430, 1024, 500], fill='#C6A17D')
x = 520
for o, s in (('jug', 150), ('globe', 170), ('seedling', 150)):
    im = Image.open(f'assets/objects/{o}.webp').convert('RGBA').resize((s, s), Image.LANCZOS)
    box = im.getbbox()
    g.alpha_composite(im, (x, 414 - box[3])); x += s + 8
g.alpha_composite(mark(190), (60, 70))
F = lambda n, s: ImageFont.truetype(f'assets/fonts/Andika-{n}.ttf', s)
d.text((270, 88), 'LittleRoots', font=F('Bold', 82), fill='#343B32')
d.text((274, 204), 'Grow naturally. Learn independently.', font=F('Regular', 34), fill='#5F665B')
save(g, 'docs/store/graphics/feature-1024x500.png', rgb=True)
