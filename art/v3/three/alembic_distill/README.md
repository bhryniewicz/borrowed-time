# Bęben destylacji (Alembik: AlembicDistillDrum, 24.12.2026)

three.js jest tu aparatem poza grą – gra dostaje tylko PNG / WebP z `assets/ui/alembic_distill/`.

```
python3 gen_symbols.py                                   # znak X 48×48 (tokeny palety); kryształy – `icon_crystal_*`
python3 gen_key_icons.py                      # ikony klawiszy bierz / destyluj 36×24 (komórka 2 px)
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
for k in drum_win drum_lose frame pawl key_go key_take; do node render.mjs $k --out=/tmp/raw; done
python3 pack.py /tmp/raw && godot --headless --import
```

- Bęben: 8 płaskich pól, 16 klatek na 1/8 obrotu, dwa odlewy (kryształ / X); kręci nim `shaders/alembic_distill_drum.gdshader`.
- `kit.js` to kopia klocków `../bonus_drum/kit.js` z innym kadrem i zielonym odblaskiem; po wyborze autora można je scalić.
