# przejscie_panelu – kamienne wrota między panelem przygotowań a bojowym (29.12.2026)
`sh run.sh <katalog roboczy>` (render, farba), potem import Godota. three.js jest tylko podmalówką poza grą.
- `scene.js` – bryły w px panelu (519x1080): krzywe kamienie, szew po kamieniach, żłoby na ektoplazmę, żelazne sztaby z
  gałkami, zamek z kamiennych klinów; koło zamka osobno.
- `pack.py` – farba panelu bojowego (`../panel_bojowy_a2/pack.py`), podział na skrzydła wzdłuż szwu, nakładki zielonego
  światła i ektoplazmy.
- Wpisy `battle_swap_*` w `data/assets.json`. W grze: `scripts/ui/j4/reel_mode_swap.gd`, czasy `ui.reel_mode_swap` w
  `data/balance.json`, pokaz `tests/scenes/reel_swap_probe.tscn -- --variant=a|b|old` (`--rm` – przenikanie).
- Cokół skrzydeł (y 960–1080) powtarza się co 120 px na wyższym oknie; para: `reel_mode_swap_steam` z `../roj_25_12/reel_mode_swap/`.
