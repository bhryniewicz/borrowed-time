# Naczelnik pieczęci v5 – próba języka brył (płyty)

Wzór autora z 2.01.2027: ciężka zbroja z dużych, rozdzielonych płyt; trochę dokładniej niż v4, dalej malowane bryłami. W grze pod tym samym id `boss_fig_chain_brute`
(te same taśmy, klatki, fps, płótno 576×480, kotwica, miejsce uderzenia pięści). Od razu ciemny: **bez** `_mat/ciemniej.py`.

- `parts.js` – klocki płyt: `plate` (obrys na krzywiźnie z fazą), `rim` / `band` (okucia), `barrel` (wielokątna beczka), `box` (palce), `hose` (rura karbowana), `cloth` (szmata).
  Faza ma osobne wierzchołki, więc granica tonu jest ostra. Płyta, której długość zależy od pozy, musi mieć `seg` (stała liczba punktów).
- `figure.js` bryła z pozy · `ruch.js` ruch (z v4; `ball` = środek pięści, `z` = wysunięcie ku widzowi) · `mat.json` farba: nadpisany preset (`gladko_px`, `miekko`, `linia_px`, `krawedz_px`).
- Klatki: `THREE_DIR=<pakiet three> N=2 DALEJ=1 python3 -B mat_tasmy.py <wynik>`, potem `… <wynik> --gra` i import Godota.
- Efekty (fala, pęknięcie, znaki) dalej z `../chain_brute_v4/mat_fx.py`.
- Powrót do v4: `python3 -B art/v3/archiwum_bossy_przed_v5/wroc.py chain_brute`, potem `godot --headless --path . --import`.
