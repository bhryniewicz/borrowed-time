# studio_c – plansza studia: postać w kapturze podnosi latarnię

`scene.frag` (podmalówka SDF) → `render.mjs` (Chromium) → `paint.py` (fasety pędzla, tusz, mgła, znak, taśma, podgląd).
Kadry, prostokąty i pozy klatek: `anim.json`. Nazwy studia nie ma w żadnej grafice – wpisuje ją gra.

    THREE_DIR=<katalog pakietu three> node render.mjs --out=RAW && python3 paint.py RAW WORK

Wynik: `assets/sprites/v3/roj/studio_c_{bg,bg_dark,mark,anim}.png`. Taśma: 0–5 podnoszenie, 6–7 zapłon, 8–11 pętla.
