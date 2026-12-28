# Boss 2 – `iron_stoker` (golem-piec, 28.12.2026)

`scene.js` – lalka z brył w układzie ilustracji autora i pozy pięciu taśm; `render.mjs` – klatki w Chromium (`lit`, `glow`, `depth`,
`meta.json`); `pack.py` – barwy z ilustracji, pędzle (`../../transitions/paint.py`), dym, para, iskry, popiół, odbicie w prawo →
taśmy, `SpriteFrames` i sprite spoczynkowy. Całość: `run.sh`. Gra ładuje tylko PNG i `.tres`.

Chód: stopa w podporze jedzie wstecz o `STRIDE`; `loop_px` / `walk_px_s` w manifeście = 81 px taśmy (64 px ekranu) na pętlę, 35 px/s (bez ślizgania).
Atak: klatki 0–7 zamach, 8 = uderzenie. Śmierć: 7 = runięcie, 10–13 popiół.

Umiejętność (para): taśmy `charge` (przysiad, pętla) i `vent` (0–3 otwarcie rusztu na zawiasie, 4–11 pętla, 12–13 zamknięcie) – prowadzi je
`scripts/ui/boss_fx/iron_stoker.gd`. `fx_steam.py` – sześć malowanych kłębów pary (`boss_fx_iron_stoker_steam`).
