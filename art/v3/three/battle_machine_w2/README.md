# Maszyna bitewna – makieta w2 „Ołtarz egzorcysty” (24.12.2026, czeka na decyzję autora)

Tylko makieta, nic stąd nie jest w grze. `panel.js` = bryła kamienia (three.js jako aparat), `symbole.py` = 6 symboli 28×28,
`sklad.py` = kratka 2 px, paleta, świece, runy, tabliczki 3×3, `plansze.py` = plansze i scenorys przemiany.

```
export THREE_DIR=<…>/node_modules/three
node render.mjs panel --samples=16 --out=<praca>/raw     # 5–15 min bez karty graficznej
cp *.py <praca>/src/ && python3 <praca>/src/plansze.py <praca>/raw   # <praca>/shot00000009.png = zrzut main_screen_probe
```
