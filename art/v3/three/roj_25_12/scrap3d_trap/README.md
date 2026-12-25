# Ikona Złomu – szczęka rozbitej pułapki (three.js, 25.12.2026; do wyboru autora, NIE w grze)

`_1` rozwarta dolna szczęka z kłami w górę i wyrwaną sprężyną, `_2` wysoki pałąk z zębami do środka i mosiężnym sworzniem;
w obu czerwona zawieszka inwentarzowa. Bryły w `scene.js` (1 jednostka = 1 komórka), osobna uproszczona bryła dla 12×12.

```
THREE_DIR=<pakiet three> node render.mjs <raw>      # 48 px na komórkę, R materiał / G warstwa / B światło
python3 pack.py <raw> <podglad.png>                 # -> assets/sprites/v3/roj/scrap3d_trap_{1,2}{,_none,_s,_none_s}.png
```

Ostrość bierze się z głosowania materiału na komórkę i progów światła (3-4 tony), a nie ze skalowania koloru.
Ręcznie poprawione są tylko ostrza zębów (`FIX` w `pack.py`).
