# Portale wejść stworów (02.01.2027, domyślne)

Kamienny łuk z barwną mgłą zamiast drzwi `../road_doors/`: `top` pod ścianą, `left` / `right` boczne, `bottom` krąg w posadzce. Kadry i progi jak u drzwi, więc drogi i tabliczki się nie zmieniają. Gładkie bryły z konturem (`mat_b2`, patrz `../boss_figures/MAT.md`).

```
THREE_DIR=<pakiet three> node render.mjs --out=RAW [--only=top]   # bufory, ok. 15 s
python3 -B pack.py RAW [--gra]                                    # RAW/plansza.png; --gra = pliki gry + wymiary do manifestu, potem import
```

Plik portalu to trzy pola obok siebie: kamień · współrzędne mgły i odległość od brzegu · maska mgły, światło na kamieniu, łuna. Mgłę, barwę i stany daje `shaders/road_portal.gdshader`, steruje nią `scripts/ui/roads/road_portal.gd`.

| Co zmienić | Gdzie |
| --- | --- |
| drzwi albo portale | `data/balance.json` → `ui.road_doors.style` (`gates` / `portals`) |
| barwa, siła stanów, tempo | `ui.road_doors.portals` (`color`: `green` / `red`; nowa barwa = nowy wpis w `colors`) |
| kształt, wielkość | `scene.js` (`arch`, `pool`, `KINDS`), kadr `kadry.json`; potem `box` wpisów `road_portal_*` w `data/assets.json` |

Podgląd: `tests/scenes/portal_probe.tscn` (ta sama chwila na drzwiach i obu barwach, stany, film).
