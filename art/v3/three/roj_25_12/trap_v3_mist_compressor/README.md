# trap_v3_mist_compressor – Kompresor Mgły, kolory z 25.12.2026

Bryła, kadr, kotwica, klatki i ruch z `../anim_trap_mist_compressor`; zmienione tylko rampy materiałów w `pack.py`.

- `_idle` 6 kl., `_work` 8 kl. (10 kl./s), **`hit_frame` = 5** (od 0); sprite spoczynku = klatka 0 `_idle`.
- Mosiądz → jasna cyna z blikiem, proporzec → bordo, najgorętszy żar → czerwień z kością. Zieleń (mgła) bez zmian, prądu brak.

```
THREE_DIR=<…>/node_modules/three node render.mjs <raw>
python3 pack.py <raw> [katalog podglądu]      # na końcu check.py; potem skasuj <raw>
```
