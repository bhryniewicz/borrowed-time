# route_nodes_b – trasa piętra jako plan na pergaminie

`THREE_DIR=<pakiet three> node render.mjs <raw>` → `python3 pack.py <raw> <katalog podglądu>` → `assets/sprites/v3/roj/route_nodes_b_*.png` + `fragment.json`.

- PNG w skali 2x (`display_scale` 0,5, filtr liniowy). Wymiary i kotwice w px PNG: `fragment.json`; `layout_game_px` w px gry.
- Węzły `<battle|mini_boss|shop|event|boss>_<done|current|next|locked>`: 144×144, kotwica (72, 82) = oś korytarza.
- `locked` to przezroczysty rysunek tuszem – czytelny tylko na pasie `strip`, nie na ciemnym tle.
- Łączniki (kafel w poziomie co 64 px PNG, pod węzłami, od osi do osi): `link_done` za salą zaliczoną, `link` za bieżącą, `link_locked` dalej.
- `strip` kafel co 256 px PNG od zwoju do zwoju; `cap_l` / `cap_r` leżą na jego końcach.
- `here`: czubek igły w kotwicy, przy prawej ścianie bieżącej sali.
