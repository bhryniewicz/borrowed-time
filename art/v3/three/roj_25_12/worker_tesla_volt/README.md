# worker_tesla_volt – operator cewki Tesli z niebieskim prądem

`bash run.sh` (ok. 20 s) → `assets/sprites/v3/roj/worker_tesla_volt{,_idle,_attack,_hit,_shot}.png` + podgląd w katalogu roboczym.
Scena, render i kształt łuków pochodzą z `../worker_tesla/` (tylko czytane); `pack.py` podmienia barwę prądu.
Klatki, tempo, kotwica, zaczep strzału i `hit_frame` = 4 – bez zmian, patrz `../worker_tesla/README.md`.

- `volt`: otoczka łuków, żar uzwojenia, rura wyładowcza plecaka, iskry; rdzeń `bone`; poświata między `volt-dark` a `volt`.
- Czerwone zostają: szarfa, ogon, zimne uzwojenie cewki.
- `pack.py` przerywa pracę, jeśli render odbiega od oryginału, piksel poza maską prądu się zmienił albo różni się alfa.
