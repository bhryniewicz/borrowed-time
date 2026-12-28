# Pan Nadgodzina (`boss_fig_overtime`) – figura w stylu małych demonów (29.12.2026, ROBOCZE)
`figure.js` – bryła SDF i pozy (idle 12, walk 16, attack 10, hit 4, die 12), `look_toy.json` – barwy na ekranie. Narzędzia: `../../bossy/kit/`.
```
THREE_DIR=<pakiet three> node ../../bossy/kit/render.mjs . <raw>
python3 ../../bossy/kit/toy.py . <raw> <klatki> boss_fig_overtime
python3 ../../bossy/kit/pack_same.py <raw> <klatki> boss_fig_overtime [--gra]
```
Bufory to ok. 38 MB na klatkę (2 GB całość). Zegar w piersi musi trafiać w `CHEST` (9, −157) z `scripts/ui/boss_fx/overtime.gd`.
Tarcza, wskazówka i wahadło nakładek: `../../bossy/boss_3/fx/` (używa `../paint.py`).
