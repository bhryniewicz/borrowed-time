# Wizyta kontrolera z three.js

three.js jest tu tylko aparatem: renderuje klatki poza grą (zasada jak w `../transitions/`). Wspólne części – `../transitions/`
(`common.js`, `office.js`).

W grze (decyzja autora 24.12.2026):

- `stamp.js` – żelazny stempel wali w środek ekranu, rozprysk tuszu i kurz (41 klatek; bez odcisku i napisu).
  1. `THREE_DIR=<pakiet three 0.188> node render.mjs stamp --out=<k>` (~3 min na procesorze)
  2. `python3 pack_stamp.py <k>` → `assets/sprites/v3/controller/controller_slam.webp` + `.json`, rozmiar arkusza wpisz do
     `data/assets.json`, potem `godot --headless --import`.
- `props.js siren` – kogut, 24 klatki (`controller_siren.webp`, taśma z 23.12.2026).
- Odcisk „KONTROLA” / „AUDIT” i druk wersji B: `art/v3/gen_controller_visit.py`.

Kod: `scripts/ui/controller_visit_fx.gd` (rysunek; HIT_F = HIT, STAMP_PX i STAMP_DEG = MARK ze `stamp.js`),
`controller_visit_flow.gd` (przebieg w grze), sonda `tests/scenes/controller_visit_probe.tscn`.

Wycofane 24.12.2026 (źródła zostają): `burst.js` (protokół z okiem, rozdarcie), `props.js sign` i `tape`, `pack.py` jako
całość, symbol „oko” `../pixel_maps/controller_1.txt`. Uwaga: `burst.js` i `props.js` używają `surfaces().std`, którego
`../transitions/office.js` już nie ma (zastąpił go `paint`) – przed ponownym renderem trzeba je przerobić.
