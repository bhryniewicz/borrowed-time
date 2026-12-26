# Zmiana bohatera z three.js (24.12.2026, w grze na ekranie wyboru postaci)

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shader Godota.
Po jednym przejściu na wchodzącą postać, 49 klatek przy 60 kl./s (0,82 s):

- `condemned` – łańcuch napina się, ogniwo pęka, stara ilustracja rozpada się na odłamki.
- `butcher` – postać rozpyla gaz: kłęby z lufy zalewają kadr i rzedną (26.12.2026, zamiast tasaka). Bez three.js:
  `python3 butcher_gaz.py DIR && python3 butcher_gaz.py DIR --pack` (obie wersje, A i B; bez `_id`).
- `penitent` – z detektora w dłoni lecą w górę migające odczyty (12, 47, 83, 100 %), impulsy światła odsłaniają nową
  ilustrację (maska liczona w penitent.js; położenie detektora pod kadr `char_screen_penitent`).
- `gambler` – talia zasłania kadr i odlatuje, dwie kości.
- `clockmaker` – zegarek i przysłona zamykają się i otwierają.

Ilustracji NIE ma w klatkach: maska mówi, gdzie widać starą i nową, a macierze – jak leci każdy kawałek starej.

1. `THREE_DIR=<katalog pakietu three>` (albo `npm install three` tutaj), potrzebny Playwright z Chromium.
2. `node render.mjs condemned --out=DIR/condemned` (`--frames=0,18,30 --samples=4` = próba); wszystko: `sh run_all.sh DIR`.
3. `python3 pack.py DIR` → `assets/anim/char_enter_3d/`, potem `godot --headless --import`.
   Import: taśma i `_mask` jako VRAM Compressed (`compress/mode=2`, BC1, bez mipmap) – cała postać to ok. 25–32 MB
   pamięci karty zamiast 150; `_id` i `_path` bezstratne z `fix_alpha_border=false` (to dane, nie obraz).

4. Wersja B (malowana jak stempel wejścia, słabiej): `python3 pack.py DIR --style=b` → `char_enter_3d_<id>_b*`; `_path`
   i `_id` wspólne. Przełącznik: `CharEnter3D.DEFAULT_STYLE` (`a`/`b`), sonda `--style=a|b`. Po wyborze autora zbędny
   zestaw i jego wpisy w manifeście usunąć (każdy to ok. 127 MB po imporcie).

`malowanie.py` – pędzle wersji B (funkcje z `../transitions/paint.py`). `aparat.js` – kamera, światła, maski, pękanie, lot odłamków. `kit.js` – szum, materiały, próbkowanie
(własna kopia z przejść ekranów). `kolory.py` – sprowadzenie klatek do palety: rampy z tokenów i barw zmierzonych na
ilustracjach postaci, jasność nie wyższa niż ilustracji.
`HIT` w skrypcie = `hit_frame` we wpisach `char_enter_3d_*` w `data/assets.json`. W grze: `scripts/ui/char_enter_3d.gd`
(węzeł w `char_art_stage.gd`), film: `tests/scenes/character_select_probe.tscn -- --tour=…`.
