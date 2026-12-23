# Bęben destylacji (hazard Alembiku, propozycja, 23.12.2026)

three.js jest tu aparatem poza grą – gra dostaje tylko PNG / WebP z `assets/ui/alembic_distill/`.

```
python3 gen_symbols.py                                   # znaki 48×48 (tokeny palety)
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
for k in drum_win drum_lose frame pawl console key_go key_take photo; do node render.mjs $k --out=/tmp/raw; done
python3 pack.py /tmp/raw && godot --headless --import
```

- Bęben: 8 płaskich pól, 16 klatek na 1/8 obrotu, dwa odlewy (wygrana / strata); kręci nim `shaders/alembic_distill_drum.gdshader`.
- `kit.js` to kopia klocków `../bonus_drum/kit.js` z innym kadrem i zielonym odblaskiem; po wyborze autora można je scalić.
