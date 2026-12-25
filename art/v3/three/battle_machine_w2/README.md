# Maszyna bitewna – makieta w2 „Ołtarz egzorcysty” (24.12.2026, czeka na decyzję autora)

Tylko makieta, nic stąd nie jest w grze. `panel.js` = bryła kamienia (three.js jako aparat), `symbole.py` = 6 symboli 28×28,
`sklad.py` = kratka 2 px, paleta, świece, runy, tabliczki 3×3, `plansze.py` = plansze i scenorys przemiany.

```
export THREE_DIR=<…>/node_modules/three
node render.mjs panel --samples=16 --out=<praca>/raw     # 5–15 min bez karty graficznej
cp *.py <praca>/src/ && python3 <praca>/src/plansze.py <praca>/raw   # <praca>/shot00000009.png = zrzut main_screen_probe
```

## W grze od 24.12.2026 (pierwsza wersja, autor będzie ją zmieniał)

`python3 warstwy.py` składa z `raw/` (przebiegi three.js tej makiety) warstwy `assets/ui/side_panel/battle/*.png` i wpisy
`panel_battle_*` w `data/assets.json`: rama z kręgiem, ołtarz z 6 komorami, mur, światło świec, płomienie, runy (czerwone
i zielone), zapalona obręcz, zapalona wnęka. Położenia (`points`, `origins`, `niches`, `bar`, `plaque`, `bridge`, `cut`)
są w manifeście. Kamienie pól i obudowa wajchy są skopiowane 1:1 z ramy v6. W grze rysuje to `scripts/ui/j4/battle_skin.gd`;
pokaz: `tests/scenes/battle_skin_probe.tscn`.
