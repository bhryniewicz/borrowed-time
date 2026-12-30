# Wspólny warsztat pokazów Ektoplazmy i Czasu (30.12.2026)

`kit.js` – światło, metal, kontur, warstwy obrazu i zapis (z `../../demon_capsule/`, połysk trochę słabszy); `tank.js` – szklany zbiornik
z cieczą; `render.mjs`, `pack.py` – klatki → taśma `assets/anim/reels_drum_prize/<id>[_glow].webp` + `.tres` + wpis manifestu
(`show`: dźwięki, wstrząsy, światło – ustawiane ręcznie w `data/assets.json`, pack ich nie zmienia).

```
THREE_DIR=<pakiet three> node render.mjs --id=big_souls --out=RAW [--frames=20,41]   # ok. 2 s na klatkę
python3 -B pack.py big_souls RAW && godot --headless --import
```

Atlas 4096×8192 jest prawie pełny: większa skala bryły (`K` w `scene.js`) się nie zmieści.
