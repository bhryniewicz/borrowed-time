# Ikony perków – drugi zestaw, 16 sztuk (48×48)

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw && python3 pack.py /tmp/raw [podglad.png]
```

Potok i styl z `../icons_perks/`. `icons.js` – bryły, `pack.py` – kratka 48×48, rampy materiałów z tokenów, kontur
1 px `void`; `VAR` = części o stałym kolorze (żar, bok bębna). Wynik: `assets/sprites/v3/roj/icons_perks_2{,_<nazwa>}.png`.
Kolejność w arkuszu (768×48): lever, reel, chamber, seven, manometer, boiler, valve, salt, bell, horn, ecto_vial, sigil,
badge, ledger, inspector, overtime_lamp. Niepodpięte do gry.
