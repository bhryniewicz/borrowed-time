# Ikona Złomu „urwany zawór” z three.js (25.12.2026, do wyboru autora; NIE w grze)

1 – zasuwa z boku (koło w skrócie, trzpień, rura z kołnierzem i przełomem); 2 – koło na wprost, rura na skos.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>     # materiał + ton toon, 32 px na komórkę
python3 -B pack.py <surowe> [podglad.png]                     # assets/sprites/v3/roj/scrap3d_valve_{1,2}{,_s,_none,_none_s}.png
```

Komórka = głosowanie większości, potem token palety i kontur `void`. Małe 12×12 mają osobne, uproszczone sceny.
Ręczne poprawki komórek są jawnie w `RETUSZ` (`pack.py`) – po zmianie sceny trzeba je przejrzeć.
