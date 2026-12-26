# trans_floor_shaft – zjazd windą między piętrami (three.js → warstwy PNG)
1. `THREE_DIR=<three> node render.mjs <surowe> [warstwa,...]` – `scene.js`: barwa (`_c`) i głębia (`_d`), 4 próbki na komórkę.
2. `python3 paint.py <surowe> assets/sprites/v3/roj` – stopniowanie, kreska z głębi, paleta z tokenów, komórka 4 px, poświaty, winiety.
3. `python3 preview.py assets/sprites/v3/roj <katalog>` – `podglad.png`, `podglad.gif` (wzór złożenia: `frame()`, `off()`).

Rzut równoległy, ściany boczne ukośne (szyb ma głębię, a kafel ściany i lin zamyka się co 270 komórek = 1080 px). Okna: kamera z perspektywą.
Ruch: wszystko jedzie w górę; ściana i okna ×1, dźwigar ×1,5, przeciwwaga i liny ×1,6. Okna co 1080 px stoją zawsze w tym samym miejscu muru.
Środki warstw w x (1920): liny 672, okno 960, przeciwwaga 1248; w polu 1401 przesuń całość o −260 px. Pozycje zaokrąglaj do 4 px.
Tabliczka nad oknem jest pusta: środek (320, 122) w pliku okna, wnętrze 164×40 px.
