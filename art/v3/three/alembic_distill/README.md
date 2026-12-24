# Maszyna destylacji (Alembik: AlembicDistillPanel, 24.12.2026)

three.js jest tu aparatem poza grą – gra dostaje tylko PNG / WebP z `assets/ui/alembic_distill/`.

```
python3 gen_key_icons.py                                 # ikony klawiszy bierz / destyluj 36×24 (komórka 3 px)
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
node render.mjs panel --samples=96 --out=/tmp/raw        # skórka panelu 519×1080 (panel.js)
for k in take go; do for s in idle hover down off; do node render.mjs key_${k}_$s --samples=64 --out=/tmp/raw; done; done
for k in drum_win drum_lose pawl; do node render.mjs $k --out=/tmp/raw; done
python3 pack.py /tmp/raw && python3 pack_panel.py /tmp/raw && godot --headless --import
```

- Skórka: kamień ramy `side_panel_v6` przebarwiony na zgniłą zieleń + osprzęt z `panel.js` (bulaj z kolbą, wnęka bębna,
  rury, gniazda klawiszy, aparatura w cokole). Otwór okna bębna jest przezroczysty – bęben leży pod skórką.
- Bęben (`drum.js`): 8 pól po jednej kamiennej tabliczce, 16 klatek na 1/8 obrotu, dwa odlewy (kryształ / X wykuty
  w pękniętym kamieniu); kręci nim `shaders/alembic_distill_drum.gdshader`, kryształy to `icon_crystal_*`.
- `kit.js` to kopia klocków `../bonus_drum/kit.js` z innym kadrem i zielonym odblaskiem.
