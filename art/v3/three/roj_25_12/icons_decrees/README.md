# Ikony kar z Rozporządzeń kontrolera – 8 szt. 48×48

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw && python3 pack.py /tmp/raw [podglad.png]
```

Potok jak w `../icons_perks/`: bryły w `icons.js`, tony i kontur 1 px `void` w `pack.py`; tylko tokeny palety, alfa 0/255.
Wynik: `assets/sprites/v3/roj/icons_decrees{,_<nazwa>}.png`. Kolejność w arkuszu: block_perk, take_machine, take_crystal,
take_crystals, take_currency, end_floor, fine, audit. Lakowa pieczęć z krzyżykiem = wspólny znak konfiskaty
(take_machine, take_crystals, end_floor). Niepodpięte do gry.
