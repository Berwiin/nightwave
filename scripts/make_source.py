#!/usr/bin/env python3
"""Zdroj pro SideStore, AltStore a podobne obchody (apps.json v koreni repozitare).
Pridani nove verze:  python3 scripts/make_source.py Nightwave.ipa [popis.md]
Starsi verze v souboru zustanou, stejna verze se prepise."""
import datetime, hashlib, json, os, plistlib, re, sys, zipfile
IPA = os.path.abspath(sys.argv[1]); NOTES = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else None
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
REPO = 'Berwiin/nightwave'; RAW = f'https://raw.githubusercontent.com/{REPO}/main'; WEB = f'https://github.com/{REPO}'

with zipfile.ZipFile(IPA) as z:
    info = plistlib.loads(z.read(next(n for n in z.namelist() if re.fullmatch(r'Payload/[^/]+\.app/Info\.plist', n))))
version, build, bundle = info['CFBundleShortVersionString'], info['CFBundleVersion'], info['CFBundleIdentifier']

news = ''
if NOTES:
    # Jen cast "What is new", bez formatovani.
    m = re.search(r'^## What is new[^\n]*\n(.*?)(?=^## |\Z)', open(NOTES, encoding='utf-8').read(), re.S | re.M)
    news = re.sub(r'[*`]', '', m.group(1)).strip().replace('\n- ', '\n• ') if m else ''
    news = re.sub(r'^- ', '• ', news)

entry = {
    'version': version, 'buildVersion': build, 'date': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
    'localizedDescription': news or f'Nightwave FM {version}',
    'downloadURL': f'{WEB}/releases/download/v{version}/Nightwave.ipa',
    'size': os.path.getsize(IPA), 'sha256': hashlib.sha256(open(IPA, 'rb').read()).hexdigest(),
    'minOSVersion': info.get('MinimumOSVersion', '14.0'),
}
old = []
if os.path.exists('apps.json'):
    old = [v for v in json.load(open('apps.json', encoding='utf-8'))['apps'][0]['versions'] if (v['version'], v['buildVersion']) != (version, build)]
ABOUT = 'Your own music as a retro radio that never stops broadcasting.'
icon = f'{RAW}/docs/img/ikona.png'
source = {
    'name': 'Nightwave FM', 'identifier': 'cz.wave.nightwave.source', 'subtitle': ABOUT,
    'description': 'New versions of Nightwave FM for iPhone.', 'iconURL': icon, 'website': WEB, 'tintColor': '#FFB547',
    'featuredApps': [bundle],
    'apps': [{
        'name': 'Nightwave FM', 'bundleIdentifier': bundle, 'developerName': 'Martin Filip', 'subtitle': ABOUT,
        'localizedDescription': 'Turns your own MP3, FLAC and M4A files into live radio stations and plays audiobooks you downloaded. '
                                'It remembers the chapter and position in every book, shows music visualizations and works without internet.',
        'iconURL': icon, 'tintColor': '#FFB547', 'category': 'entertainment',
        'screenshots': [f'{RAW}/docs/img/iphone_{i}.jpg' for i in range(1, 5)],
        'versions': [entry] + old,
        'appPermissions': {'entitlements': [], 'privacy': {k: v for k, v in sorted(info.items()) if k.endswith('UsageDescription')}},
    }],
    'news': [],
}
with open('apps.json', 'w', encoding='utf-8') as f:
    json.dump(source, f, ensure_ascii=False, indent=2); f.write('\n')
print(f'apps.json: {version} ({build}), {len(old) + 1} verzi')
