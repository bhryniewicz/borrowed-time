# Generator Pieczęci v3 – kolory bez złota (`trap_v3_seal_generator`, 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs <katalog renderów>
python3 pack.py <katalog renderów> [katalog podglądu]
```

Bryła, kadr, kotwica i klatki jak w `anim_trap_seal_generator` (sceny tylko skopiowane); zmienione same rampy:
mosiądz (obręcz siłownika, manometr, pokrętło) → `STEEL` (jasna stal z blikiem), proporzec → bordo (najwyżej `scab`).
Bez niebieskiego – ta maszyna nie ma prądu. Wynik: `assets/sprites/v3/roj/trap_v3_seal_generator{,_idle,_work}.png`
(240×240, 6 i 8 klatek), **`hit_frame` = 5** (od 0). `pack.py` na końcu sprawdza złoto i zgodność alfy z pierwszą wersją.
