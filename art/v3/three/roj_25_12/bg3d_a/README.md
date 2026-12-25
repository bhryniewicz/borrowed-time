# bg3d_a – tło „LOCH” (three.js → PNG)
1. `geo.py <rob>` – układ: łuki, filary, bloki ściany, płyty, kałuże (wymaga `shapely`) → `geo.json`.
2. `THREE_DIR=<three> node render.mjs <rob> 2` – scena `scene.js`; osobny render na grupę świateł (`amb`, `green`, `red`), odbicie (`mirror`) i mapy pomocnicze (`id`, `normal`, `depth`).
3. `python3 paint.py <rob> <wynik>` – mieszanie świateł, kałuże, mgła, pociągnięcia pędzla → `bg3d_a.png`; siatka 258×180 ×6 z paletą dzisiejszego tła → `bg3d_a_pix.png`.
4. `python3 preview.py <rob> <wynik> <zrzut gry>` – podglądy.

Kamera: obiektyw przesunięty (piony pionowe, ściana od frontu, styk ściany z podłogą y=330 px). x[m] = (px − 740) / 82.
Wymiana pomieszczenia: `ARCHES`/`COLUMNS`/`pud` w `geo.py`, rekwizyty na końcu `scene.js`, światła i mgła w `paint.py`.
