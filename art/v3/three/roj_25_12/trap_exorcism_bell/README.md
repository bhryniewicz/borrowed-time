# Pułapka „Dzwonnica Egzorcyzmów” (rój, 25.12.2026)

three.js jest tu aparatem poza grą – gra dostaje tylko PNG z `assets/sprites/v3/roj/`.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>    # Playwright globalny
python3 pack.py <surowe> <katalog podglądu>                  # trap_exorcism_bell.png, trap_exorcism_bell_work.png
```

- `scene.js` – bryła (1 jednostka ≈ 1 komórka) i trzy przebiegi: część/materiał/głębokość, światło z lewej-góry, łuna żaru.
  Wychylenie dzwonu, kół zębatych, serca i proporca zależy od `build(work)`.
- `pack.py` – siatka 120×120 komórek ×2 px = 240×240, rampy z tokenów palety, zacieki, kontury, żar znaku w klatce „praca”.
- Obie klatki mają to samo płótno i ten sam cokół. Podgląd wymaga zrzutu posadzki ze scratchpada sesji (ścieżka w `preview`).
