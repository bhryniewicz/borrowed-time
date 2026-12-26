# tut_call – okno Rozmównicy i biuro samouczka (three.js → PNG, bez pikselizacji)
1. `THREE_DIR=<three> node render.mjs <rob> <sceny|all> [próbki] [warstwy]` – sceny: `office, window, small, incoming, buttons, ring, bubble`; warstwy światła `amb, key, green, red, emit` (biuro także `depth`) jako `.f32`. Do finału: UI 14 próbek, biuro 10.
2. `python3 pack.py <rob> [części]` – mieszanie świateł, poświata, farba, obrys; zapis do `assets/sprites/v3/roj/tut_*.png`.
3. `python3 preview.py <plik.png>` – makieta.

`kit.js` – klocki (UI w px, y w dół), `ui.js` – rama, przyciski, dzwonek, dymek, `office.js` – biuro. Położenia otworów i slotów: `LAYOUT` w `ui.js` oraz `fragment.json`.
Uwaga: w `ring()` faza i ścięcie muszą być małe względem grubości `t`, inaczej triangulacja zasklepia otwór.
