# Drzwi dróg stworów (01.01.2027)

Gładkie bryły z konturem (`mat_b2`, patrz `../boss_figures/MAT.md`): `top` brama pod ścianą, `left` / `right` brama boczna, `bottom` klapa w posadzce. Taśma 6 klatek: 0 zamknięte, 5 otwarte.

```
THREE_DIR=<pakiet three> node render.mjs --out=RAW [--only=top]   # bufory; przy braku pamięci po jednym wariancie
python3 -B pack.py RAW [--gra]                                    # farba → RAW/plansza.png; --gra = taśmy gry, potem import
```

`kadry.json` – kadr, próg, kąty otwarcia; zmiana kadru = `size` i `anchor` wpisów `road_door_*` w `data/assets.json` (px pliku = px świata × `gestosc`). Bryły: `scene.js`, barwy: `TONY` w `pack.py`. W grze: `scripts/ui/roads/road_door.gd`, miejsca: `data/balance.json` → `ui.road_doors`.
