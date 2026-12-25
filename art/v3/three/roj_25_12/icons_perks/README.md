# Ikony perków – próbny zestaw 8 (48×48)

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw && python3 pack.py /tmp/raw [podglad.png]
```

`icons.js` – bryły (kanał = materiał i część, drugi przebieg = normalna); `pack.py` – kratka 48×48, rampy materiałów
z tokenów, kontur 1 px `void`. Wynik: `assets/sprites/v3/roj/icons_perks{,_<nazwa>}.png`. Kolejność w arkuszu:
contract, overtime, bonus, wrench, coil, lantern, stamp, gear. Niepodpięte do gry.
