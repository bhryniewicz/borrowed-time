# done_badge_d – odznaka pracownika (poziom ukończenia klasy)

- Poziom 1: czarna żelazna tarcza, miotła i pusty zębaty chwytak-pułapka na krzyż, trzy zgaszone palniki.
- Poziom 2: ta sama tarcza, czerwone szkliwo, stal, listki, wstęga, zielone płomyki, w chwytaku złapana kula ektoplazmy.
- Puste miejsce: blady zarys tarczy.

Wynik w `assets/sprites/v3/roj/`: `done_badge_d_{1,2,empty}.png` 96×104 (×2) i `_s.png` 48×52 (rozmiar pola `CharMarksRow`);
`done_badge_d_2_gain.png` 576×104 i `_gain_s.png` 288×52 – 6 klatek bez pętli, sugerowane 12 kl./s; klatka 0 = poziom 1 z iskrą,
2 = błysk (hit_frame), 5 = dokładnie poziom 2. Filtr liniowy.

`THREE_DIR=<pakiet three> bash run.sh <katalog roboczy> "" 20 --big` (render 1152×1248, uśrednianie świateł → miękkie cienie).
`scene.js` – geometria, światła, pozy; `pack.py` – kontury, bliki, rampa żelaza, płomyki, taśma; `podglad.py` – podgląd.
