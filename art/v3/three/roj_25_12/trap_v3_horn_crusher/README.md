# trap_v3_horn_crusher – Kruszarka Rogów, kolory z 25.12.2026

Bryła, kadr, kotwica i klatki z `anim_trap_horn_crusher`; zmienione tylko rampy materiałów w `pack.py`. `bash run.sh` (ok. 25 s)
→ `assets/sprites/v3/roj/trap_v3_horn_crusher{,_idle,_work}.png`; surowe `raw/` skasuj po spakowaniu.

- `_idle` 6 kl. (5 kl./s), `_work` 8 kl. (10 kl./s), **`hit_frame` = 5** (od 0). Sprite spoczynku = klatka 0 `_idle`.
- Mosiądz (zawór, opaska rury, piasty) → jasna cyna; okucia, łańcuch i kolce → szarości stali (`steel-1..3`: tony między `ash-light` a `bone`, odbarwione).
- Bez zmian: rogi (kość), bordowy proporzec, żar. Brak niebieskiego i zielonego – maszyna mechaniczna, bez prądu i duchów.
- `pack.py` na końcu sprawdza złoto i maskę alfa względem pierwszej wersji.
