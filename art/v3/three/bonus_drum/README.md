# Wielki Bęben – propozycja bonusu automatu (23.12.2026, nie wpięta w grę)

three.js jest tylko aparatem poza grą: bryły → PNG → WebP. W grze: `scripts/ui/bonus_drum.gd` + `shaders/bonus_drum.gdshader`,
podgląd: `tests/scenes/bonus_drum_probe.tscn`.

| Plik | Co robi |
| --- | --- |
| `kit.js` | kamień, żelazo, mosiądz, łańcuch, światło (próbki: słońce z lewej-góry + kopuła + świece) |
| `drum.js` | pusty bęben, 16 klatek na 45° obrotu; `drum_iron` – zwykłe pola, `drum_gold` – rzadkie w złotej oprawie |
| `housing.js` | `housing_a` (rama okna 3×3), `housing_b` (kapliczka na szynach), `pawl` (zapadka) |
| `pack.py` | kolor pod panel, dithering, siatka 4×4, zapis do `assets/anim/bonus_drum/` |

```
export THREE_DIR=<node_modules/three 0.188>
for k in drum_iron drum_gold; do node render.mjs $k --samples=28 --out=/tmp/raw; done     # ok. 40 s na klatkę bez karty graficznej
for k in housing_a housing_b pawl; do node render.mjs $k --out=/tmp/raw; done
python3 pack.py /tmp/raw && godot --headless --import      # w .import taśm, housing_a i pawl: mipmaps/generate=true
```

Symboli i napisów nie ma w renderze – shader kładzie je na polach, więc zmiana nagród nie wymaga renderowania.
Obrót jest płynny przy 16 klatkach, bo shader śledzi punkt ścianki między sąsiednimi klatkami.
