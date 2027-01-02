# Naczelnik pieczęci (chain_brute) – figura i efekty

Boss losowy 10: rogaty olbrzym w łańcuchach i pętlach kabli, w pięści kula z wyładowaniami (wzór: `boss_splash_chain_brute`). Od razu w macie i ciemnej tonacji
(`../MAT.md`), więc **bez** `_mat/ciemniej.py`.

- `parts.js` klocki · `figure.js` bryła z pozy · `ruch.js` ruch (idle, walk, attack, hit, charge, vent, die) · `mat.json` farba.
- Klatki: `THREE_DIR=<pakiet three> N=2 DALEJ=1 python3 -B mat_tasmy.py <wynik>`, potem `… <wynik> --gra` (taśmy, `.tres`, sprite, wpisy w manifeście) i import.
- `vent` cofa się w kadrze o drogę bossa (45 px/s, 16 kl./s = 2,8125 px na klatkę), więc pięść stoi na posadzce; gra wybiera klatkę z przebytej drogi
  (`vent` w `data/boss_fx/chain_brute.json`). Zmiana tempa bossa losowego nie wymaga nowych klatek.
- Efekty: `mat_fx.py <katalog> [--gra]` → fala płyt, pęknięcie, dwa znaki; rysuje je `scripts/ui/boss_fx/chain_brute.gd`.
- Podgląd: `tests/scenes/chain_brute_probe.tscn` (klatki JPG: marsz, zamach, uderzenie, śmierć).
