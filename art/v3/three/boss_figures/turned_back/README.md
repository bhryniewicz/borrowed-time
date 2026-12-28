# Odwrócony (`boss_fig_turned_back`) – figura w sali, styl małych demonów (29.12.2026, robocze)

`figure.js` = bryła (SDF w three.js) i pozy 47 klatek, `look_toy.json` = rampy barw na ekranie. Wspólne narzędzia: `../../bossy/kit/`.

```
THREE_DIR=<…>/node_modules/three bash render.sh <robocze> idle:0 idle:1 …      # ok. 30 s na klatkę
python3 ../../bossy/kit/pack_same.py <robocze>/raw <robocze>/kl boss_fig_turned_back --gra   # podmienia taśmy, ten sam kadr
```
Kolce wychodzą z pleców na wysokości 190 px ekranu nad stopami (`BACK` w `scripts/ui/boss_fx/turned_back.gd`).
