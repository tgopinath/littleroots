"""Makes every icon, splash and store graphic from tool/assets/logo.png. Run from the project root: python3 tool/make_icons.py"""
import json, os
from PIL import Image, ImageDraw, ImageFont

CREAM, SKY = '#FAF6ED', '#BFE3F2'
LOGO = Image.open('tool/assets/logo.png').convert('RGBA')


def mark(size, scale=1.0, mono=None):
    """The sprout with a heart of roots, on a clear square."""
    k = round(size * scale)
    logo = LOGO.resize((k, k), Image.LANCZOS)
    if mono:
        flat = Image.new('RGBA', logo.size, mono)
        flat.putalpha(logo.getchannel('A'))
        logo = flat
    im = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    im.alpha_composite(logo, ((size - k) // 2, (size - k) // 2))
    return im


def tile(size, scale, bg=SKY):
    im = Image.new('RGBA', (size, size), bg)
    im.alpha_composite(mark(size, scale))
    return im


def save(im, path, rgb=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (im.convert('RGB') if rgb else im).save(path)


save(mark(640), 'assets/brand/logo.png')
R = 'android/app/src/main/res'
for name, f in (('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)):
    save(tile(int(48 * f), .8), f'{R}/mipmap-{name}/ic_launcher.png')
    # Adaptive layers are 108 dp; only the middle 66 dp is always visible.
    save(mark(int(108 * f), .47), f'{R}/mipmap-{name}/ic_launcher_foreground.png')
    save(mark(int(108 * f), .47, '#000000'), f'{R}/mipmap-{name}/ic_launcher_monochrome.png')
    save(mark(int(144 * f), .8), f'{R}/drawable-{name}/splash_logo.png')
save_xml = lambda p, s: (os.makedirs(os.path.dirname(p), exist_ok=True), open(p, 'w').write(s))
save_xml(f'{R}/mipmap-anydpi-v26/ic_launcher.xml', '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/sky"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''')
A = 'ios/Runner/Assets.xcassets'
for i in json.load(open(f'{A}/AppIcon.appiconset/Contents.json'))['images']:
    px = round(float(i['size'].split('x')[0]) * int(i.get('scale', '1x')[0]))
    save(tile(px, .8), f"{A}/AppIcon.appiconset/{i['filename']}", rgb=True)
for s, x in ((1, ''), (2, '@2x'), (3, '@3x')):
    save(mark(160 * s), f'{A}/LaunchImage.imageset/LaunchImage{x}.png')
save(tile(512, .8), 'docs/store/graphics/icon-512.png', rgb=True)
save(tile(1024, .8), 'docs/store/graphics/icon-1024.png', rgb=True)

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
