# Kamienie czterech rodzin pułapek (25.12.2026)

three.js jest aparatem poza grą – gra dostaje tylko `assets/ui/machines/build/glyph_{mech,tesla,ecto,seal,seal_locked}.png`
(id `mbuild_glyph_<rodzina>`, rysuje je `MachineFamilyStones` na tych samych kamieniach co ekran wyboru postaci).

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs --out=/tmp/raw
python3 pack.py /tmp/raw [KATALOG_PRÓBNY]      # bez katalogu: do gry + wpisy w data/assets.json
godot --headless --import
```

- `icons.js` – bryły (1 jednostka = 1 px ikony 84×84), korzysta z `../alembic_distill/solids.js`; kreska i tony z
  `../alembic_distill/pack_icons.py`, materiały (tokeny) w `pack.py`.
- Stany: zwykły i wybrany to ten sam glif (światło kamienia daje kod, barwy w `MachineFamilyStones.LIGHT`), zablokowany –
  osobny plik `glyph_seal_locked.png` (matryca zgaszona, kłódka `permit_lock`).
