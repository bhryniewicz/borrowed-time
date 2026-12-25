# Ikony towarów Sklepu, 10 sztuk (64×64)

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw && python3 pack.py /tmp/raw [podglad.png]
```

Potok i styl z `../icons_perks_2/`. `icons.js` – bryły, `pack.py` – kratka 64×64, rampy materiałów z tokenów, kontur
1 px `void`; `VAR` = części o stałym kolorze, końcówka numeru 15 i `PRINTS` = nadruk bez konturu wokół.
Wynik: `assets/sprites/v3/roj/icons_shop{,_<nazwa>}.png`. Kolejność w arkuszu (640×64): seal_license, repair_kit,
salt_bag, holy_oil, spare_gear, steam_cell, ecto_jar, blueprint, overtime_pass, lucky_token. Niepodpięte do gry.
