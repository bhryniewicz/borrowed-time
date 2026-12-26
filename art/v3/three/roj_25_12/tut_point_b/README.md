# tut_point_b – ręka z piórem do samouczka (26.12.2026)

Koścista dłoń w rękawiczce urzędniczej z gęsim piórem oraz obrysy tuszem. Bez three.js: pola wysokości + pociągnięcia pędzla
(`farba.py`, silnik portretu `hr_a`), ta sama szata i tusz co prowadząca.

- `reka.py` – dłoń, pióro, mankiet, rękaw i taśma stuknięcia (`TAP`, obrót wokół nadgarstka + ugięcie lotki).
- `tusz.py` – pętle, strzałka, ptaszek, papier 9-patch. `podglad.py` – nałożenie na zrzut gry. `spakuj.py` – `fragment.json` i kopia do `assets/`.
- Całość: `./zrob.sh <katalog_wyjścia/> <zrzut_1920x1080.png> [tusz]` (ok. 3 min), potem `python3 spakuj.py <katalog/> <repo>/assets/sprites/v3/roj/`.
