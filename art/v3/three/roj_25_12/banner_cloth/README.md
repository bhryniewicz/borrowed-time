# banner_cloth – sztandar piętra na mosiężnym drążku (25.12.2026)

Duży proporzec z nazwą piętra zwija się od dołu na rulon w wąski pas z rozkładem fal. Jedna scena three.js
ma 14 stanów (8 zwijania, 6 przełożenia). Komórka grafiki = 2 px, alfa 0/255, tony
złożone z tokenów palety. Znaki fal rysuje `pack.py` z map znaków.

```
THREE_DIR=<pakiet three> node render.mjs --out=/tmp/bc && python3 pack.py /tmp/bc [podglad.png]
```

Współrzędne w px pliku, od lewego górnego rogu. Pliki w `assets/sprites/v3/roj/`.

## banner_cloth_big.png – 900×360
- Oś drążka y 28; środek x 450. Tkanina x 58…842.
- Ramka pola: x 138…762, y 76…216. Nazwa: x 150…750, y 84…164 (środek 450, 126). Podtytuł: x 150…750, y 182…210
  (środek 450, 196). Haftowana linia między nimi: y 172.

## banner_cloth_small.png – 760×104 (104 zamiast 96: rogi grotów i rulon)
- Oś drążka y 24. Sześć gniazd: środki x 120, 224, 328, 432, 536, 640; y 58; co 104 px.
- Znak fali 48×48 stawia się lewym górnym rogiem w (środek x − 24, 34).
- Pole widocznych znaków (przycięcie): x 66…694. Za nim znaki chowają się za bocznym zawinięciem.

## banner_cloth_morph.png – 7200×360, 8 klatek 900×360 (poziomo)
- Drążek stoi w miejscu (oś y 28, x 450); przesunięcie z miejsca dużego sztandaru na górę ekranu robi kod.
- Klatka 0 = `banner_cloth_big.png`. Klatka 7 = `banner_cloth_small.png` w punkcie (70, 4) płótna.
- Klatki 0–2: ramka pola znika (tekst wygasić w tym samym czasie); klatki 4–6: rosną gniazda; znaki wstawić w klatce 7.
- Propozycja: 14 kl./s, klatka 6 to lekkie przebicie.

## banner_cloth_shift.png – 760×624, 6 klatek 760×104 (pionowo)
- Pas jedzie w lewo o jedną falę. Znaki jadą z gniazdami: x znaku = x spoczynku − dx, dx = 10, 36, 68, 94, 108, 104 px.
- Potrzebne 7 znaków: 6 widocznych + następny na x 744. Klatka 5 = `banner_cloth_small.png`; po niej lista przesuwa się
  o jeden, a dx wraca do 0.

## banner_cloth_wave_<normal|miniboss|boss>_<done|now|next>.png – 48×48
`done` nadpalony i skreślony, `now` żar i złota obręcz (zakrywa obręcz gniazda), `next` przygaszony.
