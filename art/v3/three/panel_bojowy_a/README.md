# panel_bojowy_a – prawy panel w walce, wariant „zegar i ektoplazma” (27.12.2026)
`sh run.sh` (render, farba, wpisy w manifeście), potem import Godota. three.js jest tylko aparatem poza grą.
- `scene.js` – bryły w px panelu (519x1080): tarcza, zębatki, cewki Tesli, zbiorniki, komory; przebiegi normalne / materiał / głębokość / szkło / łuki.
- `pack.py` – farba w drabinie tonów zwykłej obudowy; mosiądz i miedź przygaszone (złoto mają tylko monety). Tło i kamienie pól z ramy v6.
- `pack_out.py` – rama bez ładunku, nakładki świateł (alfa = siła), taśmy ektoplazmy, zębatek i łuków, wskazówki.
- `manifest.py` – wpisy `battle_a_*` w `data/assets.json` (położenia, lampki, klatki). W grze: `scripts/ui/battle_panel_a.gd`,
  przełącznik `ui.battle_panel.variant`, pokaz `tests/scenes/battle_panel_probe.tscn -- --variant=a`.
