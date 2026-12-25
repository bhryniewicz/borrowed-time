# Kompresor Mgły (`trap_mist_compressor`)

Three.js jest aparatem poza grą; wynik to `assets/sprites/v3/roj/trap_mist_compressor.png` (spoczynek)
i `trap_mist_compressor_work.png` (praca) – 240×240, kratka 120×120 ×2, ten sam kadr i oś maszyny.

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [podglad.png tlo_gry.png]
```

- `scene.js` – bryły (1 jednostka = 1 piksel kratki), przebieg części z głębokością i przebieg świateł
  (R = główne z lewej-góry, G = blask kolby, B = blask paleniska).
- `pack.py` – rampy z tokenów, kontur, szkło, tarcza, żar i mgła (`mist()`, tylko klatka „praca").
