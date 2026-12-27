# Malowany bęben destylacji (Alembik, 27.12.2026)

three.js to podmalówka poza grą; gra dostaje PNG `assets/sprites/v3/roj/alembic_drum_*.png` (2 px pliku = 1 px ekranu, mipmapy).

```
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
for k in frame plate cross ring gear pinion pawl pipes; do node render.mjs $k --samples=48 --out=/tmp/raw; done
python3 paint.py /tmp/raw                                # albo: paint.py /tmp/raw pipes – same kształtki rur
godot --headless --import
```

- `parts.js` – bryły (klocki i szum z `../bonus_drum/kit.js`), `paint.py` – pędzel, paleta, kontur, szyba i symbole kryształów
  (z zatwierdzonych ikon `icon_crystal_*`, kształt bez zmian).
- W grze: `scripts/ui/alembic_drum_body.gd` (napęd z `stone_drum.gd`) i `shaders/alembic_drum.gdshader`.
