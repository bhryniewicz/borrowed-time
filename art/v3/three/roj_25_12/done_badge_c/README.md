# done_badge_c – duszek w słoju (odznaka ukończenia klasy)

Poziom 1: czarne żelazo, duszek siedzi w słoju, elektrody zimne. Poziom 2: ten sam rysunek w kolorze – stalowa
pokrywa, czerwona wstążka, ektoplazma, łuk `volt`, duszek puszcza oko. `empty` = blady ślad obrysu.

- `badge.js` – scena three.js, każda warstwa osobno (1 jednostka = 1 px odznaki 48×52, render 1152×1248).
- `render.mjs` – `THREE_DIR=<katalog three> node render.mjs --out=RAW [--only=warstwa,…]`
- `pack.py` – `python3 pack.py RAW assets/sprites/v3/roj PODGLAD.png` (składanie, kontur, rant, zmniejszenie, taśma)

Wynik w `assets/sprites/v3/roj/`: `done_badge_c_{1,2,empty}.png` 96×104, `…_s.png` 48×52 (= komórka `CharMarksRow`),
`done_badge_c_2_gain.png` 576×104: 6 klatek 96×104, 12 kl./s, bez pętli, `hit_frame` 2 (rozbłysk).
Klatka 0 = poziom 1, klatka 5 = `done_badge_c_2.png` (stan końcowy przy „Ogranicz ruch").
Podpowiedź tików: 2, 1, 1, 2, 2, 1. Filtr liniowy.
