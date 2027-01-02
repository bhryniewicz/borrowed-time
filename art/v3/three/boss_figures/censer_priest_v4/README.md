# Kapelan zakładowy (`boss_fig_censer_priest`) – figura matowa, od razu w ciemnej tonacji (02.01.2027)

Wzór: ilustracja autora `boss_splash_censer_priest`. Ogólne zasady: `../MAT.md`.

1. Klatki: `THREE_DIR=<pakiet three> OMP_NUM_THREADS=1 PX=96 N=4 DALEJ=1 python3 -B tasmy.py <wynik>` (136 klatek, ok. 7 s procesora na klatkę).
2. Do gry: `python3 -B wgraj.py <wynik>` (taśmy, `.tres`, sprite, punkty `censer` w `data/boss_fx/censer_priest.json`, własne wpisy manifestu), potem import Godota.
3. Dym, znak leczenia, ikona: `python3 -B mat_fx.py --gra`.

- Kadr 576×416, stopy [250, 396], 7 taśm: idle, walk, attack, hit, die, `charge` (2 s zapowiedzi), `vent` (1 s po wybiciu). Liczby i fps: `ruch.js`.
- `charge` i `vent` są w marszu, bo Kapelan się nie zatrzymuje. Klatkę podaje `scripts/ui/boss_fx/censer_priest.gd`.
- `ciemniej.py` nie jest potrzebne.
