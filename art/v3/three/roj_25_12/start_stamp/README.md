# start_stamp – przycisk „ZACZNIJ FALĘ" (pieczątka na druku zlecenia)

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [podglad.png zrzut_gry_1920x1080.png]
```

`scene.js` – bryły (kratka 160×100) i pozy stempla (`POSES`); `pack.py` – paleta z tokenów, druk, odcisk, pył.
Wynik w `assets/sprites/v3/roj/`, piksel 2 px, wspólny kadr 320×200 i kotwica dla wszystkich plików:

- `start_stamp_idle.png`, `start_stamp_hover.png`, `start_stamp_locked.png` – 1 klatka;
- `start_stamp_press.png` – 8 klatek 320×200 w poziomie, jednorazowa, ok. 14 kl./s; klatka 0 = poza z hover,
  `hit_frame` = 3, klatka 7 = spoczynek z odciskiem (dalej `locked`). Przy „Ogranicz ruch” od razu klatka 7.

Pole na napis z gry: `Rect2(24, 94, 158, 46)` (wnętrze ramki; dwa wiersze po 24 px). Kolor napisu `void-deep`,
w `locked` – `flesh`. Obszar kliknięcia: `Rect2(0, 54, 320, 146)`; wyżej wystaje tylko stempel.
Surowe rendery są tylko w katalogu roboczym – po spakowaniu kasować.
