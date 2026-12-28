# Głowa w kapturze w łuku automatu (PanelHood) i lampki licznika ładunku (PanelCrest)

three.js jest aparatem poza grą – gra dostaje tylko PNG z `assets/ui/side_panel/hood/`.

```
export THREE_DIR=<…>/node_modules/three          # Playwright globalny
node render.mjs --out=/tmp/raw                   # warstwy z hood.js
python3 pack.py /tmp/raw && godot --headless --import
```

- `hood_a.png` gładki render, `hood_b.png` ten sam na siatce 2 px i rampie kamienia ramy; oba zakrywają czaszkę wpieczoną
  w `side_panel_v6_top` ciemną wnęką i rzucają cień na kamień.
- `hood_fx.png` – mapa światła (R pustka, G podszewka i rąbek, B krawędź z aureolą); barwi ją i rusza mgłą
  `shaders/panel_hood_glow.gdshader`.
- `lamp_off.png` (ciemne szkło) i `lamp_<white|red|green>_on.png` – lampki w barwie klasy (`pack.py RAW --lampki`);
  `lamp_blue_on.png` (Zegarmistrz) = zielona przebarwiona: `art/v3/char_screen_clockmaker_blue.py --lampka`.
- Ikona ładunku na karcie postaci: `art/v3/three/icons_painted/hood.json`.
