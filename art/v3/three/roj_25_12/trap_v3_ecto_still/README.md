# trap_v3_ecto_still – Destylator Ektoplazmy, kolory v3 (25.12.2026)

Kopia `../anim_trap_ecto_still/`: bryła, kadr, kotwica i ruch bez zmian (`scene.js`, `render.mjs`), inne tylko rampy w `pack.py`.

- Złoto → jasna stal/cyna (`TIN`: `ash-light` ↔ `bone`, odrobina błękitu dla chłodu). Koło zaworu, obręcze, stopki kolb, ramka zegara.
- Jasne tony korpusu bez brązu (`ash-light` + `bone`), proporzec bordo (`scab-deep`…`scab-dark` + `scab`).
- Zieleń (mgła, ektoplazma, kropla) i żar w szkle bez zmian. Brak prądu, więc brak niebieskiego.

Wynik: `trap_v3_ecto_still.png`, `_idle.png` (6 kl.), `_work.png` (8 kl., **`hit_frame` = 6**, od zera).

```
THREE_DIR=<pakiet three> node render.mjs <raw>
python3 pack.py <raw> assets/sprites/v3/roj      # potem skasować <raw>
python3 check.py <plansza 1920×1080> <katalog podglądu>
```
