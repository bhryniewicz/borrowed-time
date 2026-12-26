# done_badge_a – pieczęć „wykonano" (ukończenie klasy)

Rogata czaszka z kłami w pierścieniu stempla i ptaszek „wykonano". Poziom 1: czarne żeliwo z ażurem (papier prześwituje).
Poziom 2: ta sama bryła, a w ażurze czerwona emalia, lak z ptaszkiem, stalowy wieniec, zielony płomyk ektoplazmy.

- `scene.js` – scena three.js (płaskorzeźby z siatki wysokości, rogi, liście, płomyk w shaderze); pozy: `1`, `2`, `g0`–`g4`.
- `render.mjs` – `THREE_DIR=<three> node render.mjs <raw> [pozy]`, rendery 1536×1664.
- `pack.py` – `python3 pack.py <raw> <podglad.png>`: zmniejszenie, wyostrzenie, kontur, ręczne bliki, taśma i podgląd.
- `rend.sh` – szybki podgląd surowych póz.

Wynik `assets/sprites/v3/roj/done_badge_a_*.png`: 96×104 (×2) i `_s` 48×52 (rozmiar na ekranie, jak dzisiejsze `char_mark` 24×26 ×2).
Taśma `done_badge_a_2_gain.png`: 6 klatek po 96×104 (`_s` po 48×52), bez pętli, proponowane 12 kl./s, `hit_frame` 1 (błysk stempla);
klatka 0 = poziom 1 z iskrą, klatka 5 = dokładnie poziom 2 (stan przy „Ogranicz ruch").
