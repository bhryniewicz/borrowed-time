# banner_scroll – zwój „grafik zmiany” (sztandar piętra → pasek 6 fal)

Odtworzenie: `THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut gry 1920x1080>`
(`scene.js` bryły, `frames.json` pozy, `pack.py` paleta + nadruk + stemple, `podglad.py` makieta). Komórka = 2 px, alfa 0/255, filtr Nearest, skala 1.
Pliki: `assets/sprites/v3/roj/banner_scroll*.png`. Tekstów w grafice nie ma. Współrzędne w px od lewego górnego rogu grafiki.

| Plik | Rozmiar | Klatki |
| --- | --- | --- |
| `_big` | 900×360 | 1 |
| `_small` | 760×96 | 1 |
| `_morph` | 7200×360 | 8 × 900×360 |
| `_shift` | 4560×96 | 6 × 760×96 |
| `_wave_{normal,miniboss,boss}_{done,now,next}` | 48×48 | 1 |

## Pola – duży
- nazwa piętra: x 150, y 84, 600×84 (środek 450,126)
- podtytuł: x 210, y 182, 480×30 (środek 450,197)
- 6 okienek grafiku (można zostawić puste albo wstawić znaki fal): x = 210 + 86·i, y 224, 48×48

## Pola – mały (i = 0..5)
- pole fali: x = 68 + 104·i, y 26, 104×44; znak 48×48 w x = 96 + 104·i, y 24
- znaki rysuj NAD taśmą, przycięte do x 60..700 (dalej są wałki)

## Morph (duży → mały)
Klatka 0 = `_big`, klatka 7 = `_small` wklejony w (70,132) – oba piksel w piksel. Środek stały (450,180): w grze przesuwaj środek
klatki od miejsca dużego do małego, po klatce 7 podmień na `_small`. 0–2 zwijanie, 3 zwój zamknięty pieczęcią, 4 wałki składają się
jak teleskop i pęka lak, 5–7 rozwija się taśma. Teksty zgaś przed klatką 1; znaki fal pokaż po klatce 7. Tempo robocze: 12 kl./s.

## Shift (przewinięcie o jedno pole w lewo)
Przesunięcie papieru w klatkach 0–5: 0, 8, 28, 56, 84, 100 px; potem klatka 0 z listą fal przesuniętą o jedną (104 px).
Znaki przesuwaj o te same wartości, a siódmy (nowy) znak zacznij w x = 96 + 104·6. Tempo robocze: 12 kl./s.
