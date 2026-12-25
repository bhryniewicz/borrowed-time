# Miniatury 16 pułapek do listy budowy (48×48)

`python3 pack.py [podglad.png]` → `assets/sprites/v3/roj/icons_traps_<id>.png` i arkusz `icons_traps.png` (192×192).
Rzędy arkusza: mech, tesla, ecto, seal (kolejność w `FAMILIES`).

Bryły rysowane wprost na kratce 48×48 (bez three.js), wg sprite'ów `trap_<id>.png`: 2–3 elementy na ikonę, rampy
z tokenów jak w `icons_perks`, kontur 1 px `void`, alfa 0/255. Kratka 48 ×1 / ×3 jest zgodna z `icon_machine_*`
(kratka 42 ×3 w pliku 128). Niepodpięte do gry.
