# tut_hr – portret pani z Kadr do rozmowy wideo (samouczek)

- `hr_frag.txt` – postać (pola odległości, światło lampy z lewej, zielone okno z prawej); `office.js` – gabinet z brył three.js;
  `scene.js` – pozy (`POSES`: głowa, powieki, brwi, usta, spojrzenie, okulary, pióro); `pack.py` – farba (Kuwahara), tło, kadry.
- `THREE_DIR=<pakiet three 0.188> node render.mjs <raw>` (ok. 5 min bez karty), potem
  `python3 pack.py <raw> assets/sprites/v3/roj --podglad=podglad.png`. Szkic: `--scale=0.5 --poses=neutral`.
- Większy kadr: `W`, `H` w `pack.py` (render ma 1280x960). Nowa mina = nowy wpis w `POSES` i w `FACES`.
- Taśma `tut_hr_talk`: 4 klatki 640x480, 8 kl./s, klatka 0 = `tut_hr_neutral`.
