# route_nodes_c – ścieżka piętra jako tablica kursu windy (25.12.2026)

Żeliwna listwa z okienkami; w okienkach emaliowane tabliczki, końce listwy to gładkie płyty (27.12.2026: bez lampek, zębatek i rurki postępu).

- `scene.js` – bryły three.js (1 jednostka = 1 px w grze), przebiegi `id` i `lit` w skali ×8.
- `pack.py` – miękkie tony z tokenów, kontur, stany `done/current/next/locked`, Lanczos/box do ×2, test styku kafli, `fragment.json`.
- Tylko wybrane rzeczy: `node render.mjs <raw> choice`, potem `python3 pack.py <raw> choice` (reszta plików i wpisów zostaje).
- `plate.py` – pieczątka „zaliczone” (tabliczka piętra zdjęta z paska 27.12.2026).
- `podglad.py` – pasek 8 i 12 węzłów na zrzucie gry, tabela stanów, wzorce ikon zakładek.
- `sh run.sh <katalog roboczy> <zrzut gry>` z `THREE_DIR` = pakiet three; usuwa surowe rendery.

Stany: done = pole `grace-dark` i znak `grace` (dokładnie tokeny palety) + pieczątka z gry, current = pełny kolor, jasna obwódka i poświata okienka, next = przygaszony kolor, locked = sama sylwetka z jaśniejszą krawędzią. Boss: czaszka w koronie, rogi ponad ramą; mini-boss: czerwony pysk z baranimi rogami; `floor_boss` = mini-boss kończący piętro (szerokie okienko); `choice` = „Co dalej?”: troje jednakowych zamkniętych drzwi (29.12.2026: deski, zawiasy, klamki, próg); `mystery` = pokój „?” (30.12.2026): mosiężny znak zapytania, w grze przewija się na znak wylosowanego pokoju; `event_nimbus` / `event_sulphur` = przystanek oferty na piętrze z firmą, 4 stany jak reszta.

Wynik: `assets/sprites/v3/roj/route_nodes_c_*.png` (×2, w grze skala `SC` z `route_bar.gd`, filtr liniowy). Układ i kotwice: `fragment.json`.

Okienka są mniejsze od listwy (`GAP` = 0,82 w `scene.js` i `pack.py`, 28.12.2026): odstęp od rurek listwy i od sąsiadów.
