# Kondensator Strachu v3 – nowe kolory (`trap_v3_fear_condenser`, 25.12.2026)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_v3_fear_condenser.png`,
`_idle.png` (6 kl.), `_work.png` (8 kl.); klatka 240×240, 10 kl./s, **`hit_frame` = 5** (od 0).

- Bryła, kadr, kotwica i klatki jak w `trap_fear_condenser` / `anim_trap_fear_condenser`; zmienione tylko kolory w `pack.py`.
- Miedź/złoto → jasna stal z blikiem; szkło kondensatorów, iskry i rowki cewek → `volt #559fe8` / `volt-dark #275290`,
  rdzeń błysku `bone`; proporzec bordo (`scab`) z krzyżem `flesh-dark`; żywa czerwień tylko w żarze płyty.
- Wartości `volt` / `volt-dark` są wpisane w `pack.py` (nadpisują tokens.json).
- `pack.py` sprawdza: zero złota, alfa jak w pierwszej wersji, niebieski > zielony.
