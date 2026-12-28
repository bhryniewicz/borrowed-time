# Zmiana bohatera z three.js (24.12.2026, w grze na ekranie wyboru postaci)

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shader Godota.
Po jednym przejściu na wchodzącą postać, 49 klatek przy 60 kl./s (0,82 s):

- `condemned` (Pracownik, 29.12.2026) – cały kadr to ekran starego monitora: szum, start systemu firmy, logowanie, rozbłysk,
  postać łapie się w ekranie, obudowa odjeżdża. 66 klatek (1,1 s), odsłonięcie od klatki 42. Bez three.js:
  `python3 condemned_monitor.py DIR && python3 condemned_monitor.py DIR --pack` (jedna wersja, bez `_b` i `_id`).
- `butcher` – od pierwszej klatki gaz zasłania cały kadr, od 15. klatki rzednie (najpierw na postaci) i odsłania nową
  ilustrację (28.12.2026). Bez three.js: `python3 butcher_gaz.py DIR && python3 butcher_gaz.py DIR --pack` (jedna,
  malowana taśma; bez `_id`). W spoczynku gaz z lufy płynie w `char_enter_alive.gdshader` (`CharEnterFx.GAS`).
- `penitent` (Czyściciel, 28.12.2026) – ciemna malowana mgła od pierwszej klatki, jeden odczyt detektora na cały ekran
  0 → 100 %, błysk i dopiero wtedy koło światła z detektora odsłania ilustrację. Bez three.js:
  `python3 penitent_licznik.py DIR && python3 penitent_licznik.py DIR --pack` (jedna wersja, bez `_b` i `_id`). `over_ui`
  we wpisie = taśma nad kartą i kamieniami. Położenie detektora (DET) pasuje do kadru `char_screen_penitent`.
- `gambler` (Hazardzista, 28.12.2026) – malowana mgła i wir kart zakrywają cały kadr od pierwszej klatki, w klatce 25 dwie
  kości uderzają, karty rozlatują się i dopiero wtedy mgła rzednie od postaci. Bez three.js:
  `python3 gambler_karty.py DIR && python3 gambler_karty.py DIR --pack` (jedna wersja, bez `_b` i `_id`).
- `clockmaker` – malowana tarcza ze spiralną przysłoną zakrywa cały kadr, bije dwunasta, przysłona się rozwija (28.12.2026).
  Bez three.js: `python3 clockmaker_tarcza.py DIR && python3 clockmaker_tarcza.py DIR --pack`; jedna wersja, wpisy `_b`
  w manifeście wskazują te same pliki.

Ilustracji NIE ma w klatkach: maska mówi, gdzie widać starą i nową, a macierze – jak leci każdy kawałek starej.

1. `THREE_DIR=<katalog pakietu three>` (albo `npm install three` tutaj), potrzebny Playwright z Chromium.
2. `node render.mjs clockmaker --out=DIR/clockmaker` (`--frames=0,18,30 --samples=4` = próba); wszystko: `sh run_all.sh DIR`.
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
