#!/usr/bin/env python3
"""Kopiuje assety systemu designu Borrowed Time do borrowed-time-docs/grafika/assets.
Uruchom: python3 -I copy_assets.py <src_ds> <dst_grafika>
"""
import base64, json, os, re, shutil, sys
from collections import Counter

SRC = sys.argv[1]
DST = sys.argv[2]
proj = os.path.join(SRC, 'project')
store = os.path.join(SRC, 'assets_store')
assets_dst = os.path.join(DST, 'assets')
os.makedirs(assets_dst, exist_ok=True)

EXT = {'image/png': 'png', 'image/gif': 'gif', 'image/svg+xml': 'svg', 'image/webp': 'webp'}

ds = json.load(open(os.path.join(proj, 'design-system.json')))
used = set()
per_group = Counter()
missing = []
for group, g in ds['assetGroups'].items():
    for name, rec in g['files'].items():
        blob = rec['blob']
        ext = EXT.get(rec.get('type'), name.rsplit('.', 1)[-1])
        src = os.path.join(store, f'{blob}.{ext}')
        if not os.path.exists(src):
            # try any extension
            cands = [f for f in os.listdir(store) if f.startswith(blob)]
            if not cands:
                missing.append((group, name, blob)); continue
            src = os.path.join(store, cands[0])
        dst = os.path.join(assets_dst, group, name)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst)
        used.add(os.path.basename(src))
        per_group[group] += 1

# osierocone bloby
arch = os.path.join(assets_dst, '_archiwum_stare_wersje')
os.makedirs(arch, exist_ok=True)
orphans = 0
for f in sorted(os.listdir(store)):
    if f not in used:
        shutil.copy2(os.path.join(store, f), os.path.join(arch, f))
        orphans += 1
per_group['_archiwum_stare_wersje'] = orphans

# zrzuty ekranów z sekcji .md
shots = os.path.join(assets_dst, 'Ekrany_zrzuty')
os.makedirs(shots, exist_ok=True)
def slug(s):
    s = s.lower()
    tr = str.maketrans('ąćęłńóśźż', 'acelnoszz')
    s = s.translate(tr)
    s = re.sub(r'[^a-z0-9]+', '_', s).strip('_')
    return s[:70]
n_shots = 0
img_re = re.compile(r'!\[([^\]]*)\]\(data:image/(png|webp);base64,([A-Za-z0-9+/=]+)\)')
for md in sorted(os.listdir(proj)):
    if not (md.startswith('01-') and md.endswith('.md')):
        continue
    text = open(os.path.join(proj, md), encoding='utf-8').read()
    for alt, kind, b64 in img_re.findall(text):
        out = os.path.join(shots, f'{slug(alt)}.{kind}')
        open(out, 'wb').write(base64.b64decode(b64))
        n_shots += 1
# zrzuty z views/*.html (inline webp/png większe niż 20 KB = zrzut ekranu)
views = os.path.join(proj, 'views')
mak = os.path.join(DST, 'makiety_html')
os.makedirs(mak, exist_ok=True)
for h in sorted(os.listdir(views)):
    shutil.copy2(os.path.join(views, h), os.path.join(mak, h))
    s = open(os.path.join(views, h), encoding='utf-8', errors='ignore').read()
    for m in re.finditer(r'data:image/(webp);base64,([A-Za-z0-9+/=]{20000,})', s):
        out = os.path.join(shots, f'{h[:-5]}_inline.{m.group(1)}')
        open(out, 'wb').write(base64.b64decode(m.group(2)))
        n_shots += 1
per_group['Ekrany_zrzuty'] = n_shots

shutil.copy2(os.path.join(proj, 'tokens.json'), os.path.join(DST, 'tokens.json'))
os.makedirs(os.path.join(assets_dst, 'Cards', 'hd'), exist_ok=True)
shutil.copy2(os.path.join(proj, 'assets', 'Cards', 'hd', 'atlas.json'), os.path.join(assets_dst, 'Cards', 'hd', 'atlas.json'))

print('per group:', dict(per_group))
print('total index records copied:', sum(v for k, v in per_group.items() if k not in ('_archiwum_stare_wersje', 'Ekrany_zrzuty')))
print('missing:', missing)
