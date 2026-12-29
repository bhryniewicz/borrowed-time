# choice_doors – drzwi ekranu „Co dalej?” (przystanek `choice`, scripts/ui/room_choice/)
`python3 repaint.py [OUT]` – bierze `deal_hell_door_*` z `assets/sprites/v3/roj/`, zamalowuje znak Siarki i przebarwia:
`choice_battle_door_*` (popielate, sale walki), `choice_shop_door_*` (brązowe, Sklep). Układ i klatki jak w `event_doors`.
`choice_mystery_door_*` (śliwkowe, drzwi „?”, 30.12.2026) – skrzydło ze świecącym „?” to osobna bryła z `event_doors` (m=mystery), jedna klatka:
`node ../event_doors/render.mjs --m=mystery --out=RAW --q=9` → `python3 ../event_doors/paint.py - RAW TMP mystery` → `python3 repaint.py OUT TMP/deal_mystery_door_leaf.png`.
Drzwi z ofertą używają drzwi firmy bez zmian.
