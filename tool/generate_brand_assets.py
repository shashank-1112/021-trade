#!/usr/bin/env python3
"""Generates every launcher icon from assets/branding/logo_master.png.

Run from the project root:  python3 tool/generate_brand_assets.py
Requires Pillow (pip install pillow). Not needed to build or run the app;
the generated PNGs are committed.

The master is a 1254 px rounded-square artwork with black corners outside
the shape. The gold glyphs are lifted onto transparency (alpha recovered
from the off-white background, so anti-aliased edges stay smooth) and then
recomposed per platform on the brand off-white (#FAF7F0):

- iOS: full-bleed opaque squares (iOS applies its own mask).
- Android: adaptive icon (off-white background colour + glyph foreground
  inside the 66/108 dp safe zone) plus legacy rounded icons.
- macOS: rounded square on the standard 824/1024 grid.
- Web: rounded icons, maskable full-bleed icons, favicon.
"""
import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MASTER = os.path.join(ROOT, 'assets', 'branding', 'logo_master.png')
BRAND_BG = (0xFA, 0xF7, 0xF0)  # AppPalette.offWhite
ART_BG = (248, 244, 240)  # the master's own background


def glyph_layer(master):
    """RGBA image of the gold glyphs only, same size as the master."""
    src = master.convert('RGB')
    out = Image.new('RGBA', src.size, (0, 0, 0, 0))
    sp, op = src.load(), out.load()
    w, h = src.size
    for y in range(h):
        for x in range(w):
            r, g, b = sp[x, y]
            # Alpha from chroma (red minus blue): gold is ~165, the off-white
            # background 8, and the grey/black anti-aliasing at the master's
            # rounded corners ~0, so those edges are ignored.
            a = (r - b - 8) / (160 - 8)
            if a <= 0.02:
                continue
            a = min(a, 1.0)
            # Un-blend the background from edge pixels.
            c = [
                max(0, min(255, round((v - (1 - a) * bg) / a)))
                for v, bg in zip((r, g, b), ART_BG)
            ]
            op[x, y] = (*c, round(a * 255))
    return out


def full_bleed(glyphs, size):
    """Opaque square: brand background + glyphs in the master's layout."""
    canvas = Image.new('RGBA', glyphs.size, (*BRAND_BG, 255))
    canvas.alpha_composite(glyphs)
    return canvas.convert('RGB').resize((size, size), Image.LANCZOS)


def rounded(glyphs, size, inset=0.0, radius=0.2237):
    """Rounded square with transparent corners, optionally inset."""
    big = 1024
    body = round(big * (1 - 2 * inset))
    off = (big - body) // 2
    tile = full_bleed(glyphs, body).convert('RGBA')
    mask = Image.new('L', (body, body), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, body - 1, body - 1), radius=round(body * radius), fill=255
    )
    tile.putalpha(mask)
    canvas = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    canvas.alpha_composite(tile, (off, off))
    return canvas.resize((size, size), Image.LANCZOS)


def centered_glyphs(glyphs, size, scale, background=None):
    """Glyphs scaled by [scale] of the canvas and centred, keeping the
    master's composition (used where the platform masks the icon)."""
    big = 1254
    canvas = Image.new('RGBA', (big, big), (*background, 255) if background else (0, 0, 0, 0))
    inner = round(big * scale)
    g = glyphs.resize((inner, inner), Image.LANCZOS)
    off = (big - inner) // 2
    canvas.alpha_composite(g, (off, off))
    return canvas.resize((size, size), Image.LANCZOS)


def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print('wrote', os.path.relpath(path, ROOT), img.size)


def main():
    glyphs = glyph_layer(Image.open(MASTER))

    # iOS: every file named in the asset catalogue, opaque.
    ios_dir = ('ios', 'Runner', 'Assets.xcassets', 'AppIcon.appiconset')
    with open(os.path.join(ROOT, *ios_dir, 'Contents.json')) as f:
        for item in json.load(f)['images']:
            pts = float(item['size'].split('x')[0])
            px = round(pts * int(item['scale'][0]))
            save(full_bleed(glyphs, px), *ios_dir, item['filename'])

    # Android adaptive (API 26+): glyphs sized so the whole mark sits in the
    # 66 dp safe circle of the 108 dp canvas (0.68 of the master's layout).
    densities = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
    res = ('android', 'app', 'src', 'main', 'res')
    for name, k in densities.items():
        save(centered_glyphs(glyphs, round(108 * k), 0.68),
             *res, f'mipmap-{name}', 'ic_launcher_foreground.png')
        save(rounded(glyphs, round(48 * k)), *res, f'mipmap-{name}', 'ic_launcher.png')

    # macOS: rounded square on the 824/1024 grid.
    mac_dir = ('macos', 'Runner', 'Assets.xcassets', 'AppIcon.appiconset')
    for px in (16, 32, 64, 128, 256, 512, 1024):
        save(rounded(glyphs, px, inset=100 / 1024, radius=0.2245),
             *mac_dir, f'app_icon_{px}.png')

    # Web.
    save(rounded(glyphs, 192), 'web', 'icons', 'Icon-192.png')
    save(rounded(glyphs, 512), 'web', 'icons', 'Icon-512.png')
    # Maskable: full-bleed, mark inside the 80% safe circle.
    for px in (192, 512):
        save(centered_glyphs(glyphs, px, 0.80, background=BRAND_BG).convert('RGB'),
             'web', 'icons', f'Icon-maskable-{px}.png')
    save(rounded(glyphs, 32), 'web', 'favicon.png')


if __name__ == '__main__':
    main()
