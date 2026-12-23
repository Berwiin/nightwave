#!/usr/bin/env python3
"""Slozi obrazky pro README ze snimku z testu ukazek:
   python3 scripts/make_readme_images.py <slozka se snimky> <cs|en> [jen dvojice]   ->  docs/img/<jazyk>/"""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
SRC = os.path.abspath(sys.argv[1]); LANG = sys.argv[2]
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = f'docs/img/{LANG}'; os.makedirs(OUT, exist_ok=True)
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

# Dvojice: pisnicky jako radio a audioknihy. Nadpis, okno a pred nim telefon.
def pair(pc, tel, out, head, line, tint):
    bg = back(1400, 990); d = ImageDraw.Draw(bg, 'RGBA'); d.rectangle((0, 0, 1400, 990), fill=(16, 8, 38, 90))
    d.text((60, 82), head, font=ImageFont.truetype(F + 'Inter-Bold.ttf', 58), fill=tint, anchor='lm')
    d.text((60, 144), line, font=ImageFont.truetype(F + 'Inter-SemiBold.ttf', 28), fill=(232, 222, 246), anchor='lm')
    put(bg, fit(load(pc), 1060), (60, 200), 14, bar=34); put(bg, fit(load(tel), 316), (1010, 250), 48, frame=11); save(bg, out, 88)
T = {'cs': (('Písničky jako živé rádio', 'Vlož MP3 nebo FLAC a každá skladba začne vysílat.'), ('Audioknihy stažené z internetu', 'Vlož MP3 nebo M4B a poslouchej. Kapitolu i místo si pamatuje.')),
     'en': (('Songs as a live radio', 'Add MP3 or FLAC files and every song goes on air.'), ('Audiobooks from the internet', 'Add downloaded MP3 or M4B files. It remembers chapter and position.'))}[LANG]
pair('pc_radio', 'tel_radio', 'radio', *T[0], (255, 181, 71)); pair('pc_knihy', 'tel_kniha', 'knihy', *T[1], (120, 226, 214))
if 'dvojice' in sys.argv: sys.exit()

# Uvodni animace: okno na pocitaci, pred nim telefon, oboje hraje.
def film(name): return [Image.open(f).convert('RGB') for f in sorted(glob.glob(f'{SRC}/film_{name}_*.webp'))]
def anim(frames, out, ms, q): frames[0].save(f'{OUT}/{out}.webp', save_all=True, append_images=frames[1:], duration=ms, loop=0, quality=q, method=5, minimize_size=True)
def loop(fr, k=3):
    # Konec se prolne do zacatku, at animace neskace.
    n = len(fr) - k
    return [Image.blend(fr[n + i], fr[i], (i + 1) / (k + 1)) for i in range(k)] + fr[k:n]

base = back(1240, 760)
logo = Image.open('assets/logo/logo_radio.png').convert('RGBA'); logo = fit(logo, 380); base.paste(logo, (430, 26), logo)
pc, tel = loop(film('pc')), loop(film('tel')); pw, tw = 860, 268
pc = [fit(i, pw) for i in pc]; tel = [fit(i, tw) for i in tel]
put(base, pc[0], (40, 125), 12, bar=28); top = base.copy(); put(top, tel[0], (930, 118), 40, frame=9)
hole = mask((tw + 18, tel[0].height + 18), 40); inner = mask(tel[0].size, 31)
out = []
for i in range(min(len(pc), len(tel))):
    f = top.copy(); f.paste(pc[i], (40, 125 + 28), None)
    # Spodni rohy okna a telefon zpatky navrch.
    corner = mask((pw, pc[i].height + 28), 12).crop((0, 28, pw, pc[i].height + 28))
    f.paste(top.crop((40, 153, 40 + pw, 153 + pc[i].height)), (40, 153), Image.eval(corner, lambda v: 255 - v))
    f.paste(tel[i], (939, 127), inner); out.append(f)
anim(out, 'uvod', 66, 74)

# Prehled vizualizeru: vsechny najednou.
vis = [loop(film(f'vis{m}'), 2) for m in (0, 6, 7, 10, 3, 13, 4, 11, 9)]
w, h = vis[0][0].size; g = 22; bg = back(3 * w + 4 * g, 3 * h + 4 * g); m = mask((w, h), 12); out = []
for i in range(min(map(len, vis))):
    f = bg.copy()
    for k, v in enumerate(vis): f.paste(v[i], (g + k % 3 * (w + g), g + k // 3 * (h + g)), m)
    out.append(f)
anim(out, 'vizualizery', 66, 70)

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
