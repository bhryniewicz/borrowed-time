# Dół prawego panelu w bonusie (ReelBonusLower, 24.12.2026)

> **24.12.2026 – wycofane z gry** (autor: „napis BONUS wyrzucony, zębatki też, wstaw zwykłą ścianę”). W grze jest mur z
> `art/v3/gen_bonus_lower_wall.py`; to archiwum źródeł, gotowe grafiki w `wycofane/`.

three.js jest tylko aparatem poza grą: bryły → PNG → `assets/ui/side_panel/bonus/lower_*` (wpisy `side_panel_bonus_*`).

| Bryła (`panel.js`) | Co to |
| --- | --- |
| `lower` | wały obok zegara, rama tabliczki, rama okna przekładni, mur zasłaniający kieszeń liczników i łuki zakładek |
| `gears` | przekładnia, 24 klatki na 3 zęby (po nich obraz się powtarza); w grze pole bębna = jeden ząb |
| `plate`, `hatch` | tabliczka (nazwa bonusu / licznik nagrody), klapa pod ikonę zakładki MASZYNY |

```
export THREE_DIR=<node_modules/three 0.188>            # Playwright globalny
node render.mjs lower --samples=96 --out=/tmp/raw      # ok. 40 s bez karty graficznej
for k in plate hatch; do node render.mjs $k --samples=96 --out=/tmp/raw; done
node render.mjs gears --samples=40 --out=/tmp/raw      # ok. 3 min
python3 pack.py /tmp/raw && godot --headless --import
```

Klocki żelaza, mosiądzu i kamienia: `../bonus_drum/kit.js`; kolor metalu: `../bonus_drum/pack.py`.
