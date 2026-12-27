# route_nodes_c – ścieżka piętra jako tablica kursu windy (25.12.2026)

Żeliwna listwa z okienkami; w okienkach emaliowane tabliczki, końce listwy to gładkie płyty (27.12.2026: bez lampek, zębatek i rurki postępu).

- `scene.js` – bryły three.js (1 jednostka = 1 px w grze), przebiegi `id` i `lit` w skali ×8.
- `pack.py` – miękkie tony z tokenów, kontur, stany `done/current/next/locked`, Lanczos/box do ×2, test styku kafli, `fragment.json`.
- `plate.py` – pieczątka „zaliczone” (tabliczka piętra zdjęta z paska 27.12.2026).
- `podglad.py` – pasek 8 i 12 węzłów na zrzucie gry, tabela stanów, wzorce ikon zakładek.
- `sh run.sh <katalog roboczy> <zrzut gry>` z `THREE_DIR` = pakiet three; usuwa surowe rendery.

Stany: done = zielone pole i znak w zieleni + pieczątka z gry, current = pełny kolor, jasna obwódka i poświata okienka, next = przygaszony kolor, locked = sama sylwetka z jaśniejszą krawędzią. Boss: czaszka w koronie, rogi ponad ramą; mini-boss: czerwony pysk z baranimi rogami; `floor_boss` = mini-boss kończący piętro (szerokie okienko).

Wynik: `assets/sprites/v3/roj/route_nodes_c_*.png` (×2, w grze skala `SC` z `route_bar.gd`, filtr liniowy). Układ i kotwice: `fragment.json`.
