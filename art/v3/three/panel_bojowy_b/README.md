# panel_bojowy_b – prawy panel w walce, wariant „generator” (27.12.2026)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` = three.js → `pack.py` (malowanie) → `manifest.py` (wpisy
`battle_b_*`), potem `godot --headless --import`. Jednostka = px panelu 519×1080.

- `scene.js` – bryły (zbiornik, cewki, rury, manometry, słoje), koło zamachowe w 6 klatkach, łuki.
- `pack.py` – miedź, mosiądz i blachy twardymi stopniami tonów, światło ektoplazmy z normalnych, maski płynu, drobiazgi.
- Kamienie pól i obudowa wajchy są z dzisiejszej ramy, żeby bębny i wajcha pasowały co do piksela.
- W grze: `scripts/ui/battle_panel_b.gd` + `shaders/ecto_flow.gdshader`; przełącznik `ui.battle_panel.variant` = `b`.
- Podgląd: `tests/scenes/battle_panel_b_probe.tscn`.
