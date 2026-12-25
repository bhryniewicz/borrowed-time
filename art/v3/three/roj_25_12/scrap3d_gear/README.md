# scrap3d_gear – ikona Złomu z three.js (zębatka z czerwoną piastą)

`THREE_DIR=…/node_modules/three node render.mjs <1|1s|2|2s> --out=RAW/<1|1s|2|2s>`, potem `python3 pack.py RAW podglad.png`.

- `scene.js` – parametry odmian w `V` (małe `1s`/`2s` to osobne, uproszczone bryły). Render 80 px na komórkę zapisuje
  materiał i próg światła (6 stopni), nie kolor – dzięki temu pikselizacja nic nie rozmywa.
- `pack.py` – w każdej komórce wygrywa najczęstszy materiał + próg, kolor z tokenów (`RAMP`), kontur `void`, blik ręcznie (`TOUCH`).
- 1: lico z ukosa, wypukła emaliowana piasta. 2: leży, wysoki czerwony kołnierz z otworem na oś.
