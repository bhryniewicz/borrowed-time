# Pompa Solna v3 – kolory z 25.12 (`trap_v3_salt_pump`)

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs --out=<raw>                    # 14 stanów: 0–5 spoczynek, 6–13 praca
python3 pack.py <raw> [katalog podglądu]       # assets/sprites/v3/roj/trap_v3_salt_pump{,_idle,_work}.png
```

- Bryła, kadr 240×240, kotwica, klatki (6 + 8) i **`hit_frame` = 4** (od 0) jak w `anim_trap_salt_pump`; `scene.js` bez zmian.
- Zmienione tylko rampy w `pack.py`: mosiądz → cyna (`tin`: wylot, manometr, szczyt kopuły, piasta i korba, gałka wysięgnika)
  z jasnym blikiem od światła; proporzec i pokrętło zaworu → bordo (`scab`), bez `blood`; żar bez domieszki złota.
- Zieleni i niebieskiego brak: pompa nie ma ducha ani prądu.
- `pack.py` wypisuje kontrolę: złoto, alfa względem pierwszej wersji, liczniki niebieskiego i zielonego.
