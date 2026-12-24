# Maszyna bitewna, wariant 1 „zbrojna” – MAKIETA (nie w grze)

three.js jest aparatem poza grą. `machine.js` – bryła panelu 520×1080 (warstwy: kamień i okucia osobno), `pixel.py` – siatka
2 px i tokeny palety, `symbols.py` – 6 symboli 28×28, `compose.py` – plansze (ścieżki zrzutów gry są ze scratchpada sesji).

`THREE_DIR=<three 0.188> node render.mjs --samples=28 --only=all,depth,stone,crown,… --out=<katalog>/raw`, potem z
`<katalog>/src`: `python3 pixel.py all stone crown …` i `python3 compose.py`.
