# reel_left_pipes_c – mechanizm po lewej stronie zwykłego automatu
Nakładka 519×1080 na panel (warstwa: nad ramą, pod bębnami, licznikiem i wajchą). three.js daje numer części, normalną i głębokość; tony robi `pack.py` skórą panelu (`skora.py`, komórka 2,4 px).
- **Bieg:** rozeta w murze (22, 386) → złącze z gwizdkiem → wziernik y 435–463 → kolano → radełkowane pokrętło (x 33–42) → żeliwna obudowa x 43–97, oś y 543 (lustro obudowy wajchy) z dźwignią i manometrem (80, 465) → rura Ø 12 po gzymsie, y 591 → kołnierz przy obudowie wajchy (x 417).
- **Pliki** (`assets/sprites/v3/roj/`): `reel_left_pipes_c.png`; `_spin.png` 6 klatek w pętli, ok. 9 kl./s, klatka 0 = statyczna; `_win.png` 6 klatek raz, potem powrót do statycznej (impuls idzie rurą od lewej do wajchy w klatkach 0–4). Taśmy poziome, klatka 519×1080.
- **Alfa:** metal 255, cień, zacieki i para 254. Cień ma wypalone tony kamienia z `panel_bazowy.png`: po zmianie ramy panelu trzeba przeliczyć.
- **Budowa:** `THREE_DIR=… sh run.sh <katalog roboczy>`; test: `python3 test_zgodnosci.py <png>`.
