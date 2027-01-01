# Intro gry (01.01.2027)

Demon szaleje w dworze, dwóch pracowników UNDEVIL INC. wciąga go ssawką do kapsuły i odwozi na salę Maszyn. Sześć ujęć z warstw:
bryły three.js w macie (4 tony, kontur), ciemno, jedna barwa światła w kadrze. Ruch robi Godot (`scripts/ui/intro/`).

- `kit.js` – farba `mat()`, kontur, `mesh()` (pole odległości → siatka), zapis. Barwy w shaderze są barwami ekranu.
- `figures.js` – pracownik (kaptur bez twarzy, fartuch, rękawice), ssawka, kapsuła, demon, meble. Własne projekty.
- `scenes.js` – ujęcia s1–s5, warstwy, kamery, światła, punkty (`pts` → pole `points` w manifeście); taśmy po 12 klatek: `walka`, `walkb`, `cart`, `escort`.
- `render.mjs` → katalog z PNG i `meta.json`; `finish.py` → `assets/sprites/v3/intro/intro_*.webp` i wpisy `intro_*` w `data/assets.json`.

```
THREE_DIR=<pakiet three> node render.mjs --out=RAW --ss=1.6 [--only=s1,s2_bg] [--dalej=1]   # ok. 2–10 s na warstwę
python3 -B finish.py RAW [s1_bg walka …] && godot --headless --import
```

Ujęcie 6 nie ma własnej grafiki: sala z s5 przygaszona i znak z menu (`MenuTitle`). Podgląd: `tests/scenes/intro_scene_probe.tscn`.
