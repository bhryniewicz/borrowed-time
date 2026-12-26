# done_badge_b – odznaka ukończenia klasy „brama i kłódka sali”

Potok: `scene.js` (three.js, 1 jednostka = 1 px ikony 48×52) → `render.mjs` (1536×1664, przebieg barwy i numerów części)
→ `pack.py` (tony żeliwa/stali, malarskie plamy, kreski między częściami, ręczne blaski, kontur) → `podglad.py`.
Całość: `THREE_DIR=<pakiet three> ./run.sh <katalog roboczy> [zrzut ekranu]`.

Wynik w `assets/sprites/v3/roj/`: `done_badge_b_{1,2,empty}.png` 96×104 oraz `_s` 48×52 (komórka `CharMarksRow`);
`done_badge_b_2_gain.png` 576×104 (6 klatek 96×104) i `_gain_s` 288×52. Filtr: `linear`.

- Poziom 1: czarna tabliczka-brama z kratą, kłódką i zwornikiem w kształcie ucha klucza; dziurka na wylot (widać tło).
- Poziom 2: ta sama brama + stalowy wieniec, czerwony proporzec i oczko, zielony duszek w szkiełku kłódki.
- Pusty: blady odcisk poziomu 1.
- Taśma (bez pętli, proponowane 12 kl./s): 0 czarna ze światłem w dziurce, 1 zapłon, 2 błysk (`hit_frame` = 2), 3 pierścień
  i rosnący wieniec, 4 iskry, 5 = dokładnie `done_badge_b_2`. „Ogranicz ruch”: od razu klatka 5.
