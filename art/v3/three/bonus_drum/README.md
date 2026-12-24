# Wielki Bęben – runda bonusu automatu (w grze od 24.12.2026)

> Od 24.12.2026 NIEUŻYWANE w grze: bęben bonusu i Alembiku to wspólny `StoneDrum` (`art/v3/gen_stone_drum.py`, `shaders/stone_drum.gdshader`).

three.js jest tylko aparatem poza grą: bryły → PNG → WebP. W grze: `scripts/ui/j4/reel_bonus_drum.gd` + `shaders/bonus_drum.gdshader`,
film: `tests/scenes/reel_bonus_probe.tscn`. `housing_b` (kapliczka) nie jest używana – autor wybrał bęben w maszynie.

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

Symboli nie ma w renderze (`art/v3/gen_drum_symbols.py`, `reel_drum_<nagroda>`; bez liczb i napisów) –
shader kładzie je na polach, więc zmiana nagród nie wymaga renderowania.
Obrót jest płynny przy 16 klatkach, bo shader śledzi punkt ścianki między sąsiednimi klatkami.
