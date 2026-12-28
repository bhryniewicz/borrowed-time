# `iron_stoker` (golem-piec) – figura na sali w stylu małych demonów (29.12.2026)

`scene.js` – lalka z brył three.js i pozy siedmiu taśm; `render.mjs` – bufory kształtu; `maluj.py` – cień, płaskie tony i tusz
(wspólna farba `../../bossy/kit/toy.py`, barwy w `look_toy.json`), rozpad w popiół; na końcu `../../bossy/kit/pack_same.py` wkleja
klatki w istniejące taśmy (ten sam kadr, kotwica, liczba klatek). Konturu nie ma w pliku – daje go shader sali.

    THREE_DIR=<pakiet three> node render.mjs <raw> [taśma:klatka …]      # bufory ok. 25 MB na klatkę, przy pełnym dysku porcjami
    python3 maluj.py <raw> <klatki> [taśma:klatka …]
    python3 ../../bossy/kit/pack_same.py <klatki> <klatki> boss_fig_iron_stoker --gra

Chód: stopa w podporze jedzie wstecz o `STRIDE` (`loop_px`/`walk_px_s` w manifeście). Atak: 0–7 zamach, 8 uderzenie. Śmierć: 7 runięcie,
10–13 popiół. `charge` i `vent` (0–3 otwarcie, 4–11 pętla, 12–13 zamknięcie) prowadzi `scripts/ui/boss_fx/iron_stoker.gd`; środek rusztu
w spoczynku = `BELLY`. `fx_steam.py` – kłęby pary umiejętności (`boss_fx_iron_stoker_steam`), bez zmian od 28.12.
