# Ikona Złomu – cztery warianty (25.12.2026, do wyboru autora; NIE w grze)

a garść zębatek i śrub, b pogięta płyta ze sprężyną, c przełamana zębatka z mosiężną osią, d wiadro części.

```
python3 pack.py [podglad.png]   # assets/sprites/v3/roj/icon_scrap_<a-d>{,_none,_s,_none_s}.png
```

Duże 144×112 (22×20 komórek po 5 px, ten sam kadr co `cellar/icon_scrap.png`), małe 12×12, `_none` = brak waluty.
Render three.js był próbą: przy 22 komórkach bryły się rozmywały, więc ikony są mapami komórek
(jak `art/v3/gen_coin_icons.py`).
