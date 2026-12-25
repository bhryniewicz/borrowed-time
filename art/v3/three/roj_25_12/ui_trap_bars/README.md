# ui_trap_bars – drobne elementy UI pułapek

Rysowane wprost w `pack.py` (Pillow, tylko tokeny palety, alfa 0/255). Bez three.js: przy 12–40 px render 3D daje papkę.
`python3 art/v3/three/roj_25_12/ui_trap_bars/pack.py [katalog_podglądu]` → `assets/sprites/v3/roj/ui_trap_bars_*.png`.

- `hp_frame`, `hp_fill`, `hp_fill_low` – 96×12, wspólny początek; studzienka x 6, y 3, 84×6. Wypełnienie: wytnij
  `Rect2(0, 0, 6 + 84 * k, 12)` i połóż na ramce. Dziś `BAR` w `machine_health_view.gd` ma 102×15 od (-3, 101) – nowy pasek kładź od (0, 102).
- `repair_btn` – 120×40: normal, hover, disabled (po 40×40).
- `cost_tag` – 72×24: gniazdo ikony (3, 3) 18×18, pole liczby (25, 3) 44×18.
- `family_pips` – 64×16: mech, tesla, ecto, seal (po 16×16).
