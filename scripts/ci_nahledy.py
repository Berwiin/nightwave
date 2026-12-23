"""Vypise zmensene snimky z testu do logu (base64), at jsou videt bez stahovani."""
import base64, glob, io, os, site, subprocess, sys
try:
    from PIL import Image
except ImportError:
    subprocess.run([sys.executable, '-m', 'pip', 'install', '-q', '--break-system-packages', 'pillow'], check=True)
    sys.path.append(site.getusersitepackages())
    from PIL import Image
files = [f for f in sorted(glob.glob(os.path.join(sys.argv[1], '**', '*.png'), recursive=True)) if os.path.getsize(f) > 100]
if '--cele' in sys.argv:
    # Ukazky do README: kazdy snimek cely.
    for f in files:
        b = io.BytesIO(); Image.open(f).convert('RGB').save(b, 'WEBP', quality=80 if os.path.basename(f).startswith(('film_', 'gif_')) else 88)
        s = base64.b64encode(b.getvalue()).decode()
        for n in range(0, len(s), 4000):
            print(f'B64F:{os.path.basename(f)[:-4]}:{s[n:n + 4000]}')
    sys.exit()
for wide in (False, True):
    ims = [Image.open(f).convert('RGB') for f in files]
    ims = [(f, i) for f, i in zip(files, ims) if (i.width > i.height) == wide]
    if not ims:
        continue
    w = 900 if wide else 300
    ims = [(f, i.resize((w, max(1, i.height * w // i.width)))) for f, i in ims]
    cols = 2 if wide else 6
    h = max(i.height for _, i in ims)
    sheet = Image.new('RGB', (cols * w, h * ((len(ims) + cols - 1) // cols)))
    for n, (f, i) in enumerate(ims):
        print('SNIMEK', n, os.path.basename(f))
        sheet.paste(i, (n % cols * w, n // cols * h))
    b = io.BytesIO(); sheet.save(b, 'JPEG', quality=62)
    s = base64.b64encode(b.getvalue()).decode()
    name = 'siroke' if wide else 'vyska'
    for n in range(0, len(s), 4000):
        print(f'B64{name}:{s[n:n + 4000]}')
