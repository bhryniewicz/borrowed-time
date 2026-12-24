# Maszyna destylacji (Alembik: AlembicDistillPanel, 24.12.2026)

three.js jest tu aparatem poza grą – gra dostaje tylko PNG / WebP z `assets/ui/alembic_distill/`.

```
python3 gen_key_icons.py                                 # ikony klawiszy bierz / destyluj 36×24 (komórka 3 px)
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
node render.mjs panel --samples=96 --out=/tmp/raw        # skórka panelu 519×1080 (panel.js)
for k in take go; do for s in idle hover down off; do node render.mjs key_${k}_$s --samples=64 --out=/tmp/raw; done; done
node render.mjs pawl --out=/tmp/raw
python3 gen_drum_field.py                                # pole bębna
python3 pack.py /tmp/raw && python3 pack_panel.py /tmp/raw && godot --headless --import
```

- Skórka: kamień ramy `side_panel_v6` przebarwiony na zgniłą zieleń + osprzęt z `panel.js` (wnęka bębna, rury, gniazda
  klawiszy). `pack_panel.py` dokłada w łuku płytę z wyrytą kolbą i mur cokołu; `--bez-symbolu --out=…` – łuk pusty.
  Otwór okna bębna jest przezroczysty – bęben leży pod skórką.
- Bęben: pixel-artowe pole `drum_field.png` (`gen_drum_field.py`: tabliczka i ta sama z X, komórka 3 px, tokeny);
  zawija je i kręci `shaders/alembic_distill_drum.gdshader`, kryształy to `icon_crystal_*`.
- Nieużywane od 24.12.2026: `drum.js`, `pack.py: tape()`, `drum_win.webp`, `drum_lose.webp` (malarskie tabliczki).
- `kit.js` to kopia klocków `../bonus_drum/kit.js` z innym kadrem i zielonym odblaskiem.
