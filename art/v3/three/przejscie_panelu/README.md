# przejscie_panelu – wrota między panelem przygotowań a bojowym (27.12.2026)
`sh run.sh` (render, farba), potem import Godota. three.js jest tylko aparatem poza grą.
- `scene.js` – bryły w px panelu (519x1080): skrzydła z zębatym szwem, leżące cewki, walce, zamek; koło zamka osobno.
- `pack.py` – farba w drabinie tonów zwykłej obudowy, podział na skrzydła wzdłuż szwu, nakładki prądu i ektoplazmy.
- Wpisy `battle_swap_*` w `data/assets.json`. W grze: `scripts/ui/j4/reel_mode_swap.gd`, czasy `ui.reel_mode_swap` w
  `data/balance.json`, pokaz `tests/scenes/reel_swap_probe.tscn -- --variant=a|b|old` (`--rm` – przenikanie).
- Cokół skrzydeł (y 960–1080) powtarza się co 120 px na wyższym oknie; para: `reel_mode_swap_steam` z `../roj_25_12/reel_mode_swap/`.
