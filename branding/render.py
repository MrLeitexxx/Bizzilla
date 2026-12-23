"""Draws the icon and makes every size of it: python branding/render.py
Needs Pillow (pip install pillow)."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
APP = HERE.parent / 'apps/bizzilla'
RES = APP / 'android/app/src/main/res'
DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}

TEAL, CORAL, LIGHT = '#00565A', '#FF8A73', '#FFD9CC'
HEART = ['.ab.bb.',
         'aabbbbb',
         'abbbbbb',
         '.bbbbb.',
         '..bbb..',
         '...b...']
SHARP = 8  # Drawn this much larger, and then reduced for smooth edges.


def heart(image, cx, cy, size, dark=CORAL, light=LIGHT):
    """A heart of cross stitches, centred on cx, cy and [size] wide."""
    draw = ImageDraw.Draw(image)
    cell = size / 7
    r, half = cell * .33, cell * .17
    for y, row in enumerate(HEART):
        for x, kind in enumerate(row):
            if kind == '.':
                continue
            color = light if kind == 'a' else dark
            mx, my = cx + (x - 3) * cell, cy + (y - 2.5) * cell
            for s in (1, -1):
                ends = [(mx - r, my - s * r), (mx + r, my + s * r)]
                draw.line(ends, fill=color, width=round(half * 2))
                for ex, ey in ends:
                    draw.ellipse((ex - half, ey - half, ex + half, ey + half), fill=color)


def icon(size, share, background=None, colors=(CORAL, LIGHT)):
    """[background] is None, 'square' or 'round'. The heart is [share] wide."""
    big = size * SHARP
    image = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    if background == 'square':
        draw.rectangle((0, 0, big, big), fill=TEAL)
    elif background == 'round':
        edge = big * .03
        draw.rounded_rectangle((edge, edge, big - edge, big - edge), big * .21, fill=TEAL)
    heart(image, big / 2, big / 2, big * share, *colors)
    return image.resize((size, size), Image.LANCZOS)


def banner(width, height):
    image = Image.new('RGB', (width * 4, height * 4), TEAL)
    heart(image, 860, 1000, 1160)
    draw = ImageDraw.Draw(image)
    draw.text((1640, 1000), 'Bizzilla', 'white', ImageFont.truetype('seguisb.ttf', 416), anchor='ls')
    draw.text((1660, 1240), 'Turn your photos into cross stitch patterns', 'white',
              ImageFont.truetype('segoeui.ttf', 118), anchor='ls')
    return image.resize((width, height), Image.LANCZOS)


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)


save(icon(512, .69, 'square').convert('RGB'), HERE / 'store/icon-512.png')
save(banner(1024, 500), HERE / 'store/feature-graphic.png')
save(icon(192, .74, 'round'), HERE.parent / 'website/icon.png')
for name, scale in DENSITIES.items():
    folder = RES / f'mipmap-{name}'
    save(icon(int(48 * scale), .74, 'round'), folder / 'ic_launcher.png')
    # Android cuts these to any shape, and always shows the middle 61%.
    save(icon(int(108 * scale), .5), folder / 'ic_launcher_foreground.png')
    save(icon(int(108 * scale), .5, colors=('white', 'white')), folder / 'ic_launcher_monochrome.png')

sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
images = [icon(size, .8 if size < 40 else .74, 'round') for size in sizes]
images[-1].save(APP / 'windows/runner/resources/app_icon.ico', sizes=[(s, s) for s in sizes],
                append_images=images[:-1])
