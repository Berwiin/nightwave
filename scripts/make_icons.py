#!/usr/bin/env python3
"""Vyrobi ikony pro Android, macOS a Windows z ikon pro iPhone a pozadi DMG.
Staci spustit znovu, kdyz se ikona zmeni:  python3 scripts/make_icons.py"""
import json, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
NAMES = ['', 'Ember', 'Emerald', 'Glacier', 'Twilight', 'Miami', 'Amber', 'Chrome', 'BoxRust', 'BoxBlue', 'BoxOrange', 'BoxGreen']
RES = 'platform/android/res'

def src(n):
    f = 'assets/icon/icon_1024.png' if not n else f'ios/Runner/Assets.xcassets/AppIcon-{n}.appiconset/icon_1024.png'
    return Image.open(f).convert('RGB')

def rounded(im, r):
    k = 4
    m = Image.new('L', (im.width * k, im.height * k), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, m.width - 1, m.height - 1), r * k, fill=255)
    im = im.convert('RGBA'); im.putalpha(m.resize(im.size, Image.LANCZOS)); return im

for n in NAMES:
    im = src(n); suffix = '_' + n.lower() if n else ''
    rounded(im.resize((144, 144), Image.LANCZOS), 30).save(f'{RES}/mipmap-xxhdpi/ic_launcher{suffix}.png')
    # Adaptivni ikona: videt je prostrednich 72 ze 108 dilku, okraj doplni
    # roztazene krajni barvy, aby maska nic neurizla.
    S, V = 432, 300
    bg = im.resize((S, S), Image.LANCZOS).filter(ImageFilter.GaussianBlur(40))
    small = im.resize((V, V), Image.LANCZOS); o = (S - V) // 2
    edge = Image.new('RGB', (S, S)); edge.paste(small, (o, o))
    edge.paste(small.crop((0, 0, V, 1)).resize((V, o)), (o, 0)); edge.paste(small.crop((0, V - 1, V, V)).resize((V, S - o - V)), (o, o + V))
    edge.paste(edge.crop((o, 0, o + 1, S)).resize((o, S)), (0, 0)); edge.paste(edge.crop((o + V - 1, 0, o + V, S)).resize((S - o - V, S)), (o + V, 0))
    edge.save(f'{RES}/mipmap-xxhdpi/ic_launcher{suffix}_bg.webp', quality=88)
    with open(f'{RES}/mipmap-anydpi-v26/ic_launcher{suffix}.xml', 'w') as f:
        f.write(f'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher{suffix}_bg" />
    <foreground android:drawable="@android:color/transparent" />
</adaptive-icon>
''')

# Windows
rounded(src('').resize((256, 256), Image.LANCZOS), 48).save('platform/windows/app_icon.ico', sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])

# macOS: zaobleny ctverec 824 z 1024 bodu se stinem, jako ostatni ikony v Docku.
body = rounded(src('').resize((824, 824), Image.LANCZOS), 185)
base = Image.new('RGBA', (1024, 1024)); sh = Image.new('RGBA', (1024, 1024))
sh.paste((0, 0, 0, 110), (100, 112), body.split()[3]); base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(14))); base.alpha_composite(body, (100, 100))
imgs = []
for s in (16, 32, 128, 256, 512):
    for k in (1, 2):
        fn = f'app_icon_{s * k}.png'; base.resize((s * k, s * k), Image.LANCZOS).save(f'platform/macos/AppIcon.appiconset/{fn}')
        imgs.append({'size': f'{s}x{s}', 'idiom': 'mac', 'filename': fn, 'scale': f'{k}x'})
json.dump({'images': imgs, 'info': {'version': 1, 'author': 'xcode'}}, open('platform/macos/AppIcon.appiconset/Contents.json', 'w'), indent=2)

# Pozadi okna DMG (640 x 400, jednou i ve dvojnasobnem rozliseni). Popisky pod
# ikonami pise Finder cerne nebo bile podle rezimu, proto je dole stredni ton.
def dmg(k):
    W, H = 640 * k, 400 * k
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    top, bot = (255, 214, 170), (255, 158, 178)
    for y in range(H):
        t = y / H; d.line((0, y, W, y), fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bot)))
    f1 = ImageFont.truetype('assets/fonts/KaushanScript-Regular.ttf', 46 * k); f2 = ImageFont.truetype('assets/fonts/VT323-Regular.ttf', 23 * k)
    ink = (52, 26, 62)
    d.text((W / 2, 58 * k), 'Nightwave', font=f1, fill=ink, anchor='mm')
    d.text((W / 2, 104 * k), 'Přetáhni do složky Aplikace', font=f2, fill=ink, anchor='mm')
    d.text((W / 2, 126 * k), 'Drag into Applications', font=f2, fill=(120, 70, 110), anchor='mm')
    y = 225 * k; x0, x1 = 268 * k, 372 * k; w = 7 * k
    for x in range(x0, x1 - 22 * k, 16 * k): d.rounded_rectangle((x, y - w // 2, x + 10 * k, y + w // 2), 2 * k, fill=ink)
    d.polygon([(x1 - 22 * k, y - 17 * k), (x1, y), (x1 - 22 * k, y + 17 * k)], fill=ink)
    return im
dmg(1).save('platform/macos/dmg.png', dpi=(72, 72)); dmg(2).save('platform/macos/dmg@2x.png', dpi=(144, 144))
