# reel_pipes_ring – rura obiegowa wokół kręgu (nakładka na panel bitewny)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>`; w katalogu `ref.png` = panel bitewny 519×1080 (wycinek x 1401–1920 zrzutu gry).
`scene.js` – bryły (klocki z `../../alembic_distill/solids.js`), `render.mjs` – id + normalne, `pack.py` – komórki 2 px, tony palety, cień, para, `podglad.py`.

Bieg: przepust w murze (lewa góra) → półpierścień za kręgiem → trójnik (odnoga do ołtarza z komorami) → wziernik → za zegarem → zawór → kolano w skrzynię wajchy → za kręgiem → przepust w prawej górze.

Wynik `assets/sprites/v3/roj/reel_pipes_ring_*.png` (519×1080 na klatkę, pozycja 0,0 panelu):
- `battle` – stan w fali (= ostatnia klatka `in` = pierwsza klatka `loop`), `calm` – puste (w zwykłym stanie nie ma kręgu),
- `in` – 8 klatek, ok. 90 ms: rura wysuwa się promieniście zza kręgu, odnoga schodzi do ołtarza, zawór się odkręca, szkło się napełnia, para,
- `loop` – 6 klatek, ok. 110 ms: para, bąble, wahnięcie zaworu.

Maska `keep()` w `pack.py` wycina wszystko, czego nie wolno zakryć. Warstwa: nad ramą, pod płomieniami i drążkiem wajchy; `in` puszczać, gdy krąg już stoi.
