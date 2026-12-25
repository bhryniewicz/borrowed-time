# Maszyna destylacji (Alembik: AlembicDistillPanel, 24.12.2026)

three.js jest tu aparatem poza grą – gra dostaje tylko PNG z `assets/ui/alembic_distill/`.

```
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
for k in icon_go icon_take icon_arch pipes; do node render.mjs $k --out=/tmp/raw; done
python3 pack_icons.py /tmp/raw                           # ico_go.png, ico_take.png (arkusze klatek × stanów)
python3 pack_panel.py /tmp/raw                           # panel_{top,fill,bottom}.png, pipes_flow.png
godot --headless --import
```

- `solids.js` – bryły z numerami części i dwa przebiegi (część + głębokość, normalna); `icons.js` – alembik z ekranu
  Alembiku, dłoń i uproszczony alembik w łuku (`icon_arch`); `pipes.js` – rury. Tony, kontur i tokeny nadają skrypty `pack_*`.
- Skórka: piksele ramy `side_panel_v6` (pliki `*-wall.png`; po ich zmianie uruchom pack_panel.py ponownie). Osie rur
  w `pipes.js` i `pack_panel.py: paths()` muszą być te same.
- Płyn w rurach rysuje gra: `shaders/alembic_pipes.gdshader` + `scripts/ui/alembic_distill_pipes.gd`.
- Tabliczki przycisków to arkusz zakładek panelu (`panel_tab_stones`) – tu są tylko ikony.
- Nieużywane od 24.12.2026: `panel.js`, `parts.js`, `drum.js`, `kit.js`, `pack.py`, `gen_drum_field.py`,
  `gen_key_icons.py` oraz pliki `key_*.png`, `drum_*.webp`, `drum_field.png`, `pawl.png`.
