#!/usr/bin/env python3
"""Slozi obrazky pro README ze snimku z testu ukazek:
   python3 scripts/make_readme_images.py <slozka se snimky>   ->  docs/img/"""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
SRC = os.path.abspath(sys.argv[1])
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = 'docs/img'; os.makedirs(OUT, exist_ok=True)
F = 'assets/fonts/'
load = lambda n: Image.open(f'{SRC}/{n}.webp').convert('RGB')

def mask(size, r):
    m = Image.new('L', (size[0] * 2, size[1] * 2)); ImageDraw.Draw(m).rounded_rectangle((0, 0, m.width - 1, m.height - 1), r * 2, fill=255)
    return m.resize(size, Image.LANCZOS)

def back(w, h):
    a, b, c = (24, 12, 52), (122, 32, 118), (255, 122, 104); im = Image.new('RGB', (1, h))
    for y in range(h):
        t = y / h; p, q, u = (a, b, t / .62) if t < .62 else (b, c, (t - .62) / .38)
        im.putpixel((0, y), tuple(int(p[i] + (q[i] - p[i]) * u) for i in range(3)))
    return im.resize((w, h))

def put(bg, im, xy, r, frame=0, bar=0, radius_col=(14, 12, 20)):
    """Obrazek v ramecku se stinem. frame = ramecek telefonu, bar = lista okna."""
    w, h = im.width + 2 * frame, im.height + 2 * frame + bar
    box = Image.new('RGB', (w, h), radius_col)
    if bar:
        d = ImageDraw.Draw(box); d.rectangle((0, 0, w, bar), fill=(34, 30, 44))
        for i, c in enumerate(((255, 95, 87), (254, 188, 46), (40, 200, 64))): d.ellipse((18 + i * 24, bar // 2 - 7, 32 + i * 24, bar // 2 + 7), fill=c)
    inner = mask(im.size, max(2, r - frame)) if frame else None
    box.paste(im, (frame, frame + bar), inner)
    m = mask((w, h), r); sh = Image.new('RGBA', bg.size); sh.paste((0, 0, 0, 150), (xy[0], xy[1] + 22), m)
    bg.paste(Image.new('RGB', bg.size), (0, 0), sh.filter(ImageFilter.GaussianBlur(26)).split()[3]); bg.paste(box, xy, m)

fit = lambda im, w: im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
save = lambda im, n, q=86: im.save(f'{OUT}/{n}.webp', 'WEBP', quality=q, method=6)
WINDOW = lambda im: (lambda b: (put(b, im, (60, 50), 16, bar=40), b)[1])(back(im.width + 120, im.height + 160))

# Uvodni obrazek: okno na pocitaci a pred nim telefon.
hero = back(2000, 1240); d = ImageDraw.Draw(hero)
logo = Image.open('assets/logo/logo_radio.png').convert('RGBA'); logo = fit(logo, 620); hero.paste(logo, (690, 50), logo)
put(hero, fit(load('pc_radio'), 1400), (60, 215), 18, bar=42)
put(hero, fit(load('tel_efekt'), 430), (1500, 235), 62, frame=13)
save(hero, 'uvod')
for n in ('pc_efekt', 'pc_knihy', 'pc_chrom', 'pc_sklo'): save(WINDOW(fit(load(n), 1400)), n)

def row(names, out, w=360, gap=44):
    ims = [fit(load(n), w) for n in names]; h = ims[0].height + 26
    bg = back(len(ims) * (w + 26) + (len(ims) + 1) * gap, h + 2 * gap + 16)
    for i, im in enumerate(ims): put(bg, im, (gap + i * (w + 26 + gap), gap), 54, frame=13)
    save(bg, out)
row(['tel_radio', 'tel_efekt', 'tel_kniha', 'tel_rychlost'], 'telefon')
row(['tel_vzhled_vapor', 'tel_vzhled_glass', 'tel_vzhled_miami', 'tel_vzhled_sunset', 'tel_vzhled_gameboy', 'tel_vzhled_win95'], 'vzhledy', 300, 34)

# Animace efektu.
fr = [fit(Image.open(f).convert('RGB'), 460) for f in sorted(glob.glob(f'{SRC}/gif_*.webp'))]
fr[0].save(f'{OUT}/efekty.webp', save_all=True, append_images=fr[1:], duration=110, loop=0, quality=62, method=6)
for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(f'{OUT}/{f}') // 1024, 'kB')
