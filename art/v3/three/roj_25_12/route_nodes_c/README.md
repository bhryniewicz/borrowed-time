# route_nodes_c – ścieżka piętra jako tablica kursu windy (25.12.2026)

Żeliwna listwa z okienkami; w okienkach emaliowane tabliczki, nad nimi lampki, pod nimi rurka z ektoplazmą (= przebyta trasa).

- `scene.js` – bryły three.js (1 jednostka = 1 px w grze), przebiegi `id` i `lit` w skali ×8.
- `pack.py` – miękkie tony z tokenów, kontur, stany `done/current/next/locked`, Lanczos/box do ×2, test styku kafli, `fragment.json`.
- `podglad.py` – pasek 8 i 12 węzłów na zrzucie gry, tabela stanów, wzorce ikon zakładek.
- `sh run.sh <katalog roboczy> <zrzut gry>` z `THREE_DIR` = pakiet three; usuwa surowe rendery.

Wynik: `assets/sprites/v3/roj/route_nodes_c_*.png` (×2, w grze skala 0,5, filtr liniowy). Układ i kotwice: `fragment.json`.
