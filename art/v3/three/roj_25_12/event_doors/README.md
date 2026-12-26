# event_doors – dwoje drzwi obcych firm (przystanek `event`, scripts/ui/side_deal/side_deal_doors.gd)
three.js (rendery świateł, kamera na wprost 924×850) → malowanie jak w `deal_heaven` → PNG. `RAW` = dowolny katalog roboczy.
1. `THREE_DIR=<three> node render.mjs --m=heaven|hell --out=RAW_H|RAW_E --q=9` – `scene.js`: futryna, skrzydło w 5 położeniach, kłódka.
2. `python3 paint.py RAW_H RAW_E OUT [heaven hell]`, `python3 preview.py OUT podglad.png`.
3. Ikony węzła trasy: `node ../route_nodes_c/render.mjs RAW event_nimbus,event_sulphur` i `python3 nodes.py RAW`.

Wynik w `assets/sprites/v3/roj/` (filtr liniowy, skala 1):
- `deal_<heaven|hell>_door_frame.png` 924×850, otwór przezroczysty; próg y = 625.
- `deal_<heaven|hell>_door_leaf.png` 2160×600, 5 klatek 432×600: 0 zamknięte … 4 otwarte; pod futryną w (246, 40).
- `deal_door_lock.png` 560×340, na zamkniętych drzwiach w (182, 300).
- `route_nodes_c_event_<nimbus|sulphur>_<current|done>.png` 144×176, w grze skala 0,5.
