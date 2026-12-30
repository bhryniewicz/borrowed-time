# Wspólny warsztat pokazów Ektoplazmy i Czasu (30.12.2026)

`kit.js` – światło, metal, kontur, warstwy obrazu i zapis (z `../../demon_capsule/`, połysk trochę słabszy); `tank.js` – szklany zbiornik
z cieczą; `render.mjs`, `pack.py` – klatki → taśma `assets/anim/reels_drum_prize/<id>[_glow].webp` + `.tres` + wpis manifestu
(`show`: dźwięki, wstrząsy, światło – ustawiane ręcznie w `data/assets.json`, pack ich nie zmienia).

```
THREE_DIR=<pakiet three> node render.mjs --id=big_souls --mat=mat_b2 --out=RAW [--frames=20,41]   # ok. 2 s na klatkę
python3 -B pack.py big_souls RAW && godot --headless --import
```

Atlas 4096×8192 jest prawie pełny: większa skala bryły (`K` w `scene.js`) się nie zmieści.

**W grze jest wygląd matowy `mat_b2`** (wybór autora 30.12.2026; preset i obróbka z `../../demon_capsule/`). `matte.js` – matowe shadery tych
dwóch scen, reszta w `kit.js` (`P` = preset albo null). Ruch, zdarzenia i liczba klatek są wspólne. Bez `--mat` render daje wersję lśniącą
(taśmy: `art/v3/archiwum_pokazy_blyszczace/`), a `pack.py` **nadpisałby nią taśmę gry** – preset czyta z `RAW/preset.txt`.
