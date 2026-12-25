# trap_states_mech – uszkodzone i zniszczone pułapki rodziny mech

`./run.sh [id…]` → `assets/sprites/v3/roj/trap_states_mech_<id>_{damaged,broken}.png` (240×240, kadr i kotwica jak `trap_<id>.png`)
dla `horn_crusher`, `salt_pump`, `exorcism_bell`, `relic_mill`.

- `render.mjs` serwuje oryginalne `../trap_<id>/scene.js` (bez zmian na dysku) i wstrzykuje zaczepy; zmiana sceny źródłowej przechodzi tu sama.
- `states.js` – co się rusza, znika i dochodzi w każdym stanie; maski ruszonych brył (`touch` nowe miejsce, `touch0` dawne).
- `pack.py` – kolory z `../trap_<id>/pack.py`; z nowego renderu tylko ruszone bryły (+1 komórka konturu) i światło żaru, reszta to kopia `trap_<id>.png`.
- `marks.py` – pęknięcia, iskry i dym w komórkach 120×120.
