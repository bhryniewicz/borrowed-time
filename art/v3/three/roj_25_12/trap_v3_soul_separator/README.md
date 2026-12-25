# Separator Dusz – kolory v3 (`trap_v3_soul_separator`)

`THREE_DIR=<…/node_modules/three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_v3_soul_separator.png` (240×240),
`…_idle.png` (6 kl.), `…_work.png` (8 kl.) + `podglad.png`. Surowe rendery są kasowane po spakowaniu.

- Bryły, pozy, kadr i kotwica 1:1 z `../anim_trap_soul_separator/`; **`hit_frame` = 4** (od 0) w `work`.
- Zmiany tylko w `pack.py`: dawny mosiądz (kołnierze latarni, obręcz obrotnicy, nity) = jasna cyna z blikiem, pierścienie = stal,
  żar i płomyki bez złota (`alarm` → `bone`). Zieleń = duch i jego runy. Brak prądu, więc brak niebieskiego.
- `check()` w `pack.py` liczy przy każdym przebiegu: złoto, zgodność maski alfa z pierwszą wersją, piksele niebieskie i zielone.
