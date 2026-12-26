# route_nodes_a – trasa piętra, kierunek A „zawieszki na linie windy” (25.12.2026)

Żeliwne medaliony z płaskorzeźbą wiszą na linie windy. `scene.js` (bryły three.js; czaszki, duch i worek z funkcji
odległości), `render.mjs` (kolor + numery brył, 4×), `pack.py` (wygładzenie malarskie, tusz, stany), `podglad.py`,
`fragment.json` (pliki, rozmiary, kotwice). Uruchomienie: `THREE_DIR=<three> sh run.sh <katalog roboczy>`.

- Pliki są w 2×: w grze skala 0,5 i filtr liniowy. Kotwica = punkt na osi liny (węzeł 80,20 z 160×176).
- Węzły co min. 80 px w grze. Pasek 1100 px z zakończeniami (2×48 px) mieści 12 węzłów co 82 px; podgląd pokazuje 88 px (1160 px).
- `link` – lina przed graczem, `link_done` – przebyta; kafel 64 px w poziomie. `here` rysować nad węzłem `current`.
- Złoto tylko na monetach Sklepu. Znacznik odhaczenia jak w `route_event_done`.
