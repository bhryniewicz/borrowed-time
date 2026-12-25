# Piec Oczyszczenia v3 – kolory (rój, 25.12.2026)

Bryła, kadr 240×240, kotwica, klatki i `hit_frame` jak w `../anim_trap_cleansing_furnace/`; sceny bez zmian.
Zmienione tylko rampy (`kolory.py`): mosiądz → cyna, żelazo i kamień w szarościach, proporzec bordo, najgorętszy żar czerwień → kość.
Prądu (niebieskiego) i zieleni tu nie ma.

- `trap_v3_cleansing_furnace.png` = klatka 0 spoczynku, `_idle.png` 6 kl., `_work.png` 8 kl., **`hit_frame` = 3** (od 0), 10 kl./s.
- `bryla/` – wzorzec części nieruchomych (kopia `../trap_cleansing_furnace/`), `pack.py` – taśmy, `check.py` – kontrola i podgląd.

```
THREE_DIR=<…>/node_modules/three sh build.sh <katalog roboczy>
```
