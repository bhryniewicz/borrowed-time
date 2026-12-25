# Dzwonnica Egzorcyzmów v3 – kolory (rój, 25.12.2026)

Bryła, kadr 240×240, kotwica, klatki i `hit_frame` jak w `../anim_trap_exorcism_bell/`; `scene.js` i `render.mjs` bez zmian.
Zmienione tylko rampy w `pack.py`: mosiądz → jasna cyna (`TIN`), dzwon → szare żelazo (`BELL`), stal bez brązu (`STEEL`),
proporzec → bordo do `scab` (`CLOTH`). Prądu (niebieskiego) i zieleni tu nie ma; żywa czerwień = żar, lampki, rozgrzany znak, iskry.

- `trap_v3_exorcism_bell.png` = klatka 0 spoczynku, `_idle.png` 6 kl., `_work.png` 8 kl., **`hit_frame` = 2** (od 0), 10 kl./s.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> <katalog podglądu>
python3 check.py      # złoto = 0, alfa identyczna z pierwszą wersją
```
