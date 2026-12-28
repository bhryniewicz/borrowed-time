# Zator (`the_clog`) – figura na sali, styl małych demonów (29.12.2026)

Bryła: pole odległości w three.js (`boss.js` pozy i ruch, `shader.js` kształt i bufory). Farba: `farba.py` = wspólne
`../../bossy/kit/toy.py` (komórki 2×2 px, płaskie tony, tusz między częściami, twarda alfa) + wyładowania, krew i rozpad
kałuży. Barwy na ekranie: `look_toy.json`.

```
THREE_DIR=<…>/node_modules/three node render.mjs RAW ss=1 [stan:klatka …]   # ok. 42 MB na klatkę – renderuj paczkami
python3 farba.py RAW KLATKI [stan:klatka …]
python3 ../../bossy/kit/pack_same.py RAW KLATKI boss_fig_the_clog [--gra]     # te same taśmy, kadr i kotwica
```

Punkty efektów (`scripts/ui/boss_fx/the_clog.gd`): SHOULDER = kaptur na lewym barku, BELLY = okno-zawór.
Twarze-stwory, ikony i kałuża: `../../bossy/boss_6/fx/`.
