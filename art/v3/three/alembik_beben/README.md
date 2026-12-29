# Malowana obudowa bębna destylacji (Alembik, 27.12.2026)

three.js to podmalówka poza grą; gra dostaje PNG `assets/sprites/v3/roj/alembic_drum_*.png` (2 px pliku = 1 px ekranu, mipmapy).

```
export THREE_DIR=<…>/node_modules/three                  # Playwright globalny
for k in frame pawl pipes; do node render.mjs $k --samples=48 --out=/tmp/raw; done
python3 paint.py /tmp/raw                                # albo tylko część: paint.py /tmp/raw frame
godot --headless --import
```

- `parts.js` – bryły (klocki i szum z `../bonus_drum/kit.js`), `paint.py` – pędzel, paleta, kontur i symbole kryształów
  (z zatwierdzonych ikon `icon_crystal_*`, kształt bez zmian).
- 30.12.2026 (autor): bez zębatek, zacieków, szyby i osobnych pól – kręci się ten sam bęben co w bonusie
  (`StoneDrum`, `shaders/stone_drum.gdshader`, `../../gen_stone_drum.py`), tu tylko obudowa, zapadka, rury i kryształy.
- W grze: `scripts/ui/alembic_drum_body.gd`.
