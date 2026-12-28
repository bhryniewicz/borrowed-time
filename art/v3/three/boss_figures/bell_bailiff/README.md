# Komornik z dzwonami (`boss_fig_bell_bailiff`) – postać w sali (ROBOCZE)

Styl małych demonów hordy: twarde komórki 2×2 px taśmy, 5 tonów na materiał, tusz między częściami, bez mgły i pędzla.
Bryła (SDF) `figure.js`, kości i ruch `rig.js`, barwy `look_toy.json`, krew i popiół `farba.py`; aparat i farba z `../../bossy/kit/`.

```
THREE_DIR=<pakiet three 0.170> node render.mjs RAW            # albo RAW idle:0 attack:5 = próba; pomija gotowe klatki
python3 farba.py RAW KLATKI
python3 ../../bossy/kit/pack_same.py RAW KLATKI boss_fig_bell_bailiff --gra     # bez --gra: podgląd i kontrola
```

Kadry, liczba klatek i kotwice zostają z `data/assets.json`. Zmiana `bellP`/`bellR` w `rig.js` = nowe `bells` z `../../bossy/boss_4/fx/bells.mjs`.
