# Błysk kryształu na tabliczce Alembiku (24.12.2026)

three.js jest tylko aparatem poza grą: gra dostaje taśmy `assets/anim/crystal/crystal_flash_<id>.png` (16 klatek, 20 kl./s).

- `flash.js` – wczytuje ikonę z manifestu (`icon_crystal_<id>`), z każdej plamy barwy robi pochyloną lustrzaną ściankę
  i prowadzi nad nią podłużną lampę; na końcu iskra. Pochylenia, kopuła Opalu i miejsce iskry: `STONES`.
- `render.mjs` – Chromium przez Playwright, zapisuje samo światło (256×256 na klatkę).
- `pack.py` – nakłada światło na komórki ikony (5 stopni; tusz, obrys i alfa nietknięte), składa taśmy i `crystal_flash.tres`.

```
THREE_DIR=<pakiet three 0.170> node render.mjs --out=/tmp/raw
python3 pack.py /tmp/raw --podglad=/tmp/podglad.png
godot --headless --import
```

Nowa wersja ikony = ponowny render. Wpisy w `data/assets.json`: `crystal_flash_<id>`.
