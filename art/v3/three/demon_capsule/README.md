# Duży pokaz złapanego demona (30.12.2026)

Gładki render three.js na środek pola gry: kapsuła się otwiera, demon spada w ciecz, pokrywa się zatrzaskuje. Bez pikseli
i bez ograniczenia barw (`filter: linear`). Gra po bębnie bonusowym i po linii na automacie przygotowawczym.

- `motion.js` – ruch: czyste funkcje czasu (s), zdarzenia `T` (snap, hit, lid, out, end); 30 kl./s, 90 klatek.
- `demon.js` – sylwetka demona (canvas 2D → tekstura): strzępy płaszcza, szpony, oczy, światło krawędzi.
- `scene.js` – metal i szkło (PBR, własne światło otoczenia), ciecz z załamaniem i bąbelkami, korona i krople, dym, łuna.
  Dwa obrazy na klatkę: `body` (bryła, 1000×1000 px gry) i `glow` (światło i dym za nią, 1200×960 px gry).
- `pack.py` – `survivor.webp` (skala 1) i `survivor_glow.webp` (500×400, skala 2,4), `.tres`, wpisy manifestu; BC7.

```
THREE_DIR=<pakiet three> node render.mjs --out=RAW [--frames=27,40 | --from=0 --step=3]   # ok. 2 s na klatkę
python3 -B pack.py RAW && godot --headless --import
```

Małe taśmy symbolu na bębnach (styl ikon): `../ikony/G1/kapsula/`.
