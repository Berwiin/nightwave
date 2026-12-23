#!/usr/bin/env python3
"""Karta s QR kodem na Ko-fi pro README (stejny design jako u M-powerplay-FX)
a tlacitka ke stazeni, text jako krivky.
python3 scripts/make_svg.py   potrebuje: fonttools segno"""
import os
import segno
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
URL = 'https://ko-fi.com/martinfilip'
AMBER, INK, SOFT, BG = '#ffb547', '#14101f', '#cfc3e6', '#1b1230'
F = {w: TTFont(f'assets/fonts/Inter-{w}.ttf') for w in ('Bold', 'SemiBold')}

def text(s, x, y, size, col, w='SemiBold', right=False):
    f = F[w]; g = f.getGlyphSet(); m = f.getBestCmap(); k = size / f['head'].unitsPerEm; n = [m[ord(c)] for c in s]
    if right: x -= sum(g[q].width for q in n) * k
    p = SVGPathPen(g, ntos=lambda v: '%.1f' % v)
    for q in n: g[q].draw(TransformPen(p, (k, 0, 0, -k, x, y))); x += g[q].width * k
    return f'<path fill="{col}" d="{p.getCommands()}"/>'

CUP = f'<g transform="translate(32 107) scale(1.2)" fill="none" stroke="{INK}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="9.5" width="12" height="10" rx="3" fill="{INK}" stroke="none"/><path d="M16 11.5h1.5a2.7 2.7 0 0 1 0 5.4H16"/><path stroke-width="1.6" d="M8 3c-1.2 1.5 1.2 2.3 0 4M12 3c-1.2 1.5 1.2 2.3 0 4"/></g>'
q = [list(r) for r in segno.make(URL, error='l', micro=False).matrix]; N = len(q); P = 4.6; X, Y = 611, 26
for lang, head, line, button in (
    ('', 'This project runs on coffee', 'Free for everyone. If it plays you a nice evening, buy me one.', 'Support Me'),
    ('.cs', 'Tenhle projekt jede na kafe', 'Zdarma pro všechny. Jestli ti hraje do ucha, kup mi jedno.', 'Podpoř mě')):
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 760 167" width="760" height="167" role="img" aria-label="{head}, ko-fi.com/martinfilip">',
         f'<rect width="760" height="167" rx="14" fill="{BG}"/>', text(head, 28, 48, 27, AMBER, 'Bold'), text(line, 28, 77, 16.5, SOFT),
         f'<rect x="22" y="98" width="548" height="46" rx="8" fill="{AMBER}"/>', CUP, text(button, 70, 128, 20, INK, 'Bold'), text('ko-fi.com/martinfilip', 534, 128, 18, INK, right=True),
         f'<path d="M546 113l8 8-8 8" fill="none" stroke="{INK}" stroke-width="3"/>',
         f'<rect x="{X - 12}" y="{Y - 12}" width="{N * P + 24:g}" height="{N * P + 24:g}" rx="8" fill="#fff"/>',
         '<path fill="#000" shape-rendering="crispEdges" d="' + ''.join('M%.1f %.1fh%.1fv%.1fh-%.1fz' % (X + i * P, Y + j * P, P, P, P) for j in range(N) for i in range(N) if q[j][i]) + '"/>', '</svg>']
    d = 'docs/img/' + ('cs' if lang else 'en'); os.makedirs(d, exist_ok=True); open(f'{d}/kofi.svg', 'w').write('\n'.join(o))

# Ctyri tlacitka ke stazeni: obrys zarizeni, maly radek a nazev systemu.
line = lambda *p: ''.join(f'<path d="{d}"/>' for d in p)
box = lambda x, y, w, h, r: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/>'
ICON = {
    'ios': box(12, 2, 24, 44, 6) + line('M21 8h6', 'M20 40h8'),
    'macos': box(7, 8, 34, 24, 3) + line('M1 38h46l-3 4H4z'),
    'android': box(12, 2, 24, 44, 4) + line('M24 8v.2', 'M12 37h24', 'M24 41.5v.2'),
    'windows': box(3, 5, 42, 29, 3) + line('M24 34v8', 'M14 43h20', 'M24 5v29', 'M3 19.5h42'),
}
for lang, small in (('en', 'Download for'), ('cs', 'Stáhnout pro')):
    for key, name in (('ios', 'iOS'), ('macos', 'macOS'), ('android', 'Android'), ('windows', 'Windows')):
        open(f'docs/img/{lang}/stahnout_{key}.svg', 'w').write('\n'.join([
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 220 76" width="220" height="76" role="img" aria-label="{small} {name}">',
            f'<rect width="220" height="76" rx="14" fill="{AMBER}"/>',
            f'<g transform="translate(18 14)" fill="none" stroke="{INK}" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round">{ICON[key]}</g>',
            text(small, 82, 29, 14, INK), text(name, 82, 57, 27, INK, 'Bold'), '</svg>']))
